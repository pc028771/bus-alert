import XCTest
@testable import BusAlertKit

final class TDXServiceTests: XCTestCase {

    // MARK: - TDXAuthService Tests

    func testTokenResponseDecoding() throws {
        let json = """
        {
            "access_token": "test_token_123",
            "expires_in": 86400,
            "token_type": "Bearer"
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(TokenResponse.self, from: json)
        XCTAssertEqual(response.accessToken, "test_token_123")
        XCTAssertEqual(response.expiresIn, 86400)
        XCTAssertEqual(response.tokenType, "Bearer")
    }

    // MARK: - Route Response Decoding

    func testRouteResponseDecoding() throws {
        let json = """
        [{
            "RouteUID": "TPE10684",
            "RouteName": { "Zh_tw": "307", "En": "307" },
            "DepartureStopNameZh": "撫遠街",
            "DestinationStopNameZh": "板橋",
            "BusRouteType": 11
        }]
        """.data(using: .utf8)!

        let routes = try JSONDecoder().decode([TDXRouteResponse].self, from: json)
        XCTAssertEqual(routes.count, 1)
        XCTAssertEqual(routes[0].routeUID, "TPE10684")
        XCTAssertEqual(routes[0].routeName.zhTw, "307")
        XCTAssertEqual(routes[0].departureStopNameZh, "撫遠街")
        XCTAssertEqual(routes[0].destinationStopNameZh, "板橋")
        XCTAssertEqual(routes[0].busRouteType, 11)
    }

    // MARK: - Stop Response Decoding

    func testStopOfRouteResponseDecoding() throws {
        let json = """
        [{
            "RouteUID": "TPE10684",
            "Direction": 0,
            "Stops": [{
                "StopUID": "TPE15001",
                "StopName": { "Zh_tw": "捷運市政府站", "En": "MRT City Hall Sta." },
                "StopSequence": 1,
                "StopPosition": {
                    "PositionLon": 121.567904,
                    "PositionLat": 25.040857
                }
            }]
        }]
        """.data(using: .utf8)!

        let responses = try JSONDecoder().decode([TDXStopOfRouteResponse].self, from: json)
        XCTAssertEqual(responses.count, 1)
        XCTAssertEqual(responses[0].direction, 0)
        XCTAssertEqual(responses[0].stops.count, 1)
        XCTAssertEqual(responses[0].stops[0].stopUID, "TPE15001")
        XCTAssertEqual(responses[0].stops[0].stopName.zhTw, "捷運市政府站")
        XCTAssertEqual(responses[0].stops[0].stopSequence, 1)
        XCTAssertEqual(responses[0].stops[0].stopPosition.positionLat, 25.040857, accuracy: 0.0001)
        XCTAssertEqual(responses[0].stops[0].stopPosition.positionLon, 121.567904, accuracy: 0.0001)
    }

    // MARK: - Arrival Estimation Response Decoding

    func testEstimatedArrivalResponseDecoding() throws {
        let json = """
        [{
            "PlateNumb": "123-AB",
            "StopUID": "TPE15001",
            "RouteUID": "TPE10684",
            "Direction": 0,
            "EstimateTime": 180,
            "CurrentStop": "信義光復路口",
            "StopStatus": 0
        }]
        """.data(using: .utf8)!

        let responses = try JSONDecoder().decode([TDXEstimatedArrivalResponse].self, from: json)
        XCTAssertEqual(responses.count, 1)
        XCTAssertEqual(responses[0].plateNumb, "123-AB")
        XCTAssertEqual(responses[0].estimateTime, 180)
        XCTAssertEqual(responses[0].stopStatus, 0)
        XCTAssertEqual(responses[0].currentStop, "信義光復路口")
    }

    // MARK: - Real-Time Near Stop Response Decoding

    func testRealTimeNearStopResponseDecoding() throws {
        let json = """
        [{
            "PlateNumb": "123-AB",
            "RouteUID": "TPE10684",
            "StopUID": "TPE14998",
            "StopSequence": 3,
            "Direction": 0,
            "A2EventType": 1
        }]
        """.data(using: .utf8)!

        let responses = try JSONDecoder().decode([TDXRealTimeNearStopResponse].self, from: json)
        XCTAssertEqual(responses.count, 1)
        XCTAssertEqual(responses[0].plateNumb, "123-AB")
        XCTAssertEqual(responses[0].a2EventType, 1)
        XCTAssertEqual(responses[0].stopSequence, 3)
    }

    // MARK: - Error Types

    func testTDXServiceErrorDescriptions() {
        let errors: [TDXServiceError] = [
            .invalidURL, .invalidResponse, .rateLimited,
            .notFound, .serverError(statusCode: 500), .unknownError
        ]
        for error in errors {
            XCTAssertNotNil(error.errorDescription)
        }
    }

    func testTDXAuthErrorDescriptions() {
        XCTAssertNotNil(TDXAuthError.tokenRequestFailed.errorDescription)
        XCTAssertNotNil(TDXAuthError.missingCredentials.errorDescription)
    }
}
