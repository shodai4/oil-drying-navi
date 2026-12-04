import SwiftUI

/// 左スワイプで背後から「削除」ボタンが出る行。
/// カードそのものの枠・余白・高さは変えず、位置だけを動かす。
/// カードを Button で包むと、指を離したときのタップ確定がスワイプと競合して
/// 開いたカードが戻ってしまうため、前面は onTapGesture で受ける。
struct SwipeToDeleteRow<Content: View>: View {
    var isOpen: Bool
    var onReveal: () -> Void
    var onHide: () -> Void
    var onTap: () -> Void
    var onDelete: () -> Void
    @ViewBuilder var content: () -> Content

    /// 横に引っぱっている量（指の動きそのまま）。
    @State private var dragOffset: CGFloat = 0
    /// このドラッグを横スワイプとして扱うか。一度決めたら指を離すまで変えない。
    @State private var lockedAxis: Axis?

    private var offset: CGFloat {
        let base: CGFloat = isOpen ? -swipeDeleteButtonWidth : 0
        // 左はボタン幅まで、右は 0 で止める。
        return min(0, max(-swipeDeleteButtonWidth - 12, base + dragOffset))
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            // 背面：右端の赤い「削除」。カードと同じ高さで、開いているときだけ押せる。
            Button(action: onDelete) {
                Text("削除")
                    .font(Retro.font(14))
                    .foregroundStyle(Retro.canvas)
                    .frame(width: swipeDeleteButtonWidth)
                    .frame(maxHeight: .infinity)
                    .background(Retro.warn)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("削除")
            .allowsHitTesting(isOpen)

            // 前面：カード本体。位置だけを動かす。
            content()
                .contentShape(Rectangle())
                .offset(x: offset)
                .onTapGesture {
                    if isOpen {
                        onHide()
                    } else {
                        onTap()
                    }
                }
        }
        // カードが行の外へはみ出さないように、行の幅で切る（セルのスワイプと同じ見え方）。
        .clipped()
        .simultaneousGesture(swipe)
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 16)
            .onChanged { value in
                if lockedAxis == nil {
                    // 最初に大きく動いた向きで、このドラッグの扱いを決める。
                    let dx = abs(value.translation.width)
                    let dy = abs(value.translation.height)
                    guard dx > dy else { return }
                    lockedAxis = .horizontal
                }
                guard lockedAxis == .horizontal else { return }
                dragOffset = value.translation.width
            }
            .onEnded { value in
                let wasHorizontal = lockedAxis == .horizontal
                lockedAxis = nil
                guard wasHorizontal else {
                    withAnimation(.easeOut(duration: 0.16)) { dragOffset = 0 }
                    return
                }
                let base: CGFloat = isOpen ? -swipeDeleteButtonWidth : 0
                let settled = base + value.translation.width
                // 指を速く払ったときは、離した位置より先まで行き先を見る。
                let predicted = base + value.predictedEndTranslation.width
                let shouldOpen = settled < -swipeDeleteButtonWidth * 0.4
                    || predicted < -swipeDeleteButtonWidth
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
}

private let swipeDeleteButtonWidth: CGFloat = 76
