class_name PacketCodec
extends RefCounted

const VERSION := 1
const PLAYER_BYTES := 34


static func put_vector(buffer: StreamPeerBuffer, value: Vector3) -> void:
	for component: float in [value.x, value.y, value.z]:
		buffer.put_16(clampi(roundi(component * 100), -32768, 32767))


static func get_vector(buffer: StreamPeerBuffer) -> Vector3:
	return Vector3(buffer.get_16(), buffer.get_16(), buffer.get_16()) / 100.0


static func player_bytes(p: Dictionary) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	put_vector(buffer, p["p"])
	put_vector(buffer, p["v"])
	put_vector(buffer, p["facing"])
	put_vector(buffer, p["impulse"])
	buffer.put_u8(int(bool(p["alive"])) | (int(bool(p["ground"])) << 1))
	buffer.put_u16(int(p["ice"]))
	buffer.put_u16(int(p["cooldown"]))
	buffer.put_16(int(p["held"]))
	buffer.put_16(int(p["score"]))
	buffer.put_u8(int(p["emote"]))
	return buffer.data_array


static func read_player(bytes: PackedByteArray, slot: int) -> Dictionary:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	var p := {
		"id": slot,
		"p": get_vector(buffer),
		"v": get_vector(buffer),
		"facing": get_vector(buffer),
		"impulse": get_vector(buffer)
	}
	var bits := buffer.get_u8()
	p["alive"] = bool(bits & 1)
	p["ground"] = bool(bits & 2)
	p["ice"] = buffer.get_u16()
	p["cooldown"] = buffer.get_u16()
	p["held"] = buffer.get_16()
	p["score"] = buffer.get_16()
	p["emote"] = buffer.get_u8()
	p["ack"] = 0
	p["last_buttons"] = 0
	return p


static func encode(sim: MatchSim, ack: int, baseline: Dictionary) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(VERSION)
	buffer.put_u32(sim.tick)
	buffer.put_u32(ack)
	buffer.put_u32(int(baseline.get("tick", 0)))
	buffer.put_u8(sim.players.size())
	var mask := 0
	var records: Array[PackedByteArray] = []
	var old: Array = baseline.get("records", [])
	for slot: int in range(sim.players.size()):
		var record := player_bytes(sim.players[slot])
		records.append(record)
		if old.size() <= slot or record != old[slot]:
			mask |= 1 << slot
	buffer.put_u8(mask)
	for slot: int in range(records.size()):
		if mask & (1 << slot):
			buffer.put_data(records[slot])
	buffer.put_16(roundi(sim.water * 100))
	buffer.put_u16(sim.task_progress)
	buffer.put_u8(sim.carrier)
	buffer.put_u16(sim.fuse)
	buffer.put_u8(int(sim.over))
	buffer.put_8(sim.winner)
	buffer.put_u8(sim.scores[0])
	buffer.put_u8(sim.scores[1])
	buffer.put_u32(sim.vote_until)
	buffer.put_8(sim.flags[0])
	buffer.put_8(sim.flags[1])
	buffer.put_u8(sim.bombs.size())
	for bomb: Dictionary in sim.bombs:
		buffer.put_u16(int(bomb["id"]))
		put_vector(buffer, bomb["p"])
		put_vector(buffer, bomb["v"])
		buffer.put_u16(int(bomb["fuse"]))
		buffer.put_u8(int(bomb["type"]))
		buffer.put_8(int(bomb["owner"]))
		buffer.put_8(int(bomb["holder"]))
	return buffer.data_array


static func decode(bytes: PackedByteArray, history: Dictionary) -> Dictionary:
	if bytes.size() < 33 or bytes.size() > 4096:
		return {}
	var b := StreamPeerBuffer.new()
	b.data_array = bytes
	if b.get_u8() != VERSION:
		return {}
	var tick := b.get_u32()
	var ack := b.get_u32()
	var baseline := b.get_u32()
	var count := b.get_u8()
	var mask := b.get_u8()
	if count < 4 or count > 6 or mask >= 1 << count:
		return {}
	var records: Array = []
	if baseline != 0:
		if not history.has(baseline):
			return {}
		if not history[baseline] is Dictionary or not history[baseline].get("records") is Array:
			return {}
		records = history[baseline]["records"].duplicate()
		if records.size() != count:
			return {}
		for record: Variant in records:
			if not record is PackedByteArray or record.size() != PLAYER_BYTES:
				return {}
	else:
		if mask != (1 << count) - 1:
			return {}
		records.resize(count)
	var players: Array[Dictionary] = []
	for slot: int in range(count):
		if mask & (1 << slot):
			if b.get_available_bytes() < PLAYER_BYTES:
				return {}
			records[slot] = b.get_data(PLAYER_BYTES)[1]
		players.append(read_player(records[slot], slot))
	if b.get_available_bytes() < 18:
		return {}
	var result := {
		"tick": tick,
		"ack": ack,
		"records": records,
		"players": players,
		"water": b.get_16() / 100.0,
		"tasks": b.get_u16(),
		"carrier": b.get_u8(),
		"fuse": b.get_u16(),
		"over": bool(b.get_u8()),
		"winner": b.get_8(),
		"scores": [b.get_u8(), b.get_u8()],
		"vote_until": b.get_u32(),
		"flags": [b.get_8(), b.get_8()]
	}
	var bomb_count := b.get_u8()
	if bomb_count > 24 or b.get_available_bytes() != bomb_count * 19:
		return {}
	var bombs: Array[Dictionary] = []
	for index: int in range(bomb_count):
		bombs.append(
			{
				"id": b.get_u16(),
				"p": get_vector(b),
				"v": get_vector(b),
				"fuse": b.get_u16(),
				"type": b.get_u8(),
				"owner": b.get_8(),
				"holder": b.get_8()
			}
		)
	result["bombs"] = bombs
	return result
