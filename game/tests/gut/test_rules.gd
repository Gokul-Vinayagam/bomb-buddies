extends GutTest


func test_quantization_and_delta_loss_recovery() -> void:
	var sim := MatchSim.new()
	sim.setup(0, 0)
	sim.tick = 2
	var full := PacketCodec.encode(sim, 1, {})
	var first := PacketCodec.decode(full, {})
	assert_eq(first["players"].size(), 6)
	assert_lt(Vector3(first["players"][1]["p"]).distance_to(sim.players[1]["p"]), 0.009)
	sim.tick = 4
	var delta := PacketCodec.encode(sim, 2, first)
	assert_lt(delta.size(), full.size())
	assert_true(PacketCodec.decode(delta, {}).is_empty())
	assert_false(PacketCodec.decode(delta, {2: first}).is_empty())
	sim.tick = 60
	assert_false(PacketCodec.decode(PacketCodec.encode(sim, 30, {}), {}).is_empty())


func test_prediction_replay_matches_authority() -> void:
	var sim := MatchSim.new()
	sim.setup(0, 0)
	var predicted: Dictionary = sim.players[0].duplicate(true)
	var history: Array[int] = []
	var surfaces := ArenaMap.platforms(0, 0, 0)
	for tick: int in range(20):
		var bits := Motion.pack(Vector2(0.5, -0.25), Motion.JUMP_BIT if tick == 3 else 0)
		history.append(bits)
		Motion.step(predicted, bits, surfaces)
		if tick < 12:
			Motion.step(sim.players[0], bits, surfaces)
	var reconciled: Dictionary = sim.players[0].duplicate(true)
	for tick: int in range(12, 20):
		Motion.step(reconciled, history[tick], surfaces)
	assert_lt(Vector3(predicted["p"]).distance_to(reconciled["p"]), 0.0001)


func test_ice_bomb_freezes_and_mega_has_wider_radius() -> void:
	var sim := MatchSim.new()
	sim.setup(0, 0)
	sim.players[0]["p"] = Vector3.ZERO
	sim.explode({"id": 100, "p": Vector3(2, 0.7, 0), "type": 2})
	assert_eq(sim.players[0]["ice"], 180)
	sim.players[0]["impulse"] = Vector3.ZERO
	sim.explode({"id": 101, "p": Vector3(4.5, 0.7, 0), "type": 0})
	assert_eq(sim.players[0]["impulse"], Vector3.ZERO)
	sim.explode({"id": 102, "p": Vector3(4.5, 0.7, 0), "type": 5})
	assert_gt(Vector3(sim.players[0]["impulse"]).length(), 0.0)


func test_no_double_capture_or_double_elimination() -> void:
	var sim := MatchSim.new()
	sim.setup(5, 0)
	sim.players[0]["p"] = Vector3(7.5, 0, 0)
	sim.step_capture()
	sim.players[0]["p"] = Vector3(-7.5, 0, 0)
	sim.step_capture()
	sim.step_capture()
	assert_eq(sim.scores[0], 1)
	sim.eliminate(0)
	sim.eliminate(0)
	var eliminations := 0
	for event: Dictionary in sim.events:
		eliminations += int(str(event["kind"]) == "eliminated")
	assert_eq(eliminations, 1)


func test_replay_is_bounded() -> void:
	var replay := PartyReplay.new()
	var sim := MatchSim.new()
	sim.setup(0, 0)
	var world := WorldView.new()
	add_child_autofree(world)
	world.camera = Camera3D.new()
	world.add_child(world.camera)
	for tick: int in range(500):
		replay.record(0.05, sim, world)
	assert_eq(replay.frames.size(), PartyReplay.CAPACITY)


func test_room_codes_cover_private_networks() -> void:
	assert_eq(RoomCode.decode(RoomCode.encode("192.168.43.42")), "192.168.43.42")
	assert_eq(RoomCode.decode(RoomCode.encode("10.55.6.7")), "10.55.6.7")
	assert_eq(RoomCode.decode("OOPS"), "")


func test_dropped_tap_is_recovered_without_repeating_acknowledged_tap() -> void:
	var recent := PackedInt32Array([Motion.JUMP_BIT, 0])
	assert_true(bool(Motion.recover_actions(3, 1, 0, recent) & Motion.JUMP_BIT))
	assert_eq(Motion.recover_actions(3, 2, 0, recent), 0)


func test_four_and_five_player_snapshots() -> void:
	for count: int in [4, 5]:
		var sim := MatchSim.new()
		sim.setup(0, 0, count)
		var decoded := PacketCodec.decode(PacketCodec.encode(sim, 0, {}), {})
		assert_eq(decoded["players"].size(), count)
