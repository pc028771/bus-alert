import Foundation

/// Real-time stop status from TDX API.
public enum StopStatus: Int, Codable, Sendable {
    case normal = 0
    case notDeparted = 1
    case notOperate = 2
    case endService = 3
    case notRunning = 4

    /// Display name in Traditional Chinese.
    public var displayName: String {
        switch self {
        case .normal: return "正常"
        case .notDeparted: return "尚未發車"
        case .notOperate: return "交管不停靠"
        case .endService: return "末班車已過"
        case .notRunning: return "今日未營運"
        }
    }
}
