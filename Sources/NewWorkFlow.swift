import Foundation
import SwiftUI

/// 「新規登録」タブの流れ（作品名 → STEP 1/6〜6/6 → 結果）。
final class NewWorkFlow: ObservableObject {
    enum Stage: Equatable {
        case name
        case questions
        case result
    }

    @Published var stage: Stage = .name
    @Published var title = ""
    @Published var step = 0
    @Published var answers: [Int] = []
    @Published var picks: [HolbeinCatalog.Paint] = []
    @Published var manufacturer: DryingManufacturer = .none
    @Published var finish: WorkFinish = .overpaint
    @Published var record: WorkRecord?
    @Published var showingCatalog = false

    var totalSteps: Int { DryingQuestion.allCases.count }

    var currentQuestion: DryingQuestion {
        DryingQuestion.allCases[min(max(step, 0), totalSteps - 1)]
    }

    var autoTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M月d日"
        return "無題（\(formatter.string(from: Date()))）"
    }

    func reset() {
        stage = .name
        title = ""
        step = 0
        answers = []
        picks = []
        manufacturer = .none
        finish = .overpaint
        record = nil
        showingCatalog = false
    }

    /// 絵具図鑑から色を持ってきて登録をはじめる。
    func start(with colors: [HolbeinCatalog.Paint]) {
        reset()
        picks = colors
    }

    /// 結果画面から、同じ作品名のまま次の層を登録する。
    func startNextLayer(from previous: WorkRecord) {
        reset()
        title = previous.title
    }

    /// 作品名の画面へ戻る（入力した名前とサイズは残す）。
    func backToName() {
        stage = .name
    }

    /// 作品名の画面から質問へ。名前が空（サイズだけ）なら自動の名前を付ける。
    func proceedFromName() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = SizeNotation.namePart(of: trimmed)
        if name.isEmpty {
            if let size = SizeNotation.token(in: trimmed) {
                title = "\(autoTitle) \(size)"
            } else {
                title = autoTitle
            }
        } else {
            title = trimmed
        }
        stage = .questions
        step = 0
        answers = []
    }

    func choose(_ index: Int, store: WorkStore) {
        guard currentQuestion.options.indices.contains(index) else { return }
        // 乾燥区分を選び直したら、絵具名で選んだ色は解除する。
        if currentQuestion == .pigment {
            picks = []
        }
        setAnswer(index, at: step)
        if currentQuestion == .finish, WorkFinish.allCases.indices.contains(index) {
            finish = WorkFinish.allCases[index]
        }
        if step < totalSteps - 1 {
            withAnimation(.easeInOut(duration: 0.18)) { step += 1 }
        } else {
            complete(store: store)
        }
    }

    func goBack() {
        guard step > 0 else { return }
        withAnimation(.easeInOut(duration: 0.18)) { step -= 1 }
        if answers.count > step {
            answers.removeSubrange(step...)
        }
    }

    /// 絵具カタログで「決定」したとき。色を覚えて質問へ戻る。
    func applyPicks(_ colors: [HolbeinCatalog.Paint]) {
        picks = colors
        guard !colors.isEmpty else { return }
        if answers.indices.contains(2) {
            answers[2] = 1
        } else {
            while answers.count < 2 { answers.append(0) }
            answers.append(1)
        }
        showingCatalog = false
    }

    /// 絵具を選んだあと、その色のまま次のSTEPへ。
    func advanceFromPicks() {
        guard !picks.isEmpty, step < totalSteps - 1 else { return }
        withAnimation(.easeInOut(duration: 0.18)) { step += 1 }
    }

    private func setAnswer(_ index: Int, at step: Int) {
        if answers.indices.contains(step) {
            answers[step] = index
        } else {
            while answers.count < step { answers.append(0) }
            answers.append(index)
        }
    }

    private func complete(store: WorkStore) {
        var picked: [DryingOption] = []
        for (index, question) in DryingQuestion.allCases.enumerated() {
            guard answers.indices.contains(index), question.options.indices.contains(answers[index]) else { return }
            picked.append(question.options[answers[index]])
        }
        let result = DryingResult(options: picked, manufacturer: manufacturer, catalogColors: picks)
        let record = WorkRecord(title: title, result: result, finish: finish)
        self.record = record
        store.add(record)
        withAnimation(.easeInOut(duration: 0.2)) { stage = .result }
    }
}
