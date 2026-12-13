# v0.3 phase reports

## Phase 0 — baseline audit, 10 December 2026

Source baseline: 4db3ed4, Godot 4.3.stable.official.77dcf97d8. Implementation audited across simulation, networking, presentation, input, persistence, native bridge, export, tests and workflow. Files added: V03_CHECKLIST.md, PHASE_REPORTS.md, tests/results/v0.3/baseline/; AGENTS.md and ignore rules updated.

Tests: existing formatter/linter/palette/profile/codec/mode checks pass; GUT **18 tests / 187 assertions** pass; **18** pure mode/arena combinations and **30** layouts pass. Rendered six modes, animation, ragdoll, native rope and three quality budgets pass under desktop Compatibility/Mesa; unsupported V-sync driver warning remains visible. Android export and v2 signature pass; package/resources smoke passes (not Android execution). Reconnect restores slot **1**; host-loss returns all **five** clients cleanly. The initial reconnect invocation incorrectly selected installed Godot 4.7.2; rerun with explicitly pinned 4.3 passes. Benchmark: **0.1804 ms/tick**, **16.48 MiB static allocations**, desktop headless simulation/codec only.

Six-process impaired ENet tests completed all six modes, unique slots and winner agreement. **Chained Climb FAILS gameplay completion: tick 5400, winner -1 (timeout)**. The legacy harness accepts this, so its success is not a summit pass. Packet counts are recorded in network.json; configured loss/latency are synthetic, not phone measurements.

Remaining bugs/gaps: see V03_CHECKLIST.md. All physical-phone gates remain **UNVERIFIED**; final release **BLOCKED**. Repository creation and remote Actions/release/Pages remain unverified.

## Phase 1 — Android diagnostics

Changed: game/android_plugin/BuddyLan.java, DeviceStatus.java, game/scripts/diagnostics.gd, game/tests/gut/test_mobile.gd, project/export version settings, build_apk.sh, tools/godot_check.py and tools/test_apk_contents.py.

Implemented: allowlisted model/Android/version/timestamp metadata, Wi-Fi state and connectivity, private IPv4/interfaces and LAN default routes, lifecycle and multicast-lock tracking, worker-thread native status sampling and share-file writes; battery current/charge/temperature and thermal status when supported; frame mean/p95/max and static memory. Bounded diagnostic text and explicit unavailable readings. Report/event failures remain visible and nonfatal. No SSID/BSSID/MAC/location/serial collection. Android cannot reliably distinguish phone hotspot from Wi-Fi AP, so reports say unavailable. Battery readings are whole-device, not game-only energy. GPU time remains unavailable without a supported profiler.

Verification: formatter/linter/palette/profile/codec and **18** mode/arena checks pass; GUT **19 tests / 198 assertions**, **30** layouts pass. Android Java compilation, **v2 signature**, version **0.3.0-dev / 3**, APK contents and exported-resource desktop boot pass. Fixed two development failures before passing: unsupported Godot 4.3 rendering-method API and noisy malformed-JSON handling. Export previously returned success despite script errors; build now uses the checked Godot runner and a bounded export timeout. Fresh export after corrections passes.

Still requires phones: native readings, Wi-Fi disabled/permission denial, pause/resume, asynchronous failure banners, chooser/recipient access, thermal and battery trends. No hardware gate passed. APK size/performance will be recorded for the final build.

## Phase 2 — bounded LAN discovery and session correctness

Changed: discovery.gd, lan_addresses.gd, session.gd, packet_codec.gd, main.gd and test_readiness.gd. Wi-Fi/ethernet addresses are ranked ahead of virtual interfaces and host UI lists up to three IP/code choices. Only actual local prefixes are scanned, at most **16 targets per scan**, with 5-second backoff after 30 seconds; probing stops on client connect. Rooms are bounded to 16 and malformed announcements rejected. Default routes refresh from cached Android diagnostics. Manual IP/eight-character room code remains the fallback outside scanned /24 ranges; codes cannot bypass client isolation. Failure text explains possible causes without claiming a diagnosis.

