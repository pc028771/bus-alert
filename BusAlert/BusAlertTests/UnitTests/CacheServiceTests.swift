import XCTest
@testable import BusAlertKit

final class CacheServiceTests: XCTestCase {

    private var cacheService: CacheService!
    private var testDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        testDefaults = UserDefaults(suiteName: "CacheServiceTests")!
        testDefaults.removePersistentDomain(forName: "CacheServiceTests")
        cacheService = CacheService(userDefaults: testDefaults, cacheExpiry: 3600)
    }

    override func tearDown() {
        testDefaults.removePersistentDomain(forName: "CacheServiceTests")
        super.tearDown()
    }

    // MARK: - Route Cache Tests

    func testCacheAndRetrieveRoutes() async {
        let routes = [
            Route(
                id: "TPE10684",
                routeNumber: "307",
                routeName: "307",
                departureStop: "撫遠街",
                destinationStop: "板橋",
                city: .taipei,
                routeType: .cityBus
            )
        ]

        await cacheService.cacheRoutes(routes, for: .taipei)
        let cached = await cacheService.getCachedRoutes(for: .taipei)

        XCTAssertNotNil(cached)
        XCTAssertEqual(cached?.count, 1)
        XCTAssertEqual(cached?.first?.id, "TPE10684")
        XCTAssertEqual(cached?.first?.routeName, "307")
    }

    func testCacheMissForDifferentCity() async {
        let routes = [
            Route(
                id: "TPE10684",
                routeNumber: "307",
                routeName: "307",
                departureStop: "撫遠街",
                destinationStop: "板橋",
                city: .taipei,
                routeType: .cityBus
            )
        ]

        await cacheService.cacheRoutes(routes, for: .taipei)
        let cached = await cacheService.getCachedRoutes(for: .newTaipei)

        XCTAssertNil(cached)
    }

    func testCacheExpiry() async {
        // Create a cache service with 0 second expiry
        let expiredCache = CacheService(userDefaults: testDefaults, cacheExpiry: 0)

        let routes = [
            Route(
                id: "TPE10684",
                routeNumber: "307",
                routeName: "307",
                departureStop: "撫遠街",
                destinationStop: "板橋",
                city: .taipei,
                routeType: .cityBus
            )
        ]

        await expiredCache.cacheRoutes(routes, for: .taipei)

        // Wait a tiny bit to ensure expiry
        try? await Task.sleep(nanoseconds: 10_000_000)

        let cached = await expiredCache.getCachedRoutes(for: .taipei)
        XCTAssertNil(cached)
    }

    // MARK: - Stop Cache Tests

    func testCacheAndRetrieveStops() async {
        let stops = [
            Stop(
                id: "TPE15001",
                stopName: "捷運市政府站",
                latitude: 25.040857,
                longitude: 121.567904,
                city: .taipei
            )
        ]

        await cacheService.cacheStops(stops, for: "TPE10684")
        let cached = await cacheService.getCachedStops(for: "TPE10684")

        XCTAssertNotNil(cached)
        XCTAssertEqual(cached?.count, 1)
        XCTAssertEqual(cached?.first?.stopName, "捷運市政府站")
    }

    // MARK: - RouteStop Cache Tests

    func testCacheAndRetrieveRouteStops() async {
        let routeStops = [
            RouteStop(routeId: "TPE10684", stopId: "TPE15001", direction: 0, stopSequence: 1),
            RouteStop(routeId: "TPE10684", stopId: "TPE15002", direction: 0, stopSequence: 2)
        ]

        await cacheService.cacheRouteStops(routeStops, for: "TPE10684")
        let cached = await cacheService.getCachedRouteStops(for: "TPE10684")

        XCTAssertNotNil(cached)
        XCTAssertEqual(cached?.count, 2)
    }

    // MARK: - Cache Management Tests

    func testIsCacheExpired() async {
        let expired = await cacheService.isCacheExpired(for: .taipei)
        XCTAssertTrue(expired)

        let routes = [
            Route(
                id: "TPE10684",
                routeNumber: "307",
                routeName: "307",
                departureStop: "撫遠街",
                destinationStop: "板橋",
                city: .taipei,
                routeType: .cityBus
            )
        ]

        await cacheService.cacheRoutes(routes, for: .taipei)
        let notExpired = await cacheService.isCacheExpired(for: .taipei)
        XCTAssertFalse(notExpired)
    }

    func testClearAll() async {
        let routes = [
            Route(
                id: "TPE10684",
                routeNumber: "307",
                routeName: "307",
                departureStop: "撫遠街",
                destinationStop: "板橋",
                city: .taipei,
                routeType: .cityBus
            )
        ]

        await cacheService.cacheRoutes(routes, for: .taipei)
        await cacheService.clearAll()

        let cached = await cacheService.getCachedRoutes(for: .taipei)
        XCTAssertNil(cached)
    }
}
