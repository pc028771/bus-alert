import Foundation

/// Real-time bus arrival estimation from TDX API.
public struct ArrivalEstimation: Codable, Equatable, Sendable {
    public let routeId: String
    public let stopId: String
    public let direction: Int
    public let estimatedArrivalTime: Int?
    public let stopStatus: StopStatus
    public let currentStop: String?
    public let plateNumber: String?
    public let updatedAt: Date
    public var stopsAway: Int?

    /// Computed estimated arrival date based on current time + seconds.
    public var estimatedArrivalDate: Date? {
        guard let seconds = estimatedArrivalTime else { return nil }
        return Date().addingTimeInterval(TimeInterval(seconds))
    }

    public init(
        routeId: String,
        stopId: String,
        direction: Int,
        estimatedArrivalTime: Int?,
        stopStatus: StopStatus,
        currentStop: String? = nil,
        plateNumber: String? = nil,
        updatedAt: Date = Date(),
        stopsAway: Int? = nil
    ) {
        self.routeId = routeId
        self.stopId = stopId
        self.direction = direction
        self.estimatedArrivalTime = estimatedArrivalTime
        self.stopStatus = stopStatus
        self.currentStop = currentStop
        self.plateNumber = plateNumber
        self.updatedAt = updatedAt
        self.stopsAway = stopsAway
    }
}
