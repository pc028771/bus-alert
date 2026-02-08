import SwiftUI
import BusAlertKit

/// Main countdown view showing bus arrival countdown with rush advice.
struct CountdownView: View {
    @ObservedObject var viewModel: CountdownViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                headerSection

                // Countdown timer
                countdownSection

                // Rush advice
                rushAdviceSection

                // Distance info
                distanceSection

                // Bus position
                busPositionSection

                // Stop button
                Button("停止倒數") {
                    viewModel.stopCountdown()
                    dismiss()
                }
                .buttonStyle(.bordered)
                .tint(.red)
                .padding(.top)
            }
            .padding()
        }
        .navigationTitle("趕車倒數")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.startCountdown()
            // Keep screen on
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            viewModel.stopCountdown()
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: - Sections

    private var headerSection: some View {
        VStack(spacing: 4) {
            Text(viewModel.reminder.routeName ?? viewModel.reminder.routeId)
                .font(.title)
                .fontWeight(.bold)
            Text(viewModel.reminder.stopName ?? viewModel.reminder.stopId)
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var countdownSection: some View {
        VStack(spacing: 8) {
            Text("預計到站")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(viewModel.formattedArrivalTime)
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .foregroundStyle(arrivalTimeColor)
                .contentTransition(.numericText())

            if let status = viewModel.arrivalEstimation?.stopStatus {
                Text(status.displayName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("預計到站 \(viewModel.formattedArrivalTime)")
    }

    private var rushAdviceSection: some View {
        Components.RushAdviceView(advice: viewModel.rushAdvice)
    }

    private var distanceSection: some View {
        HStack(spacing: 20) {
            InfoCard(
                title: "距離站牌",
                value: viewModel.formattedDistance,
                icon: "figure.walk"
            )
            InfoCard(
                title: "步行時間",
                value: viewModel.formattedWalkingTime,
                icon: "clock"
            )
        }
    }

    private var busPositionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("公車位置")
                .font(.headline)

            if viewModel.busPositions.isEmpty {
                Text("暫無公車位置資訊")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Components.BusPositionView(
                    positions: viewModel.busPositions,
                    targetStopId: viewModel.reminder.stopId
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var arrivalTimeColor: Color {
        guard let seconds = viewModel.arrivalEstimation?.estimatedArrivalTime else {
            return .secondary
        }
        if seconds <= 60 { return .red }
        if seconds <= 180 { return .orange }
        return .primary
    }
}

// MARK: - Info Card

private struct InfoCard: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.blue)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(value)")
    }
}

// Namespace for component views
enum Components {}
