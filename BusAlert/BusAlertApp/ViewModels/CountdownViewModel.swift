import Foundation
import Combine
import CoreLocation
import BusAlertKit

/// ViewModel for the rush countdown mode.
@MainActor
final class CountdownViewModel: ObservableObject {
    private let apiService: BackendAPIService
    private let locationService: LocationService

    @Published var reminder: Reminder
    @Published private(set) var arrivalEstimation: ArrivalEstimation?
    @Published private(set) var distanceToStop: Double?
    @Published private(set) var rushAdvice: RushAdvisor.Advice = .relaxed
    @Published private(set) var estimatedWalkingTime: TimeInterval?
    @Published private(set) var isLoading = false
    @Published private(set) var error: String?

    /// The target stop's coordinate, resolved once.
    private var targetStopCoordinate: CLLocationCoordinate2D?

    private var updateTask: Task<Void, Never>?
    private static let updateInterval: TimeInterval = 15

    init(
        reminder: Reminder,
        apiService: BackendAPIService,
        locationService: LocationService
    ) {
        self.reminder = reminder
        self.apiService = apiService
        self.locationService = locationService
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
        guard let city = findCity() else {
            error = "無法找到路線所屬城市"
            isLoading = false
            return
        }

        do {
            // Fetch arrival estimations from backend
            let arrivals = try await apiService.getArrivals(
                city: city,
                routeName: routeName,
                stopId: reminder.stopId
            )

            arrivalEstimation = arrivals.first { $0.stopStatus == 0 }

            // Resolve target stop coordinate if not yet known
            if targetStopCoordinate == nil {
                let stopDirections = try await apiService.getStops(city: city, routeName: routeName)
                for dir in stopDirections {
                    if let stop = dir.stops.first(where: { $0.id == reminder.stopId }) {
                        targetStopCoordinate = stop.coordinate
                        break
                    }
                }
            }

            updateDistanceAndAdvice()
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    private func updateDistanceAndAdvice() {
        guard let coord = targetStopCoordinate else { return }

        if let distance = locationService.distanceTo(coord) {
            distanceToStop = distance
            estimatedWalkingTime = DistanceCalculator.estimatedWalkingTime(distanceMeters: distance)

            if let seconds = arrivalEstimation?.estimatedSeconds {
                rushAdvice = RushAdvisor.calculate(
                    distanceToStop: distance,
                    busArrivalTime: TimeInterval(seconds)
                )
            }
        }
    }

    // MARK: - Helpers

    private func findCity() -> City? {
        // Try to determine city from reminder context
        if let cityStr = reminder.routeId.prefix(3) as? Substring {
            // Route IDs from TDX start with city prefix (e.g., TPE for Taipei)
            let prefix = String(cityStr)
            switch prefix {
            case "TPE": return .taipei
            case "NWT": return .newTaipei
            case "TAO": return .taoyuan
            default: return .interCity
            }
        }
        return .taipei
    }

    // MARK: - Formatted Values

    var formattedArrivalTime: String {
        guard let seconds = arrivalEstimation?.estimatedSeconds else { return "--" }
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
