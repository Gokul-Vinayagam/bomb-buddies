class_name RepairTask
extends RefCounted

const SEQUENCE: Array[int] = [Motion.GRAB_BIT, Motion.THROW_BIT, Motion.GRAB_BIT, Motion.JUMP_BIT]
const GOALS: Array[int] = [1, 4, 6]


static func advance(station: int, progress: int, buttons: int, previous: int, tick: int) -> int:
	var pressed := buttons & ~previous
	if station == 2 and buttons & Motion.EMOTE_BIT:
		if not pressed & Motion.EMOTE_BIT:
			return progress
		var fuse := (buttons >> 16) & 7
		return progress + 1 if fuse == progress + 1 else 0
	match station:
		0:
			return 1 if pressed & Motion.GRAB_BIT and tick % 120 >= 40 and tick % 120 < 80 else 0
		1:
			if pressed & (Motion.GRAB_BIT | Motion.THROW_BIT | Motion.JUMP_BIT):
				return (
					progress + 1
					if (
						(pressed & (Motion.GRAB_BIT | Motion.THROW_BIT | Motion.JUMP_BIT))
						== SEQUENCE[mini(progress, 3)]
					)
					else 0
				)
		2:
			return progress + int(bool(pressed & Motion.GRAB_BIT))
	return progress


static func hint(station: int, progress: int, tick: int) -> String:
	match station:
		0:
			return (
				"TIMING: tap GRAB now!"
				if tick % 120 >= 40 and tick % 120 < 80
				else "TIMING: wait for GO"
			)
		1:
			return (
				"SEQUENCE %d/4: %s"
				% [progress, ["GRAB", "THROW", "GRAB", "JUMP"][mini(progress, 3)]]
			)
	return "PUMP: tap GRAB %d/6" % progress
