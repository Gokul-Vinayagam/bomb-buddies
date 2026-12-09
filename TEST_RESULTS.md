# BOMB BUDDIES — verification and delivery

Verified 9 December 2026 with Godot 4.3.stable.official.77dcf97d8 on Linux.
**Development build. The complete shipping acceptance list has not passed.**

## Android artifact

- File: `BombBuddies.apk`
- Size: **26,869,702 bytes** (26.87 MB); under 80 MB.
- Package: `org.bombbuddies.party`; version `0.1.0-dev`.
- Architecture: arm64-v8a. Minimum SDK: 26 (Android 8); target SDK: 34.
- Signed debug build; Android APK Signature Scheme v2 verification passed.
- INTERNET, ACCESS_WIFI_STATE, ACCESS_NETWORK_STATE,
  CHANGE_WIFI_MULTICAST_STATE and NEARBY_WIFI_DEVICES present.
- Android LAN bridge class and v2 manifest registration present.
- Test code and GUT framework excluded from the APK.
- Exported resources passed a desktop headless boot and simulated round.
  **This is not evidence of Android installation or Java/plugin runtime behavior.**

SHA-256:

```text
822e810b6e403cc48eff82ebb4474475c4f9d91cba5422a292d4d14ac4ab33ff
```

## Automated checks

| Check | Observed result |
| --- | --- |
| gdtoolkit formatter and linter | Pass, authored GDScript |
| Centralized gameplay color literals | Pass |
| Tested UI text color pairs | 8.63:1 minimum; all above 4.5:1 |
| Guest profile, encrypted save, theme | Pass |
| Codec, quantization, delta baselines, truncated-packet rejection | Pass |
| 1,270 supported LAN-code round trips | Pass |
| GUT unit suite | 8 tests, 20 assertions, all pass |
| Six modes × three arenas | 18 bot simulations terminate within their time limits |
| Rendered UI checks | 20 screen/aspect-ratio combinations pass leaf bounds and sibling overlap |
| Rendered gameplay | Actual arena and explosion captured, no script/render errors |
| Reconnect | Same installation recovered its reserved slot and finished the match |
| Host loss | All five clients returned cleanly to the lobby |
| Packaged resource smoke | Pass |

The rendered checks use the desktop Compatibility renderer and Mesa software
rendering. The driver reports an unsupported V-sync-setting warning. The project's
Android setting remains Mobile; its Vulkan rendering path is not certified here.
Headless check and network logs contain no errors or warnings.

## Actual ENet process tests

Each mode runs one Godot host and five Godot clients. Independent bidirectional
UDP proxies add **80 ms configured round-trip delay**, ±10 ms one-way jitter and
5% packet loss. These are impairment settings, not measured phone-hotspot RTT.

| Mode | Simulated round duration, seconds | Snapshots received per client | Agreed result |
| --- | ---: | ---: | --- |
| Bomb Arena | 90.0 | 2531–2574 | Pass |
| Hot Bomb | 50.0 | 1404–1429 | Pass |
| Chained Climb | 90.0 | 2539–2572 | Pass |
| Water Rush | 14.6 | 408–421 | Pass |
| Sneaky Saboteur | 60.6 | 1669–1734 | Pass |
| Team Capture | 36.5 | 1010–1053 | Pass |

The proxies processed 153,567 UDP packets and deliberately dropped
7,441 (4.85%). Assertions cover successful process exits,
absence of errors/warnings, six distinct slots, sufficient delivered snapshots,
and matching winners. They do not establish zero positional divergence or a
subjective claim of lag-free phone controls.

## Performance boundary

The recorded desktop headless benchmark averaged approximately **0.18 ms per
simulation/serialization tick** and about **16.4 MiB of Godot-tracked static
allocations**. It excludes GPU rendering, total process RSS, Android overhead,
thermal throttling and real phone input. It is not evidence of 60 FPS on a
Snapdragon 680 device.

## Remaining release gates

- Physical Android installation, six-phone hotspot discovery and offline matches.
- Measured hotspot RTT, mobile rendering, touch feel, thermal performance and 60 FPS.
- Remote GitHub Actions execution, release publication and Pages deployment.
- WebRTC online transport, signaling, STUN/TURN configuration and internet room codes.
- Full requested animation/cosmetics/minigame polish, physics-joint rope/ragdolls,
  exact explosion timestamp scheduling and arbitrary touch-button repositioning.

`ACCEPTANCE.md` in the source bundle itemizes these differences. Phase 8 remains
gated on local-phone acceptance. No unfinished online stub is exposed as a feature.

The bundle includes the Godot project, original procedural game code, GUT tests,
real UDP impairment harness, reconnect tests, Android build script and bridge,
export preset, CI/release/Pages workflow, README, landing page, screenshots,
verification logs and local Git history bundle. Build caches and private signing
keys are excluded.
