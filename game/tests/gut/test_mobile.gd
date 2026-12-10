extends GutTest


func test_diagnostic_export_and_missing_bridge_are_nonfatal() -> void:
	var service := DiagnosticsService.instance()
	var previous: Object = service.bridge
	service.bridge = RefCounted.new()
	service.native_call("missing_method")
	assert_true(service.latest_issue.contains("cannot missing_method"))
	service.bridge = previous
	service.append_event("discovery_attempt", "127.0.0.2")
	var path := service.export_logs()
	assert_true(FileAccess.file_exists(path))
	var report := FileAccess.get_file_as_string(path)
	for key: String in [
		"Local IP",
		"Multicast",
		"FPS",
		"ping_ms",
		"jitter_ms",
		"snapshot_loss_percent",
		"ERROR",
		"discovery_attempt"
	]:
		assert_true(report.contains(key), key)
	for index: int in range(DiagnosticsService.MAX_EVENTS + 2):
		service.append_event("bounded", str(index))
	assert_eq(service.events.size(), DiagnosticsService.MAX_EVENTS)


func test_subnet_discovery_without_broadcast_or_gateway() -> void:
	var host := LanDiscovery.new()
	host.bind_address = "127.0.0.2"
	host.discovery_port = 47977
	host.broadcast_enabled = false
	host.hosting = true
	host.room = {"game": "BB1", "name": "test", "count": 1}
	host.scan_prefixes = ["127.0.0."]
	add_child_autofree(host)
	var client := LanDiscovery.new()
	client.bind_address = "127.0.0.3"
	client.discovery_port = 47977
	client.broadcast_enabled = false
	client.gateways.clear()
	client.scan_prefixes = ["127.0.0."]
	add_child_autofree(client)
	assert_true(host.available)
	assert_true(client.available)
	await get_tree().create_timer(1.2).timeout
	assert_true(client.rooms.has("127.0.0.2"))
	assert_eq(RoomCode.decode(RoomCode.encode("127.0.0.2")), "127.0.0.2")


func test_adaptive_quality_requires_continuous_three_seconds() -> void:
	var quality := DeviceQuality.new()
	assert_false(quality.sample(54.0, 2.9))
	assert_false(quality.sample(55.0, 0.2))
	assert_false(quality.sample(54.0, 2.9))
	assert_true(quality.sample(54.0, 0.1))
	assert_eq(quality.level, 1)
	assert_true(quality.sample(30.0, 3.0))
	assert_eq(quality.level, 0)
	assert_false(quality.sample(30.0, 3.0))
	quality.level = 2
	quality.automatic = false
	assert_false(quality.sample(30.0, 10.0))


func test_explosion_deadlines_use_server_clock_and_deduplicate() -> void:
	var queue := EventSchedule.new()
	var event := {"kind": "boom", "event_id": "1:0", "present_ms": 10200.0}
	queue.enqueue(event, 10000.0)
	queue.enqueue(event, 10020.0)
	assert_true(queue.due(10199.0).is_empty())
	assert_eq(queue.due(10200.0).size(), 1)
	assert_true(queue.due(10201.0).is_empty())
	queue.enqueue({"event_id": "2:0", "present_ms": 9000.0}, 10300.0)
	assert_eq(queue.due(10300.0)[0]["late_ms"], 1300.0)
	var clock := SnapshotBuffer.new()
	clock.sync(Time.get_ticks_msec(), Time.get_ticks_msec() + 50000)
	assert_almost_eq(clock.offset_ms, 50000.0, 5.0)


func test_repositioned_buttons_keep_action_identity() -> void:
	var controls := PartyControls.new()
	add_child_autofree(controls)
	controls.apply_layout([3, 2, 1, 0])
	assert_eq(controls.action_grid.get_child(0), controls.action_buttons[3])
	assert_eq(controls.action_grid.get_child(3), controls.action_buttons[0])
	controls.action_buttons[0].button_down.emit()
	assert_true(bool(controls.sample() & Motion.JUMP_BIT))
	controls.action_buttons[0].button_up.emit()
	assert_false(bool(controls.sample() & Motion.JUMP_BIT))


