#!/usr/bin/env bash
# 油絵乾燥ナビ: GitHub Actions から App Store Connect(TestFlight) へ配信する。
# 必要な Secrets: APP_STORE_CONNECT_KEY_ID / APP_STORE_CONNECT_ISSUER_ID /
#                 APP_STORE_CONNECT_PRIVATE_KEY(p8の中身) / APPLE_TEAM_ID
set -euo pipefail

# 診断モード: このファイルがあるブランチでは TestFlight へ上げずに
# Release 構成の初回起動チェックだけを行う。
if [ -f scripts/DIAG_ONLY ]; then
  exec bash scripts/diag-release-sim.sh
fi

APP_NAME="OilDryingNavi"
SCHEME="OilDryingNavi"
BUILD_NUMBER="${BUILD_NUMBER:-1}"

: "${KEY_ID:?APP_STORE_CONNECT_KEY_ID is missing}"
: "${ISSUER_ID:?APP_STORE_CONNECT_ISSUER_ID is missing}"
: "${TEAM_ID:?APPLE_TEAM_ID is missing}"
: "${PRIVATE_KEY:?APP_STORE_CONNECT_PRIVATE_KEY is missing}"

echo "== Toolchain"
xcodebuild -version
ls -d /Applications/Xcode*.app || true

echo "== Catalog self test（公式カタログ全色データと乾燥計算・通知予約・画面素材）"
swiftc -O -o "$RUNNER_TEMP/catalog-selftest" \
  Sources/HolbeinCatalog.swift Sources/DryingModel.swift Sources/WorkRecord.swift \
  Sources/PaintSwatch.swift Sources/CatalogFilter.swift Sources/Urumaru.swift \
  Sources/NotificationPlan.swift Sources/UrumaruChatter.swift \
  Sources/RegistrationCounter.swift \
  scripts/selftest/TrueTypeFont.swift scripts/selftest/main.swift
"$RUNNER_TEMP/catalog-selftest"

echo "== ドット絵フォントの解決チェック（CoreText で PostScript 名と日本語の組版を確認）"
swiftc -O -o "$RUNNER_TEMP/fontcheck" scripts/fontcheck/main.swift
"$RUNNER_TEMP/fontcheck" Resources/Fonts/DotGothic16-Regular.ttf

echo "== GoogleMobileAds（静的フレームワークを取得）"
bash scripts/fetch-google-mobile-ads.sh

echo "== XcodeGen"
if ! command -v xcodegen >/dev/null 2>&1; then
  brew install xcodegen
fi
xcodegen generate
xcodebuild -list -project "$APP_NAME.xcodeproj"

echo "== Export compliance (ITSAppUsesNonExemptEncryption = false)"
grep -A1 '<key>ITSAppUsesNonExemptEncryption</key>' Resources/Info.plist | grep -q '<false/>'

echo "== Install App Store Connect API key"
KEY_DIR="$HOME/.appstoreconnect/private_keys"
mkdir -p "$KEY_DIR"
printf '%s\n' "$PRIVATE_KEY" > "$KEY_DIR/AuthKey_${KEY_ID}.p8"
chmod 600 "$KEY_DIR/AuthKey_${KEY_ID}.p8"
KEY_PATH="$RUNNER_TEMP/AuthKey_${KEY_ID}.p8"
printf '%s\n' "$PRIVATE_KEY" > "$KEY_PATH"
chmod 600 "$KEY_PATH"

echo "== Archive (build $BUILD_NUMBER)"
ARCHIVE="$RUNNER_TEMP/${APP_NAME}.xcarchive"
rm -rf "$ARCHIVE"
xcodebuild archive \
  -project "$APP_NAME.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$KEY_PATH" \
  -authenticationKeyID "$KEY_ID" \
  -authenticationKeyIssuerID "$ISSUER_ID" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""
# アーカイブは署名なしで作り、エクスポート（クラウド署名）で配布用に署名する。
# AdMob は動的フレームワークを同梱しないよう、ローカルパッケージで静的リンクしている
# （同梱の UserMessagingPlatform が未署名のままだと ITMS-90035 で弾かれる）。

