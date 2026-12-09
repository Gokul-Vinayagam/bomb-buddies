extends Node3D

var menu: MenuUI
var world: WorldView
var sim: MatchSim
var controls: PartyControls
var running := false
var auto_test := false
var local_slot := 0


func _ready() -> void:
	menu = MenuUI.new()
	add_child(menu)
	menu.play_requested.connect(start_local)
	menu.leave_requested.connect(leave)
	var args := OS.get_cmdline_user_args()
	if "--smoke" in args:
		auto_test = true
		start_local(0, 0, true)


func start_local(mode: int, arena: int, _bots: bool) -> void:
	sim = MatchSim.new()
	sim.setup(mode, arena)
	world = WorldView.new()
	add_child(world)
	if DisplayServer.get_name() != "headless":
		world.build(mode, arena)
	menu.match_hud(mode)
	controls = PartyControls.new()
	menu.content.add_child(controls)
	running = true


func _physics_process(_delta: float) -> void:
	if not running:
		return
	var inputs: Array[int] = []
	for slot: int in range(sim.players.size()):
		inputs.append(
			controls.sample() if slot == local_slot and not auto_test else BuddyBot.input(sim, slot)
		)
	sim.step(inputs)
	if sim.over:
		running = false
		Profile.reward(sim.winner == local_slot)
		menu.results(
			"Buddy %s wins!" % Palette.MARKERS[maxi(sim.winner, 0)], sim.winner == local_slot
		)
	if auto_test and sim.tick >= 180:
		print("PASS single-player arena, six bots, 180 physics ticks")
		get_tree().quit()


func _process(delta: float) -> void:
	if not running:
		return
	if DisplayServer.get_name() != "headless":
		world.render(sim, delta, local_slot)
	menu.timer_label.text = "%02d" % maxi(0, (sim.duration - sim.tick) / 60)


func leave() -> void:
	running = false
	if is_instance_valid(world):
		world.queue_free()
	menu.lobby()
