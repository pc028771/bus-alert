import Foundation

/// Service for fetching bus data from the TDX API.
public actor TDXService {
    private let authService: TDXAuthService
    private let session: URLSession
    private let baseURL = "https://tdx.transportdata.tw/api/basic"

    // Retry configuration
    private static let maxRetries = 3
    private static let retryDelays: [TimeInterval] = [1, 2, 4]

    public init(authService: TDXAuthService, session: URLSession = .shared) {
        self.authService = authService
        self.session = session
    }

    // MARK: - Route APIs

    /// Fetches bus routes for a given city, optionally filtered by keyword.
    public func fetchRoutes(city: City, keyword: String? = nil) async throws -> [Route] {
        let path: String
        if city == .interCity {
            path = "/v2/Bus/Route/InterCity"
        } else {
            path = "/v2/Bus/Route/City/\(city.apiPath)"
        }

        var queryItems = [
            URLQueryItem(
                name: "$select",
                value: "RouteUID,RouteName,DepartureStopNameZh,DestinationStopNameZh,BusRouteType"
            ),
            URLQueryItem(name: "$format", value: "JSON")
        ]

        if let keyword, !keyword.isEmpty {
            queryItems.append(
                URLQueryItem(name: "$filter", value: "contains(RouteName/Zh_tw,'\(keyword)')")
            )
        }

        queryItems.append(URLQueryItem(name: "$top", value: "30"))

        let responses: [TDXRouteResponse] = try await performRequest(path: path, queryItems: queryItems)

        return responses.map { response in
            Route(
                id: response.routeUID,
                routeNumber: response.routeName.zhTw,
                routeName: response.routeName.zhTw,
                departureStop: response.departureStopNameZh ?? "",
                destinationStop: response.destinationStopNameZh ?? "",
                city: city,
                routeType: response.busRouteType == 11 ? .cityBus : .interCityBus
            )
        }
    }

    // MARK: - Stop APIs

    /// Fetches stops for a given route.
    public func fetchStopsOfRoute(
        city: City,
        routeName: String
    ) async throws -> (go: [RouteStop], back: [RouteStop], stops: [Stop]) {
        let path: String
        if city == .interCity {
            path = "/v2/Bus/StopOfRoute/InterCity/\(routeName)"
        } else {
            path = "/v2/Bus/StopOfRoute/City/\(city.apiPath)/\(routeName)"
        }

        let queryItems = [
            URLQueryItem(name: "$format", value: "JSON")
        ]

        let responses: [TDXStopOfRouteResponse] = try await performRequest(
            path: path,
            queryItems: queryItems
        )

        var routeStops: [RouteStop] = []
        var stops: [Stop] = []
        var seenStopIds = Set<String>()

        for response in responses {
            for stop in response.stops {
                let routeStop = RouteStop(
                    routeId: response.routeUID,
                    stopId: stop.stopUID,
                    direction: response.direction,
                    stopSequence: stop.stopSequence
                )
                routeStops.append(routeStop)

                if !seenStopIds.contains(stop.stopUID) {
                    seenStopIds.insert(stop.stopUID)
                    stops.append(Stop(
                        id: stop.stopUID,
                        stopName: stop.stopName.zhTw,
                        latitude: stop.stopPosition.positionLat,
                        longitude: stop.stopPosition.positionLon,
                        city: city
                    ))
                }
            }
        }

        let goStops = routeStops.filter { $0.direction == 0 }
        let backStops = routeStops.filter { $0.direction == 1 }

        return (go: goStops, back: backStops, stops: stops)
    }

    // MARK: - Arrival Estimation APIs

    /// Fetches real-time arrival estimations for a route.
    public func fetchEstimatedArrivals(
        city: City,
        routeName: String
    ) async throws -> [ArrivalEstimation] {
        let path: String
        if city == .interCity {
            path = "/v2/Bus/EstimatedTimeOfArrival/InterCity/\(routeName)"
        } else {
            path = "/v2/Bus/EstimatedTimeOfArrival/City/\(city.apiPath)/\(routeName)"
        }

        let queryItems = [
            URLQueryItem(name: "$format", value: "JSON")
        ]

        let responses: [TDXEstimatedArrivalResponse] = try await performRequest(
            path: path,
            queryItems: queryItems
        )

        return responses.map { response in
            ArrivalEstimation(
                routeId: response.routeUID,
                stopId: response.stopUID,
                direction: response.direction,
                estimatedArrivalTime: response.estimateTime,
                stopStatus: StopStatus(rawValue: response.stopStatus) ?? .normal,
                currentStop: response.currentStop,
                plateNumber: response.plateNumb,
                updatedAt: Date(),
                stopsAway: nil
            )
        }
    }

    // MARK: - Real-Time Near Stop

    /// Fetches real-time bus positions near stops for a route.
    public func fetchRealTimeNearStop(
        city: City,
        routeName: String
    ) async throws -> [BusPosition] {
        let path: String
        if city == .interCity {
            path = "/v2/Bus/RealTimeNearStop/InterCity/\(routeName)"
        } else {
            path = "/v2/Bus/RealTimeNearStop/City/\(city.apiPath)/\(routeName)"
        }

        let queryItems = [
            URLQueryItem(name: "$format", value: "JSON")
        ]

        let responses: [TDXRealTimeNearStopResponse] = try await performRequest(
            path: path,
            queryItems: queryItems
        )

        return responses.map { response in
            BusPosition(
                plateNumber: response.plateNumb,
                routeId: response.routeUID,
                stopId: response.stopUID,
                stopSequence: response.stopSequence,
                direction: response.direction,
                eventType: response.a2EventType == 1 ? .arriving : .departing
            )
        }
    }

    // MARK: - Private Helpers

    private func performRequest<T: Decodable>(
        path: String,
        queryItems: [URLQueryItem]
    ) async throws -> T {
        var attempt = 0
        var lastError: Error?

        while attempt < Self.maxRetries {
            do {
                let token = try await authService.getValidToken()

                var components = URLComponents(string: baseURL + path)!
                components.queryItems = queryItems

                guard let url = components.url else {
                    throw TDXServiceError.invalidURL
                }

                var request = URLRequest(url: url)
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                request.timeoutInterval = 30

                let (data, response) = try await session.data(for: request)

                guard let httpResponse = response as? HTTPURLResponse else {
                    throw TDXServiceError.invalidResponse
                }

                switch httpResponse.statusCode {
                case 200:
                    let decoder = JSONDecoder()
                    return try decoder.decode(T.self, from: data)
                case 401:
                    try await authService.refreshToken()
                    attempt += 1
                    continue
                case 429:
                    throw TDXServiceError.rateLimited
                case 404:
                    throw TDXServiceError.notFound
                default:
                    throw TDXServiceError.serverError(statusCode: httpResponse.statusCode)
                }
            } catch {
                lastError = error
                if attempt < Self.maxRetries - 1 {
                    let delay = Self.retryDelays[min(attempt, Self.retryDelays.count - 1)]
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }
                attempt += 1
            }
        }

        throw lastError ?? TDXServiceError.unknownError
    }
}

