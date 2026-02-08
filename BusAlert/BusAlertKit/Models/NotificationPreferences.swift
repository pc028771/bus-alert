import Foundation

/// User preferences for how arrival alerts are delivered.
public struct NotificationPreferences: Codable, Equatable, Sendable {
    public var vibration: Bool
    public var notification: Bool
    public var speech: Bool

    /// At least one notification method must be enabled.
    public var isValid: Bool {
        vibration || notification || speech
    }

    public init(vibration: Bool = true, notification: Bool = true, speech: Bool = false) {
        self.vibration = vibration
        self.notification = notification
        self.speech = speech
    }
}
