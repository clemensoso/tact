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
    func playTap() throws {
        // SHARP_COLLISION (2) is the short pulse. KNOCK (12) is a composite
        // firmware effect and must not be used to represent a single tap.
        _ = try transport.request(feature: feature, function: 4, parameters: [2, 0, 0])
    }
}
