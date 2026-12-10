class_name BuddyView
extends Node3D

var motion_root: Node3D
var animation_tree: AnimationTree
var animation_state: AnimationNodeStateMachinePlayback
var body: Node3D
var eyes: Array[MeshInstance3D] = []
var limbs: Array[MeshInstance3D] = []
var hat: MeshInstance3D
var nameplate: Label3D
var phase := 0.0
var slot := 0
var emote := -1
var body_color := Palette.TEAL
var last_vertical := 0.0
var landing_squash := 0.0


func build(index: int, hat_index: int = 0, color_index: int = -1, face_index: int = 0) -> void:
	slot = index
	if color_index < 0:
		color_index = index
	body_color = Palette.PLAYERS[color_index % 6]
	phase = index * 0.8
	body = Node3D.new()
	add_child(body)
	motion_root = Node3D.new()
	motion_root.name = "MotionRoot"
	body.add_child(motion_root)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.43
	capsule.height = 1.35
	capsule.radial_segments = 12
	capsule.rings = 4
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/toon.gdshader")
	mat.set_shader_parameter("base_color", Palette.PLAYERS[color_index % 6])
	mat.set_shader_parameter("rim_color", Palette.WHITE)
	var shell := MeshInstance3D.new()
	shell.mesh = capsule
	var outline := ShaderMaterial.new()
	outline.shader = load("res://shaders/outline.gdshader")
	outline.set_shader_parameter("outline_color", Palette.NAVY)
	mat.next_pass = outline
	shell.material_override = mat
	shell.position.y = 0.85
	motion_root.add_child(shell)
	for side: int in [-1, 1]:
		var eye := ball(Vector3(side * 0.16, 1.02, 0.38), Vector3(0.19, 0.25, 0.12), Palette.WHITE)
		eyes.append(eye)
		eye.rotation.z = side * (0.25 if face_index == 1 else (-0.2 if face_index == 2 else 0.0))
		ball(Vector3(side * 0.16, 1.02, 0.45), Vector3(0.09, 0.12, 0.06), Palette.NAVY)
		limbs.append(
			ball(
				Vector3(side * 0.49, 0.7, 0),
				Vector3(0.2, 0.32, 0.22),
				Palette.PLAYERS[color_index % 6]
			)
		)
		limbs.append(ball(Vector3(side * 0.24, 0.15, 0.1), Vector3(0.3, 0.22, 0.42), Palette.NAVY))
	hat = MeshInstance3D.new()
	hat.position.y = 1.6
	hat.material_override = Palette.material(Palette.YELLOW)
	var hat_mesh := CylinderMesh.new()
	hat_mesh.bottom_radius = 0.32
	hat_mesh.top_radius = 0.0 if hat_index == 3 else 0.32
	hat_mesh.height = 0.7 if hat_index == 3 else 0.2
	hat_mesh.radial_segments = 10
	hat.mesh = hat_mesh
	hat.visible = hat_index != 0
	motion_root.add_child(hat)
	if hat_index == 1:
		for point: int in range(5):
			var crown := ball(Vector3.ZERO, Vector3(0.12, 0.3, 0.12), Palette.YELLOW)
			crown.reparent(hat, false)
			crown.position = Vector3(cos(point * TAU / 5) * 0.25, 0.15, sin(point * TAU / 5) * 0.25)
	elif hat_index == 2:
		hat.scale = Vector3(0.2, 3, 0.2)
		var tip := ball(Vector3(0, 2.0, 0), Vector3.ONE * 0.25, Palette.TEAL)
		tip.reparent(hat)
	setup_animation()
	nameplate = Label3D.new()
	nameplate.text = Palette.MARKERS[index % 6]
	nameplate.position.y = 2.1
	nameplate.font_size = 38
	nameplate.pixel_size = 0.012
	nameplate.modulate = Palette.WHITE
	nameplate.outline_modulate = Palette.NAVY
	nameplate.outline_size = 12
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(nameplate)


