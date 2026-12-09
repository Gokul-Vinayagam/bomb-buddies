class_name PartyReplay
extends RefCounted

const CAPACITY := 120
var frames: Array[Array] = []
var cursor := 0.0
var playing := false


func record(players: Array[Dictionary]) -> void:
	var frame: Array[Vector3] = []
	for player: Dictionary in players:
		frame.append(player["p"])
	frames.append(frame)
	if frames.size() > CAPACITY:
		frames.pop_front()


func start() -> void:
	cursor = maxi(0, frames.size() - 48)
	playing = frames.size() > 1


func advance(delta: float, buddies: Array[BuddyView]) -> void:
	if not playing:
		return
	cursor += delta * 12
	var index := mini(int(cursor), frames.size() - 1)
	var next := mini(index + 1, frames.size() - 1)
	for slot: int in range(buddies.size()):
		buddies[slot].position = Vector3(frames[index][slot]).lerp(
			frames[next][slot], fmod(cursor, 1)
		)
		buddies[slot].animate(delta * 0.5, Vector3.ZERO, true, Vector3.BACK)
	if cursor >= frames.size() - 1:
		playing = false
