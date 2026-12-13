extends GutTest


func test_interfaces_prefer_wifi_and_limit_prefixes() -> void:
	var interfaces: Array[Dictionary] = [
		{"interface": "tun0", "ipv4": "10.0.0.1"},
		{"interface": "eth0", "ipv4": "172.18.0.1"},
		{"interface": "wlan0", "ipv4": "192.168.251.13"},
		{"interface": "public", "ipv4": "172.99.0.1"},
		{"interface": "loopback", "ipv4": "127.0.0.1"}
	]
	var ranked := LanAddresses.candidates(interfaces)
	assert_eq(ranked.size(), 3)
	assert_eq(ranked[0]["interface"], "wlan0")
	assert_eq(LanAddresses.prefixes(interfaces)[0], "192.168.251.")
	assert_false(LanAddresses.is_local_ipv4("172.32.0.1"))
	assert_true(LanAddresses.is_local_ipv4("172.31.255.254"))


func test_discovery_budget_and_invalid_rooms() -> void:
	var discovery := LanDiscovery.new()
	discovery.scan_prefixes = ["10.1.2.", "172.22.5.", "192.168.211."]
	discovery.gateways = ["10.1.2.1"]
	var visited: Dictionary = {}
	for scan: int in range(60):
		var targets := discovery.next_targets()
		assert_lte(targets.size(), LanDiscovery.PROBE_BUDGET)
		for target: String in targets:
			visited[target] = true
	assert_true(visited.has("192.168.211.254"))
	assert_false(LanDiscovery.valid_room({"game": "BB1", "name": "x", "count": 7}))
	assert_false(LanDiscovery.valid_room({"game": "BB1", "name": "x", "count": "2"}))
	assert_false(LanDiscovery.valid_room({"game": "BB1", "name": "x".repeat(25), "count": 2}))
	assert_true(LanDiscovery.valid_room({"game": "BB1", "name": "x", "count": 2}))
	discovery.free()


func test_delta_rejects_wrong_baseline_count_or_mask() -> void:
	var sim := MatchSim.new()
	sim.setup(0, 0, 4)
	var full := PacketCodec.encode(sim, 0, {})
	full[14] |= 32
	assert_true(PacketCodec.decode(full, {}).is_empty())
	sim.tick = 10
	var decoded := PacketCodec.decode(PacketCodec.encode(sim, 0, {}), {})
	sim.tick = 12
	var delta := PacketCodec.encode(sim, 0, decoded)
	var broken := decoded.duplicate(true)
	broken["records"].pop_back()
	assert_true(PacketCodec.decode(delta, {10: broken}).is_empty())
	assert_false(PacketCodec.decode(delta, {10: decoded}).is_empty())


func test_close_clears_old_host_clock_and_loss() -> void:
	var session := PartySession.new()
	add_child_autofree(session)
	session.snapshots.clock_ready = true
	session.snapshots.offset_ms = 50000
	session.snapshots.lost = 20
	session.ping_clock = 7
	session.close()
	assert_false(session.snapshots.clock_ready)
	assert_eq(session.snapshots.lost, 0)
	assert_eq(session.ping_clock, 0.0)


func test_smaller_party_invalidates_old_slot_reservations() -> void:
	var session := PartySession.new()
	session.members = {1: {"slot": 0}, 10: {"slot": 3}, 20: {"slot": 4}, 30: {"slot": 5}}
	session.reservations = {"gone": {"slot": 1}}
	session.compact_members()
	assert_true(session.reservations.is_empty())
	assert_eq(session.members[30]["slot"], 3)
	session.free()


func test_connected_discovery_sends_no_probes() -> void:
	var discovery := LanDiscovery.new()
	discovery.scan_prefixes = ["127.0.0."]
	discovery.discovery_port = 47979
	add_child_autofree(discovery)
	discovery.scanning = false
	discovery._process(1.0)
	assert_eq(discovery.targets_sent, 0)


