import Foundation

enum MouseAccess { case granted, missing }
enum MouseConnectionState: Equatable {
    case unchecked, checking, needsAccess, notFound, useBluetooth, ambiguous, interfaceUnavailable, communicationFailed, ready
}
struct MouseConnectionReport: Equatable {
    let state: MouseConnectionState
    let detail: String
    static let unchecked = Self(state: .unchecked, detail: "")
}
struct HIDInterfaceDescriptor {
    let id: UInt64
    let vendor: Int
    let product: Int
    let name: String
    let transport: String
    let location: Int
    let primaryUsagePage: Int
    let usagePages: Set<Int>
    let reportIDs: Set<Int>
    let maxOutput: Int
    var isMX4: Bool {
        let compact = name.lowercased().filter { $0.isLetter || $0.isNumber }
        return vendor == 0x046D && (product == 0xB042 || compact.hasPrefix("mxmaster4"))
    }
    var bluetooth: Bool { transport.lowercased().contains("bluetooth") || transport.lowercased() == "ble" }
    var supportsHIDPP: Bool {
        let vendorPage = primaryUsagePage >= 0xFF00 || usagePages.contains { $0 >= 0xFF00 }
        // A collection may carry the vendor page, while another child carries
        // report 0x11. Requiring both on the same element rejects valid devices.
        return vendorPage && (reportIDs.contains(0x11) || maxOutput >= 20)
    }
}
struct MouseSelection {
    let id: UInt64?
    let report: MouseConnectionReport
    static func select(_ devices: [HIDInterfaceDescriptor], access: MouseAccess) -> Self {
        let mice = devices.filter(\.isMX4)
        let ble = mice.filter(\.bluetooth)
        var candidates = ble.filter { $0.id != 0 && $0.supportsHIDPP }
        guard !candidates.isEmpty else {
            if access == .missing { return Self(id: nil, report: .init(state: .needsAccess, detail: "Enable tact in Input Monitoring.")) }
            if mice.isEmpty {
                let bolt = devices.contains { $0.vendor == 0x046D && $0.name.lowercased().contains("bolt") }
                return Self(id: nil, report: .init(state: bolt ? .useBluetooth : .notFound,
                    detail: bolt ? "Use Bluetooth. Bolt is not supported." : "Connect your MX Master 4 in Bluetooth."))
            }
            if ble.isEmpty { return Self(id: nil, report: .init(state: .useBluetooth, detail: "Use Bluetooth. Bolt is not supported.")) }
            return Self(id: nil, report: .init(state: .interfaceUnavailable, detail: "Mouse found, but its haptics interface is unavailable. Restart tact."))
        }
        if candidates.count > 1 {
            let locations = Set(candidates.map(\.location))
            // Only merge collections when macOS supplies one non-zero physical
            // location; never guess between multiple identical physical mice.
            if locations.count != 1 || locations.contains(0) {
                return Self(id: nil, report: .init(state: .ambiguous, detail: "More than one interface found. Connect only one MX Master 4."))
            }
        }
        candidates.sort {
            let a = $0.primaryUsagePage >= 0xFF00, b = $1.primaryUsagePage >= 0xFF00
            return a == b ? $0.id < $1.id : a
        }
        return Self(id: candidates[0].id, report: .init(state: .ready, detail: "HID interface found. Checking haptics…"))
    }
}
struct MouseConnectionError: LocalizedError {
    let report: MouseConnectionReport
    var errorDescription: String? { report.detail }
}
enum MouseTapResult { case acknowledged, failed(String) }
@MainActor
protocol MouseSetupClient {
    func inspect() async -> MouseConnectionReport
    func tap() async -> MouseTapResult
}
