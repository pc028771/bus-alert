import Foundation

/// User-created bus arrival reminder.
public struct Reminder: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var routeId: String
    public var stopId: String
    public var advanceStops: Int
    public var notificationPreferences: NotificationPreferences
    public var isFavorite: Bool
    public var isActive: Bool
    public let createdAt: Date
    public var updatedAt: Date

    // Derived display properties (populated from Route/Stop lookups)
    public var routeName: String?
    public var stopName: String?

    public init(
        id: UUID = UUID(),
        routeId: String,
        stopId: String,
        advanceStops: Int = 2,
        notificationPreferences: NotificationPreferences = NotificationPreferences(),
        isFavorite: Bool = false,
        isActive: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        routeName: String? = nil,
        stopName: String? = nil
    ) {
        self.id = id
        self.routeId = routeId
        self.stopId = stopId
        self.advanceStops = min(max(advanceStops, 1), 2)
        self.notificationPreferences = notificationPreferences
        self.isFavorite = isFavorite
        self.isActive = isActive
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.routeName = routeName
        self.stopName = stopName
    }

    /// Validates this reminder's configuration.
    public var isValid: Bool {
        !routeId.isEmpty
            && !stopId.isEmpty
            && (advanceStops == 1 || advanceStops == 2)
            && notificationPreferences.isValid
    }
}
