import Foundation

// A fake observer supplies timestamps only; no HID device or real banner access.
final class NotificationWatcher {
    static let shared = NotificationWatcher()
    var lastDetection: Date?
}
@MainActor
final class FakePushClient: PushNotificationClient {
    var current: PushAccess = .allowed
    var afterAuthorization: PushAccess = .allowed
    var prompts = 0
    var scheduled = 0
    var fails = false
    func access() async -> PushAccess { current }
    func authorize() async throws { prompts += 1; current = afterAuthorization }
    func schedule() async throws {
        if fails { throw NSError(domain: "Fixture", code: 1) }
        scheduled += 1
    }
}
@main
struct PushTests {
    @MainActor static func main() async {
        var checks = 0
        func check(_ condition: Bool, _ message: String) {
            guard condition else { fatalError(message) }
            checks += 1
        }
        let denied = FakePushClient(); denied.current = .denied
        let deniedTest = PushTest(client: denied, wait: {})
        await deniedTest.send()?.value
        check(denied.scheduled == 0 && deniedTest.needsSettings, "Denied permission must not schedule")
        let banners = FakePushClient(); banners.current = .bannersOff
        let bannersTest = PushTest(client: banners, wait: {})
        await bannersTest.send()?.value
        check(banners.scheduled == 0 && bannersTest.needsSettings, "Disabled banners must be explained")
        let first = FakePushClient(); first.current = .undecided
        let firstTest = PushTest(client: first, lastDetection: { Date() }, wait: {})
        let firstTask = firstTest.send()
        check(firstTest.send() == nil, "Prevent duplicate tests while running")
        await firstTask?.value
        check(first.prompts == 1 && first.scheduled == 1, "First use requests permission then schedules")
        check(firstTest.message.contains("activity detected"), "Observer evidence reported")
        check(!firstTest.isRunning, "Test finishes")
        let refused = FakePushClient(); refused.current = .undecided; refused.afterAuthorization = .denied
        let refusedTest = PushTest(client: refused, wait: {})
        await refusedTest.send()?.value
        check(refused.scheduled == 0 && refusedTest.needsSettings, "Refused prompt does not schedule")
        let missing = FakePushClient()
        let missingTest = PushTest(client: missing, lastDetection: { nil }, wait: {})
        await missingTest.send()?.value
        check(missing.scheduled == 1 && missingTest.message.hasPrefix("No banner"), "Scheduling is not detection success")
        let staleTest = PushTest(client: FakePushClient(), lastDetection: { Date.distantPast }, wait: {})
        await staleTest.send()?.value
        check(staleTest.message.hasPrefix("No banner"), "Stale AX event is not a test result")
        let failed = FakePushClient(); failed.fails = true
        let failedTest = PushTest(client: failed, wait: {})
        await failedTest.send()?.value
        check(failedTest.message.hasPrefix("Couldn’t send") && !failedTest.isRunning, "Scheduling error shown")
        print("Passed \(checks) notification test-flow checks; fake notification client, no HID calls")
    }
}
