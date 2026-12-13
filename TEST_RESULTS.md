# BOMB BUDDIES v0.4.0-dev — measured evidence

Updated 13 December 2026. Godot 4.3.stable, Linux desktop. **No phones tested.**
Release BLOCKED. Source implementation commit: 7a19a89. Evidence is under
`tests/results/v0.4/`; v0.2/v0.3 results remain historical and unchanged.

| Check | Observed result |
| --- | --- |
| Formatter, linter, palette, profile and codec | PASS; includes 1,270 legacy room-code round trips |
| GUT | PASS 37 tests / 334 assertions |
| Pure simulation | PASS 18 mode/arena combinations; not native physics or hardware |
| Layout | PASS 55 layouts: five aspects × eleven screens, including online setup |
| Native Chained Climb | PASS six-player summit on all three arenas, ticks 1102/1109/1109, min height 27.2, max rope span 4.0 |
| Rendered Compatibility | PASS six modes, replay poses, three trails and quality budgets; known unsupported V-sync warning retained |
| Signaling protocol | PASS two async tests covering malformed input, missing rooms, capacity, sender/role routing, late ICE, reconnect and host loss |
| Real native WebRTC | FAIL: ICE cannot enumerate interfaces (`getifaddrs`, errno 1); no data-channel/internet/TURN success claimed |
| LAN regression | PASS six modes across two fresh runs; 157,301 packets / 7,608 deliberate drops (4.84%). Reserved slot 5 recovered; all five guests returned cleanly after host loss |
| Climb regression | Earlier impaired timeout retained as failure evidence; lower-platform recovery fix passes at tick 1449 with six players grounded at 27.2 |
| Native installer regression | PASS unchanged library preserves inode/mtime; changed files replaced atomically |
| Android exports | PASS Mobile + Compatibility, version 0.4.0-dev/code4, arm64, minSDK26, native WebRTC, provider/permissions, v2 signatures |
| APK resources | PASS packaged renderer assertions and exported-resource desktop smoke with explicit Linux native library; NOT Android binary execution |
| GitHub | Public repository exists; code push/Actions/artifacts/prerelease/Pages NOT VERIFIED |
| Physical phones | ALL UNVERIFIED |

APK sizes: Mobile 28,352,567 bytes; Compatibility 28,352,435 bytes.
Hashes are recorded with the final APK evidence.

The first LAN attempt exited -11 after completing its match while native files
were being re-extracted concurrently. Installer overwrite behavior was corrected;
fresh runs have clean exits. A later climb timeout exposed missing recovery when
a player lands on a platform too far below the next target; regression test and
checkpoint recovery added. These failures are retained, not hidden.

Configured LAN impairment is approximately 80 ms RTT, ±10 ms one-way jitter and
5% deliberate packet drops. Those are proxy settings, not measured phone metrics.
Online protocol tests do not prove gameplay connectivity; actual six-process
WebRTC is kept as a failing gate until tested in a permitted environment.

LAN winner agreement and clean process exits passed for all six modes. Modes 0/1 precede the mode-2-only recovery fix; modes 2–5 were tested after it. Team Capture may legitimately draw at its time limit; Chained Climb timeout remains a failure.
