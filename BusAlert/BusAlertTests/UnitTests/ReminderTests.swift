import XCTest
@testable import BusAlertKit

final class ReminderTests: XCTestCase {

    // MARK: - Reminder Initialization

    func testReminderDefaultInit() {
        let reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")

        XCTAssertEqual(reminder.routeId, "TPE10684")
        XCTAssertEqual(reminder.stopId, "TPE15001")
        XCTAssertEqual(reminder.advanceStops, 2)
        XCTAssertTrue(reminder.notificationPreferences.vibration)
        XCTAssertTrue(reminder.notificationPreferences.notification)
        XCTAssertFalse(reminder.notificationPreferences.speech)
        XCTAssertFalse(reminder.isFavorite)
        XCTAssertFalse(reminder.isActive)
        XCTAssertNil(reminder.routeName)
        XCTAssertNil(reminder.stopName)
    }

    func testReminderCustomInit() {
        let prefs = NotificationPreferences(vibration: false, notification: true, speech: true)
        let reminder = Reminder(
            routeId: "TPE10684",
            stopId: "TPE15001",
            advanceStops: 1,
            notificationPreferences: prefs,
            isFavorite: true,
            routeName: "307",
            stopName: "捷運市政府站"
        )

        XCTAssertEqual(reminder.advanceStops, 1)
        XCTAssertFalse(reminder.notificationPreferences.vibration)
        XCTAssertTrue(reminder.notificationPreferences.speech)
        XCTAssertTrue(reminder.isFavorite)
        XCTAssertEqual(reminder.routeName, "307")
        XCTAssertEqual(reminder.stopName, "捷運市政府站")
    }

    // MARK: - Advance Stops Clamping

    func testAdvanceStopsClampedToMin() {
        let reminder = Reminder(routeId: "R1", stopId: "S1", advanceStops: 0)
        XCTAssertEqual(reminder.advanceStops, 1)
    }

    func testAdvanceStopsClampedToMax() {
        let reminder = Reminder(routeId: "R1", stopId: "S1", advanceStops: 5)
        XCTAssertEqual(reminder.advanceStops, 2)
    }

    func testAdvanceStopsValidValues() {
        let reminder1 = Reminder(routeId: "R1", stopId: "S1", advanceStops: 1)
        XCTAssertEqual(reminder1.advanceStops, 1)

        let reminder2 = Reminder(routeId: "R1", stopId: "S1", advanceStops: 2)
        XCTAssertEqual(reminder2.advanceStops, 2)
    }

    // MARK: - Validation

    func testValidReminder() {
        let reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")
        XCTAssertTrue(reminder.isValid)
    }

    func testInvalidReminderEmptyRouteId() {
        let reminder = Reminder(routeId: "", stopId: "TPE15001")
        XCTAssertFalse(reminder.isValid)
    }

    func testInvalidReminderEmptyStopId() {
        let reminder = Reminder(routeId: "TPE10684", stopId: "")
        XCTAssertFalse(reminder.isValid)
    }

    func testInvalidReminderNoNotification() {
        let prefs = NotificationPreferences(vibration: false, notification: false, speech: false)
        let reminder = Reminder(
            routeId: "TPE10684",
            stopId: "TPE15001",
            notificationPreferences: prefs
        )
        XCTAssertFalse(reminder.isValid)
    }

    // MARK: - Codable

    func testReminderEncodeDecode() throws {
        let original = Reminder(
            routeId: "TPE10684",
            stopId: "TPE15001",
            advanceStops: 1,
            isFavorite: true,
            routeName: "307",
            stopName: "捷運市政府站"
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Reminder.self, from: data)

        XCTAssertEqual(decoded.id, original.id)
        XCTAssertEqual(decoded.routeId, original.routeId)
        XCTAssertEqual(decoded.stopId, original.stopId)
        XCTAssertEqual(decoded.advanceStops, original.advanceStops)
        XCTAssertEqual(decoded.isFavorite, original.isFavorite)
        XCTAssertEqual(decoded.routeName, original.routeName)
        XCTAssertEqual(decoded.stopName, original.stopName)
    }

    // MARK: - NotificationPreferences

    func testNotificationPreferencesDefaults() {
        let prefs = NotificationPreferences()
        XCTAssertTrue(prefs.vibration)
        XCTAssertTrue(prefs.notification)
        XCTAssertFalse(prefs.speech)
        XCTAssertTrue(prefs.isValid)
    }

    func testNotificationPreferencesAllDisabled() {
        let prefs = NotificationPreferences(vibration: false, notification: false, speech: false)
        XCTAssertFalse(prefs.isValid)
    }

    func testNotificationPreferencesOnlyOneEnabled() {
        let speechOnly = NotificationPreferences(vibration: false, notification: false, speech: true)
        XCTAssertTrue(speechOnly.isValid)
    }

    // MARK: - Model Tests

    func testStopStatusDisplayNames() {
        XCTAssertEqual(StopStatus.normal.displayName, "正常")
        XCTAssertEqual(StopStatus.notDeparted.displayName, "尚未發車")
        XCTAssertEqual(StopStatus.notOperate.displayName, "交管不停靠")
        XCTAssertEqual(StopStatus.endService.displayName, "末班車已過")
        XCTAssertEqual(StopStatus.notRunning.displayName, "今日未營運")
    }

    func testCityDisplayNames() {
        XCTAssertEqual(City.taipei.displayName, "台北市")
        XCTAssertEqual(City.newTaipei.displayName, "新北市")
        XCTAssertEqual(City.taoyuan.displayName, "桃園市")
        XCTAssertEqual(City.interCity.displayName, "公路客運")
    }

    func testCityApiPath() {
        XCTAssertEqual(City.taipei.apiPath, "Taipei")
        XCTAssertEqual(City.interCity.apiPath, "InterCity")
    }

    // MARK: - ArrivalEstimation

    func testArrivalEstimationDate() {
        let estimation = ArrivalEstimation(
            routeId: "TPE10684",
            stopId: "TPE15001",
            direction: 0,
            estimatedArrivalTime: 180,
            stopStatus: .normal
        )
        XCTAssertNotNil(estimation.estimatedArrivalDate)
    }

    func testArrivalEstimationNilTime() {
        let estimation = ArrivalEstimation(
            routeId: "TPE10684",
            stopId: "TPE15001",
            direction: 0,
            estimatedArrivalTime: nil,
            stopStatus: .notDeparted
        )
        XCTAssertNil(estimation.estimatedArrivalDate)
    }

    // MARK: - RouteStop

    func testRouteStopInit() {
        let routeStop = RouteStop(routeId: "TPE10684", stopId: "TPE15001", direction: 0, stopSequence: 1)
        XCTAssertEqual(routeStop.routeId, "TPE10684")
        XCTAssertEqual(routeStop.stopSequence, 1)
    }
}
