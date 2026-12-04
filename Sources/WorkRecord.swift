import Foundation

// 登録した作品の記録。UserDefaults に JSON で保存する。
// SwiftUI を含まないので、自己テストから計算と保存形式を検証できる。

extension DryingManufacturer: Codable {}

/// 描き終えたあとの予定。質問の最後（STEP 6/6）で選ぶ。
enum WorkFinish: String, CaseIterable, Codable, Identifiable {
    case overpaint
    case varnish
    case store

    var id: String { rawValue }

    var label: String {
        switch self {
        case .overpaint: return "重ね塗り"
        case .varnish: return "ニス仕上げ"
        case .store: return "保管する"
        }
    }
}

struct WorkRecord: Codable, Identifiable, Equatable {
    var id: UUID
    var title: String
    var createdAt: Date
    /// 公式カタログの色を選んだときは、その色の実測値に置き換わる前の係数の積。
    var baseProduct: Double
    var manufacturer: DryingManufacturer
    var catalogColorIDs: [String]
    var finish: WorkFinish
    var hasCrackRisk: Bool
    var conditions: [String]
    var reminderAt: Date?
    /// 「もう乾いた！」で手動完了にしたか（古い保存データには無いので Optional）。
    var manualDry: Bool?
    /// 予定日の微調整（日）。
    var dayOffset: Int?
    /// カレンダー・リマインダー・Google への登録時刻（登録済みの目印）。
    var calendarAt: Date?
    var reminderListAt: Date?
    var googleAt: Date?
    /// このアプリから登録した iOS カレンダーの予定（削除時に片づけるための識別子）。
    /// 古い保存データには無いので Optional。
    var calendarEventIdentifier: String?
    /// このアプリから登録したリマインダー（同じく削除用の識別子）。
    var reminderIdentifier: String?

    init(
        id: UUID = UUID(),
        title: String,
        createdAt: Date = Date(),
        baseProduct: Double,
        manufacturer: DryingManufacturer,
        catalogColorIDs: [String],
        finish: WorkFinish,
        hasCrackRisk: Bool,
        conditions: [String] = [],
        reminderAt: Date? = nil,
        manualDry: Bool? = nil,
        dayOffset: Int? = nil,
        calendarAt: Date? = nil,
        reminderListAt: Date? = nil,
        googleAt: Date? = nil,
        calendarEventIdentifier: String? = nil,
        reminderIdentifier: String? = nil
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.baseProduct = baseProduct
        self.manufacturer = manufacturer
        self.catalogColorIDs = catalogColorIDs
        self.finish = finish
        self.hasCrackRisk = hasCrackRisk
        self.conditions = conditions
        self.reminderAt = reminderAt
        self.manualDry = manualDry
        self.dayOffset = dayOffset
        self.calendarAt = calendarAt
        self.reminderListAt = reminderListAt
        self.googleAt = googleAt
        self.calendarEventIdentifier = calendarEventIdentifier
        self.reminderIdentifier = reminderIdentifier
    }

    init(title: String, result: DryingResult, finish: WorkFinish, createdAt: Date = Date()) {
        self.init(
            title: title,
            createdAt: createdAt,
            baseProduct: result.baseProduct,
            manufacturer: result.manufacturer,
            catalogColorIDs: result.catalogColors.map(\.id),
            finish: finish,
            hasCrackRisk: result.hasCrackRisk,
            conditions: result.conditions
        )
    }

