class_name MatchSim
extends RefCounted

var players: Array[Dictionary] = []
var bombs: Array[Dictionary] = []
var events: Array[Dictionary] = []
var tick := 0
var mode := 0
var arena := 0
var duration := 90 * 60
var over := false
var winner := -1
var water := -2.0
var task_progress := 0
var carrier := 0
var fuse := 600
var scores: Array[int] = [0, 0]
var saboteur := 0
var vote_until := 0
var votes: Dictionary = {}
var flags: Array[int] = [-1, -1]
var next_bomb_id := 1


func setup(chosen_mode: int, chosen_arena: int, count: int = 6) -> void:
	mode = chosen_mode
	arena = chosen_arena
	saboteur = randi_range(0, count - 1)
	for slot: int in range(count):
		players.append(
			{
				"id": slot,
				"p": ArenaMap.spawn(slot),
				"v": Vector3.ZERO,
				"impulse": Vector3.ZERO,
				"facing": Vector3.FORWARD,
				"alive": true,
				"ground": true,
				"ice": 0,
				"cooldown": 0,
				"held": -1,
				"score": 0,
				"ack": 0,
				"emote": 0,
				"last_buttons": 0
			}
		)

	if mode == 0:
		for slot: int in range(count):
			spawn_bomb(ArenaMap.spawn(slot) + Vector3(0, 0.5, 1), slot)


func step(inputs: Array[int]) -> void:
	if over:
		return
	tick += 1
	events.clear()
	var surfaces := ArenaMap.platforms(mode, arena, tick)
	for slot: int in range(players.size()):
		var p: Dictionary = players[slot]
		Motion.step(p, inputs[slot], surfaces)
		if bool(p["alive"]):
			var pressed := inputs[slot] & ~int(p["last_buttons"])
			if pressed & Motion.GRAB_BIT:
				grab_or_punch(slot)
			if pressed & Motion.THROW_BIT:
				throw_bomb(slot)
			if pressed & Motion.EMOTE_BIT:
				p["emote"] = (int(p["emote"]) + 1) % 8
			p["last_buttons"] = inputs[slot]
			if (
				mode not in [2, 3]
				and Vector3(p["p"]).distance_to(ArenaMap.hazard(arena, tick)) < 1.0
			):
				p["impulse"] = (Vector3(p["p"]) - ArenaMap.hazard(arena, tick)).normalized() * 4
				p["v"] = Vector3(p["v"]) + Vector3.UP * 0.4
		if Vector3(p["p"]).y < -8:
			eliminate(slot)
	step_bombs(surfaces)
	if mode == 0:
		if tick % 180 == 0 and bombs.size() < 18:
			spawn_bomb(Vector3(sin(tick) * 6, 4, cos(tick * 0.7) * 6), tick / 180 % 6)
		if tick > 180 and alive_count() <= 1:
			finish(best_player())
	if tick >= duration and not over:
		finish(best_player())


func eliminate(slot: int) -> void:
	if not bool(players[slot]["alive"]):
		return
	players[slot]["alive"] = false
	events.append({"kind": "eliminated", "slot": slot, "p": players[slot]["p"], "tick": tick})


func best_player() -> int:
	var best := -1
	var best_score := -INF
	for p: Dictionary in players:
		if not bool(p["alive"]):
			continue
		var score := float(p["score"]) + Vector3(p["p"]).y
		if score > best_score:
			best = int(p["id"])
			best_score = score
	return best


func finish(slot: int) -> void:
	over = true
	winner = slot
	events.append({"kind": "end", "slot": slot, "tick": tick})


func alive_count() -> int:
	var count := 0
	for p: Dictionary in players:
		count += int(bool(p["alive"]))
	return count


func spawn_bomb(pos: Vector3, type: int) -> void:
	if bombs.size() >= 24:
		return
	bombs.append(
		{
			"id": next_bomb_id,
			"p": pos,
			"v": Vector3.ZERO,
			"fuse": 65535,
			"type": type % 6,
			"owner": -1,
			"holder": -1,
			"stuck": -1
		}
	)
	next_bomb_id += 1


