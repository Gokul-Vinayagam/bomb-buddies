# BOMB BUDDIES v0.2.0-dev — measured desktop results

Updated 10 December 2026. Godot 4.3.stable.official.77dcf97d8, Linux.
**Development build. No real-device data exists. All phone gates are unverified.**
Phase 8 / WebRTC was not started.

| Task | What changed | Tests and observed result | Needs a real phone |
| --- | --- | --- | --- |
| 1. Diagnostics | Lobby/HUD Export logs; discovery, IP, multicast, RTT/jitter/loss, FPS and error history; guarded Android helper; scoped sharing provider | Missing-method recovery, exported fields and bounded ring tests pass; Java compiles; APK provider registration validated | Share chooser and receiving app, permission/service failures, lifecycle, actual native behavior — unverified |
| 2. Hotspot discovery | Local-subnet scans, gateway fallback, legacy and extended IPv4 room codes | Real UDP probe/reply with broadcast off and no gateway passes; all six real ENet matches join by code with discovery absent | Vendor hotspot behavior and isolation — unverified |
| 3. Rendering | Mobile settings; shadow, resolution and particle budgets; Auto downgrade after continuous <55 FPS for 3 s | Threshold/reset/manual-override tests pass; all three budgets exercised in rendered desktop checks | Mobile/Vulkan, sustained FPS and thermal behavior — unverified |
| 4a. Explosion timing | 200 ms host deadlines; clock initialization/preservation; ordered queue, deduplication and lateness logs | Deadline, ordering, duplicate and late-arrival tests pass; impaired matches finish | Cross-phone visual skew — unverified; late packets cannot be made exactly synchronous |
| 4b. Touch settings | Persisted individual action-grid reordering plus side swap | Action identity test and 30 layout combinations pass | Touch ergonomics, lifecycle and notches — unverified; free-position dragging remains absent |
| 4c. Rope | Native rigid links and pin joints feed bounded solver impulses to authority | Native force-transfer/finite-position test, rendered rope and six-client climb match pass | Human climb balance and physics cost — unverified; network climb reached timeout |
| 4d. Explosion feel | Jointed presentation ragdolls, hit-stop/shake, final-elimination slow motion, cleanup before podium | Rendered ragdoll body/cleanup and six-mode checks pass | Subjective feel, comfort and cost — unverified |
| 4e. Polish | AnimationTree blends, distinct hats/faces, validated appearance sync; timing/sequence/pump repairs | Repair-edge/timing tests, appearance bounds and rendered modes pass | Human balance and UX — unverified; full trails/unlock catalog and dedicated wiring/fuse-sorting screens remain incomplete |
| 5. Publishing | Workflow adds room-code impairment, checked shell pipelines, package validation; provider manifest conflict fixed locally | Local signed APK and packaged-resource smoke pass. Public repo creation awaits action-time approval; remote Actions/release/Pages unverified | Installation of the eventual remote APK — unverified |
| 6. Acceptance | Explicit per-item implementation/test/hardware statuses | Evidence copied from completed logs; no phone gate marked passed | User measurements required |

## Completed checks

- Formatter, linter, palette and specified text-contrast checks pass (minimum tested pair 8.63:1).
- Profile/save/theme, codec/baseline/rejection/interpolation and 1,270 legacy code round trips pass.
- GUT: **18 tests, 187 assertions**, all pass.
- All 18 pure mode/arena simulations terminate. These do not advance the native rope solver.
- **30** screen/aspect-ratio layouts pass leaf bounds and sibling overlap checks.
- Rendered tests exercise six modes, animation, rope, ragdoll restoration and three quality budgets.
- Reconnect restores the reserved slot; host loss returns all five clients cleanly.
- Exported APK resources boot and finish a round using desktop Godot.

Rendering uses Compatibility with Mesa llvmpipe. The known unsupported V-sync-setting
warning remains. There are no observed script/render errors in that run. This is not
Android Mobile/Vulkan validation, exhaustive text-layout validation or a subjective playtest.

## Actual six-process ENet tests

One host and five clients per mode. Broadcast/discovery is absent; clients decode
room codes to join. Proxies configure 80 ms RTT, ±10 ms one-way jitter and 5% loss.
Those settings are not measured phone latency.

| Mode | Host terminal tick | Client snapshot counts | Unique slots and agreed winner |
| --- | ---: | ---: | --- |
| Bomb Arena | 5400 | 2541–2574 | pass |
| Hot Bomb | 3000 | 1373–1425 | pass |
| Chained Climb | 5400 | 2514–2567 | pass |
| Water Rush | 901 | 418–432 | pass |
| Sneaky Saboteur | 5400 | 2526–2575 | pass |
| Team Capture | 5400 | 2480–2557 | pass |

**194,764** UDP packets processed; **9,396** deliberately dropped
(**4.82%**). The harness checks process exits, errors/warnings,
six unique slots, snapshot delivery and winner agreement. It does not measure
cross-device visual skew or prove zero state divergence.

## APK and performance

- Package `org.bombbuddies.party`, version `0.2.0-dev`, version code 2.
- arm64-v8a; minimum SDK 26 / Android 8; target SDK 34.
- **26,901,748 bytes**; Android v2 signature verified locally.
- Five network permissions, BuddyLan bridge and separate diagnostics provider present.
- Test scripts and GUT excluded. Android installation and sharing are **unverified**.
- SHA-256: `5aaf62e7527c3badd4b1880e9146a11a1a2235246ccaab8a87f5c57b3badda60`
- Desktop headless simulation/codec benchmark: **0.1461 ms/tick** and
  **16.48 MiB** Godot static allocations. This excludes native rope performance,
  rendering, total RSS, Android overhead and thermal effects; it is not a phone FPS result.

See `ACCEPTANCE.md` for remaining implementation gaps and every unverified hardware gate.
Machine logs for this version are under `tests/results/v0.2/`; v0.1 evidence is historical.
