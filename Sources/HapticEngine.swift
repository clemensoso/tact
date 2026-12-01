import Foundation
import Combine

final class HapticEngine: ObservableObject {
    static let shared = HapticEngine()
    @Published private(set) var status = "Ready for a first tap. Connect your MX Master 4 over Bluetooth."
    private let worker = DispatchQueue(label: "tact.HIDPP")
    private let lock = NSLock()
    private var busy = false
    private var nextAllowed: TimeInterval = 0

    func playPattern(_ pattern: String, completion: ((Result<Void, Error>) -> Void)? = nil) {
        guard let selected = HapticPattern(rawValue: pattern) else {
            completion?(.failure(HIDPPFailure.message("Unknown pattern."))); return
        }
        lock.lock()
        let now = ProcessInfo.processInfo.systemUptime
        guard !busy, now >= nextAllowed else {
            lock.unlock()
            DispatchQueue.main.async { completion?(.failure(HIDPPFailure.message("Mouse is busy. Try again."))) }
            return
        }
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
                try PatternPlayback.play(selected, haptics: haptics)
                self.update("\(selected.title) acknowledged by your mouse.")
                DispatchQueue.main.async { completion?(.success(())) }
            } catch {
                self.update(error.localizedDescription)
                DispatchQueue.main.async { completion?(.failure(error)) }
            }
        }
    }
    func inspect(completion: @escaping (MouseConnectionReport) -> Void) {
        worker.async {
            let report: MouseConnectionReport
            do {
                let device = try HIDPPDevice()
                _ = try MX4Haptics(transport: device) // ROOT discovery only; no waveform.
                report = .init(state: .ready, detail: "MX Master 4 is ready.")
            } catch let error as MouseConnectionError {
                report = error.report
            } catch {
                report = .init(state: .communicationFailed, detail: error.localizedDescription)
            }
            DispatchQueue.main.async { completion(report) }
        }
    }
    private func update(_ value: String) {
        DispatchQueue.main.async { self.status = value }
    }
}
