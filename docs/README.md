# BOMB BUDDIES Documentation Hub

Welcome to the documentation directory for **BOMB BUDDIES (`v0.4.0-dev`)**.

## Contents of `docs/`

| Path | Description |
| :--- | :--- |
| [index.html](index.html) | Static landing page deployed to GitHub Pages via `.github/workflows/build.yml` |
| [style.css](style.css) | Stylesheet matching `game/scripts/theme_colors.gd` palette |
| [architecture/online.md](architecture/online.md) | WebRTC architecture, WSS signaling protocol, and Docker/Caddy/TURN operator setup |
| [branding/](branding/) | Original BOMB BUDDIES vector & PNG logo (`logo.svg`, `logo.png`) and README hero banner (`banner.svg`, `banner.png`) |
| [gameplay.png](gameplay.png) | Genuine 1280×720 live Godot Compatibility gameplay render |
| [gameplay.gif](gameplay.gif) | 60-frame (4 s @ 15 fps) desktop gameplay animation |
| [screenshots/](screenshots/) | 55 genuine UI layout PNGs across 5 aspect ratios (`1024×768`, `1280×720`, `1440×720`, `1600×720`, `1680×720`) |

## Project Root Documentation

- [README](../README.md) — Project overview, modes, controls, multiplayer, architecture, and build instructions
- [Acceptance Matrix](../ACCEPTANCE.md) — Current implementation status, external requirements, and release blockers
- [Test Results](../TEST_RESULTS.md) — Recorded desktop, network, and APK export verification logs
- [Phone Test Protocol](../PHONE_TEST_PROTOCOL.md) — 9-part physical Android hardware verification guide
- [Phase Reports](../PHASE_REPORTS.md) — Detailed engineering logs across v0.3 and v0.4
- [Android Bridge](../game/android_plugin/README.md) — Java `BuddyLan` multicast/gateway and `BuddyLogProvider` diagnostics bridge
- [Engineering Rules](../AGENTS.md) — Code style, authority separation, and palette rules
- [Contributing](../CONTRIBUTING.md) & [Security](../SECURITY.md) — PR workflow and responsible disclosure guidelines
- [Third-Party Notices](../THIRD_PARTY.md) & [MIT License](../LICENSE) — Licensing and dependency inventory
