# Changelog

## 1.5.0

- Rebuilt setup with 43-point headings, readable copy, large primary/secondary
  buttons and a simple app-file row. Mouse access is now the first required step.
- Added read-only HID++ probing before the tap test and explicit confirmation of
  perceived vibration. Missing access, missing device, unsupported transport and
  handshake failure are separate states. Incomplete setup is not saved as done.
- Added Show app, Open Input Monitoring, Check access and Restart tact actions.
  Revoked access reopens setup on startup and prevents final completion.
- Corrected device filtering: vendor-page and report-ID presence are independent
  descriptor facts, as in the pinned native reference, rather than a requirement
  on one element. Exact known PID or an MX4 product name identifies the model;
  ROOT feature discovery still verifies haptics before the test pulse.
- Multiple collections merge only with a shared non-zero location identifier;
  different/unknown physical mice are not guessed. Device access stays
  non-exclusive and normal discovery sends no waveform or configuration write.
- Added selection and setup tests for access denial, descriptor variants, blocked
  advancement, failed taps, ACK-versus-feeling confirmation and revocation.


## 1.4.0

- Reduced the main window to a softer five-bar mark, one small control group and
  a full-width Try Push action. Shared organic vector geometry drives icon,
  browser artwork and the breathing intro.
- Added visible-window banner detection alongside the optional AX hint. Reused
  window IDs are detected when they disappear and return; steady windows do not
  retrigger. This addresses the confirmed case where banners and direct mouse
  previews worked but the original AX-only detector did not.
- Try Push now distinguishes actual macOS delivery from pending/missing requests
  and banner detection. It reattaches the foreground delegate on every test and
  never synthesizes a successful haptic result.
- Permission request errors are surfaced, with Settings shortcuts and a compact
  diagnostics panel. Setup asks from an explicit Allow action, supports Back and
  respects saved macOS decisions. The bundle identifier stays unchanged.
- Added tests for reused/steady/hidden windows, full-panel exclusion, delivery
  states, error codes, saved denials and setup errors.


## 1.3.0

- Reduced main window to notifications, browser and a mouse test; stronger orange.
- Added a short animated startup wordmark and bars, respecting Reduce Motion.
- Added first-launch setup, real permission replay, simulated onboarding preview,
  intro replay, and isolated `--onboarding-preview --skip-intro` launches.
- Changed pattern primitives from composite KNOCK 12 to short collision 2.
  Single/Double/Triple now schedule 1/2/3 pulses; Heartbeat schedules two pairs.
  UI timelines and playback use one catalog. ACK latency no longer accumulates
  between pulses; late patterns abort instead of collapsing into a burst.
- Renamed repository and source layout to tact; new bundle ID `com.clemensoso.tact`.
  macOS permissions need to be granted to the new identity.
- Replaced three extension copies with one shared implementation and generated
  Chrome/Firefox packages. Removed channel routing, obsolete novelty patterns,
  checked-in ZIPs, the legacy icon build entry point and tracked Finder metadata.
- Reviewed all active Swift source, browser code, build/test scripts and workflow.
  Corrected HID buffer ownership on initialization failure, preserved non-exclusive
  device access, kept bridge limits and disabled hidden fallback/retry behavior.
- Added pattern latency/count tests, onboarding state tests and browser interaction
  checks. Renaming a checkout now invalidates its absolute-path Swift module cache
  safely on the next build.

Physical acceptance is still required for the new pulse primitive and complete
notification flow. Existing MIT copyrights, acknowledgments and source history
remain intact.
