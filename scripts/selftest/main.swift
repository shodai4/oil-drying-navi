import Foundation

// 公式カタログ全色データと乾燥計算の自己テスト。
// CI（scripts/ci-testflight.sh）がアーカイブ前に swiftc でコンパイルして実行する。

var failures: [String] = []

func check(_ condition: Bool, _ message: String) {
    if !condition {
        failures.append(message)
    }
}

let allowedOpacity: Set<String> = ["透明", "半透明", "半不透明", "不透明"]
let allowedSeries: Set<String> = ["A", "B", "C", "D", "E", "H", "I", "L"]
let dryingDaysByClass: [String: Int] = ["Ⅰ": 2, "Ⅱ": 3, "Ⅲ": 4, "Ⅳ": 5]

let colors = HolbeinCatalog.all

check(colors.count == 107, "色数が107ではない: \(colors.count)")
check(Set(colors.map(\.id)).count == colors.count, "品番が重複している")
check(Set(colors.map(\.name)).count == colors.count, "色名が重複している")

for color in colors {
    check(dryingDaysByClass[color.dryingClass] == color.dryingDays, "乾燥区分と日数が食い違う: \(color.name)")
    check(allowedOpacity.contains(color.opacity) || color.opacity.isEmpty, "透明性が不正: \(color.name) \(color.opacity)")
    if color.opacity.isEmpty {
        check(color.name == "ゴールド" || color.name == "シルバー", "透明性が空の色: \(color.name)")
    }
    check(allowedSeries.contains(color.series), "シリーズ記号が不正: \(color.name) \(color.series)")
    check((1...4).contains(color.permanency), "耐光性の段階が不正: \(color.name)")
    check(!color.pigments.isEmpty, "使用顔料が空: \(color.name)")
    check(!color.refs20.isEmpty, "20ml の品番が空: \(color.name)")
    check(color.refs20.allSatisfy { $0.hasPrefix("H") }, "20ml の品番の形が違う: \(color.name)")
    check(HolbeinCatalog.price(size: "20ml", series: color.series) != nil, "20ml の価格がない: \(color.name)")
    check(color.traditional.isEmpty || color.isAntique, "岩絵具名が通常色についている: \(color.name)")
    check(!color.isAntique || !color.traditional.isEmpty, "アンティークカラーに岩絵具名がない: \(color.name)")
}

// 特徴的な色の中身が公式カタログと一致するか
func paint(_ name: String) -> HolbeinCatalog.Paint? {
    colors.first { $0.name == name }
}

if let red = paint("カドミウム レッド") {
    check(red.dryingClass == "Ⅳ" && red.dryingDays == 5, "カドミウム レッドの乾燥区分")
    check(red.opacity == "不透明", "カドミウム レッドの透明性")
    check(red.series == "H", "カドミウム レッドのシリーズ")
    check(red.pigments == ["PR108"], "カドミウム レッドの使用顔料")
} else {
    failures.append("カドミウム レッドがない")
}

if let vermilion = paint("バーミリオン") {
    check(vermilion.dryingDays == 4, "バーミリオンの乾燥日数")
    check(vermilion.series == "I", "バーミリオンのシリーズ")
    check(vermilion.pigments == ["PR106"], "バーミリオンの使用顔料")
}

if let crimson = paint("クリムソン レーキ") {
    check(crimson.pigments == ["PR177", "PR254"], "クリムソン レーキの使用顔料")
    check(crimson.refs10 == ["HH001"], "クリムソン レーキの10ml品番")
}

if let blue = paint("コバルト ブルー ヒュー") {
    check(blue.dryingDays == 5, "コバルト ブルー ヒューの乾燥日数")
    check(blue.needsSulfideCaution, "コバルト ブルー ヒューの混色記号N")
    check(blue.opacity == "半不透明", "コバルト ブルー ヒューの透明性")
}

if let misty = paint("ミスティ ブルー") {
    check(misty.needsSulfideCaution, "ミスティ ブルーの混色記号N")
    check(misty.pigments == ["PB29", "PW6"], "ミスティ ブルーの使用顔料")
}

let sulfideColors = colors.filter(\.needsSulfideCaution)
check(sulfideColors.count == 6, "混色記号Nの色数が6ではない: \(sulfideColors.count)")

check(colors.filter { $0.toxicity == "Co" }.count == 3, "コバルト注意（Co）の色数が3ではない")
check(colors.filter(\.isAntique).count == 7, "アンティークカラーの色数が7ではない")

