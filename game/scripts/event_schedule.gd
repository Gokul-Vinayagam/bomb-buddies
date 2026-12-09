class_name EventSchedule
extends RefCounted

const LEAD_MS := 200
var pending: Array[Dictionary] = []
var seen: Dictionary = {}
var ordinal := 0


func enqueue(event: Dictionary, server_now: float) -> void:
	var key := str(event.get("event_id", ""))
	if not key.is_empty() and seen.has(key):
		return
	if not key.is_empty():
		seen[key] = true
		if seen.size() > 512:
			seen.erase(seen.keys()[0])
	var copy := event.duplicate(true)
	copy["present_ms"] = float(event.get("present_ms", server_now))
	copy["ordinal"] = ordinal
	ordinal += 1
	pending.append(copy)
	pending.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return (
				int(a["ordinal"]) < int(b["ordinal"])
				if float(a["present_ms"]) == float(b["present_ms"])
				else float(a["present_ms"]) < float(b["present_ms"])
			)
	)
	if pending.size() > 256:
		pending.pop_front()


func due(server_now: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	while not pending.is_empty() and float(pending.front()["present_ms"]) <= server_now:
		var event: Dictionary = pending.pop_front()
		event["late_ms"] = maxf(0, server_now - float(event["present_ms"]))
		result.append(event)
	return result
