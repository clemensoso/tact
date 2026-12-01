# tact — validation and hardware limits

## Build

Local environment: Apple Silicon macOS host, Xcode 27.2 (27B52), Apple Swift
6.4.2. Deployment target macOS 14.0.

- arm64 native compilation, app bundle creation and ad-hoc signature validation:
  passed.
- x86_64 cross-compilation and ad-hoc signature validation: passed. This is not
  execution on Intel hardware.
- No Developer ID signature, notarization, Gatekeeper distribution test, macOS
  14 runtime test, or signed Firefox add-on has been performed.

## Automated checks

- 27 hardware-free checks passed: long-report bytes; runtime feature index;
  KNOCK 12; matching ACK and error 0x06; BLE slot-0 replies; unrelated client,
  receiver slot and unsolicited event rejection; report-ID normalization;
  missing feature; no configuration/status dependency; no trigger retry;
  HTTP fragmentation, framing limits, origin/host checks, invalid patterns,
  and a non-haptic health endpoint.
- JavaScript syntax checked for all three upstream extension source copies.
- 4 real TCP/HTTP loopback checks passed with a fake haptic sink: Chrome and
  Firefox extension origins accepted and delivered, web origin rejected, app
  toggle honored. These tests do not load a browser or touch a HID device.
- 10 simulated notification test-flow checks: first-use authorization, denial,
  disabled banners, duplicate prevention, schedule failure, missing/stale observer
  events, observed activity and completed state. No real notification permission
  is requested by these tests and no HID call is made.
- A rendered SwiftUI preview was visually inspected for the rebrand. It shows
  the initial UI state; it is not evidence of a connected browser/mouse.
- CI workflow includes all suites and both compile targets. The previous run
  could not acquire a hosted macOS arm64 runner (GitHub capacity), before any
  test steps started. This workflow now uses an explicit Intel runner and
  compiles both architectures. Local checks are reported separately from CI.

Port 3000 was already occupied during local validation by a process named
`Haptic`, listening on all interfaces. It was not stopped or modified. The new
bridge was tested on an OS-assigned free port, while the production default
remains IPv4 loopback port 3000. Quit the old Haptic app before using this build.

## Physical evidence and limits

User-provided evidence: `mx4-haptic 0.1.2`, Python 3.13, repeatedly played KNOCK
and the user felt vibration. Its separate `haptics status` returned HID++ 0x06.
This review verified the exact release source/provenance, not a fresh capture
of those user-side transactions. No cause for that status
error is established.

The user subsequently reported that the native Swift app now works after
manually granting its macOS permissions. Treat that as user-reported success
of the direct haptics path, not independent instrumentation or a complete test
of notification detection, Options+ coexistence, reconnection or all firmware.

The **tact rebrand and Try Push feature have not been physically validated**.
Try Push uses Apple's UserNotifications framework to request permission and
schedule an actual local banner after two seconds, with a delegate allowing
foreground banner presentation. It never directly calls HapticEngine. Its
result compares the observer's last event timestamp with the test start; an
unrelated notification can also satisfy that comparison. A matching timestamp
does not verify physical vibration. Remote APNs/web-push delivery is not tested.

Notification detection still depends on Notification Center's AX window-created
events. Banner reuse, Focus, macOS changes and opening Notification Center can
change behavior. No synthetic haptic fallback masks an undetected banner.
No device configuration writes are used. The app does not fire a pulse or
request notification permission at launch; the latter is requested on Try Push.

## User acceptance procedure

1. Keep Logi Options+ running with normal mappings. Quit the old Haptic app and
   disable any other notification/click-haptics plugins to avoid duplicates.
2. Quit the old app and install tact, grant Input Monitoring and Accessibility to this app,
   then quit/reopen it. Connect one MX Master 4 directly over Bluetooth.
3. Press **Try haptics** once. Record whether vibration is felt and the exact
   status shown. A timeout means uncertain delivery; do not treat it as success.
4. Check existing Options+ buttons, wheel, gestures and Actions Ring. Confirm
   they retain their mappings and that only requested extra haptics occur.
5. Load the updated Chrome extension, enable web haptics, click/hover a link,
   test the app toggle, and repeat in Firefox. No runtime browser check has
   been done by the automated tests.
6. Enable Notifications, press **Try Push**, and allow notification permission.
   Verify the real banner and vibration, then test a notification from another app. Check one intended pattern,
   duplicates, Focus suppression and false positives from opening Notification
   Center. This observer is best effort, not a universal notification API.
7. Disconnect/reconnect Bluetooth, switch back from another Easy-Switch host,
   sleep/wake, and repeat Try haptics. A subsequent pattern creates a fresh HID
   session; errors stop the current pattern rather than retrying playback.
8. Check fast hover/click bursts and long patterns for actuator busy errors or
   uncomfortable timing. Patterns must not accumulate while one is running.
9. Confirm no feedback after quitting this app, while normal Options+ behavior
   remains. Record macOS, mouse firmware, transport and exact status for failures.

Bolt/USB transport, multiple simultaneous MX4s and MX3/3S are outside the
implemented support boundary. A user hardware report is needed before labeling
the full notification/browser feature set physically verified.
