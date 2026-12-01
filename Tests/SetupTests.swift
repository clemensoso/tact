import Foundation

@MainActor
final class FakePermissions: PermissionClient {
    var states: [SetupStep: PermissionState] = [:]
    var requests: [SetupStep] = []
    var reads = 0
    var fails = false
    func state(for step: SetupStep) async -> PermissionState { reads += 1; return states[step] ?? .missing }
    func request(for step: SetupStep) async throws {
        requests.append(step)
        if fails { throw NSError(domain: "SetupFixture", code: 1, userInfo: [NSLocalizedDescriptionKey: "Permission service unavailable"]) }
        states[step] = .allowed
    }
}
@main
struct SetupTests {
    @MainActor static func main() async {
        let suite = "tact.setup.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var checks = 0
        func check(_ condition: Bool, _ message: String) { guard condition else { fatalError(message) }; checks += 1 }
        let client = FakePermissions()
        let flow = SetupFlow(client: client, defaults: defaults)
        flow.startIfNeeded()
        check(flow.isPresented && flow.step == .welcome, "first launch starts setup")
        await flow.next()
        check(client.requests.isEmpty && flow.step == .notifications, "Context is shown before requesting access")
        await flow.grantAndContinue()
        check(client.requests == [.notifications] && flow.step == .inputMonitoring, "Notification grant moves to mouse step")
        await flow.grantAndContinue()
        check(client.requests == [.notifications,.inputMonitoring], "HID permission requested separately")
        await flow.back()
        check(flow.step == .inputMonitoring && flow.permission == .allowed, "Back checks actual state")
        await flow.next(); await flow.grantAndContinue()
        check(client.requests.last == .accessibility && flow.step == .mouse, "AX request advances to test")
        await flow.next()
        check(!flow.isPresented, "setup finishes")
        flow.startIfNeeded()
        check(!flow.isPresented, "completed setup does not repeat")
        flow.start(.live); await flow.next(); await flow.grantAndContinue()
        check(client.requests.count == 3, "Granted rights not requested again")
        flow.finish()
        let reads = client.reads
        flow.start(.preview)
        for _ in 0..<4 { await flow.next() }
        flow.finish()
        check(client.reads == reads && client.requests.count == 3, "Preview never calls permission client")
        flow.start(.preview); await flow.next(); flow.simulateMissingPermission()
        check(flow.permission == .missing, "Preview missing state")
        await flow.check(request: true); await flow.check()
        check(flow.permission == .allowed, "Preview focus refresh preserves state")
        flow.finish()
        let failedClient = FakePermissions(); failedClient.fails = true
        let failed = SetupFlow(client: failedClient, defaults: defaults)
        failed.start(.live); await failed.next(); await failed.grantAndContinue()
        check(failed.errorMessage == "Permission service unavailable" && failed.step == .notifications, "Permission errors not swallowed or advanced")
        defaults.removePersistentDomain(forName: suite)
        let fresh = SetupFlow(client: client, defaults: defaults)
        fresh.start(.preview); fresh.finish(); fresh.startIfNeeded()
        check(fresh.isPresented && fresh.mode == .live, "Preview does not complete real setup")
        print("Passed \(checks) onboarding checks; no OS requests")
    }
}
