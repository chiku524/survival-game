extends RefCounted
## Skill XP and successful weapon hits are the ledger. Old characters
## qualify immediately, and taking up a different path never erases XP.
const Items := preload("res://src/items.gd")
const Gear := preload("res://src/equipment.gd")
const Techniques := preload("res://src/techniques.gd")
const NAMES := ["Vanguard", "Bladedancer", "Ranger", "Arcanist", "Warden", "Artificer"]
const SKILLS := [["Combat","Building"], ["Combat","Skinning"], ["Hunting","Fishing"], ["Combat","Mining"], ["Taming","Foraging"], ["Crafting","Building"]]
const STYLES := [["Greatsword","Warhammer"], ["Dual Daggers","Glaive","Chainblade"], ["Bow","Longbow"], ["Arcane Staff"], [], []]
const ARTS := ["Ironwall", "Petal Rush", "Sky Snare", "Aether Surge", "Greenheart", "Overclock"]
const BENEFITS := [
	"Take 28% less damage from attacks.",
	"Melee hits deal 25% more damage to wild creatures.",
	"Bow hits deal 30% more damage to wildlife. Set a snare here for the first predator within 3 m.",
	"Staff hits deal 30% more damage to wild creatures.",
	"Heal 22 health and restore 30 to your companions within 16 m. Take 15% less attack damage.",
	"Complete two queued crafts per tick at normal cost. Catapult hits deal 25% more damage to wildlife."
]
const PASSIVES := [
	["Bulwark  ·  15% less damage on a block", "Steel  ·  6% less attack damage in armor"],
	["Edge  ·  8% more melee damage", "Tempo  ·  Recover 3 stamina on melee hits"],
	["Fletching  ·  10% more bow damage", "Pin  ·  Bow hits deal 12 extra posture damage"],
	["Embers  ·  10% more staff damage", "Thunder  ·  Staff hits deal 15 extra posture damage"],
	["Bloom  ·  20% more Foraging XP", "Kinship  ·  20% more Taming XP"],
	["Bench  ·  20% more Crafting XP", "Scaffold  ·  20% more Building XP"]
]
const TITLES := ["Shield of Dawn", "Whirling Thorn", "Far Horizon", "Stormweaver", "Keeper of the Wild", "Master of Gears"]
const STEPS := [0, 120, 360, 900, 2000, 4500]
const HAIR := ["Original", "Crown", "Fringe", "Long", "Shaved", "High tail", "Twin knots", "Braid", "Bob"]
const COLORS := ["Original", "Midnight", "Chestnut", "Umber", "Honey", "Copper", "Silver"]
const PIGMENTS := ["262036", "563341", "996347", "e6b467", "c95839", "c6d6eb"]


static func points(c: Dictionary, path: int) -> int:
	var skills: Dictionary = c.get("skills", {})
	var xp := int(skills.get(SKILLS[path][0], 0)) + int(skills.get(SKILLS[path][1], 0))
	for style in STYLES[path]:
		xp += 10 * int(c.get("mastery", {}).get(style, 0))
	return xp


static func rank(c: Dictionary, path: int) -> int:
	return STEPS.bsearch(points(c, path), false)


static func selected(c: Dictionary) -> int:
	return c.get("ascension", {}).get("path", -1)


static func branch(c: Dictionary, path: int, tier: int = 0) -> int:
	return c.get("ascension", {}).get("branches", {}).get(path * 2 + tier, -1)


static func active(c: Dictionary, age: float) -> bool:
	return c.get("ascension", {}).get("until", 0.0) > age


static func incoming(c: Dictionary, age: float, armored: bool, blocked: bool) -> float:
	var path := selected(c)
	if path == 4 and active(c, age):
		return 0.85
	if path != 0:
		return 1.0
	var factor := 0.72 if active(c, age) else 1.0
	if blocked and branch(c, path) == 0:
		factor *= 0.85
	if armored and branch(c, path) == 1:
		factor *= 0.94
	return factor


static func xp_factor(c: Dictionary, skill: String) -> float:
	var path := selected(c)
	if path >= 4:
		var choice := branch(c, path)
		if choice >= 0 and SKILLS[path][1 - choice if path == 4 else choice] == skill:
			return 1.2
	return 1.0


# Only direct hits on wildlife grant mastery. Weapon arts already award
# their rank and damage in techniques.gd. Never award an area hit twice.
static func strike(c: Dictionary, age: float, weapon: String, siege: bool = false) -> Vector2:
	var path := selected(c)
	var damage := 1.0
	var pressure := 0.0
	if siege:
		return Vector2(1.25 if path == 5 and active(c, age) else 1.0, 0)
	if weapon.is_empty():
		return Vector2(1, 0)
	var style := Items.discipline(weapon)
	var family := 3 if style == "Arcane Staff" else (2 if style in ["Bow","Longbow"] else 1)
	if path == family:
		if active(c, age):
			damage += 0.25 if path == 1 else 0.30
		match branch(c, path):
			0: damage += 0.08 if path == 1 else 0.10
			1:
				if path == 1:
					c.stamina = minf(100.0, c.stamina + 3.0)
				else:
					pressure = 12.0 if path == 2 else 15.0
	return Vector2(damage, pressure)


# Public fields are display-only. Keep the real slots for the inventory
# and all damage calculations. A borrowed appearance needs both pieces.
static func decorate(c: Dictionary, look: Dictionary) -> void:
	var a: Dictionary = c.get("ascension", {})
	for key in ["hair", "pigment"]:
		if a.get(key, 0) > 0:
			look[key] = a[key]
	var skin: String = a.get("skin", "")
	if look.has("armor") and skin != "" and Items.has(c.inventory, skin):
		look["skin"] = skin
	var title: int = a.get("title", -1)
	if title >= 0:
		look["honor"] = TITLES[title]


