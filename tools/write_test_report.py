#!/usr/bin/env python3
"""Generate current-version evidence only from completed, matching local results."""
from pathlib import Path
import hashlib
import json
import re

root = Path(__file__).resolve().parents[1]
build = root / 'build'
logs = {name: (build / ('mobile-' + name + '.log')).read_text()
        for name in ['checks', 'network', 'reconnect', 'render', 'apk-check', 'benchmark']}
network = json.loads((build / 'mobile-network.json').read_text())
logged = [json.loads(line) for line in logs['network'].splitlines() if line.startswith('{')]
assert len(network) == 6 and network == logged, 'Network run incomplete or stale'
assert 'PASS 30 layouts' in logs['checks'] and 'All tests passed!' in logs['checks']
assert all('ERROR:' not in text for text in logs.values())
assert 'PASS host loss' in logs['reconnect']
assert 'PASS rendered six modes' in logs['render']
assert 'PASS exported-resource' in logs['apk-check']
clean = re.sub(r'\x1b\[[0-9;]*m', '', logs['checks'])
tests = int(re.search(r'Tests\s+(\d+)', clean).group(1))
asserts = int(re.search(r'Asserts\s+(\d+)', clean).group(1))
benchmark = re.search(r'mean_ms=([\d.]+) memory_mib=([\d.]+)', logs['benchmark'])
apk = build / 'BombBuddies.apk'
sha = hashlib.sha256(apk.read_bytes()).hexdigest()
packets = sum(r['udp_packets'] for r in network)
dropped = sum(r['udp_dropped'] for r in network)
names = ['Bomb Arena', 'Hot Bomb', 'Chained Climb', 'Water Rush', 'Sneaky Saboteur', 'Team Capture']
rows = []
for result in network:
    players = result['results']
    assert len(players) == 6 and len({p['winner'] for p in players}) == 1
    assert result['room_code_without_discovery']
    snapshots = [p['snapshots'] for p in players if p['slot'] != 0]
    rows.append(f"| {names[result['mode']]} | {players[0]['tick']} | {min(snapshots)}–{max(snapshots)} | pass |")
text = f'''# BOMB BUDDIES v0.2.0-dev — measured desktop results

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
- GUT: **{tests} tests, {asserts} assertions**, all pass.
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
{chr(10).join(rows)}

**{packets:,}** UDP packets processed; **{dropped:,}** deliberately dropped
(**{100*dropped/packets:.2f}%**). The harness checks process exits, errors/warnings,
six unique slots, snapshot delivery and winner agreement. It does not measure
cross-device visual skew or prove zero state divergence.

## APK and performance

- Package `org.bombbuddies.party`, version `0.2.0-dev`, version code 2.
- arm64-v8a; minimum SDK 26 / Android 8; target SDK 34.
- **{apk.stat().st_size:,} bytes**; Android v2 signature verified locally.
- Five network permissions, BuddyLan bridge and separate diagnostics provider present.
- Test scripts and GUT excluded. Android installation and sharing are **unverified**.
- SHA-256: `{sha}`
- Desktop headless simulation/codec benchmark: **{benchmark[1]} ms/tick** and
  **{benchmark[2]} MiB** Godot static allocations. This excludes native rope performance,
  rendering, total RSS, Android overhead and thermal effects; it is not a phone FPS result.

See `ACCEPTANCE.md` for remaining implementation gaps and every unverified hardware gate.
Machine logs for this version are under `tests/results/v0.2/`; v0.1 evidence is historical.
'''
(root / 'TEST_RESULTS.md').write_text(text)
(build / 'SHA256SUMS.txt').write_text(sha + '  BombBuddies.apk\n')
destination = root / 'tests/results/v0.2'
destination.mkdir(parents=True, exist_ok=True)
for name, output in logs.items():
    (destination / (name + '.log')).write_text(re.sub(r'\x1b\[[0-9;]*m', '', output))
(destination / 'network.json').write_text(json.dumps(network, indent=2) + '\n')
print(f'Generated v0.2 report: {tests} tests, {asserts} assertions; APK sha256 {sha}')
