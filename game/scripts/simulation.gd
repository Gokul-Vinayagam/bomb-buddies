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
var human_slots: Array[int] = [0]
var tag_cooldown := 0
var checkpoint := 0.0
var tasks: Array[int] = [0, 0, 0]
var bot_targets: Dictionary = {}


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
				"emote": 255,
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
		if tick > int(p.get("emote_until", 0)):
			p["emote"] = 255
		var repairing := mode == 4 and slot != saboteur and repair_near(p) >= 0
		Motion.step(p, inputs[slot] & 0xffff if repairing else inputs[slot], surfaces)
		if bool(p["alive"]):
			var pressed := inputs[slot] & ~int(p["last_buttons"])
			if pressed & Motion.GRAB_BIT and mode != 2 and not repairing:
				grab_or_punch(slot)
			if pressed & Motion.THROW_BIT and not repairing:
				throw_bomb(slot)
			if pressed & Motion.EMOTE_BIT and not repairing:
				p["emote"] = (int(p["emote"]) + 1) % 8
				p["emote_until"] = tick + 180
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
	step_mode(inputs)
	if mode == 0:
		if tick % 180 == 0 and bombs.size() < 18:
			spawn_bomb(Vector3(sin(tick) * 6, 4, cos(tick * 0.7) * 6), tick / 180 % 6)
		if tick > 180 and alive_count() <= 1:
			finish(best_player())
	if tick >= duration and not over:
		if mode == 2:
			finish(-1)
		elif mode == 4:
			finish(saboteur)
		elif mode == 5:
			finish(-1 if scores[0] == scores[1] else (0 if scores[0] > scores[1] else 1))
		else:
			finish(best_player())


func eliminate(slot: int) -> void:
	if not bool(players[slot]["alive"]):
		return
	if mode == 2:
		for buddy: Dictionary in players:
			buddy["p"] = (
				ArenaMap.climb_target(int(checkpoint) - 1, int(buddy["id"]))
				if checkpoint > 0
				else ArenaMap.spawn(int(buddy["id"]))
			)
			buddy["v"] = Vector3.ZERO
			buddy["impulse"] = Vector3.ZERO
			buddy["ground"] = false
			buddy["last_buttons"] = 0
		bot_targets.clear()
		task_progress = int(checkpoint)
		events.append({"kind": "climb_reset", "tick": tick, "stage": task_progress})
		return
	players[slot]["alive"] = false
	if mode == 5:
		players[slot]["respawn"] = tick + 120
		for team: int in range(2):
			if flags[team] == slot:
				flags[team] = -1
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
	events.append({"kind": "end", "slot": slot, "tick": tick, "saboteur": saboteur})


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


func step_mode(inputs: Array[int]) -> void:
	match mode:
		1:
			step_hot_bomb()
		2:
			step_rope()
		3:
			step_water(inputs)
		4:
			step_saboteur(inputs)
		5:
			step_capture()


func step_hot_bomb() -> void:
	tag_cooldown = maxi(0, tag_cooldown - 1)
	if not bool(players[carrier]["alive"]):
		carrier = maxi(0, best_player())
	fuse -= 1
	if tag_cooldown == 0:
		for p: Dictionary in players:
			var slot := int(p["id"])
			if (
				slot != carrier
				and bool(p["alive"])
				and Vector3(p["p"]).distance_to(players[carrier]["p"]) < 1.25
			):
				carrier = slot
				tag_cooldown = 45
				events.append({"kind": "tag", "slot": slot, "tick": tick})
				break
	if fuse <= 0:
		events.append({"kind": "boom", "p": players[carrier]["p"], "type": 5, "tick": tick})
		eliminate(carrier)
		carrier = maxi(0, best_player())
		fuse = 600
	if alive_count() <= 1:
		finish(best_player())


func step_rope() -> void:
	# Falling onto a lower platform must recover too; the base floor prevents void falls.
	var required_height := ArenaMap.climb_target(task_progress, 0).y
	for buddy: Dictionary in players:
		if bool(buddy["ground"]) and required_height - Vector3(buddy["p"]).y > 1.3:
			eliminate(int(buddy["id"]))
			return
	# The native rope remains authoritative; progression requires every player to land.
	for p: Dictionary in players:
		var target := ArenaMap.climb_target(task_progress, int(p["id"]))
		if not bool(p["ground"]) or Vector3(p["p"]).y < target.y - 0.1:
			return
		if Vector2(Vector3(p["p"]).x - target.x, Vector3(p["p"]).z - target.z).length() > 1.0:
			return
	if task_progress == 23:
		finish(0)
	else:
		task_progress += 1
		if task_progress % 4 == 0:
			checkpoint = float(task_progress)


