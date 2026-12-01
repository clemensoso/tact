# Haptic Master — native MX Master 4 fork

macOS notification and browser haptics, now using Swift + IOKit HID++ instead
of the upstream Hyper-U / Logi Options+ Smart Action shortcut.

**Status: builds and hardware-free tests pass; this native implementation has
not yet been physically validated.** The user has already felt KNOCK with
`mx4-haptic 0.1.2` on Python 3.13. That validates the reference path on their
mouse, not this Swift transport.

## Requirements and installation

- macOS 14+, MX Master 4 connected directly over Bluetooth (VID `046D`, PID
  `B042`). Bolt receiver and USB transports are not implemented. MX Master
  3/3S do not have this actuator and are not supported.
- Build with Xcode / Command Line Tools: `./scripts/build.sh`.
- Quit any older Haptic Master instance first: only one bridge can use port 3000.
- Move `build/Haptic Master.app` to Applications, then launch it. This is a
  local ad-hoc signed build, not a Developer ID signed/notarized release.
- In System Settings → Privacy & Security, enable **Input Monitoring** for
  Haptic Master for raw HID access. Enable **Accessibility** for notification
  detection. Quit/reopen the app after granting permissions. Rebuilds can
  invalidate an ad-hoc build's saved permissions.
- Press **Test KNOCK** in the app. A successful response means a matching
  device ACK, not proof that the vibration was felt. Haptic intensity/enabled
  state remain controlled by the existing mouse settings / Options+.

No Python, hidapi, Smart Action or keyboard shortcut is required at runtime.
Logi Options+ may remain running. This app opens the HID interface without
exclusive ownership and never writes intensity, button mappings, diversion,
or wheel settings. Actual simultaneous behavior still needs hardware testing;
a small software-ID field is not a guaranteed process-ownership mechanism.

## Browser setup

- Chrome / Edge / Brave: enable Developer Mode at `chrome://extensions`,
  choose **Load unpacked**, select this checkout's `extension/` folder.
- Firefox: `about:debugging` → This Firefox → Load Temporary Add-on → select
  `extension_firefox/manifest.json`. Temporary loading expires at restart;
  a signed Firefox add-on has not been produced.
- Use the extension popup to enable clicks/hover and choose a pattern. Enable
  Web Browser in the app. Extensions request access to web pages to detect
  these interactions; URLs/content are not sent to the app.

The bridge binds IPv4 `127.0.0.1:3000` only. The supplied extensions use that
address. It accepts a bounded JSON POST to `/haptic`, validates Host, rejects
ordinary web origins and unknown patterns, and expires idle connections.
It is not a paired/authenticated API: other local processes can call it.
`202 Accepted` means a valid bridge request; busy/cooldown signals may be
coalesced and it does not mean hardware playback succeeded. The app displays
hardware errors separately. Disable other haptic plugins to avoid duplicate
feedback while testing, while keeping Options+ itself available.

## Notifications and patterns

Notification detection observes Notification Center's Accessibility window
creation events, as upstream does. It retries permission/Notification Center
restarts and debounces events. It is **not** an Apple-supported API for reading
all apps' notifications: OS versions, Focus mode, banner settings and opening
Notification Center can affect delivery or cause false positives.

Every pulse uses the firmware waveform **KNOCK (12)**. Upstream named patterns
are sequences of KNOCK, not claims about other firmware waveform names. Events
arriving during a pattern are dropped; no unbounded vibration backlog is kept.
Rapid sequences are best effort and stop on the first HID++ error, including
an actuator-busy response. Exact timing/feel needs physical validation.

## Development and verification

```sh
./scripts/test.sh          # protocol, simulated transport and HTTP parser; JS syntax
./scripts/test-bridge.sh   # live loopback HTTP, fake actuator; no mouse access
./scripts/build.sh         # host architecture
ARCH=x86_64 ./scripts/build.sh  # Intel cross-build (same output path)
```

The build script stops on compilation/signing failure and verifies its ad-hoc
signature. It does not install, launch, or modify system settings. The legacy
`HapticMaster/build_with_icon.sh` delegates to this build script.

- [Alternative apps and protocol review](docs/RESEARCH.md)
- [Validation results and physical acceptance checklist](docs/VALIDATION.md)
- [Pinned references and MIT notices](THIRD_PARTY_NOTICES.md)

Original app and browser extensions: Copyright (c) 2026 Chamuka Dilshan, MIT.
Source references and their notices are retained; see [LICENSE](LICENSE).
