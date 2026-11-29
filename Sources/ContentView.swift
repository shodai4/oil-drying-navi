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
            tabContent
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    RetroTabBar(selection: $tab)
                }
        }
        .environment(\.font, Retro.font(15))
        .environmentObject(store)
        .environmentObject(flow)
        .tint(Retro.accent)
        .sheet(item: $detail) { record in
            ResultScreen(record: record, closeLabel: "閉じる") {
                detail = nil
            }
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
            CatalogView(picks: $catalogPicks) { colors in
                flow.start(with: colors)
                tab = .newWork
            }
        }
    }
}

struct RetroTabBar: View {
    @Binding var selection: AppTab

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
                            .font(Retro.font(12))
                            .foregroundStyle(selection == item ? Retro.accent : Retro.inkSoft)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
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
                        .frame(width: 1)
                }
            }
        }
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
