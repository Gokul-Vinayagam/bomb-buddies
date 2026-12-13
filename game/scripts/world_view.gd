class_name WorldView
extends Node3D

var buddies: Array[BuddyView] = []
var platforms: Array[MeshInstance3D] = []
var sun: DirectionalLight3D
var camera: Camera3D
var hazard: MeshInstance3D
var water_mesh: MeshInstance3D
var shake := 0.0
var hit_stop := 0.0
var arena := 0
var follow_height := 0.0
var bomb_views: Array[MeshInstance3D] = []
var explosions: Array[ExplosionView] = []
var effect_index := 0
var rope_segments: Array[MeshInstance3D] = []
var ragdolls: Dictionary = {}
var slow_motion := 0.0
var floors: Array[StaticBody3D] = []
var objectives: Array[MeshInstance3D] = []
var trails: Array[CosmeticTrail] = []
var water_crossings: Dictionary = {}


func build(chosen_mode: int, chosen_arena: int, count: int = 6, looks: Array = []) -> void:
	arena = chosen_arena
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.NAVY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Palette.WHITE
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = env
	add_child(environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_color = Palette.WHITE
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	add_child(sun)
	camera = Camera3D.new()
	camera.position = Vector3(0, 20, 24)
	camera.fov = 50
	camera.far = 150
	add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	for index: int in range(count):
		var buddy := BuddyView.new()
		add_child(buddy)
		var look: Dictionary = (
			BuddyAppearance.sanitize(looks[index])
			if index < looks.size()
			else {"hat": index % 4, "color": index, "face": 0}
		)
		buddy.build(index, int(look["hat"]), int(look["color"]), int(look["face"]))
		buddies.append(buddy)
		var trail := CosmeticTrail.new()
		add_child(trail)
		trail.build(int(look.get("trail", 0)))
		trails.append(trail)
	for surface: Dictionary in ArenaMap.platforms(chosen_mode, chosen_arena, 0):
		var mesh := box(surface["p"], surface["s"], Palette.ARENAS[arena])
		platforms.append(mesh)
		var floor_body := StaticBody3D.new()
		floor_body.collision_layer = 2
		floor_body.collision_mask = 4
		floor_body.position = surface["p"]
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = surface["s"]
		collider.shape = shape
		floor_body.add_child(collider)
		add_child(floor_body)
		floors.append(floor_body)
	hazard = box(Vector3.ZERO, Vector3(1.5, 0.9, 1.5), Palette.YELLOW)
	var water := PlaneMesh.new()
	water.size = Vector2(80, 80)
	water.subdivide_width = 24
	water.subdivide_depth = 24
	water_mesh = MeshInstance3D.new()
	water_mesh.mesh = water
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water.gdshader")
	water_mat.set_shader_parameter("water_color", Palette.BLUE)
	water_mat.set_shader_parameter("foam_color", Palette.TEAL)
	water_mesh.material_override = water_mat
	water_mesh.position.y = -3
	add_child(water_mesh)
	for index: int in range(24):
		var node := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.28
		sphere.height = 0.56
		sphere.radial_segments = 10
		sphere.rings = 5
		node.mesh = sphere
		node.material_override = Palette.material(Palette.NAVY)
		node.visible = false
		add_child(node)
		bomb_views.append(node)
	for index: int in range(8):
		var effect := ExplosionView.new()
		add_child(effect)
		explosions.append(effect)
	if chosen_mode == 2:
		for index: int in range((count - 1) * (RopeRig.LINKS_PER_SPAN + 1)):
			rope_segments.append(box(Vector3.ZERO, Vector3.ONE, Palette.YELLOW))
	if chosen_mode in [3, 4, 5]:
		var total := 2 if chosen_mode == 5 else 3
		for index: int in range(total):
			var pos := Vector3(cos(index * TAU / 3) * 5, 0.6, sin(index * TAU / 3) * 5)
			if chosen_mode == 5:
				pos = Vector3(-7.5 if index == 0 else 7.5, 1, 0)
			elif chosen_mode == 3:
				pos = Vector3(3.5, 1.0, 0) if index == 0 else Vector3(0, 2.2, 3.5)
			objectives.append(box(pos, Vector3(0.7, 1.5, 0.7), Palette.PLAYERS[index]))
	decorations()
	arena_props()


func box(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	node.mesh = mesh
	node.scale = size
	node.position = pos
	node.material_override = Palette.material(color)
	add_child(node)
	return node


func decorations() -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = Palette.material(Palette.WHITE)
	var material: StandardMaterial3D = mesh.material
	material.vertex_color_use_as_albedo = true
	multimesh.mesh = mesh
	multimesh.instance_count = 40
	for index: int in range(40):
		var angle := index * 2.4
		var pos := Vector3(
			sin(angle) * (15 + index % 5), -3 + index % 3, cos(angle) * (15 + index % 5)
		)
		multimesh.set_instance_transform(
			index, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.5), pos)
		)
		multimesh.set_instance_color(index, Palette.PLAYERS[index % 6])
	var instances := MultiMeshInstance3D.new()
	instances.multimesh = multimesh
	add_child(instances)


