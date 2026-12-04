import SwiftUI

// レトロRPG風の見た目（色・フォント・枠・ボタン）。
// ドット絵フォント DotGothic16（SIL OFL 1.1）を全画面に使う。

extension Color {
    init(hex: Int, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

enum Retro {
    static let canvas = Color(hex: 0xF6F1E4)
    static let canvasDeep = Color(hex: 0xEFE6D3)
    static let panel = Color(hex: 0xFCF8EE)
    static let panelWarm = Color(hex: 0xF8EFDD)
    static let ink = Color(hex: 0x3B2B1D)
    static let inkSoft = Color(hex: 0x6B5A46)
    static let frame = Color(hex: 0x4A3525)
    static let frameSoft = Color(hex: 0x8B7157)
    static let accent = Color(hex: 0xB2532B)
    static let accentSoft = Color(hex: 0xF7E5D5)
    static let blue = Color(hex: 0x2E4C9C)
    static let blueSoft = Color(hex: 0xDFE5F3)
    static let warn = Color(hex: 0x9C3B1E)
    static let stageWall = Color(hex: 0xE7DBC4)
    static let stageFloor = Color(hex: 0xCDB894)

    /// バンドルしたドット絵フォントの PostScript 名。
    /// 起動時に `BundledFont` が登録して実名を返すので、それをそのまま使う。
    static var fontName: String { BundledFont.postScriptName }

    static func font(_ size: CGFloat) -> Font {
        .custom(fontName, size: size)
    }
}

// MARK: - パネル

/// 濃い茶色の二重枠。レトロゲームのウィンドウ。
struct RetroPanel<Content: View>: View {
    var fill: Color = Retro.panel
    var padding: CGFloat = 14
    var shadow: Bool = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill)
            .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 2))
            .overlay(
                Rectangle()
                    .strokeBorder(Retro.frameSoft.opacity(0.9), lineWidth: 1)
                    .padding(3)
            )
            .shadow(color: shadow ? Retro.frame.opacity(0.22) : .clear, radius: 0, x: 3, y: 3)
    }
}

/// 確認シートの「項目名＋入力欄」。地はパネル色、枠は細め。
struct RetroField<Content: View>: View {
    let label: String
    var size: CGFloat = 15
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(Retro.font(13))
                .foregroundStyle(Retro.inkSoft)
            content()
                .font(Retro.font(size))
                .foregroundStyle(Retro.ink)
                .textFieldStyle(.plain)
                .padding(.horizontal, 9)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Retro.panel)
                .overlay(Rectangle().strokeBorder(Retro.frameSoft, lineWidth: 1))
        }
    }
}

/// 二重枠だけを足す（背景を自分で描くカード用）。
struct RetroFrameOverlay: ViewModifier {
    func body(content: Content) -> some View {
        content
            .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 2))
            .overlay(
                Rectangle()
                    .strokeBorder(Retro.frameSoft.opacity(0.9), lineWidth: 1)
                    .padding(3)
            )
    }
}

extension View {
    func retroFrame() -> some View { modifier(RetroFrameOverlay()) }

    /// 画面の地色をレトロクリームで固定する。
    /// シート（`.sheet`）で開いたときは、土台のシステム背景がダークモードで暗くなるため、
    /// `presentationBackground` もあわせて明るい地色にそろえる。
    func retroCanvasBackground() -> some View {
        self
            .background(Retro.canvas.ignoresSafeArea())
            .presentationBackground(Retro.canvas)
    }
}

// MARK: - ボタン

/// 「▶」の代わりに描く三角（DotGothic16 に含まれないため図形で描く）。
struct PixelArrow: Shape {
    var flipped: Bool = false

    func path(in rect: CGRect) -> Path {
        var path = Path()
        if flipped {
            path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        } else {
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        }
        path.closeSubpath()
        return path
    }
}

struct PixelArrowView: View {
    var flipped: Bool = false
    var height: CGFloat = 10
    var color: Color = Retro.accent

