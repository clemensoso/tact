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
            HStack(spacing: 5) {
                ForEach(0..<5, id: \.self) { index in
                    let base = [16.0, 29, 42, 29, 16][index]
                    let scale = animated && !reduceMotion ? 0.70 + 0.3 * sin(phase - Double(index) * 0.7) : 1
                    Capsule().fill(TactTheme.orange).frame(width: 6, height: base * scale)
                }
            }.frame(width: 50, height: 45)
        }.accessibilityHidden(true)
    }
}

struct TactButtonStyle: ButtonStyle {
    var prominent = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 12, weight: .semibold))
            .padding(.horizontal, 15).padding(.vertical, 11)
            .foregroundStyle(prominent ? .black : TactTheme.ink)
            .background(prominent ? TactTheme.orange : Color.white.opacity(0.07), in: Capsule())
            .opacity(!enabled ? 0.35 : (configuration.isPressed ? 0.65 : 1))
    }
}

struct PatternTimeline: View {
    let pattern: HapticPattern
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(TactTheme.line).frame(height: 1)
                ForEach(Array(pattern.offsets.enumerated()), id: \.offset) { _, time in
                    Capsule().fill(TactTheme.orange).frame(width: 7, height: 17)
                        .offset(x: 4 + time / 0.9 * max(0, geometry.size.width - 15))
                }
            }.frame(height: geometry.size.height)
        }
        .frame(width: 90, height: 22)
        .accessibilityLabel("\(pattern.offsets.count) taps")
    }
}
