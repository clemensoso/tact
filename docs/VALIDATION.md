# tact — validation and physical test limits

## Build and UI review

Local host: Apple Silicon, Xcode 27.2 (27B52), Swift 6.4.2; target macOS 14+.
Builds are ad-hoc signed. Intel cross-compilation is not execution on Intel
hardware. No notarization, Gatekeeper distribution test or macOS 14 runtime
certification is implied.

SwiftUI previews of the main screen, intro and setup screens are rendered for
visual inspection. They do not prove device connection or permission delivery.
The intro animates bar heights and wordmark opacity; Reduce Motion uses a short,
static intro. Booting does not itself send a mouse pulse.

## Automated coverage

- Protocol / HTTP / pattern tests validate framing, discovery, matching ACK and
  error traffic, BLE slot-zero normalization, malformed and unauthorized HTTP,
  waveform 2, exact pulse counts, timelines with simulated ACK latency, and
  aborting delayed patterns instead of collapsing their pulses.
- Live loopback HTTP tests exercise Chrome/Firefox origins and the app toggle
  with a fake haptic sink. They do not control a browser or mouse.
- Notification tests use a fake notification client for first-use authorization,
  denial, banner settings, duplicate tests, schedule failure, stale/missing and
  observed AX activity and actual delivery states. No real notification permission is requested.
- Onboarding tests cover first launch, completion, replay, granted-rights checks,
  sequential requests, simulated missing/allowed states and isolation of preview
  mode from the real permission client/completion flag.
- Browser syntax and both generated extension packages are checked. Platform
  manifests are separate; JavaScript/HTML/CSS have one shared source.

CI runs these suites and both build architectures on a hosted Intel macOS
runner. Local and CI results must be reported separately from physical tests.

## Physical evidence

The user felt KNOCK with mx4-haptic 0.1.2 / Python 3.13 and later confirmed that
the native Swift app worked after granting permissions. The user subsequently
reported that every pattern felt like a Triple Tap. The earlier implementation
used composite KNOCK (12) for every constituent pulse. That is the likely
explanation, not a verified recording of actuator behavior.

This revision switches to short SHARP_COLLISION (2), with explicit timelines.
**The new pulse feel, timing and complete banner-to-mouse path need a fresh
physical test.** Mocked ACKs, pattern counts and a successful build cannot prove
perceived vibration. The firmware/actuator can still impose its own durations,
strength or busy response. No configuration writes or automatic trigger retry
are used to mask failures.

## 1.4 banner diagnosis

The user confirmed that a real Try Push banner appears and the direct mouse
preview vibrates. This isolates the reported failure to the old AX-only banner
observer, rather than notification scheduling or the HID connection.

The new monitor samples Notification Center window metadata every ~350 ms and
uses AX creation only as an optional wakeup hint. Pure tests cover baseline
suppression, persistent windows, reused IDs after disappearance, another banner
arriving, wrong owners, hidden windows, full-panel exclusion and stacked events.
No content, images, database records or unified logs are used. Geometry limits
(180–620 points wide, 40–320 high) are heuristic and require live verification.

Notification tests now separately check delivered/pending/missing states,
foreground delegate installation and authorization/scheduling error domain/code.
An unrelated observer event cannot by itself prove delivery. Real permission
requests are triggered by the Allow button and are never reset by the app.
The prior inspector could not read macOS unified logs from this execution
environment; no log-based conclusion or hidden permission reset is claimed.

The new window detector is compiled and simulated; its actual reaction to the
user's banner and the complete vibration path still require physical acceptance.

## 1.5 access diagnosis and guided setup

The user reported that the diagnostics panel says **Mouse access: Needs access**.
That is evidence of missing macOS access in the running process, not proof that
Bluetooth is disconnected. This revision surfaces that state before device
selection and makes the exact app build available via Show in Finder.

The strict HID filter also required vendor page and report 0x11 on one element.
The pinned CommandBloom reference instead checks their presence independently.
That condition is now fixed and tested with separated descriptor facts. This
is a source-level correction, not a physical capture of this user's descriptor.
Attempts to inspect the live hardware registry in the execution environment
were unavailable; no real discovery success is claimed from those attempts.

Setup now requires a granted access check, a read-only haptics feature discovery,
a successful tap command and the user's physical confirmation. A simulated ACK
cannot mark setup physically confirmed. Permission revocation before completion
or on later startup reopens the access-repair step. Preview never touches OS
permissions, sends hardware signals or restarts the app.

The new setup and relaxed device matching need validation on the user's actual
mouse. The tests cover denied access vs absent device, split descriptor facts,
known product variants, unsupported transports, multiple physical mice, missing
registry IDs, no pulse during inspection, failed taps, user confirmation,
completion gating and permission repair. They do not prove physical detection.

## Acceptance checks

1. Quit the old app and launch `tact.app`. Check permissions for bundle
   identifier `com.clemensoso.tact`; restart if macOS requires it. Confirm the
   brief orange intro and the first-launch assistant. Use Show app and grant
   Input Monitoring before continuing. Check that missing access cannot be
   skipped, then verify the read-only connection check and confirm the felt tap.
2. Test each pattern with the play button: Single one, Double two, Triple three,
   Heartbeat two pairs. Compare with the visual pulse marks. Record firmware,
   exact app status, perceived count and any busy/timeout response.
3. Press Try Push. Check a real banner and the selected vibration. Repeat with
   another app's notification. Check Focus, disabled banners, duplicates and
   false positives from opening Notification Center.
4. Check normal Options+ mappings, gestures, wheel and Actions Ring remain usable.
5. Load the generated Chrome and Firefox companions. Test distinct hover/click
   settings, toggles, and the health indicator. Replace earlier companions.
6. Use ⋯ → Run setup again, Preview onboarding…, Replay intro. Verify preview
   mode does not request permissions or vibrate. Use Show missing permission
   and Request access to inspect both simulated states.
7. Launch `--onboarding-preview --skip-intro` alongside the normal app; confirm
   no extra live bridge/observer is started. Preview does not reset macOS TCC.
8. Check Reduce Motion, Bluetooth reconnect, Easy-Switch return and sleep/wake.
   Failed patterns must stop, and later requests must open a fresh session.

Bolt/USB, multiple simultaneous MX4s and MX3/3S remain unsupported. No system
permission resets are performed by the app. A reinstall is not a TCC reset.
