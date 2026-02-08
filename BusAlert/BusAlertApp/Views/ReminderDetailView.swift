import SwiftUI
import BusAlertKit

/// Detailed view for a single reminder with real-time arrival information.
struct ReminderDetailView: View {
    let reminder: Reminder
    var onToggle: () -> Void
    var onDelete: () -> Void
    var onToggleFavorite: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteConfirmation = false

    var body: some View {
        List {
            // Route & stop info
            Section("路線資訊") {
                LabeledContent("路線", value: reminder.routeName ?? reminder.routeId)
                LabeledContent("站牌", value: reminder.stopName ?? reminder.stopId)
                LabeledContent("提前站數", value: "\(reminder.advanceStops) 站")
            }

            // Notification preferences
            Section("提醒方式") {
                HStack {
                    notificationBadge(
                        icon: "iphone.radiowaves.left.and.right",
                        label: "震動",
                        isEnabled: reminder.notificationPreferences.vibration
                    )
                    notificationBadge(
                        icon: "bell.fill",
                        label: "通知",
                        isEnabled: reminder.notificationPreferences.notification
                    )
                    notificationBadge(
                        icon: "speaker.wave.2.fill",
                        label: "語音",
                        isEnabled: reminder.notificationPreferences.speech
                    )
                }
            }

            // Status
            Section("狀態") {
                LabeledContent("監控狀態", value: reminder.isActive ? "啟用中" : "已停用")
                LabeledContent("收藏", value: reminder.isFavorite ? "是" : "否")
                LabeledContent("建立時間", value: reminder.createdAt.formatted())
                LabeledContent("更新時間", value: reminder.updatedAt.formatted())
            }

            // Actions
            Section {
                Button {
                    onToggle()
                } label: {
                    Label(
                        reminder.isActive ? "停止監控" : "開始監控",
                        systemImage: reminder.isActive ? "pause.circle" : "play.circle"
                    )
                }

                Button {
                    onToggleFavorite()
                } label: {
                    Label(
                        reminder.isFavorite ? "取消收藏" : "加入收藏",
                        systemImage: reminder.isFavorite ? "star.slash" : "star.fill"
                    )
                }

                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Label("刪除提醒", systemImage: "trash")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("提醒詳情")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("確定要刪除此提醒嗎？", isPresented: $showDeleteConfirmation) {
            Button("刪除", role: .destructive) {
                onDelete()
                dismiss()
            }
            Button("取消", role: .cancel) { }
        }
    }

    private func notificationBadge(icon: String, label: String, isEnabled: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(isEnabled ? .blue : .gray)
            Text(label)
                .font(.caption2)
                .foregroundStyle(isEnabled ? .primary : .secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityLabel("\(label): \(isEnabled ? "已啟用" : "已停用")")
    }
}
