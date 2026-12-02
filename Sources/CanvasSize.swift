import Foundation

// 作品のサイズ（画布の形と号数）と、作品名への反映。
// SwiftUI を含まないので、記録の保存形式や自己テストからも同じ規則を使える。

/// 画布の形。SM（サムホール）だけ号数を持たない。
enum CanvasShape: String, CaseIterable, Identifiable {
    case f = "F"
    case p = "P"
    case m = "M"
    case s = "S"
    case sm = "SM"

    var id: String { rawValue }
    var needsNumber: Bool { self != .sm }
    var menuTitle: String { self == .sm ? "SM（サムホール）" : rawValue }
}

enum CanvasSize {
    /// 日本でよく使う号数（0〜100号のうち実用的なもの）。
    static let numbers = [0, 1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20, 25, 30, 40, 50, 60, 80, 100]
}

/// 選んだサイズ（形と号数）。
struct SizeChoice: Equatable {
    let shape: CanvasShape
    let number: Int?

    init(shape: CanvasShape, number: Int?) {
        self.shape = shape
        self.number = number
    }

    init?(token: String) {
        if token.hasPrefix("SM") {
            self.init(shape: .sm, number: nil)
            return
        }
        guard let first = token.first,
              let shape = CanvasShape(rawValue: String(first)) else { return nil }
        let digits = token.compactMap(\.wholeNumberValue)
        guard !digits.isEmpty else { return nil }
        self.init(shape: shape, number: digits.reduce(0) { $0 * 10 + $1 })
    }

    /// 作品名に入れる表記（例: F4号 / SM）。
    var token: String {
        guard let number, shape.needsNumber else { return shape.rawValue }
        return "\(shape.rawValue)\(number)号"
    }
}

/// 作品名の中のサイズ表記（例: F4号 / S 0号 / SM）を見つけて差し替える。
enum SizeNotation {
    private static let regex = try! NSRegularExpression(
        pattern: "(?<![A-Za-z])(?:SM(?![A-Za-z])|[FPSM][ 　]?[0-9０-９]+号)"
    )

    static func token(in text: String) -> String? {
        guard let match = firstMatch(in: text) else { return nil }
        return String(text[match])
    }

    /// サイズ表記を抜いた、作品名そのもの。
    static func namePart(of text: String) -> String {
        var result = text
        if let match = firstMatch(in: result) {
            result.removeSubrange(match)
        }
        result = result.replacingOccurrences(of: "[ 　]{2,}", with: " ", options: .regularExpression)
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// サイズ表記があればそこを差し替え、なければ末尾に足す。nil なら表記だけを取り除く。
    static func replacing(in text: String, with token: String?) -> String {
        guard let match = firstMatch(in: text) else {
            guard let token else { return text }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? token : "\(trimmed) \(token)"
        }
        var result = text
        result.replaceSubrange(match, with: token ?? "")
        result = result.replacingOccurrences(of: "[ 　]{2,}", with: " ", options: .regularExpression)
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func firstMatch(in text: String) -> Range<String.Index>? {
        let full = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: full) else { return nil }
        return Range(match.range, in: text)
    }
}
