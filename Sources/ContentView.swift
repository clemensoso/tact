import SwiftUI

@MainActor
final class LaunchState: ObservableObject {
    @Published var showingIntro = true
    func finishIntro(reducedMotion: Bool) async {
        let skip = CommandLine.arguments.contains("--skip-intro")
        try? await Task.sleep(nanoseconds: skip ? 0 : (reducedMotion ? 350_000_000 : 1_800_000_000))
        guard !Task.isCancelled else { return }
        showingIntro = false
        if CommandLine.arguments.contains("--onboarding-preview") { SetupFlow.shared.start(.preview) }
        else if CommandLine.arguments.contains("--onboarding") { SetupFlow.shared.start(.live) }
        else { SetupFlow.shared.startIfNeeded() }
    }
}

struct ContentView: View {
    @StateObject private var launch = LaunchState()
    @ObservedObject private var setup = SetupFlow.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        ZStack {
            if launch.showingIntro {
                BootView()
                    .task { await launch.finishIntro(reducedMotion: reduceMotion) }
            } else if setup.isPresented {
                OnboardingView()
            } else if CommandLine.arguments.contains("--onboarding-preview") {
                VStack(spacing: 20) {
                    Text("Preview complete").font(.title2)
                    Button("Replay setup") { setup.start(.preview) }.buttonStyle(TactButtonStyle(prominent: true))
                    Button("Quit preview") { NSApplication.shared.terminate(nil) }.buttonStyle(.plain)
                }
            } else {
                MainView(replayIntro: { launch.showingIntro = true })
            }
        }
        .frame(width: 480, height: 620)
        .background(TactTheme.canvas).foregroundStyle(TactTheme.ink)
        .preferredColorScheme(.dark)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: launch.showingIntro)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: setup.isPresented)
    }
}

struct BootView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let opacity = reduceMotion ? 1 : 0.8 + 0.2 * sin(context.date.timeIntervalSinceReferenceDate * 5)
            VStack(spacing: 16) {
                TactMark(animated: true).scaleEffect(1.3)
                Text("tact").font(.system(size: 44, weight: .semibold, design: .rounded))
                    .tracking(-2).opacity(opacity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityLabel("Starting tact")
    }
}

struct MainView: View {
    var replayIntro: () -> Void = {}
    @ObservedObject private var web = WebServer.shared
    @ObservedObject private var haptics = HapticEngine.shared
    @ObservedObject private var push = PushTest.shared
    @ObservedObject private var notifications = NotificationWatcher.shared
    @AppStorage("systemNotificationsEnabled") private var notificationsEnabled = true
    @AppStorage("allowWebHaptics") private var webEnabled = true
    @AppStorage("notificationPattern") private var selected = "single"
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                TactMark().scaleEffect(0.72).frame(width: 36, height: 38)
                Text("tact").font(.system(size: 30, weight: .semibold, design: .rounded)).tracking(-1.5)
                Spacer()
                Menu {
                    Button("Run setup again") { SetupFlow.shared.start(.live) }
                    Button("Preview onboarding…") { SetupFlow.shared.start(.preview) }
                    Button("Replay intro", action: replayIntro)
                    Divider()
                    Link("GitHub", destination: URL(string: "https://github.com/clemensoso/tact")!)
                    Button("Quit tact") { NSApplication.shared.terminate(nil) }
                } label: { Image(systemName: "ellipsis").frame(width: 25, height: 25) }
                .menuStyle(.borderlessButton).fixedSize()
                .accessibilityLabel("tact menu")
            }.padding(.bottom, 33)

            HStack {
                Text("Notifications").font(.system(size: 18, weight: .medium))
                Spacer()
                Toggle("Notifications", isOn: $notificationsEnabled).labelsHidden().toggleStyle(.switch).tint(TactTheme.orange)
            }
            HStack {
                Picker("Pattern", selection: $selected) {
                    ForEach(HapticPattern.allCases) { pattern in Text(pattern.title).tag(pattern.rawValue) }
                }.labelsHidden().frame(width: 128)
                Spacer()
                PatternTimeline(pattern: HapticPattern(rawValue: selected) ?? .single)
                Button { haptics.playPattern(selected) } label: {
                    Image(systemName: "play.fill").font(.system(size: 11))
                }.buttonStyle(TactButtonStyle()).accessibilityLabel("Preview selected pattern")
            }.padding(.top, 17)
            Button(push.isRunning ? "Testing…" : "Try Push") { push.send() }
                .buttonStyle(TactButtonStyle(prominent: true))
                .disabled(!notificationsEnabled || push.isRunning).padding(.top, 18)
            Text(push.message).font(.system(size: 11)).foregroundStyle(TactTheme.muted)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 10)
            if push.needsSettings {
                Text("System Settings → Notifications → tact").font(.system(size: 11)).foregroundStyle(TactTheme.orange).padding(.top, 5)
            }

            Rectangle().fill(TactTheme.line).frame(height: 1).padding(.vertical, 26)
            HStack {
                Text("Browser").font(.system(size: 18, weight: .medium))
                Spacer()
                Toggle("Browser", isOn: $webEnabled).labelsHidden().toggleStyle(.switch).tint(TactTheme.orange)
            }
            HStack {
                Text(web.isConnected ? "Companion ready" : web.status)
                    .font(.system(size: 11)).foregroundStyle(TactTheme.muted)
                Spacer()
                Link("Get extension ↗", destination: URL(string: "https://github.com/clemensoso/tact#browser")!)
                    .font(.system(size: 11)).tint(TactTheme.ink)
            }.padding(.top, 12)
            Spacer(minLength: 15)
            HStack {
                Text("MX Master 4 · Bluetooth").font(.system(size: 11)).foregroundStyle(TactTheme.muted)
                Spacer()
                Button("Test mouse") { haptics.playPattern("single") }.buttonStyle(.plain)
                    .font(.system(size: 11)).foregroundStyle(TactTheme.orange)
            }
            Text(haptics.status).font(.system(size: 10)).foregroundStyle(TactTheme.muted)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 6)
            Text(notifications.status).font(.system(size: 10)).foregroundStyle(TactTheme.muted).padding(.top, 5)
        }.padding(30)
    }
}