// MARK: - Error Types

public enum TDXServiceError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case rateLimited
    case notFound
    case serverError(statusCode: Int)
    case unknownError

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid API URL."
        case .invalidResponse: return "Invalid response from server."
        case .rateLimited: return "API rate limit exceeded. Please try again later."
        case .notFound: return "Requested resource not found."
        case .serverError(let code): return "Server error (HTTP \(code))."
        case .unknownError: return "An unknown error occurred."
        }
    }
}

// MARK: - Public Model

public struct BusPosition: Equatable, Sendable {
    public let plateNumber: String
    public let routeId: String
    public let stopId: String
    public let stopSequence: Int
    public let direction: Int
    public let eventType: EventType

    public enum EventType: Sendable {
        case arriving
        case departing
    }
}

// MARK: - TDX Response DTOs

struct TDXRouteResponse: Decodable {
    let routeUID: String
    let routeName: LocalizedName
    let departureStopNameZh: String?
    let destinationStopNameZh: String?
    let busRouteType: Int?

    enum CodingKeys: String, CodingKey {
        case routeUID = "RouteUID"
        case routeName = "RouteName"
        case departureStopNameZh = "DepartureStopNameZh"
        case destinationStopNameZh = "DestinationStopNameZh"
        case busRouteType = "BusRouteType"
    }
}

struct TDXStopOfRouteResponse: Decodable {
    let routeUID: String
    let direction: Int
    let stops: [TDXStopDetail]

    enum CodingKeys: String, CodingKey {
        case routeUID = "RouteUID"
        case direction = "Direction"
        case stops = "Stops"
    }
}

struct TDXStopDetail: Decodable {
    let stopUID: String
    let stopName: LocalizedName
    let stopSequence: Int
    let stopPosition: TDXStopPosition

    enum CodingKeys: String, CodingKey {
        case stopUID = "StopUID"
        case stopName = "StopName"
        case stopSequence = "StopSequence"
        case stopPosition = "StopPosition"
    }
}

struct TDXStopPosition: Decodable {
    let positionLon: Double
    let positionLat: Double

    enum CodingKeys: String, CodingKey {
        case positionLon = "PositionLon"
        case positionLat = "PositionLat"
    }
}

struct TDXEstimatedArrivalResponse: Decodable {
    let plateNumb: String?
    let stopUID: String
    let routeUID: String
    let direction: Int
    let estimateTime: Int?
    let currentStop: String?
    let stopStatus: Int

    enum CodingKeys: String, CodingKey {
        case plateNumb = "PlateNumb"
        case stopUID = "StopUID"
        case routeUID = "RouteUID"
        case direction = "Direction"
        case estimateTime = "EstimateTime"
        case currentStop = "CurrentStop"
        case stopStatus = "StopStatus"
    }
}

struct TDXRealTimeNearStopResponse: Decodable {
    let plateNumb: String
    let routeUID: String
    let stopUID: String
    let stopSequence: Int
    let direction: Int
    let a2EventType: Int

    enum CodingKeys: String, CodingKey {
        case plateNumb = "PlateNumb"
        case routeUID = "RouteUID"
        case stopUID = "StopUID"
        case stopSequence = "StopSequence"
        case direction = "Direction"
        case a2EventType = "A2EventType"
    }
}

struct LocalizedName: Decodable {
    let zhTw: String
    let en: String?

    enum CodingKeys: String, CodingKey {
        case zhTw = "Zh_tw"
        case en = "En"
    }
}
