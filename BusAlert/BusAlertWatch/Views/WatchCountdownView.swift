import SwiftUI
import BusAlertKit

/// WatchOS countdown view showing bus arrival time.
struct WatchCountdownView: View {
    let reminder: Reminder
    @State private var arrivalTime: String = "--"
    @State private var statusText: String = "載入中..."

    var body: some View {
        VStack(spacing: 12) {
            // Route name
            Text(reminder.routeName ?? reminder.routeId)
                .font(.headline)

            // Countdown
            Text(arrivalTime)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(arrivalTimeColor)

            // Stop name
            Text(reminder.stopName ?? reminder.stopId)
                .font(.caption)
                .foregroundStyle(.secondary)

            // Status
            Text(statusText)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .navigationTitle("倒數")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var arrivalTimeColor: Color {
        // Default color when we can't determine time
        .blue
    }
}
