class_name BuddyView
extends Node3D

var body: Node3D
var eyes: Array[MeshInstance3D] = []
var limbs: Array[MeshInstance3D] = []
var hat: MeshInstance3D
var nameplate: Label3D
var phase := 0.0
var slot := 0
var emote := -1


func build(index: int, hat_index: int = 0) -> void:
	slot = index
	phase = index * 0.8
	body = Node3D.new()
	add_child(body)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.43
	capsule.height = 1.35
	capsule.radial_segments = 12
	capsule.rings = 4
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/toon.gdshader")
	mat.set_shader_parameter("base_color", Palette.PLAYERS[index % 6])
	mat.set_shader_parameter("rim_color", Palette.WHITE)
	var shell := MeshInstance3D.new()
	shell.mesh = capsule
	var outline := ShaderMaterial.new()
	outline.shader = load("res://shaders/outline.gdshader")
	outline.set_shader_parameter("outline_color", Palette.NAVY)
	mat.next_pass = outline
	shell.material_override = mat
	shell.position.y = 0.85
	body.add_child(shell)
	for side: int in [-1, 1]:
		var eye := ball(Vector3(side * 0.16, 1.02, 0.38), Vector3(0.19, 0.25, 0.12), Palette.WHITE)
		eyes.append(eye)
		ball(Vector3(side * 0.16, 1.02, 0.45), Vector3(0.09, 0.12, 0.06), Palette.NAVY)
		limbs.append(
			ball(Vector3(side * 0.49, 0.7, 0), Vector3(0.2, 0.32, 0.22), Palette.PLAYERS[index % 6])
		)
		limbs.append(ball(Vector3(side * 0.24, 0.15, 0.1), Vector3(0.3, 0.22, 0.42), Palette.NAVY))
	hat = ball(Vector3(0, 1.6, 0), Vector3(0.17, 0.23 + hat_index * 0.08, 0.17), Palette.YELLOW)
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
	body.add_child(node)
	return node


func animate(delta: float, velocity: Vector3, alive: bool, facing: Vector3) -> void:
	phase += delta
	var speed := Vector2(velocity.x, velocity.z).length()
	var bounce := sin(phase * 15.0) * Feel.RUN_BOB * minf(speed / 5.0, 1.0)
	body.scale = Vector3(1 - bounce * 0.4, 1 + bounce, 1 - bounce * 0.4)
	body.rotation.z = -velocity.x * Feel.RUN_LEAN * 0.1
	if facing.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(facing.x, facing.z), delta * 12)
	for index: int in range(limbs.size()):
		limbs[index].rotation.x = sin(phase * 15 + index * PI) * speed * 0.1
	for eye: MeshInstance3D in eyes:
		eye.scale.y = 0.025 if fmod(phase, Feel.BLINK_INTERVAL) < 0.12 else 0.25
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
