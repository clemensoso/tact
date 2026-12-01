import AppKit
import Combine
import UserNotifications

enum PushAccess: String {
    case undecided = "Not requested"
    case denied = "Blocked"
    case bannersOff = "Banners off"
    case allowed = "Allowed"
}
enum PushDelivery { case pending, delivered, missing }

@MainActor
protocol PushNotificationClient {
    func install(delegate: UNUserNotificationCenterDelegate)
    func access() async -> PushAccess
    func authorize() async throws
    func schedule() async throws -> String
    func delivery(of identifier: String) async -> PushDelivery
}

@MainActor
struct MacPushNotificationClient: PushNotificationClient {
    func install(delegate: UNUserNotificationCenterDelegate) { UNUserNotificationCenter.current().delegate = delegate }
    func access() async -> PushAccess {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: return .undecided
        case .authorized: return settings.alertSetting == .enabled ? .allowed : .bannersOff
        // Quiet provisional delivery cannot validate an onscreen test banner.
        case .provisional: return .bannersOff
        default: return .denied
        }
    }
    func authorize() async throws {
        // Apple requires authorization before scheduling. Repeating this checks
        // the saved decision; it does not reset a previous user choice.
        _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }
    func schedule() async throws -> String {
        let content = UNMutableNotificationContent()
        content.title = "A little nudge from tact."
        content.body = "Did you feel that? Your notification test has arrived."
        content.sound = .default
        let identifier = "tact.test.\(UUID().uuidString)"
        try await UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: identifier, content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)))
        return identifier
    }
    func delivery(of identifier: String) async -> PushDelivery {
        let center = UNUserNotificationCenter.current()
        if await center.deliveredNotifications().contains(where: { $0.request.identifier == identifier }) { return .delivered }
        if await center.pendingNotificationRequests().contains(where: { $0.identifier == identifier }) { return .pending }
        return .missing
    }
}

@MainActor
final class PushTest: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = PushTest()
    @Published private(set) var isRunning = false
    @Published private(set) var message = ""
    @Published private(set) var needsSettings = false
    @Published private(set) var access: PushAccess = .undecided
    @Published private(set) var diagnostics = "No test yet."
    private var foregroundID: String?
    private let client: PushNotificationClient
    private let lastDetection: () -> Date?
    private let observerReady: () -> Bool
    private let hapticsEnabled: () -> Bool
    private let wait: () async throws -> Void

    init(client: PushNotificationClient? = nil,
         lastDetection: @escaping () -> Date? = { NotificationWatcher.shared.lastDetection },
         observerReady: @escaping () -> Bool = { NotificationWatcher.shared.isListening },
         hapticsEnabled: @escaping () -> Bool = { UserDefaults.standard.object(forKey: "systemNotificationsEnabled") as? Bool ?? true },
         wait: @escaping () async throws -> Void = { try await Task.sleep(nanoseconds: 7_000_000_000) }) {
        self.client = client ?? MacPushNotificationClient()
        self.lastDetection = lastDetection; self.observerReady = observerReady; self.hapticsEnabled = hapticsEnabled; self.wait = wait
        super.init()
    }
    func prepare() { client.install(delegate: self) }
    func refreshAccess() async { access = await client.access() }

    @discardableResult
    func send() -> Task<Void, Never>? {
        guard !isRunning else { return nil }
        isRunning = true; needsSettings = false; foregroundID = nil
        message = "Checking notifications…"
        return Task { @MainActor in
            defer { isRunning = false }
            var scheduledID: String?
            do {
                prepare() // Set the foreground delegate on every test, not only startup.
                try await client.authorize()
                access = await client.access()
                diagnostics = "Permission: \(access.rawValue)"
                switch access {
                case .allowed: break
                case .bannersOff:
                    needsSettings = true
                    message = "Banners are off. Enable them for tact in Notifications."
                    return
                case .denied:
                    needsSettings = true
                    message = "Notifications are blocked. macOS won’t ask again; enable tact in Settings."
                    return
                case .undecided:
                    needsSettings = true
                    message = "macOS hasn’t granted notification access. Open Settings and enable tact."
                    return
                }
                let started = Date()
                let identifier = try await client.schedule()
                scheduledID = identifier
                message = "Your test arrives in two seconds…"
                try await wait()
                let delivery = await client.delivery(of: identifier)
                let foreground = foregroundID == identifier
                let observed = lastDetection().map { $0 >= started } ?? false
                diagnostics = "Permission: \(access.rawValue)\nScheduled: yes\nmacOS delivery: \(delivery)\nForeground callback: \(foreground)\nBanner observer active: \(observerReady())\nObserver activity: \(observed)"
                if delivery == .delivered || foreground {
                    if observed {
                        message = hapticsEnabled() ? "Test delivered. Banner activity detected — did you feel it?" : "Test delivered. Banner detected; notification haptics are off."
                    }
                    else if !observerReady() { message = "Test delivered, but banner detection is not ready. Check Permissions & diagnostics." }
                    else { message = "Test delivered, but no banner was detected. Check Focus and banner settings." }
                } else if delivery == .pending {
                    message = "macOS still has the test queued. Check Focus and notification settings."
                } else {
                    message = "No delivery confirmed. Check tact in Notifications, then try again."
                }
            } catch is CancellationError {
                message = "Test cancelled."
            } catch {
                let error = error as NSError
                diagnostics = "Permission: \(access.rawValue)\nScheduled: \(scheduledID != nil)\nError: \(error.domain) (\(error.code)): \(error.localizedDescription)"
                needsSettings = true
                message = "macOS couldn’t send the test: \(error.localizedDescription)"
            }
        }
    }
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let identifier = notification.request.identifier
        Task { @MainActor in self.foregroundID = identifier }
        // Foreground delivery is evidence, not a substitute haptic trigger.
        completionHandler([.banner, .list, .sound])
    }
}
