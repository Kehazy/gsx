import Foundation
import ActivityKit

/// Pont vers la VRAIE Dynamic Island / l'écran verrouillé via ActivityKit.
/// Une seule Live Activity à la fois ; les mises à jour sont sérialisées.
@MainActor
final class LiveActivityService {
    static let shared = LiveActivityService()

    private var current: Activity<GesaltActivityAttributes>?
    private var queue: Task<Void, Never>?

    private init() {}

    /// Les Live Activities sont-elles autorisées (Réglages > GESALT S) ?
    var isAvailable: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    /// Affiche, met à jour ou termine la Live Activity. `nil` = aucune activité.
    func sync(_ state: GesaltActivityAttributes.ContentState?) {
        let previous = queue
        queue = Task { [weak self] in
            await previous?.value
            await self?.apply(state)
        }
    }

    /// Termine les activités restées ouvertes d'une session précédente.
    func cleanUpStaleActivities() async {
        for activity in Activity<GesaltActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        current = nil
    }

    private func apply(_ state: GesaltActivityAttributes.ContentState?) async {
        guard let state else {
            await endCurrent()
            return
        }
        let content = ActivityContent(state: state, staleDate: nil)

        if let current, current.activityState == .active, current.content.state.kind == state.kind {
            await current.update(content)
            return
        }

        await endCurrent()
        guard isAvailable else { return }
        do {
            current = try Activity.request(
                attributes: GesaltActivityAttributes(activityName: "GESALT S"),
                content: content,
                pushType: nil
            )
        } catch {
            #if DEBUG
            print("[GESALT S] Live Activity refusée : \(error.localizedDescription)")
            #endif
        }
    }

    private func endCurrent() async {
        guard let activity = current else { return }
        current = nil
        await activity.end(nil, dismissalPolicy: .immediate)
    }
}
