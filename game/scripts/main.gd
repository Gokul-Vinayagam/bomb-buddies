extends Node3D

var rope: RopeRig
var scheduled := EventSchedule.new()
var quality := DeviceQuality.new()
var menu: MenuUI
var world: WorldView
var sim: MatchSim
var controls: PartyControls
var session: PartySession
var discovery: LanDiscovery
var running := false
var auto_test := false
var local_slot := 0
var sequence := 0
var pending: Array[Dictionary] = []
var predicted: Dictionary = {}
var test_ticks := 0
var test_mode := 0
var test_arena := 0
var test_wait := 0.0
var test_host := false
var test_players := 6
var is_saboteur := false
var puzzle: RepairPanel
var repair_station := -1
var repair_progress := 0
var notices: Array[Dictionary] = []
var visual_error := Vector3.ZERO
var audio: PartyAudio
var vote_visible := false
var replay := PartyReplay.new()
var podium := false
var podium_clock := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	auto_test = "--integration" in args or "--smoke" in args
	for arg: String in args:
		if arg.begins_with("--identity="):
			Profile.data["uuid"] = arg.trim_prefix("--identity=").md5_text()
			Profile.data["token"] = arg.sha256_text()
		if arg.begins_with("--ticks="):
			test_ticks = int(arg.trim_prefix("--ticks="))
		if arg.begins_with("--players="):
			test_players = clampi(int(arg.trim_prefix("--players=")), 4, 6)
		if arg.begins_with("--mode="):
			test_mode = int(arg.trim_prefix("--mode="))
		if arg.begins_with("--arena="):
			test_arena = int(arg.trim_prefix("--arena="))
	if not auto_test:
		quality.configure(get_viewport())
	menu = MenuUI.new()
	add_child(menu)
	menu.play_requested.connect(start_local)
	menu.leave_requested.connect(leave)
	menu.vote_requested.connect(
		func(target: int) -> void:
			if session.peer != null and not session.hosting:
				session.cast_vote.rpc_id(1, target)
			elif sim.vote_until > sim.tick:
				sim.votes[local_slot] = target
	)
	menu.host_requested.connect(host_room)
	menu.join_requested.connect(join_room)
	menu.online_requested.connect(online_room)
	session = PartySession.new()
	session.name = "Session"
	add_child(session)
	session.round_started.connect(start_remote)
	session.state_received.connect(receive_snapshot)
	session.event_received.connect(on_event)
	session.host_lost.connect(
		func() -> void:
			leave()
			menu.status.text = "Host left. Start or join another party."
			if auto_test:
				print("PASS HOST_LEFT clean lobby return")
				get_tree().quit()
	)
	session.notice.connect(
		func(text: String) -> void:
			if is_instance_valid(menu.status):
				menu.status.text = text
			print(text)
	)
	session.roster_changed.connect(
		func(count: int) -> void:
			if is_instance_valid(menu.status):
				menu.status.text = "%d buddies ready. Host can start the party." % count
	)
	if not auto_test:
		discovery = LanDiscovery.new()
		add_child(discovery)
		discovery.rooms_changed.connect(menu.update_rooms)
		session.discovery = discovery
	if not auto_test and not bool(Profile.data.get("onboarded", false)):
		menu.onboarding()
	if "--smoke" in args:
		test_ticks = 180
		start_local(test_mode, test_arena, true)
	elif "--online-host" in args:
		test_host = true
		online_room("ws://127.0.0.1:9080", "", [])
	elif "--host" in args:
		test_host = true
		host_room()
	else:
		for arg: String in args:
			if arg.begins_with("--online-join="):
				online_room("ws://127.0.0.1:9080", arg.trim_prefix("--online-join="), [])
			if arg.begins_with("--join="):
				join_room(arg.trim_prefix("--join="))
		if "--solo" in args:
			start_local(test_mode, test_arena, true)


