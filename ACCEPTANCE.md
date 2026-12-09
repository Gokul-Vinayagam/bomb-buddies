# Release status: development build, not approved for shipping

The full original acceptance list has **not** passed. Automated desktop results
must not be interpreted as Android hardware certification.

| Requested acceptance gate | Status |
| --- | --- |
| APK builds in CI and installs on Android 8+ | Signed arm64 debug APK exported locally and signature verified, 26.9 MB. Workflow supplied. No remote CI or Android installation evidence. |
| Six phones on a hotspot, no internet, discovery and a full match | Not tested on physical phones. Six local ENet processes are tested separately. |
| Hotspot RTT below 60 ms and instant-feeling controls | No physical-network measurement or subjective phone test. Impairment tests exercise 80 ms RTT and 5% loss. |
| Six modes and three arenas end to end, bots fill empty slots | All 18 bot simulations terminate; actual six-process matches are tested. Gameplay balance is not certified. |
| Guest account, automatic progress/save | Guest creation, encrypted save and theme tests pass; device reinstall/key behavior is untested. |
| Central palette, lint, layouts | Formatter, linter, palette and contrast checks pass. Twenty screen/resolution combinations pass bounds and sibling-overlap checks. |
| Zero errors/warnings in a full six-player playthrough | Headless six-process logs are checked. Rendered desktop tests have a software-driver V-sync warning. Android logs are not available. |
| 60 FPS on mid-range Android | Not measured. Headless desktop CPU benchmarks exclude rendering and are not evidence for this gate. |
| README and landing page | Included; public publication is unverified. |

## Material implementation differences

- Chained Climb uses an authoritative spring tether, not Godot rigid-body joints.
  Elimination uses a procedural faceplant, not a physics ragdoll.
- Saboteur repair stations use timed interactions rather than distinct wiring,
  fuse-sorting and button-mashing minigame screens. Discussion is spoken locally;
  there is no in-game voice or text chat.
- Animation uses procedural transforms and Tweens. An AnimationTree graph is not
  implemented. Cosmetics currently comprise color preferences and simple hat
  variations; the complete faces/trails/unlocks suite is not implemented.
- Touch controls can swap sides; arbitrary per-button repositioning and a complete
  DPI/device matrix are not implemented. Layout tests do not certify notch handling
  on every Android skin or prove all interactive text fits every localization.
- Explosions use pooled flashes, rings and GPU debris, shake and visual hit-stop.
  Screen-space radial blur, physically simulated debris and exact network-timestamp
  scheduling are not implemented. Replay captures recent player positions, not
  full bomb/effect state; the podium is procedural.
- Scene decoration uses MultiMesh and bombs/effects are pooled. Device quality
  selection is a CPU-count heuristic, not a sustained thermal benchmark. Full LOD
  and occlusion tuning on actual phones has not been done.
- Godot logs and guarded expected failures are provided. GDScript has no universal
  catch-all exception hook; this project does not claim to recover every script,
  GPU or native crash with a friendly error screen.
- The four-character LAN code intentionally covers only five listed /24 ranges.
  No finite four-character code over this alphabet can encode arbitrary IPv4.
- Online transport abstraction, native WebRTC integration, signaling, TURN fallback,
  internet room codes and link sharing are absent. Phase 8 is blocked by the local
  hardware acceptance gate; no unfinished stub is exposed as a working feature.

## Phase record

1. Committed skeleton, palette/theme, lobby, guest account and settings. Profile
   and startup checks passed.
2. Committed procedural characters, movement, arena, touch controls and bots.
   Six-bot smoke test passed.
3. Committed LAN discovery, authoritative ENet, codec, prediction/interpolation,
   debug metrics and the real UDP impairment harness. Unit and network tests passed.
4. Committed six bomb types, explosions, pooled effects and synthesized audio.
   Bomb Arena network test passed.
5. Committed six-mode rules and arena objectives. All 18 mode/arena simulations
   and targeted hot-bomb/capture/crew-win tests passed.
6. Committed progression polish, bounded replay, podium and quality defaults.
   Profile, bounded replay and smoke tests passed.
7. Build, CI, lint, rendered-layout and packaging work. Current results are recorded
   in TEST_RESULTS.md; hardware gates remain open.
8. Not started: local physical-phone validation is incomplete.
9. README and landing-page files supplied for review; full shipping polish is not
   represented as complete.
