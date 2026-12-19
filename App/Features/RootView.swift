import SwiftUI

struct RootView: View {
    @Environment(IslandController.self) private var island
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(SettingsKey.accent) private var accent: AccentChoice = .gesalt

    var body: some View {
        let isExpanded = island.presentation == .expanded

        ZStack(alignment: .top) {
            WallpaperBackground(accent: accent.color)

            HomeView()

            // Voile : toucher en dehors de l'île étendue la referme.
            if isExpanded {
                Color.black.opacity(0.22)
                    .ignoresSafeArea()
                    .onTapGesture { island.collapse() }
                    .transition(.opacity)
            }

            IslandOverlay()
        }
        .animation(GX.Motion.soft, value: isExpanded)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { island.refresh() }
        }
        .task {
            await LiveActivityService.shared.cleanUpStaleActivities()
            // Relance l'île permanente si elle était activée.
            island.resyncLiveActivity()
        }
        .onOpenURL { url in
            // gesalts://assistant : toucher l'île permanente ouvre l'assistant.
            guard url.scheme == "gesalts", url.host == "assistant" else { return }
            Task {
                try? await Task.sleep(nanoseconds: 400_000_000)
                island.startAssistant()
            }
        }
    }
}

/// Place l'île exactement sur l'île matérielle (11 pt du haut de l'écran)
/// quand l'iPhone en possède une, sinon juste sous le bord supérieur.
private struct IslandOverlay: View {
    var body: some View {
        GeometryReader { geo in
            let topInset = geo.safeAreaInsets.top
            let hasHardwareIsland = topInset >= 51
            VStack(spacing: 0) {
                DynamicIslandView(availableWidth: geo.size.width)
                Spacer(minLength: 0)
            }
            .padding(.top, hasHardwareIsland ? 11 : 6)
            .frame(width: geo.size.width, height: geo.size.height + topInset, alignment: .top)
            .offset(y: -topInset)
        }
    }
}

/// Fond d'écran doux, inspiré des fonds iOS, adapté au mode clair / sombre.
struct WallpaperBackground: View {
    @Environment(\.colorScheme) private var scheme
    var accent: Color

    var body: some View {
        let dark = scheme == .dark
        ZStack {
            (dark ? Color(red: 0.04, green: 0.04, blue: 0.07) : Color(red: 0.94, green: 0.95, blue: 0.98))
            Circle()
                .fill(accent.opacity(dark ? 0.55 : 0.35))
                .frame(width: 440, height: 440)
                .blur(radius: 120)
                .offset(x: -150, y: -280)
            Circle()
                .fill(Color.purple.opacity(dark ? 0.40 : 0.22))
                .frame(width: 380, height: 380)
                .blur(radius: 130)
                .offset(x: 170, y: 120)
            Circle()
                .fill(Color.orange.opacity(dark ? 0.25 : 0.18))
                .frame(width: 320, height: 320)
                .blur(radius: 120)
                .offset(x: -110, y: 440)
        }
        .ignoresSafeArea()
        .animation(GX.Motion.soft, value: accent)
    }
}
