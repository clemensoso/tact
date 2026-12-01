import Foundation

@MainActor
struct MacMouseClient: MouseSetupClient {
    func inspect() async -> MouseConnectionReport {
        await withCheckedContinuation { continuation in
            HapticEngine.shared.inspect { continuation.resume(returning: $0) }
        }
    }
    func tap() async -> MouseTapResult {
        await withCheckedContinuation { continuation in
            HapticEngine.shared.playPattern("single") { result in
                switch result {
                case .success: continuation.resume(returning: .acknowledged)
                case .failure(let error): continuation.resume(returning: .failed(error.localizedDescription))
                }
            }
        }
    }
}
