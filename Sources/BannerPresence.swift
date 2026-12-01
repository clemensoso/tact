import Foundation

/// Window metadata only: no titles, notification contents or screenshots.
struct BannerWindow {
    let id: UInt32
    let owner: Int32
    let width: Double
    let height: Double
    let alpha: Double
    func isBanner(owner pid: Int32) -> Bool {
        owner == pid && width >= 180 && width <= 620 && height >= 40 && height <= 320 && alpha > 0.1
    }
}
struct BannerPresence {
    private var previous: Set<UInt32>?
    mutating func update(_ windows: [BannerWindow], owner: Int32) -> Bool {
        let current = Set(windows.filter { $0.isBanner(owner: owner) }.map(\.id))
        defer { previous = current }
        guard let previous else { return false } // Do not buzz for existing banners on launch.
        return !current.subtracting(previous).isEmpty
    }
}
