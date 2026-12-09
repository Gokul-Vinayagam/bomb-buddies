class_name MatchSim
extends RefCounted

var players: Array[Dictionary] = []
var bombs: Array[Dictionary] = []
var events: Array[Dictionary] = []
var tick := 0
var mode := 0
var arena := 0
var duration := 90 * 60
var over := false
var winner := -1
var water := -2.0
var task_progress := 0
var carrier := 0
var fuse := 600
var scores: Array[int] = [0, 0]
var saboteur := 0
var vote_until := 0
var votes: Dictionary = {}
var flags: Array[int] = [-1, -1]
var next_bomb_id := 1


func setup(chosen_mode: int, chosen_arena: int, count: int = 6) -> void:
	mode = chosen_mode
	arena = chosen_arena
	saboteur = randi_range(0, count - 1)
	for slot: int in range(count):
		players.append(
			{
				"id": slot,
				"p": ArenaMap.spawn(slot),
				"v": Vector3.ZERO,
				"impulse": Vector3.ZERO,
				"facing": Vector3.FORWARD,
				"alive": true,
				"ground": true,
				"ice": 0,
				"cooldown": 0,
				"held": -1,
				"score": 0,
				"ack": 0,
				"emote": 0,
				"last_buttons": 0
			}
		)


func step(inputs: Array[int]) -> void:
	if over:
		return
	tick += 1
	events.clear()
	var surfaces := ArenaMap.platforms(mode, arena, tick)
	for slot: int in range(players.size()):
		var p: Dictionary = players[slot]
		Motion.step(p, inputs[slot], surfaces)
		if Vector3(p["p"]).y < -8:
			eliminate(slot)
	if tick >= duration:
		finish(best_player())


func eliminate(slot: int) -> void:
	if not bool(players[slot]["alive"]):
		return
	players[slot]["alive"] = false
	events.append({"kind": "eliminated", "slot": slot, "p": players[slot]["p"], "tick": tick})


func best_player() -> int:
	var best := -1
	var best_score := -INF
	for p: Dictionary in players:
		if not bool(p["alive"]):
			continue
		var score := float(p["score"]) + Vector3(p["p"]).y
		if score > best_score:
			best = int(p["id"])
			best_score = score
	return best


func finish(slot: int) -> void:
	over = true
	winner = slot
	events.append({"kind": "end", "slot": slot, "tick": tick})


func alive_count() -> int:
	var count := 0
	for p: Dictionary in players:
		count += int(bool(p["alive"]))
	return count