// 価格（2026年11月2日現在・税込）
check(HolbeinCatalog.price(size: "20ml", series: "A") == 550, "20ml Aの価格")
check(HolbeinCatalog.price(size: "20ml", series: "B") == 605, "20ml Bの価格")
check(HolbeinCatalog.price(size: "20ml", series: "H") == 2530, "20ml Hの価格")
check(HolbeinCatalog.price(size: "20ml", series: "L") == 3300, "20ml Lの価格")
check(HolbeinCatalog.price(size: "110ml", series: "H") == 10780, "110ml Hの価格")

// 検索
check(HolbeinCatalog.search("ピロール").contains { $0.name == "ピロール レッド" }, "色名で引けない")
check(HolbeinCatalog.search("H007").contains { $0.name == "カドミウム レッド" }, "品番で引けない")
check(!HolbeinCatalog.search("PR108").isEmpty, "顔料記号で引けない")
check(HolbeinCatalog.search("存在しない色").isEmpty, "見つからない検索の結果が空でない")
check(HolbeinCatalog.search("カドミウム").count >= 8, "カドミウム系の検索結果が少ない")

// 標準条件なら公式の日数がそのまま出る
// 「使っていない」が画用液の先頭に入ったので、位置ではなく係数 1.0 の選択肢を標準とする。
let standard = DryingQuestion.allCases.map { question in
    question.options.first { $0.factor == 1.0 } ?? question.options[0]
}
let plain = DryingResult(options: standard)
check(plain.touchDays == 3, "標準条件の目安が3日ではない: \(plain.touchDays)")

if let cadmium = paint("カドミウム レッド"), let phthalo = paint("フタロ ブルー"), let crimson = paint("クリムソン レーキ") {
    // フタロ ブルーは公式Ⅰ（2日前後）、カドミウム レッドは公式Ⅳ（5日前後）
    let holbein = DryingResult(options: standard, catalogColors: [cadmium])
    check(holbein.touchDays == 5, "公式IVの色が5日にならない: \(holbein.touchDays)")
    check(holbein.conditions[2].contains("カドミウム レッド"), "条件の表示に色名がない")

    let fast = DryingResult(options: standard, catalogColors: [crimson])
    check(fast.touchDays == 2, "公式Iの色が2日にならない: \(fast.touchDays)")
    check(fast.catalogColors.count == 1, "選んだ色が残っていない")

    // 複数色は遅い色に合わせる
    let mixed = DryingResult(options: standard, catalogColors: [crimson, cadmium])
    check(mixed.touchDays == 5, "複数色で遅い色に合わない: \(mixed.touchDays)")
    check(mixed.slowestColor?.name == "カドミウム レッド", "遅い色の判定")

    // 公式値を使うときはメーカー係数を重ねない
    let adjusted = DryingResult(options: standard, catalogColors: [cadmium]).withManufacturer(.holbein)
    check(adjusted.touchDays == 5, "公式値にメーカー係数が重なっている: \(adjusted.touchDays)")

    // 厚塗りは公式値の2.5倍
    var thickOptions = standard
    thickOptions[3] = DryingQuestion.thickness.options[2]
    let thick = DryingResult(options: thickOptions, catalogColors: [phthalo])
    check(thick.touchDays == 5, "公式Iの色を厚塗りにした計算: \(thick.touchDays)")

    let thickSlow = DryingResult(options: thickOptions, catalogColors: [cadmium])
    check(thickSlow.touchDays == 13, "公式IVの色を厚塗りにした計算: \(thickSlow.touchDays)")

    // メーカー係数はカタログ色を選ばないときだけ効く
    let kusakabe = DryingResult(options: standard).withManufacturer(.kusakabe)
    check(kusakabe.touchDays == 3, "メーカー係数の計算: \(kusakabe.touchDays)")
}

// MARK: - 画面の素材（うるまる9種・ロゴ・ドット絵フォント）

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func fileData(_ relative: String) -> Data? {
    try? Data(contentsOf: root.appendingPathComponent(relative))
}

/// PNG の幅と高さ（IHDR チャンク）。
func pngSize(_ data: Data) -> (width: Int, height: Int)? {
    let signature: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
    guard data.count > 24 else { return nil }
    for (index, byte) in signature.enumerated() where data[index] != byte {
        return nil
    }
    func be32(_ offset: Int) -> Int {
        (Int(data[offset]) << 24) | (Int(data[offset + 1]) << 16)
            | (Int(data[offset + 2]) << 8) | Int(data[offset + 3])
    }
    return (be32(16), be32(20))
}

