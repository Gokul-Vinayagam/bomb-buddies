# gdlint: disable=max-public-methods
class_name PartySession
extends Node

signal round_started(mode: int, arena: int, slot: int, role: bool, count: int)
signal state_received(bytes: PackedByteArray)
signal event_received(event: Dictionary)
signal notice(text: String)
signal host_lost
signal roster_changed(count: int)

const CONNECTION_HELP := (
	"Room did not respond. Connect every phone to the same hotspot, then check the code/IP. "
	+ "Guest/client isolation, a VPN or a firewall may block peers; try another hotspot. "
	+ "Internet is not required."
)

var looks: Array = []
var port := 47778
var peer: MultiplayerPeer
var online: OnlineTransport
var hosting := false
var active := false
var members: Dictionary = {}
var reservations: Dictionary = {}
var latest: Dictionary = {}
var baselines: Dictionary = {}
var sent: Dictionary = {}
var sim: MatchSim
var chosen_mode := 0
var chosen_arena := 0
var discovery: LanDiscovery
var ping_clock := 0.0
var snapshots := SnapshotBuffer.new()
var connect_elapsed := 0.0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--net-port="):
			port = int(arg.trim_prefix("--net-port="))
	multiplayer.peer_connected.connect(
		func(id: int) -> void:
			if peer is ENetMultiplayerPeer and (hosting or id == 1):
				(peer as ENetMultiplayerPeer).get_peer(id).set_timeout(32, 1000, 5000)
	)
	multiplayer.peer_disconnected.connect(_disconnected)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(
		func() -> void:
			close()
			DiagnosticsService.record("connection_failure", CONNECTION_HELP)
			notice.emit(CONNECTION_HELP)
	)
	multiplayer.server_disconnected.connect(
		func() -> void:
			close()
			host_lost.emit()
	)


func host() -> Error:
	close()
	peer = ENetMultiplayerPeer.new()
	var result := (peer as ENetMultiplayerPeer).create_server(port, 5, 3)
	DiagnosticsService.record("enet_bind", "UDP port=%d result=%d" % [port, result])
	if result != OK:
		return result
	multiplayer.multiplayer_peer = peer
	hosting = true
	members[1] = {
		"slot": 0,
		"uuid": str(Profile.data["uuid"]),
		"token": str(Profile.data["token"]),
		"name": str(Profile.data["name"]),
		"look": BuddyAppearance.local()
	}
	if discovery != null:
		discovery.hosting = true
		refresh_beacon()
	return OK


func join(address: String) -> Error:
	close()
	if not address.is_valid_ip_address():
		return ERR_INVALID_PARAMETER
	peer = ENetMultiplayerPeer.new()
	var result := (peer as ENetMultiplayerPeer).create_client(address, port, 3)
	DiagnosticsService.record("enet_connect", "%s:%d result=%d" % [address, port, result])
	if result == OK:
		multiplayer.multiplayer_peer = peer
		if discovery != null:
			discovery.scanning = false
	return result


func _connected() -> void:
	register_guest.rpc_id(
		1,
		str(Profile.data["uuid"]),
		str(Profile.data["token"]),
		str(Profile.data["name"]),
		BuddyAppearance.local()
	)


@rpc("any_peer", "call_remote", "reliable", 0)
func register_guest(uuid: String, token: String, guest_name: String, look: Dictionary = {}) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not _valid_identity(sender, uuid, token):
		return
	var slot := -1
	var now := Time.get_ticks_msec()
	for key: String in reservations.keys():
		if int(reservations[key]["expires"]) < now:
			reservations.erase(key)
	if reservations.has(uuid):
		var reservation: Dictionary = reservations[uuid]
		if str(reservation["token"]) != token:
			refused.rpc_id(
				sender, "Reconnect identity did not match. Rejoin after the reserved slot expires."
			)
			return
		slot = int(reservation["slot"])
		reservations.erase(uuid)
		if active and (sim == null or slot >= sim.players.size()):
			refused.rpc_id(sender, "The host started a smaller party. Join the next match.")
			return
	elif active:
		refused.rpc_id(sender, "Match in progress. Join the next party.")
		return
	else:
		var occupied: Array[int] = []
		for member: Dictionary in members.values():
			occupied.append(int(member["slot"]))
		for reservation: Dictionary in reservations.values():
			occupied.append(int(reservation["slot"]))
		for candidate: int in range(1, 6):
			if candidate not in occupied:
				slot = candidate
				break
	if slot < 0:
		refused.rpc_id(sender, "Room full. Six buddies maximum.")
		return
	members[sender] = {
		"slot": slot,
		"uuid": uuid,
		"token": token,
		"name": guest_name.left(24),
		"look": BuddyAppearance.sanitize(look)
	}
	welcome.rpc_id(sender, slot)
	roster_changed.emit(members.size())
	refresh_beacon()
	if active:
		begin_round.rpc_id(
			sender,
			chosen_mode,
			chosen_arena,
			slot,
			slot == sim.saboteur,
			sim.players.size(),
			appearances()
		)


