class_name ExplosionView
extends Node3D

var age := 0.0
var active := false
var ring: MeshInstance3D
var flash: MeshInstance3D
var splash := false
var celebration := false
var particles: GPUParticles3D


func _ready() -> void:
	visible = false
	ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 16
	torus.ring_segments = 8
	ring.mesh = torus
	ring.material_override = Palette.material(Palette.YELLOW, 1)
	add_child(ring)
	flash = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 6
	flash.mesh = sphere
	flash.material_override = Palette.material(Palette.ORANGE, 1.5)
	add_child(flash)
	particles = GPUParticles3D.new()
	particles.amount = 32
	particles.lifetime = Feel.EXPLOSION_LIFE
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.emitting = false
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 180
	process.initial_velocity_min = 3
	process.initial_velocity_max = 9
	process.gravity = Vector3(0, -12, 0)
	process.scale_min = 0.1
	process.scale_max = 0.3
	process.color = Palette.YELLOW
	particles.process_material = process
	var cube := BoxMesh.new()
	cube.material = Palette.material(Palette.PINK)
	particles.draw_pass_1 = cube
	add_child(particles)


func trigger(pos: Vector3, type: int) -> void:
	splash = false
	celebration = false
	position = pos
	age = 0
	active = true
	visible = true
	flash.visible = true
	var mat: StandardMaterial3D = flash.material_override
	mat.albedo_color = Palette.TEAL if type == 2 else Palette.ORANGE
	particles.restart()
	particles.emitting = true


func _process(delta: float) -> void:
	if not active:
		return
	age += delta
	ring.scale = Vector3.ONE * (0.5 + age * 9)
	flash.scale = Vector3.ONE * maxf(0.01, 3.0 - age * 12)
	flash.visible = (
		age < 0.25
		and not splash
		and not celebration
		and not Comfort.enabled("reduced_motion", false)
	)
	ring.visible = not celebration
	if age >= Feel.EXPLOSION_LIFE:
		active = false
		visible = false


func trigger_splash(pos: Vector3) -> void:
	trigger(pos, 2)
	splash = true
	flash.hide()


func trigger_confetti(pos: Vector3) -> void:
	trigger(pos, 0)
	celebration = true
	flash.hide()
	ring.hide()
