import Foundation

/// Type of bus route.
public enum RouteType: String, Codable, Sendable {
    case cityBus = "CityBus"
    case interCityBus = "InterCityBus"
}
