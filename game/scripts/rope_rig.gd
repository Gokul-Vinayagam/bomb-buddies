class_name RopeRig
extends Node3D

const LINKS_PER_SPAN := 3
var anchors: Array[RigidBody3D] = []
var links: Array[RigidBody3D] = []
var joints: Array[PinJoint3D] = []
var commanded: Array[Vector3] = []
var active := false


func build(players: Array[Dictionary], authority: bool) -> void:
	active = authority
	for player: Dictionary in players:
		var anchor := make_body(Vector3(player["p"]) + Vector3.UP * 0.8, 3.0, false)
		anchor.gravity_scale = 0.0
		anchor.linear_damp = 0.0
		anchor.freeze = not authority
		anchors.append(anchor)
		commanded.append(Vector3.ZERO)
	for slot: int in range(players.size() - 1):
		var left := anchors[slot]
		var right := anchors[slot + 1]
		var previous := left
		for index: int in range(LINKS_PER_SPAN):
			var weight := float(index + 1) / (LINKS_PER_SPAN + 1)
			var link := make_body(left.position.lerp(right.position, weight), 0.15, true)
			links.append(link)
			pin(previous, link, (previous.position + link.position) * 0.5)
			previous = link
		pin(previous, right, (previous.position + right.position) * 0.5)


func make_body(pos: Vector3, mass_value: float, visible_link: bool) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.position = pos
	body.mass = mass_value
	body.collision_layer = 0
	body.collision_mask = 0
	body.can_sleep = false
	body.linear_damp = 0.5
	body.angular_damp = 2.0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.12
	shape.shape = sphere
	body.add_child(shape)
	if visible_link and DisplayServer.get_name() != "headless":
		var mesh := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.09
		ball.height = 0.18
		ball.radial_segments = 8
		ball.rings = 4
		mesh.mesh = ball
		mesh.material_override = Palette.material(Palette.YELLOW)
		body.add_child(mesh)
	add_child(body)
	return body


func pin(left: RigidBody3D, right: RigidBody3D, pos: Vector3) -> void:
	var joint := PinJoint3D.new()
	joint.position = pos
	add_child(joint)
	joint.node_a = joint.get_path_to(left)
	joint.node_b = joint.get_path_to(right)
	joint.set_param(PinJoint3D.PARAM_BIAS, 0.3)
	joint.set_param(PinJoint3D.PARAM_DAMPING, 1.0)
	joint.set_param(PinJoint3D.PARAM_IMPULSE_CLAMP, 3.0)
	joints.append(joint)


func pull(players: Array[Dictionary]) -> void:
	if not active:
		return
	for slot: int in range(anchors.size()):
		# Feed only the native joint solver's velocity change into authority.
		var correction := (anchors[slot].linear_velocity - commanded[slot]).limit_length(0.6)
		players[slot]["v"] = Vector3(players[slot]["v"]) + Vector3(0, correction.y, 0)
		players[slot]["impulse"] = (
			Vector3(players[slot]["impulse"]) + Vector3(correction.x, 0, correction.z)
		)


func follow(players: Array[Dictionary]) -> void:
	for slot: int in range(anchors.size()):
		var target := Vector3(players[slot]["p"]) + Vector3.UP * 0.8
		if anchors[slot].position.distance_to(target) > 4.0:
			reset_links(players)
		anchors[slot].position = target
		commanded[slot] = Vector3(players[slot]["v"]).limit_length(25.0) if active else Vector3.ZERO
		anchors[slot].linear_velocity = commanded[slot]


func reset_links(players: Array[Dictionary]) -> void:
	for span: int in range(players.size() - 1):
		for index: int in range(LINKS_PER_SPAN):
			var body := links[span * LINKS_PER_SPAN + index]
			body.position = (
				Vector3(players[span]["p"]).lerp(
					players[span + 1]["p"], float(index + 1) / (LINKS_PER_SPAN + 1)
				)
				+ Vector3.UP * 0.8
			)
			body.linear_velocity = Vector3.ZERO
			body.angular_velocity = Vector3.ZERO
