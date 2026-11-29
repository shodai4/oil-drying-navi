import SwiftUI

@main
struct OilDryingNaviApp: App {
    init() {
        // Info.plist の UIAppFonts に加えて、起動時にも明示的に登録する。
        // 登録できた実際の PostScript 名が Retro.fontName に反映される。
        BundledFont.registerBundledFonts()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
