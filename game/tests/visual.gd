extends Node


func _ready() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	add_child(game)
	game.auto_test = true
	game.set_physics_process(false)
	game.start_local(0, 0, true)
	game.sim.players[0]["v"] = Vector3(4, 0, 0)
	game.sim.players[1]["v"] = Vector3(0, 6, 0)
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
	game.world.boom({"p": game.world.buddies[0].position, "type": 5, "final": true})
	for frame: int in range(12):
		await get_tree().physics_frame
	assert(game.world.ragdolls.has(0))
	var doll: BuddyRagdoll = game.world.ragdolls[0]
	assert(doll.bodies.size() == 5)
	for body: RigidBody3D in doll.bodies:
		assert(body.position.is_finite())
	var pose_replay := PartyReplay.new()
	pose_replay.record(0.05, game.sim, game.world)
	pose_replay.record(0.05, game.sim, game.world)
	var recorded_pose: Transform3D = pose_replay.frames[0]["ragdolls"][0][0]
	game.world.finish_effects()
	pose_replay.start()
	pose_replay.advance(0.0, game.world)
	assert(game.world.ragdolls[0].bodies[0].transform.is_equal_approx(recorded_pose))
	assert(game.world.ragdolls[0].bodies[0].freeze)
	game.world.finish_effects()
	assert(game.world.buddies[0].body.visible)
	assert(game.world.ragdolls.is_empty())
	var replay := PartyReplay.new()
	replay.record(0.05, game.sim, game.world)
	replay.event({"kind": "boom", "p": game.world.buddies[0].position, "type": 5})
	replay.record(0.05, game.sim, game.world)
	replay.record(0.05, game.sim, game.world)
	replay.start()
	var authority_tick: int = game.sim.tick
	replay.advance(0.1, game.world)
	assert(replay.state.bombs.size() == game.sim.bombs.size())
	assert(game.sim.tick == authority_tick)
	replay.advance(0.1, game.world)
	assert(not replay.playing)
	game.world.finish_effects()
	for style: int in range(1, 4):
		var trail := CosmeticTrail.new()
		game.world.add_child(trail)
		trail.build(style)
		assert(trail.pieces.size() == 12)
		for budget: int in [4, 8, 12]:
			trail.budget = budget
			for step: int in range(15):
				trail.sample(Vector3(step, 1, 0), true, 0.07)
				await get_tree().process_frame
			for index: int in range(budget, 12):
				assert(not trail.pieces[index].visible)
		trail.sample(Vector3.ZERO, false, 1.0)
		for piece: MeshInstance3D in trail.pieces:
			assert(not piece.visible)
		trail.queue_free()
	var quality := DeviceQuality.new()
	for level: int in range(3):
		quality.level = level
		quality.apply(get_viewport(), game.world)
		assert(game.world.explosions[0].particles.amount == DeviceQuality.PARTICLES[level])
		assert(game.world.sun.shadow_enabled == (level > 0))
	for mode: int in range(1, 6):
		game.leave()
		await get_tree().process_frame
		game.start_local(mode, mode % 3, true)
		for frame: int in range(30):
			await get_tree().process_frame
		if mode == 2:
			assert(game.rope.joints.size() == 20)
			assert(game.world.rope_segments.size() == 20)
	print("PASS six rendered modes, replay poses, three trails and three quality budgets")
	game.leave()
	game.queue_free()
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()