func assetPNG(_ name: String) -> Data? {
    let directory = "Resources/Assets.xcassets/\(name).imageset"
    guard let contents = fileData(directory + "/Contents.json"),
          let json = (try? JSONSerialization.jsonObject(with: contents)) as? [String: Any],
          let images = json["images"] as? [[String: Any]],
          let filename = images.first?["filename"] as? String else {
        failures.append("アセットの Contents.json が読めない: \(name)")
        return nil
    }
    guard let png = fileData(directory + "/" + filename) else {
        failures.append("アセットの PNG がない: \(name)")
        return nil
    }
    return png
}

check(UrumaruFace.allCases.count == 9, "うるまるの表情が9種ではない: \(UrumaruFace.allCases.count)")
check(Set(UrumaruFace.allCases.map(\.sheetIndex)) == Set(0...8), "3×3シートの並び順が0〜8ではない")
check(Set(UrumaruFace.allCases.map(\.assetName)).count == 9, "うるまるの画像名が重複している")

for face in UrumaruFace.allCases {
    guard let png = assetPNG(face.assetName), let size = pngSize(png) else { continue }
    check(size.width == 96 && size.height == 96, "うるまるの画像が96×96ではない: \(face.assetName) \(size.width)×\(size.height)")
}

if let logo = assetPNG("oil_logo"), let size = pngSize(logo) {
    check(size.width == 760 && size.height == 244, "タイトルロゴの画像サイズが違う: \(size.width)×\(size.height)")
}

// ドット絵フォント（DotGothic16 / SIL OFL 1.1）
if let infoData = fileData("Resources/Info.plist"),
   let plist = (try? PropertyListSerialization.propertyList(from: infoData, options: [], format: nil)) as? [String: Any] {
    let fonts = plist["UIAppFonts"] as? [String] ?? []
    check(fonts.contains("DotGothic16-Regular.ttf"), "Info.plist の UIAppFonts にドット絵フォントがない")
} else {
    failures.append("Info.plist が読めない")
}

/// 文字列を UTF-16BE のバイト列にする（フォントの name テーブル検索用）。
func utf16BE(_ text: String) -> Data {
    var bytes: [UInt8] = []
    for unit in text.utf16 {
        bytes.append(UInt8(unit >> 8))
        bytes.append(UInt8(unit & 0xFF))
    }
    return Data(bytes)
}

if let fontData = fileData("Resources/Fonts/DotGothic16-Regular.ttf") {
    check(fontData.count > 500_000, "フォントファイルが小さすぎる: \(fontData.count) bytes")
    check(fontData.prefix(2) == Data([0x00, 0x01]), "フォントファイルが TrueType ではない")
    check(fontData.range(of: utf16BE("DotGothic16")) != nil, "フォント名が見つからない")

    if let font = TrueTypeFont(data: fontData) {
        // アプリが Font.custom に渡す名前（BundledFont.fileName）と、フォントの PostScript 名を突き合わせる。
        let expected = "DotGothic16-Regular"
        check(font.name(id: 6) == expected, "PostScript名が違う: \(font.name(id: 6) ?? "なし")（期待値 \(expected)）")
        check(font.name(id: 1) == "DotGothic16", "ファミリー名が違う: \(font.name(id: 1) ?? "なし")")

        // UI で必ず出る日本語が収録されているか（収録が無いとシステムフォントに化ける）。
        let uiCharacters = "油絵乾燥ナビ作品一覧新規登録具図鑑指触目安日次の重ね塗り完全選んだ色名前設定通知予約許可時間閉戻決定"
        for character in Set(uiCharacters) {
            check(font.hasGlyph(character.unicodeScalars.first!), "フォントに文字がない: \(character)")
        }
    } else {
        failures.append("フォントの name / cmap テーブルを読めない")
    }
} else {
    failures.append("Resources/Fonts/DotGothic16-Regular.ttf がない")
}

// タブバーが縦に伸びて中身を押し潰す不具合（build 13）の再発防止。
if let contentData = fileData("Sources/ContentView.swift"), let content = String(data: contentData, encoding: .utf8) {
    check(!content.contains("safeAreaInset(edge: .bottom"), "タブバーに safeAreaInset を使うと高さが無限になり中身が潰れる")
    check(content.contains("frame(width: 1, height: dividerHeight)"), "タブバーの仕切り線に高さ指定がない（縦に伸びる）")
    check(content.contains("frame(height: barHeight)"), "タブバーに固定の高さがない")
}

if let ymlData = fileData("project.yml"), let yml = String(data: ymlData, encoding: .utf8) {
    check(yml.contains("Resources/Fonts"), "project.yml にフォントのパスがない")
} else {
    failures.append("project.yml が読めない")
}

// MARK: - 作品の記録

