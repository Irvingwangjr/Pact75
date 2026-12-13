#!/usr/bin/env bash
set -euo pipefail

# Pact75 Automated Simulator Unit Test & Visual QA Harness
# Usage:
#   ./scripts/sim_visual_qa.sh                     # Runs XCTest suite + captures QA screenshots
#   ./scripts/sim_visual_qa.sh --screenshots-only  # Skips XCTest, captures screenshots only

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_PATH="${ROOT_DIR}/Pact75.xcodeproj"
SCHEME="Pact75"
BUNDLE_ID="com.irvingwangjr.pact75"
DERIVED_DATA="${DERIVED_DATA:-/tmp/pact75_dd}"
OUT_DIR="${QA_OUT_DIR:-${ROOT_DIR}/build/qa_screenshots}"
QA_LANG="${QA_LANG:-en}"
SCREENSHOTS_ONLY="false"

if [[ "${1:-}" == "--screenshots-only" ]]; then
  SCREENSHOTS_ONLY="true"
fi

mkdir -p "$OUT_DIR"

pick_simulator_udid() {
  local booted
  booted="$(xcrun simctl list devices booted -j | python3 -c '
import json, sys
data = json.load(sys.stdin)
for rt, devs in data.get("devices", {}).items():
    if "iOS" not in rt: continue
    for d in devs:
        if d.get("state") == "Booted" and "iPhone" in d.get("name", ""):
            print(d["udid"]); sys.exit(0)
')"
  if [[ -n "$booted" ]]; then
    echo "$booted"
    return
  fi

  xcrun simctl list devices available -j | python3 -c '
import json, sys
data = json.load(sys.stdin)
preferred = [
    "iPhone 18 Pro Max", "iPhone 17 Pro Max", "iPhone 16 Pro Max",
    "iPhone 18 Pro", "iPhone 17 Pro", "iPhone 16 Pro",
    "iPhone 18", "iPhone 17", "iPhone 16", "iPhone 15 Pro Max", "iPhone 15 Pro"
]
candidates = []
for rt, devs in sorted(data.get("devices", {}).items(), reverse=True):
    if "iOS" not in rt: continue
    for d in devs:
        if d.get("isAvailable") and "iPhone" in d.get("name", ""):
            candidates.append((d["name"], d["udid"]))
for name in preferred:
    for cn, udid in candidates:
        if cn == name:
            print(udid); sys.exit(0)
non_fold = [(cn, udid) for cn, udid in candidates if "Fold" not in cn]
if non_fold:
    print(non_fold[0][1])
elif candidates:
    print(candidates[0][1])
'
}

SIM_UDID="${SIM_UDID:-$(pick_simulator_udid)}"
if [[ -z "$SIM_UDID" ]]; then
  echo "ERROR: No available iOS iPhone Simulator found." >&2
  exit 1
fi

echo "==> Using Simulator UDID: $SIM_UDID (Lang: $QA_LANG)"
xcrun simctl boot "$SIM_UDID" 2>/dev/null || true
xcrun simctl bootstatus "$SIM_UDID" -b
xcrun simctl status_bar "$SIM_UDID" override \
  --time "9:41" \
  --dataNetwork wifi \
  --wifiMode active \
  --wifiBars 3 \
  --cellularMode active \
  --cellularBars 4 \
  --batteryState charged \
  --batteryLevel 100 || true

if [[ "$SCREENSHOTS_ONLY" == "false" ]]; then
  echo "==> Running XCTest suite (Pact75Tests)..."
  xcodebuild test \
    -project "$PROJECT_PATH" \
    -scheme "$SCHEME" \
    -configuration Debug \
    -sdk iphonesimulator \
    -destination "platform=iOS Simulator,id=${SIM_UDID}" \
    -derivedDataPath "$DERIVED_DATA" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY=""
fi

APP_PATH="${DERIVED_DATA}/Build/Products/Debug-iphonesimulator/Pact75.app"
if [[ ! -d "$APP_PATH" ]]; then
  xcodebuild build \
    -project "$PROJECT_PATH" \
    -scheme "$SCHEME" \
    -configuration Debug \
    -sdk iphonesimulator \
    -destination "platform=iOS Simulator,id=${SIM_UDID}" \
    -derivedDataPath "$DERIVED_DATA" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY=""
fi

xcrun simctl install "$SIM_UDID" "$APP_PATH"

capture_screen() {
  local name="$1"
  local wait_sec="$2"
  shift 2
  xcrun simctl terminate "$SIM_UDID" "$BUNDLE_ID" 2>/dev/null || true
  xcrun simctl launch "$SIM_UDID" "$BUNDLE_ID" -AppleLanguages "(${QA_LANG})" "$@" >/dev/null
  sleep "$wait_sec"
  local out="${OUT_DIR}/qa_${name}.png"
  if ! xcrun simctl io "$SIM_UDID" screenshot "$out" >/dev/null 2>&1; then
    xcrun simctl io "$SIM_UDID" screenshot --display=1 "$out" >/dev/null
  fi
  local bytes
  bytes="$(stat -f%z "$out" 2>/dev/null || wc -c < "$out")"
  if [[ "$bytes" -lt 20000 ]]; then
    echo "FAIL: Screenshot $out is unexpectedly tiny (${bytes} bytes)!" >&2
    exit 1
  fi
  printf "  [OK] %-12s -> %s (%d KB)\n" "$name" "$out" "$((bytes / 1024))"
}

# Capture all core Keepsake screens deterministically
capture_screen "onboarding_welcome" 2.0 -qaResetState -qaScreen onboarding
capture_screen "onboarding_quiz" 2.0 -qaResetState -qaScreen onboarding_quiz
capture_screen "onboarding_persona" 2.0 -qaResetState -qaScreen onboarding_persona
capture_screen "onboarding_editor" 2.0 -qaResetState -qaScreen onboarding_editor
capture_screen "onboarding_duration" 2.0 -qaResetState -qaScreen onboarding_duration
capture_screen "onboarding_sign" 2.0 -qaResetState -qaScreen onboarding_sign
capture_screen "onboarding_last_question" 2.0 -qaResetState -qaScreen onboarding_last_question
capture_screen "onboarding_letter" 2.0 -qaResetState -qaScreen onboarding_letter
capture_screen "today" 2.0 -qaResetState -qaSeedSample -qaScreen today
capture_screen "sealcelebration" 2.5 -qaResetState -qaSeedSample -qaScreen sealcelebration
capture_screen "journey" 2.0 -qaResetState -qaSeedSample -qaScreen journey
capture_screen "album" 2.5 -qaResetState -qaSeedSample -qaScreen album
capture_screen "closing" 2.5 -qaResetState -qaSeedSample -qaScreen closing
capture_screen "archived" 2.0 -qaResetState -qaSeedSample -qaScreen archived
capture_screen "sharecard" 2.5 -qaResetState -qaSeedSample -qaScreen sharecard
capture_screen "sharecard_blue" 2.5 -qaResetState -qaSeedSample -qaScreen sharecard_blue
capture_screen "sharecard_sweet" 2.5 -qaResetState -qaSeedSample -qaScreen sharecard_sweet
capture_screen "pacts" 2.0 -qaResetState -qaSeedSample -qaScreen pacts
capture_screen "paywall" 2.5 -qaResetState -qaSeedSample -qaScreen paywall

xcrun simctl terminate "$SIM_UDID" "$BUNDLE_ID" 2>/dev/null || true
echo "==> Screenshot capture completed: ${OUT_DIR} (manual inspection still required; not release approval)"