echo "== アプリバンドルのフォント確認（UIAppFonts と実ファイル・実名の一致）"
APP_PATH="$ARCHIVE/Products/Applications/${APP_NAME}.app"
if [ ! -d "$APP_PATH" ]; then
  echo "ERROR: アーカイブに .app が見つからない: $APP_PATH"
  exit 1
fi
if [ ! -f "$APP_PATH/DotGothic16-Regular.ttf" ]; then
  echo "ERROR: バンドルに DotGothic16-Regular.ttf がない"
  exit 1
fi
python3 - "$APP_PATH/Info.plist" "$APP_PATH" <<'PY'
import os, plistlib, sys

plist_path, app_root = sys.argv[1], sys.argv[2]
with open(plist_path, "rb") as handle:
    info = plistlib.load(handle)
fonts = info.get("UIAppFonts", [])
print("UIAppFonts:", fonts)
if "DotGothic16-Regular.ttf" not in fonts:
    print("ERROR: UIAppFonts に DotGothic16-Regular.ttf がない")
    sys.exit(1)
missing = [name for name in fonts if not os.path.exists(os.path.join(app_root, name))]
if missing:
    print("ERROR: UIAppFonts のファイルがバンドルにない:", missing)
    sys.exit(1)
print("UIAppFonts OK")

# カレンダー・リマインダーの利用目的（足りないと外部フレームワークのアクセス要求で落ちる）
usage_keys = [
    "NSCalendarsUsageDescription",
    "NSCalendarsFullAccessUsageDescription",
    "NSRemindersUsageDescription",
    "NSRemindersFullAccessUsageDescription",
]
missing_usage = [key for key in usage_keys if not str(info.get(key, "")).strip()]
if missing_usage:
    print("ERROR: 利用目的の説明が足りない:", missing_usage)
    sys.exit(1)
print("Usage descriptions OK:", ", ".join(usage_keys))
PY
"$RUNNER_TEMP/fontcheck" "$APP_PATH/DotGothic16-Regular.ttf"

echo "== ExportOptions"
EXPORT_OPTIONS="$RUNNER_TEMP/ExportOptions.plist"
rm -f "$EXPORT_OPTIONS"
plutil -create xml1 "$EXPORT_OPTIONS"
plutil -insert method -string app-store-connect "$EXPORT_OPTIONS"
plutil -insert teamID -string "$TEAM_ID" "$EXPORT_OPTIONS"
plutil -insert signingStyle -string automatic "$EXPORT_OPTIONS"
plutil -insert destination -string export "$EXPORT_OPTIONS"
plutil -insert manageAppVersionAndBuildNumber -bool false "$EXPORT_OPTIONS"
plutil -insert uploadSymbols -bool true "$EXPORT_OPTIONS"
plutil -insert stripSwiftSymbols -bool true "$EXPORT_OPTIONS"
plutil -lint "$EXPORT_OPTIONS"

echo "== Export IPA (cloud signing)"
EXPORT_DIR="$RUNNER_TEMP/export"
rm -rf "$EXPORT_DIR"
mkdir -p "$EXPORT_DIR"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$EXPORT_OPTIONS" \
  -exportPath "$EXPORT_DIR" \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$KEY_PATH" \
  -authenticationKeyID "$KEY_ID" \
  -authenticationKeyIssuerID "$ISSUER_ID"

