class_name BuddyAppearance
extends RefCounted


static func sanitize(value: Dictionary) -> Dictionary:
	var result := {
		"hat": clampi(int(value.get("hat", 0)), 0, 3),
		"color": clampi(int(value.get("color", 0)), 0, 5),
		"face": clampi(int(value.get("face", 0)), 0, 2)
	}
	if value.has("trail"):
		result["trail"] = clampi(int(value["trail"]), 0, 3)
	return result


static func local() -> Dictionary:
	var profile: Node = Engine.get_main_loop().root.get_node("Profile")
	return sanitize(profile.data)
