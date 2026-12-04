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

/// リマインダーの確認シートに渡す、事前入力の内容。
struct ReminderDraft {
    let title: String
    let notes: String
    let fireDate: Date
}

/// 通知の確認シートに渡す、事前入力の内容。
struct NotificationDraft {
    let title: String
    let message: String
    let fireDate: Date
}

/// 結果画面から開くシート（同時に1枚だけ）。
private enum ResultSheet: Identifiable {
    case breakdown
    case calendar(EKEvent)
    case reminder(ReminderDraft)
    case notification(NotificationDraft)

    var id: String {
        switch self {
        case .breakdown: return "breakdown"
        case .calendar: return "calendar"
        case .reminder: return "reminder"
        case .notification: return "notification"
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
    @State private var showsDeleteConfirm = false
    @State private var sheet: ResultSheet?

    var closeLabel: String = "一覧へ"
    let onClose: () -> Void
    var onNextLayer: ((WorkRecord) -> Void)?

    init(
        record: WorkRecord,
        closeLabel: String = "一覧へ",
        onClose: @escaping () -> Void,
        onNextLayer: ((WorkRecord) -> Void)? = nil
    ) {
        _current = State(initialValue: record)
        self.closeLabel = closeLabel
        self.onClose = onClose
        self.onNextLayer = onNextLayer
    }

    private var dayText: String { current.shortDateText }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenTopBar(title: current.titleText) {
                    Button(action: onClose) {
                        Text(closeLabel)
                            .font(Retro.font(14))
                            .foregroundStyle(Retro.inkSoft)
                    }
                    .buttonStyle(.plain)
                }

                summaryCard

                detailPanel

                RetroButton(
                    title: current.reminderAt == nil ? "リマインド通知を予約" : "通知予約済み",
                    showsArrow: current.reminderAt == nil,
                    showsCheck: current.reminderAt != nil,
                    kind: .primary
                ) {
                    prepareNotification()
                }

                if let status {
                    Text(status)
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.inkSoft)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .center)
                }

                compactActions
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .retroCanvasBackground()
        .sheet(item: $sheet) { item in
            switch item {
            case .breakdown:
                breakdownSheet
            case .calendar(let event):
                CalendarEventEditor(store: eventStore, event: event) { saved in
                    finishCalendarEditor(saved: saved, event: event)
                }
            case .reminder(let draft):
                ReminderSheet(
                    title: draft.title,
                    notes: draft.notes,
                    fireDate: draft.fireDate
                ) { title, notes, fireDate in
                    saveReminder(title: title, notes: notes, fireDate: fireDate)
                }
            case .notification(let draft):
                LocalNotificationSheet(
                    title: draft.title,
                    message: draft.message,
                    fireDate: draft.fireDate
                ) { title, message, fireDate in
                    saveNotification(title: title, message: message, fireDate: fireDate)
                }
            }
        }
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

    // MARK: カード

