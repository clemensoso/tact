import CoreGraphics

/// Shared vector geometry for the live mark and generated app/browser artwork.
enum TactMarkGeometry {
    static let profiles: [(width: CGFloat, height: CGFloat)] = [(11,42),(14,73),(16,88),(14,69),(10,44)]
    static func bars(in bounds: CGRect, phase: Double? = nil) -> [CGRect] {
        let scale = min(bounds.width / 96, bounds.height / 96)
        var x = bounds.midX - 44.5 * scale
        return profiles.enumerated().map { index, profile in
            let motion = phase.map { 0.88 + 0.12 * sin($0 - Double(index) * 0.55) } ?? 1
            let height = profile.height * motion * scale
            let rect = CGRect(x: x, y: bounds.midY - height / 2, width: profile.width * scale, height: height)
            x += (profile.width + 6) * scale
            return rect
        }
    }
    static func path(in rect: CGRect) -> CGPath {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height) }
        let path = CGMutablePath()
        path.move(to: point(0.52, 0))
        path.addCurve(to: point(0.46, 1), control1: point(-0.02, 0), control2: point(0.01, 1))
        path.addCurve(to: point(0.52, 0), control1: point(1.05, 1), control2: point(1, 0))
        path.closeSubpath()
        return path
    }
}
