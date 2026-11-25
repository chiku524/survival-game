extends RefCounted
## Civilizations: groups of players with a town hall, land, ranks, a
## treasury, and dealings with each other. All of this runs on the server;
## the other games are sent what they need to show.

const Items := preload("res://src/items.gd")

const COLORS := [Color(0.82, 0.2, 0.18), Color(0.2, 0.42, 0.85), Color(0.2, 0.66, 0.3), Color(0.9, 0.75, 0.15), Color(0.6, 0.3, 0.75), Color(0.92, 0.5, 0.15), Color(0.15, 0.7, 0.72), Color(0.88, 0.88, 0.9)]
const RANKS := ["Member", "Officer", "Leader"]
## Points needed for each level; points come from what members give.
const LEVEL_POINTS := [0, 0, 300, 1200, 4000, 12000]
const MAX_LEVEL := 5
const OUTPOST_RADIUS := 22.0
const MAX_HALL_RADIUS := 60.0
## Upkeep is taken from the treasury every this many days.
const UPKEEP_DAYS := 6
## Missed payments before the land is no longer protected, and before the
## civilization is gone.
const LAPSE_AFTER := 2
const FADE_AFTER := 6

var world
var civs := {}
var next_id := 1
## "a:b" with a < b, to "ally" or "war". Anything not here is neutral.
var relations := {}
## "from:to", to "ally" or "peace": an offer waiting for the other leader.
var asks := {}
var upkeep_day := 0
var next_cid := 1


static func hall_radius(level: int) -> float:
	return 30.0 + 6.0 * level


static func level_for(points: int) -> int:
	var level := 1
	while level < MAX_LEVEL and points >= LEVEL_POINTS[level + 1]:
		level += 1
	return level


static func member_limit(level: int) -> int:
	return 4 + 4 * level


static func upkeep(level: int, outposts: int) -> int:
	return 10 * level + 10 * outposts


