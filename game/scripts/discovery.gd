class_name LanDiscovery
extends Node

signal rooms_changed(rooms: Dictionary)
const PORT := 47777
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
var gateways: Array[String] = [
	"192.168.43.1", "192.168.137.1", "172.20.10.1", "192.168.1.1", "192.168.0.1"
]


func _ready() -> void:
	available = socket.bind(discovery_port, bind_address) == OK
	socket.set_broadcast_enabled(broadcast_enabled)
	if scan_prefixes.is_empty():
		for ip: String in IP.get_local_addresses():
			if ip.is_valid_ip_address() and ip.count(".") == 3 and not ip.begins_with("127."):
				var prefix := (
					ip.get_slice(".", 0)
					+ "."
					+ ip.get_slice(".", 1)
					+ "."
					+ ip.get_slice(".", 2)
					+ "."
				)
				if prefix not in scan_prefixes:
					scan_prefixes.append(prefix)
		for prefix: String in RoomCode.PREFIXES:
			if prefix not in scan_prefixes:
				scan_prefixes.append(prefix)
		scan_prefixes.resize(mini(8, scan_prefixes.size()))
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
	if timer >= 0.5:
		timer = 0.0
		if hosting and broadcast_enabled:
			send("255.255.255.255", discovery_port, room)
		elif not hosting:
			for gateway: String in gateways:
				send(gateway, discovery_port, {"query": "BB1"})
			# At most 64 subnet probes per half second; cover every /24 host.
			for offset: int in range(8):
				var host := (scan_index + offset) % 254 + 1
				for prefix: String in scan_prefixes:
					send(prefix + str(host), discovery_port, {"query": "BB1"})
			scan_index = (scan_index + 8) % 254
		var expired: Array[String] = []
		for ip: String in rooms:
			if Time.get_ticks_msec() - int(rooms[ip]["seen"]) > 2500:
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
		var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
		if not parsed is Dictionary:
			continue
		var packet: Dictionary = parsed
		if hosting and packet.get("query", "") == "BB1":
			send(address, port, room)
		elif packet.get("game", "") == "BB1" and not hosting:
			packet["seen"] = Time.get_ticks_msec()
			DiagnosticsService.record("discovery_response", address)
			rooms[address] = packet
			rooms_changed.emit(rooms)


func send(address: String, port: int, payload: Dictionary) -> void:
	var error := socket.set_dest_address(address, port)
	if error == OK:
		error = socket.put_packet(JSON.stringify(payload).to_utf8_buffer())
	DiagnosticsService.record("discovery_attempt", "%s:%d result=%d" % [address, port, error])
