import UIKit
import GoogleMobileAds

// 作品を登録したあとに出す AdMob のインタースティシャル。
// 初回は出さず、2回登録するごとに1回だけ。ロード済みのときだけ出して、
// 読み込み待ちで結果画面を遅らせない。閉じたら次の1本を読み込んでおく。
final class InterstitialAdManager: NSObject, FullScreenContentDelegate {
    static let shared = InterstitialAdManager()

    /// 登録後インタースティシャル（AdMob で作成済みのユニット）。
    static let adUnitID = "ca-app-pub-5739782559889389/2871213405"

    private let counter: RegistrationCounter
    private var interstitial: InterstitialAd?
    private var isLoading = false
    private var isPresenting = false

    init(counter: RegistrationCounter = RegistrationCounter()) {
        self.counter = counter
        super.init()
    }

    /// アプリ起動時と広告を閉じたあとに、次の1本を先に読み込んでおく。
    func preload() {
        guard interstitial == nil, !isLoading, !isPresenting else { return }
        guard AdBootstrap.isConfigured else { return }
        isLoading = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.isLoading = false }
            do {
                let ad = try await InterstitialAd.load(with: Self.adUnitID, request: Request())
                ad.fullScreenContentDelegate = self
                self.interstitial = ad
            } catch {
                // 圏外などで読み込めないときは、次の機会に任せる。
            }
        }
    }

    /// 作品を登録したときに呼ぶ。ロード済みなら、結果画面に切り替わってから出す。
    func registrationCompleted() {
        let count = counter.countUp()
        guard RegistrationCounter.showsAd(afterRegistration: count) else {
            // 出さない回でも、次の回に備えて読み込んでおく。
            preload()
            return
        }
        guard interstitial != nil, !isPresenting else {
            // 圏外などでまだ読み込めていないときは、待たせずに結果画面をそのまま見せる。
            preload()
            return
        }
        // 画面の切り替わりが終わってから、最前面の画面から出す。
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            self?.presentIfReady()
        }
    }

    private func presentIfReady() {
        guard !isPresenting, let ad = interstitial, let root = Self.topViewController() else { return }
        isPresenting = true
        ad.present(fromRootViewController: root)
    }

    // MARK: 広告が閉じた・出せなかったとき

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        isPresenting = false
        interstitial = nil
        preload()
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        isPresenting = false
        interstitial = nil
        preload()
    }

    /// いま最前面の画面（シートの中まで見る）。
    private static func topViewController() -> UIViewController? {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        var top = window?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        if let nav = top as? UINavigationController {
            top = nav.visibleViewController ?? nav
        } else if let tab = top as? UITabBarController {
            top = tab.selectedViewController ?? tab
        }
        return top
    }
}
