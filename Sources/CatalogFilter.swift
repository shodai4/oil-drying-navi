import Foundation

/// 絵具カタログの絞り込み。公式カタログの乾燥区分（Ⅰ〜Ⅳ）を3つにまとめる。
/// Ⅰ（2日前後）＝速乾、Ⅱ・Ⅲ（3〜4日前後）＝ふつう、Ⅳ（5日前後）＝遅乾。
enum DryingFilter: String, CaseIterable, Identifiable {
    case all
    case fast
    case normal
    case slow

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "すべて"
        case .fast: return "速乾"
        case .normal: return "ふつう"
        case .slow: return "遅乾"
        }
    }

    func matches(_ paint: HolbeinCatalog.Paint) -> Bool {
        switch self {
        case .all: return true
        default: return DryingFilter.category(for: paint) == self
        }
    }

    static func category(for paint: HolbeinCatalog.Paint) -> DryingFilter {
        switch paint.dryingClass {
        case "Ⅰ": return .fast
        case "Ⅳ": return .slow
        default: return .normal
        }
    }

    static func label(for paint: HolbeinCatalog.Paint) -> String {
        category(for: paint).label
    }
}

/// 絵具図鑑の並び順。
enum CatalogSort: String, CaseIterable, Identifiable {
    case family
    case fast
    case slow

    var id: String { rawValue }

    var label: String {
        switch self {
        case .family: return "系統順"
        case .fast: return "乾き速い順"
        case .slow: return "乾き遅い順"
        }
    }

    func sorted(_ colors: [HolbeinCatalog.Paint]) -> [HolbeinCatalog.Paint] {
        switch self {
        case .family:
            return colors
        case .fast:
            return colors.sorted { lhs, rhs in
                lhs.dryingDays == rhs.dryingDays ? lhs.name < rhs.name : lhs.dryingDays < rhs.dryingDays
            }
        case .slow:
            return colors.sorted { lhs, rhs in
                lhs.dryingDays == rhs.dryingDays ? lhs.name < rhs.name : lhs.dryingDays > rhs.dryingDays
            }
        }
    }
}
