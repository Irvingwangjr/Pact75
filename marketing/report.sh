#!/usr/bin/env bash
# Download a successful main-branch report and authenticate it before opening.
set +x
set -euo pipefail
umask 077

die() { printf '%s\n' "$*" >&2; exit 1; }
usage() {
  echo 'bash marketing/report.sh [--run ID] [--identity FILE] [--output FILE.md] [--open]'
  echo 'Set DAILY_REPORT_DIR when omitting --output. The destination must be outside Git.'
}
run= identity= output= display=false
while (( $# )); do
  case "$1" in
    --run) run=${2:?Missing run ID}; shift 2 ;;
    --identity) identity=${2:?Missing identity}; shift 2 ;;
    --output) output=${2:?Missing output file}; shift 2 ;;
    --open) display=true; shift ;;
    -h|--help) usage; exit ;;
    *) usage >&2; exit 2 ;;
  esac
done
[[ -n "$output" || -n "${DAILY_REPORT_DIR:-}" ]] || die 'Specify --output FILE.md or set DAILY_REPORT_DIR.'
[[ -z "$run" || "$run" =~ ^[1-9][0-9]*$ ]] || die 'Expected a numeric run ID.'
origin=$(git -C "$(dirname "$0")" remote get-url origin)
if [[ "$origin" =~ ^(https://github\.com/|git@github\.com:|ssh://git@github\.com/)([A-Za-z0-9_-]+/[A-Za-z0-9_.-]+)$ ]]; then
  repo=${BASH_REMATCH[2]%.git}
else
  die 'Expected a github.com origin remote.'
fi
app=${repo##*/}
identity=${identity:-"$HOME/.config/indie-studio/$app-daily.agekey"}
[[ -f "$identity" ]] || die 'No local age identity found. Set --identity.'
command -v age >/dev/null && command -v gh >/dev/null || die 'Install age and GitHub CLI first.'

# Validate both an explicit run and the latest successful run before downloading.
filter='select(.path == ".github/workflows/daily.yml" and .head_branch == "main" and .conclusion == "success" and (.event == "schedule" or .event == "workflow_dispatch")) | [.id, .run_attempt] | @tsv'
if [[ -n "$run" ]]; then
  row=$(gh api "repos/$repo/actions/runs/$run" --jq "$filter")
else
  row=$(gh api "repos/$repo/actions/workflows/daily.yml/runs?branch=main&status=success&per_page=30" --jq "first(.workflow_runs[] | $filter)")
fi
IFS=$'\t' read -r id attempt <<<"$row"
[[ "$id" =~ ^[1-9][0-9]*$ && "$attempt" =~ ^[1-9][0-9]*$ ]] || die 'No successful main-branch daily report found.'
[[ -z "$run" || "$run" == "$id" ]] || die 'Unexpected workflow run.'
output=${output:-"$DAILY_REPORT_DIR/$app-daily-$id-$attempt.md"}
[[ "$output" == *.md ]] || die 'Use an .md output file.'
[[ "$output" == /* ]] || output="$PWD/$output"
dest=$(dirname "$output")
mkdir -p "$dest"
if git -C "$dest" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  die 'Choose a private destination outside Git.'
fi
work=$(mktemp -d "$dest/.report.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir "$work/download"
gh run download "$id" -R "$repo" -n "daily-report-$id-$attempt" --dir "$work/download"
cipher="$work/download/report.md.age"
[[ -f "$cipher" && ! -L "$cipher" ]] || die 'Missing encrypted artifact.'
age -d -i "$identity" "$cipher" >"$work/verified.md"
[[ -s "$work/verified.md" ]] || die 'Empty report.'
[[ ! -L "$output" && ! -d "$output" ]] || die 'Invalid destination.'
mv -n "$work/verified.md" "$output"
if [[ -e "$work/verified.md" ]] && ! cmp -s "$output" "$work/verified.md"; then
  die 'A different file exists. Select another destination.'
fi
printf '%s\n' "$output"
if [[ "$display" == true ]]; then
  if [[ $(uname) == Darwin ]]; then open -a TextEdit "$output"; else xdg-open "$output"; fi
fi