func step_water(inputs: Array[int]) -> void:
	water += 0.0038
	for p: Dictionary in players:
		if not bool(p["alive"]):
			continue
		var pos: Vector3 = p["p"]
		var slot := int(p["id"])
		var pump := Vector3(3.5, 0.75, 0)
		if pos.distance_to(pump) < 2 and inputs[slot] & Motion.GRAB_BIT:
			water -= 0.009
		if pos.distance_to(Vector3(0, 1.9, 3.5)) < 1 and not bool(p.get("float_used", false)):
			p["float_until"] = tick + 300
			p["float_used"] = true
		if pos.y < water:
			if int(p.get("float_until", 0)) > tick:
				p["v"] = Vector3(p["v"]) * 0.92 + Vector3.UP * 0.5
			else:
				eliminate(slot)
		p["score"] = maxi(int(p["score"]), roundi(pos.y * 10))
	if alive_count() <= 1 or Vector3(players[maxi(0, best_player())]["p"]).y > 26:
		finish(best_player())


func step_saboteur(inputs: Array[int]) -> void:
	if vote_until > 0:
		if tick >= vote_until:
			var totals: Array[int] = [0, 0, 0, 0, 0, 0]
			for choice: int in votes.values():
				totals[choice] += 1
			var maximum: int = totals.max()
			if maximum > 0 and totals.count(maximum) == 1:
				eliminate(totals.find(maximum))
			votes.clear()
			vote_until = 0
		elif tick % 60 == 0:
			for p: Dictionary in players:
				var slot := int(p["id"])
				if slot not in human_slots and bool(p["alive"]) and not votes.has(slot):
					votes[slot] = (slot + tick / 60) % players.size()
		return
	if not bool(players[saboteur]["alive"]) or task_progress >= 18:
		finish(first_crew())
		return
	if alive_count() <= 2:
		finish(saboteur)
		return
	for p: Dictionary in players:
		if not bool(p["alive"]):
			continue
		var slot := int(p["id"])
		var pos: Vector3 = p["p"]
		if slot == saboteur:
			if inputs[slot] & Motion.GRAB_BIT and tick - int(p.get("sabotage_at", -600)) > 600:
				p["sabotage_at"] = tick
				events.append({"kind": "boom", "p": pos, "type": 4, "tick": tick})
				for crew: Dictionary in players:
					if int(crew["id"]) != saboteur and Vector3(crew["p"]).distance_to(pos) < 4:
						crew["ice"] = 300
				vote_until = tick + 600
				votes.clear()
		else:
			for station: int in range(3):
				var target := Vector3(cos(station * TAU / 3) * 5, 0, sin(station * TAU / 3) * 5)
				if pos.distance_to(target) >= 2 or tasks[station] >= 6:
					continue
				if int(p.get("repair_station", -1)) != station:
					p["repair_step"] = 0
				p["repair_station"] = station
				var old := int(p.get("repair_step", 0))
				var progress := RepairTask.advance(
					station, old, inputs[slot], int(p.get("repair_previous", 0)), tick
				)
				var completed := progress >= RepairTask.GOALS[station]
				if completed:
					tasks[station] += 1
					task_progress += 1
					p["score"] = int(p["score"]) + 1
					progress = 0
				p["repair_step"] = progress
				if progress != old or tick % 30 == 0:
					events.append(
						{
							"kind": "repair",
							"slot": slot,
							"station": station,
							"progress": progress,
							"completed": completed,
							"finished": tasks[station] >= 6,
							"tick": tick
						}
					)
				break
		p["repair_previous"] = inputs[slot]


func first_crew() -> int:
	for p: Dictionary in players:
		if int(p["id"]) != saboteur and bool(p["alive"]):
			return int(p["id"])
	return -1


func step_capture() -> void:
	for p: Dictionary in players:
		var slot := int(p["id"])
		var team := slot % 2
		var home := Vector3(-7.5 if team == 0 else 7.5, 0, 0)
		if not bool(p["alive"]):
			if tick >= int(p.get("respawn", tick + 120)):
				p["alive"] = true
				p["p"] = home
				p["v"] = Vector3.ZERO
			continue
		var pos: Vector3 = p["p"]
		if flags[1 - team] == -1 and pos.distance_to(-home) < 1.5:
			flags[1 - team] = slot
		if flags[1 - team] == slot and flags[team] == -1 and pos.distance_to(home) < 1.5:
			scores[team] += 1
			flags[1 - team] = -1
			events.append({"kind": "capture", "slot": slot, "tick": tick})
			if scores[team] >= 3:
				finish(team)
				return


func repair_near(player: Dictionary) -> int:
	for station: int in range(3):
		var target := Vector3(cos(station * TAU / 3) * 5, 0, sin(station * TAU / 3) * 5)
		if Vector3(player["p"]).distance_to(target) < 2 and tasks[station] < 6:
			return station
	return -1
