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
                ResultScreen(record: record) {
                    flow.reset()
                    onOpenList()
                }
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

    private let sizes = ["S0号", "F3号", "F4号", "F6号"]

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
                    Text("よく使うサイズ（タップで追記）")
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.inkSoft)
                    HStack(spacing: 6) {
                        ForEach(sizes, id: \.self) { size in
                            RetroChip(title: size, selected: flow.title.contains(size)) {
                                append(size)
                            }
                        }
                    }
                }

                if !flow.picks.isEmpty {
                    Text("選んだ絵具：\(flow.picks.map(\.name).joined(separator: "、"))")
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.blue)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(spacing: 8) {
                    RetroButton(title: "この名前で次へ進む", kind: .primary) {
                        nameFocused = false
                        flow.proceedFromName()
                    }
                    RetroButton(title: "名前を自動にして進む", showsArrow: false, kind: .secondary) {
                        nameFocused = false
                        flow.proceedFromName(autoNamed: true)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
    }

    private func append(_ size: String) {
        guard !flow.title.contains(size) else { return }
        let trimmed = flow.title.trimmingCharacters(in: .whitespacesAndNewlines)
        flow.title = trimmed.isEmpty ? size : "\(trimmed) \(size)"
    }
}

// MARK: - ③ 質問（STEP 1/6〜6/6）

private struct QuestionStageView: View {
    @ObservedObject var flow: NewWorkFlow
    @EnvironmentObject private var store: WorkStore
    var onOpenList: () -> Void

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

                        if question == .pigment {
                            catalogRow
                        }

                        VStack(spacing: 7) {
                            ForEach(question.options.indices, id: \.self) { index in
                                choiceRow(index: index, label: question.options[index].label)
                            }
                        }

                        if question == .pigment, !flow.picks.isEmpty {
                            RetroButton(title: "この \(flow.picks.count) 色で次へ進む", kind: .primary) {
                                flow.advanceFromPicks()
                            }
                        }
                    }
                }

                if flow.step > 0 {
                    Button {
                        flow.goBack()
                    } label: {
                        HStack(spacing: 5) {
                            PixelArrowView(flipped: true, height: 9, color: Retro.inkSoft)
                            Text("戻る")
                                .font(Retro.font(12))
                                .foregroundStyle(Retro.inkSoft)
                        }
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .sheet(isPresented: $flow.showingCatalog) {
            CatalogView(
                picks: $flow.picks,
                showsDecide: true,
                onDecide: { flow.applyPicks(flow.picks) },
                onClose: { flow.showingCatalog = false }
            )
        }
    }

    private var catalogRow: some View {
        Button {
            flow.showingCatalog = true
        } label: {
            HStack(spacing: 8) {
                PixelArrowView(height: 9, color: Retro.accent)
                VStack(alignment: .leading, spacing: 3) {
                    Text("絵具名から選ぶ（ホルベイン）")
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.accent)
                    Text(flow.picks.isEmpty
                         ? "全\(HolbeinCatalog.all.count)色から選べるよ"
                         : flow.picks.map(\.name).joined(separator: "、"))
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.inkSoft)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                }
                Spacer(minLength: 4)
                if !flow.picks.isEmpty {
                    Text("\(flow.picks.count)色")
                        .font(Retro.font(11))
                        .foregroundStyle(Retro.blue)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(flow.picks.isEmpty ? Retro.panel : Retro.accentSoft)
            .overlay(Rectangle().strokeBorder(Retro.frameSoft, lineWidth: 1))
        }
        .buttonStyle(RetroPressStyle())
    }

    private func choiceRow(index: Int, label: String) -> some View {
        let selected = selectedIndex == index
        return Button {
            flow.choose(index, store: store)
        } label: {
            HStack(spacing: 8) {
                PixelArrowView(height: 9, color: Retro.accent)
                    .opacity(selected ? 1 : 0)
                Text(label)
                    .font(Retro.font(14))
                    .foregroundStyle(Retro.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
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
