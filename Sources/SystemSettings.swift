import AppKit

/// Settings links are a convenience; the UI also names the page explicitly.
enum SettingsPage {
    case notifications, inputMonitoring, accessibility
    var url: URL {
        switch self {
        case .notifications: return URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=com.clemensoso.tact")!
        case .inputMonitoring: return URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!
        case .accessibility: return URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        }
    }
    @MainActor func open() {
        if !NSWorkspace.shared.open(url) {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
        }
    }
}