var jst = Calendar(identifier: .gregorian)
jst.timeZone = TimeZone(identifier: "Asia/Tokyo")!

func jstDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
    jst.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

let baseDate = jstDate(2026, 12, 1)
let record = WorkRecord(title: "風景画 S0号", result: plain, finish: .overpaint, createdAt: baseDate)
check(record.touchDays == 3, "記録の指触乾燥が3日ではない: \(record.touchDays)")
check(record.overpaintDays == 6, "記録の重ね塗りが6日ではない: \(record.overpaintDays)")
check(record.varnishDays == 180, "記録のワニスが180日ではない: \(record.varnishDays)")
check(record.dryDate(calendar: jst) == jstDate(2026, 12, 4), "指触乾燥の予定日が違う: \(record.dryDate(calendar: jst))")
check(abs(record.progress(at: jstDate(2026, 12, 2, 12), calendar: jst) - 0.5) < 0.0001, "進捗が50%にならない")
check(record.remainingDays(at: jstDate(2026, 12, 3, 12), calendar: jst) == 1, "残り1日にならない")
check(record.remainingDays(at: jstDate(2026, 12, 4), calendar: jst) == 0, "予定日当日が残り0日にならない")
check(record.progress(at: jstDate(2026, 12, 10), calendar: jst) == 1.0, "乾いたあとの進捗が100%にならない")
check(record.titleText == "風景画 S0号", "作品名の表示")

if let cadmium = paint("カドミウム レッド") {
    let catalogRecord = WorkRecord(
        title: "静物 F4号",
        result: DryingResult(options: standard, catalogColors: [cadmium]),
        finish: .varnish,
        createdAt: baseDate
    )
    check(catalogRecord.touchDays == 5, "公式IVの色を選んだ記録が5日にならない: \(catalogRecord.touchDays)")
    check(catalogRecord.mainColor?.name == "カドミウム レッド", "記録の代表色が違う")
    check(catalogRecord.catalogColors.count == 1, "記録に選んだ色が残っていない")
    check(catalogRecord.conditions.contains { $0.contains("カドミウム レッド") }, "記録の条件に色名がない")
}

// JSON 保存（UserDefaults に書く形）
let encoder = JSONEncoder()
encoder.dateEncodingStrategy = .iso8601
let decoder = JSONDecoder()
decoder.dateDecodingStrategy = .iso8601
if let data = try? encoder.encode(record), let decoded = try? decoder.decode(WorkRecord.self, from: data) {
    check(decoded == record, "作品記録の JSON 往復で内容が変わる")
} else {
    failures.append("作品記録を JSON にできない")
}

// 削除時に iOS の予定・リマインダーを片づけるための識別子（古い保存データとも互換）
var linked = record
linked.calendarEventIdentifier = "EV-TEST-1"
linked.reminderIdentifier = "RM-TEST-1"
if let data = try? encoder.encode(linked), let decoded = try? decoder.decode(WorkRecord.self, from: data) {
    check(decoded.calendarEventIdentifier == "EV-TEST-1", "カレンダーの識別子が保存されない")
    check(decoded.reminderIdentifier == "RM-TEST-1", "リマインダーの識別子が保存されない")
} else {
    failures.append("識別子つきの作品記録を読み書きできない")
}

// 識別子を持たない以前の保存データを読めるか
if let data = try? encoder.encode(record),
   var object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
    object.removeValue(forKey: "calendarEventIdentifier")
    object.removeValue(forKey: "reminderIdentifier")
    if let legacy = try? JSONSerialization.data(withJSONObject: object),
       let decoded = try? decoder.decode(WorkRecord.self, from: legacy) {
        check(decoded.calendarEventIdentifier == nil && decoded.reminderIdentifier == nil, "古い保存データに識別子が入ってしまう")
    } else {
        failures.append("識別子のない古い保存データを読めない")
    }
}

// MARK: - 表情の使い分け（9種すべてに届く）

var faces = Set<UrumaruFace>()

