import Foundation
import SwiftUI

/// 「新規登録」タブ。作品名 → 条件をまとめて選ぶ → 結果。
struct NewWorkView: View {
    @ObservedObject var flow: NewWorkFlow
    var onOpenList: () -> Void

    var body: some View {
        switch flow.stage {
        case .name:
            NameStageView(flow: flow, onOpenList: onOpenList)
        case .questions:
            ConditionStageView(flow: flow, onOpenList: onOpenList)
        case .result:
            if let record = flow.record {
                ResultScreen(record: record, closeLabel: "一覧へ", onClose: {
                    flow.reset()
                    onOpenList()
                }, onNextLayer: { previous in
                    flow.startNextLayer(from: previous)
                })
            } else {
                NameStageView(flow: flow, onOpenList: onOpenList)
            }
        }
    }
}

// MARK: - ② 作品名

private struct NameStageView: View {
    @ObservedObject var flow: NewWorkFlow
    var onOpenList: () -> Void

    @FocusState private var nameFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenTopBar(title: "新規登録", titleColor: Retro.blue) {
                    Button {
                        nameFocused = false
                        flow.reset()
                        onOpenList()
                    } label: {
                        Text("× 戻る")
                            .font(Retro.font(14))
                            .foregroundStyle(Retro.inkSoft)
                    }
                    .buttonStyle(.plain)
                }

                StageView(face: flow.title.isEmpty ? .base : .happy, mascot: 96, height: 160)

                Text("作品名（空欄で自動）")
                    .font(Retro.font(14))
                    .foregroundStyle(Retro.inkSoft)

                TextField("風景画 S0号", text: $flow.title)
                    .font(Retro.font(17))
                    .foregroundStyle(Retro.ink)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($nameFocused)
                    .onSubmit { nameFocused = false }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .background(Retro.panel)
                    .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 1.6))

                VStack(alignment: .leading, spacing: 6) {
                    Text("サイズ（形と号数）")
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.inkSoft)
                    SizePullDown(title: $flow.title)
                }

                if !flow.picks.isEmpty {
                    Text("選んだ絵具：\(flow.picks.map(\.name).joined(separator: "、"))")
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.blue)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                RetroButton(title: "次へ進む", kind: .primary) {
                    nameFocused = false
                    flow.proceedFromName()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
    }
}

// MARK: - サイズのプルダウン

/// 作品のサイズ。形（F / P / M / S / SM）→ 号数の順にレトロ枠のメニューから選ぶ。
/// 選ぶと作品名のサイズ表記に反映し、選び直しても二重に追記されない。
private struct SizePullDown: View {
    @Binding var title: String

    private var current: SizeChoice? {
        SizeNotation.token(in: title).flatMap(SizeChoice.init(token:))
    }

    var body: some View {
        Menu {
            Button("なし") { apply(nil) }
            ForEach(CanvasShape.allCases) { shape in
                shapeMenu(shape)
            }
        } label: {
            HStack(spacing: 8) {
                Text(current?.token ?? "サイズを選ぶ")
                    .font(Retro.font(16))
                    .foregroundStyle(current == nil ? Retro.inkSoft : Retro.ink)
                Spacer(minLength: 8)
                PixelArrowView(height: 9, color: Retro.inkSoft)
                    .rotationEffect(.degrees(90))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Retro.panel)
            .overlay(Rectangle().strokeBorder(Retro.frameSoft, lineWidth: 1))
            .contentShape(Rectangle())
        }
    }

    @ViewBuilder
    private func shapeMenu(_ shape: CanvasShape) -> some View {
        if shape.needsNumber {
            Menu {
                ForEach(CanvasSize.numbers, id: \.self) { number in
                    Button("\(shape.rawValue)\(number)号") {
                        apply(SizeChoice(shape: shape, number: number))
                    }
                }
            } label: {
                Text(shape.menuTitle)
            }
        } else {
            Button(shape.menuTitle) { apply(SizeChoice(shape: .sm, number: nil)) }
        }
    }

    private func apply(_ choice: SizeChoice?) {
        title = SizeNotation.replacing(in: title, with: choice?.token)
    }
}

// MARK: - ③ 条件をまとめて選ぶ（5問を1画面）

private struct ConditionStageView: View {
    @ObservedObject var flow: NewWorkFlow
    @EnvironmentObject private var store: WorkStore
    var onOpenList: () -> Void