    var body: some View {
        PixelArrow(flipped: flipped)
            .fill(color)
            .frame(width: height * 0.75, height: height)
    }
}

enum RetroButtonKind {
    case primary
    case secondary
    case quiet
}

struct RetroButton: View {
    let title: String
    var showsArrow: Bool = true
    var showsCheck: Bool = false
    var kind: RetroButtonKind = .secondary
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if showsCheck {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(foreground)
                } else if showsArrow {
                    PixelArrowView(height: 9, color: arrowColor)
                        .opacity(enabled ? 1 : 0.4)
                }
                Text(title)
                    .font(Retro.font(17))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background)
            .overlay(
                Rectangle().strokeBorder(border, lineWidth: kind == .primary ? 1.6 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(RetroPressStyle())
        .disabled(!enabled)
    }

    private var arrowColor: Color {
        kind == .primary ? Retro.accent : Retro.inkSoft
    }

    private var foreground: Color {
        guard enabled else { return Retro.inkSoft.opacity(0.55) }
        switch kind {
        case .primary: return Retro.accent
        case .secondary: return Retro.ink
        case .quiet: return Retro.inkSoft
        }
    }
    private var background: Color {
        switch kind {
        case .primary: return enabled ? Retro.accentSoft : Retro.canvasDeep.opacity(0.6)
        case .secondary: return enabled ? Retro.panel : Retro.canvasDeep.opacity(0.6)
        case .quiet: return .clear
        }
    }

    private var border: Color {
        guard enabled else { return Retro.frameSoft.opacity(0.4) }
        switch kind {
        case .primary: return Retro.accent
        case .secondary: return Retro.frameSoft
        case .quiet: return .clear
        }
    }
}

struct RetroPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.72 : 1)
            .offset(y: configuration.isPressed ? 1 : 0)
    }
}

/// タブやチップ用の小さな四角ボタン。
struct RetroChip: View {
    let title: String
    var selected: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Retro.font(14))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .foregroundStyle(selected ? Retro.accent : Retro.ink)
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(selected ? Retro.accentSoft : Retro.panel)
                .overlay(
                    Rectangle().strokeBorder(selected ? Retro.accent : Retro.frameSoft, lineWidth: selected ? 1.6 : 1)
                )
        }
        .buttonStyle(RetroPressStyle())
    }
}

// MARK: - 小物

struct PixelProgressBar: View {
    var value: Double
    var height: CGFloat = 12
    var tint: Color = Retro.blue

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(Retro.canvasDeep)
                Rectangle()
                    .fill(tint)
                    .frame(width: max(0, geo.size.width * min(1, max(0, value))))
            }
            .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 1.4))
        }
        .frame(height: height)
    }
}

/// STEP の四角いドットゲージ。
struct StepGauge: View {
    let total: Int
    let current: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { index in
                Rectangle()
                    .fill(index <= current ? Retro.accent : Retro.panel)
                    .frame(width: 12, height: 12)
                    .overlay(Rectangle().strokeBorder(Retro.frame, lineWidth: 1))
            }
        }
    }
}

struct RetroDivider: View {
    var body: some View {
        Rectangle()
            .fill(Retro.frameSoft.opacity(0.5))
            .frame(height: 1)
    }
}

/// ラベルと値を左右に並べる行。
struct RetroInfoRow: View {
    let label: String
    let value: String
    var valueColor: Color = Retro.ink

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(label)
                .font(Retro.font(14))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .foregroundStyle(Retro.inkSoft)
            Spacer(minLength: 8)
            Text(value)
                .font(Retro.font(15))
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
    }
}

// MARK: - ステージ

/// アトリエの壁と木の床。うるまるを整数倍サイズで置く。
struct StageView<Overlay: View>: View {
    var face: UrumaruFace = .base
    var mascot: CGFloat = 192
    var height: CGFloat = 208
    /// うるまるをタップできるようにする（トップページだけ渡す）。
    var onTapMascot: (() -> Void)? = nil
    @ViewBuilder var overlay: () -> Overlay