func render(sim: MatchSim, delta: float, local_slot: int = 0) -> void:
	if hit_stop > 0:
		hit_stop -= delta
		return
	slow_motion = maxf(0.0, slow_motion - delta)
	if slow_motion > 0:
		delta *= 0.5
	var surfaces := ArenaMap.platforms(sim.mode, sim.arena, sim.tick)
	for index: int in range(platforms.size()):
		platforms[index].position = surfaces[index]["p"]
		floors[index].position = surfaces[index]["p"]
		platforms[index].scale = surfaces[index]["s"]
		if sim.mode == 2:
			var material: StandardMaterial3D = platforms[index].material_override
			material.albedo_color = (
				Palette.TEAL if index == sim.task_progress + 1 else Palette.ARENAS[arena]
			)
	for index: int in range(buddies.size()):
		var state: Dictionary = sim.players[index]
		buddies[index].body.visible = not (
			ragdolls.has(index) and is_instance_valid(ragdolls[index])
		)
		buddies[index].position = state["p"]
		if ragdolls.has(index) and is_instance_valid(ragdolls[index]):
			var doll: BuddyRagdoll = ragdolls[index]
			if doll.age > 0.8:
				buddies[index].body.show()
				buddies[index].position = (doll.bodies[0].position - Vector3.UP * 0.85).lerp(
					state["p"], clampf((doll.age - 0.8) / 0.3, 0, 1)
				)
		trails[index].sample(
			state["p"], Vector3(state["v"]).length() > 0.5 and bool(state["alive"]), delta
		)
		var submerged := Vector3(state["p"]).y < sim.water
		if sim.mode == 3 and submerged and not bool(water_crossings.get(index, false)):
			explosions[effect_index % explosions.size()].trigger_splash(state["p"])
			effect_index += 1
		water_crossings[index] = submerged
		buddies[index].emote = int(state["emote"]) if int(state["emote"]) < 8 else -1
		buddies[index].animate(delta, state["v"], bool(state["alive"]), state["facing"])
	if sim.mode == 5:
		for team: int in range(2):
			objectives[team].position = (
				Vector3(sim.players[sim.flags[team]]["p"]) + Vector3.UP * 2
				if sim.flags[team] >= 0
				else Vector3(-7.5 if team == 0 else 7.5, 1, 0)
			)
	for index: int in range(buddies.size()):
		buddies[index].nameplate.text = (
			"HOT!" if sim.mode == 1 and sim.carrier == index else Palette.MARKERS[index]
		)
	for index: int in range(bomb_views.size()):
		var node := bomb_views[index]
		node.visible = index < sim.bombs.size()
		if not node.visible:
			continue
		var bomb: Dictionary = sim.bombs[index]
		node.position = (
			node.position.lerp(bomb["p"], 1.0 - exp(-delta * 30))
			if node.get_meta("id", -1) == int(bomb["id"])
			else Vector3(bomb["p"])
		)
		node.set_meta("id", int(bomb["id"]))
		var mat: StandardMaterial3D = node.material_override
		mat.albedo_color = Palette.PLAYERS[int(bomb["type"])]
		node.scale = (
			Vector3.ONE
			* (1.8 if int(bomb["type"]) == 5 else 1.0)
			* (1.0 + sin(sim.tick * 0.5) * 0.1)
		)
	hazard.position = ArenaMap.hazard(arena, sim.tick)
	hazard.rotation.y += delta
	water_mesh.position.y = sim.water if sim.mode == 3 else -3.0
	var target_y := maxf(0, Vector3(sim.players[local_slot]["p"]).y)
	follow_height = lerpf(follow_height, target_y, 1.0 - exp(-delta * 4))
	camera.position = Vector3(0, 17 + follow_height, 21)
	camera.position += Vector3(sin(sim.tick * 2.7), cos(sim.tick * 3.1), 0) * shake
	camera.look_at(Vector3(0, follow_height, 0))
	shake = move_toward(shake, 0, delta * 2)


