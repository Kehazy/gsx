import Foundation

/// Formatage des durées façon iOS (« 4:05 », « 1:02:03 », « 0:12,34 »).
enum GXFormat {
    static func clock(_ interval: TimeInterval, roundUp: Bool = false) -> String {
        let raw = max(0, interval)
        let seconds = Int(roundUp ? raw.rounded(.up) : raw.rounded(.down))
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%d:%02d", m, s)
    }

    /// Chronomètre avec centièmes, séparateur décimal français.
    static func stopwatch(_ interval: TimeInterval, centiseconds: Bool) -> String {
        let raw = max(0, interval)
        let base = clock(raw)
        guard centiseconds else { return base }
        let cs = Int((raw - raw.rounded(.down)) * 100)
        return base + String(format: ",%02d", cs)
    }
}
