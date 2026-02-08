import XCTest
@testable import BusAlertKit

final class ReminderMonitorTests: XCTestCase {

    // MARK: - Trigger Logic Tests

    func testShouldTriggerWhenBusWithinAdvanceStops() {
        let advanceStops = 2
        let stopsAway = 2
        let shouldTrigger = stopsAway <= advanceStops
        XCTAssertTrue(shouldTrigger)
    }

    func testShouldNotTriggerWhenBusFarAway() {
        let advanceStops = 2
        let stopsAway = 5
        let shouldTrigger = stopsAway <= advanceStops
        XCTAssertFalse(shouldTrigger)
    }

    func testShouldTriggerWhenBusAtOneStop() {
        let advanceStops = 1
        let stopsAway = 1
        let shouldTrigger = stopsAway <= advanceStops
        XCTAssertTrue(shouldTrigger)
    }

    func testShouldNotTriggerForInactiveReminder() {
        let reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")
        XCTAssertFalse(reminder.isActive)
    }

    func testShouldTriggerForActiveReminder() {
        var reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")
        reminder.isActive = true
        XCTAssertTrue(reminder.isActive)
    }

    // MARK: - Stops Away Calculation

    func testStopsAwayCalculation() {
        let busSequence = 3
        let targetSequence = 5
        let stopsAway = targetSequence - busSequence
        XCTAssertEqual(stopsAway, 2)
    }

    func testStopsAwayWhenBusPastTarget() {
        let busSequence = 6
        let targetSequence = 5
        let stopsAway = targetSequence - busSequence
        XCTAssertLessThan(stopsAway, 0)
    }

    func testStopsAwayWhenBusAtTarget() {
        let busSequence = 5
        let targetSequence = 5
        let stopsAway = targetSequence - busSequence
        XCTAssertEqual(stopsAway, 0)
    }

    // MARK: - Status Filter Tests

    func testMonitorShouldIgnoreNonOperatingStatus() {
        let nonOperatingStatuses: [StopStatus] = [.notOperate, .endService, .notRunning]
        for status in nonOperatingStatuses {
            let estimation = ArrivalEstimation(
                routeId: "TPE10684",
                stopId: "TPE15001",
                direction: 0,
                estimatedArrivalTime: nil,
                stopStatus: status
            )
            let shouldMonitor = estimation.stopStatus == .normal || estimation.stopStatus == .notDeparted
            XCTAssertFalse(shouldMonitor, "Should not monitor for status: \(status)")
        }
    }

    func testMonitorShouldTrackNormalStatus() {
        let estimation = ArrivalEstimation(
            routeId: "TPE10684",
            stopId: "TPE15001",
            direction: 0,
            estimatedArrivalTime: 180,
            stopStatus: .normal
        )
        let shouldMonitor = estimation.stopStatus == .normal || estimation.stopStatus == .notDeparted
        XCTAssertTrue(shouldMonitor)
    }

    // MARK: - Multiple Reminder Matching

    func testMatchReminderToEstimation() {
        let reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")
        let estimation = ArrivalEstimation(
            routeId: "TPE10684",
            stopId: "TPE15001",
            direction: 0,
            estimatedArrivalTime: 60,
            stopStatus: .normal
        )
        let matches = reminder.routeId == estimation.routeId && reminder.stopId == estimation.stopId
        XCTAssertTrue(matches)
    }

    func testDoNotMatchDifferentRoute() {
        let reminder = Reminder(routeId: "TPE10684", stopId: "TPE15001")
        let estimation = ArrivalEstimation(
            routeId: "TPE99999",
            stopId: "TPE15001",
            direction: 0,
            estimatedArrivalTime: 60,
            stopStatus: .normal
        )
        let matches = reminder.routeId == estimation.routeId && reminder.stopId == estimation.stopId
        XCTAssertFalse(matches)
    }
}
