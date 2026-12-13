# BOMB BUDDIES v0.3.0-dev — verification evidence

Updated 13 December 2026. Godot 4.3.stable, Linux desktop. **No phones tested. Release BLOCKED.** Phase 8 / WebRTC not started. Per-phase files/features/bugs/hardware are recorded in PHASE_REPORTS.md. Historical v0.2 evidence is unchanged.

| Verification | Observed result |
| --- | --- |
| v0.2 baseline rerun | 18 GUT tests / 187 assertions; 18 mode/arena simulations; 30 layouts; build/signature/resource smoke pass |
| v0.3 previous complete checks | 33 GUT tests / 319 assertions; 50 layouts; formatter/linter/palette pass |
| Final source checks | PASS 33 GUT / 319 assertions, 18 simulations, 50 layouts, formatter/linter/palette; native six-player summits ticks 1102/1109/1109 across three arenas |
| Six-process all-mode impairment | 130,907 packets, 6,318 deliberately dropped (4.83%); all six modes agree on winner |
| Final restored Chained Climb | PASS: six grounded players at 27.2000007629; host tick 1562; 10,101 packets / 498 drops |
| Broad platform progression experiment | FAIL: network timeout at tick 5400. Reverted; not included in final source |
| Four/five actual processes | PASS short 360-tick room-code matches: 1,103/59 and 1,391/72 packets/drops respectively |
| Reconnection / host loss | PASS reserved slot 1 restored; five guests return cleanly after host loss |
| Compatibility rendering | PASS six modes, replayed ragdoll transforms/frozen bodies, three trails and quality budgets; 50 layouts |
| Desktop Mobile/Vulkan rendering | TIMEOUT after 180 seconds. No Mobile GPU performance verified |
| Gameplay GIF | PASS 60 actual 640×360 frames, scripted bot scenario, 4 seconds at 15 fps; 2,520,189 bytes |
| Mixed v0.2 clients | PASS v0.3 host + five v0.2 clients, mode 0, 360 ticks, room code, 1,922 packets / 108 drops. This is short wire-compatibility coverage, not all-mode backward feature equivalence |
| Final dual APKs | PASS both exports, v2 signatures, packaged renderer settings, arm64/minSDK26/version3/permissions/bridge/provider and desktop exported-resource smoke. Mobile 26,940,619 bytes; Compatibility 26,940,563 bytes |
| GitHub publishing | Repository endpoint 404; creation form failed twice after approval. Push/Actions/prerelease/Pages NOT VERIFIED |
| Physical Android | ALL UNVERIFIED: installation, hotspot, six phones, native sharing/lifecycle, performance, thermal, battery, touch and visual feel |

## Network observations

Configured impairment: approximately 80 ms RTT, ±10 ms one-way jitter and 5% deliberate loss. These are desktop proxy settings, not measured phone radio performance. All-mode host results:

| Mode | Host finish tick | Winner | Packets | Dropped |
| --- | --- | --- | --- | --- |
| 0 | 5400 | 5 | 40005 | 1929 |
| 1 | 3000 | 0 | 23401 | 1134 |
| 2 | 1558 | 0 | 10026 | 487 |
| 3 | 1018 | 0 | 6778 | 325 |
| 4 | 5400 | 4 | 41748 | 2018 |
| 5 | 1299 | 0 | 8949 | 425 |

Modes 0 and 4 intentionally finish at their time limit. Chained Climb timeout is always a failure. The final climb rerun supersedes the earlier mode-2 row after the failed experiment was reverted.

Known desktop rendering warning: Mesa cannot change V-sync mode under the virtual display. It is retained in logs; no other warning is silently filtered by the render test. Native rope links intentionally do not collide with scenery; human playability needs phone testing. Replay reconstructs explosion particles from events, not exact per-particle recordings. GPU timing is unavailable and battery telemetry is whole-device.

Use PHONE_TEST_PROTOCOL.md for hardware measurements. Never relabel these desktop, simulated-network or APK-resource checks as Android execution.

Desktop headless simulation+codec benchmark: mean 0.1581 ms/tick, static memory 16.54 MiB. This excludes rendering and Android runtime costs.
