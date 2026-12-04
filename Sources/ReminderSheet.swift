import SwiftUI

// リマインダーには iOS 標準の編集画面がないため、内容を確かめてから追加する確認シート。
// 出す文字は見出しと項目名だけにして、説明文は置かない。
struct ReminderSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var notes: String
    @State private var fireDate: Date

    let onAdd: (String, String, Date) -> Void

    init(
        title: String,
        notes: String,
        fireDate: Date,
        onAdd: @escaping (String, String, Date) -> Void
    ) {
        _title = State(initialValue: title)
        _notes = State(initialValue: notes)
        _fireDate = State(initialValue: fireDate)
        self.onAdd = onAdd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text("リマインダー")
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

            RetroField(label: "メモ", size: 14) {
                TextField("", text: $notes, axis: .vertical)
                    .lineLimit(2...4)
            }

            RetroButton(title: "追加する", showsArrow: false, showsCheck: true, kind: .primary) {
                onAdd(title, notes, fireDate)
            }
            .padding(.top, 2)

            Spacer(minLength: 0)
        }
        .padding(20)
        .presentationDetents([.medium, .large])
        .retroCanvasBackground()
    }
}
