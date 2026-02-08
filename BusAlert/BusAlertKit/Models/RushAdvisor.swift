import Foundation

/// Calculates rush advice based on distance and bus arrival time.
public struct RushAdvisor {
    // Walking speed parameters (m/s)
    public static let walkingSpeed: Double = 1.2       // 4.3 km/h
    public static let fastWalkingSpeed: Double = 1.7   // 6.1 km/h
    public static let runningSpeed: Double = 2.5       // 9.0 km/h

    public enum Advice: Equatable, Sendable {
        case relaxed
        case normal
        case hurry
        case run
        case unlikely

        /// Display text in Traditional Chinese.
        public var displayText: String {
            switch self {
            case .relaxed: return "可慢走"
            case .normal: return "正常步行"
            case .hurry: return "需快走"
            case .run: return "需跑步"
            case .unlikely: return "可能趕不上"
            }
        }

        /// Color name for display.
        public var colorName: String {
            switch self {
            case .relaxed, .normal: return "green"
            case .hurry: return "orange"
            case .run: return "red"
            case .unlikely: return "gray"
            }
        }
    }

    /// Calculates rush advice.
    /// - Parameters:
    ///   - distanceToStop: Distance to the bus stop in meters.
    ///   - busArrivalTime: Estimated bus arrival time in seconds.
    /// - Returns: The calculated advice.
    public static func calculate(
        distanceToStop: Double,
        busArrivalTime: TimeInterval
    ) -> Advice {
        guard busArrivalTime > 0 else { return .unlikely }

        let requiredSpeed = distanceToStop / busArrivalTime

        switch requiredSpeed {
        case ..<walkingSpeed:
            return .relaxed
        case walkingSpeed..<fastWalkingSpeed:
            return .normal
        case fastWalkingSpeed..<runningSpeed:
            return .hurry
        case runningSpeed..<(runningSpeed * 1.3):
            return .run
        default:
            return .unlikely
        }
    }
}
