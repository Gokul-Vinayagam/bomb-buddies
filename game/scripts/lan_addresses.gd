class_name LanAddresses
extends RefCounted


static func is_local_ipv4(address: String) -> bool:
	if not address.is_valid_ip_address() or address.count(".") != 3:
		return false
	var parts := address.split(".")
	return (
		int(parts[0]) == 10
		or (int(parts[0]) == 192 and int(parts[1]) == 168)
		or (int(parts[0]) == 172 and int(parts[1]) >= 16 and int(parts[1]) <= 31)
		or (int(parts[0]) == 169 and int(parts[1]) == 254)
	)


static func priority(interface_name: String) -> int:
	var key := interface_name.to_lower()
	if key.begins_with("wlan") or key.begins_with("ap") or key.contains("wi-fi"):
		return 0
	if key.begins_with("eth") or key.begins_with("en"):
		return 1
	if key.begins_with("tun") or key.begins_with("vpn") or key.begins_with("docker"):
		return 3
	return 2


static func candidates(interfaces: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in interfaces:
		if is_local_ipv4(str(entry.get("ipv4", ""))):
			result.append(entry.duplicate())
	result.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return priority(str(a["interface"])) < priority(str(b["interface"]))
	)
	return result


static func prefixes(interfaces: Array[Dictionary]) -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in candidates(interfaces):
		var ip := str(entry["ipv4"])
		var prefix := ip.substr(0, ip.rfind(".") + 1)
		if prefix not in result:
			result.append(prefix)
		if result.size() >= 4:
			break
	return result
