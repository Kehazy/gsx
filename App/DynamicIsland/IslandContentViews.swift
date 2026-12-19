import SwiftUI

/// Aiguille vers la bonne mise en page selon le contenu et la présentation.
struct IslandContentView: View {
    let content: IslandController.Content
    let presentation: IslandController.Presentation
    let namespace: Namespace.ID

    var body: some View {
        switch (content, presentation) {
        case let (.banner(banner), _):
            BannerIsland(banner: banner)
        case let (.incomingCall(caller), _):
            IncomingCallIsland(caller: caller)
        case let (.activeCall(caller, since), .expanded):
            ActiveCallExpanded(caller: caller, since: since)
        case let (.activeCall(_, since), _):
            ActiveCallCompact(since: since)
        case (.activity(.music), .expanded):
            MusicExpanded(namespace: namespace)
        case (.activity(.music), _):
            MusicCompact(namespace: namespace)
        case (.activity(.timer), .expanded):
            TimerExpanded()
        case (.activity(.timer), _):
            TimerCompact()
        case (.activity(.stopwatch), .expanded):
            StopwatchExpanded()
        case (.activity(.stopwatch), _):
            StopwatchCompact()
        case (.activity(.presence), .expanded):
            PresenceExpanded()
        case (.activity(.presence), _):
            PresenceCompact()
        case (.assistant, _):
            AssistantIsland()
        }
    }
}

// MARK: - Briques communes

/// Mise en page compacte : un élément de chaque côté de la caméra.
private struct CompactLayout<Leading: View, Trailing: View>: View {
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 0) {
            leading.frame(width: 52, alignment: .leading)
            Spacer(minLength: 0)
            trailing.frame(width: 64, alignment: .trailing)
        }
        .padding(.horizontal, 9)
    }
}

/// Bouton rond utilisé dans l'île étendue.
private struct IslandButton: View {
    var symbol: String
    var tint: Color
    var filled: Bool = true
    var size: CGFloat = 44
    var label: String
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap(.light)
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(filled ? .white : tint)
                .frame(width: size, height: size)
                .background(filled ? tint : tint.opacity(0.22), in: Circle())
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(GXPressStyle(scale: 0.88))
        .accessibilityLabel(label)
    }
}

private struct IslandCapsuleButton: View {
    var title: String
    var symbol: String
    var tint: Color
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap(.light)
            action()
        } label: {
            Label(title, systemImage: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(tint.opacity(0.22), in: Capsule())
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(GXPressStyle(scale: 0.95))
    }
}

/// Anneau de progression du minuteur (rafraîchi en continu).
struct TimerRing: View {
    @Environment(IslandController.self) private var island
    var lineWidth: CGFloat = 4

    var body: some View {
        let timer = island.timer
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !timer.isRunning)) { context in
            let remaining = 1 - timer.progress(at: context.date)
            ZStack {
                Circle()
                    .stroke(GXActivityKind.timer.tint.opacity(0.25), lineWidth: lineWidth)
                Circle()
                    .trim(from: 0, to: remaining)
                    .stroke(GXActivityKind.timer.tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
    }
}

/// Compte à rebours qui se met à jour seul.
struct TimerCountdownText: View {
    let state: TimerService.State

    var body: some View {
        switch state {
        case let .running(start, end):
            Text(timerInterval: start...max(start, end), countsDown: true)
        case let .paused(remaining):
            Text(GXFormat.clock(remaining, roundUp: true))
        case .idle:
            Text("0:00")
        }
    }
}

private extension Font {
    static let islandBody = Font.system(size: 15, weight: .semibold)
    static let islandCaption = Font.system(size: 12, weight: .medium)
    static func islandFigure(_ size: CGFloat) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }
}

// MARK: - Bannière (notification)

