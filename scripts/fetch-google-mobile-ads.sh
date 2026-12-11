#!/usr/bin/env bash
# AdMob の静的フレームワークを取得する。
#
# SwiftPM のパッケージとして入れると、フレームワークがアプリ内（Frameworks/）に
# 埋め込まれる。署名を切って作るアーカイブではその中身が未署名のまま残り、
# TestFlight へのアップロードが ITMS-90035（Invalid Signature）で弾かれる。
# ここでは xcframework を直接ダウンロードし、静的リンク（embed なし）で使う。
set -euo pipefail

VERSION="13.13.0"
CHECKSUM="9721b8258709181c07ccb886f1acb60d2675e56992f70ef0780161ef2cee555b"
URL="https://dl.google.com/googleadmobadssdk/9721b8258709181c/googlemobileadsios-spm-${VERSION}.zip"
DEST="Vendor/GoogleMobileAds.xcframework"

if [ -d "$DEST" ]; then
  echo "GoogleMobileAds.xcframework: 取得済み"
  exit 0
fi

mkdir -p Vendor
ZIP="$(mktemp -t googlemobileads).zip"
curl -fsSL "$URL" -o "$ZIP"
echo "${CHECKSUM}  ${ZIP}" | shasum -a 256 -c -
unzip -q "$ZIP" -d Vendor
rm -f "$ZIP"
test -d "$DEST"
echo "GoogleMobileAds.xcframework: 展開しました（${VERSION}）"
