#!/usr/bin/env bash
# 油絵乾燥ナビ: GitHub Actions から App Store Connect(TestFlight) へ配信する。
# 必要な Secrets: APP_STORE_CONNECT_KEY_ID / APP_STORE_CONNECT_ISSUER_ID /
#                 APP_STORE_CONNECT_PRIVATE_KEY(p8の中身) / APPLE_TEAM_ID
set -euo pipefail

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

# プライバシーマニフェスト（UserDefaults の理由コード）がバンドルに入っているか
privacy = os.path.join(app_root, "PrivacyInfo.xcprivacy")
if not os.path.exists(privacy):
    print("ERROR: PrivacyInfo.xcprivacy がアプリにない")
    sys.exit(1)
with open(privacy, "rb") as handle:
    manifest = plistlib.load(handle)
reasons = [
    reason
    for item in manifest.get("NSPrivacyAccessedAPITypes", [])
    for reason in item.get("NSPrivacyAccessedAPITypeReasons", [])
]
if "CA92.1" not in reasons:
    print("ERROR: UserDefaults の理由コード CA92.1 がない:", reasons)
    sys.exit(1)
widget_manifest = os.path.join(app_root, "PlugIns", "OilDryingNaviWidget.appex", "PrivacyInfo.xcprivacy")
if not os.path.exists(widget_manifest):
    print("ERROR: ウィジェットに PrivacyInfo.xcprivacy がない")
    sys.exit(1)
print("Privacy manifests OK:", reasons)
PY
"$RUNNER_TEMP/fontcheck" "$APP_PATH/DotGothic16-Regular.ttf"

echo "== Release 構成の初回起動チェック（落ちたら TestFlight へ上げない）"
bash scripts/simulate-release-check.sh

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

echo "== Done: build $BUILD_NUMBER uploaded"