func _valid_identity(sender: int, uuid: String, token: String) -> bool:
	if not hosting or uuid.length() != 32 or token.length() != 64 or members.has(sender):
		return false
	for member: Dictionary in members.values():
		if str(member["uuid"]) == uuid:
			refused.rpc_id(
				sender, "This installation is already connected. Close its other session."
			)
			return false
	return true


@rpc("authority", "call_remote", "reliable", 0)
func welcome(slot: int) -> void:
	notice.emit("Joined as buddy %s. Waiting for the host." % Palette.MARKERS[slot])


@rpc("authority", "call_remote", "reliable", 0)
func refused(reason: String) -> void:
	close()
	notice.emit(reason)


func start_match(mode: int, arena: int, state: MatchSim) -> void:
	chosen_mode = mode
	chosen_arena = arena
	sim = state
	active = true
	for id: int in members:
		if id != 1:
			var slot: int = members[id]["slot"]
			begin_round.rpc_id(
				id, mode, arena, slot, slot == sim.saboteur, sim.players.size(), appearances()
			)
	refresh_beacon()


@rpc("authority", "call_remote", "reliable", 0)
func begin_round(
	mode: int, arena: int, slot: int, role: bool, count: int, cosmetics: Array = []
) -> void:
	active = true
	looks = cosmetics.slice(0, 6)
	var previous := snapshots
	snapshots = SnapshotBuffer.new()
	snapshots.offset_ms = previous.offset_ms
	snapshots.clock_ready = previous.clock_ready
	snapshots.ping_ms = previous.ping_ms
	round_started.emit(mode, arena, slot, role, count)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func submit_inputs(sequence: int, bits: int, baseline: int, recent: PackedInt32Array) -> void:
	if not hosting or not active or not members.has(multiplayer.get_remote_sender_id()):
		return
	var id := multiplayer.get_remote_sender_id()
	var old: Dictionary = latest.get(id, {"seq": 0})
	if sequence <= int(old["seq"]) or sequence > int(old["seq"]) + 600:
		return
	if bits < 0 or bits >= 1 << 20 or recent.size() > 3:
		return
	latest[id] = {
		"seq": sequence,
		"bits": Motion.recover_actions(sequence, int(old["seq"]), bits, recent),
		"time": Time.get_ticks_msec()
	}
	if sent.has(id) and sent[id].has(baseline):
		baselines[id] = sent[id][baseline]


func inputs_for(slot: int) -> int:
	for id: int in members:
		if id == 1 or int(members[id]["slot"]) != slot:
			continue
		if latest.has(id) and Time.get_ticks_msec() - int(latest[id]["time"]) < 250:
			return int(latest[id]["bits"])
		return 0
	return BuddyBot.input(sim, slot)


func broadcast_state() -> void:
	for id: int in members:
		if id == 1:
			continue
		var ack := int(latest.get(id, {}).get("seq", 0))
		var baseline: Dictionary = baselines.get(id, {}) if sim.tick % 60 != 0 else {}
		var packet := PacketCodec.encode(sim, ack, baseline)
		receive_state.rpc_id(id, packet)
		if not sent.has(id):
			sent[id] = {}
		var records: Array[PackedByteArray] = []
		for player: Dictionary in sim.players:
			records.append(PacketCodec.player_bytes(player))
		sent[id][sim.tick] = {"tick": sim.tick, "records": records}
		for key: int in sent[id].keys():
			if key < sim.tick - 120:
				sent[id].erase(key)


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func receive_state(bytes: PackedByteArray) -> void:
	state_received.emit(bytes)


@rpc("authority", "call_remote", "reliable", 0)
func receive_event(event: Dictionary) -> void:
	event_received.emit(event)


@rpc("any_peer", "call_remote", "unreliable", 1)
func ping(sent_ms: int) -> void:
	if hosting and members.has(multiplayer.get_remote_sender_id()):
		pong.rpc_id(multiplayer.get_remote_sender_id(), sent_ms, Time.get_ticks_msec())


