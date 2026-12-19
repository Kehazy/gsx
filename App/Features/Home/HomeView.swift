import SwiftUI
import ActivityKit

struct HomeView: View {
    @State private var showSettings = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: GX.Spacing.stack) {
                HomeHeader(showSettings: $showSettings)
                GesaltCard()
                IslandStatusCard()
                TimerCard()
                StopwatchCard()
                DemoMusicCard()
                SimulationsCard()
            }
            .padding(.horizontal, GX.Spacing.screen)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(32)
        }
    }
}

// MARK: - En-tête

private struct HomeHeader: View {
    @Binding var showSettings: Bool

    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                TimelineView(.everyMinute) { context in
                    Text(context.date.formatted(.dateTime.weekday(.wide).day().month(.wide)).capitalized)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                Text("GESALT S")
                    .font(.system(size: 34, weight: .bold))
            }
            Spacer()
            Button {
                Haptics.tap()
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 40, height: 40)
                    .gxGlass(cornerRadius: 20)
            }
            .buttonStyle(GXPressStyle(scale: 0.9))
            .accessibilityLabel("Réglages")
        }
        .padding(.bottom, 4)
    }
}

// MARK: - GESALT S

private struct GesaltCard: View {
    @Environment(IslandController.self) private var island

    var body: some View {
        @Bindable var island = island
        let assistant = island.assistant
        GXCard(title: "GESALT S", symbol: "sparkle", tint: GXBrand.violet) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    GesaltOrb(size: 62, level: assistant.level)
                        .padding(4)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(assistant.phase == .idle ? "Prêt" : "En conversation")
                            .font(.headline)
                        Text("Maintiens l'île appuyée ou touche Parler.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Button {
                    island.startAssistant()
                } label: {
                    Label(assistant.phase == .idle ? "Parler à GESALT S" : "J'écoute…", systemImage: "mic.fill")
                }
                .buttonStyle(GXBrandButtonStyle())
                .disabled(assistant.phase != .idle)

                Toggle(isOn: $island.presenceToggle) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Île permanente")
                            .font(.subheadline.weight(.semibold))
                        Text("GESALT S reste dans la vraie Dynamic Island, même hors de l'app. iOS l'arrête après environ 8 h : rouvre l'app pour la relancer.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .tint(GXBrand.violet)

                Text("GESALT S comprend des commandes locales : minuteur, chrono, musique de démo, heure, date, batterie, île permanente. Ce n'est pas une IA en ligne.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Statut de l'île et des Live Activities

private struct IslandStatusCard: View {
    @State private var liveActivitiesEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GXCard(title: "Dynamic Island", symbol: "capsule.fill", tint: .primary) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Lance un minuteur, le chronomètre ou le lecteur : l'île réagit. Touche-la ou tire-la vers le bas pour l'étendre.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Circle()
                        .fill(liveActivitiesEnabled ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(liveActivitiesEnabled
                         ? "Live Activities autorisées : la vraie île prend le relais en arrière-plan."
                         : "Live Activities désactivées dans Réglages > GESALT S.")
                        .font(.footnote.weight(.medium))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text("L'île affichée dans l'app est une reproduction. Le système garde le contrôle de la vraie Dynamic Island, que GESALT S alimente via ActivityKit.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                liveActivitiesEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
            }
        }
    }
}

// MARK: - Minuteur

private struct TimerCard: View {
    @Environment(IslandController.self) private var island
    private let presets: [Double] = [1, 5, 10, 25]

    var body: some View {
        let timer = island.timer
        GXCard(title: "Minuteur", symbol: "timer", tint: .orange) {
            if timer.isActive {
                HStack(alignment: .center) {
                    TimerCountdownText(state: timer.state)
                        .font(.system(size: 46, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                    Spacer()
                    GXCircleButton(symbol: "xmark", tint: .gray, accessibilityLabel: "Annuler le minuteur") {
                        timer.cancel()
                    }
                    GXCircleButton(symbol: timer.isRunning ? "pause.fill" : "play.fill", tint: .orange,
                                   accessibilityLabel: timer.isRunning ? "Mettre en pause" : "Reprendre") {
                        timer.isRunning ? timer.pause() : timer.resume()
                    }
                }
                .transition(.gxBlurScale)
            } else {
                HStack(spacing: 10) {
                    ForEach(presets, id: \.self) { minutes in
                        Button("\(Int(minutes)) min") {
                            island.startTimer(minutes: minutes)
                        }
                        .buttonStyle(GXChipStyle(tint: .orange))
                    }
                }
                .transition(.gxBlurScale)
            }
        }
        .animation(GX.Motion.soft, value: timer.isActive)
    }
}

// MARK: - Chronomètre

private struct StopwatchCard: View {
    @Environment(IslandController.self) private var island

    var body: some View {
        let stopwatch = island.stopwatch
        GXCard(title: "Chronomètre", symbol: "stopwatch.fill", tint: .orange) {
            HStack(alignment: .center) {
                TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !stopwatch.isRunning)) { context in
                    Text(GXFormat.stopwatch(stopwatch.elapsed(at: context.date), centiseconds: true))
                        .font(.system(size: 40, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                Spacer()
                if stopwatch.isActive {
                    GXCircleButton(symbol: "arrow.counterclockwise", tint: .gray, accessibilityLabel: "Réinitialiser") {
                        stopwatch.reset()
                    }
                    .transition(.scale.combined(with: .opacity))
                }
                GXCircleButton(symbol: stopwatch.isRunning ? "pause.fill" : "play.fill", tint: .orange,
                               accessibilityLabel: stopwatch.isRunning ? "Mettre en pause" : "Démarrer") {
                    stopwatch.isRunning ? stopwatch.pause() : stopwatch.start()
                }
            }
        }
        .animation(GX.Motion.snappy, value: stopwatch.isActive)
    }
}

// MARK: - Lecteur de démonstration

private struct DemoMusicCard: View {
    @Environment(IslandController.self) private var island

    var body: some View {
        let music = island.music
        GXCard(title: "Lecteur", symbol: "music.note", tint: GXActivityKind.music.tint, badge: "DÉMO · SANS SON") {
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    DemoArtwork(colors: music.track.colors, size: 62, cornerRadius: 14)
                        .shadow(color: (music.track.colors.first ?? .pink).opacity(0.4), radius: 12, y: 6)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(music.track.title)
                            .font(.headline)
                            .contentTransition(.opacity)
                        Text(music.track.artist)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if music.isLoaded {
                        Button {
                            Haptics.tap()
                            music.stop()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 22))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(GXPressStyle())
                        .accessibilityLabel("Fermer le lecteur")
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                MusicProgressBar(tint: .primary)
                HStack(spacing: 44) {
                    Button { Haptics.tap(); music.previous() } label: {
                        Image(systemName: "backward.fill").font(.system(size: 22))
                    }
                    .accessibilityLabel("Piste précédente")
                    Button { Haptics.tap(.medium); music.toggle() } label: {
                        Image(systemName: music.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 32))
                            .frame(width: 40)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .accessibilityLabel(music.isPlaying ? "Pause" : "Lecture")
                    Button { Haptics.tap(); music.next() } label: {
                        Image(systemName: "forward.fill").font(.system(size: 22))
                    }
                    .accessibilityLabel("Piste suivante")
                }
                .foregroundStyle(.primary)
                .buttonStyle(GXPressStyle(scale: 0.85))
                .frame(maxWidth: .infinity)
            }
        }
        .animation(GX.Motion.snappy, value: music.isLoaded)
        .animation(GX.Motion.soft, value: music.index)
    }
}

// MARK: - Simulations

private struct SimulationsCard: View {
    @Environment(IslandController.self) private var island

    var body: some View {
        GXCard(title: "Simulations", symbol: "sparkles", tint: .purple, badge: "SIMULATION") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Button {
                        island.simulateNotification()
                    } label: {
                        Label("Notification", systemImage: "bell.badge.fill")
                    }
                    .buttonStyle(GXChipStyle(tint: .red))

                    Button {
                        island.simulateIncomingCall()
                    } label: {
                        Label("Appel entrant", systemImage: "phone.fill")
                    }
                    .buttonStyle(GXChipStyle(tint: .green))
                }
                Text("Ces éléments servent à montrer les états de l'île. Aucun appel ni aucune notification système n'est envoyé.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
