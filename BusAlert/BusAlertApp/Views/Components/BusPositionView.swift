import SwiftUI
import BusAlertKit

extension Components {
    /// Displays bus positions along a route in a visual timeline.
    struct BusPositionView: View {
        let positions: [BusPosition]
        let targetStopId: String

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(positions.indices, id: \.self) { index in
                    let position = positions[index]
                    HStack(spacing: 8) {
                        // Bus icon
                        Image(systemName: "bus.fill")
                            .font(.caption)
                            .foregroundStyle(
                                position.eventType == .arriving ? .green : .blue
                            )

                        // Plate number
                        Text(position.plateNumber)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Spacer()

                        // Event type
                        Text(position.eventType == .arriving ? "進站中" : "已離站")
                            .font(.caption2)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(
                                position.eventType == .arriving
                                    ? Color.green.opacity(0.2)
                                    : Color.blue.opacity(0.2),
                                in: Capsule()
                            )

                        // Sequence number
                        Text("第 \(position.stopSequence) 站")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)

                    if index < positions.count - 1 {
                        Divider()
                    }
                }
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
    }
}
