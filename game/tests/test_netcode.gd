extends SceneTree


func _initialize() -> void:
	var sim := MatchSim.new()
	sim.setup(0, 0)
	sim.tick = 10
	var first := PacketCodec.encode(sim, 4, {})
	var decoded := PacketCodec.decode(first, {})
	assert(not decoded.is_empty())
	assert(int(decoded["ack"]) == 4)
	for slot: int in range(6):
		assert(Vector3(decoded["players"][slot]["p"]).distance_to(sim.players[slot]["p"]) < 0.009)
	sim.tick = 12
	var delta := PacketCodec.encode(sim, 5, decoded)
	assert(delta.size() < first.size())
	assert(not PacketCodec.decode(delta, {10: decoded}).is_empty())
	assert(PacketCodec.decode(delta, {}).is_empty())
	assert(PacketCodec.decode(first.slice(0, 20), {}).is_empty())
	for prefix: String in RoomCode.PREFIXES:
		for host: int in range(1, 255):
			var address := prefix + str(host)
			assert(RoomCode.decode(RoomCode.encode(address)) == address)
	assert(RoomCode.decode("!!!!").is_empty())
	var packed := Motion.pack(Vector2(-0.7, 0.4), Motion.JUMP_BIT)
	assert(Motion.axis(packed).distance_to(Vector2(-0.7, 0.4)) < 0.01)
	assert(packed & Motion.JUMP_BIT)
	var buffer := SnapshotBuffer.new()
	buffer.add(first)
	sim.players[0]["p"] = Vector3(6, 0, 0)
	buffer.add(PacketCodec.encode(sim, 5, {}))
	var midpoint := buffer.sample(0, 11)
	assert(absf(Vector3(midpoint["p"]).x - 5.0) < 0.01)
	print(
		"PASS quantization, delta baselines, truncated rejection, 1270 room codes, input packing, interpolation"
	)
	quit()
