import SwiftUI

@main
struct GesaltXApp: App {
    @State private var island = IslandController()
    @AppStorage(SettingsKey.appearance) private var appearance: AppearanceMode = .system
    @AppStorage(SettingsKey.accent) private var accent: AccentChoice = .gesalt

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(island)
                .preferredColorScheme(appearance.colorScheme)
                .tint(accent.color)
        }
    }
}