Fixed stale host clock/loss state after close, invalid delta masks and baseline record counts, duplicate installation registration and obsolete pre-round slot reservations. Existing BB1 announcement format, packet version/record layout and RPC signatures/channels retained.

Tests: formatter/linter and full checks pass, **25 GUT tests / 277 assertions**, 18 pure mode/arena runs, 30 layouts. Real UDP no-broadcast/no-gateway discovery passes. Actual host plus five clients joined via room code without discovery under impairment: **1,983 packets, 112 deliberately dropped**, all six slots/winners agreed, host terminal tick 360. Reconnect recovered slot 1; host-loss returned all five clients. This short regression is supplemented by the baseline full six-mode run; final full-network runs remain scheduled. Mixed-version process validation remains pending.

Hardware: all offline hotspot, isolation, VPN/interface selection, four-to-six phone joins, RTT/jitter/loss and reconnection measurements **UNVERIFIED**. Subnet probing deliberately does not scan an entire /16; use the displayed interface IP/code when needed.

## Phase 3 — Chained Climb summit completion

Changed: arena.gd, bot.gd, simulation.gd, main.gd, tests/integration.py, game/tests/climb_native.gd, test_readiness.gd and tools/check.sh.

Root cause measured: the native probe stalled with persistent individual targets above reachable platforms; players became vertically separated and repeatedly jumped at stale goals. Cooperative input also allowed punching teammates. The authoritative climb now tracks a shared platform objective through the existing task field, bots gather/land before advancing, checkpoint recovery clears impulses and stale targets, and cooperative GRAB does not punch. Native bodies, pin joints, bounded force feedback, client prediction and host authority are preserved. Winning requires all six to land on the final platform; UI describes timeout as failure.

Verification: **27 GUT tests / 284 assertions**, full formatter/linter/profile/codec/18-mode/30-layout checks pass. Native six-player summit tests: arena 0 **tick 1102**, arenas 1 and 2 **tick 1109**, minimum player height **27.200**, maximum adjacent anchor span **4.000**, **21 bodies / 20 joints**, finite body positions and velocities. Automated six-process impaired ENet climb: host **tick 1516**, winner **0**, all six summit landings asserted; **8,109 packets / 401 deliberately dropped**. Harness now rejects timeout winner -1, missing evidence, midair completion and missing players. Pure simulation evidence is distinct from native physics and network evidence.

Still requires phones: six human players, climbing controls/cooperation, checkpoint balance, rope appearance and solver/frame-time cost. No physical gate passed. Native rope collision remains disabled to avoid snagging thin decorative links; player/platform collision remains authoritative kinematic landing behavior, with native rope force transfer separately measured.

## Phase 4 — cosmetics, puzzle screens and scene replay

Changed: cosmetic_catalog.gd, cosmetic_trail.gd, appearance.gd, buddy_view.gd, ragdoll.gd, world_view.gd, explosion_view.gd, device_quality.gd, replay.gd, repair_panel.gd, repair_task.gd, simulation.gd, menu.gd, main.gd and GUT/render/layout tests; regenerated screenshots.

Implemented: earned-coin catalog with existing-hat ownership migration and no duplicate charges; three pooled trails with quality budgets; landing squash, air expressions, antenna movement, selected-color ragdolls and recovery blending; water-crossing effects and podium confetti. Dedicated wiring and ascending-fuse screens use existing input packets and host-validated edges/range/role. Timing and legacy pump inputs remain for compatibility; new sorted-fuse commands require correct values. Scene replay records players, bombs, environment state, rope geometry, camera, ragdoll poses and timed explosion/throw sound events at 20 Hz, playing the final three seconds at half speed. It does not resimulate authority or award rewards again. GPU particles are recreated from events, not recorded particle-by-particle.

Tests: full checks pass: **30 GUT tests / 306 assertions**, 18 simulations, **45** layouts (including three puzzle screens), three native six-player summit tests. Desktop Compatibility/Mesa rendering passes six modes, replay state/authority preservation, animation/ragdoll/rope and quality budgets. Known unsupported V-sync warning retained. Environment resume yielded two zero-filled test files and six screenshots; restored their tracked versions, reapplied test changes and reran the complete checks rather than treating damaged files as evidence.