func host_room() -> void:
	var error := session.host()
	if error != OK:
		menu.status.text = "Could not open a room (%d). Try again." % error
		return
	var addresses := LanAddresses.candidates(DiagnosticsService.interfaces())
	var options: Array[String] = []
	for entry: Dictionary in addresses.slice(0, 3):
		var address := str(entry["ipv4"])
		options.append("%s: %s · %s" % [entry["interface"], address, RoomCode.encode(address)])
	menu.status.text = (
		"Room open. Share the IP/code for your hotspot.\n" + "\n".join(options)
		if not options.is_empty()
		else "Room open, but no LAN IPv4 was found. Enable a hotspot or join Wi-Fi, then reopen the room."
	)
	menu.start_button.text = "START PARTY"


func join_room(value: String) -> void:
	var address := (
		RoomCode.decode(value) if value.length() in [4, 8] and not "." in value else value
	)
	DiagnosticsService.record(
		"room_code_or_ip", "decoded=%s valid=%s" % [address, address.is_valid_ip_address()]
	)
	var error := session.join(address)
	menu.status.text = (
		"Finding your buddies…" if error == OK else "Enter a valid room code or local IP address."
	)


func start_local(mode: int, arena: int, bots: bool) -> void:
	if session.peer != null and not session.hosting:
		menu.status.text = "The host starts the match."
		return
	if not bots and session.members.size() < 4:
		menu.status.text = "Need at least four buddies, or enable bots."
		return
	var count := 6
	if not bots:
		count = session.members.size()
		session.compact_members()
	create_match(mode, arena, 0, count)
	is_saboteur = sim.saboteur == 0
	if session.hosting:
		sim.human_slots.clear()
		for member: Dictionary in session.members.values():
			sim.human_slots.append(int(member["slot"]))
		session.start_match(mode, arena, sim)


func start_remote(mode: int, arena: int, slot: int, role: bool, count: int) -> void:
	create_match(mode, arena, slot, count)
	is_saboteur = role


func create_match(mode: int, arena: int, slot: int, count: int = 6) -> void:
	scheduled = EventSchedule.new()
	repair_station = -1
	repair_progress = 0
	local_slot = slot
	podium = false
	replay = PartyReplay.new()
	replay.sound_requested.connect(
		func(kind: String, pos: Vector3) -> void:
			if is_instance_valid(audio):
				audio.play_sound(kind, pos)
	)
	vote_visible = false
	sequence = 0
	pending.clear()
	sim = MatchSim.new()
	sim.setup(mode, arena, count)
	if test_ticks > 0:
		sim.duration = test_ticks
	if mode == 2:
		rope = RopeRig.new()
		add_child(rope)
		rope.build(sim.players, session.peer == null or session.hosting)
	predicted = sim.players[local_slot].duplicate(true)
	world = WorldView.new()
	add_child(world)
	if DisplayServer.get_name() != "headless":
		var looks := session.appearances() if session.hosting else session.looks.duplicate()
		if session.peer == null:
			looks = session.appearances()
			looks[local_slot] = BuddyAppearance.local()
		world.build(mode, arena, count, looks)
		quality.configure(get_viewport())
		quality.apply(get_viewport(), world)
		audio = PartyAudio.new()
		add_child(audio)
		audio.arena = arena
	menu.match_hud(mode)
	if mode == 4 and not auto_test:
		menu.button_at(menu.content, "OPEN REPAIR PANEL", open_repair)
	controls = PartyControls.new()
	menu.content.add_child(controls)
	controls.emote_requested.connect(
		func() -> void:
			menu.emote_menu(
				func(index: int) -> void:
					if session.peer != null and not session.hosting:
						session.select_emote.rpc_id(1, index)
					else:
						sim.players[local_slot]["emote"] = index
						sim.players[local_slot]["emote_until"] = sim.tick + 180
			)
	)
	running = true
	print("MATCH_STARTED mode=%d slot=%d" % [mode, slot])


