// swift-tools-version:5.7
import PackageDescription

// AdMob 本体（静的フレームワーク）だけをリンクするためのローカルパッケージ。
//
// 公式の swift-package-manager-google-mobile-ads は、同意取得用の
// UserMessagingPlatform（動的フレームワーク）も一緒に抱き込む。
// そのフレームワークはアプリ内に埋め込まれるため、署名を切ったアーカイブでは
// 未署名のまま残り、TestFlight へのアップロードが ITMS-90035（Invalid Signature）で弾かれる。
// このアプリは UMP の API を使わないので、AdMob 本体だけを直接リンクする。
let package = Package(
    name: "GoogleMobileAdsLocal",
    platforms: [.iOS(.v13)],
    products: [
        .library(name: "GoogleMobileAds", targets: ["GoogleMobileAds"])
    ],
    targets: [
        .binaryTarget(
            name: "GoogleMobileAds",
            url: "https://dl.google.com/googleadmobadssdk/f2c09c60ee331ce0/googlemobileadsios-spm-11.13.0.zip",
            checksum: "f2c09c60ee331ce029f563304ad73a481d57ace0d4bc11ce33a2bf59497c59bf"
        )
    ]
)
