import Foundation

// うるまるが話すひとこと。
// トップページ（作品一覧）でキャラクターをさわると、表情といっしょに切り替わる。
// SwiftUI を含まないので、自己テストから文言・表情・フォントの収録文字を検証できる。
//
// 文字は DotGothic16 に収録されているものだけを使い、パネル1行に収まる長さにする。

struct UrumaruLine: Equatable {
    let text: String
    let face: UrumaruFace

    init(_ text: String, _ face: UrumaruFace) {
        self.text = text
        self.face = face
    }
}

enum UrumaruChatter {
    /// さわるたびに順番に切り替える（一周するまで同じセリフは出ない）。
    static let lines: [UrumaruLine] = [
        UrumaruLine("リンシードは空気で固まるよ。", .fun),
        UrumaruLine("白と黒は乾きがおそいよ。", .think),
        UrumaruLine("厚塗りは中がまだやわらかい。", .surprised),
        UrumaruLine("雨の日は乾きがゆっくりだよ。", .sad),
        UrumaruLine("直射日光は色をあせさせる。", .think),
        UrumaruLine("筆は使ったらすぐ洗おう。", .happy),
        UrumaruLine("乾く日をいっしょに数えるよ。", .cheer),
        UrumaruLine("ニスは完全乾燥のあとだよ。", .base),
        UrumaruLine("今日も一枚、おつかれさま。", .happy),
        UrumaruLine("名前はあとから変えられるよ。", .fun)
    ]

    /// 前回の番号の次を返す。一周するまで同じセリフにならない。
    static func nextIndex(after current: Int?, count: Int = lines.count) -> Int {
        guard count > 0 else { return 0 }
        guard let current, current >= 0, current < count else { return 0 }
        return (current + 1) % count
    }

    static func line(at index: Int?) -> UrumaruLine? {
        guard let index, lines.indices.contains(index) else { return nil }
        return lines[index]
    }
}
