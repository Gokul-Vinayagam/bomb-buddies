extends SceneTree


func _initialize() -> void:
	var sim := MatchSim.new()
	sim.setup(0, 0)
	sim.duration = 100000
	var start := Time.get_ticks_usec()
	var samples := 0
	for frame: int in range(10000):
		if sim.over:
			sim = MatchSim.new()
			sim.setup(0, 0)
			sim.duration = 100000
		var inputs: Array[int] = []
		for slot: int in range(6):
			inputs.append(BuddyBot.input(sim, slot))
		sim.step(inputs)
		if frame % 2 == 0:
			PacketCodec.encode(sim, frame, {})
		samples += 1
	var average := (Time.get_ticks_usec() - start) / float(samples) / 1000.0
	var memory := OS.get_static_memory_usage() / 1048576.0
	print("BENCHMARK desktop headless sim+codec mean_ms=%.4f memory_mib=%.2f" % [average, memory])
	assert(average < 16.67)
	assert(memory < 256)
	quit()
