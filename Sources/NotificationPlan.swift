import Foundation

// 通知・リマインダー・カレンダーで使う「いつ知らせるか」の組み立て。
// UIKit / UserNotifications / EventKit に依存しない純粋な計算なので、
// 自己テスト（scripts/selftest）から境界値をそのまま検証できる。
//
// build 14 で「リマインド通知を予約する」を押すとクラッシュした原因は、
// 通知の許可確認コールバック（バックグラウンドキュー）の中で
// SwiftUI の @State を直接読み書きしていたこと。ここでは値を先に確定させ、
// 実際の登録は ResultScreen 側でメインアクター上の async/await に寄せる。

enum ReminderSchedule {
    /// 知らせる時刻（時）。朝 10 時にそろえる。
    static let hour = 10
    /// この秒数より先なら予定日ぴったりに、間に合わなければ直近で知らせる。
    static let minimumLeadTime: TimeInterval = 120
    /// 予定日が過去・直前のときに使う代替（UNTimeIntervalNotificationTrigger は 60 秒以上）。
    static let fallbackInterval: TimeInterval = 60

    /// 予定日の 10:00。夏時間や月末はカレンダーに任せる。
    static func fireDate(on day: Date, calendar: Calendar = .current) -> Date? {
        let start = calendar.startOfDay(for: day)
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: start)
    }

    /// UNCalendarNotificationTrigger / EKReminder に渡す日時要素。
    /// タイムゾーンを明示して、端末設定の変化でずれないようにする。
    static func dateComponents(for date: Date, calendar: Calendar = .current) -> DateComponents {
        var components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: date
        )
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        return components
    }

    /// 日時要素として使えるか（年月日時がそろっているか）。
    static func isValid(_ components: DateComponents) -> Bool {
        components.year != nil
            && components.month != nil
            && components.day != nil
            && components.hour != nil
            && components.minute != nil
    }
}

/// 通知の予約内容。画面には label をそのまま出す。
struct NotificationPlan: Equatable {
    enum Trigger: Equatable {
        /// 予定日の 10:00 に 1 回だけ。
        case onDate(DateComponents)
        /// 予定日まで間に合わないときの代替（60 秒後など）。
        case after(TimeInterval)
    }

    let trigger: Trigger
    let label: String

    /// 予定日から予約内容を決める。過去・直前・不正な日付でも必ず有効な値が返る。
    static func make(
        dryDate: Date,
        now: Date = Date(),
        calendar: Calendar = .current,
        dayLabel: String? = nil
    ) -> NotificationPlan {
        let fallback = NotificationPlan(
            trigger: .after(fallbackInterval),
            label: "1分後"
        )

        guard let fire = ReminderSchedule.fireDate(on: dryDate, calendar: calendar) else {
            return fallback
        }
        // minimumLeadTime ちょうどは「間に合わない」側に倒す（境界を決めておく）。
        guard fire.timeIntervalSince(now) > ReminderSchedule.minimumLeadTime else {
            return fallback
        }
        let components = ReminderSchedule.dateComponents(for: fire, calendar: calendar)
        guard ReminderSchedule.isValid(components) else { return fallback }

        let month = components.month ?? 1
        let day = components.day ?? 1
        let label: String
        if let dayLabel, !dayLabel.isEmpty {
            label = "\(dayLabel)10:00"
        } else {
            label = "\(month)月\(day)日 10:00"
        }
        return NotificationPlan(trigger: .onDate(components), label: label)
    }

    /// UNTimeIntervalNotificationTrigger に渡す秒数。必ず 60 秒以上にする。
    static var fallbackInterval: TimeInterval {
        max(60, ReminderSchedule.fallbackInterval)
    }
}
