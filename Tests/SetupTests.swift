import Foundation

@MainActor
final class FakePermissions: PermissionClient {
    var states: [SetupStep: PermissionState] = [:]
    var requests: [SetupStep] = []
    var fails = false
    func state(for step: SetupStep) async -> PermissionState { states[step] ?? .missing }
    func request(for step: SetupStep) async throws {
        requests.append(step)
        if fails { throw NSError(domain: "SetupFixture", code: 1, userInfo: [NSLocalizedDescriptionKey: "Permission unavailable"]) }
        states[step] = .allowed
    }
}
@MainActor
final class FakeMouse: MouseSetupClient {
    var report = MouseConnectionReport(state: .ready, detail: "Fake ready")
    var result: MouseTapResult = .acknowledged
    var inspections = 0, taps = 0
    func inspect() async -> MouseConnectionReport { inspections += 1; return report }
    func tap() async -> MouseTapResult { taps += 1; return result }
}
// Required by production defaults, but never invoked by these injected tests.
@MainActor struct MacMouseClient: MouseSetupClient {
    func inspect() async -> MouseConnectionReport { fatalError("Real mouse used in test") }
    func tap() async -> MouseTapResult { fatalError("Real mouse used in test") }
}
@MainActor func relaunchTact() throws { fatalError("Restart used in test") }

@main
struct SetupTests {
    @MainActor static func main() async {
        let suite = "tact.setup.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var checks = 0
        func check(_ condition: Bool, _ message: String) { guard condition else { fatalError(message) }; checks += 1 }
        let permissions = FakePermissions(), mouse = FakeMouse()
        let flow = SetupFlow(client: permissions, mouseClient: mouse, defaults: defaults)
        await flow.startIfNeeded()
        check(flow.isPresented && flow.step == .welcome, "New setup starts")
        await flow.next()
        check(flow.step == .inputMonitoring && permissions.requests.isEmpty, "Mouse permission comes first, after context")
        await flow.next()
        check(flow.step == .inputMonitoring, "Missing access cannot be skipped")
        flow.finish()
        check(flow.isPresented, "Incomplete setup cannot be marked complete")
        await flow.grantAndContinue()
        check(flow.step == .mouse && flow.mouseReport.state == .ready, "Grant leads to real read-only probe")
        check(mouse.inspections == 1 && mouse.taps == 0, "Discovery does not vibrate")
        await flow.next()
        check(flow.step == .mouse, "Mouse not yet confirmed cannot be skipped")
        await flow.testMouse()
        check(flow.tapAcknowledged && mouse.taps == 1, "Explicit test sends exactly one test")
        check(!flow.mouseConfirmed, "ACK alone is not physical confirmation")
        await flow.confirmMouse()
        check(flow.mouseConfirmed && flow.step == .notifications, "User confirmation advances")
        await flow.next(); await flow.next()
        check(!flow.isPresented, "Optional permissions can be deferred after verified mouse")
        await flow.startIfNeeded()
        check(!flow.isPresented, "Completed setup stays closed with granted access")
        permissions.states[.inputMonitoring] = .missing
        await flow.startIfNeeded()
        check(flow.isPresented && flow.step == .inputMonitoring, "Revoked access reopens repair step")
        flow.deferSetup(); await flow.startIfNeeded()
        check(flow.isPresented, "Deferral does not hide a broken setup permanently")
        permissions.states[.inputMonitoring] = .allowed
        flow.start(.live); await flow.next()
        mouse.report = .init(state: .needsAccess, detail: "No access")
        await flow.next()
        check(flow.mouseReport.state == .needsAccess && mouse.taps == 1, "Probe denial is distinct and never vibrates")
        mouse.report = .init(state: .ready, detail: "ready")
        await flow.inspectMouse()
        mouse.result = .failed("Unplugged")
        await flow.testMouse()
        check(!flow.tapAcknowledged && flow.mouseReport.state == .communicationFailed, "Failed tap cannot confirm setup")
        let counts = (permissions.requests.count, mouse.inspections, mouse.taps)
        flow.start(.preview); await flow.next(); await flow.grantAndContinue(); await flow.testMouse(); await flow.confirmMouse(); await flow.next(); await flow.next()
        check(counts == (permissions.requests.count,mouse.inspections,mouse.taps), "Preview never touches real services")
        permissions.states[.inputMonitoring] = .allowed
        mouse.report = .init(state: .ready, detail: "ready"); mouse.result = .acknowledged
        flow.start(.live); await flow.next(); await flow.next(); await flow.testMouse(); await flow.confirmMouse(); await flow.next()
        permissions.states[.inputMonitoring] = .missing
        await flow.next()
        check(flow.isPresented && flow.step == .inputMonitoring && !flow.mouseConfirmed, "Access revoked at final step cannot complete setup")
        defaults.removePersistentDomain(forName: suite)
        flow.start(.preview); flow.finish(); await flow.startIfNeeded()
        check(flow.isPresented, "Preview cannot complete real setup")
        permissions.fails = true; permissions.states[.inputMonitoring] = .missing
        await flow.next(); await flow.grantAndContinue()
        check(flow.errorMessage == "Permission unavailable" && flow.step == .inputMonitoring, "Permission error blocks completion")
        print("Passed \(checks) guided setup checks")
    }
}
