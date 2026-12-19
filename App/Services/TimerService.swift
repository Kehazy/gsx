import Foundation
import Observation

/// Minuteur réel : compte à rebours + notification locale programmée
/// pour sonner même si l'app est en arrière-plan.
@MainActor
@Observable
final class TimerService {
    enum State: Equatable {
        case idle
        case running(start: Date, end: Date)
        case paused(remaining: TimeInterval)
    }

    private(set) var state: State = .idle
    private(set) var total: TimeInterval = 0

    @ObservationIgnored var onChange: (@MainActor () -> Void)?
    @ObservationIgnored var onFinish: (@MainActor () -> Void)?
    @ObservationIgnored private var finishTask: Task<Void, Never>?

    var isActive: Bool { state != .idle }

    var isRunning: Bool {
        if case .running = state { return true }
        return false
    }

    /// Fraction écoulée (0…1).
    func progress(at date: Date) -> Double {
        guard total > 0 else { return 0 }
        switch state {
        case .idle:
            return 0
        case let .running(start, _):
            return min(1, max(0, date.timeIntervalSince(start) / total))
        case let .paused(remaining):
            return min(1, max(0, (total - remaining) / total))
        }
    }

    func start(duration: TimeInterval) {
        guard duration > 0 else { return }
        total = duration
        let now = Date()
        state = .running(start: now, end: now.addingTimeInterval(duration))
        scheduleFinish(after: duration)
        NotificationService.shared.scheduleTimerEnd(in: duration)
        onChange?()
    }

    func pause() {
        guard case let .running(_, end) = state else { return }
        state = .paused(remaining: max(0, end.timeIntervalSinceNow))
        finishTask?.cancel()
        NotificationService.shared.cancelTimerEnd()
        onChange?()
    }

    func resume() {
        guard case let .paused(remaining) = state else { return }
        let now = Date()
        // Le début est recalé pour que la progression continue sans saut.
        state = .running(start: now.addingTimeInterval(-(total - remaining)), end: now.addingTimeInterval(remaining))
        scheduleFinish(after: remaining)
        NotificationService.shared.scheduleTimerEnd(in: remaining)
        onChange?()
    }

    func cancel() {
        finishTask?.cancel()
        state = .idle
        NotificationService.shared.cancelTimerEnd()
        onChange?()
    }

    /// À appeler au retour au premier plan : rattrape une fin survenue en arrière-plan.
    func refresh() {
        if case let .running(_, end) = state, end <= Date() {
            finish()
        }
    }

    private func scheduleFinish(after seconds: TimeInterval) {
        finishTask?.cancel()
        finishTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.finish()
        }
    }

    private func finish() {
        finishTask?.cancel()
        state = .idle
        onChange?()
        onFinish?()
    }
}
