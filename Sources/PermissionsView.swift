import SwiftUI

@MainActor
final class PermissionPanel: ObservableObject {
    @Published var notifications: PushAccess = .undecided
    @Published var mouse = false
    @Published var accessibility = false
    func refresh() async {
        notifications = await MacPushNotificationClient().access()
        let client = MacPermissionClient()
        mouse = await client.state(for: .inputMonitoring) == .allowed
        accessibility = await client.state(for: .accessibility) == .allowed
    }
}

struct PermissionsView: View {
    @StateObject private var model = PermissionPanel()
    @ObservedObject private var push = PushTest.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack {
                Text("Permissions").font(.system(size: 24, weight: .semibold)).tracking(-0.7)
                Spacer()
                Button("Done") { dismiss() }.buttonStyle(.plain).foregroundStyle(TactTheme.muted)
            }
            row("Notifications", status: model.notifications.rawValue, page: .notifications)
            row("Mouse access", status: model.mouse ? "Allowed" : "Needs access", page: .inputMonitoring)
            row("Accessibility helper", status: model.accessibility ? "Allowed" : "Optional", page: .accessibility)
            Text("macOS remembers previous choices. Open Settings to change them; reinstalling is not required.")
                .font(.system(size: 11)).foregroundStyle(TactTheme.muted)
            HStack {
                Button("Check again") { Task { await model.refresh() } }.buttonStyle(TactButtonStyle())
                Spacer()
                Button("Copy diagnostics") {
                    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
                    let text = "tact \(version)\nBundle: \(Bundle.main.bundleIdentifier ?? "?")\nNotifications: \(model.notifications.rawValue)\nInput Monitoring: \(model.mouse)\nAccessibility: \(model.accessibility)\n\(push.diagnostics)\nObserver: \(NotificationWatcher.shared.status)\nLast banner source: \(NotificationWatcher.shared.lastSource)\nWindow shapes: \(NotificationWatcher.shared.lastWindowSummary)\nSetup connection: \(SetupFlow.shared.mouseReport.state)\nSetup detail: \(SetupFlow.shared.mouseReport.detail)\nMouse: \(HapticEngine.shared.status)"
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                }.buttonStyle(.plain).font(.system(size: 11)).foregroundStyle(TactTheme.muted)
            }
        }.padding(28).frame(width: 380)
            .background(TactTheme.canvas).foregroundStyle(TactTheme.ink).preferredColorScheme(.dark)
            .task { await model.refresh() }
            .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await model.refresh() } } }
    }
    private func row(_ title: String, status: String, page: SettingsPage) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.system(size: 17, weight: .medium))
                Text(status).font(.system(size: 15)).foregroundStyle(TactTheme.muted)
            }
            Spacer()
            Button("Open ↗") { page.open() }.buttonStyle(.plain).font(.system(size: 12)).foregroundStyle(TactTheme.orange)
        }
    }
}
