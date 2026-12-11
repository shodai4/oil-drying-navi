#!/usr/bin/env bash
# App Store と同じ Release 構成をシミュレータ向けにビルドし、新品インストールの
# 初回起動（保存データなし）で落ちないかを確認する。
#
# 2026-12-06 の App Store 審査却下（Guideline 2.1.0「The app crashed after the
# initial launch.」）のあとに追加した。TestFlight へ上げる前にここで落ちれば、
# 配信を止めてクラッシュログを出せる。
#
# 使い方: bash scripts/simulate-release-check.sh
# 終了コード: 0 = 起動できた / 1 = 起動で落ちた・起動できなかった
set -uo pipefail

APP_NAME="OilDryingNavi"
SCHEME="OilDryingNavi"
BUNDLE_ID="com.shodai4.oildryingnavi"
WORK="${RUNNER_TEMP:-$PWD}/simcheck"
DD="$WORK/dd"
OUT="$WORK/out"
CRASH_DIR="$HOME/Library/Logs/DiagnosticReports"
rm -rf "$WORK"
mkdir -p "$OUT"

fail() {
  echo "SIM CHECK: FAIL $*"
  exit 1
}

echo "== Release simulator build"
xcodebuild build \
  -project "$APP_NAME.xcodeproj" -scheme "$SCHEME" -configuration Release \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" \
  CODE_SIGNING_ALLOWED=NO > "$OUT/build.log" 2>&1 || {
  tail -40 "$OUT/build.log"
  fail "Release シミュレータ向けビルドに失敗"
}

APP=$(find "$DD/Build/Products/Release-iphonesimulator" -maxdepth 1 -name "${APP_NAME}.app" | head -1)
[ -n "$APP" ] || fail ".app が見つからない"
echo "app: $APP"

# ウィジェット拡張とプライバシーマニフェストが入っているか（起動まわりの取りこぼし防止）
if [ -d "$APP/PlugIns/OilDryingNaviWidget.appex" ]; then echo "widget extension: OK"; else echo "widget extension: MISSING"; fi
if [ -f "$APP/PrivacyInfo.xcprivacy" ]; then echo "privacy manifest: OK (app)"; else echo "privacy manifest: MISSING (app)"; fi
if [ -f "$APP/PlugIns/OilDryingNaviWidget.appex/PrivacyInfo.xcprivacy" ]; then echo "privacy manifest: OK (widget)"; else echo "privacy manifest: MISSING (widget)"; fi

UDID=$(xcrun simctl list devices available --json | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; c=[x for v in d.values() for x in v if x.get("isAvailable") and x.get("name","").startswith("iPhone")]; print(c[0]["udid"] if c else "")')
[ -n "$UDID" ] || fail "利用できる iPhone シミュレータがない"
echo "simulator: $UDID"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null 2>&1 || true

# 新品インストールの状態にする（保存データなしの初回起動を再現）
xcrun simctl uninstall "$UDID" "$BUNDLE_ID" >/dev/null 2>&1 || true
xcrun simctl install "$UDID" "$APP" || fail "インストールできない"
echo "installed"

BEFORE=$(ls "$CRASH_DIR" 2>/dev/null | grep -c "$APP_NAME" || true)

echo "== First launch (fresh install)"
( xcrun simctl launch --console-pty "$UDID" "$BUNDLE_ID" > "$OUT/launch.log" 2>&1; echo "launch exit: $?" >> "$OUT/launch.log" ) &
sleep 20
echo "--- launch console ---"
tail -40 "$OUT/launch.log" 2>/dev/null
echo "--- end ---"

LAUNCH_EXIT=$(grep -o 'launch exit: [0-9]*' "$OUT/launch.log" | tail -1 | awk '{print $3}')
if [ -n "${LAUNCH_EXIT:-}" ] && [ "$LAUNCH_EXIT" != "0" ]; then
  echo "simctl launch が異常終了: $LAUNCH_EXIT"
fi

AFTER=$(ls "$CRASH_DIR" 2>/dev/null | grep -c "$APP_NAME" || true)
CRASHED=0
if [ "${AFTER:-0}" -gt "${BEFORE:-0}" ]; then
  for f in $(ls -t "$CRASH_DIR" 2>/dev/null | grep "$APP_NAME" | head -3); do
    echo "### crash report: $f"
    sed -n '1,90p' "$CRASH_DIR/$f"
  done
  CRASHED=1
fi

if xcrun simctl spawn "$UDID" launchctl list 2>/dev/null | grep -qi "$BUNDLE_ID"; then
  echo "process: running"
else
  echo "process: not running (crashed or exited)"
  CRASHED=1
fi

echo "== log (直近2分)"
xcrun simctl spawn "$UDID" log show --last 2m --style compact \
  --predicate "process == \"$APP_NAME\"" 2>/dev/null | tail -60

# 画面の判定に使う Pillow（入らなければ判定だけスキップ）
python3 -m pip install --quiet --disable-pip-version-check --user --break-system-packages pillow >/dev/null 2>&1 \
  || python3 -m pip install --quiet --disable-pip-version-check pillow >/dev/null 2>&1 || true

xcrun simctl io "$UDID" screenshot "$OUT/shot.png" >/dev/null 2>&1 || true
if [ -f "$OUT/shot.png" ]; then
  python3 scripts/simcheck_screen.py "$OUT/shot.png"; [ $? -ne 0 ] && CRASHED=1
fi

echo "== Dark appearance"
xcrun simctl terminate "$UDID" "$BUNDLE_ID" >/dev/null 2>&1 || true
xcrun simctl ui "$UDID" appearance dark >/dev/null 2>&1 || true
xcrun simctl launch "$UDID" "$BUNDLE_ID" >/dev/null 2>&1 || true
sleep 8
xcrun simctl io "$UDID" screenshot "$OUT/dark.png" >/dev/null 2>&1 || true
xcrun simctl ui "$UDID" appearance light >/dev/null 2>&1 || true
if [ -f "$OUT/dark.png" ]; then
  python3 scripts/simcheck_dark.py "$OUT/dark.png"
fi

if [ "$CRASHED" -ne 0 ]; then
  echo "SIM CHECK: FAIL 初回起動で落ちた（上のクラッシュログを見て）"
  exit 1
fi

echo "SIM CHECK: PASS 初回起動できた"
exit 0
