import SwiftUI
import Observation

/// Bannière transitoire affichée dans l'île (notification in-app).
struct IslandBanner: Identifiable, Equatable {
    let id = UUID()
    var symbol: String
    var tint: Color
    var title: String
    var message: String
}

/// Cerveau de la Dynamic Island in-app : décide quoi afficher, sous quelle forme,
/// et reflète l'activité principale dans une vraie Live Activity.
@MainActor
@Observable
final class IslandController {
    enum Presentation: Equatable {
        case compact
        case intermediate
        case expanded
    }

    enum Content: Equatable {
        case banner(IslandBanner)
        case incomingCall(caller: String)
        case activeCall(caller: String, since: Date)
        case activity(GXActivityKind)
        case assistant

        /// Identité stable : un changement de clé déclenche le morphing.
        var key: String {
            switch self {
            case let .banner(b): return "banner-\(b.id)"
            case .incomingCall: return "call-in"
            case .activeCall: return "call-active"
            case let .activity(kind): return kind.rawValue
            case .assistant: return "assistant"
            }
        }
    }

    // MARK: Services

    let timer = TimerService()
    let stopwatch = StopwatchService()
    let music = DemoMusicService()
    let call = SimulatedCallService()
    let assistant = GesaltAssistant()

    // MARK: État de l'île

    private(set) var banner: IslandBanner?
    private(set) var isExpanded = false
    /// Activité que l'utilisateur a mise au premier plan (tap sur la bulle secondaire).
    private var preferredPrimary: GXActivityKind?
    /// Île permanente GESALT S (préférence conservée entre les lancements).
    private(set) var presenceEnabled = UserDefaults.standard.bool(forKey: SettingsKey.presence)
    @ObservationIgnored private var presenceSince = Date()

    @ObservationIgnored private var bannerTask: Task<Void, Never>?
    @ObservationIgnored private var demoNotificationIndex = 0

    init() {
        let changed: @MainActor () -> Void = { [weak self] in self?.servicesChanged() }
        timer.onChange = changed
        stopwatch.onChange = changed
        music.onChange = changed
        timer.onFinish = { [weak self] in self?.timerFinished() }
        assistant.respond = { [weak self] text in
            self?.handleAssistantCommand(text) ?? ""
        }
    }

    // MARK: Contexte « intelligent »

    /// Activités en cours, par priorité (minuteur > chronomètre > musique),
    /// avec l'éventuel choix de l'utilisateur en tête.
    var activeKinds: [GXActivityKind] {
        var kinds: [GXActivityKind] = []
        if timer.isActive { kinds.append(.timer) }
        if stopwatch.isActive { kinds.append(.stopwatch) }
        if music.isLoaded { kinds.append(.music) }
        if presenceEnabled { kinds.append(.presence) }
        if let preferred = preferredPrimary, let i = kinds.firstIndex(of: preferred) {
            kinds.remove(at: i)
            kinds.insert(preferred, at: 0)
        }
        return kinds
    }

    var content: Content? {
        if assistant.phase != .idle { return .assistant }
        if let banner { return .banner(banner) }
        switch call.state {
        case let .incoming(caller): return .incomingCall(caller: caller)
        case let .active(caller, since): return .activeCall(caller: caller, since: since)
        case .idle: break
        }
        guard let first = activeKinds.first else { return nil }
        return .activity(first)
    }

    var presentation: Presentation? {
        guard let content else { return nil }
        switch content {
        case .banner, .incomingCall, .assistant:
            return .intermediate
        case .activeCall, .activity:
            return isExpanded ? .expanded : .compact
        }
    }

    /// Seconde activité, affichée en bulle détachée à droite (comme iOS).
    var secondary: GXActivityKind? {
        guard presentation == .compact else { return nil }
        let kinds = activeKinds
        if case .active = call.state { return kinds.first }
        return kinds.count > 1 ? kinds[1] : nil
    }

    // MARK: Intentions utilisateur

    func tap() {
        switch presentation {
        case .compact:
            expand()
        case .expanded:
            collapse()
        case .intermediate:
            if content == .assistant {
                assistantTap()
            } else if banner != nil {
                dismissBanner()
            }
        case .none:
            break
        }
    }

    func expand() {
        guard presentation == .compact else { return }
        isExpanded = true
        Haptics.tap(.medium)
    }

    func collapse() {
        guard isExpanded else { return }
        isExpanded = false
        Haptics.tap(.soft)
    }

    func focus(_ kind: GXActivityKind) {
        preferredPrimary = kind
        Haptics.tap(.light)
    }

    func startTimer(minutes: Double) {
        startTimer(seconds: minutes * 60)
    }

    func startTimer(seconds: TimeInterval) {
        Task { await NotificationService.shared.requestAuthorizationIfNeeded() }
        preferredPrimary = .timer
        timer.start(duration: seconds)
        Haptics.tap(.medium)
    }

    // MARK: Assistant GESALT S

