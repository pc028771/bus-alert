import Foundation
import CoreLocation

/// Bus stop data from TDX API.
public struct Stop: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let stopName: String
    public let stopCode: String?
    public let latitude: Double
    public let longitude: Double
    public let city: City

    public var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    public init(
        id: String,
        stopName: String,
        stopCode: String? = nil,
        latitude: Double,
        longitude: Double,
        city: City
    ) {
        self.id = id
        self.stopName = stopName
        self.stopCode = stopCode
        self.latitude = latitude
        self.longitude = longitude
        self.city = city
    }
}
