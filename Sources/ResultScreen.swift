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

    private var notesText: String {
        var text = "重ね塗りは約\(current.overpaintDays)日後、ワニス保護は\(current.varnishText)。\n条件：\(current.conditionSummary)"
        if !current.catalogColors.isEmpty {
            let names = current.catalogColors.map { "\($0.name)（\($0.dryingText)）" }.joined(separator: "、")
            text += "\n公式カタログ：\(names)"
        }
        return text
    }

    private var eventTitle: String {
        let title = current.titleText
        return title == "無題の作品" ? "油絵 指触乾燥目安" : "\(title)：指触乾燥目安"
    }

    private var notificationTitle: String {
        let title = current.titleText
        return title == "無題の作品" ? "指触乾燥のころです" : "\(title)：指触乾燥のころです"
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

    // MARK: カレンダー

    private func addToCalendar() {
        let store = eventStore
        store.requestFullAccessToEvents { granted, _ in
            DispatchQueue.main.async {
                guard granted else {
                    alertKind = .calendarDenied
                    return
                }
                guard let calendar = store.defaultCalendarForNewEvents else {
                    alertKind = .calendarFailed
                    return
                }
                let day = Calendar.current.startOfDay(for: current.dryDate())
                let event = EKEvent(eventStore: store)
                event.calendar = calendar
                event.title = eventTitle
                event.isAllDay = true
                event.startDate = day
                event.endDate = day
                event.notes = notesText
                do {
                    try store.save(event, span: .thisEvent, commit: true)
                    status = "カレンダーに登録しました（\(dayText)）"
                } catch {
                    alertKind = .calendarFailed
                }
            }
        }
    }

    // MARK: リマインダー

    private func addToReminder() {
        let store = eventStore
        store.requestFullAccessToReminders { granted, _ in
            DispatchQueue.main.async {
                guard granted else {
                    alertKind = .reminderDenied
                    return
                }
                guard let calendar = store.defaultCalendarForNewReminders() else {
                    alertKind = .reminderFailed
                    return
                }
                var components = Calendar.current.dateComponents([.year, .month, .day], from: current.dryDate())
                components.hour = 10
                components.minute = 0
                components.second = 0

                let reminder = EKReminder(eventStore: store)
                reminder.calendar = calendar
                reminder.title = eventTitle
                reminder.notes = notesText
                reminder.dueDateComponents = components
                if let fireDate = Calendar.current.date(from: components) {
                    reminder.addAlarm(EKAlarm(absoluteDate: fireDate))
                }
                do {
                    try store.save(reminder, commit: true)
                    status = "リマインダーに追加しました（\(dayText)10:00）"
                } catch {
                    alertKind = .reminderFailed
                }
            }
        }
    }

    // MARK: Googleカレンダー

    private func openGoogleCalendar() {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd"
        let start = formatter.string(from: current.dryDate())
        let endDay = Calendar.current.date(byAdding: .day, value: 1, to: current.dryDate()) ?? current.dryDate()
        let end = formatter.string(from: endDay)

        var components = URLComponents(string: "https://calendar.google.com/calendar/render")
        components?.queryItems = [
            URLQueryItem(name: "action", value: "TEMPLATE"),
            URLQueryItem(name: "text", value: eventTitle),
            URLQueryItem(name: "dates", value: "\(start)/\(end)"),
            URLQueryItem(name: "details", value: notesText)
        ]
        guard let url = components?.url else {
            alertKind = .googleFailed
            return
        }
        openURL(url) { accepted in
            if !accepted {
                alertKind = .googleFailed
            }
        }
    }

    // MARK: 通知

    private func scheduleReminder() {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                enqueue()
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    DispatchQueue.main.async {
                        if granted {
                            enqueue()
                        } else {
                            alertKind = .notificationDenied
                        }
                    }
                }
            default:
                DispatchQueue.main.async { alertKind = .notificationDenied }
            }
        }
    }

    private func enqueue() {
        let center = UNUserNotificationCenter.current()

        let content = UNMutableNotificationContent()
        content.title = notificationTitle
        content.body = "塗面にそっと触れて、乾きを確かめてみましょう。"
        content.sound = .default

        let dryDate = current.dryDate()
        var components = Calendar.current.dateComponents([.year, .month, .day], from: dryDate)
        components.hour = 10
        components.minute = 0
        components.second = 0

        let trigger: UNNotificationTrigger
        let label: String

        if let fireDate = Calendar.current.date(from: components),
           fireDate > Date().addingTimeInterval(60) {
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            label = "\(dayText)10:00"
        } else {
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false)
            label = "1分後"
        }

        let id = "touch-dry-\(current.id.uuidString)"
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request) { error in
            DispatchQueue.main.async {
                if error == nil {
                    status = "通知を予約しました（\(label)）"
                    current.reminderAt = Date()
                    store.update(current)
                } else {
                    alertKind = .notificationFailed
                }
            }
        }
    }
}
