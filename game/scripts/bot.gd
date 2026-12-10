class_name BuddyBot
extends RefCounted


static func input(sim: MatchSim, slot: int) -> int:
	var p: Dictionary = sim.players[slot]
	var pos: Vector3 = p["p"]
	var target := Vector3.ZERO
	if sim.mode == 2:
		target = ArenaMap.climb_target(sim.task_progress, slot)
	elif sim.mode == 3:
		var next := int(sim.bot_targets.get(slot, 0))
		if bool(p["ground"]) and pos.y >= next * 1.15 + 0.65:
			next = mini(next + 1, 23)
			sim.bot_targets[slot] = next
		var angle := next * PI / 2.0
		target = Vector3(cos(angle) * 3.5, next * 1.15 + 0.75, sin(angle) * 3.5)
	else:
		var nearest := INF
		for other: Dictionary in sim.players:
			if int(other["id"]) == slot or not bool(other["alive"]):
				continue
			var distance := pos.distance_to(other["p"])
			if distance < nearest:
				nearest = distance
				target = other["p"]
		if sim.mode == 1 and sim.carrier != slot:
			target = pos + (pos - Vector3(sim.players[sim.carrier]["p"])).normalized() * 2
		if sim.mode == 5:
			var team := slot % 2
			target = Vector3(7.5 if team == 0 else -7.5, 0, 0)
			if sim.flags[1 - team] == slot:
				target.x *= -1
		if sim.mode == 4:
			target = Vector3(cos(slot * TAU / 3) * 5, 0, sin(slot * TAU / 3) * 5)
		if absf(pos.x) > 7.5 or absf(pos.z) > 7.5:
			target = Vector3.ZERO
	var delta := target - pos
	var axis := Vector2(delta.x, delta.z).normalized()
	var buttons := 0
	if sim.mode == 2:
		if bool(p["ground"]) and pos.y < target.y - 0.1:
			buttons |= Motion.JUMP_BIT
		if Vector2(delta.x, delta.z).length() < 0.15:
			axis = Vector2.ZERO
	elif sim.tick % 55 < 3 or (sim.mode == 3 and bool(p["ground"])):
		buttons |= Motion.JUMP_BIT
	if sim.tick % 90 == slot * 7:
		buttons |= Motion.THROW_BIT
	if (sim.tick % 30 == slot * 3 and sim.mode != 2) or sim.mode == 4:
		buttons |= Motion.GRAB_BIT
	if sim.mode == 4 and slot != sim.saboteur:
		buttons = 0
		var station := slot % 3
		if sim.tick % 2 == 0:
			buttons = Motion.GRAB_BIT
			if station == 1:
				buttons = RepairTask.SEQUENCE[mini(int(p.get("repair_step", 0)), 3)]
	return Motion.pack(axis, buttons)
