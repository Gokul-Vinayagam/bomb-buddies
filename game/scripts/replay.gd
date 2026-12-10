class_name PartyReplay
extends RefCounted

signal sound_requested(kind: String, position: Vector3)
const CAPACITY := 120
var frames: Array[Dictionary] = []
var pending_events: Array[Dictionary] = []
var cursor := 0.0
var last_frame := -1
var sample_clock := 0.0
var playing := false
var state := MatchSim.new()


func event(value: Dictionary) -> void:
	if str(value.get("kind", "")) in ["boom", "throw", "eliminated"]:
		pending_events.append(value.duplicate(true))


func record(delta: float, sim: MatchSim, world: WorldView) -> void:
	sample_clock += delta
	if sample_clock < 0.05:
		return
	sample_clock = 0.0
	var ropes: Array[Transform3D] = []
	for segment: MeshInstance3D in world.rope_segments:
		ropes.append(segment.transform)
	var dolls: Dictionary = {}
	for slot: int in world.ragdolls:
		if not is_instance_valid(world.ragdolls[slot]):
			continue
		var poses: Array[Transform3D] = []
		for body: RigidBody3D in world.ragdolls[slot].bodies:
			poses.append(body.transform)
		dolls[slot] = poses
	frames.append(
		{
			"players": sim.players.duplicate(true),
			"bombs": sim.bombs.duplicate(true),
			"mode": sim.mode,
			"arena": sim.arena,
			"tick": sim.tick,
			"water": sim.water,
			"carrier": sim.carrier,
			"flags": sim.flags.duplicate(),
			"tasks": sim.task_progress,
			"camera": world.camera.transform,
			"rope": ropes,
			"ragdolls": dolls,
			"events": pending_events.duplicate(true)
		}
	)
	pending_events.clear()
	if frames.size() > CAPACITY:
		frames.pop_front()


func start() -> void:
	cursor = maxi(0, frames.size() - 60)
	last_frame = int(cursor) - 1
	playing = frames.size() > 1


func advance(delta: float, world: WorldView) -> void:
	if not playing:
		return
	cursor = minf(cursor + delta * 10.0, frames.size() - 1)
	var index := int(cursor)
	var frame := frames[index]
	state.players.assign(frame["players"].duplicate(true))
	state.bombs.assign(frame["bombs"].duplicate(true))
	state.mode = int(frame["mode"])
	state.arena = int(frame["arena"])
	state.tick = int(frame["tick"])
	state.water = float(frame["water"])
	state.carrier = int(frame["carrier"])
	state.flags.assign(frame["flags"])
	state.task_progress = int(frame["tasks"])
	var next := frames[mini(index + 1, frames.size() - 1)]
	for slot: int in range(state.players.size()):
		state.players[slot]["p"] = Vector3(frame["players"][slot]["p"]).lerp(
			next["players"][slot]["p"], fmod(cursor, 1.0)
		)
	for event_frame: int in range(last_frame + 1, index + 1):
		for recorded: Dictionary in frames[event_frame]["events"]:
			if recorded["kind"] == "boom":
				world.explosions[world.effect_index % world.explosions.size()].trigger(
					recorded["p"], int(recorded.get("type", 0))
				)
				world.effect_index += 1
				sound_requested.emit("boom", recorded["p"])
			elif recorded["kind"] == "throw":
				sound_requested.emit("throw", recorded["p"])
	last_frame = index
	for effect: ExplosionView in world.explosions:
		effect.particles.speed_scale = 0.5
	world.hit_stop = 0.0
	world.render(state, delta * 0.5)
	world.camera.transform = Transform3D(frame["camera"]).interpolate_with(
		next["camera"], fmod(cursor, 1.0)
	)
	for rope_index: int in range(world.rope_segments.size()):
		world.rope_segments[rope_index].transform = frame["rope"][rope_index]
	for slot: int in range(world.buddies.size()):
		if frame["ragdolls"].has(slot):
			if not world.ragdolls.has(slot) or not is_instance_valid(world.ragdolls[slot]):
				world.ragdoll(slot, state.players[slot]["p"], false)
			var doll: BuddyRagdoll = world.ragdolls[slot]
			doll.set_process(false)
			for part: int in range(doll.bodies.size()):
				doll.bodies[part].freeze = true
				doll.bodies[part].transform = frame["ragdolls"][slot][part]
			world.buddies[slot].body.hide()
		elif world.ragdolls.has(slot):
			if is_instance_valid(world.ragdolls[slot]):
				world.ragdolls[slot].queue_free()
			world.ragdolls.erase(slot)
			world.buddies[slot].body.show()
	if cursor >= frames.size() - 1:
		playing = false
		world.finish_effects()
