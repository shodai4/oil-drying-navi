import SwiftUI

/// ④ 絵具カタログ（ホルベイン）。絵具図鑑タブと、質問からの選択画面を兼ねる。
struct CatalogView: View {
    @Binding var picks: [HolbeinCatalog.Paint]
    var showsDecide: Bool = false
    var onDecide: (() -> Void)? = nil
    var onClose: (() -> Void)? = nil
    var onStartFlow: (([HolbeinCatalog.Paint]) -> Void)? = nil

    @State private var query = ""
    @State private var filter: DryingFilter = .all
    @State private var sort: CatalogSort = .family
    /// タップで開く絵具の詳細。
    @State private var detailColor: HolbeinCatalog.Paint?

    private var filtered: [HolbeinCatalog.Paint] {
        HolbeinCatalog.search(query).filter { filter.matches($0) }
    }

    private var ordered: [HolbeinCatalog.Paint] {
        sort.sorted(filtered)
    }

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || filter != .all
    }

    /// 系統ごとの見出しを出すのは、絞り込みも並び替えもしていないときだけ。
    private var isGrouped: Bool {
        sort == .family && !isSearching
    }

    private struct FamilyGroup: Identifiable {
        let id: String
        let colors: [HolbeinCatalog.Paint]
    }

    private var grouped: [FamilyGroup] {
        HolbeinCatalog.families.compactMap { family in
            let colors = filtered.filter { $0.family == family }
            return colors.isEmpty ? nil : FamilyGroup(id: family, colors: colors)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            searchField
            filterRow

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if filtered.isEmpty {
                        Text("この色名は見つかりませんでした。")
                            .font(Retro.font(14))
                            .foregroundStyle(Retro.inkSoft)
                            .padding(.top, 24)
                    } else if isGrouped {
                        ForEach(grouped) { group in
                            Text(group.id)
                                .font(Retro.font(13))
                                .foregroundStyle(Retro.inkSoft)
                                .padding(.top, 14)
                                .padding(.bottom, 4)
                            ForEach(group.colors) { color in
                                row(color)
                            }
                        }
                    } else {
                        ForEach(ordered) { color in
                            row(color)
                        }
                    }
                }
                .padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.immediately)

            footer
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .retroCanvasBackground()
        .sheet(item: $detailColor) { color in
            PaintDetailSheet(color: color)
        }
    }

    private var header: some View {
        ScreenTopBar(title: "絵具カタログ（ホルベイン）") {
            HStack(spacing: 10) {
                if showsDecide {
                    Button {
                        onDecide?()
                    } label: {
                        Text("決定(\(picks.count))")
                            .font(Retro.font(14))
                            .foregroundStyle(picks.isEmpty ? Retro.inkSoft : Retro.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .overlay(
                                Rectangle().strokeBorder(
                                    picks.isEmpty ? Retro.frameSoft.opacity(0.5) : Retro.accent,
                                    lineWidth: 1.4
                                )
                            )
                    }
                    .buttonStyle(RetroPressStyle())
                    .disabled(picks.isEmpty)
                }
                if let onClose {
                    Button(action: onClose) {
                        Text("× 閉じる")
                            .font(Retro.font(14))
                            .foregroundStyle(Retro.inkSoft)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.bottom, 8)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15))
                .foregroundStyle(Retro.inkSoft)
            TextField("絵具名で探す...", text: $query)
                .font(Retro.font(16))
                .foregroundStyle(Retro.ink)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Text("×")
                        .font(Retro.font(16))
                        .foregroundStyle(Retro.inkSoft)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(Retro.panel)
        .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 1.4))
        .padding(.bottom, 8)
    }

    private var filterRow: some View {
        HStack(spacing: 5) {
            ForEach(DryingFilter.allCases) { item in
                RetroChip(title: item.label, selected: filter == item) {
                    filter = item
                }
            }
            Menu {
                ForEach(CatalogSort.allCases) { item in
                    Button {
                        sort = item
                    } label: {
                        if sort == item {
                            Label(item.label, systemImage: "checkmark")
                        } else {
                            Text(item.label)
                        }
                    }
                }
            } label: {
                HStack(spacing: 3) {
                    Text(sort.label)
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.inkSoft)
                        .lineLimit(1)
                    PixelArrowView(height: 7, color: Retro.inkSoft)
                        .rotationEffect(.degrees(90))
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 8)
                .overlay(Rectangle().strokeBorder(Retro.frameSoft.opacity(0.7), lineWidth: 1))
                .contentShape(Rectangle())
            }
            .fixedSize()
        }
        .padding(.bottom, 8)
    }

    private func row(_ color: HolbeinCatalog.Paint) -> some View {
        let selected = picks.contains(color)
        return HStack(spacing: 10) {
            Button {
                if showsDecide {
                    toggle(color)
                } else {
                    detailColor = color
                }
            } label: {
                HStack(spacing: 10) {
                    Rectangle()
                        .fill(Color(hex: PaintSwatch.colorValue(for: color)))
                        .frame(width: 28, height: 28)
                        .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 1))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(color.name)
                            .font(Retro.font(15))
                            .foregroundStyle(Retro.ink)
                            .multilineTextAlignment(.leading)
                        Text("乾燥: \(DryingFilter.label(for: color))（\(color.dryingDays)日前後）")
                            .font(Retro.font(13))
                            .foregroundStyle(Retro.inkSoft)
                    }

                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(RetroPressStyle())

            Button {
                toggle(color)
            } label: {
                ZStack {
                    Rectangle()
                        .fill(selected ? Retro.accent : Retro.panel)
                        .frame(width: 22, height: 22)
                        .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 1))
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Retro.panel)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(RetroPressStyle())
        }
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Retro.frameSoft.opacity(0.35))
                .frame(height: 1)
        }
    }

    private var footer: some View {
        RetroPanel(fill: Retro.panelWarm, padding: 8) {
            HStack(spacing: 8) {
                UrumaruView(face: picks.isEmpty ? .think : .cheer, size: 48)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(picks.isEmpty ? "まだ選んでいないよ" : "\(picks.count)色 選択中！")
                            .font(Retro.font(14))
                            .foregroundStyle(picks.isEmpty ? Retro.inkSoft : Retro.ink)
                        Spacer(minLength: 4)
                        if !picks.isEmpty {
                            Button {
                                picks = []
                            } label: {
                                Text("選択解除")
                                    .font(Retro.font(13))
                                    .foregroundStyle(Retro.inkSoft)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .overlay(
                                        Rectangle().strokeBorder(Retro.frameSoft.opacity(0.6), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(RetroPressStyle())
                        }
                    }
                    Text("乾きは『遅い方』に合わせるよ")
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.inkSoft)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)

                    if let onStartFlow {
                        Button {
                            onStartFlow(picks)
                        } label: {
                            Text("この \(picks.count) 色で登録する")
                                .font(Retro.font(14))
                                .foregroundStyle(picks.isEmpty ? Retro.inkSoft.opacity(0.6) : Retro.accent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(picks.isEmpty ? Retro.canvasDeep : Retro.accentSoft)
                                .overlay(
                                    Rectangle().strokeBorder(
                                        picks.isEmpty ? Retro.frameSoft.opacity(0.4) : Retro.accent,
                                        lineWidth: 1.2
                                    )
                                )
                        }
                        .buttonStyle(RetroPressStyle())
                        .disabled(picks.isEmpty)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    private func toggle(_ color: HolbeinCatalog.Paint) {
        if let index = picks.firstIndex(of: color) {
            picks.remove(at: index)
        } else {
            picks.append(color)
        }
    }
}

#Preview {
    CatalogView(picks: .constant([]))
        .environment(\.font, Retro.font(16))
        .background(Retro.canvas)
}

/// 絵具1色の詳細。図鑑の行をタップすると、コンパクトなシートで開く。
private struct PaintDetailSheet: View {
    let color: HolbeinCatalog.Paint
    @Environment(\.dismiss) private var dismiss

    private var rows: [(String, String)] {
        var items: [(String, String)] = []
        items.append(("乾燥", color.dryingText))
        if !color.opacity.isEmpty {
            items.append(("透明性", color.opacity))
        }
        items.append(("耐光性", color.permanencyText))
        if let price = HolbeinCatalog.price(size: "20ml", series: color.series) {
            items.append(("20ml", HolbeinCatalog.yenText(price)))
        }
        items.append(("使用顔料", color.pigments.joined(separator: "・")))
        if let ref = color.refs20.first {
            items.append(("品番", ref))
        }
        return items
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Rectangle()
                    .fill(Color(hex: PaintSwatch.colorValue(for: color)))
                    .frame(width: 36, height: 36)
                    .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 1))
                VStack(alignment: .leading, spacing: 3) {
                    Text(color.name)
                        .font(Retro.font(17))
                        .foregroundStyle(Retro.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(color.family) ・ シリーズ\(color.series)")
                        .font(Retro.font(13))
                        .foregroundStyle(Retro.inkSoft)
                }
                Spacer(minLength: 8)
                Button {
                    dismiss()
                } label: {
                    Text("× 閉じる")
                        .font(Retro.font(14))
                        .foregroundStyle(Retro.inkSoft)
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 9) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(row.0)
                            .font(Retro.font(13))
                            .foregroundStyle(Retro.inkSoft)
                        Spacer(minLength: 8)
                        Text(row.1)
                            .font(Retro.font(14))
                            .foregroundStyle(Retro.ink)
                            .multilineTextAlignment(.trailing)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if color.needsSulfideCaution {
                Text("シルバーホワイトとの混色を避ける色です。")
                    .font(Retro.font(13))
                    .foregroundStyle(Retro.warn)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(20)
        .presentationDetents([.medium])
        .retroCanvasBackground()
    }
}
