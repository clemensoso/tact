# Changelog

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
