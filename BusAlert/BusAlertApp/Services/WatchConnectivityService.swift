import Foundation
import WatchConnectivity
import BusAlertKit

/// iOS-side WatchConnectivity service for syncing reminders to Apple Watch.
final class PhoneWatchConnectivityService: NSObject, ObservableObject {
    static let shared = PhoneWatchConnectivityService()

    @Published private(set) var isReachable = false
    private var syncService: iCloudSyncService?

    override init() {
        super.init()
    }

    // MARK: - Setup

    func configure(syncService: iCloudSyncService) {
        self.syncService = syncService
        activateSession()
    }

    private func activateSession() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    // MARK: - Sync

    /// Sends current reminders to Apple Watch via application context.
    func syncRemindersToWatch(_ reminders: [Reminder]) {
        guard WCSession.default.activationState == .activated else { return }
        guard let encoded = try? JSONEncoder().encode(reminders) else { return }

        let context: [String: Any] = ["reminders": encoded]
        try? WCSession.default.updateApplicationContext(context)
    }

    /// Sends an immediate message to the Watch.
    func sendMessage(_ message: [String: Any], replyHandler: (([String: Any]) -> Void)? = nil) {
        guard WCSession.default.isReachable else { return }
        WCSession.default.sendMessage(message, replyHandler: replyHandler)
    }
}

// MARK: - WCSessionDelegate

extension PhoneWatchConnectivityService: WCSessionDelegate {
    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        DispatchQueue.main.async { [weak self] in
            self?.isReachable = session.isReachable
        }
    }

    func sessionDidBecomeInactive(_ session: WCSession) { }

    func sessionDidDeactivate(_ session: WCSession) {
        WCSession.default.activate()
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async { [weak self] in
            self?.isReachable = session.isReachable
        }
    }

    func session(
        _ session: WCSession,
        didReceiveApplicationContext applicationContext: [String: Any]
    ) {
        // Receive updates from Watch
        guard let data = applicationContext["reminders"] as? Data,
              let reminders = try? JSONDecoder().decode([Reminder].self, from: data)
        else { return }

        DispatchQueue.main.async { [weak self] in
            self?.syncService?.saveReminders(reminders)
        }
    }
}