check(UrumaruFace.face(progress: 1.0, touchDays: 3, hasReminder: false, hasCrackRisk: false) == .happy, "乾いたら喜にならない")
check(UrumaruFace.face(progress: 0.5, touchDays: 3, hasReminder: false, hasCrackRisk: true) == .surprised, "亀裂リスクで驚にならない")
check(UrumaruFace.face(progress: 0.5, touchDays: 3, hasReminder: true, hasCrackRisk: false) == .cheer, "通知予約で応援にならない")
check(UrumaruFace.face(progress: 0.2, touchDays: 14, hasReminder: false, hasCrackRisk: false) == .angry, "14日以上で怒にならない")
check(UrumaruFace.face(progress: 0.2, touchDays: 10, hasReminder: false, hasCrackRisk: false) == .sad, "10日以上で哀にならない")
check(UrumaruFace.face(progress: 0.2, touchDays: 6, hasReminder: false, hasCrackRisk: false) == .think, "6日以上で考にならない")
check(UrumaruFace.face(progress: 0.2, touchDays: 2, hasReminder: false, hasCrackRisk: false) == .fun, "2日以内で楽にならない")
check(UrumaruFace.face(progress: 0.2, touchDays: 4, hasReminder: false, hasCrackRisk: false) == .sleep, "乾きはじめで寝にならない")
check(UrumaruFace.face(progress: 0.6, touchDays: 4, hasReminder: false, hasCrackRisk: false) == .base, "順調なときに基本にならない")

for touchDays in 0...20 {
    for progress in [0.0, 0.2, 0.5, 0.99, 1.0] {
        for reminder in [false, true] {
            for crack in [false, true] {
                faces.insert(UrumaruFace.face(progress: progress, touchDays: touchDays, hasReminder: reminder, hasCrackRisk: crack))
            }
        }
    }
}
check(faces.count == UrumaruFace.allCases.count, "表情の使い分けが9種そろわない: \(faces.count)")

// MARK: - 絵具カタログの絞り込みと色見本

let fastCount = colors.filter { DryingFilter.category(for: $0) == .fast }.count
let normalCount = colors.filter { DryingFilter.category(for: $0) == .normal }.count
let slowCount = colors.filter { DryingFilter.category(for: $0) == .slow }.count
check(fastCount == 43, "速乾の色数が43ではない: \(fastCount)")
check(normalCount == 42, "ふつうの色数が42ではない: \(normalCount)")
check(slowCount == 22, "遅乾の色数が22ではない: \(slowCount)")
check(fastCount + normalCount + slowCount == colors.count, "絞り込みの合計が全色にならない")
check(colors.allSatisfy { DryingFilter.all.matches($0) }, "すべての絞り込みで漏れる色がある")
check(DryingFilter.label(for: colors[0]) == "速乾", "乾燥区分の表示")

let hexes = colors.map { PaintSwatch.hex(for: $0) }
check(hexes.allSatisfy { $0.count == 6 && $0.allSatisfy(\.isHexDigit) }, "色見本が RRGGBB になっていない")
check(Set(hexes).count >= 80, "色見本の色が少なすぎる: \(Set(hexes).count)")
if let silver = paint("シルバー") {
    check(PaintSwatch.hex(for: silver) == "B9BCC0", "シルバーの色見本: \(PaintSwatch.hex(for: silver))")
}
if let gold = paint("ゴールド") {
    check(PaintSwatch.hex(for: gold) == "C9A227", "ゴールドの色見本: \(PaintSwatch.hex(for: gold))")
}
if let antique = paint("アンティーク ブルー No.2") {
    check(PaintSwatch.hex(for: antique) == "4C6B8C", "アンティークカラーの色見本: \(PaintSwatch.hex(for: antique))")
}
check(HolbeinCatalog.paint(id: colors[0].id)?.name == colors[0].name, "品番から絵具を引けない")

// MARK: - 通知の予約日時（build 14 のクラッシュ対策・build 35 の確認シート）

check(NotificationPlan.fallbackInterval >= 60, "代替の通知間隔が60秒未満（UNUserNotificationCenter が例外を投げる）")
check(NotificationPlan.minimumInterval >= 60, "カレンダー通知に回す最短の余裕が60秒未満")

let planNow = jstDate(2026, 12, 1, 9)

// 確認シートの初期日時は予定日の 10:00
let proposed = NotificationPlan.proposedFireDate(dryDate: jstDate(2026, 12, 4), now: planNow, calendar: jst)
check(proposed == jstDate(2026, 12, 4, 10), "確認シートの初期日時が予定日の10:00にならない")

// 予定日が先 → 選んだ日時のカレンダー通知
let futurePlan = NotificationPlan.make(fireDate: proposed, now: planNow, calendar: jst)
if case let .onDate(components) = futurePlan.trigger {
    check(components.year == 2026 && components.month == 12 && components.day == 4, "通知の日付が予定日にならない")
    check(components.hour == 10 && components.minute == 0 && components.second == 0, "通知の時刻が10:00にならない")
    check(components.timeZone != nil, "通知の日時要素にタイムゾーンがない")
    check(ReminderSchedule.isValid(components), "通知の日時要素が不完全")
    check(futurePlan.label == "12月4日（金）10:00", "予約ラベルが日時になっていない: \(futurePlan.label)")
} else {
    failures.append("3日後の予定がカレンダー通知にならない")
}

