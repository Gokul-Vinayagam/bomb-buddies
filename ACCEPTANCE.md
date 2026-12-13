# BOMB BUDDIES v0.3.0-dev — release approval BLOCKED

Updated 13 December 2026. No physical Android data exists. No Phase 8 / WebRTC work.
Implementation, desktop tests and Android builds do not verify phone behavior.

| Item | Implemented | Desktop tested | Android build tested | Real-device tested |
| --- | --- | --- | --- | --- |
| Audit/preservation | v0.2 baseline and protocol retained; phase commits | Baseline 18 GUT / 187 assertions; current results in TEST_RESULTS.md | v0.2 export/signature/resource smoke passed | UNVERIFIED |
| Diagnostics | Device/version/time, Wi-Fi/interfaces/routes/gateway, sockets/scans/code failures, RTT/jitter/gaps, FPS/frame time/memory, power/thermal, lock/lifecycle/share failures; bounded log and visible bridge errors | Failure handling and reports covered by GUT | Java bridge/provider build passed; final variants tracked in TEST_RESULTS.md | UNVERIFIED |
| Offline networking | Interface-aware bounded probes, code/manual IP, reconnection reservations, authoritative host | Six-process impaired matches; four/five-process short joins; subnet fallback; reconnect/host loss | Included in APK | UNVERIFIED |
| Chained Climb | 21 native bodies/20 joints, bounded authoritative feedback, cooperative staging/checkpoint recovery, summit requires six landings; timeout fails | Previous summit pass; final revalidation in TEST_RESULTS.md. Broad platform-gate experiment FAILED network test and was reverted | Included in APK | UNVERIFIED |
| Visual completion | Squash/stretch, expressions, hats, emotes, water/confetti, ragdoll recovery, victory, three cosmetic trails, 11-item earnable catalog, wiring/fuse screens, scene replay | GUT and six-mode rendering; additional pose/trail checks tracked in TEST_RESULTS.md | Included in APK | UNVERIFIED |
| Mobile optimization | Mobile and Compatibility exports; shadows/particle/trail budgets; auto downgrade below 55 FPS for 3 s | Policy/budget tests pass. Desktop Mobile render attempt TIMEOUT; no Vulkan performance claim | PASS both exports, v2 signatures and packaged renderer/resource smoke | UNVERIFIED |
| Usability | Arbitrary drag/save touch layout, multitouch, safe-area margins, onboarding, audio/haptic/comfort settings | 50 layouts; drag/persistence/multitouch/safe-area GUT | Included in APK | UNVERIFIED |
| Publishing | Dual APK workflow, prerelease/Pages setup, screenshots and actual scripted desktop GIF | Local preparation only | Local builds only | UNVERIFIED |
| Remote publishing | Public creation authorized; GitHub form returned error twice; connector still 404 on 13 December | NOT VERIFIED: push, Actions, prerelease, Pages | Remote artifact NOT VERIFIED | UNVERIFIED |

## Physical release gates — all unverified

| Gate | Status |
| --- | --- |
| Phone models and Android versions | **unverified — no devices tested** |
| APK installs and starts on Android 8+ arm64 | **unverified** |
| Six phones join a hotspot without internet and finish a match | **unverified** |
| Broadcast, subnet probe and room-code joins on real hotspots | **unverified** |
| Local IP selection with Wi-Fi, hotspot, VPN and multiple interfaces | **unverified** |
| Multicast acquire/release and Android background/resume | **unverified** |
| Log sharing and all Android bridge failure cases | **unverified** |
| Measured ping/jitter/loss, including hotspot RTT <60 ms | **unverified** |
| Sustained 60 FPS, 3 s adaptation and thermal behavior | **unverified** |
| Touch responsiveness, layout, ergonomics and notch handling | **unverified** |
| Cross-phone explosion presentation skew | **unverified** |
| Crashes, visual bugs, audio, save/reinstall behavior | **unverified** |
| Human playability and balance for all six modes | **unverified** |

## Limitations and not implemented

- GPU timing is unavailable; diagnostics label it unavailable. Battery telemetry is whole-device, not isolated app energy. Hotspot identity cannot be inferred reliably from Wi-Fi connection state.
- No measured Android FPS, frame time, memory, thermal, battery, RTT, jitter, radio loss or explosion skew. Snapshot gaps are an application estimate.
- Native rope links have collision disabled to avoid snagging; player/platform collision remains authoritative kinematic motion. Human climbing balance remains unverified.
- Replay records scene state, camera, rope and ragdoll poses; explosion particles are recreated from events, not recorded particle by particle.
- Legacy repair input remains compatible; new fuse UI uses host-validated ascending commands. No client-supplied solved result is trusted.
- Room codes cannot bypass AP isolation. Subnet probing is bounded to selected local prefixes; manual IP handles other addresses.
- No full skeletal ragdoll, radial blur, host migration, production signing or online/WebRTC implementation.
- Layout tests cover five aspect ratios, not every device notch, text locale or real finger geometry.
- Follow PHONE_TEST_PROTOCOL.md before changing any physical gate. Preserve tests/results/v0.2/ as historical evidence.