    private var summaryCard: some View {
        RetroPanel(padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 4) {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Text("指触乾燥の目安")
                                .font(Retro.font(13))
                                .foregroundStyle(Retro.inkSoft)
                            if current.isManuallyDry {
                                Text("乾燥済み")
                                    .font(Retro.font(13))
                                    .foregroundStyle(Retro.blue)
                            }
                            Button {
                                sheet = .breakdown
                            } label: {
                                Text("？")
                                    .font(Retro.font(13))
                                    .foregroundStyle(Retro.inkSoft)
                                    .frame(width: 20, height: 20)
                                    .overlay(
                                        Rectangle().strokeBorder(Retro.frameSoft.opacity(0.7), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("日数の内訳")
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("約")
                                .font(Retro.font(15))
                                .foregroundStyle(Retro.ink)
                            Text("\(current.adjustedTouchDays)")
                                .font(Retro.font(34))
                                .foregroundStyle(Retro.accent)
                            Text("日")
                                .font(Retro.font(15))
                                .foregroundStyle(Retro.ink)
                        }
                        Text("\(dayText) ごろ")
                            .font(Retro.font(13))
                            .foregroundStyle(Retro.inkSoft)
                        PixelProgressBar(value: current.progress(), height: 10)
                            .padding(.top, 2)
                    }
                    Spacer(minLength: 0)
                    UrumaruView(face: current.face(), size: 96)
                }
                Text(current.advice())
                    .font(Retro.font(14))
                    .foregroundStyle(Retro.inkSoft)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var detailPanel: some View {
        RetroPanel(padding: 12) {
            VStack(spacing: 10) {
                RetroInfoRow(label: "次の重ね塗り", value: current.overpaintText)
                RetroDivider()
                RetroInfoRow(label: "完全乾燥（ニス）", value: current.varnishText)
                RetroDivider()
                finishRow
                if !current.catalogColors.isEmpty {
                    RetroDivider()
                    colorsSection
                }
            }
        }
    }

    /// このあとの予定（登録後に切り替えられる）。
    private var finishRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("このあとは")
                .font(Retro.font(14))
                .foregroundStyle(Retro.inkSoft)
            Spacer(minLength: 8)
            Menu {
                ForEach(WorkFinish.allCases) { finish in
                    Button {
                        setFinish(finish)
                    } label: {
                        if current.finish == finish {
                            Label(finish.label, systemImage: "checkmark")
                        } else {
                            Text(finish.label)
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(current.finish.label)
                        .font(Retro.font(15))
                        .foregroundStyle(Retro.ink)
                    PixelArrowView(height: 8, color: Retro.inkSoft)
                        .rotationEffect(.degrees(90))
                }
                .contentShape(Rectangle())
            }
        }
    }

    /// 日数の内訳（？ で開く）。
    private var breakdownSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("この日数の内訳")
                    .font(Retro.font(16))
                    .foregroundStyle(Retro.ink)
                Spacer(minLength: 8)
                Button {
                    sheet = nil
                } label: {
                    Text("× 閉じる")
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.inkSoft)
                }
                .buttonStyle(.plain)
            }

