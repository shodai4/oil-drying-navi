import Foundation
import GoogleMobileAds

/// AdMob の初期化。
///
/// App の `init` の中で SDK を起動すると、本体の画面が出る前の起動直後に
/// サードパーティ SDK の初期化が全部走る。最初の画面が出てから1度だけ起動する。
enum AdBootstrap {
    private static var didStart = false

    /// Info.plist の `GADApplicationIdentifier` が広告枠のIDになっているか。
    /// 空や仮の値のまま初期化すると SDK 側で例外になるため、先に確かめる。
    static var isConfigured: Bool {
        guard let appID = Bundle.main.object(forInfoDictionaryKey: "GADApplicationIdentifier") as? String else {
            return false
        }
        return appID.hasPrefix("ca-app-pub-") && appID.count > "ca-app-pub-".count
    }

    /// アプリの起動中に1度だけ呼ぶ（何度呼んでも増えない）。
    static func startOnce() {
        guard !didStart else { return }
        didStart = true
        guard isConfigured else { return }

        MobileAds.shared.start { _ in
            // 登録後インタースティシャルの1本目を先に読み込んでおく。
            DispatchQueue.main.async {
                InterstitialAdManager.shared.preload()
            }
        }
    }
}
