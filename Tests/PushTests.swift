import Foundation
import UserNotifications

final class NotificationWatcher {
    static let shared = NotificationWatcher()
    var lastDetection: Date?
    var isListening = true
}
@MainActor
final class FakePushClient: PushNotificationClient {
    var current: PushAccess = .allowed
    var afterAuthorization: PushAccess = .allowed
    var deliveryState: PushDelivery = .delivered
    var prompts = 0, scheduled = 0, delegates = 0
    var fails = false, authorizationFails = false
    func install(delegate: UNUserNotificationCenterDelegate) { delegates += 1 }
    func access() async -> PushAccess { current }
    func authorize() async throws {
        prompts += 1
        if authorizationFails { throw NSError(domain: "PermissionFixture", code: 7) }
        if current == .undecided { current = afterAuthorization }
    }
    func schedule() async throws -> String {
        if fails { throw NSError(domain: "ScheduleFixture", code: 8) }
        scheduled += 1
        return "test-id"
    }
    func delivery(of identifier: String) async -> PushDelivery { deliveryState }
}
@main
struct PushTests {
    @MainActor static func main() async {
        var checks = 0
        func check(_ condition: Bool, _ message: String) { guard condition else { fatalError(message) }; checks += 1 }
        let denied = FakePushClient(); denied.current = .denied
        let deniedTest = PushTest(client: denied, wait: {})
        await deniedTest.send()?.value
        check(denied.scheduled == 0 && deniedTest.needsSettings, "Denied permission must not schedule")
        check(deniedTest.message.contains("won’t ask again"), "Explain saved refusal")
        let banners = FakePushClient(); banners.current = .bannersOff
        let bannersTest = PushTest(client: banners, wait: {})
        await bannersTest.send()?.value
        check(banners.scheduled == 0 && bannersTest.needsSettings, "Disabled banners explained")
        let first = FakePushClient(); first.current = .undecided
        let firstTest = PushTest(client: first, lastDetection: { Date() }, wait: {})
        let task = firstTest.send()
        check(firstTest.send() == nil, "Prevent duplicate tests")
        await task?.value
        check(first.prompts == 1 && first.scheduled == 1 && first.delegates == 1, "Authorize, install delegate and schedule")
        check(firstTest.message.contains("activity detected"), "Observer evidence reported")
        check(!firstTest.isRunning, "Test completes")
        let refused = FakePushClient(); refused.current = .undecided; refused.afterAuthorization = .denied
        let refusedTest = PushTest(client: refused, wait: {})
        await refusedTest.send()?.value
        check(refused.scheduled == 0 && refusedTest.needsSettings, "Refused prompt does not schedule")
        let deliveredTest = PushTest(client: FakePushClient(), lastDetection: { nil }, observerReady: { false }, wait: {})
        await deliveredTest.send()?.value
        check(deliveredTest.message.contains("Test delivered, but banner detection is not ready"), "Delivery distinguished from unavailable banner detector")
        let noAX = PushTest(client: FakePushClient(), lastDetection: { Date.distantPast }, wait: {})
        await noAX.send()?.value
        check(noAX.message.contains("no banner was detected"), "Stale AX event is not a result")
        let pending = FakePushClient(); pending.deliveryState = .pending
        let pendingTest = PushTest(client: pending, wait: {})
        await pendingTest.send()?.value
        check(pendingTest.message.contains("queued"), "Pending delivery is not success")
        let missing = FakePushClient(); missing.deliveryState = .missing
        let missingTest = PushTest(client: missing, lastDetection: { Date() }, wait: {})
        await missingTest.send()?.value
        check(missingTest.message.contains("No delivery confirmed"), "Unrelated AX event cannot prove notification delivery")
        let off = PushTest(client: FakePushClient(), lastDetection: { Date() }, hapticsEnabled: { false }, wait: {})
        await off.send()?.value
        check(off.message.contains("haptics are off"), "Delivered banner with disabled haptics is explained")
        let failure = FakePushClient(); failure.fails = true
        let failureTest = PushTest(client: failure, wait: {})
        await failureTest.send()?.value
        check(failureTest.diagnostics.contains("ScheduleFixture (8)") && !failureTest.isRunning, "Scheduling domain/code preserved")
        let authError = FakePushClient(); authError.authorizationFails = true
        let authTest = PushTest(client: authError, wait: {})
        await authTest.send()?.value
        check(authError.scheduled == 0 && authTest.diagnostics.contains("PermissionFixture (7)"), "Authorization errors surfaced")
        print("Passed \(checks) notification test-flow checks; fake client, no HID calls")
    }
}
