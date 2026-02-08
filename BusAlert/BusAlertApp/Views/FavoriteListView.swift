import SwiftUI
import BusAlertKit

/// View displaying saved favorite reminders for quick activation.
struct FavoriteListView: View {
    @ObservedObject var viewModel: ReminderListViewModel
    @State private var reminderToDelete: Reminder?
    @State private var showDeleteConfirmation = false

    var body: some View {
        NavigationStack {
            Group {
                if favoriteReminders.isEmpty {
                    emptyState
                } else {
                    favoriteList
                }
            }
            .navigationTitle("常用提醒")
            .confirmationDialog(
                "確定要刪除此提醒嗎？",
                isPresented: $showDeleteConfirmation,
                presenting: reminderToDelete
            ) { reminder in
                Button("刪除", role: .destructive) {
                    viewModel.deleteReminder(reminder)
                }
                Button("取消", role: .cancel) { }
            } message: { reminder in
                Text("「\(reminder.routeName ?? reminder.routeId) - \(reminder.stopName ?? reminder.stopId)」將被永久刪除")
            }
        }
    }

    private var favoriteReminders: [Reminder] {
        viewModel.reminders.filter { $0.isFavorite }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        ContentUnavailableView {
            Label("尚無常用提醒", systemImage: "star.slash")
        } description: {
            Text("在提醒列表中將常用的提醒加入收藏")
        }
    }

    // MARK: - List

    private var favoriteList: some View {
        List {
            ForEach(favoriteReminders) { reminder in
                FavoriteRow(
                    reminder: reminder,
                    onActivate: { viewModel.toggleReminder(reminder) },
                    onRemoveFavorite: { viewModel.toggleFavorite(reminder) }
                )
            }
            .onDelete { offsets in
                if let index = offsets.first {
                    reminderToDelete = favoriteReminders[index]
                    showDeleteConfirmation = true
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

// MARK: - Favorite Row

private struct FavoriteRow: View {
    let reminder: Reminder
    var onActivate: () -> Void
    var onRemoveFavorite: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "star.fill")
                .foregroundStyle(.yellow)
                .font(.caption)

            VStack(alignment: .leading, spacing: 2) {
                Text(reminder.routeName ?? reminder.routeId)
                    .font(.headline)
                Text(reminder.stopName ?? reminder.stopId)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("提前 \(reminder.advanceStops) 站")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            Button {
                onActivate()
            } label: {
                Text(reminder.isActive ? "停用" : "啟用")
                    .font(.caption)
                    .fontWeight(.semibold)
            }
            .buttonStyle(.borderedProminent)
            .tint(reminder.isActive ? .red : .blue)
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                onRemoveFavorite()
            } label: {
                Label("取消收藏", systemImage: "star.slash")
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(reminder.routeName ?? reminder.routeId)，\(reminder.stopName ?? reminder.stopId)，\(reminder.isActive ? "已啟用" : "已停用")"
        )
    }
}