    var body: some View {
        ZStack {
            Canvas { context, size in
                let floorTop = (size.height * 0.74).rounded()

                context.fill(
                    Path(CGRect(x: 0, y: 0, width: size.width, height: floorTop)),
                    with: .color(Retro.stageWall)
                )

                // 壁紙のドット
                var dots = Path()
                var y: CGFloat = 8
                while y < floorTop - 6 {
                    var x: CGFloat = 8
                    while x < size.width - 6 {
                        dots.addRect(CGRect(x: x, y: y, width: 2, height: 2))
                        x += 12
                    }
                    y += 12
                }
                context.fill(dots, with: .color(Retro.frameSoft.opacity(0.18)))

                // 床
                context.fill(
                    Path(CGRect(x: 0, y: floorTop, width: size.width, height: size.height - floorTop)),
                    with: .color(Retro.stageFloor)
                )

                // 床板の線
                var planks = Path()
                var x: CGFloat = 0
                while x < size.width {
                    planks.addRect(CGRect(x: x, y: floorTop + 4, width: 1, height: size.height - floorTop - 4))
                    x += 24
                }
                context.fill(planks, with: .color(Retro.frameSoft.opacity(0.35)))
                context.fill(
                    Path(CGRect(x: 0, y: floorTop, width: size.width, height: 2)),
                    with: .color(Retro.frameSoft.opacity(0.55))
                )
            }

            VStack(spacing: 0) {
                Spacer(minLength: 0)
                if let onTapMascot {
                    TappableUrumaru(face: face, size: mascot, onTap: onTapMascot)
                } else {
                    UrumaruView(face: face, size: mascot)
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 6)
            .padding(.bottom, max(0, height * 0.06))

            overlay()
        }
        .frame(height: height)
        .clipped()
        .retroFrame()
    }
}

extension StageView where Overlay == EmptyView {
    init(
        face: UrumaruFace = .base,
        mascot: CGFloat = 192,
        height: CGFloat = 208,
        onTapMascot: (() -> Void)? = nil
    ) {
        self.init(face: face, mascot: mascot, height: height, onTapMascot: onTapMascot) { EmptyView() }
    }
}

// MARK: - 画面の共通枠

/// 上部の細い見出し行（左にタイトル、右に操作）。
struct ScreenTopBar<Trailing: View>: View {
    let title: String
    var titleColor: Color = Retro.ink
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(Retro.font(17))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .foregroundStyle(titleColor)
            Spacer(minLength: 8)
            trailing()
        }
    }
}

extension ScreenTopBar where Trailing == EmptyView {
    init(title: String, titleColor: Color = Retro.ink) {
        self.init(title: title, titleColor: titleColor) { EmptyView() }
    }
}

/// 小さな注意書き。
struct RetroNote: View {
    let text: String
    var color: Color = Retro.inkSoft

    var body: some View {
        Text(text)
            .font(Retro.font(13))
            .foregroundStyle(color)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - タップできるうるまる

/// トップページのうるまる。さわると小さく跳ねて、持ち主のクロージャを呼ぶ。
/// `StageView` に `@State` を持たせると memberwise イニシャライザが private になるため、
/// 跳ねの状態はこの小さな View に閉じ込める。
struct TappableUrumaru: View {
    var face: UrumaruFace
    var size: CGFloat
    let onTap: () -> Void

    @State var hop = false

    var body: some View {
        Button {
            onTap()
            hopOnce()
        } label: {
            UrumaruView(face: face, size: size)
                .offset(y: hop ? -size * 0.05 : 0)
                .scaleEffect(hop ? 1.05 : 1, anchor: .bottom)
                .contentShape(Rectangle())
        }
        .buttonStyle(RetroPressStyle())
        .accessibilityHint("さわると、うるまるがひとこと話します")
    }

    private func hopOnce() {
        withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) { hop = true }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(170))
            withAnimation(.spring(response: 0.3, dampingFraction: 0.62)) { hop = false }
        }
    }
}
