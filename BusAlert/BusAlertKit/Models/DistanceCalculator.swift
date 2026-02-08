import Foundation
import CoreLocation

/// Utility for distance and time calculations.
public struct DistanceCalculator {

    /// Average walking speed in m/s.
    private static let averageWalkingSpeed: Double = 1.2

    /// Calculates the distance between two coordinates in meters.
    public static func distance(
        from: CLLocationCoordinate2D,
        to: CLLocationCoordinate2D
    ) -> Double {
        let fromLocation = CLLocation(latitude: from.latitude, longitude: from.longitude)
        let toLocation = CLLocation(latitude: to.latitude, longitude: to.longitude)
        return fromLocation.distance(from: toLocation)
    }

    /// Estimates walking time in seconds for a given distance.
    public static func estimatedWalkingTime(distanceMeters: Double) -> TimeInterval {
        guard distanceMeters > 0 else { return 0 }
        return distanceMeters / averageWalkingSpeed
    }

    /// Formats a distance in meters to a human-readable string.
    public static func formattedDistance(meters: Double) -> String {
        if meters >= 1000 {
            let km = (meters / 100).rounded() / 10
            return "\(km) 公里"
        } else {
            return "\(Int(meters)) 公尺"
        }
    }

    /// Formats seconds to a human-readable time string.
    public static func formattedTime(seconds: TimeInterval) -> String {
        let totalSeconds = Int(seconds)
        let minutes = totalSeconds / 60
        let remainingSeconds = totalSeconds % 60

        if minutes == 0 {
            return "\(remainingSeconds) 秒"
        } else if remainingSeconds == 0 {
            return "\(minutes) 分鐘"
        } else {
            return "\(minutes) 分 \(remainingSeconds) 秒"
        }
    }
}
