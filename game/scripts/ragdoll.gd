class_name BuddyRagdoll
extends Node3D

var bodies: Array[RigidBody3D] = []
var age := 0.0
var lifetime := 1.1
var slow := false


func build(buddy: BuddyView, impulse: Vector3, slow_motion: bool) -> void:
	slow = slow_motion
	var offsets: Array[Vector3] = [
		Vector3(0, 0.85, 0),
		Vector3(-0.48, 0.7, 0),
		Vector3(0.48, 0.7, 0),
		Vector3(-0.24, 0.15, 0.1),
		Vector3(0.24, 0.15, 0.1)
	]
	for index: int in range(offsets.size()):
		var body := RigidBody3D.new()
		body.position = buddy.position + offsets[index]
		body.mass = 1.0 if index == 0 else 0.2
		body.collision_layer = 4
		body.collision_mask = 2
		body.gravity_scale = 0.25 if slow else 1.0
		body.linear_velocity = impulse * (0.5 if slow else 1.0)
		body.angular_velocity = Vector3(2, 1, 3) * (0.5 if slow else 1.0)
		var shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.4 if index == 0 else 0.12
		capsule.height = 1.3 if index == 0 else 0.35
		shape.shape = capsule
		body.add_child(shape)
		if DisplayServer.get_name() != "headless":
			var mesh := MeshInstance3D.new()
			var visual := CapsuleMesh.new()
			visual.radius = capsule.radius
			visual.height = capsule.height
			visual.radial_segments = 8
			visual.rings = 4
			mesh.mesh = visual
			mesh.material_override = Palette.material(Palette.PLAYERS[buddy.slot % 6])
			body.add_child(mesh)
		add_child(body)
		bodies.append(body)
		if index > 0:
			var joint := PinJoint3D.new()
			joint.position = body.position
			add_child(joint)
			joint.node_a = joint.get_path_to(bodies[0])
			joint.node_b = joint.get_path_to(body)


func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
