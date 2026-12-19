import Foundation
import UserNotifications

/// Notifications locales réelles (UserNotifications).
@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()
    private let timerIdentifier = "gx.timer.end"

    private init() {}

    /// Demande l'autorisation une seule fois, au premier usage d'une fonction qui en a besoin.
    func requestAuthorizationIfNeeded() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    func scheduleTimerEnd(in seconds: TimeInterval) {
        cancelTimerEnd()
        guard seconds >= 1 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Minuteur terminé"
        content.body = "Ton minuteur GESALT X est arrivé à zéro."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(identifier: timerIdentifier, content: content, trigger: trigger)
        center.add(request, withCompletionHandler: nil)
    }

    func cancelTimerEnd() {
        center.removePendingNotificationRequests(withIdentifiers: [timerIdentifier])
    }
}
