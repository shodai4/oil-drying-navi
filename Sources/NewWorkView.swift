import Foundation
import SwiftUI

/// 「新規登録」タブ。作品名 → STEP 1/6〜6/6 → 結果。
struct NewWorkView: View {
    @ObservedObject var flow: NewWorkFlow
    var onOpenList: () -> Void

    var body: some View {
        switch flow.stage {
        case .name:
            NameStageView(flow: flow, onOpenList: onOpenList)
        case .questions:
            QuestionStageView(flow: flow, onOpenList: onOpenList)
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
                            .font(Retro.font(12))
                            .foregroundStyle(Retro.inkSoft)
                    }
                    .buttonStyle(.plain)
                }

                StageView(face: flow.title.isEmpty ? .base : .happy, mascot: 192, height: 216)

                RetroPanel(padding: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("作品の名前を教えてね！")
                            .font(Retro.font(15))
                            .foregroundStyle(Retro.ink)
                        Text("空欄のままで自動で付けられるよ。")
                            .font(Retro.font(12))
                            .foregroundStyle(Retro.inkSoft)
                    }
                }

                TextField("風景画 S0号", text: $flow.title)
                    .font(Retro.font(16))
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
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.inkSoft)
                    SizePullDown(title: $flow.title)
                }

                if !flow.picks.isEmpty {
                    Text("選んだ絵具：\(flow.picks.map(\.name).joined(separator: "、"))")
                        .font(Retro.font(11))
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
                    .font(Retro.font(15))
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

// MARK: - ③ 質問（STEP 1/6〜6/6）

private struct QuestionStageView: View {
    @ObservedObject var flow: NewWorkFlow
    @EnvironmentObject private var store: WorkStore
    var onOpenList: () -> Void

    /// 絵具をカタログで選んでいる最中に3択を押したとき、解除の確認を出すための控え。
    @State private var pendingPigmentChoice: Int?

    private var question: DryingQuestion { flow.currentQuestion }

    private var face: UrumaruFace {
        question == .finish ? .fun : .think
    }

    private var selectedIndex: Int? {
        flow.answers.indices.contains(flow.step) ? flow.answers[flow.step] : nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text("STEP \(flow.step + 1)/\(flow.totalSteps)")
                        .font(Retro.font(12))
                        .foregroundStyle(Retro.accent)
                    StepGauge(total: flow.totalSteps, current: flow.step)
                    Spacer(minLength: 6)
                    Button("やり直す") {
                        flow.reset()
                    }
                    .font(Retro.font(11))
                    .foregroundStyle(Retro.inkSoft)
                    .buttonStyle(.plain)
                }

                StageView(face: face, mascot: 192, height: 216)

                RetroPanel(padding: 12) {
                    VStack(alignment: .leading, spacing: 10) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(question.title)
                                .font(Retro.font(16))
                                .foregroundStyle(Retro.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(question.caption)
                                .font(Retro.font(11))
                                .foregroundStyle(Retro.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        if question == .pigment, !flow.picks.isEmpty {
                            pickedBar
                        }

                        VStack(spacing: 7) {
                            ForEach(question.options.indices, id: \.self) { index in
                                choiceRow(index: index, label: question.options[index].label) {
                                    select(index)
                                }
                            }
                        }

                        if question == .pigment {
                            manufacturerRow
                        }

                        if question == .pigment {
                            catalogRow
                        }
                    }
                }

                backButton
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .alert("選んだ絵具を解除しますか？", isPresented: pigmentConfirmShown) {
            Button("解除して次へ", role: .destructive) {
                guard let index = pendingPigmentChoice else { return }
                flow.picks = []
                pendingPigmentChoice = nil
                flow.choose(index, store: store)
            }
            Button("キャンセル", role: .cancel) { pendingPigmentChoice = nil }
        } message: {
            Text("カタログで選んだ色は外れて、3択の色で計算します。")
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

    /// カタログで選んだ色があるときの「この色で次へ」。
    private var pickedBar: some View {
        Button {
            flow.advanceFromPicks()
        } label: {
            HStack(spacing: 8) {
                PixelArrowView(height: 9, color: Retro.accent)
                VStack(alignment: .leading, spacing: 3) {
                    Text("選んだ絵具（\(flow.picks.count)色）で次へ")
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.accent)
                    Text(flow.picks.map(\.name).joined(separator: "、"))
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.inkSoft)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Retro.accentSoft)
            .overlay(Rectangle().strokeBorder(Retro.accent, lineWidth: 1.4))
        }
        .buttonStyle(RetroPressStyle())
    }

    private var catalogRow: some View {
        Button {
            flow.showingCatalog = true
        } label: {
            HStack(spacing: 8) {
                Text("特定の絵具で調べる（任意）")
                    .font(Retro.font(12))
                    .foregroundStyle(Retro.accent)
                Spacer(minLength: 4)
                if !flow.picks.isEmpty {
                    Text("\(flow.picks.count)色")
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.blue)
                }
                PixelArrowView(height: 8, color: Retro.inkSoft)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Retro.panel)
            .overlay(Rectangle().strokeBorder(Retro.frameSoft.opacity(0.8), lineWidth: 1))
        }
        .buttonStyle(RetroPressStyle())
    }

    private var manufacturerRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("メーカー（任意）")
                .font(Retro.font(11))
                .foregroundStyle(Retro.inkSoft)
            Menu {
                ForEach(DryingManufacturer.allCases) { maker in
                    Button(maker.label) { flow.manufacturer = maker }
                }
            } label: {
                HStack(spacing: 8) {
                    Text(flow.manufacturer.label)
                        .font(Retro.font(13))
                        .foregroundStyle(flow.picks.isEmpty ? Retro.ink : Retro.inkSoft)
                    Spacer(minLength: 8)
                    PixelArrowView(height: 8, color: Retro.inkSoft)
                        .rotationEffect(.degrees(90))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Retro.panel)
                .overlay(Rectangle().strokeBorder(Retro.frameSoft, lineWidth: 1))
                .contentShape(Rectangle())
            }
            .disabled(!flow.picks.isEmpty)
            .opacity(flow.picks.isEmpty ? 1 : 0.5)
            if !flow.picks.isEmpty {
                Text("カタログの色はホルベインの実測値で計算するよ。")
                    .font(Retro.font(10))
                    .foregroundStyle(Retro.inkSoft)
            }
        }
    }

    private var backButton: some View {
        Button {
            if flow.step > 0 {
                flow.goBack()
            } else {
                flow.backToName()
            }
        } label: {
            HStack(spacing: 5) {
                PixelArrowView(flipped: true, height: 9, color: Retro.inkSoft)
                Text(flow.step > 0 ? "戻る" : "作品名へ戻る")
                    .font(Retro.font(12))
                    .foregroundStyle(Retro.inkSoft)
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }

    private var pigmentConfirmShown: Binding<Bool> {
        Binding(
            get: { pendingPigmentChoice != nil },
            set: { if !$0 { pendingPigmentChoice = nil } }
        )
    }

    /// 絵具の3択は、カタログ選択中なら解除の確認をはさむ。
    private func select(_ index: Int) {
        if question == .pigment, !flow.picks.isEmpty {
            pendingPigmentChoice = index
        } else {
            flow.choose(index, store: store)
        }
    }

    private func choiceRow(index: Int, label: String, action: @escaping () -> Void) -> some View {
        let selected = selectedIndex == index
        let caption = question == .finish && WorkFinish.allCases.indices.contains(index)
            ? WorkFinish.allCases[index].caption
            : nil
        return Button(action: action) {
            HStack(alignment: .top, spacing: 8) {
                PixelArrowView(height: 9, color: Retro.accent)
                    .opacity(selected ? 1 : 0)
                    .padding(.top, 5)
                VStack(alignment: .leading, spacing: 3) {
                    Text(label)
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if let caption {
                        Text(caption)
                            .font(Retro.font(11))
                            .foregroundStyle(Retro.inkSoft)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(selected ? Retro.accentSoft : Retro.panel)
            .overlay(
                Rectangle().strokeBorder(
                    selected ? Retro.accent : Retro.frameSoft.opacity(0.75),
                    lineWidth: selected ? 1.6 : 1
                )
            )
        }
        .buttonStyle(RetroPressStyle())
    }
}
