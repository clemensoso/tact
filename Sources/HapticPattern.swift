import Foundation

enum HapticPattern: String, CaseIterable, Identifiable {
    case single, double, triple, heartbeat
    var id: String { rawValue }
    var title: String {
        switch self {
        case .single: return "Single"
        case .double: return "Double"
        case .triple: return "Triple"
        case .heartbeat: return "Heartbeat"
        }
    }
    /// Pulse start times in seconds. Both the UI timeline and playback use this.
    var offsets: [TimeInterval] {
        switch self {
        case .single: return [0]
        case .double: return [0, 0.24]
        case .triple: return [0, 0.24, 0.48]
        case .heartbeat: return [0, 0.14, 0.62, 0.76]
        }
    }
}

enum PatternPlayback {
    static func play(_ pattern: HapticPattern, haptics: MX4Haptics,
                     clock: () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
                     wait: (TimeInterval) -> Void = { Thread.sleep(forTimeInterval: $0) }) throws {
        let start = clock()
        for offset in pattern.offsets {
            let target = start + offset
            let delay = target - clock()
            if delay > 0 { wait(delay) }
            // Do not collapse late pulses into a burst after a slow HID reply.
            guard clock() - target < 0.12 else {
                throw HIDPPFailure.message("Mouse response was too slow for this pattern. Try again.")
            }
            try haptics.playTap()
        }
    }
}
