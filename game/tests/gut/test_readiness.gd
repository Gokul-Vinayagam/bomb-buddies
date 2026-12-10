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
