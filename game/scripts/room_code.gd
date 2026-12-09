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
	return encode_extended(address)


static func decode(code: String) -> String:
	if code.length() == 8:
		return decode_extended(code)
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


static func encode_extended(address: String) -> String:
	if not address.is_valid_ip_address() or address.count(".") != 3:
		return ""
	var value := 0
	for part: String in address.split("."):
		value = (value << 8) | int(part)
	value = (value << 5) | ((value * 7 + 13) % ALPHABET.length())
	var result := ""
	for digit: int in range(8):
		result = ALPHABET[value % ALPHABET.length()] + result
		value /= ALPHABET.length()
	return result


static func decode_extended(code: String) -> String:
	var value := 0
	for letter: String in code.to_upper():
		var digit := ALPHABET.find(letter)
		if digit < 0:
			return ""
		value = value * ALPHABET.length() + digit
	var checksum := value & 31
	value >>= 5
	if value > 0xffffffff or checksum != (value * 7 + 13) % ALPHABET.length():
		return ""
	return (
		"%d.%d.%d.%d" % [(value >> 24) & 255, (value >> 16) & 255, (value >> 8) & 255, value & 255]
	)
