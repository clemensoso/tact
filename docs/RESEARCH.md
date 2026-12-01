# Alternative apps and protocol review

Checked 2026-12-01 against public GitHub source/README and repository metadata.
This is a bounded search, not proof that no other app exists. None reviewed
combines a ready macOS GUI, direct HID++ playback, notification detection,
DOM-aware browser integration and an Options+-preserving scope.

| Project | Relevant capability | Gap for this request | License checked |
| --- | --- | --- | --- |
| [HapticMaster](https://github.com/weldonfisher/HapticMaster) | SwiftUI, Notification Center AX observer, Chrome/Firefox click and hover | Motor is actually triggered by AppleScript Hyper-U and a configured Options+ Smart Action | MIT |
| [mx4-haptic](https://github.com/paveleu/mx4-haptic) | Direct Bluetooth HID++, Python CLI/library; waveform capabilities, configuration, play | No finished notification/browser GUI | MIT |
| [mx-haptics](https://github.com/dwjordan/mx-haptics) | Swift/IOKit CLI, author reports physical BLE test | No notification/browser app; hardcoded bytes and conflicting waveform-name table | MIT |
| [NotificationHaptic](https://github.com/kimik-hyum/logi-notificationHapticPlugin) | macOS notifications through Logi Options+ plugin | SDK/Options+ path, no DOM browser integration | GitHub detects no SPDX license; not reused |
| [MacNotify](https://github.com/GUMBOKIM/Logitech-plugin-MacNotify) | Notifications with per-app patterns | Logitech Actions SDK plugin, no direct HID++ browser bridge | MIT |
| [Thrum Haptics](https://github.com/PAAAAAAAAK/thrum-haptics) | Installable universal clicks/scroll/gestures on Apple Silicon and Windows | Requires Options+ plugin service; no notification + DOM hover app matching this scope | MIT |
| [CommandBloom](https://github.com/bra1nDump/logi-mx-master-gorgeous-action-ring) | Native Swift/IOKit action ring, runtime feature discovery | Different app; its Sense Panel diversion conflicts with Options+ management | MIT |
| [Mouser](https://github.com/TomBadash/Mouser) | Ready cross-platform remapper; shipped MX4 haptics/action ring | README explicitly requires Options+ to be stopped; not the requested notification/browser companion | MIT |
| [JuhRadial MX](https://github.com/JuhLabs/juhradial-mx) | Broad HID++ mouse companion with haptics | Linux, not macOS | Not reused; license not audited |

HapticMaster forks were also checked through GitHub: the active-looking
michaeljstevens fork still uses AppleScript in HapticEngine. Other listed forks
were not established as equal native alternatives. No third-party binary was
installed as part of this review.

## Source evidence used for the implementation

- [mx4-haptic 0.1.2 source](https://github.com/paveleu/mx4-haptic/blob/e0b87e83a543ef3af946979d30c94394f6ba4cdb/src/mx4_haptic/haptics.py):
  ROOT function 0, parameters `19 B0 00`, returns runtime feature index;
  function 4 plays `[waveform, 0, 0]`; KNOCK is 12. BLE replies may address slot
  0 instead of FF. Error frames echo feature/function/software ID.
- [PyPI provenance](https://pypi.org/project/mx4-haptic/0.1.2/): release linked
  to the same publishing commit. User supplied physical confirmation: repeated
  KNOCK playback vibrates; separate `status` fails with 0x06. There is no trace
  establishing the cause of that status error. The fork does not claim to fix
  status or diagnose it; it avoids making configuration/status reads a playback
  prerequisite and still reports any discovery/play error.
- [CommandBloom protocol](https://github.com/bra1nDump/logi-mx-master-gorgeous-action-ring/blob/7ed7b0d8b0904904553c71e6578104ccf8fc3555/PROTOCOL.md)
  and native transport corroborate `0x19B0`, long reports and non-exclusive
  IOKit. Its button diversion implementation is deliberately not incorporated.
- [mx-haptics](https://github.com/dwjordan/mx-haptics/tree/6f655e4c158d0deb4968ea2bd9b02a923812927e)
  provides a Swift lifecycle reference. Its `0x0B4E` is not treated as a feature
  identifier: in the HID++ header `0B` is a runtime feature index and `4E`
  encodes function 4 / software ID E. Hardcoding both only works for matching
  firmware indexes. Its waveform labels differ from mx4-haptic, so they are
  not copied.
- [logiops issue 520](https://github.com/PixlOne/logiops/issues/520) and
  [Solaar issue 3191](https://github.com/pwr-Solaar/Solaar/issues/3191) supply
  community context, not independently guaranteed vendor specifications.
  No Solaar GPL implementation was copied.

The tact transport matches only the directly connected Bluetooth MX4,
resolves the feature index, sends padded 20-byte reports, matches replies by
address/function/client ID, ignores unrelated traffic and bounds timeouts.
A fresh session is opened per pattern, so a later event can recover after a
reconnect. Failed trigger commands are never automatically resent because
missing an ACK does not prove that the actuator failed to fire.

## License scope

HapticMaster and all three source references used in implementation carry MIT
licenses at the pinned revisions. Their full notices are retained in
`THIRD_PARTY_NOTICES.md` and shipped in the app bundle, alongside the upstream
LICENSE. No Logitech SDK or proprietary binary is bundled. This is a source
license/provenance check; it is not legal advice or a trademark clearance.

## Pattern revision

The later physical report that every pattern felt like Triple Tap motivated
replacing composite KNOCK 12 with SHARP_COLLISION 2. The pinned mx4-haptic
waveform enum supplies the ID; the user must verify its perceived single tap.
Pulse counts and deadlines are now defined in Sources/HapticPattern.swift and
used for both UI marks and playback. Unsupported novelty patterns were removed.
