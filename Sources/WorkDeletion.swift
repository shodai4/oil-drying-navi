import Foundation
import EventKit
import UserNotifications

// 作品を消すときに、このアプリから登録した iOS の予定・リマインダー・通知も一緒に片づける。
// 権限がない／すでに iOS 側で消されている／識別子が古い、のどれでも静かに諦め、
// アプリ側の作品削除は必ず完了させる（削除の確認は画面側で済ませてある）。
enum WorkDeletion {
    /// 指触乾燥の知らせ（UNUserNotificationCenter）の識別子。
    static func notificationIdentifier(for record: WorkRecord) -> String {
        "touch-dry-\(record.id.uuidString)"
    }

    @MainActor
    static func perform(_ record: WorkRecord, store: WorkStore) {
        // 一覧からはすぐに消す。
        store.remove(id: record.id)

        let center = UNUserNotificationCenter.current()
        let notificationID = notificationIdentifier(for: record)
        center.removePendingNotificationRequests(withIdentifiers: [notificationID])
        center.removeDeliveredNotifications(withIdentifiers: [notificationID])

        let eventIdentifier = record.calendarEventIdentifier
        let reminderIdentifier = record.reminderIdentifier
        guard eventIdentifier != nil || reminderIdentifier != nil else { return }

        // EventKit の後片付けはメインアクターの async で行い、失敗は握りつぶす。
        Task { @MainActor in
            let events = EKEventStore()
            if let eventIdentifier = eventIdentifier,
               let event = events.event(withIdentifier: eventIdentifier) {
                try? events.remove(event, span: .thisEvent, commit: true)
            }
            if let reminderIdentifier = reminderIdentifier,
               let reminder = events.calendarItem(withIdentifier: reminderIdentifier) as? EKReminder {
                try? events.remove(reminder, commit: true)
            }
        }
    }
}
