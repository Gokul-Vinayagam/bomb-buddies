extends Node

var failures: Array[String] = []
var output := "user://screenshots"
@onready var root: Window = get_tree().root


func _ready() -> void:
	call_deferred("run")


func run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshots="):
			output = arg.trim_prefix("--screenshots=")
	DirAccess.make_dir_recursive_absolute(output)
	var menu := MenuUI.new()
	root.add_child(menu)
	for size: Vector2i in [
		Vector2i(1280, 720),
		Vector2i(1440, 720),
		Vector2i(1600, 720),
		Vector2i(1680, 720),
		Vector2i(1024, 768)
	]:
		root.size = size
		for screen: String in [
			"lobby",
			"settings",
			"customize",
			"game",
			"touch",
			"warning",
			"timing",
			"wiring",
			"fuses",
			"onboarding",
			"online"
		]:
			var overlay: RepairPanel
			match screen:
				"timing", "wiring", "fuses":
					menu.match_hud(4)
					overlay = RepairPanel.new()
					menu.add_child(overlay)
					overlay.build(["timing", "wiring", "fuses"].find(screen), 0)
				"online":
					menu.online_settings()
				"onboarding":
					menu.onboarding()
				"lobby":
					menu.lobby()
				"settings":
					menu.settings()
				"customize":
					menu.customize()
				"touch":
					menu.touch_settings()
				"warning":
					menu.lobby()
					menu.show_issue(
						"Android multicast lock unavailable. Use a room code or local IP."
					)
				"game":
					menu.match_hud(0)
					menu.content.add_child(PartyControls.new())
			for frame: int in range(6):
				await get_tree().process_frame
			check(menu.shell, root.get_visible_rect(), "%dx%d %s" % [size.x, size.y, screen])
			if is_instance_valid(overlay):
				check(overlay, root.get_visible_rect(), screen)
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(
					output.path_join("%dx%d-%s.png" % [size.x, size.y, screen])
				)
			if is_instance_valid(overlay):
				overlay.queue_free()
	menu.queue_free()
	await get_tree().process_frame
	if not failures.is_empty():
		for failure: String in failures:
			printerr(failure)
		get_tree().quit(1)
	else:
		print("PASS 55 layouts: five aspect ratios × eleven screens; bounds and sibling overlap")
		get_tree().quit()


func check(node: Node, viewport: Rect2, context: String, scrolling: bool = false) -> void:
	if node is Control:
		var control: Control = node
		if not control.is_visible_in_tree():
			return
		var rect := control.get_global_rect()
		if control is BaseButton or control is Label or control is LineEdit or control is HSlider:
			if (
				(not scrolling and not viewport.grow(1).encloses(rect))
				or (
					scrolling
					and (
						rect.position.x < viewport.position.x - 1 or rect.end.x > viewport.end.x + 1
					)
				)
			):
				failures.append("CLIPPED %s %s %s" % [context, control.name, rect])
	if node is BoxContainer or node is GridContainer:
		var children := node.get_children()
		for index: int in range(children.size()):
			if not children[index] is Control or not children[index].visible:
				continue
			for other: int in range(index + 1, children.size()):
				if children[other] is Control and children[other].visible:
					if (
						children[index].size.x > 2
						and children[index].size.y > 2
						and children[other].size.x > 2
						and children[other].size.y > 2
						and children[index].get_global_rect().grow(-1).intersects(
							children[other].get_global_rect().grow(-1)
						)
					):
						failures.append("OVERLAP %s %s" % [context, node.name])
	for child: Node in node.get_children():
		check(child, viewport, context, scrolling or node is ScrollContainer)
