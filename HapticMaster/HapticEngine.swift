import Foundation
import Combine

final class HapticEngine: ObservableObject {
    static let shared = HapticEngine()
    @Published private(set) var status = "Ready for a first tap. Connect your MX Master 4 over Bluetooth."
    private let worker = DispatchQueue(label: "tact.HIDPP")
    private let lock = NSLock()
    private var busy = false
    private var nextAllowed: TimeInterval = 0

    func playPattern(_ pattern: String) {
        guard let gaps = HapticPatterns.gaps[pattern] else { return }
        lock.lock()
        let now = ProcessInfo.processInfo.systemUptime
        guard !busy, now >= nextAllowed else { lock.unlock(); return }
        busy = true
        lock.unlock()
        worker.async {
            defer {
                self.lock.lock()
                self.busy = false
                self.nextAllowed = ProcessInfo.processInfo.systemUptime + 0.08
                self.lock.unlock()
            }
            do {
                // A fresh session per pattern handles disconnect/reconnect and
                // keeps callback memory and run-loop teardown on the same thread.
                let device = try HIDPPDevice()
                let haptics = try MX4Haptics(transport: device)
                try haptics.playKnock()
                for gap in gaps {
                    Thread.sleep(forTimeInterval: gap)
                    try haptics.playKnock()
                }
                self.update("Your mouse acknowledged the tap.")
            } catch {
                self.update(error.localizedDescription)
            }
        }
    }
    private func update(_ value: String) {
        DispatchQueue.main.async { self.status = value }
    }
}
