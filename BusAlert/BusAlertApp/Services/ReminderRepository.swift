import Foundation
import Combine
import BusAlertKit

/// Repository layer that combines local storage and iCloud sync for reminders.
@MainActor
final class ReminderRepository: ObservableObject {
    private let syncService: iCloudSyncService
    private let cacheService: CacheService

    @Published private(set) var reminders: [Reminder] = []
    @Published private(set) var favoriteReminders: [Reminder] = []

    private var cancellables = Set<AnyCancellable>()

    init(syncService: iCloudSyncService, cacheService: CacheService) {
        self.syncService = syncService
        self.cacheService = cacheService
        observeChanges()
    }

    // MARK: - Observation

    private func observeChanges() {
        syncService.$reminders
            .receive(on: DispatchQueue.main)
            .sink { [weak self] reminders in
                self?.reminders = reminders
                self?.favoriteReminders = reminders.filter { $0.isFavorite }
            }
            .store(in: &cancellables)
    }

    // MARK: - CRUD

    func add(_ reminder: Reminder) {
        syncService.addReminder(reminder)
    }

    func update(_ reminder: Reminder) {
        syncService.updateReminder(reminder)
    }

    func delete(id: UUID) {
        syncService.deleteReminder(id: id)
    }

    // MARK: - Batch Operations

    func activateFavorite(_ reminder: Reminder) {
        var updated = reminder
        updated.isActive = true
        updated.updatedAt = Date()
        syncService.updateReminder(updated)
    }

    func deactivateAll() {
        var allReminders = syncService.reminders
        for index in allReminders.indices {
            allReminders[index].isActive = false
            allReminders[index].updatedAt = Date()
        }
        syncService.saveReminders(allReminders)
    }

    // MARK: - Enrichment

    /// Enriches reminders with route and stop names from cache.
    func enrichReminders() async {
        var enriched = syncService.reminders

        for index in enriched.indices {
            let reminder = enriched[index]

            // Look up route name
            if reminder.routeName == nil {
                for city in City.allCases {
                    if let routes = await cacheService.getCachedRoutes(for: city),
                       let route = routes.first(where: { $0.id == reminder.routeId }) {
                        enriched[index].routeName = route.routeNumber
                        break
                    }
                }
            }

            // Look up stop name
            if reminder.stopName == nil {
                if let stops = await cacheService.getCachedStops(for: reminder.routeId),
                   let stop = stops.first(where: { $0.id == reminder.stopId }) {
                    enriched[index].stopName = stop.stopName
                }
            }
        }

        syncService.saveReminders(enriched)
    }
}
