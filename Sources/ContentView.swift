import SwiftUI

/// 下タブ（作品一覧／新規登録／絵具図鑑）。全画面で常設。
enum AppTab: String, CaseIterable, Identifiable {
    case list
    case newWork
    case catalog

    var id: String { rawValue }

    var label: String {
        switch self {
        case .list: return "作品一覧"
        case .newWork: return "新規登録"
        case .catalog: return "絵具図鑑"
        }
    }
}

struct ContentView: View {
    @StateObject private var store = WorkStore()
    @StateObject private var flow = NewWorkFlow()

    @State private var tab: AppTab = .list
    @State private var detail: WorkRecord?
    @State private var catalogPicks: [HolbeinCatalog.Paint] = []

    var body: some View {
        ZStack {
            Retro.canvas.ignoresSafeArea()
            // タブバーは safeAreaInset ではなく VStack で下に置く。
            // safeAreaInset だとバーの高さが無限に測られ、画面全体を占有して中身が高さ0に潰れる。
            VStack(spacing: 0) {
                tabContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                RetroTabBar(selection: $tab)
                BannerAdView()
                    .frame(width: 320, height: BannerAdView.height)
                    .frame(maxWidth: .infinity)
                    .background(Retro.panel)
                    .background(Retro.panel.ignoresSafeArea(edges: .bottom))
            }
        }
        .environment(\.font, Retro.font(16))
        .environmentObject(store)
        .environmentObject(flow)
        .tint(Retro.accent)
        .onAppear {
            WidgetBridge.update(from: store.works)
        }
        .task {
            // 最初の画面が出てから AdMob を初期化する（起動直後を重くしない）。
            AdBootstrap.startOnce()
        }
        .onChange(of: store.works) { _, works in
            WidgetBridge.update(from: works)
        }
        .onChange(of: flow.stage) { _, stage in
            // 図鑑から登録をはじめて診断結果まで進んだら、図鑑側の選択は解除する。
            if stage == .result {
                catalogPicks = []
            }
        }
        .sheet(item: $detail) { record in
            ResultScreen(record: record, closeLabel: "閉じる", onClose: {
                detail = nil
            }, onNextLayer: { previous in
                detail = nil
                flow.startNextLayer(from: previous)
                tab = .newWork
            })
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch tab {
        case .list:
            HomeView(
                store: store,
                onRegister: {
                    flow.reset()
                    tab = .newWork
                },
                onOpen: { record in
                    detail = record
                }
            )
        case .newWork:
            NewWorkView(flow: flow) {
                tab = .list
            }
        case .catalog:
            CatalogView(picks: $catalogPicks, onStartFlow: { colors in
                flow.start(with: colors)
                tab = .newWork
            })
        }
    }
}

struct RetroTabBar: View {
    @Binding var selection: AppTab

    /// バーの高さ。必ず有限値にして、縦に伸びないようにする。
    private let barHeight: CGFloat = 58
    /// 仕切り線の高さ（指定しないと HStack の中で縦いっぱいに伸びる）。
    private let dividerHeight: CGFloat = 32

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { item in
                Button {
                    selection = item
                } label: {
                    HStack(spacing: 5) {
                        if selection == item {
                            PixelArrowView(height: 8, color: Retro.accent)
                        }
                        Text(item.label)
                            .font(Retro.font(14))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(selection == item ? Retro.accent : Retro.inkSoft)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(selection == item ? Retro.accentSoft : Retro.panel)
                    .overlay(alignment: .top) {
                        Rectangle()
                            .fill(selection == item ? Retro.accent : Color.clear)
                            .frame(height: 2)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(RetroPressStyle())

                if item != AppTab.allCases.last {
                    Rectangle()
                        .fill(Retro.frameSoft.opacity(0.45))
                        .frame(width: 1, height: dividerHeight)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .frame(height: barHeight)
        .background(Retro.panel)
        .background(Retro.panel.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) {
            VStack(spacing: 1) {
                Rectangle().fill(Retro.frame).frame(height: 2)
                Rectangle().fill(Retro.frameSoft.opacity(0.7)).frame(height: 1)
            }
        }
    }
}

#Preview {
    ContentView()
}
