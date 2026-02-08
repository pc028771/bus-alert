import Foundation

/// Caches route and stop data locally to reduce API calls.
public actor CacheService {
    private let userDefaults: UserDefaults
    private let cacheExpiry: TimeInterval

    public init(
        userDefaults: UserDefaults = .standard,
        cacheExpiry: TimeInterval = 24 * 60 * 60
    ) {
        self.userDefaults = userDefaults
        self.cacheExpiry = cacheExpiry
    }

    // MARK: - Route Cache

    /// Caches routes for a city.
    public func cacheRoutes(_ routes: [Route], for city: City) {
        let key = routeCacheKey(for: city)
        let entry = CacheEntry(data: routes, timestamp: Date())
        if let encoded = try? JSONEncoder().encode(entry) {
            userDefaults.set(encoded, forKey: key)
        }
    }

    /// Retrieves cached routes for a city if not expired.
    public func getCachedRoutes(for city: City) -> [Route]? {
        let key = routeCacheKey(for: city)
        return getCachedEntry(forKey: key)
    }

    // MARK: - Stop Cache

    /// Caches stops for a route.
    public func cacheStops(_ stops: [Stop], for routeId: String) {
        let key = stopCacheKey(for: routeId)
        let entry = CacheEntry(data: stops, timestamp: Date())
        if let encoded = try? JSONEncoder().encode(entry) {
            userDefaults.set(encoded, forKey: key)
        }
    }

    /// Retrieves cached stops for a route if not expired.
    public func getCachedStops(for routeId: String) -> [Stop]? {
        let key = stopCacheKey(for: routeId)
        return getCachedEntry(forKey: key)
    }

    // MARK: - RouteStop Cache

    /// Caches route-stop associations for a route.
    public func cacheRouteStops(_ routeStops: [RouteStop], for routeId: String) {
        let key = routeStopCacheKey(for: routeId)
        let entry = CacheEntry(data: routeStops, timestamp: Date())
        if let encoded = try? JSONEncoder().encode(entry) {
            userDefaults.set(encoded, forKey: key)
        }
    }

    /// Retrieves cached route-stops for a route if not expired.
    public func getCachedRouteStops(for routeId: String) -> [RouteStop]? {
        let key = routeStopCacheKey(for: routeId)
        return getCachedEntry(forKey: key)
    }

    // MARK: - Cache Management

    /// Clears all cached data.
    public func clearAll() {
        let keys = userDefaults.dictionaryRepresentation().keys
        for key in keys where key.hasPrefix("busAlert_cache_") {
            userDefaults.removeObject(forKey: key)
        }
    }

    /// Checks if cache for a city is expired or missing.
    public func isCacheExpired(for city: City) -> Bool {
        let key = routeCacheKey(for: city)
        return isExpired(forKey: key)
    }

    // MARK: - Private Helpers

    private func routeCacheKey(for city: City) -> String {
        "busAlert_cache_routes_\(city.rawValue)"
    }

    private func stopCacheKey(for routeId: String) -> String {
        "busAlert_cache_stops_\(routeId)"
    }

    private func routeStopCacheKey(for routeId: String) -> String {
        "busAlert_cache_routeStops_\(routeId)"
    }

    private func getCachedEntry<T: Codable>(forKey key: String) -> T? {
        guard let data = userDefaults.data(forKey: key) else { return nil }
        guard let entry = try? JSONDecoder().decode(CacheEntry<T>.self, from: data) else { return nil }
        guard Date().timeIntervalSince(entry.timestamp) <= cacheExpiry else { return nil }
        return entry.data
    }

    private func isExpired(forKey key: String) -> Bool {
        guard let data = userDefaults.data(forKey: key) else { return true }
        guard let entry = try? JSONDecoder().decode(CacheTimestamp.self, from: data) else { return true }
        return Date().timeIntervalSince(entry.timestamp) > cacheExpiry
    }
}

// MARK: - Cache Entry

struct CacheEntry<T: Codable>: Codable {
    let data: T
    let timestamp: Date
}

struct CacheTimestamp: Decodable {
    let timestamp: Date
}
