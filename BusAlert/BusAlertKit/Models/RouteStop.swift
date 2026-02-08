import Foundation

/// Association between a route and a stop, including sequence information.
public struct RouteStop: Codable, Equatable, Sendable {
    public let routeId: String
    public let stopId: String
    public let direction: Int
    public let stopSequence: Int

    public init(routeId: String, stopId: String, direction: Int, stopSequence: Int) {
        self.routeId = routeId
        self.stopId = stopId
        self.direction = direction
        self.stopSequence = stopSequence
    }
}