private struct BannerIsland: View {
    let banner: IslandBanner

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(banner.tint.gradient)
                .frame(width: 42, height: 42)
                .overlay(
                    Image(systemName: banner.symbol)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(banner.title)
                    .font(.islandBody)
                    .lineLimit(1)
                Text(banner.message)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(2)
            }
            Spacer(minLength: 6)
            Text("maintenant")
                .font(.islandCaption)
                .foregroundStyle(.white.opacity(0.5))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }
}

// MARK: - Appel simulé

private struct CallerAvatar: View {
    let caller: String
    var size: CGFloat = 42

    private var initials: String {
        caller.split(separator: " ").prefix(2).compactMap { $0.first.map(String.init) }.joined()
    }

    var body: some View {
        Circle()
            .fill(LinearGradient(colors: [Color(white: 0.55), Color(white: 0.35)], startPoint: .top, endPoint: .bottom))
            .frame(width: size, height: size)
            .overlay(
                Text(initials)
                    .font(.system(size: size * 0.38, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
            )
    }
}

private struct IncomingCallIsland: View {
    @Environment(IslandController.self) private var island
    let caller: String

    var body: some View {
        HStack(spacing: 12) {
            CallerAvatar(caller: caller)
            VStack(alignment: .leading, spacing: 1) {
                Text("Appel simulé")
                    .font(.islandCaption)
                    .foregroundStyle(.white.opacity(0.55))
                Text(caller)
                    .font(.islandBody)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            IslandButton(symbol: "phone.down.fill", tint: .red, size: 42, label: "Refuser") {
                island.endCall()
            }
            IslandButton(symbol: "phone.fill", tint: .green, size: 42, label: "Accepter") {
                island.acceptCall()
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
}

private struct ActiveCallCompact: View {
    let since: Date

    var body: some View {
        CompactLayout {
            Image(systemName: "phone.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.green)
        } trailing: {
            Text(since, style: .timer)
                .font(.islandFigure(14))
                .monospacedDigit()
                .foregroundStyle(.green)
                .multilineTextAlignment(.trailing)
        }
    }
}

private struct ActiveCallExpanded: View {
    @Environment(IslandController.self) private var island
    let caller: String
    let since: Date

    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .center) {
                CallerAvatar(caller: caller, size: 46)
                Spacer()
                Text(since, style: .timer)
                    .font(.islandFigure(22))
                    .monospacedDigit()
                    .foregroundStyle(.green)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 96, alignment: .trailing)
            }
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(caller).font(.islandBody)
                    Text("Appel simulé · aucun audio")
                        .font(.islandCaption)
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                IslandButton(symbol: "phone.down.fill", tint: .red, size: 46, label: "Raccrocher") {
                    island.endCall()
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
    }
}

// MARK: - Musique (démo)

private struct MusicCompact: View {
    @Environment(IslandController.self) private var island
    let namespace: Namespace.ID

    var body: some View {
        let music = island.music
        CompactLayout {
            DemoArtwork(colors: music.track.colors, size: 24, cornerRadius: 6)
                .matchedGeometryEffect(id: "artwork", in: namespace)
        } trailing: {
            Waveform(isPlaying: music.isPlaying, color: music.track.colors.first ?? .pink, height: 15)
        }
    }
}

private struct MusicExpanded: View {
    @Environment(IslandController.self) private var island
    let namespace: Namespace.ID

    var body: some View {
        let music = island.music
        let tint = music.track.colors.first ?? .pink
        VStack(spacing: 12) {
            HStack(alignment: .top) {
                DemoArtwork(colors: music.track.colors, size: 54, cornerRadius: 14)
                    .matchedGeometryEffect(id: "artwork", in: namespace)
                Spacer()
                Waveform(isPlaying: music.isPlaying, color: tint, height: 22)
                    .padding(.top, 8)
            }
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(music.track.title)
                        .font(.system(size: 16, weight: .semibold))
                    Text("\(music.track.artist) · démo sans son")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.6))
                }
                Spacer()
            }
            MusicProgressBar(tint: .white)
            HStack(spacing: 46) {
                Button { Haptics.tap(); music.previous() } label: {
                    Image(systemName: "backward.fill").font(.system(size: 22))
                }
                .accessibilityLabel("Piste précédente")
                Button { Haptics.tap(.medium); music.toggle() } label: {
                    Image(systemName: music.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 30))
                        .frame(width: 36)
                        .contentTransition(.symbolEffect(.replace))
                }
                .accessibilityLabel(music.isPlaying ? "Pause" : "Lecture")
                Button { Haptics.tap(); music.next() } label: {
                    Image(systemName: "forward.fill").font(.system(size: 22))
                }
                .accessibilityLabel("Piste suivante")
            }
            .buttonStyle(GXPressStyle(scale: 0.85))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 22)
        .padding(.top, 16)
        .padding(.bottom, 14)
    }
}

