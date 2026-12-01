import SwiftUI

struct OnboardingView: View {
    @ObservedObject private var flow = SetupFlow.shared
    @ObservedObject private var haptics = HapticEngine.shared
    @Environment(\.scenePhase) private var scenePhase
    private var title: String {
        switch flow.step {
        case .welcome: return "A little closer."
        case .notifications: return "Allow\nnotifications."
        case .inputMonitoring: return "Connect\nyour mouse."
        case .accessibility: return "Feel what\ncomes in."
        case .mouse: return "One little tap."
        }
    }
    private var detail: String {
        switch flow.step {
        case .welcome: return "Feel notifications through your mouse. Let’s set up tact."
        case .notifications: return "Let tact send you a test notification."
        case .inputMonitoring: return "Allow Input Monitoring so tact can talk to your MX Master 4."
        case .accessibility: return "Optional: allow Accessibility to help tact notice banners sooner. You can skip this."
        case .mouse: return "Connect your MX Master 4 over Bluetooth. Try a single tap."
        }
    }
    private var action: String {
        if flow.isChecking { return "Checking…" }
        if flow.step == .welcome { return "Get started" }
        if flow.step == .mouse { return "Open tact" }
        if flow.permission == .allowed { return "Continue" }
        switch flow.step {
        case .notifications: return "Allow notifications"
        case .inputMonitoring: return "Allow mouse access"
        default: return "Allow Accessibility"
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                if flow.step != .welcome {
                    Button { Task { await flow.back() } } label: { Label("Back", systemImage: "chevron.left") }
                        .buttonStyle(.plain).disabled(flow.isChecking)
                }
                Spacer()
                if flow.mode == .preview { Text("Preview").foregroundStyle(TactTheme.orange) }
            }.font(.system(size: 11)).foregroundStyle(TactTheme.muted).frame(height: 18)
            Spacer()
            if flow.step == .welcome { TactMark().padding(.bottom, 24) }
            Text(title).font(.system(size: 34, weight: .semibold)).tracking(-1.2)
                .fixedSize(horizontal: false, vertical: true)
            Text(detail).font(.system(size: 14)).foregroundStyle(TactTheme.muted)
                .lineSpacing(3).fixedSize(horizontal: false, vertical: true).padding(.top, 14)
            if flow.step != .welcome && flow.step != .mouse {
                if flow.permission == .allowed {
                    Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(TactTheme.orange).font(.system(size: 12)).padding(.top, 22)
                } else {
                    Text(flow.errorMessage ?? "If macOS has already saved your choice, it won’t ask again. Enable tact in Settings.")
                        .font(.system(size: 11)).foregroundStyle(TactTheme.muted)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, 18)
                    Button("Open settings ↗") { flow.openSettings() }.buttonStyle(.plain)
                        .font(.system(size: 12)).foregroundStyle(TactTheme.orange).padding(.top, 12)
                }
                if flow.mode == .preview {
                    Button("Show missing permission") { flow.simulateMissingPermission() }.buttonStyle(.plain)
                        .font(.system(size: 11)).foregroundStyle(TactTheme.muted).padding(.top, 12)
                }
            }
            if flow.step == .mouse {
                Button("Try a tap") { if flow.mode == .live { haptics.playPattern("single") } }
                    .buttonStyle(TactButtonStyle()).padding(.top, 22)
                Text(flow.mode == .preview ? "Preview — no mouse signal." : haptics.status)
                    .font(.system(size: 11)).foregroundStyle(TactTheme.muted).padding(.top, 10)
            }
            Spacer()
            if flow.mode == .preview {
                Text("Simulated states. Your macOS permissions stay unchanged.")
                    .font(.system(size: 10)).foregroundStyle(TactTheme.muted).padding(.bottom, 16)
            }
            Button(action) {
                Task {
                    if flow.step == .welcome || flow.step == .mouse { await flow.next() }
                    else { await flow.grantAndContinue() }
                }
            }.buttonStyle(TactButtonStyle(prominent: true)).disabled(flow.isChecking)
            Button("Maybe later") {
                if flow.step == .welcome { flow.finish() }
                else { Task { await flow.next() } }
            }.buttonStyle(.plain).font(.system(size: 12)).foregroundStyle(TactTheme.muted)
                .frame(maxWidth: .infinity).padding(.top, 17).disabled(flow.isChecking)
        }
        .padding(30)
        .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await flow.check() } } }
    }
}
