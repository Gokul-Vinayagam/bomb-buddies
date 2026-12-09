# Release status: v0.2.0-dev — not approved for shipping

Updated 10 December 2026. The user explicitly confirmed **no real-device data exists**.
Every physical-phone gate below remains **unverified**. Passing a desktop harness,
a successful Android compilation, or an exported-resource desktop boot does not
change that status. **Phase 8 / online / WebRTC has not started.**

## Requested task status

| Item | Implementation / desktop verification | Still needs a real phone |
| --- | --- | --- |
| 1. Export logs and Android failure visibility | Export buttons in lobby and match HUD; bounded timestamped discovery history, multicast status, local IPs, FPS, RTT/jitter/snapshot-gap loss, errors and engine-log tail. Missing bridge and file export tested. Separate Android FileProvider compiles; guarded bridge operations and lifecycle errors reach a persistent banner. | **Unverified:** installation, share sheet/recipient access, permission denial, Wi-Fi disabled, background/resume, native error delivery. |
| 2. Hotspot fallbacks | **Pass:** real UDP subnet discovery with broadcast disabled and gateway list empty. All six impaired ENet mode tests join by room code with discovery absent. Legacy four-character codes retained; eight-character codes cover additional IPv4 networks. | **Unverified:** actual hotspot subnets, multicast locks, vendor broadcast filtering and client isolation. |
| 3. Mobile rendering and adaptation | Mobile renderer configured, directional atlas 1024, one sun; Low disables shadows/MSAA. Resolution scales 0.70/0.85/1.0; particles 8/16/32 per effect across eight pooled effects. Auto drops one level after continuous FPS <55 for 3 s; recovery resets timer; manual quality remains fixed. Policy tests and all three rendered budgets pass. | **Unverified:** Vulkan compatibility, 60 FPS, thermal behavior, battery cost, memory and image quality on Android. |
| 4a. Explosion deadlines | **Pass:** host stamps reliable events with a shared presentation deadline 200 ms ahead; host and clients queue effects against host-clock estimates. First clock sample initializes offset directly; clock estimate survives round start. Duplicate suppression, equal-deadline ordering and late-arrival behavior tested. Lateness is logged. | **Unverified:** measured cross-phone visual skew. Packets arriving after their deadline play immediately; exact synchronization is not guaranteed under arbitrary latency/retransmission. |
| 4b. Repositionable touch controls | **Pass:** Settings swaps individual buttons among the four action-grid positions, saves the order and preserves action identity. Whole control sides can also swap. | **Unverified:** multi-touch ergonomics, notches/DPI and saved preferences across device lifecycle. **Gap:** arbitrary free-position dragging anywhere on screen is not implemented. |
| 4c. Chained Climb rope | **Pass:** native RigidBody3D links and PinJoint3D joints replace the old simulation spring. A six-player rope uses 21 bodies/20 joints. Native joint velocity changes feed the authoritative kinematic player simulation with a bounded impulse; client rope physics is presentation only. Native force transfer and finite positions tested; rendered rope and impaired-network match pass. | **Unverified:** phone solver performance and playability/balance with human players. The impaired-network climb ended by time limit, not a demonstrated summit win. |
| 4d. Explosion feel | **Pass:** five-body/four-joint presentation ragdolls, existing visual hit-stop and camera shake, final-elimination slow motion, effect cleanup before replay/podium. Gameplay/network physics stays at 60 Hz. Rendered checks exercise finite ragdoll bodies and restoration. | **Unverified:** subjective timing, comfort and mobile effect cost. Radial blur and a full skeletal ragdoll remain outside this implementation. |
| 4e. Animation, cosmetics, minigames | **Pass for implemented subset:** AnimationTree idle/run/air blends; procedural emotes; distinct crown/antenna/party hats, three face choices and validated appearance synchronization. Host-authoritative timing, button-sequence and pump-tapping repair tasks replace generic holds. Task-edge/timing tests pass; all six modes render. | **Unverified:** feel, progression and balance on phones. **Remaining gaps:** full trails/unlock catalog, dedicated wiring/fuse-sorting puzzle screens, complete bomb/effect replay. This is not a claim that the entire original polish specification is finished. |
| 5. GitHub / Actions / release / Pages | Local signed APK and export smoke **pass**. Workflow includes tests, room-code impairment, reconnect, APK validation, artifacts, prerelease and Pages jobs. Public repository form prepared for `Gokul-Vinayagam/bomb-buddies`; creation blocked by automatic approval review pending action-time confirmation. Remote Actions, release and Pages **unverified**. | **Unverified:** install the remotely produced APK, which may use a different development signing key. |
| 6. Honest acceptance record | This file separates tested desktop behavior, implementation limitations and physical-phone gates. Evidence is in `TEST_RESULTS.md` and `tests/results/v0.2/`. | Await measured phone results before updating any real-device gate. |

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

## Verification limits

- The pure simulation tests cover 18 mode/arena combinations but do not advance
  Godot's native rope solver. Native physics has separate GUT, rendered and actual
  ENet-process tests. Termination by timeout is not proof of cooperative success.
- Rendered checks use desktop Compatibility/Mesa, with a known unsupported
  V-sync-setting driver warning. They do not exercise Android's Mobile/Vulkan path.
- Layout tests check visible leaf bounds and sibling overlap, not localization,
  exhaustive text clipping, every device cutout or real touch behavior.
- Snapshot-gap loss is an application-level estimate; it is not measured radio loss.
  Clock estimates depend on RTT symmetry. Late effect packets are logged, not hidden.
- Room codes encode local IPv4 addresses, not internet matchmaking. They cannot
  bypass AP client isolation. Subnet scanning is bounded to selected /24 prefixes;
  manual room-code/IP joining remains available for other masks and interfaces.
- Diagnostics guard the Android bridge's expected service, permission, lifecycle
  and sharing failures. They cannot promise recovery from process termination,
  GPU/OS faults, out-of-memory errors or every possible engine failure.
- The APK uses a development signing identity. Production signing, store release,
  complete original polish acceptance and Phase 8 remain incomplete.
