import SwiftUI

/// 作品一覧の並び替え。
enum WorkListSort: String, CaseIterable, Identifiable {
    case near
    case newest

    var id: String { rawValue }

    var label: String {
        switch self {
        case .near: return "乾き順"
        case .newest: return "新しい順"
        }
    }

    var toggled: WorkListSort { self == .near ? .newest : .near }
}

/// ① 起動時の画面（ホーム／作品一覧タブ）。
struct HomeView: View {
    @ObservedObject var store: WorkStore
    var onRegister: () -> Void
    var onOpen: (WorkRecord) -> Void

    /// うるまるに話しかけた回数。nil のあいだは最初の案内文を出す。
    @State private var chatterIndex: Int?
    @State private var sort: WorkListSort = .near
    /// 乾いた作品の折りたたみ。普段は閉じて、乾かし中の作品だけを見せる。
    @State private var showsDryWorks = false
    /// スワイプで削除ボタンを出している作品。
    @State private var swipeOpenID: UUID?
    /// 削除の確認待ちの作品。
    @State private var pendingDelete: WorkRecord?

    /// いま乾かし中の作品。
    private var dryingWorks: [WorkRecord] {
        let drying = store.works.filter { !$0.isDryNow }
        switch sort {
        case .near: return drying.sorted { $0.dryDate() < $1.dryDate() }
        case .newest: return drying.sorted { $0.createdAt > $1.createdAt }
        }
    }

    /// すでに乾いた作品。一覧の下にまとめる。
    private var dryWorks: [WorkRecord] {
        store.works.filter(\.isDryNow).sorted { $0.createdAt > $1.createdAt }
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

                StageView(face: mascotFace, mascot: 96, height: 110, onTapMascot: talk)

                RetroPanel(padding: 12) {
                    Text(line?.text ?? "今日はどの絵を登録する？")
                        .font(Retro.font(16))
                        .foregroundStyle(Retro.ink)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                        .id(chatterIndex)
                        .transition(.opacity)
                }
                .animation(.easeInOut(duration: 0.18), value: chatterIndex)

                if store.works.isEmpty {
                    RetroButton(title: "＋ 新しく作品を登録する", kind: .primary) {
                        onRegister()
                    }
                }

                HStack(spacing: 8) {
                    Text("乾燥中の作品一覧（\(dryingWorks.count)件）")
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.inkSoft)
                    Spacer(minLength: 8)
                    if dryingWorks.count >= 2 {
                        Button {
                            sort = sort.toggled
                        } label: {
                            HStack(spacing: 4) {
                                Text(sort.label)
                                    .font(Retro.font(13))
                                    .foregroundStyle(Retro.inkSoft)
                                PixelArrowView(height: 7, color: Retro.inkSoft)
                                    .rotationEffect(.degrees(90))
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("並び替え：\(sort.label)")
                    }
                }
                .padding(.top, 2)

                if store.works.isEmpty {
                    RetroPanel(fill: Retro.panelWarm, padding: 12) {
                        Text("まだ登録がありません")
                            .font(Retro.font(14))
                            .foregroundStyle(Retro.inkSoft)
                    }
                } else {
                    if dryingWorks.isEmpty {
                        Text("いま乾かし中の作品はありません")
                            .font(Retro.font(14))
                            .foregroundStyle(Retro.inkSoft)
                            .padding(.vertical, 2)
                    }
                    ForEach(dryingWorks) { work in
                        workRow(work)
                    }
                    drySection
                }

                atricoCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .alert("この作品を削除しますか？", isPresented: isShowingDeleteConfirm) {
            Button("削除する", role: .destructive) {
                if let work = pendingDelete {
                    // iOS カレンダー・リマインダー・通知も一緒に片づける。
                    WorkDeletion.perform(work, store: store)
                }
                pendingDelete = nil
                swipeOpenID = nil
            }
            Button("キャンセル", role: .cancel) { pendingDelete = nil }
        } message: {
            Text("削除すると元に戻せません。")
        }
    }

    private var isShowingDeleteConfirm: Binding<Bool> {
        Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )
    }

    /// うるまるをさわったとき。前回とちがうセリフに切り替える。
    private func talk() {
        chatterIndex = UrumaruChatter.nextIndex(after: chatterIndex)
    }

    /// 姉妹アプリ『アトリコ』の紹介。広告と紛れないよう、静かな1枚だけ置く。
    private var atricoCard: some View {
        Link(destination: URL(string: "https://apps.apple.com/jp/app/id6835244770")!) {
            RetroPanel(fill: Retro.panelWarm, padding: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("姉妹アプリ「アトリコ」")
                            .font(Retro.font(14))
                            .foregroundStyle(Retro.ink)
                        Text("色や画材の検索ならこちら")
                            .font(Retro.font(13))
                            .foregroundStyle(Retro.inkSoft)
                    }
                    Spacer(minLength: 8)
                    Text("App Store ›")
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.accent)
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.top, 6)
    }

    /// 乾いた作品の折りたたみ行。
    @ViewBuilder
    private var drySection: some View {
        if !dryWorks.isEmpty {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) { showsDryWorks.toggle() }
            } label: {
                HStack(spacing: 6) {
                    PixelArrowView(height: 8, color: Retro.inkSoft)
                        .rotationEffect(.degrees(showsDryWorks ? 90 : 0))
                    Text("乾いた作品（\(dryWorks.count)件）")
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.inkSoft)
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showsDryWorks {
                ForEach(dryWorks) { work in
                    workRow(work)
                }
            }
        }
    }

    private func workRow(_ work: WorkRecord) -> some View {
        SwipeToDeleteRow(
            isOpen: swipeOpenID == work.id,
            onReveal: { swipeOpenID = work.id },
            onHide: { if swipeOpenID == work.id { swipeOpenID = nil } },
            onTap: {
                // どれかが開いているときは、まず閉じる。
                if swipeOpenID != nil {
                    swipeOpenID = nil
                } else {
                    onOpen(work)
                }
            },
            onDelete: { pendingDelete = work }
        ) {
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
                            .font(Retro.font(15))
                            .foregroundStyle(Retro.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        if work.reminderAt != nil {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(Retro.accent)
                        }
                        Spacer(minLength: 4)
                        Text(work.listSubtitle)
                            .font(Retro.font(13))
                            .foregroundStyle(Retro.inkSoft)
                            .lineLimit(1)
                            .layoutPriority(1)
                    }
                    PixelProgressBar(value: work.progress(), height: 10)
                }
            }
        }
    }
}

#Preview {
    HomeView(store: WorkStore(), onRegister: {}, onOpen: { _ in })
        .environment(\.font, Retro.font(16))
        .background(Retro.canvas)
}
