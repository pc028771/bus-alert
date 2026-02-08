import SwiftUI
import BusAlertKit

extension Components {
    /// Displays rush advice with color coding and icon.
    struct RushAdviceView: View {
        let advice: RushAdvisor.Advice

        var body: some View {
            HStack(spacing: 12) {
                Image(systemName: iconName)
                    .font(.title)
                    .foregroundStyle(adviceColor)

                VStack(alignment: .leading, spacing: 2) {
                    Text("趕路建議")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(advice.displayText)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(adviceColor)
                }

                Spacer()
            }
            .padding()
            .background(adviceColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("趕路建議：\(advice.displayText)")
        }

        private var iconName: String {
            switch advice {
            case .relaxed: return "figure.walk"
            case .normal: return "figure.walk"
            case .hurry: return "figure.walk.motion"
            case .run: return "figure.run"
            case .unlikely: return "xmark.circle"
            }
        }

        private var adviceColor: Color {
            switch advice {
            case .relaxed, .normal: return .green
            case .hurry: return .orange
            case .run: return .red
            case .unlikely: return .gray
            }
        }
    }
}
