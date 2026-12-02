import Foundation
import WidgetKit

/// ホーム画面ウィジェットに、いちばん近い乾燥中の作品を渡す。
/// 作品を登録・更新・削除するたびに呼ぶ。
enum WidgetBridge {
    static func update(from works: [WorkRecord]) {
        let nearest = works
            .filter { !$0.isDryNow }
            .sorted { $0.dryDate() < $1.dryDate() }
            .first

        guard let nearest else {
            WidgetSnapshot.clear()
            WidgetCenter.shared.reloadAllTimelines()
            return
        }

        WidgetSnapshot(
            title: nearest.titleText,
            remainingDays: nearest.remainingDays(),
            dueText: nearest.shortDateText,
            progress: nearest.progress(),
            faceAsset: nearest.face().assetName
        ).save()

        WidgetCenter.shared.reloadAllTimelines()
    }
}
