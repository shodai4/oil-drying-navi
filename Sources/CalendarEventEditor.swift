import SwiftUI
import EventKit
import EventKitUI

// iOS 標準のカレンダー追加画面（EKEventEditViewController）をシートで開く。
// 保存は標準画面が行うので、こちらは結果だけ受け取る。
// 「追加」で保存されたときだけ onFinish(true)。キャンセル・削除では false。
struct CalendarEventEditor: UIViewControllerRepresentable {
    let store: EKEventStore
    let event: EKEvent
    let onFinish: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let controller = EKEventEditViewController()
        controller.eventStore = store
        controller.event = event
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        private let onFinish: (Bool) -> Void

        init(onFinish: @escaping (Bool) -> Void) {
            self.onFinish = onFinish
        }

        func eventEditViewController(
            _ controller: EKEventEditViewController,
            didCompleteWith action: EKEventEditViewAction
        ) {
            // 画面を閉じるのは SwiftUI 側（シートの nil 化）に任せ、ここでは結果だけ返す。
            // 保存済みのイベントは標準画面が .saved を返す前にストアへ書き込んでいる。
            onFinish(action == .saved)
        }
    }
}
