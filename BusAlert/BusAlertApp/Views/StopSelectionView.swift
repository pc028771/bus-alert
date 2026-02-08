import SwiftUI
import BusAlertKit

/// View for selecting a stop on a route to set up a reminder.
struct StopSelectionView: View {
    @ObservedObject var viewModel: RouteSearchViewModel
    var onStopSelected: (RouteStop) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if let route = viewModel.selectedRoute {
                // Direction picker
                Picker("方向", selection: $viewModel.selectedDirection) {
                    Text("去程 → \(route.destinationStop)").tag(0)
                    Text("返程 → \(route.departureStop)").tag(1)
                }
                .pickerStyle(.segmented)
                .padding()
            }

            if viewModel.isLoadingStops {
                ProgressView("載入站牌中...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(viewModel.currentDirectionStops, id: \.stopSequence) { routeStop in
                        StopRow(
                            routeStop: routeStop,
                            stopName: viewModel.stopName(for: routeStop.stopId)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            onStopSelected(routeStop)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(viewModel.selectedRoute?.routeNumber ?? "選擇站牌")
        .alert("錯誤", isPresented: .constant(viewModel.error != nil)) {
            Button("確定") { }
        } message: {
            if let error = viewModel.error {
                Text(error)
            }
        }
    }
}

// MARK: - Stop Row

private struct StopRow: View {
    let routeStop: RouteStop
    let stopName: String

    var body: some View {
        HStack {
            Text("\(routeStop.stopSequence)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 30, alignment: .center)

            Circle()
                .fill(.blue)
                .frame(width: 8, height: 8)

            Text(stopName)
                .font(.body)

            Spacer()

            Image(systemName: "bell.badge")
                .font(.caption)
                .foregroundStyle(.blue)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("第 \(routeStop.stopSequence) 站，\(stopName)")
        .accessibilityHint("點擊設定到站提醒")
    }
}
