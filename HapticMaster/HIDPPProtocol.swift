import Foundation

// Framing and waveform IDs adapted from paveleu/mx4-haptic (MIT).
// See THIRD_PARTY_NOTICES.md for pinned sources and license text.
enum HIDPPFailure: Error, LocalizedError {
    case message(String)
    case device(UInt8)
    var errorDescription: String? {
        switch self {
        case .message(let value): return value
        case .device(let code): return String(format: "HID++ error 0x%02X", code)
        }
    }
}

struct HIDPPRequest {
    let feature: UInt8
    let function: UInt8
    let softwareID: UInt8
    let parameters: [UInt8]
    init(feature: UInt8, function: UInt8, softwareID: UInt8, parameters: [UInt8] = []) {
        precondition(function < 16 && softwareID > 0 && softwareID < 16 && parameters.count <= 16)
        self.feature = feature; self.function = function
        self.softwareID = softwareID; self.parameters = parameters
    }
    var address: UInt8 { function << 4 | softwareID }
    var bytes: [UInt8] {
        [0x11, 0xFF, feature, address] + parameters + Array(repeating: 0, count: 16 - parameters.count)
    }
    // nil means an unrelated report (including Options+ traffic).
    func response(_ bytes: [UInt8]) throws -> [UInt8]? {
        guard bytes.count >= 7, [UInt8(0x10), 0x11].contains(bytes[0]),
              bytes[1] == 0xFF || bytes[1] == 0 else { return nil }
        if bytes[2] == 0xFF {
            guard bytes[3] == feature, bytes[4] == address else { return nil }
            throw HIDPPFailure.device(bytes[5])
        }
        guard bytes[2] == feature, bytes[3] == address else { return nil }
        return Array(bytes.dropFirst(4))
    }
    static func normalize(_ bytes: [UInt8], reportID: UInt32) -> [UInt8] {
        // IOKit callbacks may include or omit the report ID. Length disambiguates
        // a payload whose first byte happens to be 0x10/0x11.
        if (reportID == 0x11 && bytes.count == 19) || (reportID == 0x10 && bytes.count == 6) {
            return [UInt8(reportID)] + bytes
        }
        return bytes
    }
}

protocol HIDPPTransport {
    func request(feature: UInt8, function: UInt8, parameters: [UInt8]) throws -> [UInt8]
}

struct MX4Haptics {
    let transport: HIDPPTransport
    let feature: UInt8
    init(transport: HIDPPTransport) throws {
        self.transport = transport
        let reply = try transport.request(feature: 0, function: 0, parameters: [0x19, 0xB0, 0])
        guard let index = reply.first, index != 0 else {
            throw HIDPPFailure.message("Mouse does not advertise haptics feature 0x19B0.")
        }
        feature = index
    }
    func playKnock() throws {
        // Function 1 (configuration/status) is deliberately not a prerequisite:
        // the user's mx4-haptic status returned 0x06 while KNOCK worked.
        // No configuration, intensity, or button-diversion writes are made.
        _ = try transport.request(feature: feature, function: 4, parameters: [12, 0, 0])
    }
}

enum HapticPatterns {
    // Gaps follow the upstream patterns. Every pulse is firmware KNOCK (12).
    static let gaps: [String: [Double]] = [
        "single": [], "double": [0.15], "pulse": [0.075, 0.075],
        "heartbeat": [0.12], "triple": [0.25, 0.25], "gallop": [0.08, 0.2],
        "long": Array(repeating: 0.03, count: 14),
        "sos": [0.1, 0.1, 0.3, 0.3, 0.3, 0.5, 0.1, 0.1],
        "engine_start": [0.2, 0.15, 0.1, 0.08, 0.06, 0.05],
        "blaster": Array(repeating: 0.04, count: 5)
    ]
}
