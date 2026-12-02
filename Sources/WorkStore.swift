import Foundation
import Combine

/// 登録した作品の保存先（UserDefaults に JSON）。
final class WorkStore: ObservableObject {
    static let storageKey = "oil-drying-works.v1"
    static let lastAnswersKey = "oil-drying-last-answers.v1"

    @Published private(set) var works: [WorkRecord] = []

    private let defaults: UserDefaults
    private let key: String
    private let lastAnswersStoreKey: String

    init(
        defaults: UserDefaults = .standard,
        key: String = WorkStore.storageKey,
        lastAnswersKey: String = WorkStore.lastAnswersKey
    ) {
        self.defaults = defaults
        self.key = key
        self.lastAnswersStoreKey = lastAnswersKey
        load()
    }

    /// 直前に登録した作品の条件（各質問で選んだ選択肢の番号）。
    var lastAnswers: [Int]? {
        defaults.array(forKey: lastAnswersStoreKey) as? [Int]
    }

    func rememberAnswers(_ answers: [Int]) {
        guard !answers.isEmpty else { return }
        defaults.set(answers, forKey: lastAnswersStoreKey)
    }

    func load() {
        guard let data = defaults.data(forKey: key) else {
            works = []
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        works = (try? decoder.decode([WorkRecord].self, from: data)) ?? []
    }

    func add(_ record: WorkRecord) {
        works.insert(record, at: 0)
        save()
    }

    func update(_ record: WorkRecord) {
        guard let index = works.firstIndex(where: { $0.id == record.id }) else { return }
        works[index] = record
        save()
    }

    func remove(id: UUID) {
        works.removeAll { $0.id == id }
        save()
    }

    /// 乾燥中を先に、予定日の近い順。乾いたものは後ろに新しい順。
    var sortedWorks: [WorkRecord] {
        let drying = works.filter { !$0.isDryNow }.sorted { $0.dryDate() < $1.dryDate() }
        let dry = works.filter(\.isDryNow).sorted { $0.createdAt > $1.createdAt }
        return drying + dry
    }

    var dryingCount: Int {
        works.filter { !$0.isDryNow }.count
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(works) else { return }
        defaults.set(data, forKey: key)
    }
}
