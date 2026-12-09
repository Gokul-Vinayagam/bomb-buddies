# BOMB BUDDIES engineering rules
Use typed Godot 4 GDScript. Keep simulation authoritative and presentation separate.
All authored colors belong in game/scripts/theme_colors.gd. UI must use Containers.
Never trust a peer-supplied slot, score, elapsed time or world state.
Run tools/check.sh before commits. Report unavailable hardware checks honestly.
Never commit signing secrets, downloaded SDKs or generated import caches.
