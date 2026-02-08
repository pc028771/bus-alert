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

    // Services (in production, these would be injected via DI)
    @State private var tdxAuthService: TDXAuthService?
    @State private var tdxService: TDXService?
    @State private var cacheService = CacheService()
    @State private var notificationService = NotificationService()
    @State private var speechService = SpeechService()

    var body: some View {
        TabView {
            // Reminders tab
            NavigationStack {
                if let viewModel = makeReminderListViewModel() {
                    ReminderListView(viewModel: viewModel)
                } else {
                    Text("初始化中...")
                }
            }
            .tabItem {
                Label("提醒", systemImage: "bell.fill")
            }

            // Search tab
            NavigationStack {
                if let searchVM = makeRouteSearchViewModel() {
                    RouteSearchView(viewModel: searchVM) { _ in }
                } else {
                    Text("初始化中...")
                }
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
        .onAppear {
            initializeServices()
        }
    }

    private func initializeServices() {
        guard tdxAuthService == nil else { return }
        let clientId = Bundle.main.object(forInfoDictionaryKey: "TDXClientID") as? String ?? ""
        let clientSecret = Bundle.main.object(forInfoDictionaryKey: "TDXClientSecret") as? String ?? ""
        let auth = TDXAuthService(clientId: clientId, clientSecret: clientSecret)
        tdxAuthService = auth
        tdxService = TDXService(authService: auth)
    }

    private func makeReminderListViewModel() -> ReminderListViewModel? {
        guard let tdx = tdxService else { return nil }
        let monitor = ReminderMonitor(
            tdxService: tdx,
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

    private func makeRouteSearchViewModel() -> RouteSearchViewModel? {
        guard let tdx = tdxService else { return nil }
        return RouteSearchViewModel(tdxService: tdx, cacheService: cacheService)
    }
}
