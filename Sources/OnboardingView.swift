import SwiftUI

struct OnboardingView: View {
    @ObservedObject private var flow = SetupFlow.shared
    @ObservedObject private var haptics = HapticEngine.shared
    @Environment(\.scenePhase) private var scenePhase
    private var heading: String {
        switch flow.step {
        case .welcome: return "A few things first."
        case .notifications: return "Let a nudge through."
        case .inputMonitoring: return "Connect to your mouse."
        case .accessibility: return "Feel your notifications."
        case .mouse: return "Make it a single tap."
        }
    }
    private var explanation: String {
        switch flow.step {
        case .welcome: return "tact needs a few macOS permissions. We’ll ask for each one, then test your mouse."
        case .notifications: return "Allow notifications for Try Push. This lets tact send a real test banner."
        case .inputMonitoring: return "Input Monitoring lets tact send haptic signals to your MX Master 4. It does not record your typing. macOS may ask you to quit and reopen tact after enabling it."
        case .accessibility: return "Accessibility lets tact notice Notification Center banners. It does not read their contents."
        case .mouse: return "Connect one MX Master 4 over Bluetooth. Press Test mouse: you should feel one short tap. Options+ can stay open."
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                TactMark().scaleEffect(0.7).frame(width: 36, height: 38)
                Text("tact").font(.system(size: 28, weight: .semibold, design: .rounded)).tracking(-1)
                Spacer()
                Text(flow.mode == .preview ? "PREVIEW" : "SETUP").font(.system(size: 10, weight: .medium)).tracking(1).foregroundStyle(TactTheme.muted)
            }
            Spacer()
            Text(heading).font(.system(size: 30, weight: .medium)).tracking(-1)
            Text(explanation).font(.system(size: 14)).foregroundStyle(TactTheme.muted)
                .lineSpacing(5).fixedSize(horizontal: false, vertical: true).padding(.top, 14)
            if flow.step != .welcome && flow.step != .mouse {
                HStack(spacing: 8) {
                    Image(systemName: flow.permission == .allowed ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(TactTheme.orange)
                    Text(flow.isChecking ? "Checking…" : (flow.permission == .allowed ? "Allowed" : "Permission needed"))
                }.font(.system(size: 12)).padding(.top, 24)
                if flow.permission != .allowed {
                    Text("If no dialog appears, open System Settings → Privacy & Security (or Notifications) and enable tact. You can continue and finish later.")
                        .font(.system(size: 11)).foregroundStyle(TactTheme.muted).padding(.top, 12)
                }
                HStack {
                    Button("Request access") { Task { await flow.check(request: true) } }
                    Button("Check again") { Task { await flow.check() } }
                }.buttonStyle(TactButtonStyle()).disabled(flow.isChecking).padding(.top, 14)
                if flow.mode == .preview {
                    Button("Show missing permission") { flow.simulateMissingPermission() }
                        .buttonStyle(.plain).font(.system(size: 11)).foregroundStyle(TactTheme.orange).padding(.top, 12)
                }
            }
            if flow.step == .mouse {
                Button("Test mouse") { if flow.mode == .live { haptics.playPattern("single") } }
                    .buttonStyle(TactButtonStyle()).padding(.top, 24)
                Text(flow.mode == .preview ? "Preview only — no mouse signal is sent." : haptics.status)
                    .font(.system(size: 11)).foregroundStyle(TactTheme.muted).padding(.top, 10)
            }
            Spacer()
            if flow.mode == .preview {
                Text("Preview mode simulates permission states. It never requests or resets macOS permissions.")
                    .font(.system(size: 11)).foregroundStyle(TactTheme.orange).padding(.bottom, 20)
            }
            HStack {
                HStack(spacing: 6) {
                    ForEach(0..<5) { index in Circle().fill(index == flow.step.rawValue ? TactTheme.orange : TactTheme.line).frame(width: 5, height: 5) }
                }
                Spacer()
                Button(flow.step == .mouse ? "Open tact" : (flow.step == .welcome ? "Let’s go" : "Continue")) {
                    Task { await flow.next() }
                }.buttonStyle(TactButtonStyle(prominent: true)).disabled(flow.isChecking)
            }
            Button("Set up later") { flow.finish() }.buttonStyle(.plain)
                .font(.system(size: 11)).foregroundStyle(TactTheme.muted).padding(.top, 16)
        }
        .padding(32)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await flow.check() } }
        }
    }
}