func _physics_process(_delta: float) -> void:
	if not running or sim.over:
		return
	var bits := (
		BuddyBot.input(sim, local_slot)
		if auto_test
		else (puzzle.sample() if is_instance_valid(puzzle) else controls.sample())
	)
	if session.peer != null and not session.hosting:
		sequence += 1
		pending.append({"seq": sequence, "bits": bits, "tick": sim.tick})
		if pending.size() > 120:
			pending.pop_front()
		var recent := PackedInt32Array()
		for offset: int in range(1, mini(4, pending.size())):
			recent.append(int(pending[pending.size() - 1 - offset]["bits"]))
		session.submit_inputs.rpc_id(1, sequence, bits, session.snapshots.last_tick, recent)
		Motion.step(predicted, bits, ArenaMap.platforms(sim.mode, sim.arena, sim.tick))
		sim.players[local_slot] = predicted.duplicate(true)
		sim.tick += 1
	else:
		var inputs: Array[int] = []
		for slot: int in range(sim.players.size()):
			if slot == local_slot:
				inputs.append(bits)
			else:
				inputs.append(
					session.inputs_for(slot) if session.hosting else BuddyBot.input(sim, slot)
				)
		if is_instance_valid(rope):
			rope.pull(sim.players)
		sim.step(inputs)
		if is_instance_valid(rope):
			rope.follow(sim.players)
		for index: int in range(sim.events.size()):
			var event: Dictionary = sim.events[index]
			event["event_id"] = "%d:%d" % [sim.tick, index]
			event["present_ms"] = Time.get_ticks_msec() + EventSchedule.LEAD_MS
			event["final"] = sim.over
			if str(event["kind"]) == "end" and not auto_test:
				event["present_ms"] += 1000
			on_event(event)
			if session.hosting:
				session.receive_event.rpc(event)
		if session.hosting and sim.tick % 2 == 0:
			session.broadcast_state()


func receive_snapshot(bytes: PackedByteArray) -> void:
	if not running:
		return
	var frame := session.snapshots.add(bytes)
	if frame.is_empty():
		return
	var before: Vector3 = predicted["p"]
	predicted = frame["players"][local_slot].duplicate(true)
	while not pending.is_empty() and int(pending.front()["seq"]) <= int(frame["ack"]):
		pending.pop_front()
	for command: Dictionary in pending:
		Motion.step(
			predicted,
			int(command["bits"]),
			ArenaMap.platforms(sim.mode, sim.arena, int(command["tick"]))
		)
	visual_error += before - Vector3(predicted["p"])
	visual_error = visual_error.limit_length(1.5)
	sim.tick = int(frame["tick"]) + roundi(session.snapshots.ping_ms * 0.03)
	sim.players = frame["players"]
	sim.players[local_slot] = predicted.duplicate(true)
	if is_instance_valid(rope):
		rope.follow(sim.players)
	sim.bombs = frame["bombs"]
	sim.water = float(frame["water"])
	sim.carrier = int(frame["carrier"])
	sim.fuse = int(frame["fuse"])
	sim.task_progress = int(frame["tasks"])
	sim.vote_until = int(frame["vote_until"])
	sim.flags.assign(frame["flags"])
	sim.scores.assign(frame["scores"])
	if bool(frame["over"]):
		sim.winner = int(frame["winner"])


func server_now() -> float:
	return (
		Time.get_ticks_msec()
		+ (session.snapshots.offset_ms if session.peer != null and not session.hosting else 0.0)
	)


func on_event(event: Dictionary) -> void:
	scheduled.enqueue(event, server_now())


func present_event(event: Dictionary) -> void:
	var kind := str(event.get("kind", ""))
	if kind == "repair" and int(event["slot"]) == local_slot:
		repair_station = int(event["station"])
		repair_progress = int(event["progress"])
		if is_instance_valid(puzzle) and puzzle.station == repair_station:
			puzzle.acknowledge(
				repair_progress,
				bool(event.get("completed", false)),
				bool(event.get("finished", false))
			)
	if kind == "boom":
		DiagnosticsService.record(
			"boom_deadline",
			(
				"%s lateness_ms=%.1f clock_ready=%s"
				% [
					event.get("event_id", ""),
					event["late_ms"],
					session.hosting or session.snapshots.clock_ready
				]
			)
		)
	if kind == "end":
		if running:
			sim.winner = int(event["slot"])
			sim.saboteur = int(event.get("saboteur", -1))
			finish_match()
	elif running and DisplayServer.get_name() != "headless":
		if kind == "boom":
			world.boom(event)
			audio.play_sound("boom", event["p"])
		elif kind == "eliminated":
			world.ragdoll(
				int(event["slot"]),
				Vector3(event["p"]) - Vector3.UP,
				bool(event.get("final", false))
			)
		elif kind == "throw":
			audio.play_sound("throw", event["p"])


