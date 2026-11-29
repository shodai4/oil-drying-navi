import SwiftUI
import UIKit
import EventKit
import UserNotifications

// MARK: - ⑤ 診断結果

enum ResultAlert: String, Identifiable {
    case notificationDenied
    case notificationFailed
    case calendarDenied
    case calendarFailed
    case reminderDenied
    case reminderFailed
    case googleFailed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .notificationDenied: return "通知が許可されていません"
        case .notificationFailed: return "通知を予約できませんでした"
        case .calendarDenied: return "カレンダーが許可されていません"
        case .calendarFailed: return "カレンダーに登録できませんでした"
        case .reminderDenied: return "リマインダーが許可されていません"
        case .reminderFailed: return "リマインダーに追加できませんでした"
        case .googleFailed: return "Googleカレンダーを開けませんでした"
        }
    }

    var message: String {
        switch self {
        case .notificationDenied:
            return "設定アプリでこのアプリの通知をオンにすると、指触乾燥の日に知らせられます。"
        case .notificationFailed:
            return "時間をおいて、もう一度お試しください。"
        case .calendarDenied:
            return "設定アプリでこのアプリのカレンダーへのアクセスを許可すると、予定日を登録できます。"
        case .calendarFailed:
            return "書き込めるカレンダーが見つかりませんでした。設定アプリでカレンダーのアカウントをご確認ください。"
        case .reminderDenied:
            return "設定アプリでこのアプリのリマインダーへのアクセスを許可すると、予定日を追加できます。"
        case .reminderFailed:
            return "書き込めるリマインダーのリストが見つかりませんでした。設定アプリでリマインダーのアカウントをご確認ください。"
        case .googleFailed:
            return "ブラウザでカレンダーを開けませんでした。時間をおいて、もう一度お試しください。"
        }
    }

    var opensSettings: Bool {
        switch self {
        case .notificationDenied, .calendarDenied, .reminderDenied:
            return true
        default:
            return false
        }
    }
}

struct ResultScreen: View {
    @EnvironmentObject private var store: WorkStore
    @Environment(\.openURL) private var openURL

    @State private var current: WorkRecord
    @State private var status: String?
    @State private var alertKind: ResultAlert?
    @State private var eventStore = EKEventStore()

    var closeLabel: String = "一覧へ"
    let onClose: () -> Void

    init(record: WorkRecord, closeLabel: String = "一覧へ", onClose: @escaping () -> Void) {
        _current = State(initialValue: record)
        self.closeLabel = closeLabel
        self.onClose = onClose
    }

    private var dayText: String { current.shortDateText }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenTopBar(title: current.titleText) {
                    Button(action: onClose) {
                        Text(closeLabel)
                            .font(Retro.font(12))
                            .foregroundStyle(Retro.inkSoft)
                    }
                    .buttonStyle(.plain)
                }

                summaryCard

