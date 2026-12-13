# BOMB BUDDIES v0.4.0-dev

**A playable Godot 4.3 development project for a local multiplayer party game.**
This is not a certified, shippable release. Read [ACCEPTANCE.md](ACCEPTANCE.md) for the
precise verification boundary and feature gaps. All game meshes, shaders and audio
are authored procedurally. The included GUT framework is a test-only dependency.

![Scripted desktop bot gameplay, Compatibility renderer](docs/gameplay.gif)

**Release approval BLOCKED. No Android phone has been tested.** See [PHONE_TEST_PROTOCOL.md](PHONE_TEST_PROTOCOL.md). The public repository exists. Code push, Actions, prereleases and Pages remain unverified.

## Build and play

The delivered project ZIP also includes the ready-built APK at
`docs/BombBuddies.apk`, so its landing-page download works locally. The optional
`history.bundle` contains the local phase commits; the working source is already
expanded in the project folder.

On Linux or WSL2, from the repository root:

```sh
./build_apk.sh
```

The script downloads the pinned Godot 4.3 engine and Android templates, JDK 17,
and Android SDK tools when absent; prepares the Android LAN bridge; generates a
local debug keystore; exports and verifies `build/BombBuddies.apk` (Mobile) and `build/BombBuddies-Compatibility.apk` (OpenGL Compatibility); and enforces
an 80 MB size limit. Python 3.12 and a shell are the bootstrap prerequisites.
First build needs internet and several GB of free space. Gameplay does not need
an internet connection. Build dependencies are cached in `.cache/` and are never
committed. Override `GODOT`, `JAVA_HOME`, `ANDROID_HOME`, or `GODOT_TEMPLATES` to
reuse an installed toolchain. Android 8+ **arm64** is the current export target.

On desktop, open `game/project.godot` in Godot 4.3 or newer and press Run. Use
WASD to move, Space to jump, F to throw, E to grab/kick/punch/interact, Q to emote.
Gamepad left stick and A/X/B map to movement, jump, throw and grab. On phones,
use the floating left stick and the four right-side buttons. Settings can swap control sides, drag each button and stick to arbitrary positions, and save the layout. Tap EMOTE to open the eight-choice wheel grid.

For installation, open the APK on an Android device and accept the OS installation
prompt for that file source. With an authorized USB device, the SDK command is:

```sh
adb install -r build/BombBuddies.apk
```

Android's OS installation approval cannot be automated from this repository.
The generated signing identity is for development. CI generates its own debug
key; builds signed with different keys cannot replace one another without first
uninstalling the old package. Production signing and Play Store submission are
outside this build.

## Hotspot party: screen-by-screen

1. Enable a phone's system hotspot, or connect every phone to one Wi-Fi router.
   Disable mobile data if you want to verify genuinely offline play.
2. Open the game on the host. The lobby shows **HOST LOCAL ROOM**. Tap it; the
   room status displays the host's local address and, where supported, a code.
3. On other phones, the lobby section **Nearby rooms · same Wi-Fi or hotspot**
   displays discovered hosts. Tap the room's **JOIN** button.
4. The joining screen says **Joined as buddy … Waiting for the host.** The host
   sees the ready player count. Select a mode and arena, then **START PARTY**.
5. Enable **Fill empty slots with bots** for a six-slot party. With it disabled,
   at least four people must join; the match contains the actual participant count.
6. A disconnected guest has a 30-second reserved slot after the host detects the
   disconnect. Rejoin using the same installation. If the host leaves, clients
   return to the lobby; there is no host migration.

Broadcast beacons use UDP 47777 every 500 ms; ENet uses UDP 47778. If broadcast is
filtered, gateway probing and a bounded /24 scan cover local-interface prefixes
and common hotspot ranges (up to eight prefixes, eight hosts per half second).
The Android bridge supplies the DHCP gateway and holds a foreground multicast
lock. Client isolation still requires a different hotspot/router configuration.

The manual field accepts an IPv4 address, a legacy four-character code for five
common /24 ranges, or an eight-character code for other IPv4 addresses. Codes
contain a checksum and work without broadcast; they do not provide internet play.

Use **Export logs** in the lobby or match HUD to save a timestamped text file.
Android opens its sharing chooser; desktop saves to the displayed path. The report
contains local addresses, discovery attempts, multicast status, FPS, RTT/jitter,
snapshot-gap loss estimates and errors. Native-helper failures appear in a banner
and do not intentionally stop offline gameplay. Android sharing is unverified on
hardware. Inspect logs before sharing outside your testing group.

Auto quality lowers a level after FPS stays below 55 for three seconds. Low,
Medium and High selections are fixed overrides. All levels retain a 60 Hz
simulation and a 60 FPS cap; Low disables shadows and reduces render resolution
and particle count. No phone performance claim has been measured.

## Six modes

