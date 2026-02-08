import Foundation
import Combine

/// Synchronizes reminder data via iCloud NSUbiquitousKeyValueStore.
public final class iCloudSyncService: ObservableObject {
    private let store: NSUbiquitousKeyValueStore
    private static let remindersKey = "reminders"

    /// Published reminders for SwiftUI observation.
    @Published public private(set) var reminders: [Reminder] = []

    private var cancellables = Set<AnyCancellable>()

    public init(store: NSUbiquitousKeyValueStore = .default) {
        self.store = store
        loadReminders()
        observeExternalChanges()
    }

    // MARK: - Read

    /// Loads reminders from iCloud store.
    public func loadReminders() {
        store.synchronize()
        guard let data = store.data(forKey: Self.remindersKey) else {
            reminders = []
            return
        }
        let decoded = try? JSONDecoder().decode([Reminder].self, from: data)
        reminders = decoded ?? []
    }

    // MARK: - Write

    /// Saves reminders to iCloud store.
    public func saveReminders(_ reminders: [Reminder]) {
        self.reminders = reminders
        if let encoded = try? JSONEncoder().encode(reminders) {
            store.set(encoded, forKey: Self.remindersKey)
            store.synchronize()
        }
    }

    /// Adds a new reminder.
    public func addReminder(_ reminder: Reminder) {
        var current = reminders
        current.append(reminder)
        saveReminders(current)
    }

    /// Updates an existing reminder.
    public func updateReminder(_ reminder: Reminder) {
        var current = reminders
        if let index = current.firstIndex(where: { $0.id == reminder.id }) {
            var updated = reminder
            updated.updatedAt = Date()
            current[index] = updated
            saveReminders(current)
        }
    }

    /// Deletes a reminder by ID.
    public func deleteReminder(id: UUID) {
        var current = reminders
        current.removeAll { $0.id == id }
        saveReminders(current)
    }

    // MARK: - Private

    private func observeExternalChanges() {
        NotificationCenter.default.publisher(
            for: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: store
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] _ in
            self?.loadReminders()
        }
        .store(in: &cancellables)
    }
}
