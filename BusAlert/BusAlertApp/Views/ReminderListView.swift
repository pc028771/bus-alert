import SwiftUI
import BusAlertKit

/// Main view displaying all reminders with active/inactive sections.
struct ReminderListView: View {
    @ObservedObject var viewModel: ReminderListViewModel
    @State private var showingAddReminder = false

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.reminders.isEmpty {
                    emptyState
                } else {
                    reminderList
                }
            }
            .navigationTitle("提醒")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddReminder = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("新增提醒")
                }
            }
            .sheet(isPresented: $showingAddReminder) {
                // Will be connected to route search flow
                Text("新增提醒")
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        ContentUnavailableView {
            Label("尚無提醒", systemImage: "bell.slash")
        } description: {
            Text("點擊右上角的 + 號新增公車到站提醒")
        } actions: {
            Button("新增提醒") {
                showingAddReminder = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Reminder List

    private var reminderList: some View {
        List {
            if !viewModel.activeReminders.isEmpty {
                Section("監控中") {
                    ForEach(viewModel.activeReminders) { reminder in
                        ReminderRow(
                            reminder: reminder,
                            onToggle: { viewModel.toggleReminder(reminder) },
                            onToggleFavorite: { viewModel.toggleFavorite(reminder) }
                        )
                    }
                    .onDelete { offsets in
                        let remindersToDelete = offsets.map { viewModel.activeReminders[$0] }
                        for reminder in remindersToDelete {
                            viewModel.deleteReminder(reminder)
                        }
                    }
                }
            }

            if !viewModel.inactiveReminders.isEmpty {
                Section("已停用") {
                    ForEach(viewModel.inactiveReminders) { reminder in
                        ReminderRow(
                            reminder: reminder,
                            onToggle: { viewModel.toggleReminder(reminder) },
                            onToggleFavorite: { viewModel.toggleFavorite(reminder) }
                        )
                    }
                    .onDelete { offsets in
                        let remindersToDelete = offsets.map { viewModel.inactiveReminders[$0] }
                        for reminder in remindersToDelete {
                            viewModel.deleteReminder(reminder)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

// MARK: - Reminder Row

private struct ReminderRow: View {
    let reminder: Reminder
    var onToggle: () -> Void
    var onToggleFavorite: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(reminder.routeName ?? reminder.routeId)
                        .font(.headline)
                    if reminder.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                    }
                }
                Text(reminder.stopName ?? reminder.stopId)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("提前 \(reminder.advanceStops) 站提醒")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            // Notification method indicators
            HStack(spacing: 4) {
                if reminder.notificationPreferences.vibration {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .font(.caption2)
                }
                if reminder.notificationPreferences.notification {
                    Image(systemName: "bell.fill")
                        .font(.caption2)
                }
                if reminder.notificationPreferences.speech {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.caption2)
                }
            }
            .foregroundStyle(.secondary)

            Toggle("", isOn: .init(
                get: { reminder.isActive },
                set: { _ in onToggle() }
            ))
            .labelsHidden()
        }
        .padding(.vertical, 2)
        .swipeActions(edge: .leading) {
            Button {
                onToggleFavorite()
            } label: {
                Label(
                    reminder.isFavorite ? "取消收藏" : "加入收藏",
                    systemImage: reminder.isFavorite ? "star.slash" : "star.fill"
                )
            }
            .tint(.yellow)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(reminder.routeName ?? reminder.routeId) 路線，\(reminder.stopName ?? reminder.stopId) 站，提前 \(reminder.advanceStops) 站提醒"
        )
        .accessibilityValue(reminder.isActive ? "已啟用" : "已停用")
    }
}
