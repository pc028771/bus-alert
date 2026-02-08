import XCTest
import CoreLocation
@testable import BusAlertKit

final class DistanceCalculatorTests: XCTestCase {

    // MARK: - Distance Between Coordinates

    func testDistanceBetweenCoordinates() {
        let from = CLLocationCoordinate2D(latitude: 25.0340, longitude: 121.5645)
        let to = CLLocationCoordinate2D(latitude: 25.0350, longitude: 121.5650)

        let distance = DistanceCalculator.distance(from: from, to: to)
        XCTAssertGreaterThan(distance, 0)
        XCTAssertLessThan(distance, 500)
    }

    func testDistanceSameCoordinates() {
        let coord = CLLocationCoordinate2D(latitude: 25.0340, longitude: 121.5645)
        let distance = DistanceCalculator.distance(from: coord, to: coord)
        XCTAssertEqual(distance, 0, accuracy: 0.01)
    }

    // MARK: - Walking Time Estimation

    func testWalkingTimeEstimation() {
        // 1.2 m/s walking speed, 120m distance = 100 seconds
        let time = DistanceCalculator.estimatedWalkingTime(distanceMeters: 120)
        XCTAssertEqual(time, 100, accuracy: 1)
    }

    func testWalkingTimeZeroDistance() {
        let time = DistanceCalculator.estimatedWalkingTime(distanceMeters: 0)
        XCTAssertEqual(time, 0, accuracy: 0.01)
    }

    // MARK: - Formatted Distance

    func testFormattedDistanceMeters() {
        let formatted = DistanceCalculator.formattedDistance(meters: 500)
        XCTAssertEqual(formatted, "500 公尺")
    }

    func testFormattedDistanceKilometers() {
        let formatted = DistanceCalculator.formattedDistance(meters: 1500)
        XCTAssertEqual(formatted, "1.5 公里")
    }

    func testFormattedDistanceRounded() {
        let formatted = DistanceCalculator.formattedDistance(meters: 1234)
        XCTAssertEqual(formatted, "1.2 公里")
    }

    // MARK: - Formatted Time

    func testFormattedTimeSeconds() {
        let formatted = DistanceCalculator.formattedTime(seconds: 45)
        XCTAssertEqual(formatted, "45 秒")
    }

    func testFormattedTimeMinutes() {
        let formatted = DistanceCalculator.formattedTime(seconds: 180)
        XCTAssertEqual(formatted, "3 分鐘")
    }

    func testFormattedTimeMinutesAndSeconds() {
        let formatted = DistanceCalculator.formattedTime(seconds: 150)
        XCTAssertEqual(formatted, "2 分 30 秒")
    }
}
