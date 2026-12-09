class_name WorldView
extends Node3D

var buddies: Array[BuddyView] = []
var platforms: Array[MeshInstance3D] = []
var camera: Camera3D
var hazard: MeshInstance3D
var water_mesh: MeshInstance3D
var shake := 0.0
var arena := 0
var follow_height := 0.0


func build(chosen_mode: int, chosen_arena: int, count: int = 6) -> void:
	arena = chosen_arena
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.NAVY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Palette.WHITE
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_color = Palette.WHITE
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)
	camera = Camera3D.new()
	camera.position = Vector3(0, 20, 24)
	camera.fov = 55
	camera.far = 150
	add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	for index: int in range(count):
		var buddy := BuddyView.new()
		add_child(buddy)
		buddy.build(index, int(Profile.data["hat"]) if index == 0 else index % 4)
		buddies.append(buddy)
	for surface: Dictionary in ArenaMap.platforms(chosen_mode, chosen_arena, 0):
		var mesh := box(surface["p"], surface["s"], Palette.ARENAS[arena])
		platforms.append(mesh)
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
	decorations()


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
	var surfaces := ArenaMap.platforms(sim.mode, sim.arena, sim.tick)
	for index: int in range(platforms.size()):
		platforms[index].position = surfaces[index]["p"]
		platforms[index].scale = surfaces[index]["s"]
	for index: int in range(buddies.size()):
		var state: Dictionary = sim.players[index]
		buddies[index].position = state["p"]
		buddies[index].animate(delta, state["v"], bool(state["alive"]), state["facing"])
	hazard.position = ArenaMap.hazard(arena, sim.tick)
	hazard.rotation.y += delta
	water_mesh.position.y = sim.water if sim.mode == 3 else -3.0
	var target_y := maxf(0, Vector3(sim.players[local_slot]["p"]).y)
	follow_height = lerpf(follow_height, target_y, 1.0 - exp(-delta * 4))
	camera.position = Vector3(0, 20 + follow_height, 24)
	camera.position += Vector3(sin(sim.tick * 2.7), cos(sim.tick * 3.1), 0) * shake
	camera.look_at(Vector3(0, follow_height, 0))
	shake = move_toward(shake, 0, delta * 2)