check(
    ReminderSchedule.fireDate(on: jstDate(2026, 12, 4), calendar: jst) == jstDate(2026, 12, 4, 10),
    "予定日の10:00にならない"
)

// 予定日が過去 → 初期日時は直近の60秒後、予約もその時刻の通知
let pastProposal = NotificationPlan.proposedFireDate(dryDate: jstDate(2026, 11, 28), now: planNow, calendar: jst)
check(pastProposal == planNow.addingTimeInterval(60), "過去の予定で確認シートの初期日時が60秒後にならない")
let pastPlan = NotificationPlan.make(fireDate: pastProposal, now: planNow, calendar: jst)
if case let .onDate(components) = pastPlan.trigger {
    check(components.hour == 9 && components.minute == 1, "過去の予定で直近の時刻にならない: \(pastPlan.label)")
} else {
    failures.append("過去の予定で直近の通知にならない")
}

// 30秒後を選んだときは、60秒後の代替（ラベルも「1分後」）
let tooSoon = NotificationPlan.make(fireDate: planNow.addingTimeInterval(30), now: planNow, calendar: jst)
check(
    tooSoon.trigger == .after(60) && tooSoon.label == "1分後",
    "直近の日時で60秒後の代替にならない: \(tooSoon.label)"
)

// 当日の朝 → その日の10:00
let todayProposal = NotificationPlan.proposedFireDate(dryDate: jstDate(2026, 12, 1), now: planNow, calendar: jst)
check(todayProposal == jstDate(2026, 12, 1, 10), "当日の朝の予定がその日の10:00にならない")

// 10:00 までちょうど2分 → 確認シートは代替（境界は決め打ち）
let twoMinutesBefore = jstDate(2026, 12, 1, 10).addingTimeInterval(-120)
check(
    NotificationPlan.proposedFireDate(dryDate: jstDate(2026, 12, 1), now: twoMinutesBefore, calendar: jst)
        == twoMinutesBefore.addingTimeInterval(60),
    "ちょうど2分前で代替の初期日時にならない"
)

// 10:00 の3分前 → 予定日ぴったり
check(
    NotificationPlan.proposedFireDate(
        dryDate: jstDate(2026, 12, 1),
        now: jstDate(2026, 12, 1, 10).addingTimeInterval(-180),
        calendar: jst
    ) == jstDate(2026, 12, 1, 10),
    "3分前でも予定日の10:00にならない"
)

// 選んだ日時が60秒未満先・過去 → 必ず60秒後の代替（例外を投げない）
for offset in [-300, -1, 0, 1, 30, 59] {
    let plan = NotificationPlan.make(
        fireDate: planNow.addingTimeInterval(TimeInterval(offset)),
        now: planNow,
        calendar: jst
    )
    if case let .after(interval) = plan.trigger {
        check(interval >= 60, "60秒未満の日時に代替の間隔が60秒未満: \(interval)")
    } else {
        failures.append("60秒未満の日時（\(offset)秒）がカレンダー通知になっている")
    }
}

// ちょうど 60 秒先からカレンダー通知に切り替わる
let justInTime = NotificationPlan.make(fireDate: planNow.addingTimeInterval(60), now: planNow, calendar: jst)
if case .onDate = justInTime.trigger {} else { failures.append("60秒先の日時でカレンダー通知にならない") }

// どの条件でも「0秒以下」の通知を作らない
for offset in -300...300 {
    let plan = NotificationPlan.make(
        fireDate: jstDate(2026, 12, 1, 10).addingTimeInterval(TimeInterval(offset)),
        now: jstDate(2026, 12, 1, 10),
        calendar: jst
    )
    if case let .after(interval) = plan.trigger {
        check(interval >= 60, "0秒以下の通知が作られた: \(interval)")
    }
}

// 通知・カレンダーの処理がメインアクターに固定されているか（クラッシュ再発防止）
if let resultData = fileData("Sources/ResultScreen.swift"), let result = String(data: resultData, encoding: .utf8) {
    check(!result.contains("requestAuthorization(options: [.alert, .sound]) {"), "通知の許可をコールバックで受けると @State をバックグラウンドから触って落ちる")
    check(result.contains("Task { @MainActor in"), "通知・カレンダー処理がメインアクターに固定されていない")
    check(result.contains("retroCanvasBackground()"), "診断結果画面に地色の指定がない（シートが暗くなる）")
    check(result.contains("sheet = .notification("), "通知が確認シートを開かずに直接予約されている")
    check(!result.contains("scheduleReminder"), "通知を確認なしで予約する関数が残っている")
    check(!result.contains("乾いた済み"), "「乾いた済み」の表記が残っている")
    check(result.contains("乾燥済みにする"), "「乾燥済みにする」の表記になっていない")
}

