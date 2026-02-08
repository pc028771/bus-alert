import Foundation
import Combine
import BusAlertKit

/// Monitors active reminders and triggers alerts when buses approach target stops.
@MainActor
final class ReminderMonitor: ObservableObject {
    private let tdxService: TDXService
    private let notificationService: NotificationService
    private let speechService: SpeechService
    private let syncService: iCloudSyncService
    private let cacheService: CacheService

    @Published private(set) var isMonitoring = false
    @Published private(set) var lastError: Error?

    private var monitoringTask: Task<Void, Never>?
    private var notifiedReminders = Set<UUID>()

    // Polling interval: 30 seconds
    private static let pollingInterval: TimeInterval = 30

    init(
        tdxService: TDXService,
        notificationService: NotificationService,
        speechService: SpeechService,
        syncService: iCloudSyncService,
        cacheService: CacheService
    ) {
        self.tdxService = tdxService
        self.notificationService = notificationService
        self.speechService = speechService
        self.syncService = syncService
        self.cacheService = cacheService
    }

    // MARK: - Monitoring Control

    /// Starts monitoring all active reminders.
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

    /// Stops monitoring.
    func stopMonitoring() {
        isMonitoring = false
        monitoringTask?.cancel()
        monitoringTask = nil
    }

    /// Resets notification state for a specific reminder.
    func resetNotification(for reminderId: UUID) {
        notifiedReminders.remove(reminderId)
    }

    // MARK: - Core Logic

    private func checkActiveReminders() async {
        let activeReminders = syncService.reminders.filter { $0.isActive }
        guard !activeReminders.isEmpty else { return }

        // Group reminders by route for efficient API calls
        let routeGroups = Dictionary(grouping: activeReminders) { $0.routeId }

        for (_, reminders) in routeGroups {
            guard let firstReminder = reminders.first,
                  let routeName = firstReminder.routeName else { continue }

            // Determine city from cached route data
            let city = await findCity(for: firstReminder.routeId)
            guard let city else { continue }

            do {
                let arrivals = try await tdxService.fetchEstimatedArrivals(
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
        // Find matching arrival estimations for this reminder's stop
        let matchingArrivals = arrivals.filter { arrival in
            arrival.stopId == reminder.stopId
                && (arrival.stopStatus == .normal || arrival.stopStatus == .notDeparted)
        }

        // Get route stops to calculate stops away
        let routeStops = await cacheService.getCachedRouteStops(for: reminder.routeId) ?? []

        for arrival in matchingArrivals {
            guard let stopsAway = calculateStopsAway(
                arrival: arrival,
                targetStopId: reminder.stopId,
                routeStops: routeStops
            ) else { continue }

            if stopsAway <= reminder.advanceStops && stopsAway >= 0 {
                await triggerAlert(reminder: reminder, stopsAway: stopsAway)
                notifiedReminders.insert(reminder.id)
                break
            }
        }
    }

    private func calculateStopsAway(
        arrival: ArrivalEstimation,
        targetStopId: String,
        routeStops: [RouteStop]
    ) -> Int? {
        let directionStops = routeStops.filter { $0.direction == arrival.direction }
        guard let targetStop = directionStops.first(where: { $0.stopId == targetStopId }),
              let currentStop = directionStops.first(where: { $0.stopId == arrival.stopId })
        else { return nil }

        return targetStop.stopSequence - currentStop.stopSequence
    }

    private func triggerAlert(reminder: Reminder, stopsAway: Int) async {
        let routeName = reminder.routeName ?? reminder.routeId
        let stopName = reminder.stopName ?? reminder.stopId

        // Notification
        if reminder.notificationPreferences.notification {
            notificationService.scheduleArrivalNotification(
                reminder: reminder,
                routeName: routeName,
                stopName: stopName,
                arrivalSeconds: 0
            )
        }

        // Speech
        if reminder.notificationPreferences.speech {
            speechService.announceArrival(routeName: routeName, stopName: stopName)
        }
    }

    // MARK: - Helpers

    private func findCity(for routeId: String) async -> City? {
        for city in City.allCases {
            if let routes = await cacheService.getCachedRoutes(for: city),
               routes.contains(where: { $0.id == routeId }) {
                return city
            }
        }
        return nil
    }
}
