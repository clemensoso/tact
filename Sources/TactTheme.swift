import SwiftUI

enum TactTheme {
    static let canvas = Color(red: 0.055, green: 0.055, blue: 0.055)
    static let ink = Color(white: 0.94)
    static let muted = Color(white: 0.55)
    static let orange = Color(red: 1, green: 0.353, blue: 0.078)
    static let line = Color.white.opacity(0.10)
}

struct TactMark: View {
    var animated = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        TimelineView(.animation(paused: !animated || reduceMotion)) { context in
            let phase = context.date.timeIntervalSinceReferenceDate * 5
            Canvas { graphics, size in
                let phase: Double? = animated && !reduceMotion ? phase : nil
                for rect in TactMarkGeometry.bars(in: CGRect(origin: .zero, size: size), phase: phase) {
                    graphics.fill(Path(TactMarkGeometry.path(in: rect)), with: .color(TactTheme.orange))
                }
            }.frame(width: 96, height: 96)
        }.accessibilityHidden(true)
    }
}

struct TactButtonStyle: ButtonStyle {
    var prominent = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 17, weight: .medium))
            .padding(.horizontal, 18).padding(.vertical, prominent ? 18 : 13)
            .foregroundStyle(prominent ? .black : TactTheme.ink)
            .frame(maxWidth: prominent ? .infinity : nil)
            .background(prominent ? TactTheme.orange : Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
            .opacity(!enabled ? 0.35 : (configuration.isPressed ? 0.65 : 1))
    }
}
