import Foundation
@main
struct BannerTests {
    static func main() {
        var count = 0
        func check(_ condition: Bool, _ message: String) { guard condition else { fatalError(message) }; count += 1 }
        func window(_ id: UInt32 = 1, owner: Int32 = 42, width: Double = 360, height: Double = 110, alpha: Double = 1) -> BannerWindow {
            BannerWindow(id: id, owner: owner, width: width, height: height, alpha: alpha)
        }
        var tracker = BannerPresence()
        check(!tracker.update([window()], owner: 42), "Do not buzz for a preexisting banner")
        check(!tracker.update([window()], owner: 42), "No repeated vibration while a banner stays visible")
        check(!tracker.update([], owner: 42), "Disappearance is silent")
        check(tracker.update([window()], owner: 42), "Reused ID appearing again is detected")
        check(tracker.update([window(), window(2)], owner: 42), "Another banner detected even if a previous remains")
        check(!tracker.update([window(), window(2)], owner: 42), "One event per appearance")
        var filtered = BannerPresence()
        _ = filtered.update([], owner: 42)
        check(!filtered.update([window(owner: 9)], owner: 42), "Other app windows ignored")
        check(!filtered.update([window(height: 800)], owner: 42), "Notification Center panel excluded")
        check(!filtered.update([window(alpha: 0)], owner: 42), "Invisible windows ignored")
        check(filtered.update([window()], owner: 42), "Visible banner works without AX creation events")
        var stack = BannerPresence(); _ = stack.update([], owner: 42)
        check(stack.update([window(7), window(8)], owner: 42), "A simultaneous stack produces one signal")
        print("Passed \(count) visible-banner detection checks")
    }
}
