import Foundation

/// Bus route data from TDX API.
public struct Route: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let routeNumber: String
    public let routeName: String
    public let departureStop: String
    public let destinationStop: String
    public let city: City
    public let routeType: RouteType

    public init(
        id: String,
        routeNumber: String,
        routeName: String,
        departureStop: String,
        destinationStop: String,
        city: City,
        routeType: RouteType
    ) {
        self.id = id
        self.routeNumber = routeNumber
        self.routeName = routeName
        self.departureStop = departureStop
        self.destinationStop = destinationStop
        self.city = city
        self.routeType = routeType
    }
}
