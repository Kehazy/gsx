import Foundation
import Observation

/// Appel SIMULÉ pour la démonstration de l'île (aucun appel réel, aucun audio).
@MainActor
@Observable
final class SimulatedCallService {
    enum State: Equatable {
        case idle
        case incoming(caller: String)
        case active(caller: String, since: Date)
    }

    private(set) var state: State = .idle
    @ObservationIgnored private var timeoutTask: Task<Void, Never>?

    func simulateIncoming(caller: String) {
        guard state == .idle else { return }
        state = .incoming(caller: caller)
        // Sans réponse au bout de 20 s, l'appel simulé s'arrête.
        timeoutTask?.cancel()
        timeoutTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 20_000_000_000)
            guard !Task.isCancelled, let self else { return }
            if case .incoming = self.state { self.state = .idle }
        }
    }

    func accept() {
        guard case let .incoming(caller) = state else { return }
        timeoutTask?.cancel()
        state = .active(caller: caller, since: Date())
    }

    func end() {
        timeoutTask?.cancel()
        state = .idle
    }
}
