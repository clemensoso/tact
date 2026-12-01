import AppKit
import Combine
import UserNotifications

enum PushAccess { case undecided, denied, bannersOff, allowed }

@MainActor
protocol PushNotificationClient {
    func access() async -> PushAccess
    func authorize() async throws
    func schedule() async throws
}

@MainActor
struct MacPushNotificationClient: PushNotificationClient {
    func access() async -> PushAccess {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: return .undecided
        case .authorized, .provisional: return settings.alertSetting == .enabled ? .allowed : .bannersOff
        default: return .denied
        }
    }
    func authorize() async throws {
        _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }
    func schedule() async throws {
        let content = UNMutableNotificationContent()
        content.title = "A little nudge from tact."
        content.body = "If you feel a tap, your notification haptics are working."
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "tact.test.\(UUID().uuidString)", content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        )
        try await UNUserNotificationCenter.current().add(request)
    }
}

/// Requests and schedules an actual macOS banner. Haptics are deliberately
/// left to NotificationWatcher, so this exercises the notification path.
@MainActor
final class PushTest: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = PushTest()
    @Published private(set) var isRunning = false
    @Published private(set) var message = "Send a real macOS banner. Feel it through your mouse."
    @Published private(set) var needsSettings = false
    private let client: PushNotificationClient
    private let lastDetection: () -> Date?
    private let wait: () async throws -> Void

    init(client: PushNotificationClient? = nil,
         lastDetection: @escaping () -> Date? = { NotificationWatcher.shared.lastDetection },
         wait: @escaping () async throws -> Void = { try await Task.sleep(nanoseconds: 10_000_000_000) }) {
        self.client = client ?? MacPushNotificationClient(); self.lastDetection = lastDetection; self.wait = wait
        super.init()
    }

    func prepare() {
        UNUserNotificationCenter.current().delegate = self
    }

    @discardableResult
    func send() -> Task<Void, Never>? {
        guard !isRunning else { return nil }
        isRunning = true
        needsSettings = false
        message = "Checking notification permission…"
        return Task { @MainActor in
            defer { isRunning = false }
            do {
                var access = await client.access()
                if case .undecided = access {
                    try await client.authorize()
                    access = await client.access()
                }
                switch access {
                case .allowed: break
                case .bannersOff:
                    needsSettings = true
                    message = "Enable banners for tact in System Settings → Notifications."
                    return
                case .denied, .undecided:
                    needsSettings = true
                    message = "Allow tact in System Settings → Notifications, then try again."
                    return
                }
                // Record before scheduling; the AX observer is the only haptic trigger.
                let started = Date()
                try await client.schedule()
                message = "Banner scheduled. Waiting for Notification Center…"
                try await wait()
                let observed = lastDetection().map { $0 >= started } ?? false
                if observed {
                    message = "Banner activity detected. Did you feel the tap?"
                } else {
                    message = "No banner activity detected. Check Focus, banners and Accessibility."
                }
            } catch is CancellationError {
                message = "Test cancelled."
            } catch {
                message = "Couldn’t send the test: \(error.localizedDescription)"
            }
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Foreground presentation only; never call HapticEngine from here.
        completionHandler([.banner, .list, .sound])
    }
}