func boom(event: Dictionary) -> void:
	explosions[effect_index % explosions.size()].trigger(event["p"], int(event.get("type", 0)))
	effect_index += 1
	shake = (
		Feel.CAMERA_SHAKE
		if Comfort.enabled("camera_shake") and not Comfort.enabled("reduced_motion", false)
		else 0.0
	)
	hit_stop = 0.0 if Comfort.enabled("reduced_motion", false) else Feel.HIT_STOP
	for slot: int in range(buddies.size()):
		var distance := buddies[slot].position.distance_to(event["p"])
		if distance < (5.5 if int(event.get("type", 0)) == 5 else 3.5):
			ragdoll(slot, event["p"], bool(event.get("final", false)))


func arena_props() -> void:
	for side: int in [-1, 1]:
		for index: int in range(4):
			var base := Vector3(side * 13, -1, (index - 1.5) * 6)
			if arena == 0:
				box(base + Vector3.UP * 2, Vector3(0.25, 5, 0.25), Palette.WHITE)
				var candy := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				sphere.radial_segments = 12
				sphere.rings = 6
				candy.mesh = sphere
				candy.scale = Vector3(2, 2, 0.8)
				candy.position = base + Vector3.UP * 4
				candy.material_override = Palette.material(Palette.PLAYERS[index])
				add_child(candy)
			elif arena == 1:
				box(base + Vector3.UP * 3, Vector3(1.5, 7, 1.5), Palette.NAVY)
				for band: int in range(4):
					box(base + Vector3.UP * (band * 1.5), Vector3(1.65, 0.18, 1.65), Palette.TEAL)
			else:
				box(base, Vector3(3, 1, 2), Palette.ORANGE)
				box(base + Vector3.UP * 2.5, Vector3(0.2, 5, 0.2), Palette.NAVY)
				var sail := box(base + Vector3(0.8, 3, 0), Vector3(1.5, 2.0, 0.1), Palette.WHITE)
				sail.rotation.z = side * 0.15


func render_rope(rig: RopeRig) -> void:
	var segment := 0
	for span: int in range(rig.anchors.size() - 1):
		var from := rig.anchors[span].position
		for point: int in range(RopeRig.LINKS_PER_SPAN + 1):
			var to := (
				rig.anchors[span + 1].position
				if point == RopeRig.LINKS_PER_SPAN
				else rig.links[span * RopeRig.LINKS_PER_SPAN + point].position
			)
			var mesh := rope_segments[segment]
			mesh.position = (from + to) * 0.5
			if from.distance_to(to) > 0.01:
				mesh.look_at(
					to,
					(
						Vector3.FORWARD
						if absf((to - from).normalized().dot(Vector3.UP)) > 0.99
						else Vector3.UP
					)
				)
			mesh.scale = Vector3(0.07, 0.07, maxf(0.01, from.distance_to(to)))
			from = to
			segment += 1


func ragdoll(slot: int, origin: Vector3, final: bool) -> void:
	if slot < 0 or slot >= buddies.size():
		return
	if ragdolls.has(slot) and is_instance_valid(ragdolls[slot]):
		ragdolls[slot].queue_free()
	var doll := BuddyRagdoll.new()
	add_child(doll)
	doll.build(
		buddies[slot], (buddies[slot].position - origin).normalized() * 7 + Vector3.UP * 5, final
	)
	ragdolls[slot] = doll
	if final:
		slow_motion = 1.0
		for effect: ExplosionView in explosions:
			effect.particles.speed_scale = 0.5


func finish_effects() -> void:
	for slot: int in ragdolls:
		if is_instance_valid(ragdolls[slot]):
			ragdolls[slot].queue_free()
	ragdolls.clear()
	for buddy: BuddyView in buddies:
		buddy.body.show()
	slow_motion = 0.0
	for effect: ExplosionView in explosions:
		effect.particles.speed_scale = 1.0
		effect.particles.emitting = false
		effect.active = false
		effect.hide()
