import Foundation

// マスコット「うるまる」の表情。画像は Assets.xcassets の
// `urumaru_<rawValue>.imageset`（96×96px・背景透過）に置く。
// SwiftUI を含まないので、自己テスト（scripts/selftest）からも検証できる。

enum UrumaruFace: String, CaseIterable {
    case base
    case happy
    case angry
    case sad
    case fun
    case sleep
    case surprised
    case think
    case cheer

    /// アセットカタログの画像名。
    var assetName: String { "urumaru_\(rawValue)" }

    /// 3×3シートの並び順（0〜8）。テストで順番を確認する。
    var sheetIndex: Int {
        switch self {
        case .base: return 0
        case .happy: return 1
        case .angry: return 2
        case .sad: return 3
        case .fun: return 4
        case .sleep: return 5
        case .surprised: return 6
        case .think: return 7
        case .cheer: return 8
        }
    }

    var japaneseName: String {
        switch self {
        case .base: return "基本"
        case .happy: return "喜"
        case .angry: return "怒"
        case .sad: return "哀"
        case .fun: return "楽"
        case .sleep: return "寝"
        case .surprised: return "驚"
        case .think: return "考"
        case .cheer: return "応援"
        }
    }

    var accessibilityLabel: String { "うるまる（\(japaneseName)）" }

    /// 診断結果に合わせて表情を選ぶ。
    /// - 乾ききった → 喜
    /// - 亀裂リスク → 驚
    /// - 通知を予約済み → 応援
    /// - 14日以上 → 怒（遅すぎ）
    /// - 10日以上 → 哀
    /// - 6日以上 → 考
    /// - 2日以内 → 楽（早い）
    /// - まだ乾きはじめ → 寝
    /// - それ以外 → 基本
    static func face(progress: Double, touchDays: Int, hasReminder: Bool, hasCrackRisk: Bool) -> UrumaruFace {
        if progress >= 1.0 { return .happy }
        if hasCrackRisk { return .surprised }
        if hasReminder { return .cheer }
        if touchDays >= 14 { return .angry }
        if touchDays >= 10 { return .sad }
        if touchDays >= 6 { return .think }
        if touchDays <= 2 { return .fun }
        if progress < 0.34 { return .sleep }
        return .base
    }
}
