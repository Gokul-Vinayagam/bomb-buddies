class_name SnapshotBuffer
extends RefCounted

var frames: Array[Dictionary] = []
var history: Dictionary = {}
var last_tick := 0
var lost := 0
var received := 0
var jitter_ms := 0.0
var last_arrival := 0
var clock_ready := false
var offset_ms := 0.0
var ping_ms := 0.0


func add(bytes: PackedByteArray) -> Dictionary:
	var decoded := PacketCodec.decode(bytes, history)
	if decoded.is_empty() or int(decoded["tick"]) <= last_tick:
		return {}
	var tick: int = decoded["tick"]
	var now := Time.get_ticks_msec()
	if last_tick > 0:
		lost += maxi(0, (tick - last_tick) / 2 - 1)
		var interval := (tick - last_tick) * 1000.0 / 60
		jitter_ms = lerpf(jitter_ms, absf(float(now - last_arrival) - interval), 0.1)
	last_arrival = now
	last_tick = tick
	received += 1
	history[tick] = decoded
	frames.append(decoded)
	while frames.size() > 32:
		history.erase(frames.pop_front()["tick"])
	return decoded


func sample(slot: int, render_tick: float) -> Dictionary:
	if frames.is_empty():
		return {}
	var newest: Dictionary = frames.back()
	for index: int in range(1, frames.size()):
		var before: Dictionary = frames[index - 1]
		var after: Dictionary = frames[index]
		if render_tick >= int(before["tick"]) and render_tick <= int(after["tick"]):
			var weight := (
				(render_tick - int(before["tick"]))
				/ float(int(after["tick"]) - int(before["tick"]))
			)
			var state: Dictionary = after["players"][slot].duplicate()
			state["p"] = Vector3(before["players"][slot]["p"]).lerp(
				after["players"][slot]["p"], weight
			)
			return state
	var state: Dictionary = newest["players"][slot].duplicate()
	var extra := clampf((render_tick - int(newest["tick"])) / 60.0, 0.0, 0.1)
	state["p"] = Vector3(state["p"]) + Vector3(state["v"]) * extra
	return state


func delay_ticks() -> float:
	return clampf((85 + jitter_ms * 2) * 0.06, 5.1, 9.0)


func sync(sent_ms: int, server_ms: int) -> void:
	var now := Time.get_ticks_msec()
	var rtt := float(now - sent_ms)
	ping_ms = rtt if ping_ms == 0 else lerpf(ping_ms, rtt, 0.15)
	var estimate := server_ms + rtt * 0.5 - now
	offset_ms = lerpf(offset_ms, estimate, 0.15) if clock_ready else estimate
	clock_ready = true
