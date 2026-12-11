import SwiftUI
import UIKit
import GoogleMobileAds

/// 画面の一番下に置く AdMob バナー。高さは 50pt 固定で、縦に伸びないようにする。
struct BannerAdView: UIViewRepresentable {
    /// 下タブの下に足す高さ。必ず有限値にする（縦に伸びる不具合の再発防止）。
    static let height: CGFloat = 50
    static let adUnitID = "ca-app-pub-5739782559889389/1854495260"

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = Self.adUnitID
        banner.rootViewController = Self.rootViewController
        banner.backgroundColor = UIColor(Retro.panel)
        // 広告IDが未設定なら読み込みは呼ばない（SDK の初期化前でも安全に置ける）。
        if AdBootstrap.isConfigured {
            banner.load(Request())
        }
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        if uiView.rootViewController == nil {
            uiView.rootViewController = Self.rootViewController
        }
    }

    /// バナーを出す元の画面。SwiftUI のウィンドウの根から引く。
    private static var rootViewController: UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
    }
}
