import Foundation

var checks = 0
func check(_ value: @autoclosure () throws -> Bool, _ message: String) throws {
    guard try value() else { fatalError(message) }
    checks += 1
}
let request = HIDPPRequest(feature: 0x0B, function: 4, softwareID: 0x0E, parameters: [2, 0, 0])
try check(request.bytes == [0x11, 0xFF, 0x0B, 0x4E, 2] + Array(repeating: 0, count: 15), "single-tap framing")
try check(try request.response([0x11, 0xFF, 0x0B, 0x4E, 0, 0, 0]) != nil, "ACK")
try check(try request.response([0x11, 0, 0x0B, 0x4E, 0, 0, 0]) != nil, "BLE slot-zero reply")
try check(try request.response([0x11, 0xFF, 0x0B, 0x41, 0, 0, 0]) == nil, "other software ignored")
try check(try request.response([0x11, 0xFF, 0x0B, 0, 0, 0, 0]) == nil, "unsolicited event ignored")
try check(try request.response([0x11, 1, 0x0B, 0x4E, 0, 0, 0]) == nil, "receiver slot ignored")
try check(try request.response([0x11, 0xFF, 0xFF, 0x0B, 0x41, 6, 0]) == nil, "other client's error ignored")
do {
    _ = try request.response([0x11, 0xFF, 0xFF, 0x0B, 0x4E, 6, 0])
    fatalError("device error must be reported")
} catch HIDPPFailure.device(let code) { try check(code == 6, "preserve error 0x06") }
try check(try request.response([0x11, 0xFF]) == nil, "truncated frame ignored")
let payload = [UInt8(0xFF)] + Array(repeating: UInt8(0), count: 18)
try check(HIDPPRequest.normalize(payload, reportID: 0x11) == [0x11] + payload, "missing report ID")
try check(HIDPPRequest.normalize(request.bytes, reportID: 0x11) == request.bytes, "included report ID")

final class FakeTransport: HIDPPTransport {
    var calls: [(UInt8, UInt8, [UInt8])] = []
    var index: UInt8 = 0x23
    var triggerFails = false
    func request(feature: UInt8, function: UInt8, parameters: [UInt8]) throws -> [UInt8] {
        calls.append((feature, function, parameters))
        if calls.count == 1 { return [index] }
        if triggerFails { throw HIDPPFailure.device(6) }
        return [0]
    }
}
let fake = FakeTransport()
let haptics = try MX4Haptics(transport: fake)
try haptics.playTap()
try check(fake.calls.count == 2, "only discovery and play; no config/status gate")
try check(fake.calls[0].0 == 0 && fake.calls[0].1 == 0 && fake.calls[0].2 == [0x19, 0xB0, 0], "discover correct feature")
try check(fake.calls[1].0 == 0x23 && fake.calls[1].1 == 4 && fake.calls[1].2 == [2, 0, 0], "use discovered index")
let absent = FakeTransport(); absent.index = 0
do { _ = try MX4Haptics(transport: absent); fatalError("missing feature accepted") }
catch HIDPPFailure.message { try check(absent.calls.count == 1, "no trigger without feature") }
fake.triggerFails = true
do { try haptics.playTap(); fatalError("failed trigger accepted") }
catch HIDPPFailure.device { try check(fake.calls.count == 3, "no automatic trigger retry") }

func http(_ body: String, host: String = "127.0.0.1:3000", origin: String = "chrome-extension://test") -> Data {
    Data("POST /haptic HTTP/1.1\r\nHost: \(host)\r\nOrigin: \(origin)\r\nContent-Type: application/json\r\nContent-Length: \(body.utf8.count)\r\n\r\n\(body)".utf8)
}
func code(_ data: Data) -> Int {
    if case .reply(let code, _, _) = BridgeRequest.parse(data) { return code }
    return 0
}
let valid = http("{\"pattern\":\"single\"}")
try check(code(valid) == 202, "extension request accepted")
try check(code(Data(valid.dropLast(4))) == 0, "fragmented body waits")
try check(code(Data(valid.prefix(10))) == 0, "fragmented header waits")
try check(code(http("{\"pattern\":\"invalid\"}")) == 400, "invalid pattern refused")
try check(code(http("{\"pattern\":\"single\"}", origin: "https://example.com")) == 403, "web origin refused")
try check(code(http("{}", host: "attacker.example:3000")) == 403, "DNS rebinding host refused")
try check(code(Data(repeating: 65, count: 8193)) == 413, "oversized request refused")
try check(code(http("garbage")) == 400, "invalid JSON refused")
let duplicate = String(data: valid, encoding: .utf8)!.replacingOccurrences(of: "Host:", with: "Content-Length: 1\r\nHost:")
try check(code(Data(duplicate.utf8)) == 400, "duplicate content length refused")
try check(code(valid + Data("junk".utf8)) == 400, "extra body refused")


try check(code(Data("GET /health HTTP/1.1\r\nHost: 127.0.0.1:3000\r\n\r\n".utf8)) == 200, "health check does not need a haptic POST")



// Simulated ACK latency must not be added to each inter-pulse interval.
final class TimedTransport: HIDPPTransport {
    var time: TimeInterval = 10
    var starts: [TimeInterval] = []
    var latency: TimeInterval = 0.04
    var waveformIDs: [UInt8] = []
    func request(feature: UInt8, function: UInt8, parameters: [UInt8]) throws -> [UInt8] {
        if feature == 0 { return [0x23] }
        starts.append(time); waveformIDs.append(parameters[0]); time += latency
        return [0]
    }
}
for pattern in HapticPattern.allCases {
    let device = TimedTransport()
    let session = try MX4Haptics(transport: device)
    let start = device.time
    try PatternPlayback.play(pattern, haptics: session, clock: { device.time }, wait: { device.time += $0 })
    try check(zip(device.starts, pattern.offsets).allSatisfy { abs($0 - start - $1) < 0.0001 }, "\(pattern.title) matches visual timeline")
    try check(device.starts.count == pattern.offsets.count, "\(pattern.title) has correct pulse count")
    try check(device.waveformIDs.allSatisfy { $0 == 2 }, "\(pattern.title) uses short pulse, not composite KNOCK")
}
try check(HapticPattern.single.offsets.count == 1, "single means one")
try check(HapticPattern.double.offsets.count == 2, "double means two")
try check(HapticPattern.triple.offsets.count == 3, "triple means three")
try check(HapticPattern.heartbeat.offsets == [0, 0.14, 0.62, 0.76], "heartbeat is two spaced pairs")
let slow = TimedTransport(); slow.latency = 0.5
let slowSession = try MX4Haptics(transport: slow)
do {
    try PatternPlayback.play(.triple, haptics: slowSession, clock: { slow.time }, wait: { slow.time += $0 })
    fatalError("Late pulses must not be collapsed into a burst")
} catch HIDPPFailure.message { try check(slow.starts.count == 1, "late pattern aborts") }
print("Passed \(checks) protocol, bridge and pattern checks")
