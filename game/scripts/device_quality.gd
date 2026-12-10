class_name DeviceQuality
extends RefCounted

const LEVELS: Array[String] = ["Low", "Medium", "High"]
const PARTICLES: Array[int] = [8, 16, 32]
var level := 2
var below_target := 0.0
var automatic := true


func configure(viewport: Viewport) -> void:
	var profile: Node = Engine.get_main_loop().root.get_node("Profile")
	var choice: String = profile.data["quality"]
	automatic = choice == "Auto"
	level = LEVELS.find(choice) if not automatic else (0 if OS.get_processor_count() <= 4 else 1)
	if automatic and OS.get_name() != "Android":
		level = 2
	apply(viewport)


func sample(fps: float, delta: float) -> bool:
	if not automatic or level == 0:
		below_target = 0.0
		return false
	below_target = below_target + delta if fps < 55.0 else 0.0
	if below_target + 0.00001 < 3.0:
		return false
	level -= 1
	below_target = 0.0
	DiagnosticsService.record("quality", "Sustained FPS below 55 for 3 s; now " + LEVELS[level])
	return true


func apply(viewport: Viewport, world: WorldView = null) -> void:
	viewport.scaling_3d_scale = [0.7, 0.85, 1.0][level]
	viewport.msaa_3d = Viewport.MSAA_DISABLED if level == 0 else Viewport.MSAA_2X
	viewport.positional_shadow_atlas_size = [512, 1024, 2048][level]
	Engine.max_fps = 60
	if world != null and world.sun != null:
		world.sun.shadow_enabled = level > 0
		world.sun.directional_shadow_max_distance = 35.0 if level == 1 else 55.0
		for effect: ExplosionView in world.explosions:
			effect.particles.amount = PARTICLES[level]

		for trail: CosmeticTrail in world.trails:
			trail.budget = [4, 8, 12][level]
