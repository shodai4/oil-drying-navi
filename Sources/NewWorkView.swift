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

/// 画布の形。SM（サムホール）だけ号数を持たない。
private enum CanvasShape: String, CaseIterable, Identifiable {
    case f = "F"
    case p = "P"
    case m = "M"
    case s = "S"
    case sm = "SM"

    var id: String { rawValue }
    var needsNumber: Bool { self != .sm }
    var menuTitle: String { self == .sm ? "SM（サムホール）" : rawValue }
}

private enum CanvasSize {
    /// 日本でよく使う号数（0〜100号のうち実用的なもの）。
    static let numbers = [0, 1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20, 25, 30, 40, 50, 60, 80, 100]
}

/// 選んだサイズ（形と号数）。
private struct SizeChoice: Equatable {
    let shape: CanvasShape
    let number: Int?

    init(shape: CanvasShape, number: Int?) {
        self.shape = shape
        self.number = number
    }

    init?(token: String) {
        if token.hasPrefix("SM") {
            self.init(shape: .sm, number: nil)
            return
        }
        guard let first = token.first,
              let shape = CanvasShape(rawValue: String(first)) else { return nil }
        let digits = token.compactMap(\.wholeNumberValue)
        guard !digits.isEmpty else { return nil }
        self.init(shape: shape, number: digits.reduce(0) { $0 * 10 + $1 })
    }

    /// 作品名に入れる表記（例: F4号 / SM）。
    var token: String {
        guard let number, shape.needsNumber else { return shape.rawValue }
        return "\(shape.rawValue)\(number)号"
    }
}

/// 作品名の中のサイズ表記を見つけて差し替える。
private enum SizeNotation {
    private static let regex = try! NSRegularExpression(
        pattern: "(?<![A-Za-z])(?:SM(?![A-Za-z])|[FPSM][ 　]?[0-9０-９]+号)"
    )

    static func token(in text: String) -> String? {
        guard let match = firstMatch(in: text) else { return nil }
        return String(text[match])
    }

    /// サイズ表記があればそこを差し替え、なければ末尾に足す。nil なら表記だけを取り除く。
    static func replacing(in text: String, with token: String?) -> String {
        guard let match = firstMatch(in: text) else {
            guard let token else { return text }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? token : "\(trimmed) \(token)"
        }
        var result = text
        result.replaceSubrange(match, with: token ?? "")
        result = result.replacingOccurrences(
            of: "[ 　]{2,}",
            with: " ",
            options: .regularExpression
        )
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func firstMatch(in text: String) -> Range<String.Index>? {
        let full = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: full) else { return nil }
        return Range(match.range, in: text)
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
