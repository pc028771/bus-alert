import Foundation
import Combine
import BusAlertKit

/// ViewModel for route search and stop selection flow.
@MainActor
final class RouteSearchViewModel: ObservableObject {
    private let tdxService: TDXService
    private let cacheService: CacheService

    @Published var searchText = ""
    @Published var selectedCity: City = .taipei
    @Published private(set) var routes: [Route] = []
    @Published private(set) var isSearching = false
    @Published private(set) var error: String?

    // Stop selection
    @Published var selectedRoute: Route?
    @Published private(set) var goStops: [RouteStop] = []
    @Published private(set) var backStops: [RouteStop] = []
    @Published private(set) var stops: [Stop] = []
    @Published var selectedDirection: Int = 0
    @Published private(set) var isLoadingStops = false

    private var searchTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    init(tdxService: TDXService, cacheService: CacheService) {
        self.tdxService = tdxService
        self.cacheService = cacheService
        setupSearchDebounce()
    }

    // MARK: - Search

    private func setupSearchDebounce() {
        $searchText
            .debounce(for: .milliseconds(500), scheduler: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] text in
                guard let self else { return }
                Task { await self.performSearch(keyword: text) }
            }
            .store(in: &cancellables)
    }

    func performSearch(keyword: String) async {
        guard !keyword.trimmingCharacters(in: .whitespaces).isEmpty else {
            routes = []
            error = nil
            return
        }

        isSearching = true
        error = nil

        do {
            let results = try await tdxService.fetchRoutes(
                city: selectedCity,
                keyword: keyword
            )
            routes = results

            // Cache route results
            if !results.isEmpty {
                await cacheService.cacheRoutes(results, for: selectedCity)
            }
        } catch {
            self.error = error.localizedDescription
            routes = []
        }

        isSearching = false
    }

    // MARK: - Stop Loading

    func loadStops(for route: Route) async {
        selectedRoute = route
        isLoadingStops = true
        error = nil

        do {
            let result = try await tdxService.fetchStopsOfRoute(
                city: route.city,
                routeName: route.routeNumber
            )
            goStops = result.go.sorted { $0.stopSequence < $1.stopSequence }
            backStops = result.back.sorted { $0.stopSequence < $1.stopSequence }
            stops = result.stops

            // Cache the results
            await cacheService.cacheStops(result.stops, for: route.id)
            await cacheService.cacheRouteStops(result.go + result.back, for: route.id)
        } catch {
            self.error = error.localizedDescription
        }

        isLoadingStops = false
    }

    // MARK: - Helpers

    /// Returns the stop name for a given stop ID.
    func stopName(for stopId: String) -> String {
        stops.first { $0.id == stopId }?.stopName ?? stopId
    }

    /// Returns stops for the currently selected direction.
    var currentDirectionStops: [RouteStop] {
        selectedDirection == 0 ? goStops : backStops
    }

    /// Clears the current search and selection.
    func clearSearch() {
        searchText = ""
        routes = []
        selectedRoute = nil
        goStops = []
        backStops = []
        stops = []
        error = nil
    }
}
