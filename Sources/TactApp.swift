import SwiftUI

@main
struct TactApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup("tact") {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        UserDefaults.standard.register(defaults: [
            "systemNotificationsEnabled": true, "allowWebHaptics": true, "notificationPattern": "single"
        ])
        // Preview launches must not compete with the running app's bridge or
        // watch system notifications. They only render simulated setup states.
        guard !CommandLine.arguments.contains("--onboarding-preview") else { return }
        Task { @MainActor in PushTest.shared.prepare() }
        WebServer.shared.start()
        NotificationWatcher.shared.start()
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        WebServer.shared.stop()
    }
}
