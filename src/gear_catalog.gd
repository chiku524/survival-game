extends RefCounted
## A finished object has one stable inventory key. It can move through
## chests, trade, banks and old wear lists without a second identity table.
const SLOTS := ["armor", "helmet", "gloves", "boots", "accessory"]
const COLORS := ["Ivory", "Ruby", "Lagoon", "Iris"]
const DYES := ["e1d5bd", "bb414c", "258f92", "7960ac"]
const RARITIES := ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Celestial"]
const INKS := ["edeef3", "77df98", "73b9ff", "c696ff", "ffce68", "ff777d", "8affed"]
const GEMS := ["Sun Ruby", "Tide Opal"]
const PREFIX := ["", "Fine ", "Master "]
const RUNE := ["", "Flame ", "Tide "]
const GROUPS := ["Dawnwatch", "Nightglass"]
# Boss order is also the append-only order of their animal save records.
const SPOILS := ["Bloomheart", "Storm Pearl", "Furnace Scale", "Abyssal Shell", "Moon Prism", "Living Granite"]
const CHARMS := ["Spring Reliquary", "Tempest Knot", "Coalheart", "Deepwater Ward", "Lunar Astrolabe", "Grove Sentinel"]
const BENEFITS := ["Recover 4 health after a wild kill.", "Gain 3 stamina on a weapon technique hit.", "Deal 12% more damage to wild creatures.", "Take 9% less damage from blows.", "Deal 18% more damage to wildlife on the moons and 5% more elsewhere.", "Take 6% less damage from blows and deal 5% more damage to wildlife."]
const SIGNATURES := {
	"Heartfire": ["Greatsword", "Phoenix Cut", "Skyfall also heals 8 health when it breaks posture."],
	"Raincaller": ["Arcane Staff", "Cloudburst", "Stormglass calls chain lightning even in dry weather."],
}


static func variant(item: String, grade: int, socket: int) -> String:
	return RUNE[socket] + PREFIX[grade] + item


static func build(base: Dictionary) -> Dictionary:
	var all := base.duplicate(true)
	for item in all:
		var info: Dictionary = all[item]
		if info.has("armor"):
			info["slot"] = "armor"
	for gem in GEMS:
		all[gem] = {"tier": 3, "rarity": 2, "weight": 0.1}
	all["Star Filament"] = {"tier": 4, "rarity": 3, "weight": 0.1}
	for group in GROUPS:
		var dawn: bool = group == GROUPS[0]
		for slot in ["helmet", "armor", "gloves", "boots"]:
			var title: String = group + " " + slot.capitalize()
			var bars: int = 5 if slot == "armor" else 2
			var cost := {"Leather": 2, "Fiber": 2}
			cost["Copper Bar" if dawn else "Cobalt Bar"] = bars
			var gear := {"slot": slot, "set": group, "tier": 2 if dawn else 4, "materials": cost,
				"weight": 5.0 if slot == "armor" else 1.0, "rarity": 1 if dawn else 2}
			if slot == "armor":
				gear["armor"] = 0.50 if dawn else 0.34
				gear["insulation"] = 0.8
			all[title] = gear
	all["Choir Locket"] = {"tier": 4, "slot": "accessory", "weight": 0.2, "rarity": 4, "detail": "Restore 4 stamina on a successful parry."}
	all["Ashen Seal"] = {"tier": 5, "slot": "accessory", "weight": 0.2, "rarity": 4, "detail": "Deal 6% more damage to wild creatures."}
	for i in SPOILS.size():
		all[SPOILS[i]] = {"tier": 4, "weight": 0.3, "rarity": 5, "essence": i}
		all[CHARMS[i]] = {"tier": 4, "weight": 0.3, "slot": "accessory", "rarity": 5,
			"detail": BENEFITS[i], "essence": i, "materials": {SPOILS[i]: 1, "Cobalt Bar": 2, "Fiber": 4}}
	for item in SIGNATURES:
		var template: Array = SIGNATURES[item]
		var info: Dictionary = base[template[0]].duplicate(true)
		info.merge({"class": template[0], "art": template[1], "detail": template[2], "rarity": 4,
			"tier": 4, "materials": {"Star Filament": 2, "Cobalt Bar": 4, "Redwood": 3}}, true)
		info.damage *= 1.12
		all[item] = info
	# Only legal combinations can ever be produced. Inventory order of
	# existing items stays intact and upgrades add no new recipe indices.
	for item in all.keys():
		var source: Dictionary = all[item]
		if not source.has("art") and not source.has("set"):
			continue
		for grade in 3:
			for socket in (3 if source.has("art") else 1):
				if grade == 0 and socket == 0:
					continue
				var made := source.duplicate(true)
				made.merge({"origin": item, "grade": grade, "socket": socket,
					"rarity": maxi(source.get("rarity", 1), 3 if socket > 0 else grade + 1)}, true)
				if source.has("damage"):
					made.damage *= 1.0 + 0.06 * grade
				if source.has("armor"):
					made.armor *= 1.0 - 0.04 * grade
				all[variant(item, grade, socket)] = made
	return all
