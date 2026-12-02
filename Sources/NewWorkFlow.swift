import Foundation
import SwiftUI

/// 「新規登録」タブの流れ（作品名 → 条件をまとめて選ぶ → 結果）。
final class NewWorkFlow: ObservableObject {
    enum Stage: Equatable {
        case name
        case questions
        case result
    }

    @Published var stage: Stage = .name
    @Published var title = ""
    /// 5問の回答（下地・画用液・絵具の色・塗りの厚み・部屋の状態）。
    @Published var answers: [Int] = DryingQuestion.defaults(month: NewWorkFlow.currentMonth)
    @Published var picks: [HolbeinCatalog.Paint] = []
    @Published var manufacturer: DryingManufacturer = .none
    @Published var finish: WorkFinish = .overpaint
    @Published var record: WorkRecord?
    @Published var showingCatalog = false

    static var currentMonth: Int {
        Calendar.current.component(.month, from: Date())
    }

    var totalQuestions: Int { DryingQuestion.allCases.count }

    var autoTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M月d日"
        return "無題（\(formatter.string(from: Date()))）"
    }

    func reset() {
        stage = .name
        title = ""
        answers = DryingQuestion.defaults(month: Self.currentMonth)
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

    /// 作品名の画面から条件の画面へ。名前が空（サイズだけ）なら自動の名前を付ける。
    /// 条件は季節に合わせた初期値から始める。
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
        answers = DryingQuestion.defaults(month: Self.currentMonth)
        stage = .questions
    }

    func selectedIndex(for question: DryingQuestion) -> Int? {
        guard let position = DryingQuestion.allCases.firstIndex(of: question),
              answers.indices.contains(position) else { return nil }
        return answers[position]
    }

    /// チップで選び直す。絵具の色を選び直したら、名前で選んだ色は解除する。
    func choose(_ index: Int, for question: DryingQuestion) {
        guard let position = DryingQuestion.allCases.firstIndex(of: question),
              question.options.indices.contains(index) else { return }
        if question == .pigment {
            picks = []
        }
        while answers.count < totalQuestions {
            answers.append(1)
        }
        answers[position] = index
    }

    /// 前回の条件が使えるか（件数と選択肢の範囲が合っているか）。
    func canUseLastConditions(_ store: WorkStore) -> Bool {
        guard let last = store.lastAnswers, last.count == totalQuestions else { return false }
        for (index, question) in DryingQuestion.allCases.enumerated()
        where !question.options.indices.contains(last[index]) {
            return false
        }
        return true
    }

    /// 前回の条件を5項目そろってセットする。
    @discardableResult
    func applyLastConditions(_ store: WorkStore) -> Bool {
        guard canUseLastConditions(store), let last = store.lastAnswers else { return false }
        answers = last
        picks = []
        return true
    }

    /// 絵具カタログで「決定」したとき。色を覚えて条件の画面へ戻る。
    func applyPicks(_ colors: [HolbeinCatalog.Paint]) {
        picks = colors
        showingCatalog = false
    }

    /// 選んだ条件で診断して結果を出す。
    @discardableResult
    func completeRegistration(store: WorkStore) -> Bool {
        var picked: [DryingOption] = []
        for (index, question) in DryingQuestion.allCases.enumerated() {
            guard answers.indices.contains(index), question.options.indices.contains(answers[index]) else { return false }
            picked.append(question.options[answers[index]])
        }
        let result = DryingResult(options: picked, manufacturer: manufacturer, catalogColors: picks)
        let record = WorkRecord(title: title, result: result, finish: finish)
        self.record = record
        store.add(record)
        store.rememberAnswers(answers)
        withAnimation(.easeInOut(duration: 0.2)) { stage = .result }
        return true
    }
}
