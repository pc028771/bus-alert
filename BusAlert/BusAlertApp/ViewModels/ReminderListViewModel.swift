import Foundation
import Combine
import BusAlertKit

/// ViewModel for the reminder list and management.
@MainActor
final class ReminderListViewModel: ObservableObject {
    private let syncService: iCloudSyncService
    private let reminderMonitor: ReminderMonitor
    private let notificationService: NotificationService

    @Published private(set) var reminders: [Reminder] = []
    @Published private(set) var activeReminders: [Reminder] = []
    @Published private(set) var inactiveReminders: [Reminder] = []

    private var cancellables = Set<AnyCancellable>()

    init(
        syncService: iCloudSyncService,
        reminderMonitor: ReminderMonitor,
        notificationService: NotificationService
    ) {
        self.syncService = syncService
        self.reminderMonitor = reminderMonitor
        self.notificationService = notificationService

        observeReminders()
    }

    // MARK: - Observation

    private func observeReminders() {
        syncService.$reminders
            .receive(on: DispatchQueue.main)
            .sink { [weak self] reminders in
                self?.reminders = reminders
                self?.activeReminders = reminders.filter { $0.isActive }
                self?.inactiveReminders = reminders.filter { !$0.isActive }
            }
            .store(in: &cancellables)
    }

    // MARK: - Actions

    /// Creates a new reminder.
    func createReminder(
        routeId: String,
        stopId: String,
        advanceStops: Int,
        notificationPreferences: NotificationPreferences,
        routeName: String?,
        stopName: String?
    ) {
        let reminder = Reminder(
            routeId: routeId,
            stopId: stopId,
            advanceStops: advanceStops,
            notificationPreferences: notificationPreferences,
            routeName: routeName,
            stopName: stopName
        )
        syncService.addReminder(reminder)
    }

    /// Toggles a reminder's active state.
    func toggleReminder(_ reminder: Reminder) {
        var updated = reminder
        updated.isActive.toggle()
        updated.updatedAt = Date()
        syncService.updateReminder(updated)

        if updated.isActive {
            reminderMonitor.resetNotification(for: updated.id)
            startMonitoringIfNeeded()
        } else {
            notificationService.cancelNotification(for: updated.id)
            stopMonitoringIfNoActive()
        }
    }

    /// Deletes a reminder.
    func deleteReminder(_ reminder: Reminder) {
        notificationService.cancelNotification(for: reminder.id)
        syncService.deleteReminder(id: reminder.id)
        stopMonitoringIfNoActive()
    }

    /// Deletes reminders at specified offsets (for SwiftUI list).
    func deleteReminders(at offsets: IndexSet) {
        for index in offsets {
            let reminder = reminders[index]
            deleteReminder(reminder)
        }
    }

    /// Toggles favorite status.
    func toggleFavorite(_ reminder: Reminder) {
        var updated = reminder
        updated.isFavorite.toggle()
        updated.updatedAt = Date()
        syncService.updateReminder(updated)
    }

    // MARK: - Monitoring

    private func startMonitoringIfNeeded() {
        if !reminderMonitor.isMonitoring {
            reminderMonitor.startMonitoring()
        }
    }

    private func stopMonitoringIfNoActive() {
        if activeReminders.isEmpty {
            reminderMonitor.stopMonitoring()
        }
    }
}
