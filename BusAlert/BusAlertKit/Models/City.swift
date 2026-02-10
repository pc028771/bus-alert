import Foundation

/// Supported cities for bus route data from TDX API.
public enum City: String, Codable, CaseIterable, Sendable {
    case taipei = "Taipei"
    case newTaipei = "NewTaipei"
    case taoyuan = "Taoyuan"
    case interCity = "InterCity"

    /// Display name in Traditional Chinese.
    public var displayName: String {
        switch self {
        case .taipei: return "台北市"
        case .newTaipei: return "新北市"
        case .taoyuan: return "桃園市"
        case .interCity: return "公路客運"
        }
    }

    /// API path segment for the city.
    public var apiPath: String {
        rawValue
    }

    /// Initialize from API path string (e.g., "Taipei").
    public init?(apiPath: String) {
        self.init(rawValue: apiPath)
    }
}
