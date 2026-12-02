import WidgetKit
import SwiftUI

/// ホーム画面ウィジェット：いちばん残り日数が近い乾燥中の作品。

struct DryingEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?

    static let sample = WidgetSnapshot(
        title: "風景画 S0号",
        remainingDays: 2,
        dueText: "12月5日（金）",
        progress: 0.45,
        faceAsset: "urumaru_base"
    )
}

struct DryingProvider: TimelineProvider {
    func placeholder(in context: Context) -> DryingEntry {
        DryingEntry(date: Date(), snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (DryingEntry) -> Void) {
        completion(DryingEntry(date: Date(), snapshot: WidgetSnapshot.load() ?? .sample))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DryingEntry>) -> Void) {
        let now = Date()
        let entry = DryingEntry(date: now, snapshot: WidgetSnapshot.load())
        // 1時間ごとに描き直す（アプリ側でも更新時にリロードする）。
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct DryingWidgetView: View {
    let entry: DryingEntry

    private let ink = Color(red: 0.23, green: 0.17, blue: 0.11)
    private let inkSoft = Color(red: 0.42, green: 0.35, blue: 0.27)
    private let accent = Color(red: 0.70, green: 0.33, blue: 0.17)
    private let canvas = Color(red: 0.96, green: 0.95, blue: 0.89)

    var body: some View {
        Group {
            if let snapshot = entry.snapshot {
                filled(snapshot)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("乾燥ナビ")
                        .font(.system(size: 11))
                        .foregroundStyle(inkSoft)
                    Text("乾燥中の作品はありません")
                        .font(.system(size: 12))
                        .foregroundStyle(ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(12)
        .containerBackground(canvas, for: .widget)
    }

    private func filled(_ snapshot: WidgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(snapshot.faceAsset)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(snapshot.title)
                        .font(.system(size: 11))
                        .foregroundStyle(inkSoft)
                        .lineLimit(1)
                    Text(snapshot.remainingDays == 0 ? "乾いたよ" : "あと \(snapshot.remainingDays) 日")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            Text(snapshot.dueText)
                .font(.system(size: 10))
                .foregroundStyle(inkSoft)
                .lineLimit(1)
            ProgressView(value: snapshot.progress)
                .tint(accent)
            Spacer(minLength: 0)
        }
    }
}

struct OilDryingWidget: Widget {
    let kind = "OilDryingWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DryingProvider()) { entry in
            DryingWidgetView(entry: entry)
        }
        .configurationDisplayName("乾燥中の作品")
        .description("いちばん近い乾燥中の作品と、残りの日数を表示します。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct OilDryingWidgetBundle: WidgetBundle {
    var body: some Widget {
        OilDryingWidget()
    }
}
