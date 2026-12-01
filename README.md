<p align="center"><img src="docs/assets/hero.svg" alt="tact — Feel what matters." width="100%"></p>

# tact

Small signals. A little closer. Native notification and browser haptics for
**MX Master 4 on macOS**.

<p align="center"><img src="docs/assets/app.png" alt="The tact app: a minimal dark interface with vivid orange, distinct tap patterns and Try Push" width="480"></p>

## Start here

Requires macOS 14+, an MX Master 4 connected **directly over Bluetooth**, and
Xcode / Apple's Command Line Tools. Bolt/USB and MX Master 3/3S are not supported.

```sh
git clone https://github.com/clemensoso/tact.git
cd tact
./scripts/build.sh
open "build/tact.app"
```

Already have a checkout? Run these commands from inside its folder:

```sh
git remote set-url origin https://github.com/clemensoso/tact.git
git pull --ff-only
./scripts/build.sh
open "build/tact.app"
```

Quit the previous app before launching. Only one live browser bridge can use
port 3000. You can move `build/tact.app` into Applications. This is an ad-hoc
signed local build, not a notarized distribution.

## First launch

A brief, silent pulse of the tact wordmark leads into setup. The animation
respects macOS Reduce Motion.

<p align="center"><img src="docs/assets/intro.gif" alt="The tact wordmark and bars pulsing during startup" width="240"></p>

The setup assistant requests permissions one at
a time and shows their actual status:

1. **Notifications** — to send tact's own Try Push banner.
2. **Input Monitoring** — to communicate with your mouse over HID.
3. **Accessibility** — to observe Notification Center banner windows.
4. **Test mouse** — check that one short tap is felt.

The app's identifier is now `com.clemensoso.tact`. macOS treats it as a new app
for permissions, so grant tact access even if you granted the old build access.
Some permission changes require quitting and reopening tact. If no prompt
appears, add `tact.app` with **+** in System Settings → Privacy & Security;
notification delivery is configured in System Settings → Notifications.
Setup can be deferred and reopened at any time.

### Replay setup without reinstalling

Open the **⋯** menu:

- **Run setup again** checks real rights and requests missing ones. Already
  granted rights stay granted; macOS decides whether to display a system dialog.
- **Preview onboarding…** lets you walk through every screen and switch between
  missing/allowed states without requesting or resetting OS permissions. The
  mouse-test button is also simulated. This needs no admin rights.
- **Replay intro** replays the animated wordmark.

You can also launch a separate preview from Terminal:

```sh
open -n "build/tact.app" --args --onboarding-preview --skip-intro
```

This separate preview does not start the browser server or notification
observer. Ordinary setup can be forced at launch with `--onboarding`.
Reinstalling is unnecessary and does not reliably reset macOS privacy decisions.
Preview mode simulates tact's screens; it cannot fake Apple's actual permission
sheets. To inspect those, use a fresh macOS user account or explicitly reset
permissions for tact in macOS, then repeat real setup.

## Patterns that match their timelines

All displayed marks and playback schedules use the same Swift pattern catalog:

| Pattern | Short pulses | Pulse starts |
| --- | --- | --- |
| Single | 1 | 0 ms |
| Double | 2 | 0, 240 ms |
| Triple | 3 | 0, 240, 480 ms |
| Heartbeat | 4, in two pairs | 0, 140, 620, 760 ms |

Each pulse uses **SHARP_COLLISION (waveform 2)**, the short collision effect
identified in the open-source MX4 references. The earlier KNOCK-based
implementation used a composite firmware effect; it could sound/feel like
multiple taps even for Single. The old Pulse and rapid-fire novelty patterns
have been removed. Unsupported old browser selections normalize to Single.

Pulse timing uses monotonic deadlines, so HID reply latency is not added to
every gap. If a reply is too late, the pattern stops with an error instead of
compressing remaining taps into a burst. Incoming patterns during playback are
dropped. The new physical feel still needs verification on your mouse/firmware.

## Try Push

Enable Notifications, choose a pattern and press **Try Push**. tact schedules a
real local macOS banner about two seconds later, including in the foreground.
It does not directly fire the motor. The normal Accessibility observer must
notice the banner before haptics play.

The test reports whether any Notification Center activity appeared during its
window. That is not proof of vibration or perfect attribution: another banner
can satisfy the check. Focus, disabled banners, macOS changes and reused banner
windows can suppress detection. Opening Notification Center can cause false
positives. Remote APNs/web-push delivery is not tested by this local test.

## Browser

The build prepares both companions from one shared source:

- **Chrome / Edge / Brave:** `chrome://extensions` → Developer Mode → Load
  unpacked → select `build/extensions/chrome/`.
- **Firefox:** `about:debugging` → This Firefox → Load Temporary Add-on → select
  `build/extensions/firefox/manifest.json`. Temporary loading expires at restart.

Replace/reload earlier companions after updating. Configure click/hover patterns
in the popup. There is no signed Firefox add-on. ZIP packages are generated at
`build/tact-chrome.zip` and `build/tact-firefox.zip`.

The companion sends only pattern names to IPv4 loopback `127.0.0.1:3000`; page
content/URLs are not sent. The bounded bridge validates requests and rejects
ordinary web origins. It is not a paired API; other local processes can call it.

## Options+ and privacy

tact opens HID non-exclusively and writes only waveform playback commands. It
does not change intensity, button mappings, wheel settings or Sense Panel
reporting. Options+ can stay running, but simultaneous operation and every
firmware combination are not guaranteed. No typing or notification contents are
recorded. No account, telemetry, Python or Logitech Smart Action is needed.

[What changed in 1.3.0](docs/CHANGELOG.md)

## Development

```sh
./scripts/test.sh
./scripts/test-bridge.sh
./scripts/test-push.sh
./scripts/test-setup.sh
./scripts/build.sh
ARCH=x86_64 ./scripts/build.sh
```

- `Sources/` — SwiftUI app, onboarding, notifications, HID++ and browser bridge.
- `Browser/Shared/` — one implementation for both browser companions.
- `Browser/Chrome/`, `Browser/Firefox/` — platform manifests only.
- `Brand/` — tact artwork; `scripts/` — builds and checks; `Tests/` — simulated tests.

See [validation and physical test limits](docs/VALIDATION.md) and
[protocol research](docs/RESEARCH.md). Report problems in
[Issues](https://github.com/clemensoso/tact/issues) with your macOS version,
mouse transport and exact status.

## Acknowledgments

tact builds on [HapticMaster](https://github.com/weldonfisher/HapticMaster) by
Chamuka Dilshan. Native protocol work is informed by
[mx4-haptic](https://github.com/paveleu/mx4-haptic),
[mx-haptics](https://github.com/dwjordan/mx-haptics) and
[CommandBloom](https://github.com/bra1nDump/logi-mx-master-gorgeous-action-ring).
Source history and required notices remain intact.

[MIT](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)

tact is an independent community project, not affiliated with Logitech.
