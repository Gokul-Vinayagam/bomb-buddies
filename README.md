<div align="center">

<img src="docs/branding/banner.png" alt="BOMB BUDDIES — Small buddies. Big booms." width="100%" />

<br />
<br />

<a href="https://github.com/Gokul-Vinayagam/bomb-buddies/actions/workflows/build.yml">
  <img src="https://github.com/Gokul-Vinayagam/bomb-buddies/actions/workflows/build.yml/badge.svg" alt="Build and Release CI" />
</a>
<img src="https://img.shields.io/badge/Godot-4.3-478CBF?logo=godotengine&logoColor=white" alt="Godot 4.3" />
<img src="https://img.shields.io/badge/Android-8%2B%20arm64-3DDC84?logo=android&logoColor=white" alt="Android 8+ arm64" />
<img src="https://img.shields.io/badge/Version-0.4.0--dev-ffd93d" alt="Version 0.4.0-dev" />
<img src="https://img.shields.io/badge/License-MIT-2dffd0" alt="MIT License" />
<img src="https://img.shields.io/badge/Phone%20Gates-Unverified-ff3d81" alt="Physical Phone Testing Unverified" />

<br />

**A playable Godot 4.3 multiplayer party game built with 100% procedural 3D meshes, GLSL shaders, and synthesized audio.**  
*Six chaotic game modes, 4–6 buddies, offline Wi-Fi/hotspot ENet LAN, and configurable native WebRTC online play.*

