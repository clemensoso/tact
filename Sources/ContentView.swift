import SwiftUI

@MainActor
final class LaunchState: ObservableObject {
    @Published var showingIntro = true
    func finishIntro(reducedMotion: Bool) async {
        let skip = CommandLine.arguments.contains("--skip-intro")
        try? await Task.sleep(nanoseconds: skip ? 0 : (reducedMotion ? 300_000_000 : 1_500_000_000))
        guard !Task.isCancelled else { return }
        showingIntro = false
        if CommandLine.arguments.contains("--onboarding-preview") { SetupFlow.shared.start(.preview) }
        else if CommandLine.arguments.contains("--onboarding") { SetupFlow.shared.start(.live) }
        else { await SetupFlow.shared.startIfNeeded() }
    }
}

@MainActor
final class MainViewState: ObservableObject {
    @Published var permissionsPresented = false
    @Published var mouseMessageVisible = false
}

struct ContentView: View {
    @StateObject private var launch = LaunchState()
    @ObservedObject private var setup = SetupFlow.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        ZStack {
            if launch.showingIntro {
                BootView().task { await launch.finishIntro(reducedMotion: reduceMotion) }
            } else if setup.isPresented {
                OnboardingView()
            } else if CommandLine.arguments.contains("--onboarding-preview") {
                VStack(spacing: 24) {
                    Text("That’s the setup.").font(.title2)
                    Button("Again") { setup.start(.preview) }.buttonStyle(TactButtonStyle(prominent: true))
                    Button("Close preview") { NSApplication.shared.terminate(nil) }.buttonStyle(.plain)
                }.padding(40)
            } else { MainView(replayIntro: { launch.showingIntro = true }) }
        }
        .frame(width: 420, height: 680)
        .background(TactTheme.canvas).foregroundStyle(TactTheme.ink).preferredColorScheme(.dark)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: launch.showingIntro)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: setup.isPresented)
    }
}

struct BootView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            VStack(spacing: 14) {
                TactMark(animated: true)
                Text("tact").font(.system(size: 36, weight: .semibold, design: .rounded)).tracking(-1.5)
                    .opacity(reduceMotion ? 1 : 0.85 + 0.15 * sin(context.date.timeIntervalSinceReferenceDate * 5))
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }.accessibilityLabel("Starting tact")
    }
}

struct MainView: View {
    var replayIntro: () -> Void = {}
    @StateObject private var viewState = MainViewState()
    @ObservedObject private var haptics = HapticEngine.shared
    @ObservedObject private var push = PushTest.shared
    @AppStorage("systemNotificationsEnabled") private var enabled = true
    @AppStorage("allowWebHaptics") private var browser = true
    @AppStorage("notificationPattern") private var pattern = "single"
    @Environment(\.scenePhase) private var scenePhase
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Menu {
                    Button("Permissions & diagnostics…") { viewState.permissionsPresented = true }
                    Button("Test mouse") { haptics.playPattern(pattern); pushMouseStatus() }
                    Button("Run setup again") { SetupFlow.shared.start(.live) }
                    Button("Preview onboarding…") { SetupFlow.shared.start(.preview) }
                    Button("Replay intro", action: replayIntro)
                    Link("Browser companion ↗", destination: URL(string: "https://github.com/clemensoso/tact#browser")!)
                    Divider()
                    Button("Quit tact") { NSApplication.shared.terminate(nil) }
                } label: { Image(systemName: "ellipsis").frame(width: 22, height: 20) }
                .menuStyle(.borderlessButton).fixedSize().accessibilityLabel("tact menu")
            }
            Spacer(minLength: 12)
            TactMark()
            Text("tact").font(.system(size: 40, weight: .semibold, design: .rounded)).tracking(-1.5).padding(.top, 12)
            Spacer(minLength: 24)
            VStack(spacing: 18) {
                HStack {
                    Text("Notifications")
                    Spacer()
                    Toggle("Notifications", isOn: $enabled).labelsHidden().toggleStyle(.switch).tint(TactTheme.orange)
                }
                HStack {
                    Picker("Pattern", selection: $pattern) {
                        ForEach(HapticPattern.allCases) { Text($0.title).tag($0.rawValue) }
                    }.labelsHidden().frame(width: 120, alignment: .leading)
                    Spacer()
                    Button { haptics.playPattern(pattern); pushMouseStatus() } label: { Image(systemName: "play.fill").font(.system(size: 11)) }
                        .buttonStyle(TactButtonStyle()).accessibilityLabel("Preview selected pattern")
                }
                Divider().overlay(TactTheme.line)
                HStack {
                    Text("Browser")
                    Spacer()
                    Toggle("Browser", isOn: $browser).labelsHidden().toggleStyle(.switch).tint(TactTheme.orange)
                }
            }.font(.system(size: 17)).padding(20)
                .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 22))
            Spacer(minLength: 18)
            if viewState.mouseMessageVisible || !push.message.isEmpty {
                Text(viewState.mouseMessageVisible ? haptics.status : push.message).font(.system(size: 15)).foregroundStyle(TactTheme.muted)
                    .multilineTextAlignment(.center).lineLimit(3).help(push.message).padding(.bottom, 10)
            }
            if push.needsSettings {
                Button("Open notification settings ↗") { SettingsPage.notifications.open() }
                    .buttonStyle(.plain).font(.system(size: 15)).foregroundStyle(TactTheme.orange).padding(.bottom, 12)
            }
            Button(push.isRunning ? "Sending…" : "Try Push") { push.send() }
                .buttonStyle(TactButtonStyle(prominent: true)).disabled(push.isRunning)
            // Testing a banner remains possible with haptics switched off.
            if !enabled {
                Text("Notification haptics are off.").font(.system(size: 14)).foregroundStyle(TactTheme.muted).padding(.top, 8)
            }
        }
        .padding(28)
        .sheet(isPresented: $viewState.permissionsPresented) { PermissionsView() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await push.refreshAccess() } } }
    }
    private func pushMouseStatus() {
        viewState.mouseMessageVisible = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            viewState.mouseMessageVisible = false
        }
    }
}
