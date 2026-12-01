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
            "systemNotificationsEnabled": true, "allowWebHaptics": true, "notificationPattern": "pulse"
        ])
        Task { @MainActor in PushTest.shared.prepare() }
        WebServer.shared.start()
        NotificationWatcher.shared.start()
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        WebServer.shared.stop()
    }
}
