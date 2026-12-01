import AppKit
import Combine
import ApplicationServices
import IOKit.hid
import UserNotifications

/// Preview mode walks through the same screens without touching OS permissions.
enum SetupMode { case live, preview }
enum SetupStep: Int, CaseIterable { case welcome, inputMonitoring, mouse, notifications, accessibility }
enum PermissionState { case unknown, allowed, missing }

@MainActor
protocol PermissionClient {
    func state(for step: SetupStep) async -> PermissionState
    func request(for step: SetupStep) async throws
}

@MainActor
struct MacPermissionClient: PermissionClient {
    func state(for step: SetupStep) async -> PermissionState {
        switch step {
        case .notifications:
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            return settings.authorizationStatus == .authorized && settings.alertSetting == .enabled ? .allowed : .missing
        case .inputMonitoring: return IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted ? .allowed : .missing
        case .accessibility: return AXIsProcessTrusted() ? .allowed : .missing
        default: return .unknown
        }
    }
    func request(for step: SetupStep) async throws {
        switch step {
        case .notifications:
            _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        case .inputMonitoring: _ = IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
        case .accessibility:
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
            _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
        default: break
        }
    }
}

@MainActor
final class SetupFlow: ObservableObject {
    static let shared = SetupFlow()
    @Published private(set) var isPresented = false
    @Published private(set) var step: SetupStep = .welcome
    @Published private(set) var mode: SetupMode = .live
    @Published private(set) var permission: PermissionState = .unknown
    @Published private(set) var isChecking = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var mouseReport = MouseConnectionReport.unchecked
    @Published private(set) var tapAcknowledged = false
    @Published private(set) var mouseConfirmed = false
    @Published private(set) var accessChecked = false
    private let client: PermissionClient
    private let defaults: UserDefaults
    private let mouseClient: MouseSetupClient
    private let completionKey = "tact.setup.completed.v2"
    private var generation = 0

    init(client: PermissionClient? = nil, mouseClient: MouseSetupClient? = nil, defaults: UserDefaults = .standard) {
        self.client = client ?? MacPermissionClient(); self.mouseClient = mouseClient ?? MacMouseClient(); self.defaults = defaults
    }
    func startIfNeeded() async {
        if !defaults.bool(forKey: completionKey) { start(.live); return }
        // A rebuild or revoked permission must lead back to a repair step,
        // rather than leaving a previously completed setup falsely green.
        if await client.state(for: .inputMonitoring) != .allowed {
            start(.live); step = .inputMonitoring
            await check()
        }
    }
    func start(_ mode: SetupMode) {
        generation += 1
        if mode == .live { defaults.set(false, forKey: completionKey) }
        self.mode = mode; step = .welcome; permission = .unknown
        isPresented = true; isChecking = false; errorMessage = nil
        mouseReport = .unchecked; tapAcknowledged = false; mouseConfirmed = false; accessChecked = false
    }
    func next() async {
        guard !isChecking else { return }
        if step == .inputMonitoring && !accessChecked { return }
        if step == .mouse && !mouseConfirmed { return }
        if step == .accessibility {
            if mode == .live {
                let currentAccess = await client.state(for: .inputMonitoring)
                if currentAccess != .allowed {
                    step = .inputMonitoring; permission = .missing; accessChecked = false; mouseConfirmed = false
                    return
                }
            }
            finish(); return
        }
        generation += 1
        step = SetupStep(rawValue: step.rawValue + 1)!
        permission = .unknown; errorMessage = nil
        if step == .mouse { await inspectMouse() }
        else { await check() }
    }
    func check(request: Bool = false) async {
        guard !isChecking else { return }
        guard [.notifications, .inputMonitoring, .accessibility].contains(step) else { return }
        if mode == .preview {
            if request { permission = .allowed }
            else if permission == .unknown { permission = .missing }
            if step == .inputMonitoring { accessChecked = permission == .allowed }
            return
        }
        let token = generation, checkedStep = step
        isChecking = true; errorMessage = nil
        var state = await client.state(for: checkedStep)
        if state != .allowed && request {
            do { try await client.request(for: checkedStep) }
            catch {
                guard token == generation else { return }
                errorMessage = error.localizedDescription
            }
            state = await client.state(for: checkedStep)
        }
        guard token == generation else { return }
        permission = state; isChecking = false
        if checkedStep == .inputMonitoring { accessChecked = state == .allowed }
    }
    func grantAndContinue() async {
        if permission != .allowed { await check(request: true) }
        if permission == .allowed { await next() }
    }
    func inspectMouse() async {
        guard !isChecking else { return }
        let token = generation
        isChecking = true; tapAcknowledged = false; mouseConfirmed = false
        mouseReport = .init(state: .checking, detail: "")
        let report = mode == .preview ? MouseConnectionReport(state: .ready, detail: "Preview mouse") : await mouseClient.inspect()
        guard token == generation else { return }
        mouseReport = report; isChecking = false
    }
    func testMouse() async {
        guard !isChecking, mouseReport.state == .ready else { return }
        let token = generation
        isChecking = true; errorMessage = nil
        let result: MouseTapResult = mode == .preview ? .acknowledged : await mouseClient.tap()
        guard token == generation else { return }
        isChecking = false
        switch result {
        case .acknowledged: tapAcknowledged = true
        case .failed(let reason):
            errorMessage = reason
            tapAcknowledged = false
            mouseReport = .init(state: .communicationFailed, detail: reason)
        }
    }
    func confirmMouse() async {
        guard tapAcknowledged else { return }
        mouseConfirmed = true
        await next()
    }
    func showApp() {
        guard mode == .live else { return }
        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
    }
    func restartApp() {
        guard mode == .live else { return }
        do { try relaunchTact() } catch { errorMessage = error.localizedDescription }
    }
    func deferSetup() {
        generation += 1; isPresented = false; isChecking = false
        // Do not claim completion. The next launch returns to setup.
    }
    func back() async {
        guard !isChecking, step.rawValue > 0 else { return }
        generation += 1
        step = SetupStep(rawValue: step.rawValue - 1)!
        permission = .unknown; errorMessage = nil
        if step == .mouse { await inspectMouse() } else { await check() }
    }
    func openSettings() {
        guard mode == .live else { return }
        switch step {
        case .notifications: SettingsPage.notifications.open()
        case .inputMonitoring: SettingsPage.inputMonitoring.open()
        case .accessibility: SettingsPage.accessibility.open()
        case .mouse:
            if mouseReport.state == .needsAccess { SettingsPage.inputMonitoring.open() }
            else { SettingsPage.bluetooth.open() }
        default: break
        }
    }
    func simulateMissingPermission() {
        guard mode == .preview else { return }
        permission = .missing
        if step == .inputMonitoring { accessChecked = false }
    }
    func simulateMouseState(_ state: MouseConnectionState) {
        guard mode == .preview else { return }
        step = .mouse; isChecking = false; tapAcknowledged = false; mouseConfirmed = false
        mouseReport = .init(state: state, detail: "Preview state")
    }
    func finish() {
        generation += 1
        guard mode == .preview || (accessChecked && mouseConfirmed) else { return }
        if mode == .live { defaults.set(true, forKey: completionKey) }
        isPresented = false; isChecking = false
    }
}
