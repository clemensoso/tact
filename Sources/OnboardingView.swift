import SwiftUI

struct OnboardingView: View {
    @ObservedObject private var flow = SetupFlow.shared
    @Environment(\.scenePhase) private var scenePhase
    private var isPermission: Bool { [.inputMonitoring,.notifications,.accessibility].contains(flow.step) }
    private var title: String {
        if flow.step == .mouse {
            if flow.tapAcknowledged { return "Did you\nfeel it?" }
            switch flow.mouseReport.state {
            case .ready: return "Mouse found."
            case .checking, .unchecked: return "Finding\nyour mouse…"
            case .needsAccess: return "Access\nis missing."
            case .useBluetooth: return "Use\nBluetooth."
            case .ambiguous: return "Reconnect\nyour mouse."
            case .interfaceUnavailable: return "Restart tact."
            case .communicationFailed: return "Let’s try\nagain."
            default: return "Connect\nyour mouse."
            }
        }
        switch flow.step {
        case .welcome: return "Feel a\nlittle more."
        case .inputMonitoring: return flow.permission == .allowed ? "Access\nallowed." : "Allow mouse\naccess."
        case .notifications: return "Allow\nnotifications."
        case .accessibility: return "A little\nextra help."
        default: return ""
        }
    }
    private var detail: String {
        switch flow.step {
        case .welcome: return "A few steps. Then a little tap."
        case .inputMonitoring: return flow.permission == .allowed ? "tact can now check your mouse." : "Turn on tact in Input Monitoring."
        case .notifications: return "Let tact send you a test banner."
        case .accessibility: return "Optional. Helps tact notice banners sooner."
        case .mouse:
            if flow.tapAcknowledged { return "You should have felt one short tap." }
            switch flow.mouseReport.state {
            case .ready: return "Your MX Master 4 is ready to test."
            case .needsAccess: return "Enable tact in Input Monitoring."
            case .useBluetooth: return "Bolt isn’t supported yet."
            case .interfaceUnavailable: return "The mouse is visible. Its haptics aren’t ready."
            case .communicationFailed: return "The tap didn’t finish. Try once more."
            case .ambiguous: return "Several mouse interfaces were found."
            case .checking, .unchecked: return "Checking Bluetooth and haptics."
            default: return "Connect your MX Master 4 via Bluetooth."
            }
        }
    }
    private var primary: String {
        if flow.isChecking { return "Checking…" }
        if flow.step == .welcome { return "Get started" }
        if flow.step == .mouse {
            if flow.tapAcknowledged { return "Yes, I felt it" }
            switch flow.mouseReport.state {
            case .ready: return "Try a tap"
            case .needsAccess: return "Open Input Monitoring"
            case .notFound,.useBluetooth: return "Open Bluetooth"
            case .interfaceUnavailable: return "Restart tact"
            default: return "Check again"
            }
        }
        if flow.permission == .allowed { return flow.step == .accessibility ? "Open tact" : "Continue" }
        switch flow.step {
        case .inputMonitoring: return "Open Input Monitoring"
        case .notifications: return "Allow notifications"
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
            }.font(.system(size: 15)).foregroundStyle(TactTheme.muted).frame(height: 22)
            Spacer(minLength: 25)
            if flow.step == .welcome { TactMark().padding(.bottom, 26) }
            Text(title).font(.system(size: 43, weight: .semibold)).tracking(-1.6)
                .fixedSize(horizontal: false, vertical: true)
            Text(detail).font(.system(size: 18)).foregroundStyle(TactTheme.muted)
                .lineSpacing(3).fixedSize(horizontal: false, vertical: true).padding(.top, 18)

            if flow.step == .inputMonitoring && flow.permission != .allowed || flow.step == .mouse && flow.mouseReport.state == .needsAccess {
                HStack {
                    Image(systemName: "app.fill").foregroundStyle(TactTheme.orange)
                    Text("tact.app").fontWeight(.medium)
                    Spacer()
                    Button("Show") { flow.showApp() }.buttonStyle(.plain).foregroundStyle(TactTheme.orange)
                }.font(.system(size: 17)).padding(18)
                    .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16)).padding(.top, 25)
                Text("Already on? Remove it. Add this app again.")
                    .font(.system(size: 16)).foregroundStyle(TactTheme.muted).padding(.top, 13)
            }
            if isPermission && flow.permission == .allowed {
                Label("Allowed", systemImage: "checkmark.circle.fill").font(.system(size: 17))
                    .foregroundStyle(TactTheme.orange).padding(.top, 25)
            }
            if isPermission && flow.step != .inputMonitoring && flow.permission != .allowed {
                Button("Open Settings") { flow.openSettings() }.buttonStyle(.plain)
                    .font(.system(size: 17)).foregroundStyle(TactTheme.orange).padding(.top, 22)
            }
            if let error = flow.errorMessage {
                Text(error).font(.system(size: 16)).foregroundStyle(TactTheme.orange).lineLimit(2).help(error).padding(.top, 12)
            }
            Spacer(minLength: 25)
            if flow.mode == .preview {
                Menu("Preview states") {
                    Button("Access missing") { flow.simulateMissingPermission() }
                    Button("Access allowed") { Task { await flow.check(request: true) } }
                    Button("No mouse") { flow.simulateMouseState(.notFound) }
                    Button("Mouse needs access") { flow.simulateMouseState(.needsAccess) }
                    Button("Mouse ready") { flow.simulateMouseState(.ready) }
                }.font(.system(size: 14)).foregroundStyle(TactTheme.muted).padding(.bottom, 14)
            }
            Button(primary) { Task { await primaryAction() } }
                .buttonStyle(TactButtonStyle(prominent: true)).disabled(flow.isChecking)
            if flow.step == .inputMonitoring && flow.permission != .allowed || flow.step == .mouse && flow.mouseReport.state == .needsAccess {
                Button { Task { await flow.check(); if flow.step == .mouse { await flow.inspectMouse() } } } label: {
                    Text("Check access").frame(maxWidth: .infinity)
                }.buttonStyle(TactButtonStyle()).disabled(flow.isChecking).padding(.top, 10)
                Button("Restart tact") { flow.restartApp() }.buttonStyle(.plain)
                    .font(.system(size: 16)).foregroundStyle(TactTheme.muted).frame(maxWidth: .infinity).padding(.top, 16)
            } else if flow.step == .mouse {
                if flow.tapAcknowledged {
                    Button("Try again") { Task { await flow.testMouse() } }.buttonStyle(.plain)
                        .font(.system(size: 16)).foregroundStyle(TactTheme.muted).frame(maxWidth: .infinity).padding(.top, 16)
                } else if flow.mouseReport.state != .ready {
                    Button("Check again") { Task { await flow.inspectMouse() } }.buttonStyle(.plain)
                        .font(.system(size: 16)).foregroundStyle(TactTheme.muted).frame(maxWidth: .infinity).padding(.top, 16).disabled(flow.isChecking)
                }
            } else if flow.step == .welcome {
                Button("Set up later") { flow.deferSetup() }.buttonStyle(.plain)
                    .font(.system(size: 16)).foregroundStyle(TactTheme.muted).frame(maxWidth: .infinity).padding(.top, 16)
            } else if flow.step != .inputMonitoring {
                Button(flow.step == .accessibility ? "Skip" : "Not now") { Task { await flow.next() } }.buttonStyle(.plain)
                    .font(.system(size: 16)).foregroundStyle(TactTheme.muted).frame(maxWidth: .infinity).padding(.top, 16).disabled(flow.isChecking)
            }
        }.padding(32)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { if flow.step == .mouse { await flow.inspectMouse() } else { await flow.check() } } }
        }
    }
    private func primaryAction() async {
        if flow.step == .welcome { await flow.next(); return }
        if flow.step == .mouse {
            if flow.tapAcknowledged { await flow.confirmMouse(); return }
            switch flow.mouseReport.state {
            case .ready: await flow.testMouse()
            case .needsAccess,.notFound,.useBluetooth: flow.openSettings()
            case .interfaceUnavailable: flow.restartApp()
            default: await flow.inspectMouse()
            }
            return
        }
        if flow.step == .inputMonitoring && flow.permission != .allowed {
            await flow.check(request: true)
            if flow.permission != .allowed { flow.openSettings() }
        } else { await flow.grantAndContinue() }
    }
}