            Text("標準の3日に、選んだ条件をかけ合わせて出しています。")
                .font(Retro.font(13))
                .foregroundStyle(Retro.inkSoft)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 7) {
                ForEach(Array(current.conditions.enumerated()), id: \.offset) { _, condition in
                    Text(condition)
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let adjustText = breakdownAdjustText {
                    Text(adjustText)
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.blue)
                }
                if !current.catalogColors.isEmpty {
                    Text("色は公式カタログの実測日数で計算")
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.inkSoft)
                }
            }

            Rectangle()
                .fill(Retro.frameSoft.opacity(0.5))
                .frame(height: 1)

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("指触乾燥")
                    .font(Retro.font(13))
                    .foregroundStyle(Retro.inkSoft)
                Spacer(minLength: 8)
                Text("約\(current.adjustedTouchDays)日（\(current.shortDateText)）")
                    .font(Retro.font(15))
                    .foregroundStyle(Retro.ink)
            }

            Text("重ね塗りは指触乾燥の2倍、ニスは60倍（30〜180日）で計算します。")
                .font(Retro.font(13))
                .foregroundStyle(Retro.inkSoft)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(20)
        .presentationDetents([.medium])
        .retroCanvasBackground()
    }

    private var breakdownAdjustText: String? {
        guard let offset = current.dayOffset, offset != 0 else { return nil }
        let sign = offset > 0 ? "+" : "−"
        return "予定日の調整 \(sign)\(abs(offset))日"
    }

    private func setFinish(_ finish: WorkFinish) {
        var updated = current
        updated.finish = finish
        current = updated
        store.update(updated)
    }

    private var colorsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("選んだ絵具")
                    .font(Retro.font(14))
                    .foregroundStyle(Retro.inkSoft)
                Spacer(minLength: 8)
                Text("\(current.catalogColors.count)色")
                    .font(Retro.font(13))
                    .foregroundStyle(Retro.inkSoft)
            }
            ForEach(current.catalogColors) { color in
                HStack(spacing: 8) {
                    Rectangle()
                        .fill(Color(hex: PaintSwatch.colorValue(for: color)))
                        .frame(width: 14, height: 14)
                        .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 1))
                    Text(color.name)
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.ink)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 4)
                    Text(color.dryingText)
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.inkSoft)
                        .lineLimit(1)
                }
            }
        }
    }

    /// 下部のコンパクトな操作行。大きな枠ボタンは置かない。
    private var compactActions: some View {
        HStack(spacing: 16) {
            Menu {
                Button {
                    openGoogleCalendar()
                } label: {
                    if current.googleAt != nil {
                        Label("Google（登録済み）", systemImage: "checkmark")
                    } else {
                        Text("Google カレンダー")
                    }
                }
                Button {
                    prepareCalendarEvent()
                } label: {
                    if current.calendarAt != nil {
                        Label("iOSカレンダー（登録済み）", systemImage: "checkmark")
                    } else {
                        Text("iOSカレンダー")
                    }
                }
                Button {
                    prepareReminder()
                } label: {
                    if current.reminderListAt != nil {
                        Label("リマインダー（登録済み）", systemImage: "checkmark")
                    } else {
                        Text("リマインダー")
                    }
                }
            } label: {
                compactLabel("カレンダーに追加")
            }

            Menu {
                Button("-1日") { adjust(-1) }
                Button("+1日") { adjust(1) }
                Button("+3日") { adjust(3) }
                Divider()
                Button(current.isManuallyDry ? "乾燥中に戻す" : "乾燥済みにする") {
                    toggleManualDry()
                }
            } label: {
                compactLabel("調整")
            }

            if let onNextLayer {
                Button {
                    onNextLayer(current)
                } label: {
                    Text("＋ 重ね塗り")
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.ink)
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)

            Button {
                showsDeleteConfirm = true
            } label: {
                Text("削除")
                    .font(Retro.font(14))
                    .foregroundStyle(Retro.warn)
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .alert("この作品を削除しますか？", isPresented: $showsDeleteConfirm) {
                Button("削除する", role: .destructive) {
                    // iOS カレンダー・リマインダー・通知も一緒に片づける。
                    WorkDeletion.perform(current, store: store)
                    onClose()
                }
                Button("キャンセル", role: .cancel) {}
            } message: {
                Text("削除すると元に戻せません。")
            }
        }
        .padding(.top, 2)
    }

    private func compactLabel(_ title: String) -> some View {
        HStack(spacing: 3) {
            Text(title)
                .font(Retro.font(13))
                .foregroundStyle(Retro.inkSoft)
            PixelArrowView(height: 7, color: Retro.inkSoft)
                .rotationEffect(.degrees(90))
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    private var isShowingAlert: Binding<Bool> {
        Binding(
            get: { alertKind != nil },
            set: { if !$0 { alertKind = nil } }
        )
    }

    // MARK: 予定日の調整・手動完了

    private func adjust(_ delta: Int) {
        var updated = current
        let minimum = 1 - updated.touchDays
        updated.dayOffset = max(minimum, min(60, (updated.dayOffset ?? 0) + delta))
        current = updated
        store.update(updated)
    }

    private func toggleManualDry() {
        var updated = current
        updated.manualDry = !updated.isManuallyDry
        current = updated
        store.update(updated)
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
        var text = "重ね塗りは\(record.overpaintText)、ワニス保護は\(record.varnishText)。\n条件：\(record.conditionSummary)"
        if !record.catalogColors.isEmpty {
            let names = record.catalogColors.map { "\($0.name)（\($0.dryingText)）" }.joined(separator: "、")
            text += "\n公式カタログ：\(names)"
        }
        return text
    }

    // MARK: カレンダー

    /// 予定を組み立て、iOS 標準のカレンダー追加画面（EKEventEditViewController）を開く。
    /// ここでは保存しない。保存は標準画面の「追加」に任せる。
    private func prepareCalendarEvent() {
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
            // 許可のアラートが閉じきってから標準画面を出す。
            try? await Task.sleep(for: .milliseconds(250))

            guard let target = events.defaultCalendarForNewEvents
                ?? events.calendars(for: .event).first(where: { $0.allowsContentModifications })
            else {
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
            sheet = .calendar(event)
        }
    }

    /// 標準画面が閉じたとき。追加されたときだけ「登録済み」にする。
    private func finishCalendarEditor(saved: Bool, event: EKEvent) {
        sheet = nil
        guard saved else { return }
        var updated = current
        updated.calendarAt = Date()
        // 作品を消すときに一緒に消せるよう、登録された予定の識別子を覚えておく。
        updated.calendarEventIdentifier = event.eventIdentifier
        current = updated
        store.update(updated)
        status = "カレンダーに登録しました（\(updated.shortDateText)）"
    }

    // MARK: リマインダー

    /// リマインダーは iOS 標準の編集画面がないため、先に内容を確かめる確認シートを開く。
    private func prepareReminder() {
        let events = eventStore
        let record = current
        let title = eventTitle(for: record)
        let notes = notesText(for: record)
        let calendar = Calendar.current
        let fallback = ReminderSchedule.fireDate(on: record.dryDate(calendar: calendar), calendar: calendar)
            ?? Date()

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
            // 許可のアラートが閉じきってから確認シートを出す。
            try? await Task.sleep(for: .milliseconds(250))

            guard events.defaultCalendarForNewReminders() != nil else {
                alertKind = .reminderFailed
                return
            }
            sheet = .reminder(ReminderDraft(title: title, notes: notes, fireDate: fallback))
        }
    }

    /// 確認シートで「追加」を押したとき。編集された内容でリマインダーを作る。
    private func saveReminder(title: String, notes: String, fireDate: Date) {
        let events = eventStore
        let record = current
        let calendar = Calendar.current
        let workStore = store
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalTitle = trimmed.isEmpty ? eventTitle(for: record) : trimmed

        sheet = nil

        Task { @MainActor in
            // シートが閉じきってから処理して、アラートがシートの裏に出ないようにする。
            try? await Task.sleep(for: .milliseconds(320))

            var components = ReminderSchedule.dateComponents(for: fireDate, calendar: calendar)
            // EKReminder の期日は日時要素だけで渡す（Calendar そのものは持たせない）。
            components.calendar = nil
            guard ReminderSchedule.isValid(components),
                  let target = events.defaultCalendarForNewReminders()
            else {
                alertKind = .reminderFailed
                return
            }

            let reminder = EKReminder(eventStore: events)
            reminder.calendar = target
            reminder.title = finalTitle
            reminder.notes = notes
            reminder.dueDateComponents = components
            reminder.addAlarm(EKAlarm(absoluteDate: fireDate))
            do {
                try events.save(reminder, commit: true)
                var updated = record
                updated.reminderListAt = Date()
                // 作品を消すときに一緒に消せるよう、登録されたリマインダーの識別子を覚えておく。
                updated.reminderIdentifier = reminder.calendarItemIdentifier
                current = updated
                workStore.update(updated)
                status = "リマインダーに追加しました（\(ResultScreen.dateText(fireDate))）"
            } catch {
                alertKind = .reminderFailed
            }
        }
    }

    private static func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M月d日（E）H:mm"
        return formatter.string(from: date)
    }

    // MARK: Googleカレンダー

    private func openGoogleCalendar() {
        let record = current
        let calendar = Calendar.current
        let workStore = store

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
            guard accepted else {
                DispatchQueue.main.async { alertKind = .googleFailed }
                return
            }
            DispatchQueue.main.async {
                var updated = record
                updated.googleAt = Date()
                current = updated
                workStore.update(updated)
            }
        }
    }

    // MARK: 通知

    /// 通知は押した瞬間に予約せず、許可を確かめてから内容を見直す確認シートを開く。
    private func prepareNotification() {
        let record = current
        let fireDate = NotificationPlan.proposedFireDate(dryDate: record.dryDate(), now: Date())
        let title = notificationTitle(for: record)
        let message = LocalNotificationSheet.defaultMessage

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

            // 許可のアラートが閉じきってから確認シートを出す。
            try? await Task.sleep(for: .milliseconds(250))
            sheet = .notification(NotificationDraft(title: title, message: message, fireDate: fireDate))
        }
    }

    /// 確認シートで「予約する」を押したとき。編集された内容で予約する。
    private func saveNotification(title: String, message: String, fireDate: Date) {
        let record = current
        let identifier = WorkDeletion.notificationIdentifier(for: record)
        let plan = NotificationPlan.make(fireDate: fireDate, now: Date())
        let workStore = store
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalTitle = trimmedTitle.isEmpty ? notificationTitle(for: record) : trimmedTitle
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalMessage = trimmedMessage.isEmpty ? LocalNotificationSheet.defaultMessage : trimmedMessage

        sheet = nil

        Task { @MainActor in
            // シートが閉じきってから予約して、アラートがシートの裏に出ないようにする。
            try? await Task.sleep(for: .milliseconds(320))

            let content = UNMutableNotificationContent()
            content.title = finalTitle
            content.body = finalMessage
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

            let center = UNUserNotificationCenter.current()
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