@rpc("authority", "call_remote", "unreliable", 2)
func pong(sent_ms: int, server_ms: int) -> void:
	snapshots.sync(sent_ms, server_ms)


@rpc("any_peer", "call_remote", "reliable", 0)
func cast_vote(target: int) -> void:
	if hosting and active and members.has(multiplayer.get_remote_sender_id()):
		var slot: int = members[multiplayer.get_remote_sender_id()]["slot"]
		if (
			sim.vote_until > sim.tick
			and target >= 0
			and target < sim.players.size()
			and bool(sim.players[slot]["alive"])
		):
			sim.votes[slot] = target


func _process(delta: float) -> void:
	if peer == null or hosting:
		return
	ping_clock += delta
	connect_elapsed += delta
	if (
		ping_clock > (1.0 if snapshots.clock_ready else 0.1)
		and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
	):
		ping_clock = 0
		ping.rpc_id(1, Time.get_ticks_msec())
	if (
		online == null
		and connect_elapsed > 8
		and peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED
	):
		close()
		DiagnosticsService.record("connection_timeout", CONNECTION_HELP)
		notice.emit(CONNECTION_HELP)


func _disconnected(id: int) -> void:
	if not hosting or not members.has(id):
		return
	var member: Dictionary = members[id]
	member["expires"] = Time.get_ticks_msec() + 30000
	reservations[member["uuid"]] = member
	members.erase(id)
	latest.erase(id)
	baselines.erase(id)
	sent.erase(id)
	roster_changed.emit(members.size())
	refresh_beacon()


func refresh_beacon() -> void:
	if discovery != null:
		discovery.room = {
			"game": "BB1",
			"name": str(Profile.data["name"]),
			"look": BuddyAppearance.local(),
			"mode": chosen_mode,
			"count": members.size(),
			"active": active
		}


func close() -> void:
	if online != null:
		online.stop()
		online.queue_free()
		online = null
	if peer != null:
		peer.close()
	peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	hosting = false
	active = false
	connect_elapsed = 0
	ping_clock = 0.0
	snapshots = SnapshotBuffer.new()
	looks.clear()
	members.clear()
	reservations.clear()
	latest.clear()
	baselines.clear()
	sent.clear()
	if discovery != null:
		discovery.hosting = false
		discovery.scanning = true
		discovery.scan_elapsed = 0.0


@rpc("any_peer", "call_remote", "reliable", 0)
func select_emote(index: int) -> void:
	if (
		hosting
		and active
		and index >= 0
		and index < 8
		and members.has(multiplayer.get_remote_sender_id())
	):
		var slot: int = members[multiplayer.get_remote_sender_id()]["slot"]
		sim.players[slot]["emote"] = index
		sim.players[slot]["emote_until"] = sim.tick + 180


func appearances() -> Array:
	var result: Array = []
	for slot: int in range(6):
		result.append({"hat": slot % 4, "color": slot, "face": slot % 3})
	for member: Dictionary in members.values():
		result[int(member["slot"])] = BuddyAppearance.sanitize(member.get("look", {}))
	return result


func compact_members() -> void:
	# Pre-round reservations refer to the old roster, not this smaller match.
	reservations.clear()
	var next_slot := 0
	for id: int in members:
		members[id]["slot"] = next_slot
		next_slot += 1


func connect_online(url: String, code: String, servers: Array = []) -> Error:
	close()
	online = OnlineTransport.new()
	add_child(online)
	online.failed.connect(
		func(message: String) -> void:
			var was_active := active
			close()
			if was_active:
				host_lost.emit()
			notice.emit(message)
	)
	online.status.connect(func(message: String) -> void: notice.emit(message))
	online.transport_ready.connect(
		func(value: WebRTCMultiplayerPeer, server: bool, room: String) -> void:
			peer = value
			hosting = server
			multiplayer.multiplayer_peer = peer
			if server:
				members[1] = {
					"slot": 0,
					"uuid": str(Profile.data["uuid"]),
					"token": str(Profile.data["token"]),
					"name": str(Profile.data["name"]),
					"look": BuddyAppearance.local()
				}
			if discovery != null:
				discovery.scanning = false
			notice.emit("Online room " + room + ". Share this code; waiting for peers.")
	)
	var error := online.open(url, code, servers)
	if error != OK:
		close()
	return error


func _exit_tree() -> void:
	close()
