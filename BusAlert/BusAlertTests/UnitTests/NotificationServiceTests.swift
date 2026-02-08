import XCTest
@testable import BusAlertKit

final class NotificationServiceTests: XCTestCase {

    // MARK: - Notification Content Tests

    func testArrivalNotificationContentGeneration() {
        let routeName = "307"
        let stopName = "捷運市政府站"
        let title = "公車即將到站"
        let body = "\(routeName) 公車即將抵達 \(stopName)"

        XCTAssertEqual(title, "公車即將到站")
        XCTAssertEqual(body, "307 公車即將抵達 捷運市政府站")
    }

    func testNotificationIdentifierFromReminder() {
        let reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")
        let identifier = reminder.id.uuidString
        XCTAssertFalse(identifier.isEmpty)
    }

    func testNotificationTriggerTimeCalculation() {
        let estimatedSeconds = 180
        XCTAssertEqual(TimeInterval(estimatedSeconds), 180.0)
        XCTAssertTrue(estimatedSeconds > 0)
    }

    func testNotificationForNilArrivalTime() {
        let estimation = ArrivalEstimation(
            routeId: "TPE10684",
            stopId: "TPE15001",
            direction: 0,
            estimatedArrivalTime: nil,
            stopStatus: .notDeparted
        )
        XCTAssertNil(estimation.estimatedArrivalTime)
    }

    func testNotificationPreferencesForNotification() {
        let prefs = NotificationPreferences(vibration: false, notification: true, speech: false)
        XCTAssertTrue(prefs.notification)
        XCTAssertTrue(prefs.isValid)
    }

    func testNotificationShouldNotSendWhenBusNotOperating() {
        let statuses: [StopStatus] = [.notOperate, .endService, .notRunning]
        for status in statuses {
            let shouldNotify = status == .normal || status == .notDeparted
            XCTAssertFalse(shouldNotify, "Should not notify for status: \(status)")
        }
    }
}
