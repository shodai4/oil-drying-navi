import SwiftUI
import UserNotifications

@main
struct OilDryingNaviApp: App {
    init() {
        // Info.plist の UIAppFonts に加えて、起動時にも明示的に登録する。
        // 登録できた実際の PostScript 名が Retro.fontName に反映される。
        BundledFont.registerBundledFonts()
        // アプリを開いたままでも通知が出るようにする（予約の確認用）。
        NotificationPresenter.shared.activate()
        // AdMob の初期化は最初の画面が出てから（ContentView の task）行う。
        // 起動直後の処理を増やさないための分離。
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                // 端末がダークモードでも、レトロクリームの地色と濃いインクのまま表示する。
                .preferredColorScheme(.light)
        }
    }
}

/// フォアグラウンドでも通知をバナーで出す小さな代理人。
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationPresenter()

    func activate() {
        UNUserNotificationCenter.current().delegate = self
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
