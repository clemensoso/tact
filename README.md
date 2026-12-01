<p align="center"><img src="docs/assets/hero.svg" alt="tact — Feel what matters." width="100%"></p>

# tact

**Small signals. A little closer.**

A native macOS companion that brings notifications, clicks and links to your
MX Master 4. Quiet haptic cues, an interface that stays out of the way, and a
real notification test you can try in one click.

<p align="center"><img src="docs/assets/app.png" alt="The tact app: dark charcoal interface, orange wave mark, notification patterns and Try Push" width="560"></p>

## What you can feel

- **Notifications.** Choose a pattern for visible macOS notification banners.
- **Try Push.** Send a real local macOS notification and check the complete
  banner-to-haptics path. No server, account or remote push service required.
- **Browser texture.** Add a tap to clicks and hovering over links/buttons,
  with separate patterns in the browser companion.
- **Try haptics.** Test the mouse connection directly before testing notifications.

Logi Options+ can stay open. tact uses direct, non-exclusive Bluetooth HID++
communication and leaves your button mappings, wheel settings and haptic
intensity alone. No Smart Action, keyboard shortcut, Python or Logitech plugin
is needed for tact's haptic playback.

## Get started

Requires **macOS 14+**, an **MX Master 4 connected directly over Bluetooth**,
and Xcode or Apple's Command Line Tools to build. Bolt/USB and MX Master 3/3S
are not supported.

```sh
git clone https://github.com/clemensoso/HapticMaster.git
cd HapticMaster
./scripts/build.sh
open "build/tact.app"
```

Already have the checkout? Quit the previous app, then run:

```sh
cd ~/HapticMaster
git pull --ff-only
./scripts/build.sh
open "build/tact.app"
```

Only one copy of tact / the previous Haptic Master app should be running:
the browser bridge uses port 3000. You can move `build/tact.app` into
Applications for everyday use. Builds are ad-hoc signed, not notarized.

### Give tact access

In **System Settings → Privacy & Security**, add `tact.app` using **+** and enable:

| Permission | What it enables |
| --- | --- |
| Input Monitoring | Communicating with the mouse over HID |
| Accessibility | Observing Notification Center banner windows |

You can also request these permissions under **Connection & permissions** in
the app. Quit/reopen tact after granting access. The bundle identifier is kept
from the earlier native version to preserve continuity; ad-hoc signing changes
can still require removing and re-adding the app after a rebuild.

### Try your first notification

1. Press **Try haptics**. You should feel one tap.
2. Turn on **Notifications**, select a pattern, then press **Try Push**.
3. Allow macOS notification permission when prompted. The test schedules a banner
   for about two seconds later, including when tact is in the foreground.
4. Check for the banner and the vibration. tact waits for Notification Center
   activity and reports whether it observed any during the test.

Try Push does **not** call the haptic engine itself. A scheduled notification
is not counted as a successful haptic test. Activity from another notification
can also fall within the test window; the final physical check is whether you
felt the intended pattern. Focus mode and disabled banners can suppress it.
Permission for tact's own notifications is only needed for Try Push; third-party
notification detection uses Accessibility.

## Browser companion

**Chrome / Edge / Brave:** open `chrome://extensions`, enable Developer Mode,
choose **Load unpacked**, and select `extension/` from this checkout.

**Firefox:** open `about:debugging` → This Firefox → Load Temporary Add-on →
select `extension_firefox/manifest.json`. Temporary loading expires at restart;
no signed Firefox add-on is provided.

Enable Browser in tact, then choose click and hover patterns in the extension.
The popup checks the local bridge without triggering a vibration. If you used
an earlier extension, reload it after updating the checkout. Firefox now uses
a new tact add-on identity: remove the previous temporary add-on and load the
updated manifest again.

The companion observes interactions on web pages. It sends a pattern name to
`127.0.0.1:3000`; URLs and page content are not sent to tact. The bridge listens
on IPv4 loopback only, validates requests and ordinary web origins, and bounds
incoming work. It is not a paired/authenticated API: other local processes can
call it. The app drops new haptic patterns while one is already playing.

## Current status

The user has confirmed that the native Swift build now works with their mouse
after granting permissions. This is one user report, not a full hardware or
firmware compatibility matrix. Notification/browser end-to-end behavior,
Options+ coexistence, and reconnection scenarios still need wider physical
validation. See [validation and test limits](docs/VALIDATION.md).

Notification detection observes Notification Center Accessibility window events;
it is not a universal macOS notification subscription API. Some banners may be
missed, and opening Notification Center can cause false positives. Patterns
are sequences of KNOCK (firmware waveform 12), with best-effort timing.

## Build and contribute

```sh
./scripts/test.sh          # protocol / parser checks and extension JavaScript
./scripts/test-bridge.sh   # real local HTTP with a fake haptic sink
./scripts/test-push.sh     # notification permission and test-result flow, simulated
./scripts/build.sh         # app for the current Mac architecture
ARCH=x86_64 ./scripts/build.sh  # Intel cross-build; same output path
```

Built with SwiftUI, IOKit and UserNotifications. No third-party runtime packages.
The source directory retains its historical `HapticMaster/` name; the product,
app bundle and browser companion are **tact**.

Report problems or propose changes in [Issues](https://github.com/clemensoso/HapticMaster/issues).
Include your macOS version, mouse transport and the relevant connection status.

## Open-source acknowledgments

tact builds on [HapticMaster](https://github.com/weldonfisher/HapticMaster)
by Chamuka Dilshan, with native HID++ work informed by
[mx4-haptic](https://github.com/paveleu/mx4-haptic),
[mx-haptics](https://github.com/dwjordan/mx-haptics) and
[CommandBloom](https://github.com/bra1nDump/logi-mx-master-gorgeous-action-ring).
Source history and required copyright notices are retained.

[MIT license](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md) ·
[Protocol research](docs/RESEARCH.md) · [Validation](docs/VALIDATION.md)

tact is an independent community project, not affiliated with Logitech.
