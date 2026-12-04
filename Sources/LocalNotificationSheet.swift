import SwiftUI

// 通知は押した瞬間に予約されてしまうため、内容を確かめてから予約する確認シート。
// 出す文字は見出しと項目名だけにして、説明文は置かない。
struct LocalNotificationSheet: View {
    @Environment(\.dismiss) private var dismiss

    /// メッセージ欄の初期値。空のまま予約したときもこれを使う。
    static let defaultMessage = "塗面にそっと触れて、乾きを確かめてみましょう。"

    @State private var title: String
    @State private var message: String
    @State private var fireDate: Date

    let onSchedule: (String, String, Date) -> Void

    init(
        title: String,
        message: String,
        fireDate: Date,
        onSchedule: @escaping (String, String, Date) -> Void
    ) {
        _title = State(initialValue: title)
        _message = State(initialValue: message)
        _fireDate = State(initialValue: fireDate)
        self.onSchedule = onSchedule
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text("リマインド通知")
                    .font(Retro.font(17))
                    .foregroundStyle(Retro.ink)
                Spacer(minLength: 8)
                Button {
                    dismiss()
                } label: {
                    Text("× 閉じる")
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.inkSoft)
                }
                .buttonStyle(.plain)
            }

            RetroField(label: "タイトル") {
                TextField("", text: $title)
                    .lineLimit(1)
            }

            HStack(alignment: .center, spacing: 10) {
                Text("日時")
                    .font(Retro.font(14))
                    .foregroundStyle(Retro.inkSoft)
                Spacer(minLength: 8)
                DatePicker(
                    "",
                    selection: $fireDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
            }

            RetroField(label: "メッセージ", size: 14) {
                TextField("", text: $message, axis: .vertical)
                    .lineLimit(2...4)
            }

            RetroButton(title: "予約する", showsArrow: false, showsCheck: true, kind: .primary) {
                onSchedule(title, message, fireDate)
            }
            .padding(.top, 2)

            Spacer(minLength: 0)
        }
        .padding(20)
        .presentationDetents([.medium, .large])
        .retroCanvasBackground()
    }
}
