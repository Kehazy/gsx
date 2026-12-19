import Foundation
import Observation

/// Chronomètre réel, basé sur des dates (aucune dérive, fonctionne en arrière-plan).
@MainActor
@Observable
final class StopwatchService {
    private(set) var accumulated: TimeInterval = 0
    private(set) var runningSince: Date?

    @ObservationIgnored var onChange: (@MainActor () -> Void)?

    var isRunning: Bool { runningSince != nil }
    var isActive: Bool { runningSince != nil || accumulated > 0 }

    func elapsed(at date: Date = Date()) -> TimeInterval {
        accumulated + (runningSince.map { date.timeIntervalSince($0) } ?? 0)
    }

    /// Date de départ virtuelle (utile pour `Text(_:style: .timer)`).
    var virtualStart: Date {
        Date().addingTimeInterval(-elapsed())
    }

    func start() {
        guard runningSince == nil else { return }
        runningSince = Date()
        onChange?()
    }

    func pause() {
        guard let since = runningSince else { return }
        accumulated += Date().timeIntervalSince(since)
        runningSince = nil
        onChange?()
    }

    func reset() {
        accumulated = 0
        runningSince = nil
        onChange?()
    }
}
