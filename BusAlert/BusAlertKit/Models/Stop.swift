import Foundation
import CoreLocation

/// Bus stop data from backend API.
public struct Stop: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let stopName: String
    public let latitude: Double
    public let longitude: Double
    public let stopSequence: Int
    public let direction: Int

    public var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    public init(
        id: String,
        stopName: String,
        latitude: Double,
        longitude: Double,
        stopSequence: Int = 0,
        direction: Int = 0
    ) {
        self.id = id
        self.stopName = stopName
        self.latitude = latitude
        self.longitude = longitude
        self.stopSequence = stopSequence
        self.direction = direction
    }
}