static func pair(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


func save() -> Dictionary:
	return {"civs": civs, "next_id": next_id, "relations": relations, "asks": asks, "upkeep_day": upkeep_day, "next_cid": next_cid}


func restore(data: Dictionary) -> void:
	civs = data.get("civs", {})
	next_id = data.get("next_id", 1)
	relations = data.get("relations", {})
	asks = data.get("asks", {})
	upkeep_day = data.get("upkeep_day", 0)
	next_cid = data.get("next_cid", 1)


## A character has come into the world: give it a public number, and forget
## a civilization that is no longer there.
func enter(c: Dictionary, key: String) -> void:
	if not c.has("cid"):
		c["cid"] = next_cid
		next_cid += 1
	if not civs.has(c.get("civ", 0)) or not civs[c["civ"]]["members"].has(key):
		c["civ"] = 0


func rank(peer: int) -> int:
	var c = world._char(peer)
	if c == null or not civs.has(c["civ"]):
		return -1
	return civs[c["civ"]]["members"].get(world.peer_key[peer], -1)


func _outposts(id: int) -> int:
	var count := 0
	for node in world.structures.values():
		if node.civ == id and node.kind == "outpost":
			count += 1
	return count


## What every game may know: names, colours, levels, land, and who is who.
func public() -> Dictionary:
	var list: Array = []
	for civ in civs.values():
		var level: int = level_for(civ["points"])
		var claims: Array = []
		for node in world.structures.values():
			if node.civ == civ["id"] and node.kind in ["townhall", "outpost"]:
				var hall: bool = node.kind == "townhall"
				claims.append([node.id, node.position.x, node.position.z, hall_radius(level) if hall else OUTPOST_RADIUS, hall])
		list.append({"id": civ["id"], "name": civ["name"], "color": civ["color"], "level": level, "lapsed": civ["unpaid"] >= LAPSE_AFTER, "claims": claims, "members": civ["members"].size()})
	var who := {}
	for peer in world.peer_key:
		var c: Dictionary = world.characters[world.peer_key[peer]]
		if c.get("civ", 0) != 0:
			who[peer] = c["civ"]
	return {"civs": list, "rel": relations, "who": who}


## What one player may know about their own civilization.
func private(peer: int) -> Dictionary:
	var c: Dictionary = world._char(peer)
	var key: String = world.peer_key[peer]
	var state := {"id": 0, "invites": [], "free": [], "asks": []}
	for civ in civs.values():
		if civ["invites"].has(key):
			state["invites"].append([civ["id"], civ["name"]])
	if c["civ"] == 0:
		return state
	var mine: Dictionary = civs[c["civ"]]
	var level: int = level_for(mine["points"])
	var members: Array = []
	for k in mine["members"]:
		var ch: Dictionary = world.characters.get(k, {})
		members.append([ch.get("cid", 0), ch.get("name", "Someone"), mine["members"][k], k in world.peer_key.values(), k == key])
	for other in world.peer_key:
		var oc: Dictionary = world.characters[world.peer_key[other]]
		if oc["civ"] == 0 and not mine["invites"].has(world.peer_key[other]):
			state["free"].append([other, oc["name"]])
	for ask in asks:
		var ends: PackedStringArray = ask.split(":")
		if int(ends[1]) == mine["id"]:
			state["asks"].append([int(ends[0]), asks[ask]])
	var outposts: int = _outposts(mine["id"])
	state.merge({
		"id": mine["id"], "rank": mine["members"][key], "level": level,
		"points": mine["points"], "next": LEVEL_POINTS[level + 1] if level < MAX_LEVEL else 0,
		"coins": mine["coins"], "upkeep": upkeep(level, outposts), "unpaid": mine["unpaid"],
		"due": maxi(UPKEEP_DAYS - (world.day - upkeep_day), 0),
		"members": members, "limit": member_limit(level), "outposts": outposts,
	}, true)
	return state


## Tell every game what has changed.
func push() -> void:
	world.cl_civs.rpc(public())
	for peer in world.peer_key:
		world.send_civ(peer, private(peer), false)


func tell(id: int, text: String) -> void:
	for peer in world.peer_key:
		if world.characters[world.peer_key[peer]]["civ"] == id:
			world._notice(peer, text)


## A town hall has gone up: its builder leads a new civilization.
func founded(peer: int, c: Dictionary, node) -> void:
	var title: String = "%s's Hold" % c["name"]
	var n := 2
	while _named(title):
		title = "%s's Hold %d" % [c["name"], n]
		n += 1
	var id: int = next_id
	next_id += 1
	civs[id] = {"id": id, "name": title, "color": id % COLORS.size(), "members": {world.peer_key[peer]: 2}, "invites": {}, "coins": 0, "points": 0, "unpaid": 0, "founded": world.day}
	c["civ"] = id
	node.civ = id
	world._notice(peer, "You have founded %s. Press C to run it." % title)


func _named(title: String) -> bool:
	for civ in civs.values():
		if civ["name"].to_lower() == title.to_lower():
			return true
	return false


## Why this player may not take a building apart, or "".
func remove_problem(peer: int, c: Dictionary, node) -> String:
	if node.kind == "townhall" and civs.has(node.civ):
		return "" if c["civ"] == node.civ and rank(peer) == 2 else "Only its leader can take down a town hall"
	var land: Dictionary = world.claim_at(node.position)
	if not land.is_empty() and land["id"] != c["civ"]:
		return "This land belongs to %s" % land["name"]
	if node.kind == "outpost" and civs.has(node.civ) and (c["civ"] != node.civ or rank(peer) < 1):
		return "Only officers can take down an outpost"
	return ""


## A building has been taken apart. Without its town hall a civilization ends.
func removed(kind: String, id: int, at: Vector3) -> void:
	if kind == "townhall" and civs.has(id):
		disband(id, "%s is no more: its town hall was taken down." % civs[id]["name"], at, true)
	if kind in ["townhall", "outpost"]:
		push()


func disband(id: int, reason: String, hall_at: Vector3, has_hall: bool) -> void:
	var civ: Dictionary = civs[id]
	tell(id, reason)
	for key in civ["members"]:
		if world.characters.has(key):
			world.characters[key]["civ"] = 0
	for node in world.structures.values():
		if node.civ == id:
			if node.kind == "townhall":
				hall_at = node.position
				has_hall = true
			node.civ = 0
	# Whatever was in the treasury is left where the hall stood.
	if civ["coins"] > 0 and has_hall:
		world._drop_bag(hall_at + Vector3(0.0, 0.3, 3.5), {"Coins": civ["coins"]}, "Treasury of %s" % civ["name"], world.BAG_SECONDS)
	for table in [relations, asks]:
		for k in table.keys():
			var ends: PackedStringArray = k.split(":")
			if int(ends[0]) == id or int(ends[1]) == id:
				table.erase(k)
	civs.erase(id)


func _leave(key: String, text: String) -> void:
	var c: Dictionary = world.characters[key]
	var civ: Dictionary = civs[c["civ"]]
	var was: int = civ["members"][key]
	civ["members"].erase(key)
	c["civ"] = 0
	if civ["members"].is_empty():
		disband(civ["id"], "", Vector3.ZERO, false)
		return
	tell(civ["id"], text)
	if was == 2:
		# The most senior of those left takes over.
		var heir: String = civ["members"].keys()[0]
		for k in civ["members"]:
			if civ["members"][k] > civ["members"][heir]:
				heir = k
		civ["members"][heir] = 2
		tell(civ["id"], "%s now leads %s" % [world.characters[heir]["name"], civ["name"]])


func _key_of(civ: Dictionary, cid: int) -> String:
	for k in civ["members"]:
		if world.characters.get(k, {}).get("cid", 0) == cid:
			return k
	return ""


## Everything a player can ask for that concerns civilizations.
func handle(peer: int, c: Dictionary, action: String, arg: Variant) -> void:
	var key: String = world.peer_key[peer]
	if action == "civ_open":
		world.send_civ(peer, private(peer), true)
		return
	if action == "civ_join":
		if typeof(arg) != TYPE_INT or not civs.has(arg) or c["civ"] != 0 or not civs[arg]["invites"].has(key):
			return
		var joining: Dictionary = civs[arg]
		if joining["members"].size() >= member_limit(level_for(joining["points"])):
			world._notice(peer, "%s has no room for more members yet" % joining["name"])
			return
		joining["invites"].erase(key)
		joining["members"][key] = 0
		c["civ"] = arg
		tell(arg, "%s has joined %s" % [c["name"], joining["name"]])
		push()
		return
	if not civs.has(c["civ"]):
		return
	var civ: Dictionary = civs[c["civ"]]
	var mine: int = civ["members"][key]
	match action:
		"civ_leave":
			_leave(key, "%s has left %s" % [c["name"], civ["name"]])
			world._notice(peer, "You have left %s" % civ["name"])
		"civ_name":
			if mine < 2 or typeof(arg) != TYPE_STRING:
				return
			var title: String = arg.strip_edges().substr(0, 24)
			if title.length() < 3 or _named(title):
				world._notice(peer, "That name is too short or already taken")
				return
			civ["name"] = title
			tell(civ["id"], "Your civilization is now called %s" % title)
		"civ_color":
			if mine < 2 or typeof(arg) != TYPE_INT or arg < 0 or arg >= COLORS.size():
				return
			civ["color"] = arg
		"civ_invite":
			if mine < 1 or typeof(arg) != TYPE_INT or not world.peer_key.has(arg):
				return
			var guest: Dictionary = world._char(arg)
			if guest["civ"] != 0:
				world._notice(peer, "%s already belongs to a civilization" % guest["name"])
				return
			civ["invites"][world.peer_key[arg]] = true
			world._notice(peer, "You invited %s" % guest["name"])
			world._notice(arg, "%s invites you to join %s. Press C to answer." % [c["name"], civ["name"]])
		"civ_kick":
			var out: String = _key_of(civ, arg) if typeof(arg) == TYPE_INT else ""
			if out == "" or out == key or mine < 1 or civ["members"][out] >= mine:
				return
			for other in world.peer_key:
				if world.peer_key[other] == out:
					world._notice(other, "You were removed from %s" % civ["name"])
			_leave(out, "%s was removed from %s" % [world.characters[out]["name"], civ["name"]])
		"civ_rank":
			# arg is [member number, new rank]. Making someone leader steps down.
			if mine < 2 or typeof(arg) != TYPE_ARRAY or arg.size() != 2 or typeof(arg[0]) != TYPE_INT or typeof(arg[1]) != TYPE_INT:
				return
			var who: String = _key_of(civ, arg[0])
			if who == "" or who == key or arg[1] < 0 or arg[1] > 2:
				return
			civ["members"][who] = arg[1]
			if arg[1] == 2:
				civ["members"][key] = 1
			tell(civ["id"], "%s is now %s of %s" % [world.characters[who]["name"], RANKS[arg[1]].to_lower(), civ["name"]])
		"civ_give":
			# arg is [item, how many]. Coins fill the treasury; goods are used
			# up in the town's works. Both count towards its level.
			if typeof(arg) != TYPE_ARRAY or arg.size() != 2 or typeof(arg[0]) != TYPE_STRING or typeof(arg[1]) != TYPE_INT:
				return
			var item: String = arg[0]
			if item != "Coins" and not Items.tradeable(item):
				return
			var amount: int = mini(arg[1], int(c["inventory"].get(item, 0)))
			if amount < 1:
				return
			var before: int = level_for(civ["points"])
			c["inventory"][item] -= amount
			world._push_inventory(peer)
			if item == "Coins":
				civ["coins"] += amount
				civ["points"] += amount
			else:
				civ["points"] += amount * Items.value_of(item)
			var level: int = level_for(civ["points"])
			if level > before:
				tell(civ["id"], "%s has reached level %d: more land, more members, and another outpost" % [civ["name"], level])
			# A late payment is settled as soon as the treasury can cover it.
			var cost: int = upkeep(level, _outposts(civ["id"]))
			if civ["unpaid"] > 0 and civ["coins"] >= cost:
				civ["coins"] -= cost
				civ["unpaid"] = 0
				tell(civ["id"], "The upkeep of %s is paid and its land is protected" % civ["name"])
		"civ_rel":
			# arg is [the other civilization, "ally", "war", or "neutral"].
			if mine < 2 or typeof(arg) != TYPE_ARRAY or arg.size() != 2 or typeof(arg[0]) != TYPE_INT or typeof(arg[1]) != TYPE_STRING:
				return
			if not civs.has(arg[0]) or arg[0] == civ["id"]:
				return
			_relate(peer, civ, civs[arg[0]], arg[1])
		_:
			return
	push()


func _relate(peer: int, civ: Dictionary, other: Dictionary, want: String) -> void:
	var k: String = pair(civ["id"], other["id"])
	var now: String = relations.get(k, "neutral")
	var out: String = "%d:%d" % [civ["id"], other["id"]]
	var back: String = "%d:%d" % [other["id"], civ["id"]]
	match want:
		"war":
			if now == "war":
				return
			relations[k] = "war"
			asks.erase(out)
			asks.erase(back)
			tell(civ["id"], "%s has declared war on %s" % [civ["name"], other["name"]])
			tell(other["id"], "%s has declared war on %s" % [civ["name"], other["name"]])
		"ally":
			if now == "war":
				world._notice(peer, "Make peace first")
			elif now == "ally":
				return
			elif asks.get(back, "") == "ally":
				asks.erase(back)
				relations[k] = "ally"
				tell(civ["id"], "%s and %s are now allies" % [civ["name"], other["name"]])
				tell(other["id"], "%s and %s are now allies" % [civ["name"], other["name"]])
			else:
				asks[out] = "ally"
				world._notice(peer, "You offered %s an alliance" % other["name"])
				tell(other["id"], "%s offers an alliance. Your leader can answer with C." % civ["name"])
		"neutral":
			if now == "ally":
				relations.erase(k)
				asks.erase(out)
				asks.erase(back)
				tell(civ["id"], "The alliance between %s and %s is over" % [civ["name"], other["name"]])
				tell(other["id"], "The alliance between %s and %s is over" % [civ["name"], other["name"]])
			elif now == "war" and asks.get(back, "") == "peace":
				asks.erase(back)
				relations.erase(k)
				tell(civ["id"], "%s and %s are at peace" % [civ["name"], other["name"]])
				tell(other["id"], "%s and %s are at peace" % [civ["name"], other["name"]])
			elif now == "war":
				asks[out] = "peace"
				world._notice(peer, "You offered %s peace" % other["name"])
				tell(other["id"], "%s offers peace. Your leader can answer with C." % civ["name"])
			else:
				# Take back an offer that has not been answered.
				asks.erase(out)


## Take upkeep when it falls due. Land that is not paid for stops being
## protected, and a civilization nobody pays for is gone in the end.
func daily() -> void:
	if upkeep_day == 0:
		upkeep_day = world.day
	if world.day - upkeep_day < UPKEEP_DAYS:
		return
	upkeep_day = world.day
	for id in civs.keys():
		var civ: Dictionary = civs[id]
		if world.day - civ["founded"] < UPKEEP_DAYS:
			continue
		var cost: int = upkeep(level_for(civ["points"]), _outposts(id))
		if civ["coins"] >= cost:
			civ["coins"] -= cost
			civ["unpaid"] = 0
			tell(id, "%s paid %d coins in upkeep" % [civ["name"], cost])
			continue
		civ["unpaid"] += 1
		if civ["unpaid"] >= FADE_AFTER:
			disband(id, "%s has faded away: nobody paid for its land." % civ["name"], Vector3.ZERO, false)
		elif civ["unpaid"] >= LAPSE_AFTER:
			tell(id, "%s cannot pay its upkeep of %d coins. Its land is no longer protected." % [civ["name"], cost])
		else:
			tell(id, "%s could not pay its upkeep of %d coins. Give coins at the town hall soon." % [civ["name"], cost])
	push()
