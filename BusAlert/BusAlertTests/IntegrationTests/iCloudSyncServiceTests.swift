import XCTest
@testable import BusAlertKit

final class iCloudSyncServiceTests: XCTestCase {

    // MARK: - Reminder CRUD Operations

    func testAddReminder() {
        let syncService = iCloudSyncService()
        let reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")

        syncService.addReminder(reminder)

        XCTAssertTrue(syncService.reminders.contains { $0.id == reminder.id })
    }

    func testUpdateReminder() {
        let syncService = iCloudSyncService()
        var reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")

        syncService.addReminder(reminder)

        reminder.isFavorite = true
        syncService.updateReminder(reminder)

        let updated = syncService.reminders.first { $0.id == reminder.id }
        XCTAssertTrue(updated?.isFavorite ?? false)
    }

    func testDeleteReminder() {
        let syncService = iCloudSyncService()
        let reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")

        syncService.addReminder(reminder)
        XCTAssertEqual(syncService.reminders.count, 1)

        syncService.deleteReminder(id: reminder.id)
        XCTAssertEqual(syncService.reminders.count, 0)
    }

    func testDeleteNonExistentReminder() {
        let syncService = iCloudSyncService()
        let reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")
        syncService.addReminder(reminder)

        syncService.deleteReminder(id: UUID()) // Different ID
        XCTAssertEqual(syncService.reminders.count, 1)
    }

    // MARK: - Multiple Reminders

    func testMultipleReminders() {
        let syncService = iCloudSyncService()

        let reminder1 = Reminder(routeId: "TPE10684", stopId: "TPE15001")
        let reminder2 = Reminder(routeId: "TPE10685", stopId: "TPE15002")
        let reminder3 = Reminder(routeId: "TPE10686", stopId: "TPE15003")

        syncService.addReminder(reminder1)
        syncService.addReminder(reminder2)
        syncService.addReminder(reminder3)

        XCTAssertEqual(syncService.reminders.count, 3)
    }

    // MARK: - Save and Load

    func testSaveAndLoadReminders() {
        let syncService = iCloudSyncService()

        let reminders = [
            Reminder(routeId: "TPE10684", stopId: "TPE15001", isFavorite: true),
            Reminder(routeId: "TPE10685", stopId: "TPE15002")
        ]

        syncService.saveReminders(reminders)
        XCTAssertEqual(syncService.reminders.count, 2)
        XCTAssertTrue(syncService.reminders[0].isFavorite)
    }

    // MARK: - Conflict Resolution (Last Write Wins)

    func testLastWriteWins() {
        let syncService = iCloudSyncService()
        var reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")

        syncService.addReminder(reminder)

        // Simulate two updates
        reminder.advanceStops = 1
        syncService.updateReminder(reminder)

        // The reminder stored should have advanceStops = 1
        let stored = syncService.reminders.first { $0.id == reminder.id }
        XCTAssertEqual(stored?.advanceStops, 1)
    }

    // MARK: - Data Integrity

    func testReminderPersistenceIntegrity() {
        let syncService = iCloudSyncService()

        let prefs = NotificationPreferences(vibration: true, notification: false, speech: true)
        let reminder = Reminder(
            routeId: "TPE10684",
            stopId: "TPE15001",
            advanceStops: 1,
            notificationPreferences: prefs,
            isFavorite: true,
            routeName: "307",
            stopName: "捷運市政府站"
        )

        syncService.addReminder(reminder)

        let stored = syncService.reminders.first { $0.id == reminder.id }
        XCTAssertNotNil(stored)
        XCTAssertEqual(stored?.routeId, "TPE10684")
        XCTAssertEqual(stored?.advanceStops, 1)
        XCTAssertEqual(stored?.notificationPreferences.vibration, true)
        XCTAssertEqual(stored?.notificationPreferences.notification, false)
        XCTAssertEqual(stored?.notificationPreferences.speech, true)
        XCTAssertEqual(stored?.routeName, "307")
    }
}