func test_climb_reset_clears_stale_targets_and_impulses() -> void:
	var sim := MatchSim.new()
	sim.setup(2, 0, 6)
	sim.bot_targets[0] = 23
	sim.players[0]["impulse"] = Vector3(20, 20, 20)
	sim.checkpoint = 4
	sim.eliminate(0)
	assert_true(sim.bot_targets.is_empty())
	assert_eq(sim.task_progress, 4)
	assert_eq(sim.players[0]["impulse"], Vector3.ZERO)
	assert_eq(sim.players[0]["p"], ArenaMap.climb_target(3, 0))


func test_climb_cannot_win_in_midair_or_by_timeout() -> void:
	var sim := MatchSim.new()
	sim.setup(2, 0, 6)
	sim.task_progress = 23
	for slot: int in range(6):
		sim.players[slot]["p"] = ArenaMap.climb_target(23, slot)
		sim.players[slot]["ground"] = false
	sim.step_rope()
	assert_false(sim.over)
	for slot: int in range(6):
		sim.players[slot]["ground"] = true
	sim.step_rope()
	assert_eq(sim.winner, 0)
	var timeout := MatchSim.new()
	timeout.setup(2, 0, 6)
	timeout.duration = 1
	timeout.step([0, 0, 0, 0, 0, 0])
	assert_eq(timeout.winner, -1)


func test_catalog_preserves_old_unlocks_and_never_double_charges() -> void:
	var profile := {"coins": 100, "unlocked": [0, 1]}
	assert_true(CosmeticCatalog.equip(profile, "hat1").begins_with("Equipped"))
	assert_eq(profile["coins"], 100)
	CosmeticCatalog.equip(profile, "trail1")
	assert_eq(profile["coins"], 20)
	CosmeticCatalog.equip(profile, "trail1")
	assert_eq(profile["coins"], 20)
	assert_eq(profile["trail"], 1)
	CosmeticCatalog.equip(profile, "trail2")
	assert_eq(profile["trail"], 1)
	assert_eq(profile["coins"], 20)


func test_wiring_and_sorted_fuses_require_correct_host_inputs() -> void:
	assert_eq(RepairTask.advance(1, 0, Motion.GRAB_BIT | Motion.THROW_BIT, 0, 0), 0)
	var progress := 0
	for fuse: int in range(1, 7):
		var bits := Motion.EMOTE_BIT | (fuse << 16)
		progress = RepairTask.advance(2, progress, bits, 0, 0)
		assert_eq(RepairTask.advance(2, progress, bits, bits, 0), progress)
	assert_eq(progress, 6)
	assert_eq(RepairTask.advance(2, 0, Motion.EMOTE_BIT | (3 << 16), 0, 0), 0)
	var sim := MatchSim.new()
	sim.setup(4, 0, 6)
	sim.saboteur = 5
	sim.players[0]["p"] = Vector3(20, 0, 20)
	sim.step([Motion.EMOTE_BIT | Motion.GRAB_BIT, 0, 0, 0, 0, 0])
	assert_eq(sim.task_progress, 0)


func test_replay_captures_scene_state_without_aliasing_authority() -> void:
	var sim := MatchSim.new()
	sim.setup(0, 0, 4)
	var world := WorldView.new()
	add_child_autofree(world)
	world.camera = Camera3D.new()
	world.add_child(world.camera)
	var replay := PartyReplay.new()
	replay.event({"kind": "boom", "p": Vector3.ONE, "type": 2})
	replay.record(0.05, sim, world)
	var first: Vector3 = sim.players[0]["p"]
	sim.players[0]["p"] += Vector3.UP * 5
	sim.bombs.clear()
	assert_eq(replay.frames[0]["players"][0]["p"], first)
	assert_eq(replay.frames[0]["bombs"].size(), 4)
	assert_eq(replay.frames[0]["events"][0]["kind"], "boom")
	assert_true(replay.pending_events.is_empty())
	for frame: int in range(130):
		replay.record(0.05, sim, world)
	assert_eq(replay.frames.size(), PartyReplay.CAPACITY)


