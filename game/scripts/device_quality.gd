class_name DeviceQuality
extends RefCounted


static func apply(viewport: Viewport) -> String:
	var profile: Node = Engine.get_main_loop().root.get_node("Profile")
	var choice: String = profile.data["quality"]
	if choice == "Auto":
		choice = "Low" if OS.get_processor_count() <= 4 else "Medium"
		if OS.get_name() != "Android":
			choice = "High"
	viewport.scaling_3d_scale = 0.7 if choice == "Low" else (0.85 if choice == "Medium" else 1.0)
	viewport.msaa_3d = Viewport.MSAA_DISABLED if choice == "Low" else Viewport.MSAA_2X
	Engine.max_fps = 30 if choice == "Low" else 60
	return choice
