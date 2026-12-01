import Foundation

struct BridgeRequest {
    enum Parsed {
        case incomplete
        case reply(Int, String, String?)
    }
    static func parse(_ data: Data, port: UInt16 = 3000) -> Parsed {
        guard data.count <= 8192 else { return .reply(413, "Too large", nil) }
        guard let boundary = data.range(of: Data("\r\n\r\n".utf8)) else { return .incomplete }
        guard let header = String(data: data[..<boundary.lowerBound], encoding: .utf8) else {
            return .reply(400, "Bad request", nil)
        }
        let lines = header.components(separatedBy: "\r\n")
        let request = (lines.first ?? "").split(separator: " ")
        guard request.count == 3, request[2] == "HTTP/1.1" else { return .reply(400, "Bad request", nil) }
        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { return .reply(400, "Bad header", nil) }
            let key = line[..<colon].lowercased()
            guard headers[key] == nil else { return .reply(400, "Duplicate header", nil) }
            headers[key] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }
        guard ["localhost:\(port)", "127.0.0.1:\(port)"].contains(headers["host"] ?? "") else {
            return .reply(403, "Invalid host", nil)
        }
        if let origin = headers["origin"],
           !(origin.hasPrefix("chrome-extension://") || origin.hasPrefix("moz-extension://")) {
            return .reply(403, "Extension origin required", nil)
        }
        if request[0] == "GET", request[1] == "/health" { return .reply(200, "tact ready", nil) }
        guard request[0] == "POST", request[1] == "/haptic" else { return .reply(404, "Not found", nil) }
        guard headers["transfer-encoding"] == nil,
              headers["content-type"]?.lowercased().hasPrefix("application/json") == true,
              let rawLength = headers["content-length"], let length = Int(rawLength), length >= 0, length <= 2048 else {
            return .reply(400, "Invalid JSON framing", nil)
        }
        let body = data[boundary.upperBound...]
        guard body.count >= length else { return .incomplete }
        guard body.count == length,
              let object = try? JSONSerialization.jsonObject(with: Data(body)) as? [String: Any],
              let pattern = object["pattern"] as? String, HapticPattern(rawValue: pattern) != nil else {
            return .reply(400, "Unknown pattern or invalid JSON", nil)
        }
        return .reply(202, "Accepted", pattern)
    }
}
