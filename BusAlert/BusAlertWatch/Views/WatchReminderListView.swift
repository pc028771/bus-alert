import SwiftUI
import BusAlertKit

/// WatchOS reminder list view.
struct WatchReminderListView: View {
    @ObservedObject var connectivityService: WatchConnectivityService

    var body: some View {
        NavigationStack {
            Group {
                if connectivityService.reminders.isEmpty {
                    emptyState
                } else {
                    reminderList
                }
            }
            .navigationTitle("提醒")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "bell.slash")
                .font(.title)
                .foregroundStyle(.secondary)
            Text("尚無提醒")
                .font(.headline)
            Text("請在 iPhone 上設定提醒")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var reminderList: some View {
        List {
            ForEach(connectivityService.reminders) { reminder in
                WatchReminderRow(
                    reminder: reminder,
                    onToggle: { toggleReminder(reminder) }
                )
            }
        }
    }

    private func toggleReminder(_ reminder: Reminder) {
        var updated = connectivityService.reminders
        if let index = updated.firstIndex(where: { $0.id == reminder.id }) {
            updated[index].isActive.toggle()
            updated[index].updatedAt = Date()
            connectivityService.syncRemindersToPhone(updated)
        }
    }
}

// MARK: - Watch Reminder Row

private struct WatchReminderRow: View {
    let reminder: Reminder
    var onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(reminder.routeName ?? reminder.routeId)
                        .font(.headline)
                    Spacer()
                    Circle()
                        .fill(reminder.isActive ? .green : .gray)
                        .frame(width: 8, height: 8)
                }
                Text(reminder.stopName ?? reminder.stopId)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
