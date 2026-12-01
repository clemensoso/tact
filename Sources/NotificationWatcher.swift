import Cocoa
import ApplicationServices
import Combine

final class NotificationWatcher: ObservableObject {
    static let shared = NotificationWatcher()
    @Published private(set) var status = "Checking Accessibility permission..."
    @Published private(set) var lastDetection: Date?
    private var observer: AXObserver?
    private var observedPID: pid_t?
    private var timer: Timer?
    private var lastEvent: TimeInterval = 0

    // Main run loop owns observer, timer, and callbacks. Retry after permission
    // changes or Notification Center restart instead of silently giving up.
    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.refresh() }
    }
    private func refresh() {
        guard AXIsProcessTrusted() else {
            detach(); status = "Enable Accessibility for notification detection"; return
        }
        guard let app = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == "com.apple.notificationcenterui" }) else {
            detach(); status = "Waiting for Notification Center"; return
        }
        guard observedPID != app.processIdentifier else { return }
        detach()
        var created: AXObserver?
        let result = AXObserverCreate(app.processIdentifier, { _, _, _, context in
            guard let context else { return }
            Unmanaged<NotificationWatcher>.fromOpaque(context).takeUnretainedValue().detected()
        }, &created)
        guard result == .success, let created else { status = "Cannot observe Notification Center (\(result.rawValue))"; return }
        let element = AXUIElementCreateApplication(app.processIdentifier)
        let added = AXObserverAddNotification(created, element, kAXWindowCreatedNotification as CFString,
                                              Unmanaged.passUnretained(self).toOpaque())
        guard added == .success else { status = "Notification observation unavailable (\(added.rawValue))"; return }
        observer = created
        observedPID = app.processIdentifier
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(created), .defaultMode)
        status = "Watching Notification Center windows"
    }
    private func detach() {
        if let observer { CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode) }
        observer = nil; observedPID = nil
    }
    private func detected() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastEvent >= 1, UserDefaults.standard.bool(forKey: "systemNotificationsEnabled") else { return }
        lastEvent = now
        lastDetection = Date()
        let pattern = UserDefaults.standard.string(forKey: "notificationPattern") ?? "single"
        HapticEngine.shared.playPattern(pattern)
    }
}