IPA=$(ls -1 "$EXPORT_DIR"/*.ipa | head -n 1)
test -n "$IPA"
echo "IPA: $IPA"
unzip -p "$IPA" "Payload/*.app/Info.plist" > "$RUNNER_TEMP/ipa-info.plist" || true
plutil -extract CFBundleIdentifier raw -o - "$RUNNER_TEMP/ipa-info.plist" || true
plutil -extract CFBundleShortVersionString raw -o - "$RUNNER_TEMP/ipa-info.plist" || true
plutil -extract CFBundleVersion raw -o - "$RUNNER_TEMP/ipa-info.plist" || true

echo "== Bundled font and assets check"
unzip -l "$IPA" | grep -q "Payload/${APP_NAME}.app/DotGothic16-Regular.ttf" \
  || { echo "ERROR: DotGothic16-Regular.ttf is not in the app bundle"; exit 1; }
unzip -l "$IPA" | grep -q "Payload/${APP_NAME}.app/Assets.car" \
  || { echo "ERROR: Assets.car is not in the app bundle"; exit 1; }
echo "DotGothic16-Regular.ttf / Assets.car: OK"

echo "== Upload to TestFlight"
xcrun altool --upload-app -f "$IPA" -t ios \
  --apiKey "$KEY_ID" --apiIssuer "$ISSUER_ID" --output-format json

# ---------------------------------------------------------------------------
# シミュレータで実際に起動してスクリーンショットを撮り、レイアウト崩れ
# （タブバーが画面縦いっぱいに伸びて中身が潰れる build 13 の不具合）を自動検出する。
# アップロード完了後の確認なので、失敗してもビルド自体は失敗させない。
# ---------------------------------------------------------------------------
echo "== Simulator smoke screenshot"
set +e
SMOKE_DIR="$RUNNER_TEMP/smoke"
rm -rf "$SMOKE_DIR"
mkdir -p "$SMOKE_DIR"
SIM_DD="$RUNNER_TEMP/simdd"
if xcodebuild build -project "$APP_NAME.xcodeproj" -scheme "$SCHEME" -configuration Debug \
     -destination 'generic/platform=iOS Simulator' -derivedDataPath "$SIM_DD" \
     CODE_SIGNING_ALLOWED=NO > "$SMOKE_DIR/sim-build.log" 2>&1; then
  SIM_APP=$(find "$SIM_DD/Build/Products/Debug-iphonesimulator" -maxdepth 1 -name "${APP_NAME}.app" | head -n 1)
  echo "sim app: ${SIM_APP:-not found}"
  UDID=$(xcrun simctl list devices available --json | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; c=[x for v in d.values() for x in v if x.get("isAvailable") and x.get("name","").startswith("iPhone")]; print(c[0]["udid"] if c else "")')
  echo "simulator: ${UDID:-none}"
  if [ -n "$SIM_APP" ] && [ -n "$UDID" ]; then
    xcrun simctl boot "$UDID" 2>/dev/null || true
    xcrun simctl bootstatus "$UDID" -b >/dev/null 2>&1 || true
    xcrun simctl install "$UDID" "$SIM_APP" && \
      xcrun simctl launch "$UDID" com.shodai4.oildryingnavi && \
      sleep 10 && \
      xcrun simctl io "$UDID" screenshot "$SMOKE_DIR/shot.png"
    if [ -f "$SMOKE_DIR/shot.png" ]; then
      python3 -m pip install --quiet --disable-pip-version-check --user --break-system-packages pillow >/dev/null 2>&1 \
        || python3 -m pip install --quiet --disable-pip-version-check pillow >/dev/null 2>&1 || true
      python3 - "$SMOKE_DIR/shot.png" <<'PY'
import sys

try:
    from PIL import Image
except Exception as error:  # noqa: BLE001
    print("LAYOUT CHECK SKIP: pillow なし", error)
    sys.exit(0)

image = Image.open(sys.argv[1]).convert("RGB")
width, height = image.size
pixels = image.load()
print(f"screenshot: {width}x{height}")

top = image.crop((0, 0, width, int(height * 0.65)))
colors = top.getcolors(maxcolors=400000) or []
print(f"top 65% distinct colors: {len(colors)}")

def is_frame(pixel):
    return sum(pixel) < 520

columns = list(range(0, width, 4))
full_rows = []
for y in range(height):
    if all(is_frame(pixels[x, y]) for x in columns):
        full_rows.append(y)

if full_rows:
    print(f"full-width frame rows: first={full_rows[0]} last={full_rows[-1]} (screen height {height})")
else:
    print("full-width frame rows: none")

ok = True
if len(colors) < 40:
    print("LAYOUT CHECK: FAIL（上部がほぼ単色＝中身が描かれていない）")
    ok = False
if not full_rows or full_rows[0] < height * 0.70:
    print("LAYOUT CHECK: FAIL（タブバーが画面全体に伸びている可能性）")
    ok = False
if ok:
    print(f"LAYOUT CHECK: PASS（タブバー上端 y={full_rows[0]} / 画面下端から {height - full_rows[0]}px）")
PY
      sips -s format jpeg -Z 360 -s formatOptions 45 "$SMOKE_DIR/shot.png" --out "$SMOKE_DIR/shot-small.jpg" >/dev/null 2>&1
      if [ -f "$SMOKE_DIR/shot-small.jpg" ]; then
        echo "--- screenshot (base64 jpeg) ---"
        base64 -i "$SMOKE_DIR/shot-small.jpg" | fold -w 600 | sed 's/^/SHOT64: /'
        echo "--- end screenshot ---"
      fi

      # 端末がダークモードでも地色が暗くならないか（build 15 の暗背景不具合の再発防止）
      echo "== Dark appearance check（シミュレータをダークモードにして起動）"
      xcrun simctl terminate "$UDID" com.shodai4.oildryingnavi >/dev/null 2>&1 || true
      xcrun simctl ui "$UDID" appearance dark >/dev/null 2>&1 || true
      xcrun simctl launch "$UDID" com.shodai4.oildryingnavi >/dev/null 2>&1 || true
      sleep 8
      xcrun simctl io "$UDID" screenshot "$SMOKE_DIR/dark.png" >/dev/null 2>&1 || true
      xcrun simctl ui "$UDID" appearance light >/dev/null 2>&1 || true
      if [ -f "$SMOKE_DIR/dark.png" ]; then
        python3 - "$SMOKE_DIR/dark.png" <<'PY'
import sys

try:
    from PIL import Image
except Exception as error:  # noqa: BLE001
    print("DARK APPEARANCE CHECK SKIP: pillow なし", error)
    sys.exit(0)

image = Image.open(sys.argv[1]).convert("RGB")
width, height = image.size
pixels = image.load()
samples = [
    (pixels[x, y], (x, y))
    for x in (6, width // 2, width - 6)
    for y in (int(height * 0.45), int(height * 0.75), int(height * 0.95))
]
brightness = [sum(pixel) / 3 for pixel, _ in samples]
average = sum(brightness) / len(brightness)
print(f"dark screenshot: {width}x{height} average brightness {average:.1f}")
for pixel, (x, y) in samples:
    print(f"  ({x},{y}) {pixel}")
if average < 200:
    print("DARK APPEARANCE CHECK: FAIL（ダークモードで背景が暗くなる）")
    sys.exit(1)
print("DARK APPEARANCE CHECK: PASS（ダークモードでもレトロクリームの地色）")
PY
        sips -s format jpeg -Z 360 -s formatOptions 45 "$SMOKE_DIR/dark.png" --out "$SMOKE_DIR/dark-small.jpg" >/dev/null 2>&1
        if [ -f "$SMOKE_DIR/dark-small.jpg" ]; then
          echo "--- dark screenshot (base64 jpeg) ---"
          base64 -i "$SMOKE_DIR/dark-small.jpg" | fold -w 600 | sed 's/^/DARK64: /'
          echo "--- end dark screenshot ---"
        fi
      else
        echo "DARK APPEARANCE CHECK SKIP: ダークモードのスクリーンショットが取れなかった"
      fi
    else
      echo "SIMULATOR SMOKE: screenshot が取れなかった"
    fi
  else
    echo "SIMULATOR SMOKE: シミュレータか .app が見つからない"
  fi
else
  echo "SIMULATOR SMOKE: シミュレータ向けビルドに失敗（TestFlight 配信には影響なし）"
  tail -20 "$SMOKE_DIR/sim-build.log"
fi
set -e

echo "== Done: build $BUILD_NUMBER uploaded"
