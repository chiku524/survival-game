extends RefCounted
## Things a player can craft from what they carry, and helpers for paying costs.

const RECIPES := [
	{"item": "Stone Axe", "cost": {"Wood": 3, "Stone": 2, "Fiber": 2}, "once": true, "info": "Twice the wood per swing; hits harder than fists"},
	{"item": "Stone Pickaxe", "cost": {"Wood": 3, "Stone": 3, "Fiber": 2}, "once": true, "info": "Twice the stone per swing"},
	{"item": "Spear", "cost": {"Wood": 4, "Stone": 1, "Fiber": 2}, "once": true, "info": "Long reach; hits three times as hard as fists"},
	{"item": "Fishing Rod", "cost": {"Wood": 3, "Fiber": 3}, "once": true, "info": "Aim at open water and press E to cast"},
	{"item": "Hide Armor", "cost": {"Hide": 4, "Fiber": 4}, "once": true, "info": "Bites hurt 40% less, and you lose warmth half as fast"},
	{"item": "Bandage", "cost": {"Fiber": 3}, "once": false, "info": "Press H to heal"},
]


static func cost_text(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for item in cost:
		parts.append("%d %s" % [cost[item], item])
	return ", ".join(parts)


static func can_afford(inventory: Dictionary, cost: Dictionary) -> bool:
	for item in cost:
		if int(inventory.get(item, 0)) < int(cost[item]):
			return false
	return true


static func pay(inventory: Dictionary, cost: Dictionary) -> void:
	for item in cost:
		inventory[item] = int(inventory.get(item, 0)) - int(cost[item])
