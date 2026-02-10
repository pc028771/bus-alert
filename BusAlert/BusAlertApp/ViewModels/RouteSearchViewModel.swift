import Foundation
import Combine
import BusAlertKit

/// ViewModel for route search and stop selection flow.
@MainActor
final class RouteSearchViewModel: ObservableObject {
    private let apiService: BackendAPIService
    private let cacheService: CacheService

    @Published var searchText = ""
    @Published var selectedCity: City = .taipei
    @Published private(set) var routes: [Route] = []
    @Published private(set) var isSearching = false
    @Published private(set) var error: String?

    // Stop selection
    @Published var selectedRoute: Route?
    @Published private(set) var stopDirections: [StopOfRoute] = []
    @Published var selectedDirection: Int = 0
    @Published private(set) var isLoadingStops = false

    private var cancellables = Set<AnyCancellable>()

    init(apiService: BackendAPIService, cacheService: CacheService) {
        self.apiService = apiService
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
            let results = try await apiService.searchRoutes(
                city: selectedCity,
                keyword: keyword
            )
            routes = results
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
            let results = try await apiService.getStops(
                city: selectedCity,
                routeName: route.routeNumber
            )
            stopDirections = results
        } catch {
            self.error = error.localizedDescription
        }

        isLoadingStops = false
    }

    // MARK: - Helpers

    /// Returns stops for the currently selected direction.
    var currentDirectionStops: [Stop] {
        stopDirections.first { $0.direction == selectedDirection }?.stops ?? []
    }

    /// Returns the stop name for a given stop ID.
    func stopName(for stopId: String) -> String {
        for dir in stopDirections {
            if let stop = dir.stops.first(where: { $0.id == stopId }) {
                return stop.stopName
            }
        }
        return stopId
    }

    /// Clears the current search and selection.
    func clearSearch() {
        searchText = ""
        routes = []
        selectedRoute = nil
        stopDirections = []
        error = nil
    }
}
