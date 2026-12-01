import Foundation
import IOKit
import IOKit.hid

// Native IOKit lifecycle informed by dwjordan/mx-haptics and CommandBloom
// (MIT); framing follows mx4-haptic, not the former's hardcoded 0x0B4E.
private final class HIDReportBuffer {
    let pointer = UnsafeMutablePointer<UInt8>.allocate(capacity: 4096)
    deinit { pointer.deallocate() }
}

final class HIDPPDevice: HIDPPTransport {
    private let manager: IOHIDManager
    private var device: IOHIDDevice?
    private let runLoop = CFRunLoopGetCurrent()!
    private let buffer = HIDReportBuffer()
    private var isOpen = false
    private var reports: [[UInt8]] = []
    private var softwareID: UInt8 = UInt8.random(in: 1...15)

    init() throws {
        manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(manager, [
            kIOHIDVendorIDKey: 0x046D, kIOHIDProductIDKey: 0xB042
        ] as CFDictionary)
        // Enumeration alone; open only the selected vendor-capable interface.
        let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice> ?? []
        let candidates = devices.filter { candidate in
            let transport = IOHIDDeviceGetProperty(candidate, kIOHIDTransportKey as CFString) as? String ?? ""
            let elements = IOHIDDeviceCopyMatchingElements(candidate, nil, 0) as? [IOHIDElement] ?? []
            return transport.lowercased().contains("bluetooth") && elements.contains {
                IOHIDElementGetReportID($0) == 0x11 && IOHIDElementGetUsagePage($0) >= 0xFF00
            }
        }
        guard candidates.count == 1, let selected = candidates.first else {
            throw HIDPPFailure.message(candidates.count > 1
                ? "Multiple MX Master 4 HID interfaces found; connect only one mouse."
                : "No Bluetooth MX Master 4 HID++ interface. Check connection and Input Monitoring permission.")
        }
        device = selected
        let result = IOHIDDeviceOpen(selected, IOOptionBits(kIOHIDOptionsTypeNone))
        guard result == kIOReturnSuccess else {
            throw HIDPPFailure.message("Cannot open MX Master 4 (IOKit \(result)). Check Input Monitoring permission.")
        }
        isOpen = true
        IOHIDDeviceRegisterInputReportCallback(selected, buffer.pointer, 4096, { context, result, _, _, reportID, bytes, length in
            guard let context, result == kIOReturnSuccess else { return }
            let owner = Unmanaged<HIDPPDevice>.fromOpaque(context).takeUnretainedValue()
            let report = HIDPPRequest.normalize(Array(UnsafeBufferPointer(start: bytes, count: length)), reportID: reportID)
            if owner.reports.count >= 64 { owner.reports.removeFirst() }
            owner.reports.append(report)
        }, Unmanaged.passUnretained(self).toOpaque())
        IOHIDDeviceScheduleWithRunLoop(selected, runLoop, CFRunLoopMode.defaultMode.rawValue)
    }

    deinit {
        if isOpen, let device {
            IOHIDDeviceUnscheduleFromRunLoop(device, runLoop, CFRunLoopMode.defaultMode.rawValue)
            IOHIDDeviceClose(device, IOOptionBits(kIOHIDOptionsTypeNone))
        }
        IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
    }

    // All operations, callbacks, and teardown run synchronously on one worker.
    func request(feature: UInt8, function: UInt8, parameters: [UInt8]) throws -> [UInt8] {
        guard let device, isOpen else { throw HIDPPFailure.message("Mouse connection is closed.") }
        softwareID = softwareID % 15 + 1
        let request = HIDPPRequest(feature: feature, function: function, softwareID: softwareID, parameters: parameters)
        reports.removeAll()
        let bytes = request.bytes
        let result = bytes.withUnsafeBufferPointer {
            IOHIDDeviceSetReport(device, kIOHIDReportTypeOutput, 0x11, $0.baseAddress!, $0.count)
        }
        guard result == kIOReturnSuccess else {
            throw HIDPPFailure.message("HID++ write failed (IOKit \(result)); reconnect the mouse.")
        }
        let deadline = ProcessInfo.processInfo.systemUptime + 1.5
        repeat {
            while !reports.isEmpty {
                if let payload = try request.response(reports.removeFirst()) { return payload }
            }
            CFRunLoopRunInMode(.defaultMode, 0.01, false)
        } while ProcessInfo.processInfo.systemUptime < deadline
        // Never retry a trigger automatically: a missing ACK may still have vibrated.
        throw HIDPPFailure.message("No matching HID++ reply. Delivery is uncertain; check connection and Options+ coexistence.")
    }
}