Remaining validation: more specific trail/puzzle interaction/replay-pose checks will run with the final rendering pass. Human UX, subjective polish, phone effects cost and touch feedback are **UNVERIFIED**. These are procedural stylized visuals, not a claim of final art approval.

## Phase 5 — touch editing, safe areas and comfort

Changed: controls.gd, comfort.gd, menu.gd, main.gd, repair_panel.gd, buddy_view.gd, explosion_view.gd, world_view.gd, party_audio.gd and layout/GUT tests; screenshots refreshed.

Implemented: arbitrary drag placement of joystick and individual action buttons in the usable gameplay area, normalized persisted layouts, overlap rejection, reset and handedness mirroring. Existing action-grid order remains supported. Touch input consumes action events to prevent duplicate emotes, independent fingers retain their own held actions, and background/focus loss clears held input. All four Android safe-area margins apply to HUD and repair panels. Added first-use/help instructions, haptic toggle, reduced motion/flashes and camera-shake toggle; zero audio volume now truly mutes. Settings scroll, and puzzle panels use opaque centralized palette backgrounds.

Verification: **33 GUT tests / 319 assertions**, 18 simulations, three native six-player summit tests and **50 layouts** pass. Synthetic touch drag, simultaneous joystick/two actions, independent release/focus reset, normalized serialization and safe-area conversion pass. Actual desktop rendered layout/animation/rope/ragdoll/replay/quality checks pass, retaining the V-sync driver warning. Visual inspection found transparent puzzle backgrounds obscuring text; corrected to opaque palette panels before rerunning. A button-grid minimum-size clipping regression was also fixed and retested.

Hardware remains **UNVERIFIED**: real multi-touch/emulated mouse behavior, gesture navigation/cutouts, saved layouts across Android lifecycle, comfort and ergonomics.

## Publishing status update

User explicitly approved public repository creation at action time. Two browser submissions (including one fresh reload) returned GitHub's “Something went wrong!”; subsequent connector lookup returned 404. Approval is no longer the blocker. Repository creation is failing at GitHub; push, remote Actions, release and Pages are not verified.

## Phase 6 — final desktop verification and renderer variants (13 December)

Files: build_apk.sh; tools/export_compat.py, test_apk_contents.py, render_tests.py, capture_gif.py; tests/integration.py; game/tests/visual.gd, capture_gameplay.gd; main.gd/world_view.gd; screenshots/GIF and evidence under tests/results/v0.3/final/.

Implemented: separate Mobile and Compatibility exports; actual four/five/six-process harness options and mixed-version client project; rendered replay pose/trail checks; gameplay capture; next-platform highlighting. A broad platform-footprint progression experiment timed out at tick 5400 under impairment despite native success. It was reverted to the verified coordinated target rule. Current native summits pass at ticks 1102/1109/1109; latest impaired six-process summit passes at tick 1562, all six grounded at height 27.2, 10,101 packets/498 drops. Human formation ergonomics remain a phone playtest concern.

Tests: formatter/linter/palette, 33 GUT tests/319 assertions, 18 simulations and 50 layouts pass. Compatibility render passes six modes, ragdoll replay transforms, three trail styles and budgets. Mobile desktop render times out after 180 s; not verified. Four/five short impaired runs pass (1,103/59 and 1,391/72 packets/drops). Mixed v0.3 host/five v0.2 clients pass short mode-0 run (1,922/108). Previous complete all-mode and reconnect/host-loss evidence retained. GIF validated as 60 rendered frames at 640×360; known unsupported V-sync warning retained. Desktop headless benchmark 0.1581 ms/tick and 16.54 MiB static memory.

Final APK validation is recorded in TEST_RESULTS.md after build completion. All phone installation, native bridge/share/lifecycle, GPU/thermal/battery, real hotspot and human gameplay tests remain UNVERIFIED.

## Phase 7 — publication preparation, remote blocked

