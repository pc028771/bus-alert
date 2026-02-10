import Foundation

/// Bus route data from backend API.
public struct Route: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let routeNumber: String
    public let routeName: String
    public let departureStop: String
    public let destinationStop: String
    public let city: String

    public var cityEnum: City? {
        City(apiPath: city)
    }

    public init(
        id: String,
        routeNumber: String,
        routeName: String,
        departureStop: String,
        destinationStop: String,
        city: String
    ) {
        self.id = id
        self.routeNumber = routeNumber
        self.routeName = routeName
        self.departureStop = departureStop
        self.destinationStop = destinationStop
        self.city = city
    }
}
