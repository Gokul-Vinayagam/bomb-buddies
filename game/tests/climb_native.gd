extends SceneTree


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	for arena: int in range(3):
		var sim := MatchSim.new()
		sim.setup(2, arena, 6)
		var rope := RopeRig.new()
		root.add_child(rope)
		rope.build(sim.players, true)
		var maximum_span := 0.0
		for tick: int in range(5400):
			await physics_frame
			var inputs: Array[int] = []
			for slot: int in range(6):
				inputs.append(BuddyBot.input(sim, slot))
			rope.pull(sim.players)
			sim.step(inputs)
			rope.follow(sim.players)
			for body: RigidBody3D in rope.anchors + rope.links:
				if not body.position.is_finite() or not body.linear_velocity.is_finite():
					push_error("Nonfinite native rope state")
					quit(1)
					return
			for span: int in range(5):
				maximum_span = maxf(
					maximum_span,
					rope.anchors[span].position.distance_to(rope.anchors[span + 1].position)
				)
			if sim.over:
				break
		var minimum := INF
		for player: Dictionary in sim.players:
			minimum = minf(minimum, Vector3(player["p"]).y)
			if not bool(player["ground"]):
				push_error("Summit requires landing, not crossing in midair")
				quit(1)
				return
		if sim.winner != 0 or sim.tick >= 5400 or minimum < 27.1 or maximum_span > 8.0:
			push_error("Native climb failed: timeout, missing summit or overstretched rope")
			quit(1)
			return
		print(
			(
				"PASS native six-player summit arena=%d tick=%d min_y=%.3f max_span=%.3f bodies=%d joints=%d"
				% [
					arena,
					sim.tick,
					minimum,
					maximum_span,
					rope.anchors.size() + rope.links.size(),
					rope.joints.size()
				]
			)
		)
		rope.queue_free()
		await process_frame
	quit()