Files: .github/workflows/build.yml, README.md, docs/index.html, AGENTS.md, ACCEPTANCE.md, TEST_RESULTS.md, PHONE_TEST_PROTOCOL.md, V03_CHECKLIST.md. Workflow now builds/validates/artifacts/releases both renderer APKs and copies both into Pages; adds desktop rendering. YAML parses locally. Landing page uses actual scripted desktop GIF. These are prepared changes, not remotely executed evidence.

Public repository creation was authorized. GitHub's creation form failed twice with “Something went wrong!”; repository endpoint still returns 404 on 13 December. Push, Actions, prerelease and Pages remain NOT VERIFIED. No signing keys or credentials are included. Physical release approval remains BLOCKED. No online/WebRTC work.

## v0.4 Phase 8 integration — in progress, 13 December 2026

The v0.4 request authorizes online/WebRTC and supersedes the earlier prohibition.
Preserved the v0.3 systems and RPC signatures. Added OnlineTransport, configurable
ONLINE screen, WebSocket signaling service, pinned official webrtc-native 1.2.2
installer (Godot 4.3+, Android arm64 debug/release binaries), protocol/GUT/process
harnesses, and online deployment documentation. Session accepts MultiplayerPeer
while retaining ENet-specific timeout configuration and host authority.

Signaling tests pass malformed messages, missing rooms, six-peer capacity,
server-assigned sender identity, negotiation role validation, disconnection,
rejoin and host-loss cleanup. Native six-process WebRTC attempted but FAILS:
getifaddrs returns errno 1 in this execution environment, then ICE has no host
candidates. No online operational claim is made. External WSS/TURN configuration,
actual relay connectivity and physical Android remain unverified.

An earlier LAN run completed its match then exited -11. Builds were rewriting
mapped native libraries concurrently. Installer now leaves matching files unchanged
and atomically replaces changed files; inode/mtime regression check passed. This
is a plausible cause, not a claim proven until fresh LAN regression finishes.
Session also explicitly closes its transport during tree exit.

Public repository creation succeeded and was independently confirmed by the
GitHub connector. Local GitHub CLI is not authenticated; history-preserving push,
Actions, artifacts, prerelease and Pages remain pending. No remote content replaced.
Existing MIT LICENSE retained. Contribution, security, bug-report, architecture,
operator setup and changelog documents prepared. No credentials committed.


### v0.4 regression follow-up

Fresh all-mode LAN testing exposed a Chained Climb timeout after modes 0/1 passed
with clean exits. Added recovery when a grounded buddy falls more than 1.3 units
below the next platform: return the group to its last checkpoint, instead of
waiting for a void fall that the base floor prevents. Added a focused regression
for a lower-platform landing. Native three-arena summit checks remain passing;
the impaired six-process rerun reached a six-player grounded summit at tick 1449.
37 GUT tests / 334 assertions and 55 layouts pass. No human gameplay claim follows.

Additional corrections: reject cleartext endpoint authority tricks, scope late
ICE errors to the departed peer instead of closing the host room, preserve the
existing MIT license, and supply a Linux native library explicitly for desktop
APK-resource smoke (Android ELF presence is validated separately). The latter is
not Android binary execution. The online layout and all six modes rendered under
Compatibility; the known unsupported V-sync warning remains in the log.


### v0.4 final local evidence checkpoint

All six LAN modes pass across the two fresh runs: 157,301 UDP packets, 7,608
intentionally dropped (4.84%); all peers agree on winners. Reconnect restored
reserved slot 5 and finished; host loss returned all five guests cleanly.
Both final APKs pass v2 signatures, renderer settings, arm64 native WebRTC library,
package/provider/permission checks and desktop exported-resource smoke. Mobile
28,352,567 bytes; Compatibility 28,352,435 bytes. SHA256 values are in v0.4 evidence.
37 GUT tests / 334 assertions, 18 simulations, 55 layouts and three native summits
pass. Original failure logs retained with local paths redacted. Source commit
7a19a89 contains the integration and recovery fix. Remote push needs authenticated
Git access; no Actions/artifact/prerelease/Pages success claimed. Online native
connection and every physical-device gate remain unverified. No production
signaling/TURN service or credentials are supplied.
