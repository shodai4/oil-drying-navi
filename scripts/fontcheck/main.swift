import Foundation
import CoreText

// アプリと同じ手順（ファイルからフォント記述子を作り、PostScript 名を得る）で
// DotGothic16 が実際に引けるかを確かめる。macOS の CI ランナーで実行する。

let path = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/Fonts/DotGothic16-Regular.ttf"
let url = URL(fileURLWithPath: path)

guard FileManager.default.fileExists(atPath: url.path) else {
    print("FAIL: フォントファイルがない: \(path)")
    exit(1)
}

var error: Unmanaged<CFError>?
let registered = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
print("CTFontManagerRegisterFontsForURL: \(registered)")

let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor] ?? []
guard let descriptor = descriptors.first,
      let postScriptName = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String else {
    print("FAIL: PostScript 名を取得できない")
    exit(1)
}
print("PostScript name: \(postScriptName)")

guard postScriptName == "DotGothic16-Regular" else {
    print("FAIL: PostScript 名が想定と違う（コード側は DotGothic16-Regular を期待）")
    exit(1)
}

// 12pt で日本語が実際に組めるか
let font = CTFontCreateWithName(postScriptName as CFString, 12, nil)
let sample = "油絵乾燥ナビ 作品一覧 新規登録 絵具図鑑"
let attributed = NSAttributedString(
    string: sample,
    attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]
)
let line = CTLineCreateWithAttributedString(attributed)
let runs = CTLineGetGlyphRuns(line) as? [CTRun] ?? []
let glyphCount = runs.reduce(0) { $0 + CTRunGetGlyphCount($1) }
let lineWidth = CTLineGetTypographicBounds(line, nil, nil, nil)

print("glyph count: \(glyphCount) / characters: \(sample.count)")
print("line width at 12pt: \(lineWidth)")

guard glyphCount > 0, lineWidth > 0 else {
    print("FAIL: フォントで文字を組めない")
    exit(1)
}
guard glyphCount == sample.unicodeScalars.count else {
    print("FAIL: 文字数とグリフ数が合わない（フォントに無い文字がある）")
    exit(1)
}

print("FONT CHECK PASS")
