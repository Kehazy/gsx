import SwiftUI
import Observation

struct DemoTrack: Identifiable, Equatable {
    let id: Int
    let title: String
    let artist: String
    let duration: TimeInterval
    let colors: [Color]
}

/// Lecteur de DÉMONSTRATION : il simule une lecture (progression, pistes)
/// sans produire de son. Il est signalé comme tel partout dans l'interface.
@MainActor
@Observable
final class DemoMusicService {
    let tracks: [DemoTrack] = [
        DemoTrack(id: 0, title: "Nébuleuse", artist: "GESALT Audio", duration: 214,
                  colors: [Color(red: 0.98, green: 0.36, blue: 0.52), Color(red: 0.46, green: 0.22, blue: 0.95)]),
        DemoTrack(id: 1, title: "Verre liquide", artist: "GESALT Audio", duration: 187,
                  colors: [Color(red: 0.20, green: 0.78, blue: 0.96), Color(red: 0.12, green: 0.30, blue: 0.86)]),
        DemoTrack(id: 2, title: "Heure dorée", artist: "GESALT Audio", duration: 243,
                  colors: [Color(red: 1.0, green: 0.74, blue: 0.24), Color(red: 0.96, green: 0.36, blue: 0.20)])
    ]

    private(set) var index = 0
    private(set) var isPlaying = false
    /// Une session de lecture est ouverte (affichée dans l'île).
    private(set) var isLoaded = false
    private var positionAtAnchor: TimeInterval = 0
    private var anchor: Date?

    @ObservationIgnored var onChange: (@MainActor () -> Void)?
    @ObservationIgnored private var endTask: Task<Void, Never>?

    var track: DemoTrack { tracks[index] }

    func position(at date: Date = Date()) -> TimeInterval {
        let live = anchor.map { date.timeIntervalSince($0) } ?? 0
        return min(track.duration, positionAtAnchor + live)
    }

    func play() {
        isLoaded = true
        guard !isPlaying else { return }
        anchor = Date()
        isPlaying = true
        scheduleTrackEnd()
        onChange?()
    }

    func pause() {
        guard isPlaying else { return }
        positionAtAnchor = position()
        anchor = nil
        isPlaying = false
        endTask?.cancel()
        onChange?()
    }

    func toggle() {
        isPlaying ? pause() : play()
    }

    func next() {
        load(index: (index + 1) % tracks.count)
    }

    func previous() {
        if position() > 3 {
            load(index: index)
        } else {
            load(index: (index - 1 + tracks.count) % tracks.count)
        }
    }

    /// Ferme la session (l'île n'affiche plus la musique).
    func stop() {
        endTask?.cancel()
        isPlaying = false
        anchor = nil
        positionAtAnchor = 0
        isLoaded = false
        onChange?()
    }

    func refresh() {
        if isPlaying, position() >= track.duration {
            next()
        }
    }

    private func load(index newIndex: Int) {
        index = newIndex
        positionAtAnchor = 0
        anchor = isPlaying ? Date() : nil
        if isPlaying { scheduleTrackEnd() }
        onChange?()
    }

    private func scheduleTrackEnd() {
        endTask?.cancel()
        let remaining = max(0, track.duration - position())
        endTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(remaining * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.next()
        }
    }
}
