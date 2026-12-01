import SwiftUI
import ApplicationServices
import IOKit.hid

private enum TactStyle {
    static let canvas = Color(red: 0.065, green: 0.075, blue: 0.071)
    static let panel = Color(red: 0.105, green: 0.118, blue: 0.110)
    static let ink = Color(red: 0.95, green: 0.94, blue: 0.90)
    static let muted = Color(red: 0.62, green: 0.66, blue: 0.63)
    static let orange = Color(red: 1.0, green: 0.55, blue: 0.32)
    static let line = Color.white.opacity(0.10)
}

struct TactMark: View {
    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array([14.0, 27.0, 40.0, 27.0, 14.0].enumerated()), id: \.offset) { _, height in
                Capsule().fill(TactStyle.orange).frame(width: 5, height: height)
            }
        }
        .accessibilityHidden(true)
    }
}

struct ContentView: View {
    @ObservedObject private var web = WebServer.shared
    @ObservedObject private var haptics = HapticEngine.shared
    @ObservedObject private var notifications = NotificationWatcher.shared
    @ObservedObject private var push = PushTest.shared
    @AppStorage("systemNotificationsEnabled") private var notificationsEnabled = true
    @AppStorage("notificationPattern") private var notificationPattern = "pulse"
    @AppStorage("allowWebHaptics") private var webEnabled = true
    @StateObject private var viewState = TactViewState()
    private let patterns = [("single", "Single tap"), ("double", "Double tap"), ("pulse", "Pulse"),
                            ("heartbeat", "Heartbeat"), ("triple", "Triple tap")]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                TactMark().frame(width: 46, height: 44)
                Text("tact").font(.system(size: 35, weight: .semibold, design: .rounded)).tracking(-1.5)
                Spacer()
                Text("MX MASTER 4")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(1)
                    .foregroundStyle(TactStyle.muted)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .overlay(Capsule().stroke(TactStyle.line))
            }
            .padding(.bottom, 25)

            Text("Feel what matters.")
                .font(.system(size: 32, weight: .medium)).tracking(-1)
            Text("Small signals. A little closer.")
                .font(.system(size: 14)).foregroundStyle(TactStyle.muted)
                .padding(.top, 6).padding(.bottom, 24)

            HStack(spacing: 14) {
                Image(systemName: "computermouse").font(.system(size: 24)).foregroundStyle(TactStyle.orange)
                VStack(alignment: .leading, spacing: 5) {
                    Text("Start with a tap").font(.system(size: 14, weight: .semibold))
                    Text(haptics.status).font(.system(size: 11))
                        .foregroundStyle(TactStyle.muted).fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                Spacer(minLength: 8)
                Button("Try haptics") { haptics.playPattern("single") }
                    .buttonStyle(TactButtonStyle(prominent: false))
            }
            .padding(18).background(TactStyle.panel, in: RoundedRectangle(cornerRadius: 16))
            .padding(.bottom, 22)

            sectionTitle("01", title: "Notifications", enabled: $notificationsEnabled)
            Text("A quiet nudge when something comes in.")
                .font(.system(size: 13)).foregroundStyle(TactStyle.muted).padding(.top, 8)
            HStack(spacing: 12) {
                Text("Pattern").font(.system(size: 12)).foregroundStyle(TactStyle.muted)
                Picker("Notification pattern", selection: $notificationPattern) {
                    ForEach(patterns, id: \.0) { key, title in Text(title).tag(key) }
                }
                .labelsHidden().frame(width: 144).tint(TactStyle.orange)
                .onChange(of: notificationPattern) { _, pattern in haptics.playPattern(pattern) }
                Spacer()
                Button(action: { push.send() }) {
                    HStack(spacing: 7) {
                        if push.isRunning { ProgressView().controlSize(.small).tint(TactStyle.canvas) }
                        else { Image(systemName: "paperplane.fill") }
                        Text(push.isRunning ? "Testing…" : "Try Push")
                    }
                }
                .buttonStyle(TactButtonStyle(prominent: true))
                .disabled(!notificationsEnabled || push.isRunning)
            }
            .padding(.top, 17)
            Text(push.message).font(.system(size: 11)).foregroundStyle(TactStyle.muted)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 11)
            if push.needsSettings {
                Text("System Settings → Notifications → tact")
                    .font(.system(size: 11, weight: .medium)).foregroundStyle(TactStyle.orange).padding(.top, 5)
            }

            Rectangle().fill(TactStyle.line).frame(height: 1).padding(.vertical, 22)

            sectionTitle("02", title: "Browser", enabled: $webEnabled)
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Give clicks and links a little texture.")
                        .font(.system(size: 13)).foregroundStyle(TactStyle.muted)
                    HStack(spacing: 6) {
                        Circle().fill(web.isConnected ? TactStyle.orange : TactStyle.muted).frame(width: 5, height: 5)
                        Text(web.isConnected ? "Local bridge ready" : "Bridge unavailable — see details")
                            .font(.system(size: 11)).foregroundStyle(TactStyle.muted)
                    }
                }
                Spacer()
                Link(destination: URL(string: "https://github.com/clemensoso/HapticMaster#browser-companion")!) {
                    Label("Get extension", systemImage: "arrow.up.right").font(.system(size: 12, weight: .medium))
                }.tint(TactStyle.ink)
            }.padding(.top, 8)

            Spacer(minLength: 18)
            DisclosureGroup("Connection & permissions", isExpanded: $viewState.showDetails) {
                VStack(alignment: .leading, spacing: 7) {
                    Text(notifications.status)
                    Text(web.status)
                    Text("Direct Bluetooth · KNOCK 12 · Options+ can stay open")
                    HStack(spacing: 16) {
                        Button("Allow Accessibility") {
                            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
                            _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
                        }
                        Button("Allow Input Monitoring") { _ = IOHIDRequestAccess(kIOHIDRequestTypeListenEvent) }
                    }.buttonStyle(.plain).foregroundStyle(TactStyle.orange).padding(.top, 3)
                }
                .font(.system(size: 11)).foregroundStyle(TactStyle.muted)
                .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
            }
            .font(.system(size: 11)).foregroundStyle(TactStyle.muted).tint(TactStyle.muted)
            .padding(.bottom, 18)
            HStack {
                Text("Made to be felt.").font(.system(size: 11)).foregroundStyle(TactStyle.muted)
                Spacer()
                Link("GitHub", destination: URL(string: "https://github.com/clemensoso/HapticMaster")!)
                Button("Quit tact") { NSApplication.shared.terminate(nil) }.buttonStyle(.plain)
            }.font(.system(size: 11)).foregroundStyle(TactStyle.muted)
        }
        .padding(30)
        .frame(width: 560, height: 750)
        .background(TactStyle.canvas)
        .foregroundStyle(TactStyle.ink)
        .preferredColorScheme(.dark)
    }

    private func sectionTitle(_ number: String, title: String, enabled: Binding<Bool>) -> some View {
        HStack(spacing: 10) {
            Text(number).font(.system(size: 10, weight: .medium, design: .monospaced)).foregroundStyle(TactStyle.orange)
            Text(title).font(.system(size: 18, weight: .semibold)).tracking(-0.3)
            Spacer()
            Toggle(title, isOn: enabled).labelsHidden().toggleStyle(.switch).tint(TactStyle.orange).controlSize(.small)
        }
    }
}

struct TactButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    let prominent: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .padding(.horizontal, 15).padding(.vertical, 11)
            .foregroundStyle(prominent ? TactStyle.canvas : TactStyle.ink)
            .background(prominent ? TactStyle.orange : Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(prominent ? .clear : TactStyle.line))
            .opacity(!isEnabled ? 0.4 : (configuration.isPressed ? 0.7 : 1))
    }
}

private final class TactViewState: ObservableObject {
    @Published var showDetails = false
}
