import Foundation

@MainActor
final class FakePermissions: PermissionClient {
    var states: [SetupStep: PermissionState] = [:]
    var requests: [SetupStep] = []
    var reads = 0
    func state(for step: SetupStep) async -> PermissionState { reads += 1; return states[step] ?? .missing }
    func request(for step: SetupStep) async { requests.append(step); states[step] = .allowed }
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
        check(client.requests == [.notifications] && flow.permission == .allowed, "notification permission requested on entry")
        await flow.next()
        check(client.requests == [.notifications,.inputMonitoring], "HID permission requested next")
        await flow.next()
        check(client.requests.last == .accessibility, "AX requested on its own step")
        await flow.next(); await flow.next()
        check(!flow.isPresented, "setup finishes")
        flow.startIfNeeded()
        check(!flow.isPresented, "completed setup does not repeat automatically")
        flow.start(.live); await flow.next()
        check(client.requests.count == 3, "granted rights do not get requested again")
        flow.finish()
        let reads = client.reads
        flow.start(.preview)
        for _ in 0..<4 { await flow.next() }
        flow.finish()
        check(client.reads == reads && client.requests.count == 3, "preview never calls OS permission client")
        flow.start(.preview); await flow.next(); flow.simulateMissingPermission()
        check(flow.permission == .missing, "preview can display missing permission")
        await flow.check(request: true)
        check(flow.permission == .allowed, "preview can display granted permission")
        await flow.check()
        check(flow.permission == .allowed, "focus refresh preserves simulated state")
        flow.finish()
        defaults.removePersistentDomain(forName: suite)
        let fresh = SetupFlow(client: client, defaults: defaults)
        fresh.start(.preview); fresh.finish(); fresh.startIfNeeded()
        check(fresh.isPresented && fresh.mode == .live, "preview does not mark real onboarding complete")
        print("Passed \(checks) onboarding checks; no OS permissions requested")
    }
}
