import Foundation
import SwiftUI
#if canImport(ActivityKit)
import ActivityKit
#endif

/// Type d'activité partagé entre l'app et l'extension (Live Activity).
enum GXActivityKind: String, Codable, Hashable {
    case timer
    case stopwatch
    case music
    /// Île permanente GESALT S.
    case presence

    var tint: Color {
        switch self {
        case .timer, .stopwatch: return .orange
        case .music: return Color(red: 1.0, green: 0.33, blue: 0.47)
        case .presence: return GXBrand.violet
        }
    }

    var symbol: String {
        switch self {
        case .timer: return "timer"
        case .stopwatch: return "stopwatch.fill"
        case .music: return "music.note"
        case .presence: return "sparkle"
        }
    }
}

#if canImport(ActivityKit)
struct GesaltActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var kind: GXActivityKind
        var title: String
        var subtitle: String
        /// Début réel ou virtuel (chronomètre, position musicale).
        var start: Date
        /// Fin prévue (minuteur, fin du morceau). `nil` pour le chronomètre.
        var end: Date?
        /// Valeur figée quand l'activité est en pause :
        /// temps restant (minuteur) ou temps écoulé (chronomètre, musique).
        var pausedValue: TimeInterval?
        /// Durée totale si connue (0 sinon).
        var total: TimeInterval

        var isPaused: Bool { pausedValue != nil }

        /// Plage sûre pour `Text(timerInterval:)` / `ProgressView(timerInterval:)`.
        var safeRange: ClosedRange<Date> {
            let upper = max(end ?? start, start)
            return start...upper
        }
    }

    var activityName: String
}
#endif