                RetroPanel(padding: 12) {
                    Text(current.advice())
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.ink)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                }

                detailPanel

                VStack(spacing: 8) {
                    RetroButton(title: "リマインド通知を予約する", kind: .primary) {
                        scheduleReminder()
                    }
                    RetroButton(title: "Googleカレンダーに登録する", showsArrow: false, kind: .secondary) {
                        openGoogleCalendar()
                    }
                    HStack(spacing: 8) {
                        smallAction("iOSカレンダーに登録", action: addToCalendar)
                        smallAction("リマインダーに追加", action: addToReminder)
                    }
                }

                if let status {
                    Text(status)
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.inkSoft)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .center)
                }

                if current.hasCrackRisk {
                    RetroPanel(fill: Retro.accentSoft, padding: 12) {
                        Text("注意：吸収性の下地に揮発性の画用液だけを使うと、油分が吸われてもろくなり、亀裂や剥離の原因になります。")
                            .font(Retro.font(11))
                            .foregroundStyle(Retro.warn)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Text("条件：\(current.conditionSummary)")
                    .font(Retro.font(11))
                    .foregroundStyle(Retro.inkSoft)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .retroCanvasBackground()
        .alert(alertKind?.title ?? "", isPresented: isShowingAlert) {
            if alertKind?.opensSettings == true {
                Button("設定を開く") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
            }
            Button("閉じる", role: .cancel) {}
        } message: {
            Text(alertKind?.message ?? "")
        }
    }

    private var summaryCard: some View {
        RetroPanel(padding: 0) {
            HStack(alignment: .top, spacing: 4) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("指触乾燥の目安")
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.inkSoft)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("約")
                            .font(Retro.font(13))
                            .foregroundStyle(Retro.ink)
                        Text("\(current.touchDays)")
                            .font(Retro.font(32))
                            .foregroundStyle(Retro.accent)
                        Text("日")
                            .font(Retro.font(13))
                            .foregroundStyle(Retro.ink)
                    }
                    Text("\(dayText) ごろ")
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.inkSoft)
                    PixelProgressBar(value: current.progress(), height: 10)
                        .padding(.top, 2)
                    Text("乾燥進捗 \(current.progressPercent)%")
                        .font(Retro.font(10))
                        .foregroundStyle(Retro.inkSoft)
                }
                Spacer(minLength: 0)
                UrumaruView(face: current.face(), size: 96)
            }
            .padding(12)
        }
    }

    private var detailPanel: some View {
        RetroPanel(padding: 12) {
            VStack(spacing: 10) {
                RetroInfoRow(label: "次の重ね塗り", value: "約 \(current.overpaintDays) 日後")
                RetroDivider()
                RetroInfoRow(label: "完全乾燥（ニス）", value: current.varnishText)
                RetroDivider()
                HStack(spacing: 8) {
                    Text("選んだ絵具")
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.inkSoft)
                    Spacer(minLength: 8)
                    if let main = current.mainColor {
                        Rectangle()
                            .fill(Color(hex: PaintSwatch.colorValue(for: main)))
                            .frame(width: 14, height: 14)
                            .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 1))
                        Text(main.name)
                            .font(Retro.font(13))
                            .foregroundStyle(Retro.ink)
                            .multilineTextAlignment(.trailing)
                    } else {
                        Text(current.manufacturer == .none ? "指定なし" : current.manufacturer.label)
                            .font(Retro.font(13))
                            .foregroundStyle(Retro.ink)
                    }
                }
                if current.catalogColors.count > 1 {
                    Text("いちばん乾きの遅い色に合わせています。")
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.inkSoft)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func smallAction(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(Retro.font(11))
                .foregroundStyle(Retro.inkSoft)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(Retro.panel)
                .overlay(Rectangle().strokeBorder(Retro.frameSoft.opacity(0.8), lineWidth: 1))
        }
        .buttonStyle(RetroPressStyle())
    }

    private var isShowingAlert: Binding<Bool> {
        Binding(
            get: { alertKind != nil },
            set: { if !$0 { alertKind = nil } }
        )
    }

    // MARK: 文言（View の外のスレッドから読まないよう、値は先に確定させる）

    private func eventTitle(for record: WorkRecord) -> String {
        let title = record.titleText
        return title == "無題の作品" ? "油絵 指触乾燥目安" : "\(title)：指触乾燥目安"
    }

    private func notificationTitle(for record: WorkRecord) -> String {
        let title = record.titleText
        return title == "無題の作品" ? "指触乾燥のころです" : "\(title)：指触乾燥のころです"
    }

    private func notesText(for record: WorkRecord) -> String {
        var text = "重ね塗りは約\(record.overpaintDays)日後、ワニス保護は\(record.varnishText)。\n条件：\(record.conditionSummary)"
        if !record.catalogColors.isEmpty {
            let names = record.catalogColors.map { "\($0.name)（\($0.dryingText)）" }.joined(separator: "、")
            text += "\n公式カタログ：\(names)"
        }
        return text
    }

    // MARK: カレンダー

    private func addToCalendar() {
        let events = eventStore
        let record = current
        let title = eventTitle(for: record)
        let notes = notesText(for: record)
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: record.dryDate(calendar: calendar))

        // EventKit の問い合わせはメインアクターの async で行い、@State は触らない。
        Task { @MainActor in
            do {
                guard try await events.requestFullAccessToEvents() else {
                    alertKind = .calendarDenied
                    return
                }
            } catch {
                alertKind = .calendarDenied
                return
            }
            guard let target = events.defaultCalendarForNewEvents else {
                alertKind = .calendarFailed
                return
            }
            let event = EKEvent(eventStore: events)
            event.calendar = target
            event.title = title
            event.isAllDay = true
            event.startDate = day
            // 終日予定を1日にするときは start と同じ日を入れる（EventKit の作法）。
            event.endDate = day
            event.notes = notes
            do {
                try events.save(event, span: .thisEvent, commit: true)
                status = "カレンダーに登録しました（\(record.shortDateText)）"
            } catch {
                alertKind = .calendarFailed
            }
        }
    }

    // MARK: リマインダー

    private func addToReminder() {
        let events = eventStore
        let record = current
        let title = eventTitle(for: record)
        let notes = notesText(for: record)
        let calendar = Calendar.current
        let fireDate = ReminderSchedule.fireDate(on: record.dryDate(calendar: calendar), calendar: calendar)

        Task { @MainActor in
            do {
                guard try await events.requestFullAccessToReminders() else {
                    alertKind = .reminderDenied
                    return
                }
            } catch {
                alertKind = .reminderDenied
                return
            }
            guard let target = events.defaultCalendarForNewReminders() else {
                alertKind = .reminderFailed
                return
            }

            let reminder = EKReminder(eventStore: events)
            reminder.calendar = target
            reminder.title = title
            reminder.notes = notes
            if let fireDate {
                var components = ReminderSchedule.dateComponents(for: fireDate, calendar: calendar)
                // EKReminder の期日は日時要素だけで渡す（Calendar そのものは持たせない）。
                components.calendar = nil
                guard ReminderSchedule.isValid(components) else {
                    alertKind = .reminderFailed
                    return
                }
                reminder.dueDateComponents = components
                reminder.addAlarm(EKAlarm(absoluteDate: fireDate))
            }
            do {
                try events.save(reminder, commit: true)
                status = "リマインダーに追加しました（\(record.shortDateText)10:00）"
            } catch {
                alertKind = .reminderFailed
            }
        }
    }

    // MARK: Googleカレンダー

    private func openGoogleCalendar() {
        let record = current
        let calendar = Calendar.current

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd"
        let start = formatter.string(from: record.dryDate(calendar: calendar))
        let endDay = calendar.date(byAdding: .day, value: 1, to: record.dryDate(calendar: calendar))
            ?? record.dryDate(calendar: calendar)
        let end = formatter.string(from: endDay)

        var components = URLComponents(string: "https://calendar.google.com/calendar/render")
        components?.queryItems = [
            URLQueryItem(name: "action", value: "TEMPLATE"),
            URLQueryItem(name: "text", value: eventTitle(for: record)),
            URLQueryItem(name: "dates", value: "\(start)/\(end)"),
            URLQueryItem(name: "details", value: notesText(for: record))
        ]
        guard let url = components?.url else {
            alertKind = .googleFailed
            return
        }
        openURL(url) { accepted in
            guard !accepted else { return }
            DispatchQueue.main.async { alertKind = .googleFailed }
        }
    }

    // MARK: 通知

    private func scheduleReminder() {
        // 予約に使う値はボタンを押した時点（メインスレッド）で確定させる。
        let record = current
        let plan = NotificationPlan.make(
            dryDate: record.dryDate(),
            now: Date(),
            dayLabel: record.shortDateText
        )
        let title = notificationTitle(for: record)
        let identifier = "touch-dry-\(record.id.uuidString)"
        let workStore = store

        Task { @MainActor in
            let center = UNUserNotificationCenter.current()

            let settings = await center.notificationSettings()
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                break
            case .notDetermined:
                let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
                guard granted else {
                    alertKind = .notificationDenied
                    return
                }
            case .denied:
                alertKind = .notificationDenied
                return
            @unknown default:
                alertKind = .notificationDenied
                return
            }

            let content = UNMutableNotificationContent()
            content.title = title
            content.body = "塗面にそっと触れて、乾きを確かめてみましょう。"
            content.sound = .default

            let trigger: UNNotificationTrigger
            switch plan.trigger {
            case .onDate(let components):
                trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            case .after(let interval):
                // 60 秒未満は UNUserNotificationCenter が例外を投げるので必ず下限を守る。
                trigger = UNTimeIntervalNotificationTrigger(
                    timeInterval: max(60, interval),
                    repeats: false
                )
            }

            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            do {
                try await center.add(
                    UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
                )
                status = "通知を予約しました（\(plan.label)）"
                var updated = record
                updated.reminderAt = Date()
                current = updated
                workStore.update(updated)
            } catch {
                alertKind = .notificationFailed
            }
        }
    }
}
