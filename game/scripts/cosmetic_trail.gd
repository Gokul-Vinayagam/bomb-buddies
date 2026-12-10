class_name CosmeticTrail
extends Node3D

var pieces: Array[MeshInstance3D] = []
var ages: Array[float] = []
var style := 0
var budget := 12
var clock := 0.0
var cursor := 0
var previous := Vector3.ZERO


func build(choice: int) -> void:
	style = choice
	if style == 0:
		return
	for index: int in range(12):
		var piece := MeshInstance3D.new()
		if style == 2:
			var box := BoxMesh.new()
			box.size = Vector3(0.12, 0.04, 0.18)
			piece.mesh = box
		elif style == 3:
			var ring := TorusMesh.new()
			ring.inner_radius = 0.08
			ring.outer_radius = 0.13
			ring.rings = 8
			ring.ring_segments = 4
			piece.mesh = ring
		else:
			var sphere := SphereMesh.new()
			sphere.radius = 0.12
			sphere.height = 0.24
			sphere.radial_segments = 6
			sphere.rings = 3
			piece.mesh = sphere
		piece.material_override = Palette.material(
			(
				Palette.PLAYERS[index % 6]
				if style == 2
				else (Palette.TEAL if style == 3 else Palette.YELLOW)
			)
		)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.hide()
		add_child(piece)
		pieces.append(piece)
		ages.append(1.0)


func sample(pos: Vector3, moving: bool, delta: float) -> void:
	if style == 0:
		return
	clock += delta
	if moving and clock >= 0.06 and pos.distance_to(previous) > 0.12:
		clock = 0.0
		cursor = (cursor + 1) % maxi(1, budget)
		pieces[cursor].position = pos + Vector3.UP * 0.15
		ages[cursor] = 0.0
		previous = pos
	for index: int in range(pieces.size()):
		ages[index] += delta
		pieces[index].visible = ages[index] < 0.65 and index < budget
		pieces[index].scale = Vector3.ONE * maxf(0.01, 1.0 - ages[index] / 0.65)
		pieces[index].rotation += Vector3(1, 2, 1) * delta
