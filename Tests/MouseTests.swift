import Foundation
@main
struct MouseTests {
    static func main() {
        var checks = 0
        func check(_ condition: Bool, _ message: String) { guard condition else { fatalError(message) }; checks += 1 }
        func device(id: UInt64 = 1, product: Int = 0xB042, name: String = "MX Master 4", transport: String = "Bluetooth Low Energy", location: Int = 10,
                    page: Int = 1, pages: Set<Int> = [0xFF43, 1], reports: Set<Int> = [0,0x11], output: Int = 20) -> HIDInterfaceDescriptor {
            .init(id: id, vendor: 0x046D, product: product, name: name, transport: transport, location: location,
                  primaryUsagePage: page, usagePages: pages, reportIDs: reports, maxOutput: output)
        }
        check(MouseSelection.select([], access: .missing).report.state == .needsAccess, "Missing permission is not reported as no mouse")
        check(MouseSelection.select([], access: .granted).report.state == .notFound, "Absent device with access is no mouse")
        check(MouseSelection.select([device()], access: .granted).id == 1, "Vendor collection and report may be on different elements")
        check(MouseSelection.select([device(reports: [], output: 20)], access: .granted).id == 1, "Vendor output descriptor fallback is verified by ROOT later")
        check(MouseSelection.select([device(pages: [1], output: 0)], access: .granted).report.state == .interfaceUnavailable, "Visible model without vendor interface is distinct")
        check(MouseSelection.select([device(transport: "USB")], access: .granted).report.state == .useBluetooth, "Wrong transport is distinct")
        check(MouseSelection.select([device(product: 99, name: "MX Master 4 for Mac")], access: .granted).id == 1, "Verified model name handles a product variant")
        check(MouseSelection.select([device(product: 99, name: "MX Master 3S")], access: .granted).report.state == .notFound, "Other models rejected")
        check(MouseSelection.select([device(id: 1), device(id: 2, page: 0xFF43)], access: .granted).id == 2, "Same physical device collections prefer vendor interface")
        check(MouseSelection.select([device(id: 1), device(id: 2, location: 20)], access: .granted).report.state == .ambiguous, "Different physical mice are not guessed")
        check(MouseSelection.select([device(id: 1, location: 0),device(id: 2,location: 0)], access: .granted).report.state == .ambiguous, "Unknown physical identity is not merged")
        check(MouseSelection.select([device(id: 0)], access: .granted).report.state == .interfaceUnavailable, "Unavailable registry ID cannot select another device")
        print("Passed \(checks) mouse-selection checks")
    }
}
