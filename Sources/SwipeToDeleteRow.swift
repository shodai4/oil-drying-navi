import SwiftUI

/// 左スワイプで背後から「削除」ボタンが出る行。
/// カードそのものの枠・余白・高さは変えず、位置だけを動かす。
/// 縦スクロールは `simultaneousGesture` で邪魔しない。
struct SwipeToDeleteRow<Content: View>: View {
    var isOpen: Bool
    var onReveal: () -> Void
    var onHide: () -> Void
    var onTap: () -> Void
    var onDelete: () -> Void
    @ViewBuilder var content: () -> Content

    /// 横に引っぱっている量（指の動きそのまま）。
    @State private var dragOffset: CGFloat = 0

    private var offset: CGFloat {
        let base: CGFloat = isOpen ? -swipeDeleteButtonWidth : 0
        // 左はボタン幅まで、右は 0 で止める。
        return min(0, max(-swipeDeleteButtonWidth - 12, base + dragOffset))
    }

    var body: some View {
        Button {
            if isOpen {
                onHide()
            } else {
                onTap()
            }
        } label: {
            content()
        }
        .buttonStyle(RetroPressStyle())
        // カードだけを動かし、赤い削除ボタンは行の右端に残す。
        .offset(x: offset)
        .background(alignment: .trailing) {
            GeometryReader { geo in
                Button(action: onDelete) {
                    Text("削除")
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.canvas)
                        .frame(width: swipeDeleteButtonWidth, height: geo.size.height)
                        .background(Retro.warn)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("削除")
                .frame(width: geo.size.width, height: geo.size.height, alignment: .trailing)
            }
        }
        // カードが行の外へはみ出さないように、行の幅で切る（セルのスワイプと同じ見え方）。
        .clipped()
        .simultaneousGesture(swipe)
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                guard isHorizontal(value) else { return }
                dragOffset = value.translation.width
            }
            .onEnded { value in
                guard isHorizontal(value) else {
                    withAnimation(.easeOut(duration: 0.16)) { dragOffset = 0 }
                    return
                }
                let base: CGFloat = isOpen ? -swipeDeleteButtonWidth : 0
                let shouldOpen = base + value.translation.width < -swipeDeleteButtonWidth / 2
                withAnimation(.easeOut(duration: 0.16)) {
                    dragOffset = 0
                    if shouldOpen {
                        onReveal()
                    } else {
                        onHide()
                    }
                }
            }
    }

    private func isHorizontal(_ value: DragGesture.Value) -> Bool {
        abs(value.translation.width) > abs(value.translation.height)
    }
}

private let swipeDeleteButtonWidth: CGFloat = 76