func grab_or_punch(slot: int) -> void:
	var p: Dictionary = players[slot]
	if int(p["cooldown"]) > 0:
		return
	p["cooldown"] = 20
	for bomb: Dictionary in bombs:
		if (
			int(bomb["holder"]) == -1
			and int(p["held"]) == -1
			and Vector3(bomb["p"]).distance_to(p["p"]) < 2.1
		):
			bomb["holder"] = slot
			bomb["owner"] = slot
			bomb["fuse"] = mini(180, int(bomb["fuse"]))
			p["held"] = int(bomb["id"])
			return
	for other: Dictionary in players:
		if int(other["id"]) == slot or not bool(other["alive"]):
			continue
		var delta: Vector3 = other["p"] - p["p"]
		if delta.length() < 1.6:
			other["impulse"] = delta.normalized() * 7
			other["v"] = Vector3(other["v"]) + Vector3.UP * 3
			if mode == 5 and slot % 2 != int(other["id"]) % 2:
				for team: int in range(2):
					if flags[team] == int(other["id"]):
						flags[team] = -1
	for bomb: Dictionary in bombs:
		if int(bomb["holder"]) == -1 and Vector3(bomb["p"]).distance_to(p["p"]) < 2.5:
			bomb["v"] = Vector3(p["facing"]) * 13 + Vector3.UP * 4
			bomb["owner"] = slot
			bomb["fuse"] = mini(150, int(bomb["fuse"]))


func throw_bomb(slot: int) -> void:
	var p: Dictionary = players[slot]
	for bomb: Dictionary in bombs:
		if int(bomb["holder"]) == slot:
			bomb["holder"] = -1
			bomb["v"] = Vector3(p["facing"]) * 12 + Vector3.UP * 6
			bomb["p"] = Vector3(p["p"]) + Vector3.UP * 1.2 + Vector3(p["facing"]) * 0.9
			p["held"] = -1
			events.append({"kind": "throw", "p": bomb["p"], "tick": tick})
			return


func step_bombs(surfaces: Array[Dictionary]) -> void:
	var detonated: Array[int] = []
	for index: int in range(bombs.size()):
		var bomb: Dictionary = bombs[index]
		if int(bomb["fuse"]) < 65535:
			bomb["fuse"] = int(bomb["fuse"]) - 1
		var holder := int(bomb["holder"])
		if holder >= 0 and bool(players[holder]["alive"]):
			bomb["p"] = Vector3(players[holder]["p"]) + Vector3.UP * 1.6
		else:
			bomb["holder"] = -1
			var velocity: Vector3 = bomb["v"]
			var pos: Vector3 = bomb["p"]
			velocity.y -= 16.0 / 60.0
			var next := pos + velocity / 60.0
			var collided := false
			for surface: Dictionary in surfaces:
				var center: Vector3 = surface["p"]
				var size: Vector3 = surface["s"]
				var top := center.y + size.y * 0.5 + 0.25
				if (
					absf(next.x - center.x) < size.x * 0.5
					and absf(next.z - center.z) < size.z * 0.5
					and next.y < top
					and pos.y >= top - 0.2
				):
					next.y = top
					velocity.y = absf(velocity.y) * (0.9 if int(bomb["type"]) == 4 else 0.5)
					velocity.x *= 0.9
					velocity.z *= 0.9
					collided = true
			for p: Dictionary in players:
				if (
					int(p["id"]) != int(bomb["owner"])
					and bool(p["alive"])
					and next.distance_to(Vector3(p["p"]) + Vector3.UP) < 0.8
				):
					collided = true
					if int(bomb["type"]) == 1:
						bomb["stuck"] = int(p["id"])
			if int(bomb.get("stuck", -1)) >= 0:
				next = Vector3(players[int(bomb["stuck"])]["p"]) + Vector3.UP
			if int(bomb["type"]) == 3 and collided and int(bomb["owner"]) >= 0:
				bomb["fuse"] = 0
			bomb["p"] = next
			bomb["v"] = velocity
		if int(bomb["fuse"]) <= 0:
			explode(bomb)
			detonated.append(index)
		elif Vector3(bomb["p"]).y < -15:
			detonated.append(index)
	detonated.reverse()
	for index: int in detonated:
		bombs.remove_at(index)


func explode(bomb: Dictionary) -> void:
	var radius := 5.5 if int(bomb["type"]) == 5 else 3.5
	var pos: Vector3 = bomb["p"]
	events.append({"kind": "boom", "p": pos, "type": bomb["type"], "tick": tick})
	for p: Dictionary in players:
		if int(p["held"]) == int(bomb["id"]):
			p["held"] = -1
		if not bool(p["alive"]):
			continue
		var delta := Vector3(p["p"]) + Vector3.UP * 0.7 - pos
		if delta.length() < radius:
			var force := (1.0 - delta.length() / radius) * 22.0 + 7.0
			p["impulse"] = Vector3(delta.x, 0, delta.z).normalized() * force
			p["v"] = Vector3(p["v"]) + Vector3.UP * minf(12, force * 0.5)
			if int(bomb["type"]) == 2:
				p["ice"] = 180
			if delta.length() < 1.0 and int(bomb["type"]) in [0, 3, 5]:
				eliminate(int(p["id"]))
