import Foundation
import WatchConnectivity
import BusAlertKit

/// Watch-side WatchConnectivity service for receiving reminders from iPhone.
final class WatchConnectivityService: NSObject, ObservableObject {
    static let shared = WatchConnectivityService()

    @Published private(set) var reminders: [Reminder] = []
    @Published private(set) var isReachable = false

    override init() {
        super.init()
    }

    // MARK: - Setup

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    // MARK: - Sync

    /// Sends updated reminders back to iPhone.
    func syncRemindersToPhone(_ reminders: [Reminder]) {
        guard WCSession.default.activationState == .activated else { return }
        guard let encoded = try? JSONEncoder().encode(reminders) else { return }

        let context: [String: Any] = ["reminders": encoded]
        try? WCSession.default.updateApplicationContext(context)
    }
}

// MARK: - WCSessionDelegate

extension WatchConnectivityService: WCSessionDelegate {
    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        DispatchQueue.main.async { [weak self] in
            self?.isReachable = session.isReachable

            // Load any existing application context
            if let data = session.receivedApplicationContext["reminders"] as? Data,
               let reminders = try? JSONDecoder().decode([Reminder].self, from: data) {
                self?.reminders = reminders
            }
        }
    }

    func session(
        _ session: WCSession,
        didReceiveApplicationContext applicationContext: [String: Any]
    ) {
        guard let data = applicationContext["reminders"] as? Data,
              let reminders = try? JSONDecoder().decode([Reminder].self, from: data)
        else { return }

        DispatchQueue.main.async { [weak self] in
            self?.reminders = reminders
        }
    }

    func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any]
    ) {
        // Handle immediate messages from iPhone
    }
}
