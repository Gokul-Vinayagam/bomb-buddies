class_name LanDiscovery
extends Node

signal rooms_changed(rooms: Dictionary)
const PORT := 47777
const PROBE_BUDGET := 16
const MAX_ROOMS := 16
var bind_address := "*"
var discovery_port := PORT
var broadcast_enabled := true
var scan_prefixes: Array[String] = []
var socket := PacketPeerUDP.new()
var rooms: Dictionary = {}
var hosting := false
var available := false
var room: Dictionary = {}
var timer := 0.0
var scan_index := 1
var gateways: Array[String] = []
var scanning := true
var auto_prefixes := true
var refresh_clock := 0.0
var scan_elapsed := 0.0
var targets_sent := 0


func _ready() -> void:
	available = socket.bind(discovery_port, bind_address) == OK
	socket.set_broadcast_enabled(broadcast_enabled)
	auto_prefixes = scan_prefixes.is_empty()
	refresh_network()
	DiagnosticsService.record("discovery", "UDP bind: %s" % available)
	if not available and DiagnosticsService.instance() != null:
		DiagnosticsService.instance().issue(
			"Nearby discovery port is unavailable. Use a room code or local IP."
		)
	var service := DiagnosticsService.instance()
	if service != null and service.bridge != null:
		if service.native_call("acquire") != true:
			service.issue("Multicast lock unavailable. Use a room code or local IP.")
		var gateway := str(service.native_call("gateway"))
		if gateway.is_valid_ip_address() and gateway not in gateways:
			gateways.append(gateway)


func _exit_tree() -> void:
	socket.close()
	var service := DiagnosticsService.instance()
	if service != null and service.bridge != null:
		service.native_call("release")


func _process(delta: float) -> void:
	if not available:
		return
	timer += delta
	refresh_clock += delta
	if refresh_clock >= 5.0:
		refresh_clock = 0.0
		refresh_network()
	if scanning and not hosting:
		scan_elapsed += delta
	if timer >= (5.0 if scan_elapsed > 30.0 and not hosting else 0.5):
		timer = 0.0
		if hosting and broadcast_enabled:
			send("255.255.255.255", discovery_port, room)
		elif not hosting and scanning:
			for target: String in next_targets():
				send(target, discovery_port, {"query": "BB1"})
		var expired: Array[String] = []
		for ip: String in rooms:
			if Time.get_ticks_msec() - int(rooms[ip]["seen"]) > 15000:
				expired.append(ip)
		for ip: String in expired:
			rooms.erase(ip)
		if not expired.is_empty():
			rooms_changed.emit(rooms)
	var processed := 0
	while socket.get_available_packet_count() > 0 and processed < 64:
		processed += 1
		var bytes := socket.get_packet()
		var address := socket.get_packet_ip()
		var port := socket.get_packet_port()
		if bytes.size() > 512:
			continue
		var parser := JSON.new()
		if parser.parse(bytes.get_string_from_utf8()) != OK:
			continue
		var parsed: Variant = parser.data
		if not parsed is Dictionary:
			continue
		var packet: Dictionary = parsed
		if hosting and packet.get("query", "") == "BB1":
			send(address, port, room)
		elif valid_room(packet) and not hosting and scanning:
			if not rooms.has(address) and rooms.size() >= MAX_ROOMS:
				continue
			packet["seen"] = Time.get_ticks_msec()
			DiagnosticsService.record("discovery_response", address)
			rooms[address] = packet
			rooms_changed.emit(rooms)


func send(address: String, port: int, payload: Dictionary) -> void:
	if not address.is_valid_ip_address():
		return
	targets_sent += 1
	var error := socket.set_dest_address(address, port)
	if error == OK:
		error = socket.put_packet(JSON.stringify(payload).to_utf8_buffer())
	DiagnosticsService.record("discovery_attempt", "%s:%d result=%d" % [address, port, error])


func refresh_network() -> void:
	if not auto_prefixes:
		return
	var next := LanAddresses.prefixes(DiagnosticsService.interfaces())
	if next != scan_prefixes:
		scan_prefixes = next
		scan_index = 0
		scan_elapsed = 0.0
		rooms.clear()
		rooms_changed.emit(rooms)
		DiagnosticsService.record("interfaces_changed", str(next))
	var service := DiagnosticsService.instance()
	if service != null:
		var gateway := str(service.native_status.get("gateway", ""))
		gateways.clear()
		if LanAddresses.is_local_ipv4(gateway):
			gateways.append(gateway)


func next_targets() -> Array[String]:
	var targets: Array[String] = []
	for gateway: String in gateways.slice(0, 4):
		if gateway.is_valid_ip_address() and gateway not in targets:
			targets.append(gateway)
	if broadcast_enabled:
		targets.append("255.255.255.255")
	var total := scan_prefixes.size() * 254
	for attempt: int in range(PROBE_BUDGET - targets.size()):
		if total == 0:
			break
		var index := scan_index % total
		var target := (
			scan_prefixes[index % scan_prefixes.size()] + str(index / scan_prefixes.size() + 1)
		)
		scan_index = (scan_index + 1) % total
		if target not in targets:
			targets.append(target)
	return targets


static func valid_room(packet: Dictionary) -> bool:
	return (
		packet.get("game", "") == "BB1"
		and packet.get("name") is String
		and str(packet["name"]).length() <= 24
		and (packet.get("count") is float or packet.get("count") is int)
		and float(packet["count"]) == int(packet["count"])
		and int(packet["count"]) >= 1
		and int(packet["count"]) <= 6
	)
