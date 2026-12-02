import SwiftUI

/// 作品一覧の並び替え。
enum WorkListSort: String, CaseIterable, Identifiable {
    case near
    case newest

    var id: String { rawValue }

    var label: String {
        switch self {
        case .near: return "乾き近い順"
        case .newest: return "登録新しい順"
        }
    }
}

/// ① 起動時の画面（ホーム／作品一覧タブ）。
struct HomeView: View {
    @ObservedObject var store: WorkStore
    var onRegister: () -> Void
    var onOpen: (WorkRecord) -> Void

    /// うるまるに話しかけた回数。nil のあいだは最初の案内文を出す。
    @State private var chatterIndex: Int?
    @State private var sort: WorkListSort = .near

    private var listedWorks: [WorkRecord] {
        switch sort {
        case .near: return store.sortedWorks
        case .newest: return store.works.sorted { $0.createdAt > $1.createdAt }
        }
    }

    private var line: UrumaruLine? {
        UrumaruChatter.line(at: chatterIndex)
    }

    private var homeFace: UrumaruFace {
        guard let nearest = store.sortedWorks.first else { return .base }
        return nearest.face()
    }

    /// 話しかけたらセリフに合った表情、そうでなければ作品の状態に合わせる。
    private var mascotFace: UrumaruFace {
        line?.face ?? homeFace
    }

    private var statusLine: String {
        if store.works.isEmpty {
            return "乾燥中の作品はまだないよ。1枚目を登録してみよう。"
        }
        if store.dryingCount == 0 {
            return "乾燥中の作品はないよ。ぜんぶ乾いたね！"
        }
        return "乾燥中の作品が \(store.dryingCount) 件あるよ。タップすると診断結果を見られる。"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Image("oil_logo")
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 340)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)

                StageView(face: mascotFace, mascot: 96, height: 132, onTapMascot: talk)

                RetroPanel(padding: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        if let line {
                            Text(line.text)
                                .font(Retro.font(15))
                                .foregroundStyle(Retro.ink)
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                                .id(chatterIndex)
                                .transition(.opacity)
                        } else {
                            Text("今日はどの絵を登録する？")
                                .font(Retro.font(15))
                                .foregroundStyle(Retro.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("乾燥中の作品も確認できるよ。")
                                .font(Retro.font(15))
                                .foregroundStyle(Retro.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Text(statusLine)
                            .font(Retro.font(11))
                            .foregroundStyle(Retro.inkSoft)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .animation(.easeInOut(duration: 0.18), value: chatterIndex)

                RetroButton(title: "＋ 新しく作品を登録する", kind: .primary) {
                    onRegister()
                }

                Text("乾燥中の作品一覧（\(store.works.count)件）")
                    .font(Retro.font(12))
                    .foregroundStyle(Retro.inkSoft)
                    .padding(.top, 2)

                HStack(spacing: 6) {
                    ForEach(WorkListSort.allCases) { item in
                        RetroChip(title: item.label, selected: sort == item) {
                            sort = item
                        }
                    }
                }

                if store.works.isEmpty {
                    RetroPanel(fill: Retro.panelWarm, padding: 12) {
                        Text("登録した作品がここに並ぶよ。残り日数と進捗バーで、乾き具合がひと目で分かる。")
                            .font(Retro.font(12))
                            .foregroundStyle(Retro.inkSoft)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    ForEach(listedWorks) { work in
                        workRow(work)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    /// うるまるをさわったとき。前回とちがうセリフに切り替える。
    private func talk() {
        chatterIndex = UrumaruChatter.nextIndex(after: chatterIndex)
    }

    private func workRow(_ work: WorkRecord) -> some View {
        Button {
            onOpen(work)
        } label: {
            RetroPanel(padding: 10) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 7) {
                        if let color = work.mainColor {
                            Rectangle()
                                .fill(Color(hex: PaintSwatch.colorValue(for: color)))
                                .frame(width: 12, height: 12)
                                .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 1))
                        }
                        Text(work.titleText)
                            .font(Retro.font(13))
                            .foregroundStyle(Retro.ink)
                            .lineLimit(1)
                        if work.reminderAt != nil {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(Retro.accent)
                        }
                        Spacer(minLength: 4)
                        Text(work.listSubtitle)
                            .font(Retro.font(11))
                            .foregroundStyle(Retro.inkSoft)
                            .lineLimit(1)
                    }
                    PixelProgressBar(value: work.progress(), height: 10)
                }
            }
        }
        .buttonStyle(RetroPressStyle())
    }
}

#Preview {
    HomeView(store: WorkStore(), onRegister: {}, onOpen: { _ in })
        .environment(\.font, Retro.font(15))
        .background(Retro.canvas)
}
