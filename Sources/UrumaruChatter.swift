import Foundation

// うるまるが話すひとこと。
// トップページ（作品一覧）でキャラクターをさわると、表情といっしょに切り替わる。
// SwiftUI を含まないので、自己テストから文言・表情・フォントの収録文字を検証できる。
//
// 文字は DotGothic16 に収録されているものだけを使い、1 つ 2〜3 行に収まる長さにする。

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
        UrumaruLine("リンシードは、空気にふれると固まるんだ。ふたはすぐ閉めてね。", .fun),
        UrumaruLine("白と黒は乾きがおそいよ。重ねるときは、気長に待とう。", .think),
        UrumaruLine("厚塗りは表面だけ先に乾く。中はまだ、やわらかいんだ。", .surprised),
        UrumaruLine("寒い日と雨の日は、乾きがゆっくりになるよ。", .sad),
        UrumaruLine("直射日光は絵具をあせさせる。風通しのいい日陰がいいね。", .think),
        UrumaruLine("筆は使ったらすぐ洗おう。乾くと落ちにくくなるよ。", .happy),
        UrumaruLine("登録してくれたら、乾く日をいっしょに数えるよ。", .cheer),
        UrumaruLine("ニスは完全乾燥のあと。あせらず、いこうね。", .base),
        UrumaruLine("今日も一枚、おつかれさま。えらい！", .happy),
        UrumaruLine("作品名はあとから変えられるよ。気楽にどうぞ。", .fun)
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
