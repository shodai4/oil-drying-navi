import Foundation

// 作品の登録回数と、登録後にインタースティシャル広告を出す回の判定。
// GoogleMobileAds に依存しない純粋な部分なので、自己テストから回数のルールを検証できる。

struct RegistrationCounter {
    static let key = "oil-drying-registration-count.v1"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// これまでの通算の登録回数。
    var count: Int { defaults.integer(forKey: Self.key) }

    /// 作品を1つ登録したときに呼ぶ。通算の回数を返す。
    @discardableResult
    func countUp() -> Int {
        let next = count + 1
        defaults.set(next, forKey: Self.key)
        return next
    }

    /// 初回は出さず、2回目・4回目・6回目…の登録でだけ広告を出す。
    static func showsAd(afterRegistration count: Int) -> Bool {
        count > 0 && count % 2 == 0
    }
}
