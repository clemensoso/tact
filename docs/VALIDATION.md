# Validation and hardware limits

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

- 26 hardware-free checks passed: long-report bytes; runtime feature index;
  KNOCK 12; matching ACK and error 0x06; BLE slot-0 replies; unrelated client,
  receiver slot and unsolicited event rejection; report-ID normalization;
  missing feature; no configuration/status dependency; no trigger retry;
  HTTP fragmentation, framing limits, origin/host checks and invalid patterns.
- JavaScript syntax checked for all three upstream extension source copies.
- 4 real TCP/HTTP loopback checks passed with a fake haptic sink: Chrome and
  Firefox extension origins accepted and delivered, web origin rejected, app
  toggle honored. These tests do not load a browser or touch a HID device.
- CI workflow runs these checks and both compile targets on future pushes.

Port 3000 was already occupied during local validation by a process named
`Haptic`, listening on all interfaces. It was not stopped or modified. The new
bridge was tested on an OS-assigned free port, while the production default
remains IPv4 loopback port 3000. Quit the old Haptic app before using this build.

## Physical evidence and limits

User-provided evidence: `mx4-haptic 0.1.2`, Python 3.13, repeatedly played KNOCK
and the user felt vibration. Its separate `haptics status` returned HID++ 0x06.
This review verified the exact release source/provenance, not a fresh capture
of those user-side transactions. No cause for the intermittent/read-specific
error is established.

**No physical test of this Swift implementation has been performed.** In
particular, native IOKit enumeration, matching responses on the user's actual
firmware, vibration strength, Options+ simultaneous operation, reconnection,
Notification Center events and extension-to-device end-to-end delivery remain
unverified. Compilation or a simulated ACK does not prove any of those work.
No device configuration writes or synthetic mouse/keyboard events were used
in validation. The app does not fire a test pulse at launch.

## User acceptance procedure

1. Keep Logi Options+ running with normal mappings. Quit the old Haptic app and
   disable any other notification/click-haptics plugins to avoid duplicates.
2. Install this build, grant Input Monitoring and Accessibility to this app,
   then quit/reopen it. Connect one MX Master 4 directly over Bluetooth.
3. Press **Test KNOCK** once. Record whether vibration is felt and the exact
   status shown. A timeout means uncertain delivery; do not treat it as success.
4. Check existing Options+ buttons, wheel, gestures and Actions Ring. Confirm
   they retain their mappings and that only requested extra haptics occur.
5. Load the updated Chrome extension, enable web haptics, click/hover a link,
   test the app toggle, and repeat in Firefox. No runtime browser check has
   been done by the automated tests.
6. Enable system notifications and produce a visible notification from another
   app (not just this app's own notifications). Check one intended pattern,
   duplicates, Focus suppression and false positives from opening Notification
   Center. This observer is best effort, not a universal notification API.
7. Disconnect/reconnect Bluetooth, switch back from another Easy-Switch host,
   sleep/wake, and repeat Test KNOCK. A subsequent pattern creates a fresh HID
   session; errors stop the current pattern rather than retrying playback.
8. Check fast hover/click bursts and long patterns for actuator busy errors or
   uncomfortable timing. Patterns must not accumulate while one is running.
9. Confirm no feedback after quitting this app, while normal Options+ behavior
   remains. Record macOS, mouse firmware, transport and exact status for failures.

Bolt/USB transport, multiple simultaneous MX4s and MX3/3S are outside the
implemented support boundary. A user hardware report is needed before labeling
this a physically verified release.
