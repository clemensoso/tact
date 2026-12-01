import Cocoa
import ApplicationServices
import Combine

final class NotificationWatcher: ObservableObject {
    static let shared = NotificationWatcher()
    @Published private(set) var status = "Starting banner detection…"
    @Published private(set) var lastDetection: Date?
    @Published private(set) var lastSource = "None"
    private(set) var lastWindowSummary = "No sample"
    var isListening: Bool { windowsAvailable && observedPID != nil }
    private var observer: AXObserver?
    private var observedPID: pid_t?
    private var windowPID: pid_t?
    private var timer: Timer?
    private var lastRefresh: TimeInterval = 0
    private var lastEvent: TimeInterval = -10
    private var presence = BannerPresence()
    private var windowsAvailable = false
    private var pollInFlight = false
    private let queue = DispatchQueue(label: "tact.banners", qos: .utility)

    func start() {
        guard timer == nil else { return }
        refreshObserver()
        sampleWindows()
        timer = Timer(timeInterval: 0.35, repeats: true) { [weak self] _ in
            guard let self else { return }
            let now = ProcessInfo.processInfo.systemUptime
            if now - self.lastRefresh > 3 { self.refreshObserver() }
            self.sampleWindows()
        }
        timer?.tolerance = 0.08
        if let timer { RunLoop.main.add(timer, forMode: .common) }
    }
    private func refreshObserver() {
        lastRefresh = ProcessInfo.processInfo.systemUptime
        let pid = NSWorkspace.shared.runningApplications.first { $0.bundleIdentifier == "com.apple.notificationcenterui" }?.processIdentifier ?? windowPID
        if pid != observedPID {
            detach(); observedPID = pid; windowsAvailable = false
        }
        guard let pid else { status = "Waiting for Notification Center"; return }
        // AX is an optional low-latency hint. Visible-window polling remains
        // active if AX is denied, unsupported, or no creation event is emitted.
        guard AXIsProcessTrusted() else { detach(); return }
        guard observer == nil else { return }
        var created: AXObserver?
        let result = AXObserverCreate(pid, { _, _, _, context in
            guard let context else { return }
            Unmanaged<NotificationWatcher>.fromOpaque(context).takeUnretainedValue().sampleWindows()
        }, &created)
        guard result == .success, let created else { return }
        let added = AXObserverAddNotification(created, AXUIElementCreateApplication(pid),
                                              kAXWindowCreatedNotification as CFString,
                                              Unmanaged.passUnretained(self).toOpaque())
        guard added == .success else { return }
        observer = created
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(created), .defaultMode)
    }
    private func detach() {
        if let observer { CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode) }
        observer = nil
    }
    private func sampleWindows() {
        guard !pollInFlight else { return }
        let preferredPID = observedPID
        pollInFlight = true
        queue.async {
            let raw = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
            // Some macOS versions do not list this system agent in NSWorkspace.
            // Its process owner name is metadata, not a notification/window title.
            let namedPID = raw?.first { info in
                let name = (info[kCGWindowOwnerName as String] as? String ?? "").lowercased().replacingOccurrences(of: " ", with: "")
                return name == "notificationcenter"
            }?[kCGWindowOwnerPID as String] as? Int32
            let pid = namedPID ?? preferredPID
            // Read only geometry/identity keys; never kCGWindowName or contents.
            let windows = raw?.compactMap { info -> BannerWindow? in
                guard let owner = info[kCGWindowOwnerPID as String] as? Int32, owner == pid,
                      let id = info[kCGWindowNumber as String] as? UInt32,
                      let bounds = info[kCGWindowBounds as String] as? [String: Any],
                      let width = bounds["Width"] as? Double, let height = bounds["Height"] as? Double else { return nil }
                return BannerWindow(id: id, owner: owner, width: width, height: height,
                                    alpha: info[kCGWindowAlpha as String] as? Double ?? 0)
            }
            DispatchQueue.main.async {
                self.pollInFlight = false
                if let pid, self.observedPID != pid { self.detach(); self.observedPID = pid }
                if let namedPID { self.windowPID = namedPID }
                guard let windows else { self.windowsAvailable = false; self.status = "Banner metadata unavailable"; return }
                self.windowsAvailable = true
                if !windows.isEmpty {
                    self.lastWindowSummary = windows.prefix(8).map { "\(Int($0.width))×\(Int($0.height)) alpha=\($0.alpha)" }.joined(separator: ", ")
                }
                self.status = pid == nil ? "Waiting for Notification Center" : (self.observer == nil ? "Watching visible banners" : "Watching visible banners · Accessibility helper active")
                if self.presence.update(windows, owner: pid ?? 0) { self.detected() }
            }
        }
    }
    private func detected() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastEvent >= 1 else { return }
        lastEvent = now; lastDetection = Date(); lastSource = "Visible banner window"
        if UserDefaults.standard.bool(forKey: "systemNotificationsEnabled") {
            HapticEngine.shared.playPattern(UserDefaults.standard.string(forKey: "notificationPattern") ?? "single")
        }
    }
}