/// Barre de progression + temps, partagée entre l'île et la carte d'accueil.
struct MusicProgressBar: View {
    @Environment(IslandController.self) private var island
    var tint: Color

    var body: some View {
        let music = island.music
        TimelineView(.periodic(from: .now, by: 0.5)) { context in
            let position = music.position(at: context.date)
            let fraction = music.track.duration > 0 ? position / music.track.duration : 0
            VStack(spacing: 5) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(tint.opacity(0.22))
                        Capsule().fill(tint)
                            .frame(width: max(5, geo.size.width * fraction))
                            .animation(.linear(duration: 0.5), value: fraction)
                    }
                }
                .frame(height: 5)
                HStack {
                    Text(GXFormat.clock(position))
                    Spacer()
                    Text("-" + GXFormat.clock(music.track.duration - position, roundUp: true))
                }
                .font(.system(size: 11, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(tint.opacity(0.6))
            }
        }
    }
}

// MARK: - Minuteur

private struct TimerCompact: View {
    @Environment(IslandController.self) private var island

    var body: some View {
        CompactLayout {
            TimerRing(lineWidth: 2.6)
                .frame(width: 20, height: 20)
        } trailing: {
            TimerCountdownText(state: island.timer.state)
                .font(.islandFigure(15))
                .monospacedDigit()
                .foregroundStyle(GXActivityKind.timer.tint)
                .multilineTextAlignment(.trailing)
        }
    }
}

private struct TimerExpanded: View {
    @Environment(IslandController.self) private var island

