class_name OnlineTransport
extends Node

signal transport_ready(peer: WebRTCMultiplayerPeer, hosting: bool, code: String)
signal failed(message: String)
signal status(message: String)

var socket := WebSocketPeer.new()
var rtc := WebRTCMultiplayerPeer.new()
var connections: Dictionary = {}
var ages: Dictionary = {}
var ice: Array = []
var hosting := false
var room_code := ""
var started := false
var announced := false
var room_ready := false
var elapsed := 0.0


func open(url: String, code: String, servers: Array) -> Error:
	# Cleartext is permitted only for explicit loopback development testing.
	if not valid_endpoint(url):
		return ERR_INVALID_PARAMETER
	if not ClassDB.class_exists("WebRTCLibPeerConnection"):
		return ERR_UNAVAILABLE
	hosting = code.is_empty()
	room_code = code.to_upper().strip_edges()
	ice = servers
	var error := socket.connect_to_url(url)
	started = error == OK
	return error


# gdlint: disable=max-returns
func _process(delta: float) -> void:
	if not started:
		return
	elapsed += delta
	socket.poll()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		fail("Signaling disconnected. Check the server/TLS connection and rejoin the room.")
		return
	if not announced and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		announced = true
		send({"type": "create"} if hosting else {"type": "join", "code": room_code})
	if elapsed > 20 and not room_ready:
		fail("Signaling timed out before a room was created.")
		return
	var budget := 64
	while socket.get_available_packet_count() > 0 and budget > 0:
		budget -= 1
		var raw := socket.get_packet()
		var parser := JSON.new()
		if raw.size() > 20000 or parser.parse(raw.get_string_from_utf8()) != OK:
			fail("Malformed signaling response.")
			return
		if not parser.data is Dictionary:
			fail("Invalid signaling response type.")
			return
		handle(parser.data)
		if not started:
			return
	for id: int in connections.keys():
		var connection: WebRTCPeerConnection = connections[id]
		ages[id] = float(ages[id]) + delta
		var state := connection.get_connection_state()
		if state == WebRTCPeerConnection.STATE_CONNECTED:
			ages[id] = 0.0
		elif state == WebRTCPeerConnection.STATE_FAILED or float(ages[id]) > 25.0:
			status.emit("ICE/relay connection failed. Check TURN access and firewall; rejoin.")
			rtc.remove_peer(id)
			connections.erase(id)
			ages.erase(id)
			if not hosting:
				fail("Online connection timed out or ICE/relay failed. Check TURN configuration.")
				return


func handle(message: Dictionary) -> void:
	var kind := str(message.get("type", ""))
	if kind == "error":
		fail("Signaling: " + str(message.get("message", "Unknown error")).left(180))
	elif kind == "ready":
		var id := int(message.get("id", 0))
		if (hosting and id != 1) or (not hosting and id < 2):
			fail("Signaling returned an invalid peer identity.")
			return
		room_code = str(message.get("code", ""))
		var channels := [
			MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED,
			MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
		]
		var error := rtc.create_server(channels) if hosting else rtc.create_client(id, channels)
		if error != OK:
			fail("Could not initialize WebRTC multiplayer channels.")
			return
		room_ready = true
		transport_ready.emit(rtc, hosting, room_code)
		if not hosting:
			add_connection(1, false)
	elif kind == "peer" and hosting:
		add_connection(int(message.get("id", 0)), true)
	elif kind in ["left", "peer_error"] and hosting:
		var id := int(message.get("id", 0))
		if connections.has(id):
			rtc.remove_peer(id)
			connections.erase(id)
			ages.erase(id)
	elif kind in ["offer", "answer", "ice"]:
		var id := int(message.get("from", 0))
		if not connections.has(id):
			fail("Signaling referenced an unknown peer.")
			return
		var connection: WebRTCPeerConnection = connections[id]
		var error := OK
		if kind == "ice":
			error = connection.add_ice_candidate(
				str(message.get("mid", "")),
				int(message.get("index", -1)),
				str(message.get("candidate", ""))
			)
		else:
			error = connection.set_remote_description(kind, str(message.get("sdp", "")))
		if error != OK:
			fail("WebRTC rejected negotiation data. Check signaling/server compatibility.")


func add_connection(id: int, offer: bool) -> void:
	if id < 1 or connections.has(id) or connections.size() >= 5:
		fail("Invalid or duplicate online peer.")
		return
	var connection := WebRTCPeerConnection.new()
	if connection.initialize({"iceServers": ice}) != OK or rtc.add_peer(connection, id) != OK:
		fail("WebRTC initialization failed. Check native extension and STUN/TURN settings.")
		return
	connections[id] = connection
	ages[id] = 0.0
	connection.session_description_created.connect(
		func(kind: String, sdp: String) -> void:
			if connection.set_local_description(kind, sdp) != OK:
				fail("WebRTC could not apply its local description.")
				return
			send({"type": kind, "to": id, "sdp": sdp})
	)
	connection.ice_candidate_created.connect(
		func(mid: String, index: int, candidate: String) -> void:
			send({"type": "ice", "to": id, "mid": mid, "index": index, "candidate": candidate})
	)
	if offer and connection.create_offer() != OK:
		fail("WebRTC could not create an offer.")


func send(message: Dictionary) -> void:
	if socket.send_text(JSON.stringify(message)) != OK:
		fail("Signaling send failed. Reconnect to the service.")


func fail(message: String) -> void:
	stop()
	failed.emit(message)


func stop() -> void:
	started = false
	socket.close()
	rtc.close()
	connections.clear()
	ages.clear()


static func valid_endpoint(url: String) -> bool:
	if "@" in url or "\n" in url or "\r" in url:
		return false
	if url.begins_with("wss://"):
		return not url.trim_prefix("wss://").get_slice("/", 0).is_empty()
	if not url.begins_with("ws://127.0.0.1:"):
		return false
	var port_text := url.trim_prefix("ws://127.0.0.1:").get_slice("/", 0)
	return port_text.is_valid_int() and int(port_text) > 0 and int(port_text) <= 65535
