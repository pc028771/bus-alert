import Foundation
import Combine
import BusAlertKit

/// Monitors active reminders and triggers alerts when buses approach target stops.
@MainActor
final class ReminderMonitor: ObservableObject {
    private let apiService: BackendAPIService
    private let notificationService: NotificationService
    private let speechService: SpeechService
    private let syncService: iCloudSyncService
    private let cacheService: CacheService

    @Published private(set) var isMonitoring = false
    @Published private(set) var lastError: Error?

    private var monitoringTask: Task<Void, Never>?
    private var notifiedReminders = Set<UUID>()

    private static let pollingInterval: TimeInterval = 30

    init(
        apiService: BackendAPIService,
        notificationService: NotificationService,
        speechService: SpeechService,
        syncService: iCloudSyncService,
        cacheService: CacheService
    ) {
        self.apiService = apiService
        self.notificationService = notificationService
        self.speechService = speechService
        self.syncService = syncService
        self.cacheService = cacheService
    }

    // MARK: - Monitoring Control

    func startMonitoring() {
        guard !isMonitoring else { return }
        isMonitoring = true
        notifiedReminders.removeAll()

        monitoringTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled && self.isMonitoring {
                await self.checkActiveReminders()
                try? await Task.sleep(nanoseconds: UInt64(Self.pollingInterval * 1_000_000_000))
            }
        }
    }

    func stopMonitoring() {
        isMonitoring = false
        monitoringTask?.cancel()
        monitoringTask = nil
    }

    func resetNotification(for reminderId: UUID) {
        notifiedReminders.remove(reminderId)
    }

    // MARK: - Core Logic

    private func checkActiveReminders() async {
        let activeReminders = syncService.reminders.filter { $0.isActive }
        guard !activeReminders.isEmpty else { return }

        let routeGroups = Dictionary(grouping: activeReminders) { $0.routeId }

        for (_, reminders) in routeGroups {
            guard let firstReminder = reminders.first,
                  let routeName = firstReminder.routeName else { continue }

            let city = findCity(for: firstReminder.routeId)
            guard let city else { continue }

            do {
                let arrivals = try await apiService.getArrivals(
                    city: city,
                    routeName: routeName
                )

                for reminder in reminders {
                    guard !notifiedReminders.contains(reminder.id) else { continue }
                    await processReminder(reminder, arrivals: arrivals)
                }
            } catch {
                lastError = error
            }
        }
    }

    private func processReminder(
        _ reminder: Reminder,
        arrivals: [ArrivalEstimation]
    ) async {
        let matchingArrivals = arrivals.filter { arrival in
            arrival.stopId == reminder.stopId && arrival.stopStatus == 0
        }

        for arrival in matchingArrivals {
            if let stopSeq = arrival.stopSequence, stopSeq <= reminder.advanceStops && stopSeq >= 0 {
                await triggerAlert(reminder: reminder, stopsAway: stopSeq)
                notifiedReminders.insert(reminder.id)
                break
            }
        }
    }

    private func triggerAlert(reminder: Reminder, stopsAway: Int) async {
        let routeName = reminder.routeName ?? reminder.routeId
        let stopName = reminder.stopName ?? reminder.stopId

        if reminder.notificationPreferences.notification {
            notificationService.scheduleArrivalNotification(
                reminder: reminder,
                routeName: routeName,
                stopName: stopName,
                arrivalSeconds: 0
            )
        }

        if reminder.notificationPreferences.speech {
            speechService.announceArrival(routeName: routeName, stopName: stopName)
        }
    }

    // MARK: - Helpers

    private func findCity(for routeId: String) -> City? {
        let prefix = String(routeId.prefix(3))
        switch prefix {
        case "TPE": return .taipei
        case "NWT": return .newTaipei
        case "TAO": return .taoyuan
        default: return .interCity
        }
    }
}
