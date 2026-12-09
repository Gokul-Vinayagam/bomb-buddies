extends Node


func _ready() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	add_child(game)
	game.auto_test = true
	game.start_local(0, 0, true)
	for frame: int in range(100):
		await get_tree().process_frame
	game.world.boom({"p": Vector3(0, 1, 0), "type": 4})
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var output := "user://gameplay.png"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--image="):
			output = arg.trim_prefix("--image=")
	get_viewport().get_texture().get_image().save_png(output)
	print("PASS rendered arena and explosion")
	get_tree().quit()
