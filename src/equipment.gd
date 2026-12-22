extends RefCounted
const Items := preload("res://src/items.gd")
const Catalog := preload("res://src/gear_catalog.gd")
const Wear := preload("res://src/wear.gd")
const Skills := preload("res://src/skills.gd")
const Balance := preload("res://src/balance.gd")


static func rarity(item: String) -> int:
	var info: Dictionary = Items.ITEMS.get(item, {})
	if item in ["Aurorite Sword", "Starheart", "Lumen Crystal", "Aurorite"]:
		return 6
	if item in Balance.GREAT_TROPHY or item in ["Tusk Knife", "Horn Shield", "Fang Spear", "Red Mantle"]:
		return 5
	if item in ["Choir Sword", "Cinder Spear"]:
		return 4
	return info.get("rarity", clampi(info.get("tier", 1) - 1, 0, 3))


static func tint(item: String) -> Color:
	return Color(Catalog.INKS[rarity(item)])


static func slot(item: String) -> String:
	return Items.ITEMS.get(item, {}).get("slot", "")


# A missing armor preference means automatic selection, including old saves.
# An explicitly empty slot stays empty. Never trust an item no longer owned.
static func worn(c: Dictionary, key: String) -> String:
	var selected: Dictionary = c.get("equipment", {})
	if not selected.has(key):
		return Items.best_armor(c.inventory) if key == "armor" else ""
	var item: String = selected[key]
	return item if slot(item) == key and Items.has(c.inventory, item) else ""


static func outfit(c: Dictionary) -> Dictionary:
	var result := {}
	for key in Catalog.SLOTS:
		var item := worn(c, key)
		if item != "":
			result[key] = item
	if not result.is_empty():
		result["dye"] = int(c.get("dye", 0))
	return result


static func warmth(inv: Dictionary, armor: String) -> String:
	var best := ""
	for item in inv:
		if not Items.has(inv, item) or (slot(item) == "armor" and item != armor):
			continue
		var value: float = Items.ITEMS.get(item, {}).get("insulation", 1.0)
		if value < Items.ITEMS.get(best, {}).get("insulation", 1.0):
			best = item
	return best


static func matching(look: Dictionary) -> String:
	var group: String = Items.ITEMS.get(look.get("armor", ""), {}).get("set", "")
	if group == "":
		return ""
	for key in ["helmet", "gloves", "boots"]:
		if Items.ITEMS.get(look.get(key, ""), {}).get("set") != group:
			return ""
	return group


static func reduction(look: Dictionary) -> float:
	var factor: float = Items.ITEMS.get(look.get("armor", ""), {}).get("armor", 1.0)
	for key in ["helmet", "gloves", "boots"]:
		if look.has(key):
			var info: Dictionary = Items.ITEMS[look[key]]
			factor *= 1.0 - 0.01 * (info.tier + 1 + info.get("grade", 0))
	if look.get("accessory") == "Deepwater Ward":
		factor *= 0.91
	elif look.get("accessory") == "Grove Sentinel":
		factor *= 0.94
	return factor * (0.90 if matching(look) == "Dawnwatch" else 1.0)


static func wild_bonus(c: Dictionary, realm: int = 0) -> float:
	var look := outfit(c)
	var bonus := 0.10 if matching(look) == "Nightglass" else 0.0
	match look.get("accessory", ""):
		"Ashen Seal": bonus += 0.06
		"Coalheart": bonus += 0.12
		"Lunar Astrolabe": bonus += 0.18 if realm > 0 else 0.05
		"Grove Sentinel": bonus += 0.05
	return 1.0 + bonus


static func crafted(item: String, skills: Dictionary) -> String:
	var info: Dictionary = Items.ITEMS.get(item, {})
	if not info.has("art") and not info.has("set"):
		return item
	# Better stock lowers the required skill for fine and master work.
	var score: int = Skills.level_of(skills, "Crafting") + 4 * int(info.tier)
	return Catalog.variant(item, 2 if score >= 58 else (1 if score >= 30 else 0), 0)


# The same recipe index can produce a different grade as skill rises.
static func product_recipe(recipe: Dictionary, skills: Dictionary) -> Dictionary:
	var result := crafted(recipe.item, skills)
	if result == recipe.item:
		return recipe
	var resolved := recipe.duplicate()
	resolved.item = result
	return resolved