func test_arbitrary_control_positions_clamp_and_survive_profile_serialization() -> void:
	var controls := PartyControls.new()
	add_child_autofree(controls)
	controls.size = Vector2(1000, 450)
	controls.use_positions(PartyControls.DEFAULT_POSITIONS)
	await get_tree().process_frame
	controls.editing = true
	var press := InputEventScreenTouch.new()
	press.index = 4
	press.pressed = true
	press.position = controls.action_buttons[0].global_position + Vector2(10, 10)
	controls._input(press)
	var move := InputEventScreenDrag.new()
	move.index = 4
	move.position = controls.global_position + Vector2(387, 132)
	controls._input(move)
	await get_tree().process_frame
	assert_almost_eq(controls.action_buttons[0].position.x, 377.0, 1.0)
	assert_almost_eq(controls.action_buttons[0].position.y, 122.0, 1.0)
	var released := InputEventScreenTouch.new()
	released.index = 4
	released.pressed = false
	controls._input(released)
	var decoded: Dictionary = JSON.parse_string(JSON.stringify(controls.positions))
	assert_true(PartyControls.valid_positions(decoded))
	controls.use_positions(decoded)
	controls.move_control(1, Vector2(-50, 900))
	await get_tree().process_frame
	assert_eq(controls.action_buttons[0].position, Vector2(0, 386))
	assert_false(PartyControls.valid_positions({"0": [0.1]}))


func test_multiple_touch_buttons_and_stick_release_independently() -> void:
	var controls := PartyControls.new()
	add_child_autofree(controls)
	controls.size = Vector2(1000, 400)
	await get_tree().process_frame
	for index: int in range(2):
		var touch := InputEventScreenTouch.new()
		touch.index = index
		touch.pressed = true
		touch.position = controls.action_buttons[index].get_global_rect().get_center()
		controls._input(touch)
	assert_true(bool(controls.sample() & Motion.JUMP_BIT))
	assert_true(bool(controls.sample() & Motion.THROW_BIT))
	var stick_touch := InputEventScreenTouch.new()
	stick_touch.index = 2
	stick_touch.pressed = true
	stick_touch.position = controls.stick.get_global_rect().get_center()
	controls._input(stick_touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = stick_touch.position + Vector2(40, 0)
	controls._input(drag)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.pressed = false
	controls._input(release)
	assert_false(bool(controls.sample() & Motion.JUMP_BIT))
	assert_true(bool(controls.sample() & Motion.THROW_BIT))
	assert_gt(Motion.axis(controls.sample()).x, 0.5)
	controls._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(controls.sample(), 0)


func test_safe_area_includes_top_bottom_and_invalid_fallback() -> void:
	var margins := Comfort.safe_margins(
		Rect2i(40, 20, 1880, 1020), Vector2i(2000, 1080), Vector2(1000, 540)
	)
	assert_eq(margins, Vector4(40, 30, 60, 40))
	assert_eq(Comfort.safe_margins(Rect2i(), Vector2i.ZERO, Vector2.ONE), Vector4(20, 20, 20, 20))


func test_climb_lower_platform_fall_restores_checkpoint() -> void:
	var sim := MatchSim.new()
	sim.setup(2, 0, 6)
	sim.task_progress = 7
	sim.checkpoint = 4.0
	for slot: int in range(6):
		sim.players[slot]["p"] = ArenaMap.climb_target(6, slot)
		sim.players[slot]["ground"] = true
	sim.players[5]["p"] = ArenaMap.climb_target(3, 5)
	sim.step_rope()
	assert_eq(sim.task_progress, 4)
	assert_eq(sim.players[0]["p"], ArenaMap.climb_target(3, 0))
	assert_eq(sim.players[5]["p"], ArenaMap.climb_target(3, 5))
	assert_false(sim.over)
