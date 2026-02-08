import XCTest
import CoreLocation
@testable import BusAlertKit

final class LocationServiceTests: XCTestCase {

    // MARK: - Distance Calculation

    func testDistanceBetweenKnownLocations() {
        // Taipei 101 to Taipei Main Station (~3.5 km)
        let taipei101 = CLLocation(latitude: 25.0340, longitude: 121.5645)
        let mainStation = CLLocation(latitude: 25.0478, longitude: 121.5170)

        let distance = taipei101.distance(from: mainStation)

        // Should be approximately 3500-5500m
        XCTAssertGreaterThan(distance, 3000)
        XCTAssertLessThan(distance, 6000)
    }

    func testDistanceBetweenSameLocation() {
        let location = CLLocation(latitude: 25.0340, longitude: 121.5645)
        let distance = location.distance(from: location)
        XCTAssertEqual(distance, 0, accuracy: 0.01)
    }

    func testDistanceToStopCoordinate() {
        let userLocation = CLLocation(latitude: 25.0340, longitude: 121.5645)
        let stopCoordinate = CLLocationCoordinate2D(latitude: 25.0350, longitude: 121.5650)
        let stopLocation = CLLocation(latitude: stopCoordinate.latitude, longitude: stopCoordinate.longitude)

        let distance = userLocation.distance(from: stopLocation)
        XCTAssertGreaterThan(distance, 0)
        XCTAssertLessThan(distance, 500) // Should be < 500m for nearby coordinates
    }

    // MARK: - Authorization Status

    func testAuthorizationStatusValues() {
        // Test that CLAuthorizationStatus has expected values
        XCTAssertNotEqual(CLAuthorizationStatus.notDetermined.rawValue,
                          CLAuthorizationStatus.denied.rawValue)
    }

    // MARK: - Stop Coordinate

    func testStopCoordinateCreation() {
        let stop = Stop(
            id: "TPE15001",
            stopName: "捷運市政府站",
            latitude: 25.040857,
            longitude: 121.567904,
            city: .taipei
        )

        XCTAssertEqual(stop.coordinate.latitude, 25.040857, accuracy: 0.0001)
        XCTAssertEqual(stop.coordinate.longitude, 121.567904, accuracy: 0.0001)
    }
}
