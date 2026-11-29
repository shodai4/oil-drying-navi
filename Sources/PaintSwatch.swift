import Foundation

// 絵具カタログの色見本（画面表示用）。
// ホルベイン公式カタログ HA-2611 には色の数値（RGB）が載っていないため、
// 使用顔料（C.I. 名）ごとの代表色から近似色を作る。写真と厳密には一致しない。
// 先頭の顔料を濃いめ（60%）に、残りを均等に混ぜて、混色の雰囲気を出す。

enum PaintSwatch {
    /// C.I. 名 → 代表色（0xRRGGBB）。
    private static let pigmentColors: [String: Int] = [
        "PR177": 0xB02A3C, // クリムソン レーキ
        "PR254": 0xD8232A, // ピロール レッド
        "PR122": 0xB01E5B, // キナクリドン マゼンタ
        "PR188": 0xC6413C, // ナフトール レッド
        "PR106": 0xC0392B, // バーミリオン
        "PR101": 0x8C3B2A, // 酸化鉄（インデアン レッド）
        "PR108": 0xD02A1E, // カドミウム レッド
        "PR83": 0x8B1A2B, // アリザリン クリムソン
        "PV19": 0x8C2A54, // キナクリドン レッド（紫寄り）
        "PV23": 0x4B2A62, // ジオキサジン バイオレット
        "PV15": 0x5A4A7E, // ウルトラマリン バイオレット
        "PV47": 0x6E3E7A, // コバルト バイオレット
        "BV10": 0x7B4FA0, // ブリリアント バイオレット
        "PB15": 0x0E4C83, // フタロ ブルー
        "PB29": 0x2B4C9B, // ウルトラマリン
        "PB28": 0x2C5AA0, // コバルト ブルー
        "PB35": 0x3C7FB8, // セルリアン ブルー
        "PB27": 0x16304F, // プルシャン ブルー
        "PB60": 0x1B3B6F, // インダンスレン ブルー
        "PG7": 0x00654B, // フタロ グリーン
        "PG17": 0x2E5E3A, // オキサイド オブ クロミウム
        "PG18": 0x1F6A5A, // ビリジャン
        "PG23": 0x4E6B4A, // テール ベルト
        "PG50": 0x4C8F7A, // コバルト グリーン
        "PY35": 0xF2B01E, // カドミウム イエロー
        "PY42": 0xC08A34, // イエロー オーカー
        "PY151": 0xF5C400, // ベンズイミダゾロン イエロー
        "PY139": 0xF7D117, // イソインドリン イエロー
        "PY184": 0xF9DE33, // ビスマス イエロー
        "PY154": 0xF6D21A, // ベンズイミダゾロン イエロー
        "PY110": 0xE8A21B, // イソインドリノン イエロー
        "PY150": 0xE5B93E, // ニッケル アゾ イエロー
        "PY119": 0xE3A83B,
        "PY128": 0xEFC53E, // ポリアゾ イエロー
        "PY138": 0xF2D63B, // キノフタロン イエロー
        "PY40": 0xE8C22A, // オーレオリン
        "PY17": 0xF4C943,
        "PY53": 0xE6DE7A, // ニッケル チタン イエロー
        "PO20": 0xE87722, // カドミウム オレンジ
        "PO73": 0xE2542A, // ピロール オレンジ
        "PBr7": 0x6E3B22, // ロー／バーント アンバー・シェンナ
        "PBr25": 0x7A4B2A, // セピア
        "PBk7": 0x1C1C1C, // カーボン ブラック
        "PBk6": 0x1E1E1E, // ランプ ブラック
        "PBk9": 0x232323, // アイボリ ブラック
        "PBk11": 0x2A2522, // マルス ブラック
        "PBk31": 0x1F2A25, // ペリレン ブラック
        "PBk1": 0x2C2A28, // ピーチ ブラック
        "PW6": 0xF7F5EC, // チタニウム ホワイト
        "PW20": 0xFAF8F1, // シルバー ホワイト
        "PM1": 0xB9BCC0, // 金属顔料（ゴールド・シルバー）
        "岩絵具": 0x9C7B4E // アンティークカラー（岩絵具名の色）
    ]