func finish_match() -> void:
	if not running:
		return
	running = false
	if is_instance_valid(puzzle):
		puzzle.queue_free()
	if not auto_test and is_instance_valid(world):
		replay.record(0.05, sim, world)
	if is_instance_valid(world) and DisplayServer.get_name() != "headless":
		world.finish_effects()
	if not auto_test:
		replay.start()
		podium = true
		podium_clock = 0
	var won := sim.winner == local_slot
	if sim.mode == 2:
		won = sim.winner >= 0
	elif sim.mode == 5:
		won = sim.winner == local_slot % 2
	elif sim.mode == 4:
		won = (
			(sim.winner == local_slot)
			if is_saboteur
			else (sim.winner != sim.saboteur and sim.winner >= 0)
		)
	if not auto_test:
		Profile.reward(won)
	menu.results(
		(
			"Buddy %s takes the podium!" % Palette.MARKERS[maxi(sim.winner, 0)]
			if sim.winner >= 0
			else (
				"The climb timed out — bring every buddy to the summit!"
				if sim.mode == 2
				else "A spectacular draw!"
			)
		),
		won
	)
	print(
		(
			"MATCH_COMPLETE mode=%d winner=%d tick=%d slot=%d snapshots=%d"
			% [sim.mode, sim.winner, sim.tick, local_slot, session.snapshots.received]
		)
	)
	if auto_test:
		if sim.mode == 2 and (session.hosting or session.peer == null):
			var summit: Array = []
			for player: Dictionary in sim.players:
				summit.append(
					{
						"slot": player["id"],
						"height": Vector3(player["p"]).y,
						"ground": player["ground"]
					}
				)
			print("CLIMB_SUMMIT ", JSON.stringify(summit))
		if not session.hosting and session.peer != null and session.snapshots.received < 10:
			push_error("Too few snapshots")
			get_tree().quit(2)
		else:
			get_tree().create_timer(0.3).timeout.connect(func() -> void: get_tree().quit())