    /// 絵具をカタログで選んでいる最中に3択を押したとき、解除の確認を出すための控え。
    @State private var pendingPigmentChoice: Int?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenTopBar(title: "新規登録", titleColor: Retro.blue) {
                    Button {
                        flow.backToName()
                    } label: {
                        Text("× 戻る")
                            .font(Retro.font(14))
                            .foregroundStyle(Retro.inkSoft)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 8) {
                    Text(flow.title)
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.inkSoft)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    if flow.canUseLastConditions(store) {
                        Button {
                            flow.applyLastConditions(store)
                        } label: {
                            Text("前回の条件をセット")
                                .font(Retro.font(13))
                                .foregroundStyle(Retro.blue)
                                .padding(.vertical, 6)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                ForEach(DryingQuestion.allCases, id: \.self) { question in
                    section(question)
                }

                RetroButton(title: "診断する", kind: .primary) {
                    if flow.completeRegistration(store: store) {
                        // 2回に1回だけ、結果画面に切り替わったあとで広告を出す。
                        InterstitialAdManager.shared.registrationCompleted()
                    }
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .alert("選んだ絵具を解除しますか？", isPresented: pigmentConfirmShown) {
            Button("解除して選ぶ", role: .destructive) {
                guard let index = pendingPigmentChoice else { return }
                flow.picks = []
                pendingPigmentChoice = nil
                flow.choose(index, for: .pigment)
            }
            Button("キャンセル", role: .cancel) { pendingPigmentChoice = nil }
        } message: {
            Text("カタログで選んだ色は外れて、チップの色で計算します。")
        }
        .sheet(isPresented: $flow.showingCatalog) {
            CatalogView(
                picks: $flow.picks,
                showsDecide: true,
                onDecide: { flow.applyPicks(flow.picks) },
                onClose: { flow.showingCatalog = false }
            )
        }
    }

    private func section(_ question: DryingQuestion) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(question.title)
                .font(Retro.font(15))
                .foregroundStyle(Retro.ink)

            ChipFlow(spacing: 6, lineSpacing: 6) {
                ForEach(question.options.indices, id: \.self) { index in
                    ChoiceChip(
                        title: question.options[index].label,
                        selected: flow.selectedIndex(for: question) == index
                    ) {
                        select(index, question: question)
                    }
                }
            }

            if question == .pigment {
                pigmentExtras
            }
        }
    }

    @ViewBuilder
    private var pigmentExtras: some View {
        if !flow.picks.isEmpty {
            Text("絵具名で \(flow.picks.count) 色を選択中。この色で計算します。")
                .font(Retro.font(13))
                .foregroundStyle(Retro.accent)
                .fixedSize(horizontal: false, vertical: true)
        }
        Button {
            flow.showingCatalog = true
        } label: {
            HStack(spacing: 3) {
                Text("絵具名で調べる")
                    .font(Retro.font(13))
                    .foregroundStyle(Retro.inkSoft)
                PixelArrowView(height: 7, color: Retro.inkSoft)
                Spacer(minLength: 0)
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var pigmentConfirmShown: Binding<Bool> {
        Binding(
            get: { pendingPigmentChoice != nil },
            set: { if !$0 { pendingPigmentChoice = nil } }
        )
    }

    /// 絵具の色は、カタログ選択中なら解除の確認をはさむ。
    private func select(_ index: Int, question: DryingQuestion) {
        if question == .pigment, !flow.picks.isEmpty {
            pendingPigmentChoice = index
        } else {
            flow.choose(index, for: question)
        }
    }
}

// MARK: - チップと折り返しレイアウト

/// 選択肢のチップ。選ぶと色が変わるだけの、枠の薄い小さなボタン。
private struct ChoiceChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Retro.font(14))
                .foregroundStyle(selected ? Retro.accent : Retro.ink)
                .padding(.horizontal, 9)
                .padding(.vertical, 8)
                .background(selected ? Retro.accentSoft : Retro.panel)
                .overlay(
                    Rectangle().strokeBorder(
                        selected ? Retro.accent : Retro.frameSoft.opacity(0.7),
                        lineWidth: selected ? 1.4 : 1
                    )
                )
        }
        .buttonStyle(RetroPressStyle())
    }
}

/// チップを幅に合わせて折り返して並べる。
private struct ChipFlow: Layout {
    var spacing: CGFloat = 6
    var lineSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: maxWidth == .infinity ? x : maxWidth, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}