static func actions(item: String) -> Dictionary:
	var info: Dictionary = Items.ITEMS.get(item, {})
	var options := {}
	if info.has("slot"):
		options["equip"] = "Equip / remove"
		options["dye"] = "Change outfit dye"
		if info.slot == "armor":
			options["auto"] = "Auto-select armor"
	if info.has("art"):
		if info.get("socket", 0) != 1:
			options["flame"] = "Enchant · Sun Ruby"
		if info.get("socket", 0) != 2:
			options["tide"] = "Enchant · Tide Opal"
	if info.has("art") or info.has("set"):
		if info.get("grade", 0) < 2:
			options["reforge"] = "Reforge · 2 Iron Bars + 1 Star Filament"
		if not Items.recipe_of(item).is_empty():
			options["repair"] = "Repair · " + Items.cost_text(Items.repair_cost(Items.recipe_of(item)))
	if Items.max_uses(item) > 0 and not Items.recipe_of(item).is_empty() and (info.has("slot") or info.has("tool") or info.has("block")):
		options["salvage"] = "Salvage one · " + Items.cost_text(salvage(item))
	return options


static func salvage(item: String) -> Dictionary:
	var scrap := {}
	var recipe := Items.recipe_of(item)
	for part in recipe.get("cost", {}):
		var n: int = int(recipe.cost[part]) / 3
		if n > 0 and part not in Balance.GREAT_TROPHY and part != "Star Filament":
			scrap[part] = n
	if scrap.is_empty():
		scrap["Fiber"] = 1
	var gem: int = Items.ITEMS[item].get("socket", 0)
	if gem:
		scrap[Catalog.GEMS[gem - 1]] = 1
	return scrap


# Work on the most worn copy. Other copies and their condition do not change.
static func act(world, peer: int, c: Dictionary, at: Vector3, arg: Variant) -> void:
	if not arg is Array or arg.size() != 2 or not arg[0] is String or not arg[1] is String:
		return
	var item: String = arg[0]
	var op: String = arg[1]
	if not Items.has(c.inventory, item) or not Items.ITEMS.has(item) or not actions(item).has(op):
		return
	var info: Dictionary = Items.ITEMS[item]
	if not c.has("equipment"):
		c.equipment = {}
	if op == "equip":
		c.equipment[info.slot] = "" if worn(c, info.slot) == item else item
	elif op == "auto":
		c.equipment.erase("armor")
	elif op == "dye":
		c["dye"] = (int(c.get("dye", 0)) + 1) % Catalog.DYES.size()
	else:
		if not world.near_structure("workbench", at, 6.0):
			world._notice(peer, "Stand beside a workbench")
			return
		var grade: int = info.get("grade", 0)
		var gem: int = info.get("socket", 0)
		var cost := {}
		match op:
			"reforge":
				grade += 1
				cost = {"Iron Bar": 2, "Star Filament": 1}
			"repair":
				cost = Items.repair_cost(Items.recipe_of(item))
			"flame", "tide":
				gem = 1 if op == "flame" else 2
				cost[Catalog.GEMS[gem - 1]] = 1
		if not Items.can_afford(c.inventory, cost):
			world._notice(peer, "Requires " + Items.cost_text(cost))
			return
		var left := Wear.in_use(c.wear, item, Items.max_uses(item))
		var result := Catalog.variant(info.get("origin", item), grade, gem)
		if op == "repair" and left >= Items.max_uses(item):
			return
		if op not in ["salvage", "repair"] and not Items.ITEMS.has(result):
			return
		Items.pay(c.inventory, cost)
		Wear.drop_in_use(c.wear, item)
		if op != "repair":
			c.inventory[item] -= 1
			if op == "salvage":
				var scrap := salvage(item)
				for part in scrap:
					c.inventory[part] = int(c.inventory.get(part, 0)) + scrap[part]
				world._notice(peer, "Recovered " + Items.cost_text(scrap))
			else:
				c.inventory[result] = int(c.inventory.get(result, 0)) + 1
				if left < Items.max_uses(item):
					var wear := Wear.worn(c.wear, result)
					wear.append(left)
					Wear.set_worn(c.wear, result, wear)
				if c.equipment.get(slot(item)) == item:
					c.equipment[slot(item)] = result
				world._notice(peer, "Forged " + result)
	world._push_inventory(peer)
	world.saving.soon(world.saving.char_part(world.peer_key[peer]))
