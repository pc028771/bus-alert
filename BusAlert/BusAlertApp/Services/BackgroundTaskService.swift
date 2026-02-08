import Foundation
import BackgroundTasks
import BusAlertKit

/// Manages background task scheduling for bus arrival monitoring.
final class BackgroundTaskService {
    static let refreshTaskIdentifier = "com.busalert.refresh"

    private let reminderMonitor: ReminderMonitor

    init(reminderMonitor: ReminderMonitor) {
        self.reminderMonitor = reminderMonitor
    }

    // MARK: - Registration

    /// Registers background tasks with the system.
    func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.refreshTaskIdentifier,
            using: nil
        ) { [weak self] task in
            guard let bgTask = task as? BGAppRefreshTask else { return }
            self?.handleAppRefresh(task: bgTask)
        }
    }

    // MARK: - Scheduling

    /// Schedules the next background refresh.
    func scheduleAppRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.refreshTaskIdentifier)
        // Earliest: 15 minutes from now (system may delay further)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)

        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            // Background task scheduling can fail silently in some conditions
        }
    }

    /// Cancels all pending background tasks.
    func cancelAllTasks() {
        BGTaskScheduler.shared.cancelAllTaskRequests()
    }

    // MARK: - Handling

    private func handleAppRefresh(task: BGAppRefreshTask) {
        // Schedule the next refresh
        scheduleAppRefresh()

        let refreshTask = Task { @MainActor in
            // Trigger a single check of active reminders
            self.reminderMonitor.startMonitoring()

            // Give it a reasonable window to complete
            try? await Task.sleep(nanoseconds: 25 * 1_000_000_000)

            self.reminderMonitor.stopMonitoring()
        }

        task.expirationHandler = {
            refreshTask.cancel()
        }

        Task {
            _ = await refreshTask.value
            task.setTaskCompleted(success: true)
        }
    }
}