func ball(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	node.mesh = mesh
	node.scale = size
	node.position = pos
	node.material_override = Palette.material(color)
	motion_root.add_child(node)
	return node


func animate(delta: float, velocity: Vector3, alive: bool, facing: Vector3) -> void:
	if Comfort.enabled("reduced_motion", false):
		delta *= 0.25
	phase += delta
	if last_vertical < -1.0 and absf(velocity.y) < 0.1:
		landing_squash = 0.22
	last_vertical = velocity.y
	landing_squash = move_toward(landing_squash, 0.0, delta * 1.2)
	animation_state.travel(
		(
			"air"
			if absf(velocity.y) > 0.5
			else ("run" if Vector2(velocity.x, velocity.z).length() > 0.5 else "idle")
		)
	)
	var speed := Vector2(velocity.x, velocity.z).length()
	var bounce := sin(phase * 15.0) * Feel.RUN_BOB * minf(speed / 5.0, 1.0)
	body.scale = Vector3(
		1 - bounce * 0.4 + landing_squash,
		1 + bounce - landing_squash,
		1 - bounce * 0.4 + landing_squash
	)
	body.rotation.z = -velocity.x * Feel.RUN_LEAN * 0.1
	if facing.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(facing.x, facing.z), delta * 12)
	for index: int in range(limbs.size()):
		limbs[index].rotation.x = sin(phase * 15 + index * PI) * speed * 0.1
	for eye: MeshInstance3D in eyes:
		eye.scale.y = (
			0.025
			if fmod(phase, Feel.BLINK_INTERVAL) < 0.12
			else (0.32 if absf(velocity.y) > 3 else 0.25)
		)
	hat.rotation.z = sin(phase * 6) * 0.15
	body.position.y = 0
	if emote >= 0:
		match emote:
			0:
				body.rotation.z += sin(phase * 7) * 0.3
				limbs[0].rotation.z = sin(phase * 7)
				limbs[2].rotation.z = -sin(phase * 7)
			1:
				body.position.y = absf(sin(phase * 12)) * 0.18
			2:
				body.rotation.y = sin(phase * 4) * 0.4
			3:
				body.rotation.x = 0.4
				body.scale.y = 0.85
			4:
				limbs[0].rotation.z = 2.4
				limbs[2].rotation.z = -2.4
				body.position.y = absf(sin(phase * 5)) * 0.3
			5:
				limbs[0].rotation.z = 1.8
				body.rotation.x = 0.25
			6:
				limbs[0].rotation.z = 1.2
				limbs[2].rotation.z = -1.2
			7:
				limbs[2].rotation.z = -2 + sin(phase * 10) * 0.5
	else:
		body.rotation.x = 0
		body.rotation.y = 0
		limbs[0].rotation.z = 0
		limbs[2].rotation.z = 0
	if not alive:
		body.rotation.z = lerp_angle(body.rotation.z, PI / 2, delta * 8)
		body.position.y = -0.4


func setup_animation() -> void:
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	body.add_child(player)
	var library := AnimationLibrary.new()
	for state: String in ["idle", "run", "air"]:
		var animation := Animation.new()
		animation.length = 0.4 if state == "run" else 1.2
		animation.loop_mode = Animation.LOOP_LINEAR
		var track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(track, NodePath("MotionRoot:scale"))
		var stretch := 0.04 if state == "idle" else (0.12 if state == "run" else 0.2)
		animation.track_insert_key(track, 0.0, Vector3(1, 1, 1))
		animation.track_insert_key(
			track,
			animation.length * 0.5,
			Vector3(1 - stretch * 0.5, 1 + stretch, 1 - stretch * 0.5)
		)
		animation.track_insert_key(track, animation.length, Vector3.ONE)
		library.add_animation(state, animation)
	player.add_animation_library("", library)
	animation_tree = AnimationTree.new()
	body.add_child(animation_tree)
	animation_tree.anim_player = animation_tree.get_path_to(player)
	var machine := AnimationNodeStateMachine.new()
	for state: String in ["idle", "run", "air"]:
		var animation_node := AnimationNodeAnimation.new()
		animation_node.animation = state
		machine.add_node(state, animation_node)
	for from: String in ["idle", "run", "air"]:
		for to: String in ["idle", "run", "air"]:
			if from != to:
				var transition := AnimationNodeStateMachineTransition.new()
				transition.xfade_time = 0.12
				machine.add_transition(from, to, transition)
	animation_tree.tree_root = machine
	animation_tree.active = true
	animation_state = animation_tree.get("parameters/playback")
	animation_state.start("idle")