| Mode | Objective and controls |
| --- | --- |
| Bomb Arena | Grab a colored bomb, throw it with F/THROW, or kick with GRAB. Classic, Sticky, Ice, Impact, Bouncy Confetti and Mega behave differently. Survive the shrinking platform. |
| Hot Bomb | Touch another buddy to pass the bomb. A short transfer cooldown prevents instant ping-pong. Whoever holds it at expiry is eliminated. |
| Chained Climb | Ascend the spiral platforms together. Native rigid links and pin joints feed bounded impulses to authoritative movement. A fall resets the group. All surviving buddies must reach the top. |
| Water Rush | Climb above the rising flood. Hold GRAB near the lower pump to lower water; the floaty station grants temporary buoyancy. |
| Sneaky Saboteur | Crew complete timing, button-sequence and pump-tapping tasks for 18 repairs. The secretly assigned saboteur creates a fake boom and slows nearby crew. Discuss aloud, then use the vote panel. A tied vote ejects nobody. |
| Team Capture | Alternating buddy numbers form two teams. Touch the opposing flag, return home while your own flag is present, and score three captures. Punching an opponent drops their carried flag. |

Candy Island, Neon Factory and Pirate Pool use distinct procedural scenery,
palettes, moving platforms and a moving hazard. Vertical modes use the shared
climbing layout dressed in the selected arena's art.

## Networking and architecture

- `MatchSim` owns the authoritative state. `Motion` is shared by server simulation
  and local prediction; render objects do not own gameplay rules.
- Physics/input run at 60 Hz. The server sends snapshots at 30 Hz on a separate
  unreliable-ordered ENet channel. Reliable RPCs carry round and explosion events.
- Positions and velocities use signed 16-bit centimeters. Input axes and buttons
  are packed into an integer. Snapshots delta against an acknowledged baseline,
  with periodic full frames. Missing baselines are rejected until recoverable.
- Local reconciliation restores authoritative state and replays pending inputs.
  Remote interpolation adapts from approximately 85 to 150 ms with a maximum
  100 ms extrapolation. This smooths packet jitter; it cannot remove real latency.
- Explosion events carry server ticks and presentation deadlines. Clock ping/pong
  estimates RTT and offset. Effects queue against host-clock deadlines 200 ms ahead;
  late packets play immediately and their lateness is logged.
- Every network action checks server authority and resolves the sender's slot
  on the host. Reconnect tokens are not advertised in discovery beacons.
- Local encrypted saves use a device-derived key and atomic file replacement.
  This provides at-rest obfuscation, not a secure cloud account or anti-cheat system.

The folders follow `/game`, `/tests`, `/tools`, `/docs`, and `.github/workflows`.
`AGENTS.md` records editing rules. `game/scripts/theme_colors.gd` is the only
source of authored gameplay colors; `global.tres` supplies the shared Theme.

## Verification

```sh
python -m pip install gdtoolkit==4.5.0
tools/check.sh
python tests/integration.py --godot /path/to/godot --stress --output build/reports/network.json
```

`check.sh` enforces formatting, lint, palette ownership and text contrast; runs
profile/codec/mode tests and GUT tests; and checks container bounds and sibling
intersections across five aspect ratios. The GUT tests cover delta baseline loss,
quantization, reconciliation, bomb differences, idempotent elimination/capture,
bounded replay, and room-code validation. Mode tests simulate every mode/arena
combination to termination.

The integration harness launches **one actual Godot ENet host and five actual
Godot clients**. Five independent bidirectional UDP proxies introduce 80 ms RTT,
±10 ms one-way jitter and 5% packet loss. It checks process exits, errors/warnings,
unique slots, received snapshots and agreed winners. It is not a substitute for
touch testing, physical hotspot discovery, frame-time measurement or a subjective
assessment of visible lag.

Run the proxy independently with:

```sh
python tools/net_sim.py --listen 48000 --target 127.0.0.1:47778 --rtt 80 --jitter 10 --loss .05
```

The desktop benchmark measures only headless simulation and serialization. See
`build/reports` in CI artifacts for machine-generated results. UI screenshots can
be generated by running `res://tests/layout.tscn` with a graphical Godot process
and `-- --screenshots=/absolute/output`. Checked layout screenshots are included
under `docs/screenshots`. The visual test scene renders actual procedural meshes
and an explosion; it is not an artist's mockup.

## CI, releases and Pages

The prepared workflow runs checks, LAN impairment and real WebRTC loopback tests,
exports and validates both signed development APK variants, uploads artifacts,
creates a versioned prerelease, and deploys documentation/media to Pages.
The public repository exists at [Gokul-Vinayagam/bomb-buddies](https://github.com/Gokul-Vinayagam/bomb-buddies).
Code push and remote workflow execution are pending; no artifact, prerelease or
live Pages URL is claimed. Pages must use GitHub Actions as its source.

See [ACCEPTANCE.md](ACCEPTANCE.md) for remaining release work. The source is MIT
licensed; third-party notices are in [THIRD_PARTY.md](THIRD_PARTY.md).


## Online multiplayer (development)

The ONLINE screen connects to an operator-configured WSS signaling service, with
optional STUN/TURN credentials held in memory. Create an invite room or enter its
code. LAN/hotspot remains separate and needs no service. Native WebRTC uses the
official Godot extension; run `python tools/install_webrtc.py` before opening the
project on desktop. Build scripts install the pinned dependency automatically.

See [online architecture and deployment](docs/architecture/online.md),
[contribution guidelines](CONTRIBUTING.md), [security reporting](SECURITY.md) and
[changes](CHANGELOG.md). No production signaling/TURN endpoint is deployed. Actual
online data-channel connectivity is **not verified** in this environment: native
ICE interface enumeration is denied (`getifaddrs`, errno 1). Signaling tests are
not proof of internet connectivity. Phone testing and production signing remain open.
