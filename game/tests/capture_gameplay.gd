extends SceneTree


func _initialize() -> void:
	call_deferred("capture")


func capture() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	root.add_child(game)
	game.auto_test = true
	game.start_local(0, 0, true)
	game.sim.bombs[0]["fuse"] = 90
	var directory := "user://gif-frames"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):
			directory = arg.trim_prefix("--frames=")
	DirAccess.make_dir_recursive_absolute(directory)
	for frame: int in range(240):
		await process_frame
		if frame % 4 == 0:
			await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			picture.resize(640, 360, Image.INTERPOLATE_LANCZOS)
			assert(picture.save_png(directory.path_join("%03d.png" % (frame / 4))) == OK)
	game.leave()
	game.queue_free()
	await create_timer(0.3).timeout
	print("PASS 60 actual rendered gameplay frames; scripted bot scenario, 4 seconds at 15 fps")
	quit()
