# Contributing to BOMB BUDDIES

Thank you for helping improve **BOMB BUDDIES**. Please review [AGENTS.md](AGENTS.md), [ACCEPTANCE.md](ACCEPTANCE.md), and [TEST_RESULTS.md](TEST_RESULTS.md) before making changes.

## Engineering Standards

- **Preserve Core Capabilities:** Retain all six game modes and both multiplayer transports (offline LAN ENet and online native WebRTC).
- **Authoritative Separation:** Keep gameplay decisions (`MatchSim`, `PartySession`) strictly host-authoritative and separate from presentation (`WorldView`, `BuddyView`, `ExplosionView`, `PartyAudio`). Never trust peer-supplied slots, scores, elapsed time, or world state.
- **Centralized Palette & Layouts:** All authored colors belong in `game/scripts/theme_colors.gd`. UI screens must use Godot `Container` nodes and respect Android safe areas.
- **Typed GDScript:** Use Godot 4.3 static types throughout `game/scripts` and `game/tests`.

## Verification Before Submitting

1. Run the verification suite before committing:
   ```sh
   tools/check.sh
   ```
2. Add focused regressions for any changed gameplay, UI, or networking behavior.
3. Networking changes also require running actual multi-process harnesses:
   ```sh
   python tests/integration.py --godot /path/to/godot --stress --room-code --output build/reports/network.json
   python tests/reconnect.py
   python -m unittest discover -s online -p "test_*.py" -v
   ```
4. Build and validate **both** Android APK renderer variants (`./build_apk.sh` and `tools/test_apk_contents.py`) whenever changing runtime, plugin, or export dependencies.

## Submission & Honesty Rules

- **Never commit** signing keys, credentials, personal diagnostic exports, `.cache/` SDK downloads, or built APKs.
- Submit focused commits and a Pull Request explaining the behavioral change and exact validation performed.
- **Report evidence honestly:** State exact test commands, observed results, and what remains unverified. Never label loopback runs, desktop emulation, or APK resource checks as physical Android device evidence.
- **Licensing:** The existing [MIT License](LICENSE) is retained unchanged; bundled dependencies retain their own upstream notices in [THIRD_PARTY.md](THIRD_PARTY.md).
