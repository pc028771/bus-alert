import SwiftUI
import BusAlertKit

@main
struct BusAlertWatchApp: App {
    @StateObject private var connectivityService = WatchConnectivityService.shared

    var body: some Scene {
        WindowGroup {
            WatchReminderListView(connectivityService: connectivityService)
                .onAppear {
                    connectivityService.activate()
                }
        }
    }
}