    var body: some View {
        let timer = island.timer
        VStack(spacing: 14) {
            HStack(alignment: .center) {
                ZStack {
                    TimerRing(lineWidth: 4)
                    Image(systemName: "timer")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(GXActivityKind.timer.tint)
                }
                .frame(width: 46, height: 46)
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text(timer.isRunning ? "Minuteur" : "En pause")
                        .font(.islandCaption)
                        .foregroundStyle(.white.opacity(0.55))
                    TimerCountdownText(state: timer.state)
                        .font(.islandFigure(34))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(GXActivityKind.timer.tint)
                        .multilineTextAlignment(.trailing)
                }
                .frame(width: 130, alignment: .trailing)
            }
            HStack(spacing: 10) {
                IslandCapsuleButton(title: "Annuler", symbol: "xmark", tint: Color(white: 0.75)) {
                    timer.cancel()
                }
                IslandCapsuleButton(title: timer.isRunning ? "Pause" : "Reprendre",
                                    symbol: timer.isRunning ? "pause.fill" : "play.fill",
                                    tint: GXActivityKind.timer.tint) {
                    timer.isRunning ? timer.pause() : timer.resume()
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
}

// MARK: - Chronomètre

private struct StopwatchCompact: View {
    @Environment(IslandController.self) private var island

    var body: some View {
        let stopwatch = island.stopwatch
        CompactLayout {
            Image(systemName: "stopwatch.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(GXActivityKind.stopwatch.tint)
        } trailing: {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(GXFormat.clock(stopwatch.elapsed(at: context.date)))
                    .font(.islandFigure(15))
                    .monospacedDigit()
                    .foregroundStyle(GXActivityKind.stopwatch.tint)
            }
        }
    }
}

private struct StopwatchExpanded: View {
    @Environment(IslandController.self) private var island

    var body: some View {
        let stopwatch = island.stopwatch
        VStack(spacing: 14) {
            HStack(alignment: .center) {
                Image(systemName: "stopwatch.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(GXActivityKind.stopwatch.tint)
                    .frame(width: 46, height: 46)
                    .background(GXActivityKind.stopwatch.tint.opacity(0.2), in: Circle())
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text(stopwatch.isRunning ? "Chronomètre" : "En pause")
                        .font(.islandCaption)
                        .foregroundStyle(.white.opacity(0.55))
                    TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !stopwatch.isRunning)) { context in
                        Text(GXFormat.stopwatch(stopwatch.elapsed(at: context.date), centiseconds: true))
                            .font(.islandFigure(30))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .foregroundStyle(GXActivityKind.stopwatch.tint)
                    }
                }
                .frame(width: 150, alignment: .trailing)
            }
            HStack(spacing: 10) {
                IslandCapsuleButton(title: "Réinitialiser", symbol: "arrow.counterclockwise", tint: Color(white: 0.75)) {
                    stopwatch.reset()
                }
                IslandCapsuleButton(title: stopwatch.isRunning ? "Pause" : "Reprendre",
                                    symbol: stopwatch.isRunning ? "pause.fill" : "play.fill",
                                    tint: GXActivityKind.stopwatch.tint) {
                    stopwatch.isRunning ? stopwatch.pause() : stopwatch.start()
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
}

// MARK: - GESALT S : île permanente

private struct PresenceCompact: View {
    var body: some View {
        CompactLayout {
            GesaltOrb(size: 22)
        } trailing: {
            Text("S")
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(GXBrand.gradient)
        }
    }
}

private struct PresenceExpanded: View {
    @Environment(IslandController.self) private var island

    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .center) {
                GesaltOrb(size: 48)
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text("GESALT S")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(GXBrand.gradient)
                    Text("Maintiens l'île pour parler")
                        .font(.islandCaption)
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            HStack(spacing: 10) {
                IslandCapsuleButton(title: "Masquer", symbol: "eye.slash", tint: Color(white: 0.75)) {
                    island.setPresence(false)
                }
                IslandCapsuleButton(title: "Parler", symbol: "mic.fill", tint: GXBrand.cyan) {
                    island.startAssistant()
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
}

// MARK: - GESALT S : assistant vocal

private struct AssistantIsland: View {
    @Environment(IslandController.self) private var island

    var body: some View {
        let assistant = island.assistant
        HStack(spacing: 14) {
            GesaltOrb(size: 50, level: assistant.level)
            VStack(alignment: .leading, spacing: 3) {
                Text(status(assistant.phase))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(GXBrand.gradient)
                Text(message(assistant))
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(assistant.phase == .listening && assistant.transcript.isEmpty ? 0.55 : 1))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .contentTransition(.opacity)
            }
            Spacer(minLength: 4)
            if assistant.phase == .listening {
                IslandButton(symbol: "stop.fill", tint: GXBrand.violet, filled: false, size: 38, label: "Terminer") {
                    assistant.finishListening()
                }
                .transition(.scale.combined(with: .opacity))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .animation(GX.Motion.snappy, value: assistant.phase)
        .animation(.easeOut(duration: 0.15), value: assistant.transcript)
    }

    private func status(_ phase: GesaltAssistant.Phase) -> String {
        switch phase {
        case .listening: return "GESALT S · J'ÉCOUTE"
        case .thinking: return "GESALT S · JE RÉFLÉCHIS"
        case .speaking, .idle: return "GESALT S"
        }
    }

    private func message(_ assistant: GesaltAssistant) -> String {
        switch assistant.phase {
        case .listening:
            return assistant.transcript.isEmpty ? "Je t'écoute…" : assistant.transcript
        case .thinking:
            return assistant.transcript
        case .speaking, .idle:
            return assistant.reply
        }
    }
}