func test_native_rope_joints_transfer_force_and_stay_finite() -> void:
	var sim := MatchSim.new()
	sim.setup(2, 0, 4)
	for slot: int in range(4):
		sim.players[slot]["p"] = Vector3(slot * 3.8, 2, 0)
	var rig := RopeRig.new()
	add_child_autofree(rig)
	rig.build(sim.players, true)
	assert_eq(rig.joints.size(), 12)
	assert_eq(rig.links.size(), 9)
	var transferred := 0.0
	for tick: int in range(30):
		sim.players[0]["p"] += Vector3(-0.06, 0, 0)
		rig.follow(sim.players)
		await get_tree().physics_frame
		for body: RigidBody3D in rig.anchors:
			assert_true(body.position.is_finite())
		rig.pull(sim.players)
		transferred += Vector3(sim.players[1]["impulse"]).length()
	assert_gt(transferred, 0.01)


func test_repair_tasks_require_correct_edges_and_host_timing() -> void:
	assert_eq(RepairTask.advance(0, 0, Motion.GRAB_BIT, 0, 20), 0)
	assert_eq(RepairTask.advance(0, 0, Motion.GRAB_BIT, 0, 50), 1)
	assert_eq(RepairTask.advance(0, 0, Motion.GRAB_BIT, Motion.GRAB_BIT, 50), 0)
	assert_eq(RepairTask.advance(1, 1, Motion.JUMP_BIT, 0, 0), 0)
	var progress := 0
	for button: int in RepairTask.SEQUENCE:
		progress = RepairTask.advance(1, progress, button, 0, 0)
	assert_eq(progress, 4)
	assert_eq(RepairTask.advance(2, 2, Motion.GRAB_BIT, Motion.GRAB_BIT, 0), 2)
	assert_eq(RepairTask.advance(2, 2, Motion.GRAB_BIT, 0, 0), 3)


func test_appearance_values_are_bounded() -> void:
	assert_eq(
		BuddyAppearance.sanitize({"hat": 99, "color": -4, "face": 9}),
		{"hat": 3, "color": 0, "face": 2}
	)


func test_equal_deadlines_preserve_boom_before_end() -> void:
	var queue := EventSchedule.new()
	queue.enqueue({"kind": "boom", "present_ms": 1}, 0)
	queue.enqueue({"kind": "end", "present_ms": 1}, 0)
	var ready := queue.due(1)
	assert_eq(ready[0]["kind"], "boom")
	assert_eq(ready[1]["kind"], "end")


func test_expired_ragdoll_cleanup_is_safe() -> void:
	var world := WorldView.new()
	add_child_autofree(world)
	var expired := BuddyRagdoll.new()
	world.add_child(expired)
	world.ragdolls[0] = expired
	expired.free()
	world.finish_effects()
	assert_true(world.ragdolls.is_empty())


func test_diagnostics_reject_bad_native_status_and_measure_frame_samples() -> void:
	var service := DiagnosticsService.new()
	add_child_autofree(service)
	service.set_process(false)
	service.accept_native_status("not JSON")
	assert_true(service.latest_issue.contains("invalid"))
	service.accept_native_status('{"multicast_lock_held":false,"device_model":"test"}')
	assert_eq(service.native_status["device_model"], "test")
	service.frame_times.clear()
	for frame: int in range(100):
		service.sample_frame(0.010 if frame < 95 else 0.030)
	var sample := service.summarize_frames()
	assert_eq(sample["frame_samples"], 100)
	assert_almost_eq(sample["frame_mean_ms"], 11.0, 0.001)
	assert_almost_eq(sample["frame_p95_ms"], 10.0, 0.001)
	assert_almost_eq(sample["frame_max_ms"], 30.0, 0.001)
	assert_true(service.frame_times.is_empty())
	for key: String in ["Game version", "Device", "Android/device status", "Performance"]:
		assert_true(service.report_text().contains(key))