func _process(delta: float) -> void:
	if session != null:
		for event: Dictionary in scheduled.due(server_now()):
			present_event(event)
	if running and not auto_test and quality.sample(Engine.get_frames_per_second(), delta):
		quality.apply(get_viewport(), world)
	if podium and is_instance_valid(world) and DisplayServer.get_name() != "headless":
		podium_clock += delta
		if replay.playing:
			replay.advance(delta, world)
		else:
			if not world.get_meta("celebrated", false):
				world.set_meta("celebrated", true)
				world.finish_effects()
				world.explosions[0].trigger_confetti(Vector3(-4, 2, 0))
				world.explosions[1].trigger_confetti(Vector3(4, 2, 0))
			for slot: int in range(world.buddies.size()):
				var buddy := world.buddies[slot]
				var winner := (
					slot == sim.winner
					or (sim.mode == 2 and sim.winner >= 0)
					or (sim.mode == 5 and slot % 2 == sim.winner)
				)
				buddy.position = Vector3((slot - 2.5) * 1.8, 2.0 if winner else 0.4, 0)
				buddy.emote = 0 if winner else 3
				buddy.animate(delta, Vector3.ZERO, true, Vector3.BACK)
			world.camera.position = Vector3(0, 7, 15)
			world.camera.look_at(Vector3(0, 1, 0))
	if test_host and not running and sim == null:
		test_wait += delta
		if session.members.size() == test_players:
			start_local(test_mode, test_arena, false)
		elif test_wait > 20:
			push_error("Expected test clients did not connect")
			get_tree().quit(3)
	if not running:
		return
	if is_instance_valid(puzzle):
		if (
			not bool(sim.players[local_slot]["alive"])
			or sim.repair_near(sim.players[local_slot]) != puzzle.station
		):
			puzzle.closed.emit()
			puzzle.queue_free()
		elif puzzle.station == 0:
			puzzle.timing.text = RepairTask.hint(0, repair_progress, sim.tick)
	if session.peer != null and not session.hosting and not session.snapshots.frames.is_empty():
		var render_tick := (
			float(session.snapshots.last_tick)
			+ (Time.get_ticks_msec() - session.snapshots.last_arrival) * 0.06
			- session.snapshots.delay_ticks()
		)
		for slot: int in range(sim.players.size()):
			if slot != local_slot:
				var state := session.snapshots.sample(slot, render_tick)
				if not state.is_empty():
					sim.players[slot] = state
	if DisplayServer.get_name() != "headless":
		world.render(sim, delta, local_slot)
		if is_instance_valid(rope):
			world.render_rope(rope)
		world.buddies[local_slot].position += visual_error
		if not auto_test:
			replay.record(delta, sim, world)
	visual_error *= exp(-delta * 18)
	if sim.mode == 1:
		menu.message.text = (
			"HOT BOMB: Buddy %s · %ds until BOOM"
			% [Palette.MARKERS[sim.carrier], (sim.fuse + 59) / 60]
		)
	elif sim.mode == 2:
		menu.message.text = (
			"Platform %d/24 · Gather on the teal platform; wait for every buddy."
			% (sim.task_progress + 1)
		)
	elif sim.mode == 4:
		menu.message.text = (
			(
				"SECRET: You are the saboteur. GRAB plants a fake bomb."
				if is_saboteur
				else "CREW: Approach a station and open its repair panel."
			)
			+ " · Repairs %d/18" % sim.task_progress
		)
		if repair_station >= 0 and not is_saboteur:
			menu.message.text += " · " + RepairTask.hint(repair_station, repair_progress, sim.tick)
		if sim.vote_until > sim.tick and not vote_visible:
			vote_visible = true
			menu.show_vote(sim.players.size())
		elif sim.vote_until == 0 and vote_visible:
			vote_visible = false
			menu.hide_vote()
	elif sim.mode == 5:
		menu.message.text = (
			"BLUE %d : %d ORANGE · Your team: %s"
			% [sim.scores[0], sim.scores[1], "BLUE" if local_slot % 2 == 0 else "ORANGE"]
		)
	menu.timer_label.text = "%02d" % maxi(0, (sim.duration - sim.tick) / 60)
	var net := session.snapshots
	var diagnostic := DiagnosticsService.instance()
	if diagnostic != null:
		diagnostic.metrics = {
			"ping_ms": net.ping_ms,
			"rtt_available": net.clock_ready,
			"snapshot_gaps": net.lost,
			"snapshots_received": net.received,
			"jitter_ms": net.jitter_ms,
			"snapshot_loss_percent": 100.0 * net.lost / maxi(1, net.lost + net.received)
		}
	menu.debug_label.text = (
		"%d ms RTT · %d ms jitter · %.1f%% loss · %d FPS · 60 Hz"
		% [
			roundi(net.ping_ms),
			roundi(net.jitter_ms),
			100.0 * net.lost / maxi(1, net.lost + net.received),
			Engine.get_frames_per_second()
		]
	)


func leave() -> void:
	if is_instance_valid(puzzle):
		puzzle.queue_free()
	scheduled = EventSchedule.new()
	podium = false
	running = false
	session.close()
	if is_instance_valid(rope):
		rope.queue_free()
	if is_instance_valid(world):
		world.queue_free()
	if is_instance_valid(audio):
		audio.queue_free()
	menu.lobby()


func open_repair() -> void:
	if not running or is_saboteur or not bool(sim.players[local_slot]["alive"]):
		return
	var station := sim.repair_near(sim.players[local_slot])
	if station < 0:
		menu.message.text = "Walk beside a repair station first."
		return
	if is_instance_valid(puzzle):
		return
	puzzle = RepairPanel.new()
	menu.add_child(puzzle)
	puzzle.build(station, repair_progress if repair_station == station else 0)
	controls.set_process_input(false)
	controls.held_buttons = 0
	controls.action_fingers.clear()
	puzzle.closed.connect(
		func() -> void:
			if is_instance_valid(controls):
				controls.set_process_input(true)
	)


func online_room(url: String, code: String, servers: Array) -> void:
	var error := session.connect_online(url, code, servers)
	if error != OK:
		menu.status.text = (
			"Online unavailable (%d). Use WSS and install the WebRTC extension." % error
		)
	else:
		menu.status.text = "Connecting to signaling; awaiting room and ICE negotiation..."
		menu.start_button.text = "START PARTY" if code.is_empty() else "WAITING FOR HOST"
