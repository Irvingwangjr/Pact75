#!/usr/bin/env bash
# Only an authenticated age file may leave this step, even under debug logging.
set +x
set -euo pipefail
umask 077
unset GITHUB_ENV GITHUB_PATH GITHUB_OUTPUT GITHUB_STEP_SUMMARY GITHUB_STATE
work=$(mktemp -d "${RUNNER_TEMP:?}/daily.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
target="$RUNNER_TEMP/report.md.age"
recipient=${DAILY_REPORT_AGE_RECIPIENT:-}

# Only accept native X25519 recipients, never plugin names or arbitrary options.
if [[ ! "$recipient" =~ ^age1[qpzry9x8gf2tvdw0s3jn54khce6mua7l]{58}$ ]] ||
   ! env -u YOUTUBE_OAUTH_JSON -u POSTHOG_QUERY_KEY age -r "$recipient" </dev/null >/dev/null 2>&1; then
  echo 'Set a valid X25519 public key in DAILY_REPORT_AGE_RECIPIENT.' >&2
  exit 1
fi
if ! python3 marketing/daily.py --output "$work/report.md" --date="${REPORT_DATE:-}" >/dev/null 2>&1; then
  echo 'Daily report generation failed. Details suppressed for privacy.' >&2
  exit 1
fi
unset YOUTUBE_OAUTH_JSON POSTHOG_QUERY_KEY POSTHOG_PROJECT_ID
if [[ ! -s "$work/report.md" || -L "$work/report.md" ]] ||
   ! age -r "$recipient" -o "$work/report.md.age" "$work/report.md" >/dev/null 2>&1; then
  echo 'Report missing or encryption failed.' >&2
  exit 1
fi
mv "$work/report.md.age" "$target"