    var titleText: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "無題の作品" : trimmed
    }

    var catalogColors: [HolbeinCatalog.Paint] {
        catalogColorIDs.compactMap { HolbeinCatalog.paint(id: $0) }
    }

    /// いちばん乾きの遅い色（一覧の名前の横に出す）。
    var mainColor: HolbeinCatalog.Paint? {
        DryingResult.slowest(in: catalogColors)
    }

    /// 公式カタログの色を選んだときは、メーカー係数を重ねない。
    var manufacturerFactor: Double {
        catalogColorIDs.isEmpty ? manufacturer.factor : 1.0
    }

    var touchDays: Int {
        max(1, Int((3.0 * baseProduct * manufacturerFactor).rounded()))
    }

    /// 「もう乾いた！」で手動完了にしたか。
    var isManuallyDry: Bool { manualDry == true }

    /// 予定日の微調整（-1日 / +1日 / +3日）を反映した日数。
    var adjustedTouchDays: Int { max(1, touchDays + (dayOffset ?? 0)) }

    var overpaintDays: Int { adjustedTouchDays * 2 }

    var varnishDays: Int { min(180, max(30, adjustedTouchDays * 60)) }

    var varnishText: String {
        let months = (Double(varnishDays) / 30.0 * 2).rounded() / 2
        let monthText = months == months.rounded()
            ? "\(Int(months))か月"
            : "\(Int(months))か月半"
        return "約\(monthText)（\(varnishDateText)）"
    }

    private func daysAfterStart(_ days: Int, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: createdAt)
        return calendar.date(byAdding: .day, value: days, to: start) ?? start
    }

    /// 次の重ね塗りの予定日（登録日の0時から数える）。
    func overpaintDate(calendar: Calendar = .current) -> Date {
        daysAfterStart(overpaintDays, calendar: calendar)
    }

    func varnishDate(calendar: Calendar = .current) -> Date {
        daysAfterStart(varnishDays, calendar: calendar)
    }

    func monthDayText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M/d"
        return formatter.string(from: date)
    }

    var overpaintDateText: String { "\(monthDayText(overpaintDate()))ごろ" }

    var varnishDateText: String { "\(monthDayText(varnishDate()))ごろ" }

    var overpaintText: String { "約\(overpaintDays)日後（\(overpaintDateText)）" }

    var conditionSummary: String {
        if !conditions.isEmpty {
            return conditions.joined(separator: " ・ ")
        }
        return "下地・画用液・塗りの厚み・部屋の状態から計算"
    }

    /// 指触乾燥の予定日（登録日の0時から touchDays 日後）。
    func dryDate(calendar: Calendar = .current) -> Date {
        daysAfterStart(adjustedTouchDays, calendar: calendar)
    }

    /// 乾燥の進み具合（0〜1）。
    func progress(at now: Date = Date(), calendar: Calendar = .current) -> Double {
        if isManuallyDry { return 1 }
        let total = dryDate(calendar: calendar).timeIntervalSince(createdAt)
        guard total > 0 else { return 1 }
        let done = now.timeIntervalSince(createdAt) / total
        return min(1, max(0, done))
    }

    var progressPercent: Int {
        Int((progress() * 100).rounded())
    }

    /// 残り日数（切り上げ）。乾いたら0。
    func remainingDays(at now: Date = Date(), calendar: Calendar = .current) -> Int {
        if isManuallyDry { return 0 }
        let seconds = dryDate(calendar: calendar).timeIntervalSince(now)
        if seconds <= 0 { return 0 }
        return Int(ceil(seconds / 86400))
    }

    var isDryNow: Bool { remainingDays() == 0 }

    func face(at now: Date = Date()) -> UrumaruFace {
        UrumaruFace.face(
            progress: progress(at: now),
            touchDays: adjustedTouchDays,
            hasReminder: reminderAt != nil,
            hasCrackRisk: hasCrackRisk
        )
    }

    /// 結果画面のひとくちアドバイス。
    func advice(at now: Date = Date()) -> String {
        let remaining = remainingDays(at: now)
        if remaining == 0 {
            switch finish {
            case .overpaint:
                return "表面が乾いたよ！そっと触って確かめて、次の層を重ねよう。"
            case .varnish:
                return "指触乾燥は完了。ニスは完全乾燥を待ってからにしようね。"
            case .store:
                return "乾いたよ！直射日光と湿気を避けて、立てて保管しよう。"
            }
        }
        if hasCrackRisk {
            return "吸収性の下地に揮発性の油だけは亀裂のもと。薄く重ねて様子を見よう。"
        }
        if touchDays >= 14 {
            return "ゆっくり乾く絵具だよ。焦らず、風通しのいい日陰で待とう。"
        }
        if touchDays >= 10 {
            return "白や黒、レーキが多いと乾きは遅め。重ね塗りは急がないでね。"
        }
        if touchDays <= 2 {
            return "早く乾く組み合わせだよ！乾きすぎる前に次の層へ進もう。"
        }
        return "ちょうどいい乾きペースだよ！風通しのいい日陰に置いておこう。"
    }

    var shortDateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M月d日（E）"
        return formatter.string(from: dryDate())
    }

    var listSubtitle: String {
        let remaining = remainingDays()
        let colorText = mainColor.map { "（\($0.name)） " } ?? ""
        if remaining == 0 { return "\(colorText)乾いたよ" }
        return "\(colorText)あと \(remaining) 日"
    }
}
