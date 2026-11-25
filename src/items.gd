extends RefCounted
## Every item in the game, what can be crafted, and helpers for inventories.

## What each item is and does. Later tiers and new items are added here.
##   food / water   hunger and thirst restored by eating one
##   cooks_to       what it becomes at a campfire
##   damage / reach as a weapon (the hardest-hitting one carried is used)
##   doubles        the material this tool gathers twice as fast
##   armor          what bites are multiplied by
##   insulation     what cold is multiplied by
##   heals          health restored by using one
const ITEMS := {
	"Wood": {"tier": 1},
	"Stone": {"tier": 1},
	"Fiber": {"tier": 1},
	"Hide": {"tier": 1},
	"Berries": {"tier": 1, "food": 12.0, "water": 3.0},
	"Raw Meat": {"tier": 1, "cooks_to": "Cooked Meat"},
	"Raw Fish": {"tier": 1, "cooks_to": "Cooked Fish"},
	"Cooked Meat": {"tier": 1, "food": 40.0},
	"Cooked Fish": {"tier": 1, "food": 30.0},
	"Stone Axe": {"tier": 1, "damage": 18.0, "reach": 3.5, "doubles": "Wood"},
	"Stone Pickaxe": {"tier": 1, "doubles": "Stone"},
	"Spear": {"tier": 1, "damage": 34.0, "reach": 4.3},
	"Fishing Rod": {"tier": 1},
	"Hide Armor": {"tier": 1, "armor": 0.6, "insulation": 0.5},
	"Bandage": {"tier": 1, "heals": 35.0},
}
## Fighting with nothing in hand.
const FISTS := {"damage": 10.0, "reach": 3.5}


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


static func has(inventory: Dictionary, item: String) -> bool:
	return int(inventory.get(item, 0)) > 0


## The hardest-hitting weapon carried, as {damage, reach}.
static func weapon(inventory: Dictionary) -> Dictionary:
	var best: Dictionary = FISTS
	for item in inventory:
		var info: Dictionary = ITEMS.get(item, {})
		if has(inventory, item) and info.get("damage", 0.0) > best["damage"]:
			best = info
	return best


## The most filling thing carried that can be eaten as it is, or "".
static func best_food(inventory: Dictionary) -> String:
	var best := ""
	var most := 0.0
	for item in inventory:
		var filling: float = ITEMS.get(item, {}).get("food", 0.0)
		if has(inventory, item) and filling > most:
			most = filling
			best = item
	return best


## True if a carried tool gathers this material twice as fast.
static func doubles(inventory: Dictionary, material: String) -> bool:
	for item in inventory:
		if has(inventory, item) and ITEMS.get(item, {}).get("doubles", "") == material:
			return true
	return false


## Everything carried that protects, multiplied together: 1 is no protection.
## `field` is "armor" or "insulation".
static func protection(inventory: Dictionary, field: String) -> float:
	var factor := 1.0
	for item in inventory:
		if has(inventory, item):
			factor *= ITEMS.get(item, {}).get(field, 1.0)
	return factor
