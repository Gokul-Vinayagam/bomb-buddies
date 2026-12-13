# BOMB BUDDIES engineering rules
Use typed Godot 4 GDScript. Keep simulation authoritative and presentation separate.
All authored colors belong in game/scripts/theme_colors.gd. UI must use Containers.
Never trust a peer-supplied slot, score, elapsed time or world state.
Run tools/check.sh before commits. Report unavailable hardware checks honestly.
Never commit signing secrets, downloaded SDKs or generated import caches.

For v0.3, preserve BB1 discovery, codec v1 and existing RPC signatures; test malformed input and reconnect boundaries.
Keep v0.2 evidence immutable. Record each phase and commit only after tools/check.sh passes.
A Chained Climb timeout is a failure; require all six players to reach the summit.
Never label desktop or Android-build tests as real-device tests. Release remains blocked without phone measurements.
Phase 8 / WebRTC is authorized by the v0.4 request. Preserve LAN as a separate transport. Diagnostics must exclude persistent personal/network identifiers.

Keep renderer variants independently exported and validate their packaged settings. A failed network summit cannot be accepted based on a native-only simulation pass. Never run ENet harnesses concurrently on the same ports.
