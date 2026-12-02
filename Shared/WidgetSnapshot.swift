import Foundation

/// ホーム画面ウィジェットに渡す、いちばん近い乾燥中の作品の状態。
/// アプリ本体とウィジェット拡張の両方に含めて使う（App Group の UserDefaults 経由）。
struct WidgetSnapshot: Codable {
    var title: String
    var remainingDays: Int
    var dueText: String
    var progress: Double
    var faceAsset: String

    /// アプリとウィジェットで共有する App Group。
    static let appGroup = "group.com.shodai4.oildryingnavi"
    static let storageKey = "oil-drying-widget-snapshot.v1"

    static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroup)
    }

    /// プレビュー・プレースホルダー用の見本。
    static let sample = WidgetSnapshot(
        title: "風景画 S0号",
        remainingDays: 2,
        dueText: "12月5日（金）",
        progress: 0.45,
        faceAsset: "urumaru_base"
    )

    static func load() -> WidgetSnapshot? {
        guard let data = sharedDefaults?.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        WidgetSnapshot.sharedDefaults?.set(data, forKey: WidgetSnapshot.storageKey)
    }

    static func clear() {
        sharedDefaults?.removeObject(forKey: storageKey)
    }
}
