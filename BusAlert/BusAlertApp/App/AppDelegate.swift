import UIKit
import BackgroundTasks
import BusAlertKit

/// App delegate for background task registration and notification setup.
final class AppDelegate: NSObject, UIApplicationDelegate {
    private var backgroundTaskService: BackgroundTaskService?
    private let notificationDelegate = NotificationDelegate()

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Set up notification delegate
        UNUserNotificationCenter.current().delegate = notificationDelegate

        // Register notification categories
        let notificationService = NotificationService()
        notificationService.registerCategories()

        // Register background tasks
        registerBackgroundTasks()

        return true
    }

    // MARK: - Background Tasks

    private func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: BackgroundTaskService.refreshTaskIdentifier,
            using: nil
        ) { [weak self] task in
            self?.handleAppRefresh(task: task as! BGAppRefreshTask)
        }
    }

    private func handleAppRefresh(task: BGAppRefreshTask) {
        // Schedule the next refresh
        scheduleAppRefresh()

        // Perform background work
        let bgTask = Task {
            // Background refresh logic:
            // 1. Check active reminders
            // 2. Fetch latest arrival data
            // 3. Send notifications if triggers met
            try? await Task.sleep(nanoseconds: 5 * 1_000_000_000)
        }

        task.expirationHandler = {
            bgTask.cancel()
        }

        Task {
            _ = await bgTask.result
            task.setTaskCompleted(success: !bgTask.isCancelled)
        }
    }

    func scheduleAppRefresh() {
        let request = BGAppRefreshTaskRequest(
            identifier: BackgroundTaskService.refreshTaskIdentifier
        )
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    // MARK: - App Lifecycle

    func applicationDidEnterBackground(_ application: UIApplication) {
        scheduleAppRefresh()
    }
}
