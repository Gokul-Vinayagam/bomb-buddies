class_name RoomCode
extends RefCounted

const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const PREFIXES: Array[String] = [
	"192.168.43.", "192.168.137.", "172.20.10.", "192.168.1.", "192.168.0."
]


static func encode(address: String) -> String:
	for index: int in range(PREFIXES.size()):
		if address.begins_with(PREFIXES[index]):
			var host := int(address.get_slice(".", 3))
			if host < 1 or host > 254:
				return ""
			var value := (index << 8) | host
			value = (value << 5) | ((value * 7 + 13) % ALPHABET.length())
			var result := ""
			for digit: int in range(4):
				result = ALPHABET[value % ALPHABET.length()] + result
				value /= ALPHABET.length()
			return result
	return ""


static func decode(code: String) -> String:
	if code.length() != 4:
		return ""
	var value := 0
	for letter: String in code.to_upper():
		var digit := ALPHABET.find(letter)
		if digit < 0:
			return ""
		value = value * ALPHABET.length() + digit
	var checksum := value & 31
	value >>= 5
	if checksum != (value * 7 + 13) % ALPHABET.length():
		return ""
	var prefix := value >> 8
	var host := value & 255
	if prefix >= PREFIXES.size() or host < 1 or host > 254:
		return ""
	return PREFIXES[prefix] + str(host)
