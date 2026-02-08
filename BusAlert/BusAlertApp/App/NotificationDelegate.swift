import Foundation
import UserNotifications

/// Handles notification interactions (taps, actions).
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {

    /// Called when a notification is delivered while the app is in the foreground.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show banner + sound even when app is in foreground
        completionHandler([.banner, .sound, .badge])
    }

    /// Called when the user interacts with a notification.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo

        switch response.actionIdentifier {
        case "STOP_MONITORING":
            handleStopMonitoring(userInfo: userInfo)

        case "START_COUNTDOWN":
            handleStartCountdown(userInfo: userInfo)

        case UNNotificationDefaultActionIdentifier:
            handleDefaultTap(userInfo: userInfo)

        default:
            break
        }

        completionHandler()
    }

    // MARK: - Action Handlers

    private func handleStopMonitoring(userInfo: [AnyHashable: Any]) {
        guard let reminderIdString = userInfo["reminderId"] as? String,
              let _ = UUID(uuidString: reminderIdString) else { return }

        // Post notification to deactivate the reminder
        NotificationCenter.default.post(
            name: .stopMonitoringReminder,
            object: nil,
            userInfo: userInfo
        )
    }

    private func handleStartCountdown(userInfo: [AnyHashable: Any]) {
        // Post notification to navigate to countdown view
        NotificationCenter.default.post(
            name: .startCountdown,
            object: nil,
            userInfo: userInfo
        )
    }

    private func handleDefaultTap(userInfo: [AnyHashable: Any]) {
        // Post notification to navigate to reminder detail
        NotificationCenter.default.post(
            name: .showReminderDetail,
            object: nil,
            userInfo: userInfo
        )
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let stopMonitoringReminder = Notification.Name("stopMonitoringReminder")
    static let startCountdown = Notification.Name("startCountdown")
    static let showReminderDetail = Notification.Name("showReminderDetail")
}