    /// 岩絵具名から色を決めるアンティークカラーの個別色。
    private static let antiqueColors: [String: Int] = [
        "H181": 0x9E3E32, // アンティーク レッド
        "H183": 0xC9A24A, // アンティーク イエロー No.1
        "H184": 0xD9B45C, // アンティーク イエロー No.2
        "H185": 0x6F7A4A, // アンティーク グリーン
        "H187": 0x3E5A7A, // アンティーク ブルー No.1
        "H188": 0x4C6B8C, // アンティーク ブルー No.2
        "H189": 0x5C7C9A // アンティーク ブルー No.3
    ]

    /// 金属色（ゴールド・シルバー）。
    private static let metallicColors: [String: Int] = [
        "H190": 0xC9A227, // ゴールド
        "H191": 0xB9BCC0 // シルバー
    ]

    /// 色の系統（家族）ごとの代替色。顔料が引けないときだけ使う。
    private static let familyColors: [String: Int] = [
        "赤": 0xB23A3A,
        "橙": 0xD2702A,
        "黄": 0xD9B23C,
        "緑": 0x4F7A4A,
        "青": 0x2F5C97,
        "紫": 0x6E4A7A,
        "茶・黒": 0x5A4030,
        "灰": 0x8A8580,
        "金・銀": 0xC0A05A,
        "アンティーク": 0x9C7B4E
    ]

    /// 0xRRGGBB を `RRGGBB` の文字列にする。
    static func hexText(_ value: Int) -> String {
        String(format: "%06X", value & 0xFFFFFF)
    }

    /// 絵具1色の見本色。
    static func rgb(for paint: HolbeinCatalog.Paint) -> (r: Double, g: Double, b: Double) {
        rgb(fromValue: colorValue(for: paint))
    }

    /// 絵具1色の見本色（`RRGGBB`）。
    static func hex(for paint: HolbeinCatalog.Paint) -> String {
        hexText(colorValue(for: paint))
    }

    static func colorValue(for paint: HolbeinCatalog.Paint) -> Int {
        if let metallic = metallicColors[paint.id] {
            return metallic
        }
        if let antique = antiqueColors[paint.id] {
            return antique
        }

        let pairs: [(name: String, value: Int)] = paint.pigments.compactMap { name in
            pigmentColors[name].map { (name, $0) }
        }
        guard let first = pairs.first else {
            return familyColors[paint.family] ?? 0x8A8580
        }
        if pairs.count == 1 { return first.value }

        // 白が入るときは白を多め（55%）に。そうでなければ先頭の顔料を60%に。
        var weights = [Double](repeating: 0, count: pairs.count)
        let whiteNames: Set<String> = ["PW6", "PW20"]
        if let whiteIndex = pairs.firstIndex(where: { whiteNames.contains($0.name) }) {
            weights[whiteIndex] = 0.55
            let rest = 0.45 / Double(pairs.count - 1)
            for index in weights.indices where index != whiteIndex {
                weights[index] = rest
            }
        } else {
            weights[0] = 0.6
            let rest = 0.4 / Double(pairs.count - 1)
            for index in 1..<weights.count {
                weights[index] = rest
            }
        }

        var red = 0.0
        var green = 0.0
        var blue = 0.0
        for (index, pair) in pairs.enumerated() {
            red += weights[index] * channel(pair.value, 16)
            green += weights[index] * channel(pair.value, 8)
            blue += weights[index] * channel(pair.value, 0)
        }
        return (Int(red.rounded()) << 16) | (Int(green.rounded()) << 8) | Int(blue.rounded())
    }

    private static func rgb(fromValue value: Int) -> (r: Double, g: Double, b: Double) {
        (channel(value, 16) / 255, channel(value, 8) / 255, channel(value, 0) / 255)
    }

    private static func channel(_ value: Int, _ shift: Int) -> Double {
        Double((value >> shift) & 0xFF)
    }
}

extension HolbeinCatalog {
    /// 品番（H001 など）から絵具を引く。
    static func paint(id: String) -> Paint? {
        all.first { $0.id == id }
    }
}
