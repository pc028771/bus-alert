import Foundation

/// Configuration for the backend API.
public enum BackendConfig {
    #if DEBUG
    public static let baseURL = URL(string: "http://localhost:8000/api/v1")!
    #else
    public static let baseURL = URL(string: "https://api.busalert.example.com/api/v1")!
    #endif
}

/// Errors from the backend API.
public enum BackendAPIError: Error, LocalizedError {
    case invalidRequest(String)
    case routeNotFound
    case rateLimited(retryAfter: Int?)
    case attestRequired
    case tdxUnavailable
    case serverError
    case networkError(Error)
    case decodingError(Error)

    public var errorDescription: String? {
        switch self {
        case .invalidRequest(let message): return message
        case .routeNotFound: return "找不到路線資料"
        case .rateLimited: return "查詢過於頻繁，請稍後再試"
        case .attestRequired: return "需要重新驗證裝置"
        case .tdxUnavailable: return "交通資料來源暫時不可用"
        case .serverError: return "伺服器內部錯誤"
        case .networkError(let error): return "網路錯誤: \(error.localizedDescription)"
        case .decodingError(let error): return "資料解析錯誤: \(error.localizedDescription)"
        }
    }

    public var isRetryable: Bool {
        switch self {
        case .tdxUnavailable, .serverError, .networkError: return true
        case .rateLimited, .attestRequired: return true
        default: return false
        }
    }
}

/// Backend API error response format.
struct BackendErrorResponse: Decodable {
    let errorCode: String
    let message: String
    let detail: String?
}

/// Service for communicating with the FastAPI backend.
public actor BackendAPIService {
    private let session: URLSession
    private let baseURL: URL
    private let decoder: JSONDecoder
    private let attestService: AppAttestService?

    public init(
        baseURL: URL = BackendConfig.baseURL,
        session: URLSession = .shared,
        attestService: AppAttestService? = nil
    ) {
        self.baseURL = baseURL
        self.session = session
        self.attestService = attestService

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        self.decoder = decoder
    }

    // MARK: - Route APIs

    /// Search routes for a city with optional keyword filter.
    public func searchRoutes(city: City, keyword: String? = nil) async throws -> [Route] {
        var components = URLComponents(url: baseURL.appendingPathComponent("routes/\(city.apiPath)"), resolvingAgainstBaseURL: false)!
        var queryItems: [URLQueryItem] = []
        if let keyword, !keyword.isEmpty {
            queryItems.append(URLQueryItem(name: "keyword", value: keyword))
        }
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }

        return try await performRequest(url: components.url!)
    }

    /// Get stops for a specific route grouped by direction.
    public func getStops(city: City, routeName: String) async throws -> [StopOfRoute] {
        let url = baseURL.appendingPathComponent("routes/\(city.apiPath)/\(routeName)/stops")
        return try await performRequest(url: url)
    }

    /// Get real-time arrival estimates for a route.
    public func getArrivals(
        city: City,
        routeName: String,
        stopId: String? = nil,
        direction: Int? = nil
    ) async throws -> [ArrivalEstimation] {
        var components = URLComponents(url: baseURL.appendingPathComponent("arrivals/\(city.apiPath)/\(routeName)"), resolvingAgainstBaseURL: false)!
        var queryItems: [URLQueryItem] = []
        if let stopId {
            queryItems.append(URLQueryItem(name: "stop_id", value: stopId))
        }
        if let direction {
            queryItems.append(URLQueryItem(name: "direction", value: String(direction)))
        }
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }

        return try await performRequest(url: components.url!)
    }

    // MARK: - Health

    public func healthCheck() async throws -> HealthResponse {
        let url = baseURL.appendingPathComponent("health")
        return try await performRequest(url: url)
    }

    // MARK: - Private

    private func performRequest<T: Decodable>(url: URL) async throws -> T {
        var request = URLRequest(url: url)

        // Attach App Attest headers if available
        if let attestService {
            if let headers = try? await attestService.generateAssertionHeaders(for: request) {
                for (key, value) in headers {
                    request.setValue(value, forHTTPHeaderField: key)
                }
            } else {
                // Fallback: attach device ID even without full assertion
                request.setValue(attestService.deviceId, forHTTPHeaderField: "X-Device-ID")
            }
        }

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw BackendAPIError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendAPIError.serverError
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            let error = mapHTTPError(statusCode: httpResponse.statusCode, data: data, response: httpResponse)

            // Handle 401 ATTEST_REQUIRED: reset and re-register
            if case .attestRequired = error, let attestService {
                await attestService.resetRegistration()
                try? await attestService.registerIfNeeded()
            }

            throw error
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw BackendAPIError.decodingError(error)
        }
    }

    private func mapHTTPError(statusCode: Int, data: Data, response: HTTPURLResponse) -> BackendAPIError {
        let errorBody = try? decoder.decode(BackendErrorResponse.self, from: data)

        switch statusCode {
        case 400:
            return .invalidRequest(errorBody?.message ?? "請求格式不正確")
        case 401:
            return .attestRequired
        case 404:
            return .routeNotFound
        case 429:
            let retryAfter = response.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init)
            return .rateLimited(retryAfter: retryAfter)
        case 502:
            return .tdxUnavailable
        default:
            return .serverError
        }
    }
}

// MARK: - Response Types for Backend API

/// Health check response.
public struct HealthResponse: Decodable {
    public let status: String
    public let redis: String
    public let tdx: String
    public let version: String
    public let timestamp: String
}

/// Stop of route response — groups stops by direction.
public struct StopOfRoute: Codable, Equatable, Sendable {
    public let direction: Int
    public let directionName: String
    public let stops: [Stop]
}
