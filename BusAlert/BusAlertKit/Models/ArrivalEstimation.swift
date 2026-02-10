import Foundation

/// Real-time bus arrival estimation from backend API.
public struct ArrivalEstimation: Codable, Equatable, Sendable {
    public let routeId: String
    public let stopId: String
    public let direction: Int
    public let estimatedSeconds: Int?
    public let stopStatus: Int
    public let currentStop: String?
    public let plateNumber: String?
    public let stopSequence: Int?
    public let updatedAt: String

    /// Computed estimated arrival date based on current time + seconds.
    public var estimatedArrivalDate: Date? {
        guard let seconds = estimatedSeconds else { return nil }
        return Date().addingTimeInterval(TimeInterval(seconds))
    }

    /// StopStatus as the typed enum.
    public var stopStatusEnum: StopStatus {
        StopStatus(rawValue: stopStatus) ?? .normal
    }

    public init(
        routeId: String,
        stopId: String,
        direction: Int,
        estimatedSeconds: Int?,
        stopStatus: Int,
        currentStop: String? = nil,
        plateNumber: String? = nil,
        stopSequence: Int? = nil,
        updatedAt: String = ""
    ) {
        self.routeId = routeId
        self.stopId = stopId
        self.direction = direction
        self.estimatedSeconds = estimatedSeconds
        self.stopStatus = stopStatus
        self.currentStop = currentStop
        self.plateNumber = plateNumber
        self.stopSequence = stopSequence
        self.updatedAt = updatedAt
    }
}
