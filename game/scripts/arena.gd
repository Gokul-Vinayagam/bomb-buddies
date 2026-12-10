class_name ArenaMap
extends RefCounted

const NAMES: Array[String] = ["Candy Island", "Neon Factory", "Pirate Pool"]


static func platforms(mode: int, arena: int, tick: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var t := tick / 60.0
	if mode in [2, 3]:
		result.append({"p": Vector3(0, -0.5, 0), "s": Vector3(20, 1, 20)})
		for index: int in range(24):
			var angle := index * PI / 2.0
			var p := Vector3(cos(angle) * 3.5, index * 1.15 + 0.5, sin(angle) * 3.5)
			result.append({"p": p, "s": Vector3(6, 0.5, 6)})
	else:
		var radius := 10.0
		if mode == 0:
			radius = maxf(4.5, 10.0 - maxf(0.0, t - 30.0) * 0.11)
		result.append({"p": Vector3(0, -0.5, 0), "s": Vector3(radius * 2, 1, radius * 2)})
		for index: int in range(4):
			var angle := index * TAU / 4.0
			var p := Vector3(cos(angle) * 6.0, 1.0, sin(angle) * 6.0)
			if index % 2 == arena % 2:
				p.y += sin(t * 1.2 + index) * 0.6
			result.append({"p": p, "s": Vector3(3, 0.6, 3)})
	return result


static func spawn(slot: int) -> Vector3:
	var angle := slot * TAU / 6.0
	return Vector3(cos(angle) * 4, 0.1, sin(angle) * 4)


static func hazard(arena: int, tick: int) -> Vector3:
	var t := tick / 60.0
	return Vector3(sin(t * 0.7) * 7.0, 0.45, cos(t * (0.5 + arena * 0.1)) * 7.0)


static func climb_target(stage: int, slot: int) -> Vector3:
	var angle := clampi(stage, 0, 23) * PI / 2.0
	var offset := Vector3((slot % 3 - 1) * 0.8, 0, (slot / 3 - 0.5) * 0.8)
	return Vector3(cos(angle) * 3.5, stage * 1.15 + 0.75, sin(angle) * 3.5) + offset
