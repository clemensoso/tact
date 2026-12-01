import Foundation
import Network
import Combine

final class WebServer: ObservableObject {
    static let shared = WebServer()
    private var listener: NWListener?
    private let port: NWEndpoint.Port
    var boundPort: UInt16? { listener?.port?.rawValue }
    init(port: NWEndpoint.Port = 3000) { self.port = port }
    private let queue = DispatchQueue(label: "HapticMaster.Bridge")
    private var connections: [UUID: NWConnection] = [:]
    @Published var status = "Initializing..."
    @Published var isConnected = false
    @Published var lastSignalTime: Date?

    func start() {
        do {
            let parameters = NWParameters.tcp
            parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: port)
            let server = try NWListener(using: parameters)
            listener = server
            server.stateUpdateHandler = { state in
                DispatchQueue.main.async {
                    switch state {
                    case .ready: self.status = "Browser bridge: localhost:\(self.boundPort ?? 3000)"; self.isConnected = true
                    case .failed(let error):
                        self.status = "Browser bridge unavailable: \(error.localizedDescription). Check whether port 3000 is already in use."
                        self.isConnected = false
                    default: self.isConnected = false
                    }
                }
            }
            server.newConnectionHandler = { connection in
                guard self.connections.count < 16 else { connection.cancel(); return }
                let id = UUID()
                self.connections[id] = connection
                connection.start(queue: self.queue)
                self.queue.asyncAfter(deadline: .now() + 3) { self.finish(id) }
                self.receive(connection, id: id, accumulated: Data())
            }
            server.start(queue: queue)
        } catch { status = error.localizedDescription }
    }
    func stop() {
        listener?.cancel()
        queue.async {
            for connection in self.connections.values { connection.cancel() }
            self.connections.removeAll()
        }
    }
    private func finish(_ id: UUID) { connections.removeValue(forKey: id)?.cancel() }
    private func receive(_ connection: NWConnection, id: UUID, accumulated: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8193) { data, _, complete, error in
            guard self.connections[id] != nil else { return }
            var bytes = accumulated
            if let data { bytes.append(data) }
            switch BridgeRequest.parse(bytes, port: self.boundPort ?? 3000) {
            case .incomplete:
                if complete || error != nil { self.finish(id) }
                else { self.receive(connection, id: id, accumulated: bytes) }
            case .reply(let code, let message, let pattern):
                var code = code
                var message = message
                if let pattern {
                    if UserDefaults.standard.bool(forKey: "allowWebHaptics") {
                        HapticEngine.shared.playPattern(pattern)
                        DispatchQueue.main.async { self.lastSignalTime = Date() }
                    } else { code = 403; message = "Web haptics disabled" }
                }
                let response = "HTTP/1.1 \(code) \(message)\r\nContent-Type: text/plain\r\nContent-Length: \(message.utf8.count)\r\nConnection: close\r\n\r\n\(message)"
                connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in self.finish(id) })
            }
        }
    }
}
