import SwiftUI
import BusAlertKit

/// Settings view for app preferences.
struct SettingsView: View {
    @AppStorage("defaultAdvanceStops") private var defaultAdvanceStops = 2
    @AppStorage("defaultVibration") private var defaultVibration = true
    @AppStorage("defaultNotification") private var defaultNotification = true
    @AppStorage("defaultSpeech") private var defaultSpeech = false
    @AppStorage("selectedCity") private var selectedCity = City.taipei.rawValue

    @State private var showClearCacheConfirmation = false

    var body: some View {
        NavigationStack {
            Form {
                // Default reminder settings
                Section("預設提醒設定") {
                    Picker("預設提前站數", selection: $defaultAdvanceStops) {
                        Text("1 站").tag(1)
                        Text("2 站").tag(2)
                    }

                    Toggle("預設震動", isOn: $defaultVibration)
                    Toggle("預設通知", isOn: $defaultNotification)
                    Toggle("預設語音播報", isOn: $defaultSpeech)
                }

                // City preference
                Section("預設城市") {
                    Picker("城市", selection: $selectedCity) {
                        ForEach(City.allCases, id: \.self) { city in
                            Text(city.displayName).tag(city.rawValue)
                        }
                    }
                }

                // Cache management
                Section("資料管理") {
                    Button("清除快取資料") {
                        showClearCacheConfirmation = true
                    }
                    .foregroundStyle(.red)
                }

                // About
                Section("關於") {
                    LabeledContent("版本", value: appVersion)
                    LabeledContent("資料來源", value: "TDX 交通部")
                }
            }
            .navigationTitle("設定")
            .confirmationDialog("確定要清除所有快取資料嗎？", isPresented: $showClearCacheConfirmation) {
                Button("清除", role: .destructive) {
                    Task {
                        let cache = CacheService()
                        await cache.clearAll()
                    }
                }
                Button("取消", role: .cancel) { }
            } message: {
                Text("路線與站牌資料將在下次使用時重新下載")
            }
        }
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
