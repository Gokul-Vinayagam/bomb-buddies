extends Node

const SAVE_PATH := "user://guest.save"
var data: Dictionary = {}
var recovered := false


func _ready() -> void:
	var file: FileAccess = null
	if FileAccess.file_exists(SAVE_PATH):
		file = FileAccess.open_encrypted_with_pass(SAVE_PATH, FileAccess.READ, _key())
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				data = parsed
		else:
			recovered = true
	if data.is_empty():
		var crypto := Crypto.new()
		data = {
			"uuid": crypto.generate_random_bytes(16).hex_encode(),
			"token": crypto.generate_random_bytes(32).hex_encode(),
			"name":
			(
				"%s %s %02d"
				% [
					["Wobbly", "Bouncy", "Dizzy", "Jolly"].pick_random(),
					["Waffle", "Mango", "Noodle", "Pickle"].pick_random(),
					randi_range(10, 99)
				]
			),
			"color": randi_range(0, 5),
			"hat": 0,
			"face": 0,
			"xp": 0,
			"coins": 0,
			"wins": 0,
			"matches": 0,
			"daily": "",
			"master": 0.7,
			"music": 0.3,
			"sfx": 0.8,
			"quality": "Auto",
			"left_handed": false,
			"unlocked": [0]
		}
	var today: String = Time.get_date_string_from_system()
	if str(data.get("daily", "")) != today:
		data["coins"] = int(data.get("coins", 0)) + 50
		data["daily"] = today
	save()


func _key() -> String:
	return (OS.get_unique_id() + "bomb-buddies-local-profile-v1").sha256_text()


func save() -> bool:
	var file := FileAccess.open_encrypted_with_pass(SAVE_PATH + ".tmp", FileAccess.WRITE, _key())
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH) == OK


func reward(won: bool) -> void:
	data["xp"] = int(data["xp"]) + (100 if won else 40)
	data["coins"] = int(data["coins"]) + (30 if won else 10)
	data["matches"] = int(data["matches"]) + 1
	data["wins"] = int(data["wins"]) + int(won)
	save()


func level() -> int:
	return 1 + int(data["xp"]) / 200