// カレンダー・リマインダーの利用目的（iOS 17 以降のフルアクセスと旧キーの両方）
if let infoData = fileData("Resources/Info.plist"),
   let plist = (try? PropertyListSerialization.propertyList(from: infoData, options: [], format: nil)) as? [String: Any] {
    for key in ["NSCalendarsUsageDescription", "NSCalendarsFullAccessUsageDescription",
                "NSRemindersUsageDescription", "NSRemindersFullAccessUsageDescription"] {
        let value = (plist[key] as? String) ?? ""
        check(!value.isEmpty, "Info.plist に \(key) がない（アクセス要求で落ちる）")
    }
} else {
    failures.append("Info.plist を読めない")
}

// カレンダーは iOS 標準の追加画面、リマインダーは確認シート、一覧はスワイプ削除
func sourceText(_ path: String) -> String? {
    guard let data = fileData(path) else { return nil }
    return String(data: data, encoding: .utf8)
}

if let editor = sourceText("Sources/CalendarEventEditor.swift") {
    check(editor.contains("EKEventEditViewController"), "カレンダー追加画面が iOS 標準の編集画面になっていない")
    check(editor.contains("didCompleteWith"), "カレンダー追加画面の結果を受け取っていない")
} else {
    failures.append("Sources/CalendarEventEditor.swift がない")
}

if let result = sourceText("Sources/ResultScreen.swift") {
    check(result.contains("sheet = .calendar(event)"), "カレンダー追加画面をシートで開いていない")
    check(!result.contains("try events.save(event"), "カレンダーを確認画面なしで直接登録している")
    check(result.contains("＋ 重ね塗り"), "「次の層」ボタンの名前が「重ね塗り」になっていない")
}

if let reminderSheet = sourceText("Sources/ReminderSheet.swift") {
    check(reminderSheet.contains("追加する"), "リマインダーの確認シートに追加ボタンがない")
    check(reminderSheet.contains("DatePicker"), "リマインダーの日時を直せない")
} else {
    failures.append("Sources/ReminderSheet.swift がない")
}

if let notificationSheet = sourceText("Sources/LocalNotificationSheet.swift") {
    check(notificationSheet.contains("リマインド通知"), "通知の確認シートの見出しが違う")
    check(notificationSheet.contains("予約する"), "通知の確認シートに予約ボタンがない")
    check(notificationSheet.contains("DatePicker"), "通知の日時を直せない")
    check(notificationSheet.contains("× 閉じる"), "通知の確認シートに閉じるボタンがない")
    check(
        notificationSheet.contains("塗面にそっと触れて、乾きを確かめてみましょう。"),
        "通知メッセージの初期値が違う"
    )
} else {
    failures.append("Sources/LocalNotificationSheet.swift がない")
}

if let result = sourceText("Sources/ResultScreen.swift") {
    check(result.contains("UNCalendarNotificationTrigger(dateMatching: components, repeats: false)"), "日時ぴったりの通知予約がない")
    check(result.contains("timeInterval: max(60, interval)"), "60秒未満の通知を防ぐ下限がない")
    check(result.contains("updated.reminderAt = Date()"), "通知を予約しても予約済みにならない")
}

if let home = sourceText("Sources/HomeView.swift"), let row = sourceText("Sources/SwipeToDeleteRow.swift") {
    check(home.contains("SwipeToDeleteRow("), "一覧のカードがスワイプ削除になっていない")
    check(home.contains("この作品を削除しますか？"), "一覧の削除に確認がない")
    check(home.contains("WorkDeletion.perform"), "一覧の削除で iOS の予定・リマインダーを片づけていない")
    check(home.contains("姉妹アプリ「アトリコ」"), "ホームにアトリコの紹介カードがない")
    check(
        home.contains("https://apps.apple.com/jp/app/id6835244770"),
        "アトリコの App Store リンクが違う"
    )
    check(row.contains("DragGesture"), "スワイプの判定がない")
} else {
    failures.append("スワイプ削除のファイルがない")
}

if let deletion = sourceText("Sources/WorkDeletion.swift") {
    check(deletion.contains("removePendingNotificationRequests"), "削除時に通知予約をキャンセルしていない")
    check(deletion.contains("remove(event, span: .thisEvent"), "削除時にカレンダーの予定を消していない")
    check(deletion.contains("remove(reminder, commit: true)"), "削除時にリマインダーを消していない")
} else {
    failures.append("Sources/WorkDeletion.swift がない")
}

