import SwiftUI
import BusAlertKit

@main
struct BusAlertApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    @StateObject private var syncService = iCloudSyncService()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(syncService)
                .onAppear {
                    setupServices()
                }
        }
    }

    private func setupServices() {
        syncService.loadReminders()
    }
}

// MARK: - Main Tab View

struct MainTabView: View {
    @EnvironmentObject var syncService: iCloudSyncService

    // Services
    @State private var attestService = AppAttestService()
    @State private var apiService: BackendAPIService
    @State private var cacheService = CacheService()

    @State private var notificationService = NotificationService()
    @State private var speechService = SpeechService()

    init() {
        let attest = AppAttestService()
        _attestService = State(initialValue: attest)
        _apiService = State(initialValue: BackendAPIService(attestService: attest))
    }

    var body: some View {
        TabView {
            // Reminders tab
            NavigationStack {
                ReminderListView(viewModel: makeReminderListViewModel())
            }
            .tabItem {
                Label("提醒", systemImage: "bell.fill")
            }

            // Search tab
            NavigationStack {
                RouteSearchView(
                    viewModel: RouteSearchViewModel(
                        apiService: apiService,
                        cacheService: cacheService
                    )
                ) { _ in }
            }
            .tabItem {
                Label("搜尋", systemImage: "magnifyingglass")
            }

            // Settings tab placeholder
            NavigationStack {
                Text("設定")
                    .navigationTitle("設定")
            }
            .tabItem {
                Label("設定", systemImage: "gearshape.fill")
            }
        }
        .task {
            try? await attestService.registerIfNeeded()
        }
    }

    private func makeReminderListViewModel() -> ReminderListViewModel {
        let monitor = ReminderMonitor(
            apiService: apiService,
            notificationService: notificationService,
            speechService: speechService,
            syncService: syncService,
            cacheService: cacheService
        )
        return ReminderListViewModel(
            syncService: syncService,
            reminderMonitor: monitor,
            notificationService: notificationService
        )
    }
}
