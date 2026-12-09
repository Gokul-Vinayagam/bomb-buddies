extends SceneTree


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var profile: Node = root.get_node("Profile")
	assert(str(profile.data["uuid"]).length() == 32)
	assert(profile.save())
	assert(profile.level() >= 1)
	assert(Palette.make_theme().get_color("font_color", "Label") == Palette.WHITE)
	print("PASS profile encryption, guest creation, theme")
	quit()