static func snapshot(c: Dictionary, age: float) -> Dictionary:
	var data: Dictionary = c.get("ascension", {}).duplicate(true)
	data["remaining"] = maxf(0.0, data.get("ready", 0.0) - age)
	data["duration"] = maxf(0.0, data.get("until", 0.0) - age)
	data["mastery"] = c.get("mastery", {}).duplicate()
	data["skills"] = c.skills.duplicate()
	return data


static func kit(c: Dictionary) -> Dictionary:
	var gear := {}
	for slot in Gear.Catalog.SLOTS:
		gear[slot] = Gear.worn(c, slot)
	var hand: String = c.get("held", "")
	return {"gear": gear, "hand": hand if Items.has(c.inventory, hand) and hand in Items.HAND_ORDER else "", "dye": c.get("dye", 0)}


static func available(c: Dictionary, loadout: Dictionary) -> bool:
	if loadout.is_empty():
		return false
	for item in loadout.gear.values() + [loadout.hand]:
		if item != "" and not Items.has(c.inventory, item):
			return false
	return true


# Only active traps query nearby herds. Town pets and bosses are
# excluded by nearest_threat. A snare ends on logout or world unload.
static func step_snares(w) -> void:
	for peer in w.snares.keys():
		var trap: Dictionary = w.snares[peer]
		if w.peer_key.get(peer) != trap.owner or w.age >= trap.expires:
			w.snares.erase(peer)
		elif w.age >= trap.next:
			trap.next = w.age + 0.2
			var predator = w.nearest_threat(trap.pos, 3.0)
			if predator != null and predator.pressure(100.0):
				w.snares.erase(peer)
				w._notice(peer, "Snared " + predator.creature_name())


static func use(w, peer: int, c: Dictionary, pos: Vector3, arg: Variant) -> void:
	if not arg is Array or arg.size() != 2 or not arg[0] is String or c.health <= 0:
		return
	var op: String = arg[0]
	if op == "skin":
		if not arg[1] is String or arg[1] not in skins(c.inventory):
			return
	elif not arg[1] is int:
		return
	var n: int = 0 if op == "skin" else arg[1]
	var a: Dictionary = c.get("ascension", {})
	var path := selected(c)
	var hand_changed := false
	var note := ""
	match op:
		"read": pass
		"path", "branch":
			if active(c, w.age):
				w._notice(peer, "Wait for your ability to end before retraining")
				return
			if op == "path":
				if n < -1 or n >= NAMES.size():
					return
				a["path"] = n
			else:
				if path < 0 or n < 0 or n > 3 or rank(c, path) < (2 if n < 2 else 4):
					return
				a.get_or_add("branches", {})[path * 2 + n / 2] = n % 2
		"cast":
			if path < 0:
				w._notice(peer, "Choose a specialization first")
				return
			if a.get("ready", 0.0) > w.age:
				w._notice(peer, "%s ready in %d s" % [ARTS[path], ceili(a.ready - w.age)])
				return
			var upgrade := branch(c, path, 1)
			a["ready"] = w.age + (45.0 if upgrade == 0 else 60.0)
			a["until"] = w.age + (18.0 if upgrade == 1 else 12.0)
			if path == 2:
				w.snares[peer] = {"pos": pos, "owner": w.peer_key[peer], "expires": a.until, "next": w.age}
			if path == 4:
				c.health = minf(100.0, c.health + 22.0)
				for pet in w.nearby_herds(pos, 16.0):
					if pet.owner_id == peer and pet.is_alive() and pet.global_position.distance_squared_to(pos) <= 256.0:
						pet.health = minf(pet.max_health(), pet.health + 30.0)
			note = "%s  ·  %d s" % [ARTS[path], roundi(a.until - w.age)]
		"hair", "pigment":
			if n < 0 or n >= (HAIR.size() if op == "hair" else COLORS.size()):
				return
			a[op] = n
		"skin":
			a["skin"] = arg[1]
		"title":
			if n < -1 or n >= NAMES.size() or (n >= 0 and rank(c, n) < STEPS.size()):
				return
			a["title"] = n
		"save", "wear":
			if n < 0 or n >= 3:
				return
			var kits: Dictionary = a.get_or_add("kits", {})
			if op == "save":
				kits[n] = kit(c)
				note = "Saved equipment set %d" % (n + 1)
			else:
				var saved: Dictionary = kits.get(n, {})
				if not available(c, saved):
					w._notice(peer, "Carry every piece of this set before equipping it")
					return
				c.equipment = saved.gear.duplicate()
				c.held = saved.hand
				c.dye = saved.dye
				w.combat.techniques.charges.erase(peer)
				hand_changed = true
				note = "Equipped set %d" % (n + 1)
		_: return
	if op != "read":
		c["ascension"] = a
		if op in ["wear","hair","pigment","skin","title"]:
			w._sync_outfit(peer, c)
	var data := snapshot(c, w.age)
	if hand_changed:
		data["hold"] = c.held
	if w._is_local(peer):
		w.hud.paths.receive(data)
	else:
		w.cl_world_state.rpc_id(peer, {"paths":data})
	if note != "":
		w._notice(peer, note)


static func skins(inv: Dictionary) -> Array:
	var owned := []
	for item in inv:
		if Gear.slot(item) == "armor" and Items.has(inv, item):
			owned.append(item)
	owned.sort()
	return [""] + owned
