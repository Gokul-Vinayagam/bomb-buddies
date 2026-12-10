class_name CosmeticCatalog
extends RefCounted

const ITEMS: Array[Dictionary] = [
	{"id": "hat0", "kind": "hat", "value": 0, "name": "Classic bean", "price": 0},
	{"id": "hat1", "kind": "hat", "value": 1, "name": "Golden crown", "price": 50},
	{"id": "hat2", "kind": "hat", "value": 2, "name": "Bouncy antenna", "price": 50},
	{"id": "hat3", "kind": "hat", "value": 3, "name": "Party cone", "price": 50},
	{"id": "face0", "kind": "face", "value": 0, "name": "Bright eyes", "price": 0},
	{"id": "face1", "kind": "face", "value": 1, "name": "Cheeky eyes", "price": 0},
	{"id": "face2", "kind": "face", "value": 2, "name": "Sleepy eyes", "price": 0},
	{"id": "trail0", "kind": "trail", "value": 0, "name": "No trail", "price": 0},
	{"id": "trail1", "kind": "trail", "value": 1, "name": "Golden bubbles", "price": 80},
	{"id": "trail2", "kind": "trail", "value": 2, "name": "Party confetti", "price": 120},
	{"id": "trail3", "kind": "trail", "value": 3, "name": "Teal rings", "price": 100}
]


static func owned(profile: Dictionary, item: Dictionary) -> bool:
	return (
		int(item["price"]) == 0
		or str(item["id"]) in profile.get("catalog_owned", [])
		or (item["kind"] == "hat" and int(item["value"]) in profile.get("unlocked", [0]))
	)


static func equip(profile: Dictionary, identifier: String) -> String:
	for item: Dictionary in ITEMS:
		if item["id"] != identifier:
			continue
		if not owned(profile, item):
			if int(profile.get("coins", 0)) < int(item["price"]):
				return "Earn more coins by finishing matches."
			profile["coins"] = int(profile["coins"]) - int(item["price"])
			var unlocked: Array = profile.get("catalog_owned", []).duplicate()
			unlocked.append(identifier)
			profile["catalog_owned"] = unlocked
		profile[str(item["kind"])] = int(item["value"])
		return "Equipped " + str(item["name"])
	return "Unknown cosmetic. Nothing was changed."
