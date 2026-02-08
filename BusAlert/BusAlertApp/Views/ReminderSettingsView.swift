import SwiftUI
import BusAlertKit

/// View for configuring a new bus arrival reminder.
struct ReminderSettingsView: View {
    let route: Route
    let stop: RouteStop
    let stopName: String
    var onSave: (Int, NotificationPreferences) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var advanceStops = 2
    @State private var vibration = true
    @State private var notification = true
    @State private var speech = false

    var body: some View {
        NavigationStack {
            Form {
                // Route info
                Section("路線資訊") {
                    LabeledContent("路線", value: route.routeNumber)
                    LabeledContent("站牌", value: stopName)
                    LabeledContent("方向", value: stop.direction == 0 ? "去程" : "返程")
                }

                // Advance stops
                Section("提前站數") {
                    Picker("提前站數", selection: $advanceStops) {
                        Text("1 站").tag(1)
                        Text("2 站").tag(2)
                    }
                    .pickerStyle(.segmented)

                    Text("公車抵達前 \(advanceStops) 站時提醒您")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Notification preferences
                Section("提醒方式") {
                    Toggle("震動", isOn: $vibration)
                    Toggle("通知", isOn: $notification)
                    Toggle("語音播報", isOn: $speech)

                    if !isPreferencesValid {
                        Text("請至少選擇一種提醒方式")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("設定提醒")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        let prefs = NotificationPreferences(
                            vibration: vibration,
                            notification: notification,
                            speech: speech
                        )
                        onSave(advanceStops, prefs)
                        dismiss()
                    }
                    .disabled(!isPreferencesValid)
                }
            }
        }
    }

    private var isPreferencesValid: Bool {
        vibration || notification || speech
    }
}
