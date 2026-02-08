import SwiftUI
import BusAlertKit

/// View for editing an existing reminder's settings.
struct EditReminderView: View {
    @Binding var reminder: Reminder
    var onSave: (Reminder) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var advanceStops: Int
    @State private var vibration: Bool
    @State private var notification: Bool
    @State private var speech: Bool
    @State private var isFavorite: Bool

    init(reminder: Binding<Reminder>, onSave: @escaping (Reminder) -> Void) {
        self._reminder = reminder
        self.onSave = onSave
        let r = reminder.wrappedValue
        _advanceStops = State(initialValue: r.advanceStops)
        _vibration = State(initialValue: r.notificationPreferences.vibration)
        _notification = State(initialValue: r.notificationPreferences.notification)
        _speech = State(initialValue: r.notificationPreferences.speech)
        _isFavorite = State(initialValue: r.isFavorite)
    }

    var body: some View {
        NavigationStack {
            Form {
                // Route info (read-only)
                Section("路線資訊") {
                    LabeledContent("路線", value: reminder.routeName ?? reminder.routeId)
                    LabeledContent("站牌", value: reminder.stopName ?? reminder.stopId)
                }

                // Advance stops
                Section("提前站數") {
                    Picker("提前站數", selection: $advanceStops) {
                        Text("1 站").tag(1)
                        Text("2 站").tag(2)
                    }
                    .pickerStyle(.segmented)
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

                // Favorite
                Section {
                    Toggle("加入常用提醒", isOn: $isFavorite)
                }
            }
            .navigationTitle("編輯提醒")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        saveChanges()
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

    private func saveChanges() {
        var updated = reminder
        updated.advanceStops = advanceStops
        updated.notificationPreferences = NotificationPreferences(
            vibration: vibration,
            notification: notification,
            speech: speech
        )
        updated.isFavorite = isFavorite
        updated.updatedAt = Date()
        onSave(updated)
    }
}
