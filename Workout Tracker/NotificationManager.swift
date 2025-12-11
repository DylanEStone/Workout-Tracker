import Foundation
import UserNotifications
import AudioToolbox

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    private let restNotificationId = "rest_finished_notification"

    // Call once near app startup
    func requestAuthorization() async {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound])
            print("Notification permission granted: \(granted)")
        } catch {
            print("Notification permission error: \(error)")
        }
    }

    /// Schedule a "rest finished" notification after `seconds`.
    func scheduleRestNotification(after seconds: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Rest Finished"
        content.body = "Time for your next set."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(seconds),
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: restNotificationId,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    /// Cancel any pending rest-finished notifications.
    func cancelRestNotification() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [restNotificationId])
    }

    /// Play a short sound when rest finishes and the app is foreground.
    func playRestFinishedSound() {
        AudioServicesPlaySystemSound(SystemSoundID(1007)) // pick any system sound ID you like
    }
}

