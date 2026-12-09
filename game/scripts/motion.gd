class_name Motion
extends RefCounted

const DT := 1.0 / 60.0
const SPEED := 6.5
const GRAVITY := 22.0
const JUMP := 9.0
const JUMP_BIT := 1 << 16
const THROW_BIT := 1 << 17
const GRAB_BIT := 1 << 18
const EMOTE_BIT := 1 << 19


static func pack(axis: Vector2, buttons: int) -> int:
	return (
		(roundi(clampf(axis.x, -1, 1) * 127) & 255)
		| ((roundi(clampf(axis.y, -1, 1) * 127) & 255) << 8)
		| buttons
	)


static func axis(bits: int) -> Vector2:
	var x := bits & 255
	var y := (bits >> 8) & 255
	if x > 127:
		x -= 256
	if y > 127:
		y -= 256
	return Vector2(x / 127.0, y / 127.0).limit_length()


static func step(p: Dictionary, bits: int, platforms: Array[Dictionary]) -> void:
	if not bool(p["alive"]):
		return
	var dir := axis(bits)
	var v: Vector3 = p["v"]
	var pos: Vector3 = p["p"]
	var speed := SPEED * (0.45 if int(p["ice"]) > 0 else 1.0)
	var impulse: Vector3 = p["impulse"]
	v.x = move_toward(v.x, dir.x * speed, 0.65) + impulse.x
	v.z = move_toward(v.z, dir.y * speed, 0.65) + impulse.z
	p["impulse"] = impulse * 0.0
	if dir.length_squared() > 0.01:
		p["facing"] = Vector3(dir.x, 0, dir.y)
	if bits & JUMP_BIT and bool(p["ground"]):
		v.y = JUMP
		p["ground"] = false
	v.y -= GRAVITY * DT
	var next := pos + v * DT
	p["ground"] = false
	for platform: Dictionary in platforms:
		var center: Vector3 = platform["p"]
		var size: Vector3 = platform["s"]
		var top := center.y + size.y * 0.5
		if absf(next.x - center.x) <= size.x * 0.5 and absf(next.z - center.z) <= size.z * 0.5:
			if v.y <= 0 and pos.y >= top - 0.12 and next.y <= top:
				next.y = top
				v.y = 0.0
				p["ground"] = true
	p["p"] = next
	p["v"] = v
	p["ice"] = maxi(0, int(p["ice"]) - 1)
	p["cooldown"] = maxi(0, int(p["cooldown"]) - 1)


static func recover_actions(
	sequence: int, acknowledged: int, bits: int, recent: PackedInt32Array
) -> int:
	var recovered := bits
	for offset: int in range(recent.size()):
		if sequence - offset - 1 > acknowledged:
			recovered |= recent[offset] & (JUMP_BIT | THROW_BIT | GRAB_BIT | EMOTE_BIT)
	return recovered
