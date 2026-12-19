import AVFoundation
import Speech
import Observation

/// Assistant vocal GESALT S : écoute → comprend (commandes locales) → répond.
@MainActor
@Observable
final class GesaltAssistant {
    enum Phase: Equatable {
        case idle
        case listening
        case thinking
        case speaking
    }

    private(set) var phase: Phase = .idle
    private(set) var transcript = ""
    private(set) var reply = ""
    private(set) var level: Double = 0

    /// Transforme une phrase en réponse (branché par IslandController).
    @ObservationIgnored var respond: (@MainActor (String) -> String)?

    @ObservationIgnored private let capture = SpeechCapture(locale: Locale(identifier: "fr-FR"))
    @ObservationIgnored private let voice = VoiceOutput()
    @ObservationIgnored private var silenceTask: Task<Void, Never>?
    @ObservationIgnored private var closeTask: Task<Void, Never>?
    @ObservationIgnored private var session = 0

    private var voiceRepliesEnabled: Bool {
        UserDefaults.standard.object(forKey: SettingsKey.voiceReplies) as? Bool ?? true
    }

    // MARK: Cycle de vie

    func start() async {
        guard phase == .idle else { return }
        closeTask?.cancel()
        transcript = ""
        reply = ""
        level = 0
        phase = .listening
        session += 1
        let current = session

        let allowed = await Self.requestPermissions()
        guard current == session, phase == .listening else { return }
        guard allowed else {
            fail("Autorise le micro et la reconnaissance vocale dans Réglages > GESALT S.")
            return
        }
        guard capture.isAvailable else {
            fail("La reconnaissance vocale n'est pas disponible pour le moment.")
            return
        }

        capture.onLevel = { [weak self] value in
            Task { @MainActor in self?.receiveLevel(value) }
        }
        capture.onText = { [weak self] text, isFinal in
            Task { @MainActor in self?.receiveText(text, isFinal: isFinal) }
        }
        capture.onError = { [weak self] in
            Task { @MainActor in self?.receiveError() }
        }

        do {
            try capture.start()
            Haptics.tap(.light)
            armSilenceTimer(seconds: 6)
        } catch {
            fail("Impossible d'utiliser le micro.")
        }
    }

    /// Termine l'écoute et traite ce qui a été dit.
    func finishListening() {
        guard phase == .listening else { return }
        silenceTask?.cancel()
        capture.cancel()
        level = 0
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            fail("Je n'ai rien entendu.")
            return
        }
        phase = .thinking
        let current = session
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard let self, self.session == current, self.phase == .thinking else { return }
            self.deliver(self.respond?(text) ?? "")
        }
    }

    /// Ferme l'assistant (bouton, tap sur l'île, fin de réponse).
    func close() {
        silenceTask?.cancel()
        closeTask?.cancel()
        capture.cancel()
        voice.stop()
        session += 1
        phase = .idle
        transcript = ""
        reply = ""
        level = 0
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: Interne

    private func deliver(_ answer: String) {
        reply = answer
        phase = .speaking
        let current = session
        if voiceRepliesEnabled && !answer.isEmpty {
            voice.speak(answer) { [weak self] in
                Task { @MainActor in
                    guard let self, self.session == current else { return }
                    self.scheduleClose(after: 1.6)
                }
            }
        } else {
            scheduleClose(after: max(2.5, Double(answer.count) / 14))
        }
    }

    private func receiveLevel(_ value: Double) {
        guard phase == .listening else { return }
        level = level * 0.6 + value * 0.4
    }

    private func receiveText(_ text: String, isFinal: Bool) {
        guard phase == .listening else { return }
        transcript = text
        armSilenceTimer(seconds: 1.4)
        if isFinal { finishListening() }
    }

    private func receiveError() {
        guard phase == .listening else { return }
        if transcript.isEmpty {
            fail("Je n'ai rien entendu.")
        } else {
            finishListening()
        }
    }

    private func armSilenceTimer(seconds: Double) {
        silenceTask?.cancel()
        let current = session
        silenceTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled, let self, self.session == current else { return }
            if self.transcript.isEmpty {
                self.fail("Je n'ai rien entendu.")
            } else {
                self.finishListening()
            }
        }
    }

    private func fail(_ message: String) {
        silenceTask?.cancel()
        capture.cancel()
        level = 0
        reply = message
        phase = .speaking
        Haptics.warning()
        scheduleClose(after: 3)
    }

    private func scheduleClose(after seconds: Double) {
        closeTask?.cancel()
        closeTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.close()
        }
    }

    private static func requestPermissions() async -> Bool {
        let speechAllowed: Bool = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
        guard speechAllowed else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }
}
