extends SceneTree


func _initialize() -> void:
	for mode: int in range(6):
		for arena: int in range(3):
			var sim := MatchSim.new()
			sim.setup(mode, arena)
			for frame: int in range(5401):
				if sim.over:
					break
				var inputs: Array[int] = []
				for slot: int in range(6):
					inputs.append(BuddyBot.input(sim, slot))
				sim.step(inputs)
				assert(sim.bombs.size() <= 24)
				for p: Dictionary in sim.players:
					assert(Vector3(p["p"]).is_finite())
			assert(sim.over)
			assert(sim.tick <= 5400)
			print("PASS mode=%d arena=%d end=%d winner=%d" % [mode, arena, sim.tick, sim.winner])
	var hot := MatchSim.new()
	hot.setup(1, 0)
	hot.players[1]["p"] = hot.players[0]["p"]
	hot.step_hot_bomb()
	assert(hot.carrier == 1)
	hot.fuse = 1
	hot.step_hot_bomb()
	assert(not bool(hot.players[1]["alive"]))
	var capture := MatchSim.new()
	capture.setup(5, 0)
	capture.players[0]["p"] = Vector3(7.5, 0, 0)
	capture.step_capture()
	assert(capture.flags[1] == 0)
	capture.players[0]["p"] = Vector3(-7.5, 0, 0)
	capture.step_capture()
	assert(capture.scores[0] == 1)
	var social := MatchSim.new()
	social.setup(4, 0)
	social.task_progress = 18
	social.step_saboteur([0, 0, 0, 0, 0, 0])
	assert(social.over and social.winner != social.saboteur)
	print("PASS tag transfer, hot elimination, flag capture, crew win")
	quit()
