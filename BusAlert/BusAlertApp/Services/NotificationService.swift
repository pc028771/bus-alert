import Foundation
import UserNotifications
import BusAlertKit

/// Manages local notification scheduling for bus arrival alerts.
@MainActor
final class NotificationService: ObservableObject {
    private let center = UNUserNotificationCenter.current()

    @Published private(set) var isAuthorized = false

    // MARK: - Permission

    /// Requests notification permission from the user.
    func requestPermission() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
            return granted
        } catch {
            isAuthorized = false
            return false
        }
    }

    /// Checks current authorization status.
    func checkAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        isAuthorized = settings.authorizationStatus == .authorized
    }

    // MARK: - Scheduling

    /// Schedules a local notification for an upcoming bus arrival.
    func scheduleArrivalNotification(
        reminder: Reminder,
        routeName: String,
        stopName: String,
        arrivalSeconds: Int
    ) {
        let content = UNMutableNotificationContent()
        content.title = "公車即將到站"
        content.body = "\(routeName) 公車即將抵達 \(stopName)"
        content.sound = .default
        content.categoryIdentifier = "ARRIVAL_ALERT"
        content.userInfo = [
            "reminderId": reminder.id.uuidString,
            "routeId": reminder.routeId,
            "stopId": reminder.stopId
        ]

        // Use vibration if available
        if reminder.notificationPreferences.vibration {
            content.sound = .defaultCritical
        }

        let triggerSeconds = max(TimeInterval(arrivalSeconds), 1)
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: triggerSeconds,
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: "arrival_\(reminder.id.uuidString)",
            content: content,
            trigger: trigger
        )

        center.add(request)
    }

    /// Cancels a scheduled notification for a reminder.
    func cancelNotification(for reminderId: UUID) {
        center.removePendingNotificationRequests(
            withIdentifiers: ["arrival_\(reminderId.uuidString)"]
        )
    }

    /// Cancels all pending notifications.
    func cancelAllNotifications() {
        center.removeAllPendingNotificationRequests()
    }

    // MARK: - Notification Categories

    /// Registers notification action categories.
    func registerCategories() {
        let stopAction = UNNotificationAction(
            identifier: "STOP_MONITORING",
            title: "停止監控",
            options: .destructive
        )

        let countdownAction = UNNotificationAction(
            identifier: "START_COUNTDOWN",
            title: "開始倒數",
            options: .foreground
        )

        let category = UNNotificationCategory(
            identifier: "ARRIVAL_ALERT",
            actions: [countdownAction, stopAction],
            intentIdentifiers: []
        )

        center.setNotificationCategories([category])
    }
}