[Features](#overview-and-key-features) •
[Downloads](#android-apk-downloads) •
[Screenshots](#visual-previews) •
[Game Modes](#six-game-modes) •
[Controls](#controls-and-gameplay) •
[Multiplayer](#multiplayer-lan-and-webrtc) •
[Architecture](#architecture-and-tech-stack) •
[Quick Start](#installation-and-desktop-development) •
[Android Build](#android-apk-build) •
[Roadmap](#verification-and-roadmap)

</div>

---

> [!IMPORTANT]
> **Development Status (`v0.4.0-dev`):** This is an active development repository, **not** a production-certified release. Desktop simulation, 6-process impaired ENet tests, layout checks, and signed debug APK exports are recorded in [TEST_RESULTS.md](TEST_RESULTS.md), while **physical Android device testing, hosted signaling/TURN deployment, and production store signing remain open release gates** ([ACCEPTANCE.md](ACCEPTANCE.md), [PHONE_TEST_PROTOCOL.md](PHONE_TEST_PROTOCOL.md)).

---

## Overview and Key Features

<img src="docs/branding/logo.png" alt="BOMB BUDDIES Emblem Logo" width="96" align="right" />

**BOMB BUDDIES** is a local-first multiplayer party brawler and co-op minigame collection built in **Godot 4.3**. Designed for 4–6 players (with optional bot fill), it pairs low-poly procedural visuals and synthesized sound effects with an authoritative 60 Hz host simulation that runs completely offline over Wi-Fi hotspots or remotely over configurable WebRTC rooms.

<br clear="right" />

| Pillar | What's Built |
| :--- | :--- |
| **100% Procedural Content** | Every character mesh, arena prop, explosion shockwave, trail, UI theme, and sound effect is authored procedurally in code and shaders (`theme_colors.gd`, `toon.gdshader`, `outline.gdshader`, `water.gdshader`) — zero downloaded character, audio, or arena asset packs. |
| **Six Distinct Party Modes** | Competitive survival (**Bomb Arena**, **Hot Bomb**), cooperative physics tether (**Chained Climb**), vertical flood escape (**Water Rush**), social deduction with interactive repairs (**Sneaky Saboteur**), and **Team Capture**. |
| **Dual Multiplayer Transports** | Play completely offline over local Wi-Fi / mobile hotspots via **ENet** (`UDP 47777` `BB1` discovery + checksummed room codes + `UDP 47778`), or connect over **native WebRTC** (`webrtc-native 1.2.2`) using an operator-configured `wss://` signaling endpoint and in-memory ICE/TURN settings. |
| **Authoritative 60 Hz Netcode** | Host `MatchSim` runs at `60 Hz` with `30 Hz` delta-compressed binary snapshots (`PacketCodec` v1, 34-byte player records, signed 16-bit cm quantization), client-side prediction/reconciliation, adaptive remote interpolation, and 200 ms clock-aligned explosion scheduling. |
| **Mobile-First Ergonomics** | Floating multi-touch virtual joystick and action buttons, drag-and-drop touch layout editor with overlap snap-back and persistence, left-handed mirror mode, Android notch safe-area margins, haptics, reduced motion/flashes, and true mute sliders. |
| **Dual Android Renderers & Diagnostics** | Independent **Vulkan Mobile** (`BombBuddies.apk`) and **OpenGL Compatibility** (`BombBuddies-Compatibility.apk`) exports (`Android 8+`, `arm64-v8a`), auto-scaling quality budgets (`FPS < 55` for 3 s steps down), native `BuddyLan` multicast/gateway bridge, and privacy-respecting diagnostic log sharing (`BuddyLogProvider`). |
| **Encrypted Local Progression** | Automatic device-key encrypted guest save (`user://guest.save`), XP & coin rewards, daily coin bonus, 6 buddy color slots (`I`–`VI`), and an unlockable cosmetic catalog of hats, eye styles, and movement trails. |

---

## Visual Previews

All screenshots below are **genuine Godot 4.3 renders** captured directly from the project's visual and layout suites (`docs/gameplay.png` and `docs/screenshots/`).

### Live 3D Gameplay — Bomb Arena on Candy Island

<div align="center">
  <img src="docs/gameplay.png" alt="BOMB BUDDIES live 3D gameplay on Candy Island with six bean buddies, shockwave explosion, HUD, and touch controls" width="88%" />
  <br />
  <sub><em>Scripted desktop Compatibility render showing six buddies, procedural Candy Island scenery, explosion shockwave particles, telemetry HUD, and touch controls.</em></sub>
</div>

<details>
<summary>🎞️ View animated 60-frame gameplay capture (<code>docs/gameplay.gif</code> — 4 seconds at 15 fps)</summary>

<div align="center">
  <br />
  <img src="docs/gameplay.gif" alt="Animated gameplay capture of BOMB BUDDIES on Candy Island" width="80%" />
</div>

</details>

### UI Screens & Minigames (`1280×720` Godot Layout Renders)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/1280x720-lobby.png" alt="Lobby and match setup screen" width="100%" />
      <br />
      <strong>Lobby &amp; Party Setup</strong><br />
      <sub>Mode/arena selector, bot toggle, LAN host/join, and nearby rooms</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/1280x720-customize.png" alt="Buddy customization and cosmetic catalog" width="100%" />
      <br />
      <strong>Buddy Customization &amp; Catalog</strong><br />
      <sub>Nickname, color markers (I–VI), hats, faces, and coin-unlocked trails</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/1280x720-online.png" alt="Configurable online WebRTC room setup screen" width="100%" />
      <br />
      <strong>Online Party Setup (WebRTC)</strong><br />
      <sub>Operator WSS endpoint, 8-char invite code, and masked ICE JSON</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/1280x720-touch.png" alt="Custom drag-and-drop touch controls editor" width="100%" />
      <br />
      <strong>Touch Control Layout Editor</strong><br />
      <sub>Drag-and-drop stick and buttons with overlap snap-back and reset</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/1280x720-settings.png" alt="Audio, quality, and accessibility comfort settings" width="100%" />
      <br />
      <strong>Settings &amp; Comfort Options</strong><br />
      <sub>Audio sliders, quality presets, haptics &amp; reduced motion</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/1280x720-onboarding.png" alt="How to play onboarding instructions screen" width="100%" />
      <br />
      <strong>In-Game Party Onboarding</strong><br />
      <sub>Hotspot connection steps, climb tips, and repair instructions</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/1280x720-wiring.png" alt="Sneaky Saboteur wiring bench repair panel" width="100%" />
      <br />
      <strong>Sneaky Saboteur — Wiring Bench</strong><br />
      <sub>Host-confirmed signal-to-bus matching task</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/1280x720-fuses.png" alt="Sneaky Saboteur ascending fuse sorter panel" width="100%" />
      <br />
      <strong>Sneaky Saboteur — Fuse Sorter</strong><br />
      <sub>Ascending 1 → 6 sequence puzzle validated on the host</sub>
    </td>
  </tr>
</table>

---

## Six Game Modes

Every match supports **4–6 buddies**. Enable **Fill empty slots with bots** for solo or smaller-group play, or disable it to play with 4–6 human players.

| # | Mode | Category | Objective & Mechanics |
| :-: | :--- | :--- | :--- |
| **01** | **Bomb Arena** | Free-for-All | Grab spawned bombs, throw (`F` / `THROW`), or kick/punch (`E` / `GRAB`) while the main arena platform shrinks after 30 seconds (`10.0 → 4.5` radius). Last buddy standing wins. |
| **02** | **Hot Bomb** | Hot Potato | A ticking bomb attaches to a carrier. Touch another buddy to pass it (a tag cooldown prevents instant ping-pong). Whoever holds the bomb when the fuse expires is eliminated. |
| **03** | **Chained Climb** | Co-op Physics | Ascend 24 spiral platforms together while linked by native `RigidBody3D` / `PinJoint3D` rope segments feeding bounded impulses to motion. Falling off—or landing more than `1.3` units below the next target—resets the party to the last checkpoint. All surviving buddies must reach the summit; timing out fails. |
| **04** | **Water Rush** | Flood Escape | Climb the vertical spiral ahead of the rising flood. Hold **GRAB / TASK** near the lower pump station to drop the water level, or use the floaty station for temporary buoyancy. |
| **05** | **Sneaky Saboteur** | Social Deduction | Crew complete **18 host-confirmed repairs** across interactive panels (**Wiring Bench**, **Fuse Sorter**, **Timing Repair**) and pump stations. One secret saboteur triggers fake booms and slows nearby crew. Discuss aloud and vote in the voting panel (tied votes eject nobody). |
| **06** | **Team Capture** | Team Rivalry | Alternating buddy slots (`I/III/V` vs `II/IV/VI`) battle for flags. Touch the opposing flag and carry it home while your own flag is at base; first team to **3 captures** wins. Punching a flag carrier knocks their flag loose. |

### Bombs, Arenas & Customization

<details>
<summary><strong>Explore the 6 bomb types, 3 arenas, 8 emotes, and unlockable cosmetic catalog</strong></summary>

- **Six Bomb Types (`MatchSim`):**
  - **Classic** — Standard `3.5` blast radius; lethal within `1.0` unit of detonation center.
  - **Sticky** — Latches onto struck opponents and travels with them until detonation.
  - **Ice** — Applies `180` ticks (`3 s`) of chill (`0.45×` movement speed) with teal explosion flash.
  - **Impact** — Detonates immediately on collision after being thrown/kicked; lethal within `1.0` unit.
  - **Bouncy Confetti** — High vertical bounce restitution (`0.9` vs `0.5` standard) for chaotic ricochets.
  - **Mega** — Expanded `5.5` blast radius with lethal core (`< 1.0` unit).
- **Three Procedural Arenas (`ArenaMap`):**
  - **Candy Island** *(Pink theme)*, **Neon Factory** *(Blue theme)*, and **Pirate Pool** *(Teal theme)* — each with distinct procedural scenery, orbiting arena hazard, and oscillating corner platforms. Vertical modes (`Chained Climb` and `Water Rush`) dress the 24-platform spiral in the selected arena's styling.
- **Cosmetic Catalog (`CosmeticCatalog`):**
  - **Colors:** 6 buddy colors (`Blue`, `Orange`, `Teal`, `Pink`, `Yellow`, `Purple`) with markers `I`–`VI`.
  - **Hats:** `Classic bean` (free), `Golden crown` (`50` coins), `Bouncy antenna` (`50` coins), `Party cone` (`50` coins).
  - **Eyes:** `Bright eyes`, `Cheeky eyes`, `Sleepy eyes` (all free).
  - **Trails:** `No trail` (free), `Golden bubbles` (`80` coins), `Teal rings` (`100` coins), `Party confetti` (`120` coins).
  - **Emotes (`Q` / Emote Wheel):** `Dance`, `Laugh`, `Taunt`, `Cry`, `Cheer`, `Facepalm`, `Flex`, `Wave`.
  - **Local Progression (`Profile`):** `+100 XP` & `+30 coins` per win, `+40 XP` & `+10 coins` per completed match, `+50` daily coins, and `Level = 1 + XP / 200`.

</details>

---

## Controls and Gameplay

| Action | Keyboard | Gamepad (`Joypad 0`) | Mobile Touch |
| :--- | :--- | :--- | :--- |
| **Move** | `W` `A` `S` `D` | Left Stick (`0.15` deadzone) | Floating Virtual Joystick |
| **Jump** | `Space` | `A` (`JOY_BUTTON_A`) | `JUMP` button |
| **Throw Bomb** | `F` | `X` (`JOY_BUTTON_X`) | `THROW` button |
| **Grab / Kick / Punch / Task** | `E` | `B` (`JOY_BUTTON_B`) | `GRAB / TASK` button |
| **Emote Wheel** | `Q` | — *(use keyboard/touch)* | `EMOTE` button *(3×3 wheel)* |

**Touch Customization & Comfort (`Settings`):**
- Drag and drop the joystick and each action button anywhere inside the safe gameplay area (`Reposition touch buttons`); overlapping controls snap back automatically and positions save across sessions.
- Toggle **Swap touch control sides** for left-handed play, adjust **Master / Music / SFX** sliders (0 truly mutes), choose **Quality** (`Auto`, `Low`, `Medium`, `High`), or toggle **Haptic feedback**, **Camera shake**, and **Reduce motion and flashes**.

---

## Multiplayer LAN and WebRTC

### 1. Offline Local Wi-Fi / Hotspot Party (ENet)

*No internet connection or account is required for LAN play.*

1. **Connect devices:** Enable a phone's mobile hotspot and connect the other phones to it, or join the same Wi-Fi router. *(Disable mobile data to verify strictly offline routing.)*
2. **Host a room:** Tap **HOST LOCAL ROOM**. The host displays its ranked local IPv4 address(es) and checksummed room code (`4` characters for common hotspot/LAN `/24` ranges, or `8` characters for arbitrary IPv4 addresses).
3. **Join:** Other players see the host under **Nearby rooms · same Wi-Fi or hotspot** and tap **JOIN**, or enter the room code / local IPv4 manually.
4. **Start & Reconnect:** With `4–6` buddies ready (or **Fill empty slots with bots** enabled), tap **START PARTY**. Disconnected guests keep a **30-second reserved slot** on the host when rejoining from the same installation. If the host leaves, clients return cleanly to the lobby (no host migration).

**LAN Discovery & Transport Specs:**
- Discovery beacons and `BB1` queries use **UDP `47777`** every `500 ms`; gameplay runs over **ENet UDP `47778`**.
- When broadcast is filtered, `LanDiscovery` falls back to gateway probing and a bounded `/24` prefix scan (up to **16 targets per scan**, slowing to `5 s` intervals after `30 s`).
- On Android, `BuddyLan.java` acquires a foreground Wi-Fi multicast lock and provides the DHCP gateway; diagnostic reports export via `BuddyLogProvider` without collecting SSID, BSSID, MAC, serial, or location data.

### 2. Online Multiplayer via Native WebRTC (Development / Operator-Hosted)

The **ONLINE** screen supports remote play over **native WebRTC** (`godotengine/webrtc-native` `1.2.2`) paired with an operator-hosted **WSS signaling server** (`online/server.py`) and optional STUN/TURN configuration.

- **No public signaling or TURN server is bundled.** Operators deploy `online/server.py` behind TLS (for example using `online/compose.yaml` + `online/Caddyfile`) and enter their `wss://` endpoint and optional in-memory `iceServers` JSON array on the **ONLINE** screen.
- Signaling relays only allowlisted `offer`, `answer`, and `ice` messages, assigns peer IDs (`1` = host, `2+` = guests), enforces 6-peer room caps and 8-character invite codes, and never carries gameplay state or persistent secrets.
- **Verification boundary:** Signaling async unit tests and 6-process native WebRTC loopback pass in CI (`tests/online_integration.py`), whereas internet NAT traversal, forced TURN relay, and physical Android online play remain **unverified**. See **[docs/architecture/online.md](docs/architecture/online.md)** for full operator setup and security guidelines.

---

## Architecture and Tech Stack

### System Flow

```mermaid
flowchart TD
    Input["PartyControls (Touch / WASD / Gamepad)<br/>Packed bits @ 60 Hz"] --> Main["main.gd<br/>Client Prediction & Reconciliation"]
    Main -->|ENet UDP 47778| Session["PartySession<br/>Host Authority & 30 s Reservations"]
    Main -->|WebRTCMultiplayerPeer| Session
    OnlineUI["ONLINE Screen"] -->|WSS Signaling| Server["online/server.py<br/>Offer / Answer / ICE Relay"]
    Server -->|WebRTC Handshake| Session
    Session -->|60 Hz Simulation| Sim["MatchSim & Motion<br/>Authoritative Rules & Physics"]
    Sim -->|30 Hz Delta Snapshots<br/>34 B/player + RPC Events| Codec["PacketCodec v1"]
    Codec -->|Snapshots + 200 ms Deadlines| View["WorldView / BuddyView / ExplosionView / PartyAudio<br/>Procedural Presentation & 20 Hz Replay"]
```

### Technology Stack

| Layer | Technology / Details |
| :--- | :--- |
| **Game Engine & Language** | Godot Engine `4.3` (`Mobile` & `gl_compatibility` renderers), strongly typed GDScript |
| **3D Art & Audio** | Procedural capsule/mesh rigs, `toon.gdshader`, `outline.gdshader`, `water.gdshader`, synthesized `AudioStreamGenerator` audio, single palette (`game/scripts/theme_colors.gd`) |
| **LAN Transport** | `ENetMultiplayerPeer` (UDP `47778`), `PacketPeerUDP` `BB1` discovery (UDP `47777`), `RoomCode` Base32+checksum encoder |
| **Online Transport** | `WebRTCMultiplayerPeer` via `godotengine/webrtc-native` `1.2.2` + Python `websockets` signaling (`online/server.py`) + Caddy TLS proxy (`online/compose.yaml`) |
| **Android Native Bridge** | Custom Godot v2 Java plugin (`BuddyLan.java`, `DeviceStatus.java`, `BuddyLogProvider.java`) compiled via Gradle export |
| **Testing & QA** | `GUT 9.3.0`, `gdtoolkit 4.5.0` (`gdformat`, `gdlint`), `tools/color_lint.py` (WCAG AA contrast), Python multi-process impaired UDP simulator (`tools/net_sim.py`), GitHub Actions + Pages |

### Repository Layout

```text
bomb-buddies/
├── .github/workflows/build.yml   # CI: lint, GUT, 6-process ENet, dual APK export, prerelease & Pages
├── build_apk.sh                  # One-command Linux/WSL2 bootstrap + dual signed debug APK builder
├── docs/
│   ├── branding/                 # Original BOMB BUDDIES SVG & PNG logo and banner assets
│   ├── architecture/online.md    # Operator guide for WSS signaling, Caddy/Docker & STUN/TURN
│   ├── screenshots/              # 55 Godot-rendered UI PNGs across 5 aspect ratios
│   ├── index.html                # GitHub Pages landing site
│   ├── gameplay.png              # 1280×720 live 3D Candy Island gameplay render
│   └── gameplay.gif              # 60-frame animated desktop gameplay capture
├── game/
│   ├── project.godot             # Godot 4.3 project config & autoloads (Diagnostics, Profile)
│   ├── export_presets.cfg        # Android arm64 export configuration (minSdk 26, targetSdk 34)
│   ├── android_plugin/           # Java LAN multicast lock, DHCP gateway, device metrics & FileProvider
│   ├── scenes/main.tscn          # Root game scene
│   ├── scripts/                  # Authoritative sim, netcode, controls, UI, replay & procedural views
│   ├── shaders/                  # Custom toon, outline & water GLSL shaders
│   └── tests/                    # GUT unit suites, mode/netcode/layout/visual/climb-native tests
├── online/                       # Python WSS signaling server, unit tests, Dockerfile & Compose stack
├── tests/                        # Multi-process ENet, WebRTC & reconnect integration harnesses + logs
└── tools/                        # Check runner, color contrast linter, APK validator, net simulator
```

---

## Installation and Desktop Development

### Prerequisites

- **[Godot Engine 4.3](https://godotengine.org/download/archive/4.3-stable/)** (`4.3.stable` standard build)
- **Python 3.12+** (tested on 3.12 and 3.14; `Pillow` for rendering/GIF helpers, `websockets` for signaling)
- *(Optional for linting)* `python -m pip install gdtoolkit==4.5.0`

### Run on Desktop (Windows, Linux, macOS)

1. **Clone the repository:**
   ```sh
   git clone https://github.com/Gokul-Vinayagam/bomb-buddies.git
   cd bomb-buddies
   ```
2. **Install the pinned native WebRTC extension** *(required before opening in desktop Godot if using the ONLINE transport)*:
   ```sh
   python tools/install_webrtc.py
   ```
3. **Launch in Godot:** Open `game/project.godot` in Godot 4.3+ and press **Run (`F5`)**.
   - You can also launch directly from CLI with flags such as `--solo`, `--host`, `--join=<ip_or_code>`, `--mode=<0..5>`, and `--arena=<0..2>`:
     ```sh
     godot --path game -- --solo --mode=0 --arena=0
     ```

### Run Verification & Local Test Tools

```sh
# 1. Palette ownership & WCAG AA contrast verification (works cross-platform with Python)
python tools/color_lint.py

# 2. Signaling server unit tests (requires: python -m pip install -r online/requirements.txt)
python -m unittest discover -s online -p "test_*.py" -v

# 3. Full check suite (Linux/macOS/WSL2 with Godot 4.3 & gdtoolkit==4.5.0)
./tools/check.sh

# 4. Six-process impaired LAN integration match (80 ms RTT, ±10 ms jitter, 5% packet loss)
python tests/integration.py --godot /path/to/godot --stress --room-code --output build/reports/network.json

# 5. Standalone UDP network impairment proxy
python tools/net_sim.py --listen 48000 --target 127.0.0.1:47778 --rtt 80 --jitter 10 --loss 0.05
```

---

## Android APK Downloads

Pre-built Android APKs are published under **[GitHub Releases (`v0.4.0-dev`)](https://github.com/Gokul-Vinayagam/bomb-buddies/releases/tag/v0.4.0-dev)** and on the **[GitHub Pages site](https://gokul-vinayagam.github.io/bomb-buddies/)** *(compiled `.apk` binaries are kept in GitHub Releases rather than committed to the Git source tree per `.gitignore` and `CONTRIBUTING.md`)*.

| Variant | Renderer | Download | Size | SHA256 (`tests/results/v0.4/apk-sha256.txt`) |
| :--- | :--- | :--- | :---: | :--- |
| **Mobile** | Vulkan (`mobile`) | [`BombBuddies-v0.4-Mobile.apk`](https://github.com/Gokul-Vinayagam/bomb-buddies/releases/download/v0.4.0-dev/BombBuddies-v0.4-Mobile.apk) | `28.4 MB` | `7a0564536ab2446390e7a5c5166865caedde7bfc3c892b3cb8edc113eb7a6980` |
| **Compatibility** | OpenGL ES 3 (`gl_compatibility`) | [`BombBuddies-v0.4-Compatibility.apk`](https://github.com/Gokul-Vinayagam/bomb-buddies/releases/download/v0.4.0-dev/BombBuddies-v0.4-Compatibility.apk) | `28.4 MB` | `61a9a9c904f7f6b842a9570a97f2c082600b5418ddfc99aa7a9900b06a171f93` |

- **Requirements & Signing:** Android `8+` (`minSdk 26`), `arm64-v8a`, development v2 signature (`org.bombbuddies.party` — install one variant at a time; uninstall before switching between local/release and CI builds). Checksums: [`SHA256SUMS.txt`](https://github.com/Gokul-Vinayagam/bomb-buddies/releases/download/v0.4.0-dev/SHA256SUMS.txt).
- **Latest CI Builds:** View all automated prereleases on the **[Releases page](https://github.com/Gokul-Vinayagam/bomb-buddies/releases)**. Physical Android hardware verification remains **unverified** ([PHONE_TEST_PROTOCOL.md](PHONE_TEST_PROTOCOL.md)).

---

## Android APK Build

> [!NOTE]
> **Windows Developers:** `build_apk.sh` is a Bash script designed for **Linux** or **Windows Subsystem for Linux (WSL2)**. On Windows without WSL2, you can inspect CI artifacts from GitHub Actions runs.

From the repository root on **Linux or WSL2** (requires `python3` 3.12+, `curl`/`unzip`, internet access on first run, and several GB of disk space for cached SDK/templates):

```sh
./build_apk.sh
```

What `build_apk.sh` performs automatically:
1. Installs the SHA-256 pinned `webrtc-native 1.2.2` extension (`tools/install_webrtc.py`).
2. Bootstraps **Godot 4.3**, **Android export templates**, **OpenJDK 17**, and **Android SDK/NDK** tools into `.cache/` *(reuse existing installations via `GODOT`, `JAVA_HOME`, `ANDROID_HOME`, or `GODOT_TEMPLATES`)*.
3. Prepares the `BuddyLan` / `BuddyLogProvider` Android plugin (`tools/prepare_android.py`) and generates a local debug keystore (`.cache/debug.keystore`).
4. Exports and `apksigner`-verifies both `< 80 MB` Android 8+ `arm64-v8a` APKs:
   - `build/BombBuddies.apk` — **Vulkan Mobile** renderer
   - `build/BombBuddies-Compatibility.apk` — **OpenGL Compatibility** renderer (`tools/export_compat.py`)

### Install on an Android Device

```sh
adb install -r build/BombBuddies.apk
```

*Both renderer variants share package ID `org.bombbuddies.party` and cannot be installed simultaneously. CI builds use an ephemeral debug keystore; switching between local debug builds and CI APKs requires uninstalling the previous APK first. Production signing and Google Play release are outside this development build.*

---

## Verification and Roadmap

### Recorded Verification Status (v0.4.0-dev)

| Check / Gate | Status | Evidence & Scope |
| :--- | :---: | :--- |
| Format, Lint, Palette & WCAG AA Contrast | ✅ **PASS** | `gdformat`, `gdlint`, `color_lint.py`, profile/codec tests (incl. `1,270` room-code round trips) — [TEST_RESULTS.md](TEST_RESULTS.md) |
| GUT Unit & Gameplay Suite | ✅ **PASS** | `37` tests / `334` assertions (`test_mobile`, `test_online`, `test_readiness`, `test_rules`) |
| Pure Simulation & Layout Matrix | ✅ **PASS** | `18` mode/arena simulations; `55` layouts (`5` aspect ratios × `11` screens) |
| Chained Climb Physics & Impaired LAN | ✅ **PASS** | Native 6-player summits on all 3 arenas; 6-process impaired ENet climb summit at tick `1449`; all 6 LAN modes (`157,301` packets, `4.84%` synthetic drops) + reconnect/host-loss |
| Signaling Async Protocol Tests | ✅ **PASS** | Malformed input, 6-peer caps, role routing, late ICE, reconnect & host-loss (`online/test_server.py`) |
| Signed Android APK Exports & Smoke | ✅ **PASS** | Mobile (`28,352,567 B`) & Compatibility (`28,352,435 B`), v2 signatures, arm64 WebRTC `.so`, Java bridge, exported-resource desktop smoke |
| Native 6-Process WebRTC Loopback | ✅ **PASS (CI)** | Passes in CI (`tests/online_integration.py`: signaling, ICE, DTLS data channels & winner agreement on loopback); internet/TURN remains unverified |
| **Physical Android Hardware Gates** | ⏳ **OPEN** | Installation, 6-phone offline hotspot, multicast lock, sustained 60 FPS/thermal/battery, touch & sharing remain **UNVERIFIED** |

### Project Roadmap

- [x] **v0.1 – v0.2:** Procedural lobby/profile, 6 modes, 3 arenas, 6 bomb types, ENet LAN authority, discovery & mobile hardening.
- [x] **v0.3-dev:** Coordinated Chained Climb summit recovery, Android diagnostics/FileProvider bridge, cosmetics & trails, puzzle panels, scene replay, custom drag touch editor, dual APK variants.
- [x] **v0.4-dev (Current):** Configurable `wss://` signaling server, `webrtc-native 1.2.2` transport integration, Docker/Caddy operator templates, and public GitHub Actions CI verification (tests, 6-process WebRTC loopback & dual APK exports).
- [ ] **Next — Live Internet & TURN Verification:** Validate real multi-network WebRTC connectivity and forced TURN relay using an operator-hosted WSS/TURN service.
- [ ] **Release Gate — Physical Android Hardware Certification:** Execute the full 9-part [PHONE_TEST_PROTOCOL.md](PHONE_TEST_PROTOCOL.md) across 6 physical Android devices before removing the `v0.4.0-dev` pre-release gate.
- [ ] **Production Readiness:** Operator-managed WSS/TURN deployment, release signing keys, and post-playtest balance tuning.

---

## Documentation and Community

| Document | Purpose |
| :--- | :--- |
| [docs/README.md](docs/README.md) | Documentation directory index (`docs/` site, branding, screenshots, architecture) |
| [docs/architecture/online.md](docs/architecture/online.md) | WebRTC architecture, WSS signaling, Docker/Caddy & TURN operator setup |
| [ACCEPTANCE.md](ACCEPTANCE.md) | Detailed capability matrix, limits, and release approval blockers |
| [TEST_RESULTS.md](TEST_RESULTS.md) | Measured `v0.4.0-dev` desktop, network, and APK build results |
| [PHONE_TEST_PROTOCOL.md](PHONE_TEST_PROTOCOL.md) | Step-by-step physical 6-phone hardware verification protocol |
| [PHASE_REPORTS.md](PHASE_REPORTS.md) | Chronological engineering logs across v0.3 and v0.4 phases |
| [V04_CHECKLIST.md](V04_CHECKLIST.md) | Current v0.4 development checklist |
| [CHANGELOG.md](CHANGELOG.md) | Release and milestone history |
| [AGENTS.md](AGENTS.md) | Engineering rules (typed GDScript, centralized palette, authority boundaries) |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Contribution workflow, verification standards, and PR expectations |
| [SECURITY.md](SECURITY.md) | Vulnerability reporting and credential safety policy |
| [THIRD_PARTY.md](THIRD_PARTY.md) | Upstream dependency notices and licenses |

### Contributing

Contributions that preserve all six game modes, both transports (LAN ENet + WebRTC), host-authoritative rules, and the centralized palette (`game/scripts/theme_colors.gd`) are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) and [AGENTS.md](AGENTS.md) before opening a pull request, and report test evidence honestly without mislabeling desktop or simulated tests as physical Android results.

---

## License and Attribution

- **Source Code & Original Procedural Assets:** Licensed under the **[MIT License](LICENSE)** — Copyright (c) 2026 BOMB BUDDIES contributors.
- **Original Assets:** All 3D character/arena geometry, shaders, UI themes, synthesized sound effects, and branding graphics (`game/icon.svg`, `docs/branding/`) are original procedural or vector assets created for this repository.
- **Third-Party Software:** Built with **Godot Engine 4.3** (MIT), tested with **GUT 9.3.0** (`game/addons/gut/`, MIT — excluded from game exports), formatted/linted with **gdtoolkit 4.5.0** (MIT), and uses official **godotengine/webrtc-native 1.2.2** (MIT + upstream libdatachannel/mbedTLS/usrsctp notices). Full details are listed in [THIRD_PARTY.md](THIRD_PARTY.md).