// 登録後のインタースティシャル（初回は出さず、2回に1回）
for count in 1...8 {
    check(
        RegistrationCounter.showsAd(afterRegistration: count) == (count % 2 == 0),
        "登録\(count)回目の広告表示が2回に1回になっていない"
    )
}
if let suite = UserDefaults(suiteName: "selftest.registration-counter") {
    suite.removeObject(forKey: RegistrationCounter.key)
    let counter = RegistrationCounter(defaults: suite)
    check(counter.count == 0, "登録回数の初期値が0でない")
    check(counter.countUp() == 1, "登録回数が1にならない")
    check(counter.countUp() == 2, "登録回数が2にならない")
    check(counter.count == 2, "登録回数が保存されない")
    suite.removeObject(forKey: RegistrationCounter.key)
} else {
    failures.append("登録回数の保存先を作れない")
}

if let interstitial = sourceText("Sources/InterstitialAdManager.swift") {
    check(
        interstitial.contains("ca-app-pub-5739782559889389/2871213405"),
        "登録後広告のユニットIDが違う"
    )
    check(interstitial.contains("present(fromRootViewController:"), "ロード済みの広告を最前面から出していない")
} else {
    failures.append("Sources/InterstitialAdManager.swift がない")
}

if let newWork = sourceText("Sources/NewWorkView.swift") {
    check(
        newWork.contains("InterstitialAdManager.shared.registrationCompleted()"),
        "登録完了時に広告を呼んでいない"
    )
}

if let result = sourceText("Sources/ResultScreen.swift") {
    check(result.contains("WorkDeletion.perform(current, store: store)"), "結果画面の削除で iOS の予定・リマインダーを片づけていない")
    check(result.contains("updated.calendarEventIdentifier = event.eventIdentifier"), "カレンダーの識別子を覚えていない")
    check(result.contains("updated.reminderIdentifier = reminder.calendarItemIdentifier"), "リマインダーの識別子を覚えていない")
}

// MARK: - うるまるのひとこと（トップページでさわると話す）

check((6...10).contains(UrumaruChatter.lines.count), "うるまるのセリフ数が6〜10ではない: \(UrumaruChatter.lines.count)")
check(Set(UrumaruChatter.lines.map(\.text)).count == UrumaruChatter.lines.count, "同じセリフが重複している")
check(UrumaruChatter.lines.allSatisfy { !$0.text.isEmpty && $0.text.count <= 40 }, "セリフが空か長すぎる（2〜3行に収まらない）")
check(Set(UrumaruChatter.lines.map(\.face)).count >= 4, "セリフの表情が2種類以下しかない")
check(UrumaruChatter.lines.allSatisfy { $0.text.hasSuffix("。") || $0.text.hasSuffix("！") }, "セリフの文末がそろっていない")

var chatterStep: Int?
var chatterSeen: [Int] = []
for _ in 0..<UrumaruChatter.lines.count {
    let next = UrumaruChatter.nextIndex(after: chatterStep)
    chatterSeen.append(next)
    chatterStep = next
}
check(Set(chatterSeen).count == UrumaruChatter.lines.count, "一周するまでに全セリフが出ない")
check(UrumaruChatter.nextIndex(after: 0) != 0, "直前と同じセリフになる")
check(UrumaruChatter.nextIndex(after: UrumaruChatter.lines.count - 1) == 0, "最後の次が先頭に戻らない")
check(UrumaruChatter.nextIndex(after: nil) == 0, "最初のセリフが先頭でない")
check(UrumaruChatter.line(at: nil) == nil, "未タップなのにセリフが出ている")
check(UrumaruChatter.line(at: UrumaruChatter.lines.count) == nil, "範囲外のセリフを返している")

// セリフの文字がドット絵フォントに収録されているか（豆腐にならない）
if let fontData = fileData("Resources/Fonts/DotGothic16-Regular.ttf"), let font = TrueTypeFont(data: fontData) {
    for line in UrumaruChatter.lines {
        for character in Set(line.text) where !character.isWhitespace {
            guard let scalar = character.unicodeScalars.first else { continue }
            check(font.hasGlyph(scalar), "セリフの文字がフォントにない: \(character)（\(line.text)）")
        }
    }
}

if failures.isEmpty {
    print("カタログ自己テスト PASS（\(colors.count)色・うるまる\(UrumaruFace.allCases.count)種・ドット絵フォント・作品記録・通知予約\(UrumaruChatter.lines.count)種のセリフ）")
} else {
    for failure in failures {
        print("FAIL: \(failure)")
    }
    exit(1)
}
