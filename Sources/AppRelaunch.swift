import AppKit

@MainActor
func relaunchTact() throws {
    // Pass the path as an argument, not shell interpolation. The delay lets
    // this instance release its HID handles and bridge before the new launch.
    let helper = Process()
    helper.executableURL = URL(fileURLWithPath: "/bin/sh")
    helper.arguments = ["-c", "sleep 0.7; exec /usr/bin/open -n \"$1\" --args --onboarding --skip-intro", "tact-relaunch", Bundle.main.bundleURL.path]
    try helper.run()
    NSApplication.shared.terminate(nil)
}
