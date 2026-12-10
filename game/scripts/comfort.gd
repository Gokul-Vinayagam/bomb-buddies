class_name Comfort
extends RefCounted


static func enabled(key: String, fallback: bool = true) -> bool:
	var profile: Node = Engine.get_main_loop().root.get_node_or_null("Profile")
	return bool(profile.data.get(key, fallback)) if profile != null else fallback


static func haptic(duration: int) -> void:
	if enabled("haptics"):
		Input.vibrate_handheld(duration)


static func safe_margins(safe: Rect2i, screen: Vector2i, viewport: Vector2) -> Vector4:
	if screen.x <= 0 or screen.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4(20, 20, 20, 20)
	var scale := viewport / Vector2(screen)
	return Vector4(
		maxf(0, safe.position.x * scale.x) + 20,
		maxf(0, safe.position.y * scale.y) + 20,
		maxf(0, (screen.x - safe.end.x) * scale.x) + 20,
		maxf(0, (screen.y - safe.end.y) * scale.y) + 20
	)