    func startAssistant() {
        guard assistant.phase == .idle else { return }
        isExpanded = false
        dismissBanner()
        Haptics.tap(.medium)
        Task { await assistant.start() }
    }

    func assistantTap() {
        if assistant.phase == .listening {
            assistant.finishListening()
        } else {
            assistant.close()
        }
    }

    // MARK: Île permanente

    func setPresence(_ enabled: Bool) {
        guard enabled != presenceEnabled else { return }
        presenceEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: SettingsKey.presence)
        if enabled { presenceSince = Date() }
        Haptics.tap(enabled ? .medium : .soft)
        servicesChanged()
    }

    /// Accès pour un interrupteur SwiftUI.
    var presenceToggle: Bool {
        get { presenceEnabled }
        set { setPresence(newValue) }
    }

    /// Relance la Live Activity (au démarrage de l'app, après nettoyage).
    func resyncLiveActivity() {
        syncLiveActivity()
    }

    func refresh() {
        timer.refresh()
        music.refresh()
    }

    // MARK: Bannières

    func showBanner(_ newBanner: IslandBanner, duration: TimeInterval = 3.6) {
        banner = newBanner
        bannerTask?.cancel()
        bannerTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.dismissBanner()
        }
    }

    func dismissBanner() {
        bannerTask?.cancel()
        banner = nil
    }

    // MARK: Simulations (clairement identifiées comme telles)

    func simulateNotification() {
        let samples: [IslandBanner] = [
            IslandBanner(symbol: "bell.badge.fill", tint: .red,
                         title: "Notification de démo",
                         message: "Voici comment une alerte apparaît dans l'île."),
            IslandBanner(symbol: "calendar", tint: .blue,
                         title: "Rappel de démo",
                         message: "Réunion produit dans 10 minutes."),
            IslandBanner(symbol: "message.fill", tint: .green,
                         title: "Message de démo",
                         message: "« On se retrouve à 19 h ? »")
        ]
        showBanner(samples[demoNotificationIndex % samples.count])
        demoNotificationIndex += 1
        Haptics.tap(.rigid)
    }

    func simulateIncomingCall() {
        call.simulateIncoming(caller: "Alex Martin")
        Haptics.warning()
    }

    func acceptCall() {
        call.accept()
        Haptics.tap(.medium)
    }

    func endCall() {
        call.end()
        isExpanded = false
        Haptics.tap(.rigid)
    }

    // MARK: Interne

    private func servicesChanged() {
        if activeKinds.isEmpty && call.state == .idle {
            isExpanded = false
        }
        if let preferred = preferredPrimary, !activeKinds.contains(preferred) {
            preferredPrimary = nil
        }
        syncLiveActivity()
    }

    private func timerFinished() {
        Haptics.success()
        showBanner(IslandBanner(symbol: "timer", tint: .orange,
                                title: "Minuteur terminé",
                                message: "Le compte à rebours est arrivé à zéro."),
                   duration: 5)
    }

    /// Reflète l'activité prioritaire dans une vraie Live Activity.
    /// Les appels simulés ne sont jamais envoyés au système.
    private func syncLiveActivity() {
        let order: [GXActivityKind] = [.timer, .stopwatch, .music, .presence]
        let kind = order.first { activeKinds.contains($0) }
        LiveActivityService.shared.sync(kind.map { liveState(for: $0) })
    }

    private func liveState(for kind: GXActivityKind) -> GesaltActivityAttributes.ContentState {
        let now = Date()
        switch kind {
        case .timer:
            switch timer.state {
            case let .running(start, end):
                return .init(kind: .timer, title: "Minuteur", subtitle: "En cours",
                             start: start, end: end, pausedValue: nil, total: timer.total)
            case let .paused(remaining):
                return .init(kind: .timer, title: "Minuteur", subtitle: "En pause",
                             start: now, end: now.addingTimeInterval(remaining),
                             pausedValue: remaining, total: timer.total)
            case .idle:
                return .init(kind: .timer, title: "Minuteur", subtitle: "",
                             start: now, end: now, pausedValue: 0, total: 0)
            }
        case .stopwatch:
            let elapsed = stopwatch.elapsed(at: now)
            return .init(kind: .stopwatch, title: "Chronomètre",
                         subtitle: stopwatch.isRunning ? "En cours" : "En pause",
                         start: now.addingTimeInterval(-elapsed), end: nil,
                         pausedValue: stopwatch.isRunning ? nil : elapsed, total: 0)
        case .music:
            let position = music.position(at: now)
            let start = now.addingTimeInterval(-position)
            return .init(kind: .music, title: music.track.title,
                         subtitle: "\(music.track.artist) · démo sans son",
                         start: start, end: start.addingTimeInterval(music.track.duration),
                         pausedValue: music.isPlaying ? nil : position,
                         total: music.track.duration)
        case .presence:
            return .init(kind: .presence, title: "GESALT S", subtitle: "Touche l'île pour parler",
                         start: presenceSince, end: nil, pausedValue: nil, total: 0)
        }
    }
}
