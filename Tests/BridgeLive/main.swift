import Foundation
import Network
final class HapticEngine {
    static let shared = HapticEngine()
    private(set) var patterns: [String] = []
    func playPattern(_ value: String) { patterns.append(value) }
}
let server = WebServer(port: .any)
UserDefaults.standard.set(true, forKey: "allowWebHaptics")
server.start()
let deadline = Date().addingTimeInterval(3)
while !server.isConnected && Date() < deadline { RunLoop.current.run(until: Date().addingTimeInterval(0.02)) }
guard server.isConnected else { fatalError(server.status) }
let port = server.boundPort!
let group = DispatchGroup()
group.enter()
DispatchQueue.global().async {
    defer { group.leave() }
    func send(_ origin: String, _ pattern: String) -> Int {
        let semaphore = DispatchSemaphore(value: 0)
        var responseCode = 0
        var request = URLRequest(url: URL(string: "http://127.0.0.1:\(port)/haptic")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(origin, forHTTPHeaderField: "Origin")
        request.httpBody = Data("{\"pattern\":\"\(pattern)\"}".utf8)
        URLSession(configuration: .ephemeral).dataTask(with: request) { _, response, _ in
            responseCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            semaphore.signal()
        }.resume()
        guard semaphore.wait(timeout: .now() + 5) == .success else { fatalError("HTTP timeout") }
        return responseCode
    }
    guard send("chrome-extension://fixture", "single") == 202 else { fatalError("Chrome bridge failed") }
    guard send("moz-extension://fixture", "double") == 202 else { fatalError("Firefox bridge failed") }
    guard send("https://example.com", "single") == 403 else { fatalError("web origin accepted") }
    UserDefaults.standard.set(false, forKey: "allowWebHaptics")
    guard send("chrome-extension://fixture", "single") == 403 else { fatalError("toggle ignored") }
}
while group.wait(timeout: .now()) != .success { RunLoop.current.run(until: Date().addingTimeInterval(0.02)) }
guard HapticEngine.shared.patterns == ["single", "double"] else { fatalError("wrong trigger delivery") }
server.stop()
print("Passed 4 live loopback HTTP checks; fake actuator only")
