import Foundation
import Combine
import CoreLocation
import BusAlertKit

/// ViewModel for the rush countdown mode.
@MainActor
final class CountdownViewModel: ObservableObject {
    private let tdxService: TDXService
    private let locationService: LocationService
    private let cacheService: CacheService

    @Published var reminder: Reminder
    @Published private(set) var arrivalEstimation: ArrivalEstimation?
    @Published private(set) var busPositions: [BusPosition] = []
    @Published private(set) var distanceToStop: Double?
    @Published private(set) var rushAdvice: RushAdvisor.Advice = .relaxed
    @Published private(set) var estimatedWalkingTime: TimeInterval?
    @Published private(set) var isLoading = false
    @Published private(set) var error: String?

    private var updateTask: Task<Void, Never>?
    private static let updateInterval: TimeInterval = 15 // Update every 15 seconds

    init(
        reminder: Reminder,
        tdxService: TDXService,
        locationService: LocationService,
        cacheService: CacheService
    ) {
        self.reminder = reminder
        self.tdxService = tdxService
        self.locationService = locationService
        self.cacheService = cacheService
    }

    // MARK: - Lifecycle

    func startCountdown() {
        locationService.startTracking()
        startPeriodicUpdate()
    }

    func stopCountdown() {
        locationService.stopTracking()
        updateTask?.cancel()
        updateTask = nil
    }

    // MARK: - Updates

    private func startPeriodicUpdate() {
        updateTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.fetchLatestData()
                try? await Task.sleep(nanoseconds: UInt64(Self.updateInterval * 1_000_000_000))
            }
        }
    }

    func fetchLatestData() async {
        isLoading = true
        error = nil

        let routeName = reminder.routeName ?? reminder.routeId
        let city = await findCity()

        guard let city else {
            error = "無法找到路線所屬城市"
            isLoading = false
            return
        }

        do {
            // Fetch arrival estimations
            let arrivals = try await tdxService.fetchEstimatedArrivals(
                city: city,
                routeName: routeName
            )

            // Find the estimation for our stop
            arrivalEstimation = arrivals.first { arrival in
                arrival.stopId == reminder.stopId && arrival.stopStatus == .normal
            }

            // Fetch bus positions
            let positions = try await tdxService.fetchRealTimeNearStop(
                city: city,
                routeName: routeName
            )
            busPositions = positions

            // Update distance and rush advice
            updateDistanceAndAdvice()
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    private func updateDistanceAndAdvice() {
        // Get stop coordinate from cache
        guard let stops = Task { await cacheService.getCachedStops(for: reminder.routeId) } as? [Stop],
              let targetStop = stops.first(where: { $0.id == reminder.stopId })
        else { return }

        // Calculate distance to stop
        if let distance = locationService.distanceTo(targetStop.coordinate) {
            distanceToStop = distance
            estimatedWalkingTime = DistanceCalculator.estimatedWalkingTime(distanceMeters: distance)

            // Calculate rush advice
            if let arrivalTime = arrivalEstimation?.estimatedArrivalTime {
                rushAdvice = RushAdvisor.calculate(
                    distanceToStop: distance,
                    busArrivalTime: TimeInterval(arrivalTime)
                )
            }
        }
    }

    // MARK: - Helpers

    private func findCity() async -> City? {
        for city in City.allCases {
            if let routes = await cacheService.getCachedRoutes(for: city),
               routes.contains(where: { $0.id == reminder.routeId }) {
                return city
            }
        }
        return nil
    }

    // MARK: - Formatted Values

    var formattedArrivalTime: String {
        guard let seconds = arrivalEstimation?.estimatedArrivalTime else {
            return "--"
        }
        return DistanceCalculator.formattedTime(seconds: TimeInterval(seconds))
    }

    var formattedDistance: String {
        guard let distance = distanceToStop else { return "--" }
        return DistanceCalculator.formattedDistance(meters: distance)
    }

    var formattedWalkingTime: String {
        guard let time = estimatedWalkingTime else { return "--" }
        return DistanceCalculator.formattedTime(seconds: time)
    }
}
