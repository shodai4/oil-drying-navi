#!/usr/bin/env bash
# 診断専用: App Store と同じ Release 構成でシミュレータ向けにビルドし、
# 初回起動（データなし）で落ちないかを確認して、落ちたらクラッシュログを出す。
# TestFlight へのアップロードは行わない。
set -uo pipefail

APP_NAME="OilDryingNavi"
SCHEME="OilDryingNavi"
DD="$PWD/.diag-dd"
LOG_DIR="$PWD/.diag-logs"
rm -rf "$DD" "$LOG_DIR"
mkdir -p "$LOG_DIR"

echo "== Toolchain"
xcodebuild -version
xcodebuild -showsdks | tail -8

echo "== GoogleMobileAds"
bash scripts/fetch-google-mobile-ads.sh

echo "== XcodeGen"
if ! command -v xcodegen >/dev/null 2>&1; then brew install xcodegen; fi
xcodegen generate

echo "== Build (Release / iOS Simulator)"
xcodebuild build \
  -project "$APP_NAME.xcodeproj" -scheme "$SCHEME" -configuration Release \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" \
  CODE_SIGNING_ALLOWED=NO > "$LOG_DIR/build.log" 2>&1
BUILD_STATUS=$?
echo "build exit: $BUILD_STATUS"
tail -25 "$LOG_DIR/build.log"
if [ "$BUILD_STATUS" -ne 0 ]; then echo "DIAG: build failed"; exit 1; fi

APP=$(find "$DD/Build/Products/Release-iphonesimulator" -maxdepth 1 -name "${APP_NAME}.app" | head -1)
echo "app: $APP"
ls "$APP" | head -30

UDID=$(xcrun simctl list devices available --json | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; c=[x for v in d.values() for x in v if x.get("isAvailable") and x.get("name","").startswith("iPhone")]; print(c[0]["udid"] if c else "")')
echo "simulator: $UDID"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null 2>&1 || true
xcrun simctl uninstall "$UDID" com.shodai4.oildryingnavi 2>/dev/null || true
xcrun simctl install "$UDID" "$APP"
echo "installed"

BEFORE=$(ls "$HOME/Library/Logs/DiagnosticReports" 2>/dev/null | wc -l)
echo "diagnostic reports before: $BEFORE"

echo "== Launch (first launch, fresh install)"
( xcrun simctl launch --console-pty "$UDID" com.shodai4.oildryingnavi > "$LOG_DIR/launch.log" 2>&1 ; echo "launch exit: $?" >> "$LOG_DIR/launch.log" ) &
LAUNCH_PID=$!
sleep 25
echo "--- launch console (tail) ---"
tail -60 "$LOG_DIR/launch.log" 2>/dev/null
echo "--- end console ---"

xcrun simctl io "$UDID" screenshot "$LOG_DIR/shot.png" >/dev/null 2>&1 || true
xcrun simctl listapps "$UDID" >/dev/null 2>&1 || true

echo "== Crash reports"
CRASHED=0
for f in $(ls -t "$HOME/Library/Logs/DiagnosticReports" 2>/dev/null | head -12); do
  case "$f" in
    *OilDrying*) echo "### $f"; sed -n '1,60p' "$HOME/Library/Logs/DiagnosticReports/$f"; CRASHED=1 ;;
  esac
done
if [ "$CRASHED" -eq 0 ]; then
  echo "no OilDryingNavi crash report on host"
fi

echo "== Unified log (app process)"
xcrun simctl spawn "$UDID" log show --last 3m --style compact \
  --predicate 'process == "OilDryingNavi" OR eventMessage CONTAINS "OilDryingNavi"' 2>/dev/null | tail -120

echo "== Process state"
xcrun simctl spawn "$UDID" launchctl list 2>/dev/null | grep -i oil || echo "app process not listed (crashed?)"

echo "== Screen check"
python3 - "$LOG_DIR/shot.png" <<'PY'
import sys
try:
    from PIL import Image
    im=Image.open(sys.argv[1]).convert("RGB")
    print("screenshot", im.size, "colors", len(im.getcolors(maxcolors=400000) or []))
except Exception as e:
    print("screenshot check skipped", e)
PY
echo "DIAG DONE"
