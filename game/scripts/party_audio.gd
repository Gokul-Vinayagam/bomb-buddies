class_name PartyAudio
extends Node

var music: AudioStreamPlayer
var music_timer := 0.0
var note := 0
var arena := 0
var danger := 0.0
var sounds: Dictionary = {}
var voices: Array[AudioStreamPlayer3D] = []
var voice_index := 0


func _ready() -> void:
	for kind: String in ["boom", "throw", "pop", "splash", "boing", "click"]:
		sounds[kind] = synth(kind)
	for index: int in range(12):
		var voice := AudioStreamPlayer3D.new()
		voice.max_distance = 45
		add_child(voice)
		voices.append(voice)
	music = AudioStreamPlayer.new()
	add_child(music)


func synth(kind: String, frequency: float = 440.0) -> AudioStreamWAV:
	var rate := 22050
	var length := 0.45 if kind == "boom" else 0.12
	var bytes := PackedByteArray()
	bytes.resize(int(rate * length) * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	for index: int in range(bytes.size() / 2):
		var t := index / float(rate)
		var envelope := pow(1.0 - t / length, 2)
		var wave := sin(TAU * frequency * t)
		if kind == "boom":
			wave = rng.randf_range(-1, 1) * 0.65 + sin(TAU * 55 * t) * 0.35
		elif kind == "throw":
			wave = rng.randf_range(-1, 1) * sin(t * 25)
		elif kind == "boing":
			wave = sin(TAU * (200 * t + 500 * t * t))
		bytes.encode_s16(index * 2, int(wave * envelope * 14000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = bytes
	return stream


func play_sound(kind: String, pos: Vector3) -> void:
	if float(Profile.data["master"]) * float(Profile.data["sfx"]) <= 0:
		return
	var voice := voices[voice_index % voices.size()]
	voice_index += 1
	voice.position = pos
	voice.stop()
	voice.stream = sounds.get(kind, sounds["pop"])
	voice.volume_db = linear_to_db(
		maxf(0.001, float(Profile.data["sfx"]) * float(Profile.data["master"]))
	)
	voice.play()


func _process(delta: float) -> void:
	if float(Profile.data["master"]) * float(Profile.data["music"]) <= 0:
		music.stop()
		return
	music_timer += delta
	if music_timer < lerpf(0.24, 0.16, danger):
		return
	music_timer = 0
	var notes: Array[int] = [0, 7, 12, 7, 4, 9, 12, 9, 5, 12, 16, 12, 7, 14, 19, 14]
	var frequency := 220.0 * pow(2, (notes[note % notes.size()] + arena * 2) / 12.0)
	var key := "note_%d_%d" % [arena, note % notes.size()]
	if not sounds.has(key):
		sounds[key] = synth("note", frequency)
	music.stop()
	music.stream = sounds[key]
	music.volume_db = linear_to_db(
		maxf(0.001, float(Profile.data["music"]) * float(Profile.data["master"]) * 0.22)
	)
	music.play()
	note += 1


func _exit_tree() -> void:
	if is_instance_valid(music):
		music.stop()
		music.stream = null
	for voice: AudioStreamPlayer3D in voices:
		voice.stop()
		voice.stream = null
	sounds.clear()
