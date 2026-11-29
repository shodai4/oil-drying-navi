import SwiftUI

/// うるまるを、ドットが潰れない整数倍サイズで描く。
/// size は 96 か 192（画像は 96×96px、`interpolation(.none)` で最近傍拡大）。
struct UrumaruView: View {
    var face: UrumaruFace = .base
    var size: CGFloat = 96

    var body: some View {
        Image(face.assetName)
            .interpolation(.none)
            .resizable()
            .frame(width: size, height: size)
            .accessibilityLabel(face.accessibilityLabel)
    }
}

#Preview {
    HStack(spacing: 8) {
        UrumaruView(face: .base, size: 96)
        UrumaruView(face: .happy, size: 96)
        UrumaruView(face: .angry, size: 96)
    }
    .padding()
    .background(Retro.canvas)
}
