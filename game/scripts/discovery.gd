class_name LanDiscovery
extends Node

signal rooms_changed(rooms: Dictionary)
const PORT := 47777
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
	available = socket.bind(PORT) == OK
	socket.set_broadcast_enabled(true)
	if Engine.has_singleton("BuddyLan"):
		var plugin: Object = Engine.get_singleton("BuddyLan")
		plugin.call("acquire")
		var gateway: String = plugin.call("gateway")
		if gateway.is_valid_ip_address() and gateway not in gateways:
			gateways.append(gateway)


func _exit_tree() -> void:
	socket.close()
	if Engine.has_singleton("BuddyLan"):
		Engine.get_singleton("BuddyLan").call("release")


func _process(delta: float) -> void:
	if not available:
		return
	timer += delta
	if timer >= 0.5:
		timer = 0.0
		if hosting:
			send("255.255.255.255", PORT, room)
		else:
			for gateway: String in gateways:
				send(gateway, PORT, {"query": "BB1"})
			# Bounded scan: 16 addresses every half second, three hotspot subnets.
			for offset: int in range(16):
				var host := (scan_index + offset) % 254 + 1
				for prefix: String in RoomCode.PREFIXES.slice(0, 3):
					send(prefix + str(host), PORT, {"query": "BB1"})
			scan_index = (scan_index + 16) % 254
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
			rooms[address] = packet
			rooms_changed.emit(rooms)


func send(address: String, port: int, payload: Dictionary) -> void:
	if socket.set_dest_address(address, port) == OK:
		socket.put_packet(JSON.stringify(payload).to_utf8_buffer())
