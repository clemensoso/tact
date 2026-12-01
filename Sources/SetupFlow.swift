import AppKit
import Combine
import ApplicationServices
import IOKit.hid
import UserNotifications

/// Preview mode walks through the same screens without touching OS permissions.
enum SetupMode { case live, preview }
enum SetupStep: Int, CaseIterable { case welcome, notifications, inputMonitoring, accessibility, mouse }
enum PermissionState { case unknown, allowed, missing }

@MainActor
protocol PermissionClient {
    func state(for step: SetupStep) async -> PermissionState
    func request(for step: SetupStep) async
}

@MainActor
struct MacPermissionClient: PermissionClient {
    func state(for step: SetupStep) async -> PermissionState {
        switch step {
        case .notifications:
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            return (settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional)
                && settings.alertSetting == .enabled ? .allowed : .missing
        case .inputMonitoring: return IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted ? .allowed : .missing
        case .accessibility: return AXIsProcessTrusted() ? .allowed : .missing
        default: return .unknown
        }
    }
    func request(for step: SetupStep) async {
        switch step {
        case .notifications:
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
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
    private let client: PermissionClient
    private let defaults: UserDefaults
    private let completionKey = "tact.setup.completed.v1"
    private var generation = 0

    init(client: PermissionClient? = nil, defaults: UserDefaults = .standard) {
        self.client = client ?? MacPermissionClient(); self.defaults = defaults
    }
    func startIfNeeded() {
        if !defaults.bool(forKey: completionKey) { start(.live) }
    }
    func start(_ mode: SetupMode) {
        generation += 1
        self.mode = mode; step = .welcome; permission = .unknown
        isPresented = true; isChecking = false
    }
    func next() async {
        guard !isChecking else { return }
        if step == .mouse { finish(); return }
        generation += 1
        step = SetupStep(rawValue: step.rawValue + 1)!
        permission = .unknown
        await check(request: true)
    }
    func check(request: Bool = false) async {
        guard !isChecking else { return }
        guard [.notifications, .inputMonitoring, .accessibility].contains(step) else { return }
        if mode == .preview {
            if request { permission = .allowed }
            else if permission == .unknown { permission = .missing }
            return
        }
        let token = generation, checkedStep = step
        isChecking = true
        var state = await client.state(for: checkedStep)
        if state != .allowed && request {
            await client.request(for: checkedStep)
            state = await client.state(for: checkedStep)
        }
        guard token == generation else { return }
        permission = state; isChecking = false
    }
    func simulateMissingPermission() {
        guard mode == .preview else { return }
        permission = .missing
    }
    func finish() {
        generation += 1
        if mode == .live { defaults.set(true, forKey: completionKey) }
        isPresented = false; isChecking = false
    }
}
