# BOMB BUDDIES v0.4.0-dev — release approval BLOCKED

Updated 13 December 2026. No physical Android testing has occurred. Phase 8 is
now authorized; implementation does not establish operational online service.

| Area | Implemented | Desktop tested | APK build tested | Real Android | Remote deployment |
| --- | --- | --- | --- | --- | --- |
| Existing six modes, arenas, cosmetics/progression, animation, controls, replay | Retained from v0.3 | 18 mode/arena simulations; rendered six modes; 37 GUT / 334 assertions | Both variants pass | UNVERIFIED | Pending push |
| Chained Climb | Native joints, six-player summit, checkpoint recovery after lower-platform falls | Three native summits; impaired six-process summit at tick 1449, all six grounded at 27.2 | Included | UNVERIFIED | Not applicable |
| LAN/hotspot | ENet preserved, discovery/code/IP and reserved slots | Final all-mode/reconnect results in TEST_RESULTS.md | Included | UNVERIFIED | Not required for LAN |
| Android diagnostics and sharing | Retained bounded device/network/lifecycle/frame/memory reports | Existing regression checks pass | Java/provider and resources pass | UNVERIFIED | Not applicable |
| Mobile/Compatibility renderers | Both exports; adaptive budgets retained | Compatibility rendering pass; no new Mobile GPU measurement | Both arm64 APKs and v2 signatures pass | UNVERIFIED: FPS/thermal/battery/memory | Artifacts pending |
| Online native transport | Official Godot 4.3+ WebRTC extension, host/client channels, existing authoritative RPCs, ONLINE screen | Validation tests pass; real six-process ICE connection FAILS environment interface enumeration | Android arm64 library present; desktop smoke uses Linux counterpart | UNVERIFIED | No operational endpoint |
| Signaling/invites | WSS room creation/join, bounded routing, peer IDs, capacity and cleanup | Two async protocol tests pass, including malformed data, spoofed sender, late ICE and reconnect/host loss | Client included | UNVERIFIED | Deployment files prepared only |
| STUN/TURN | Configurable in-memory ICE settings and useful failure/timeout messages | Actual relay/NAT traversal NOT VERIFIED | Configuration included | UNVERIFIED | Operator credentials/service needed |
| Online reconnect and all-mode play | Existing session reservations/authority reused | End-to-end WebRTC reconnect and matches NOT VERIFIED | Included | UNVERIFIED | NOT VERIFIED |
| Public repository | Correct public owner/name exists | Connector and browser verified creation | Not applicable | Not applicable | Code push, Actions, prerelease and Pages pending |

## Physical release gates — all UNVERIFIED

Installation/startup; six actual phones; offline hotspot/broadcast/probe/code/manual
IP; multiple interfaces/client isolation; multicast lock and background/resume;
sharing/permissions/errors; sustained FPS/frame time/memory/thermal/battery; touch
and notch ergonomics; audio/haptics; visual feel and human balance; cross-phone
explosion skew; separate-network online/forced TURN/reconnect/host loss.
Follow PHONE_TEST_PROTOCOL.md and attach measured evidence before changing a gate.

## Limits and external requirements

- No production signaling or TURN deployment, credentials, production signing,
  Android installation or internet-connectivity result is claimed.
- Native ICE reports `getifaddrs failed, errno=1` here; the real-process test fails
  rather than substituting simulation. Remote CI on a suitable runner must verify it.
- Hosts remain trusted authorities. No host migration, public room directory or
  dedicated-server anti-cheat is implemented; online discovery uses invite codes.
- Reconnect reserves a gameplay slot for 30 seconds; online reconnection still
  requires an end-to-end transport test. Signaling restart loses in-memory rooms.
- GPU timing is unavailable. Battery telemetry is whole-device. Snapshot gaps
  estimate application loss, not radio loss. No zero-latency/60-FPS claim.
- Rope link collision is disabled; player/platform collision stays authoritative.
  Replay reconstructs particle effects from events, rather than recording every particle.
- Original MIT license retained; upstream native dependency notices installed by
  the pinned installer. Secrets, signing keys and personal diagnostics are excluded.
