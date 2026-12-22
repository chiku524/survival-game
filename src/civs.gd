extends RefCounted
## Civilizations: groups of players with a town hall, land, ranks, a
## treasury, and dealings with each other. All of this runs on the server;
## the other games are sent what they need to show.

const Balance := preload("res://src/balance.gd")
const Items := preload("res://src/items.gd")

const COLORS := [Color(0.82, 0.2, 0.18), Color(0.2, 0.42, 0.85), Color(0.2, 0.66, 0.3), Color(0.9, 0.75, 0.15), Color(0.6, 0.3, 0.75), Color(0.92, 0.5, 0.15), Color(0.15, 0.7, 0.72), Color(0.88, 0.88, 0.9)]
const RANKS := ["Member", "Officer", "Leader"]
## Points needed for each level; points come from what members give.
const LEVEL_POINTS := Balance.CIV_LEVEL_POINTS
const MAX_LEVEL := Balance.CIV_MAX_LEVEL
const OUTPOST_RADIUS := Balance.OUTPOST_RADIUS
const MAX_HALL_RADIUS := Balance.MAX_HALL_RADIUS
## Upkeep is taken from the treasury every this many days.
const UPKEEP_DAYS := Balance.UPKEEP_DAYS
## Missed payments before the land is no longer protected, and before the
## civilization is gone.
const LAPSE_AFTER := Balance.LAPSE_AFTER
const FADE_AFTER := Balance.FADE_AFTER
## Declaring war costs this from the treasury, and fighting begins this many
## hours later.
const WAR_COST := Balance.WAR_COST
const WAR_NOTICE_HOURS := Balance.WAR_NOTICE_HOURS
## A town this young cannot have war declared on it.
const NEW_TOWN_DAYS := Balance.NEW_TOWN_DAYS
## After a surrender the two cannot go to war again for this long.
const TRUCE_DAYS := Balance.TRUCE_DAYS
const SURRENDER_SHARE := Balance.SURRENDER_SHARE

## Whether everyone is to be told the news at the end of this step.
var push_due := false
const CONQUER_SHARE := Balance.CONQUER_SHARE

var world
var civs := {}
var next_id := 1
## "a:b" with a < b, to "ally" or "war". Anything not here is neutral.
var relations := {}
## "from:to", to "ally" or "peace": an offer waiting for the other leader.
var asks := {}
## For each pair at war, {"at": the hour fighting begins, "on": begun}.
var wars := {}
## For each pair, the day until which neither may declare war on the other.
var truces := {}
var upkeep_day := 0
var next_cid := 1
## The island's history, oldest first: [day, what happened]. It outlasts
## the civilizations it tells of.
var annals: Array = []
## Civilizations that are no more, oldest first:
## [name, color, banner, level, day founded, day ended, wars won].
var fallen: Array = []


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
	return {"civs": civs, "next_id": next_id, "relations": relations, "asks": asks, "upkeep_day": upkeep_day, "next_cid": next_cid, "wars": wars, "truces": truces, "annals": annals, "fallen": fallen}


func restore(data: Dictionary) -> void:
	civs = data.get("civs", {})
	next_id = data.get("next_id", 1)
	relations = data.get("relations", {})
	asks = data.get("asks", {})
	upkeep_day = data.get("upkeep_day", 0)
	next_cid = data.get("next_cid", 1)
	wars = data.get("wars", {})
	truces = data.get("truces", {})
	annals = data.get("annals", [])
	fallen = data.get("fallen", [])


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


func _outposts(id: int, taken_too: bool = true) -> int:
	var count := 0
	for node in world.structures.values():
		if node.civ == id and node.kind == "outpost" and (taken_too or not node.taken):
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
				claims.append([node.id, node.position.x, node.position.z, hall_radius(level) if hall else OUTPOST_RADIUS, hall, node.taken])
		list.append({"id": civ["id"], "name": civ["name"], "color": civ["color"], "banner": civ.get("banner", [0, 0, 0]), "points": civ["points"], "won": int(civ.get("won", 0)), "founded": civ["founded"], "level": level, "lapsed": civ["unpaid"] >= LAPSE_AFTER, "claims": claims, "members": civ["members"].size()})
	var who := {}
	for peer in world.peer_key:
		var c: Dictionary = world.characters[world.peer_key[peer]]
		if c.get("civ", 0) != 0:
			who[peer] = c["civ"]
	var starts := {}
	for k in wars:
		starts[k] = wars[k]["at"]
	return {"civs": list, "rel": relations, "who": who, "wars": starts, "clock": [world.real_days, world.cal_hours(), world.war_hours]}


## What one player may know about their own civilization.
func private(peer: int) -> Dictionary:
	var c: Dictionary = world._char(peer)
	var key: String = world.peer_key[peer]
	var state := {"id": 0, "invites": [], "free": [], "asks": [], "annals": annals.slice(maxi(annals.size() - Balance.ANNALS_SHOWN, 0)), "fallen": fallen}
	for civ in civs.values():
		var left: float = invite_left(civ, key)
		if left > 0.0:
			state["invites"].append([civ["id"], civ["name"], ceili(left)])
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
		if oc["civ"] == 0 and invite_left(mine, world.peer_key[other]) <= 0.0:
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
		"draw": can_take(mine, key), "ledger": mine.get("ledger", []),
		"due": maxi(upkeep_days() - (world.cal_day() - upkeep_day), 0),
		"members": members, "limit": member_limit(level), "outposts": outposts, "built": _outposts(mine["id"], false),
	}, true)
	return state


## How many hours an invitation has left, or 0 if there is none or it has
## run out.
func invite_left(civ: Dictionary, key: String) -> float:
	if not civ["invites"].has(key):
		return 0.0
	# One from before invitations ran out lasts from now.
	if typeof(civ["invites"][key]) == TYPE_BOOL:
		civ["invites"][key] = now_hours() + Balance.INVITE_HOURS
	return maxf(float(civ["invites"][key]) - now_hours(), 0.0)


## How many coins this member could take from the treasury now. What the
## next upkeep needs stays in it.
func can_take(civ: Dictionary, key: String) -> int:
	var rank_here: int = civ["members"].get(key, 0)
	if rank_here < 1:
		return 0
	var free: int = maxi(int(civ["coins"]) - upkeep(level_for(civ["points"]), _outposts(civ["id"])), 0)
	var drawn: Array = civ.get("drawn", {}).get(key, [0, 0])
	var used: int = int(drawn[1]) if int(drawn[0]) == world.cal_day() else 0
	return mini(free, maxi((Balance.OFFICER_DRAW if rank_here == 1 else Balance.LEADER_DRAW) - used, 0))


## The name of another civilization that flies this design on this colour,
## or "". A plain banner is nobody's alone: every civilization begins with one.
func flown_by(color: int, design: Array, but: int) -> String:
	var Cloth = load("res://src/banner.gd")
	design = Cloth.clean(design)
	if design.is_empty() or design == [0, 0, 0]:
		return ""
	for other in civs.values():
		if other["id"] != but and int(other["color"]) == color and Cloth.clean(other.get("banner", [])) == design:
			return other["name"]
	return ""


## Write something into the island's history.
func record(text: String) -> void:
	annals.append([world.cal_day(), text])
	while annals.size() > Balance.ANNALS_KEPT:
		annals.pop_front()


## Tell every game what has changed.
func push() -> void:
	world.cl_civs.rpc(public())
	for peer in world.peer_key:
		world.send_civ(peer, private(peer), false)


## The same, once this step's other news is in. When many leave in one moment
## the server hears of them one at a time, and telling everyone after each
## would be sending to players already gone.
func push_soon() -> void:
	if push_due:
		return
	push_due = true
	_push_due.call_deferred()


func _push_due() -> void:
	push_due = false
	push()


func tell(id: int, text: String) -> void:
	for peer in world.peer_key:
		if world.characters[world.peer_key[peer]]["civ"] == id:
			world._notice(peer, text)
			# And among what has been said, to be read back.
			world.chat_to(peer, world.SAY_CIV, text)


## A town hall has gone up: its builder leads a new civilization.
func founded(peer: int, c: Dictionary, node) -> void:
	var title: String = "%s's Hold" % c["name"]
	var n := 2
	while _named(title):
		title = "%s's Hold %d" % [c["name"], n]
		n += 1
	var id: int = next_id
	next_id += 1
	civs[id] = {"id": id, "name": title, "color": id % COLORS.size(), "members": {world.peer_key[peer]: 2}, "invites": {}, "coins": 0, "points": 0, "unpaid": 0, "founded": world.cal_day()}
	c["civ"] = id
	node.civ = id
	world._notice(peer, "You have founded %s. Press C to run it." % title)
	world.boing.award(world.peer_key[peer], "founder")
	world.boing.charter(world.peer_key[peer], title)
	record("%s founded %s" % [c["name"], title])


func _named(title: String) -> bool:
	for civ in civs.values():
		if civ["name"].to_lower() == title.to_lower():
			return true
	return false


## Why this player may not take a building apart, or "".
func remove_problem(peer: int, c: Dictionary, node) -> String:
	# A siege engine is its builders' wherever it has been wheeled to.
	if node.kind in world.StructureScript.ENGINES and civs.has(node.civ):
		return "" if c["civ"] == node.civ else "This %s belongs to %s" % [world.StructureScript.PIECES[node.kind]["name"].to_lower(), civs[node.civ]["name"]]
	if node.kind == "townhall" and civs.has(node.civ):
		return "" if c["civ"] == node.civ and rank(peer) == 2 else "Only its leader can take down a town hall"
	var land: Dictionary = world.claim_at(node.position)
	if not land.is_empty() and land["id"] != c["civ"]:
		return "This land belongs to %s" % land["name"]
	if node.kind == "outpost" and civs.has(node.civ) and (c["civ"] != node.civ or rank(peer) < 1):
		return "Only officers can take down an outpost"
	if (node.kind in world.StructureScript.WORKS or node.kind in world.StructureScript.SITES) and civs.has(node.civ) and (c["civ"] != node.civ or rank(peer) < 1):
		return "Only officers can take down a civilization's works"
	return ""


## How many of these kinds of building a civilization has.
func count_of(id: int, kinds: Array) -> int:
	var count := 0
	for node in world.structures.values():
		if node.civ == id and node.kind in kinds:
			count += 1
	return count


## Why this player may not build a siege engine, or "".
func engine_problem(c: Dictionary) -> String:
	if not civs.has(c["civ"]):
		return "Siege engines are built by a civilization"
	var most: int = Balance.ENGINES_PER_LEVEL * level_for(civs[c["civ"]]["points"])
	if count_of(c["civ"], world.StructureScript.ENGINES) >= most:
		return "Your civilization needs a higher level for more than %d siege engines" % most
	return ""


## Why this player may not stake out a work here, or "".
func work_problem(peer: int, c: Dictionary, kind: String, at: Vector3) -> String:
	var S = world.StructureScript
	if not civs.has(c["civ"]):
		return "A civilization's works can only be raised on its own land"
	if rank(peer) < 1:
		return "Only officers can stake out a work"
	var id: int = c["civ"]
	var level: int = level_for(civs[id]["points"])
	var work: String = S.PIECES[kind]["work"]
	for node in world.structures.values():
		if (node.kind in S.WORKS or node.kind in S.SITES) and Vector2(node.position.x - at.x, node.position.z - at.z).length() < 2.0:
			return "A work stands there already"
	if count_of(id, S.SITES) >= Balance.WORK_SITES_MOST:
		return "Finish one of the %d works you have begun first" % Balance.WORK_SITES_MOST
	match work:
		"rampart":
			if count_of(id, ["rampart", "rampartsite"]) >= Balance.RAMPARTS_PER_LEVEL * level:
				return "Your civilization needs a higher level for more than %d ramparts" % (Balance.RAMPARTS_PER_LEVEL * level)
		"gate":
			if count_of(id, ["gate", "gatesite"]) >= Balance.GATES_PER_LEVEL * level:
				return "Your civilization needs a higher level for more than %d gates" % (Balance.GATES_PER_LEVEL * level)
		"guildhall":
			if count_of(id, ["guildhall", "guildsite"]) >= 1:
				return "Your civilization already has a guild hall or site"
		"forge":
			if level < Balance.FORGE_LEVEL:
				return "A great forge needs a civilization of level %d" % Balance.FORGE_LEVEL
			if count_of(id, ["forge", "forgesite"]) >= 1:
				return "Your civilization has its great forge"
	return ""


## Goods have gone into a civilization's works: they count towards its level.
func credit(id: int, points: int) -> void:
	var civ: Dictionary = civs[id]
	var before: int = level_for(civ["points"])
	civ["points"] += points
	if level_for(civ["points"]) > before:
		record("%s reached level %d" % [civ["name"], level_for(civ["points"])])
		tell(id, "%s has reached level %d: more land, more members, and another outpost" % [civ["name"], level_for(civ["points"])])
	push_soon()


## Whether two civilizations are allies.
func allied(a: int, b: int) -> bool:
	return a != 0 and b != 0 and relations.get(pair(a, b), "") == "ally"


## A building has been taken apart. Without its town hall a civilization ends.
func removed(kind: String, id: int, at: Vector3) -> void:
	if kind == "townhall" and civs.has(id):
		disband(id, "%s is no more: its town hall was taken down." % civs[id]["name"], at, true)
	if kind in ["townhall", "outpost"]:
		push()


func disband(id: int, reason: String, hall_at: Vector3, has_hall: bool) -> void:
	var civ: Dictionary = civs[id]
	tell(id, reason)
	record(reason.trim_suffix(".") if reason != "" else "%s was left by the last of its people" % civ["name"])
	for key in civ["members"]:
		if world.characters.has(key):
			world.characters[key]["civ"] = 0
	for node in world.structures.values():
		if node.civ == id:
			if node.kind == "townhall":
				hall_at = node.position
				has_hall = true
			if node.kind == "guildhall" and not node.items.is_empty():
				world._drop_bag(node.position + Vector3(0,0.4,2.6),node.items,"Stores of " + civ.name,world.BAG_SECONDS,node.wear)
				node.items = {}
				node.wear = {}
			node.civ = 0
	# Whatever was in the treasury is left where the hall stood.
	if civ["coins"] > 0 and has_hall:
		world._drop_bag(hall_at + Vector3(0.0, 0.3, 3.5), {"Coins": civ["coins"]}, "Treasury of %s" % civ["name"], world.BAG_SECONDS)
	for table in [relations, asks, wars, truces]:
		for k in table.keys():
			var ends: PackedStringArray = k.split(":")
			if int(ends[0]) == id or int(ends[1]) == id:
				table.erase(k)
	fallen.append([civ["name"], civ["color"], civ.get("banner", [0, 0, 0]), level_for(civ["points"]), civ["founded"], world.cal_day(), int(civ.get("won", 0))])
	while fallen.size() > Balance.FALLEN_KEPT:
		fallen.pop_front()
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
	if action == "civ_look":
		# The same, for a game that wants the history without the panel.
		world.send_civ(peer, private(peer), false)
		return
	if action == "civ_join":
		if typeof(arg) != TYPE_INT or not civs.has(arg) or c["civ"] != 0:
			return
		var joining: Dictionary = civs[arg]
		if invite_left(joining, key) <= 0.0:
			joining["invites"].erase(key)
			world._notice(peer, "You have no invitation to %s, or it has run out. Ask for another" % joining["name"])
			world.send_civ(peer, private(peer), false)
			return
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
			record("%s took the name %s" % [civ["name"], title])
			civ["name"] = title
			tell(civ["id"], "Your civilization is now called %s" % title)
		"civ_color":
			if mine < 2 or typeof(arg) != TYPE_INT or arg < 0 or arg >= COLORS.size():
				return
			var same: String = flown_by(arg, civ.get("banner", [0, 0, 0]), civ["id"])
			if same != "":
				world._notice(peer, "%s already flies that banner in that colour. Change your banner first" % same)
				return
			civ["color"] = arg
		"civ_banner":
			# arg is [pattern, second colour, emblem].
			var design: Array = load("res://src/banner.gd").clean(arg)
			if mine < 2 or design.is_empty():
				return
			var same: String = flown_by(civ["color"], design, civ["id"])
			if same != "":
				world._notice(peer, "%s already flies that banner" % same)
				return
			civ["banner"] = design
		"civ_invite":
			if mine < 1 or typeof(arg) != TYPE_INT or not world.peer_key.has(arg):
				return
			var guest: Dictionary = world._char(arg)
			if guest["civ"] != 0:
				world._notice(peer, "%s already belongs to a civilization" % guest["name"])
				return
			civ["invites"][world.peer_key[arg]] = now_hours() + Balance.INVITE_HOURS
			world._notice(peer, "You invited %s. The invitation lasts %d days" % [guest["name"], int(Balance.INVITE_HOURS / 24.0)])
			world._notice(arg, "%s invites you to join %s. Press C to answer within %d days." % [c["name"], civ["name"], int(Balance.INVITE_HOURS / 24.0)])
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
				# Coins that only put back what was taken out earn nothing.
				var back: int = mini(amount, int(civ.get("owed", 0)))
				civ["owed"] = int(civ.get("owed", 0)) - back
				civ["points"] += amount - back
			else:
				civ["points"] += amount * Items.value_of(item)
			var level: int = level_for(civ["points"])
			if level > before:
				record("%s reached level %d" % [civ["name"], level])
				tell(civ["id"], "%s has reached level %d: more land, more members, and another outpost" % [civ["name"], level])
			# A late payment is settled as soon as the treasury can cover it.
			var cost: int = upkeep(level, _outposts(civ["id"]))
			if civ["unpaid"] > 0 and civ["coins"] >= cost:
				civ["coins"] -= cost
				world.count_coins("Upkeep of civilizations", -cost)
				civ["unpaid"] = 0
				tell(civ["id"], "The upkeep of %s is paid and its land is protected" % civ["name"])
		"civ_take":
			# arg is how many coins to take from the treasury.
			if typeof(arg) != TYPE_INT or arg < 1:
				return
			if mine < 1:
				world._notice(peer, "Only the leader and officers can take coins from the treasury")
				return
			var keep: int = upkeep(level_for(civ["points"]), _outposts(civ["id"]))
			var amount: int = mini(arg, can_take(civ, key))
			if amount < 1:
				if int(civ["coins"]) <= keep:
					world._notice(peer, "The treasury has %d coins and keeps %d for its next upkeep" % [civ["coins"], keep])
				else:
					world._notice(peer, "%s can take %d coins a day, and you have taken them" % ["An officer" if mine == 1 else "The leader", Balance.OFFICER_DRAW if mine == 1 else Balance.LEADER_DRAW])
				return
			civ["coins"] -= amount
			civ["owed"] = int(civ.get("owed", 0)) + amount
			if not civ.has("drawn"):
				civ["drawn"] = {}
			var drawn: Array = civ["drawn"].get(key, [0, 0])
			civ["drawn"][key] = [world.cal_day(), amount + (int(drawn[1]) if int(drawn[0]) == world.cal_day() else 0)]
			world._grant_all(peer, {"Coins": amount})
			tell(civ["id"], "%s took %d coins from the treasury of %s" % [c["name"], amount, civ["name"]])
			# Kept, so that someone who was away can read of it.
			if not civ.has("ledger"):
				civ["ledger"] = []
			civ["ledger"].append([world.cal_day(), c["name"], amount])
			while civ["ledger"].size() > Balance.LEDGER_KEPT:
				civ["ledger"].pop_front()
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
			if world.cal_day() - other["founded"] < NEW_TOWN_DAYS:
				world._notice(peer, "%s was founded too recently to be attacked" % other["name"])
				return
			if world.cal_day() < truces.get(k, 0):
				world._notice(peer, "There is a truce with %s for %d more days" % [other["name"], truces[k] - world.cal_day()])
				return
			if civ["coins"] < WAR_COST:
				world._notice(peer, "Declaring war costs %d coins from the treasury" % WAR_COST)
				return
			civ["coins"] -= WAR_COST
			world.count_coins("Declaring war", -WAR_COST)
			relations[k] = "war"
			wars[k] = {"at": now_hours() + WAR_NOTICE_HOURS, "on": false}
			asks.erase(out)
			asks.erase(back)
			tell(civ["id"], "%s has declared war on %s. Fighting begins in %s." % [civ["name"], other["name"], "24 hours" if world.real_days else "a day"])
			tell(other["id"], "%s has declared war on %s. Fighting begins in %s." % [civ["name"], other["name"], "24 hours" if world.real_days else "a day"])
			record("%s declared war on %s" % [civ["name"], other["name"]])
		"surrender":
			# Give up: a share of the treasury buys an end to it and a truce.
			if now != "war":
				return
			var share: int = int(civ["coins"] * SURRENDER_SHARE)
			civ["coins"] -= share
			other["coins"] += share
			relations.erase(k)
			wars.erase(k)
			asks.erase(out)
			asks.erase(back)
			truces[k] = world.cal_day() + TRUCE_DAYS
			tell(civ["id"], "%s has surrendered to %s and paid %d coins" % [civ["name"], other["name"], share])
			tell(other["id"], "%s has surrendered to %s and paid %d coins" % [civ["name"], other["name"], share])
			other["won"] = int(other.get("won", 0)) + 1
			record("%s surrendered to %s and paid %d coins" % [civ["name"], other["name"], share])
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
				record("%s and %s became allies" % [civ["name"], other["name"]])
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
				record("The alliance between %s and %s ended" % [civ["name"], other["name"]])
			elif now == "war" and asks.get(back, "") == "peace":
				asks.erase(back)
				relations.erase(k)
				wars.erase(k)
				tell(civ["id"], "%s and %s are at peace" % [civ["name"], other["name"]])
				tell(other["id"], "%s and %s are at peace" % [civ["name"], other["name"]])
				record("%s and %s made peace" % [civ["name"], other["name"]])
			elif now == "war":
				asks[out] = "peace"
				world._notice(peer, "You offered %s peace" % other["name"])
				tell(other["id"], "%s offers peace. Your leader can answer with C." % civ["name"])
			else:
				# Take back an offer that has not been answered.
				asks.erase(out)


## Days between payments of upkeep.
func upkeep_days() -> int:
	return Balance.UPKEEP_REAL_DAYS if world.real_days else UPKEEP_DAYS


## The world has changed which clock it goes by: move every time kept here.
func shift(hours: float) -> void:
	var days: int = roundi(hours / 24.0)
	for civ in civs.values():
		civ["founded"] += days
	if upkeep_day != 0:
		upkeep_day += days
	for k in truces:
		truces[k] += days
	for k in wars:
		wars[k]["at"] += hours


## The time in hours on the calendar that wars and upkeep go by.
func now_hours() -> float:
	return world.cal_hours()


## True once a declared war between two civilizations has begun.
func at_war(a: int, b: int) -> bool:
	return a != 0 and b != 0 and a != b and wars.get(pair(a, b), {}).get("on", false)


## A town hall has been broken in a war: the winner takes a share of the
## treasury and the loser is no more.
func conquered(loser: int, winner: int, at: Vector3) -> void:
	var lost: Dictionary = civs[loser]
	var title: String = lost["name"]
	if civs.has(winner):
		var share: int = int(lost["coins"] * CONQUER_SHARE)
		lost["coins"] -= share
		civs[winner]["coins"] += share
		civs[winner]["won"] = int(civs[winner].get("won", 0)) + 1
		# What the fallen held is the victor's: outposts and the land round
		# them, works, and siege engines.
		var taken := 0
		# The middles of the land that changes hands, and how far each reaches.
		var lost_land: Array = [[at, hall_radius(level_for(lost["points"]))]]
		for node in world.structures.values():
			if node.civ == loser and node.kind != "townhall":
				node.civ = winner
				taken += 1
				if node.kind == "outpost":
					node.taken = true
					lost_land.append([node.position, OUTPOST_RADIUS])
				elif node.kind in world.StructureScript.ENGINES:
					world._let_go(node.id)
				else:
					world._tell_whose(node)
		# And where the hall stood an outpost of the victor's goes up, so
		# that the town round it is held and not simply freed.
		world.cl_structure_add.rpc(world.next_structure_id, "outpost", at, 0.0, 1)
		world.structures[world.next_structure_id].civ = winner
		world.structures[world.next_structure_id].taken = true
		world.next_structure_id += 1
		tell(winner, "%s has fallen. Your treasury takes %d coins, an outpost of yours stands where its hall stood%s." % [title, share, ", and %d of its outposts, works, and engines are yours" % taken if taken > 0 else ""])
		# The fallen do not go on waking among their conquerors.
		for key in lost["members"]:
			world.unbed(key, lost_land)
		disband(loser, "%s has fallen to %s." % [title, civs[winner]["name"]], at, true)
	else:
		disband(loser, "%s has fallen." % title, at, true)
	push()


## Wars begin when their day's notice is up.
func tick() -> void:
	# Invitations that have run out are forgotten.
	for civ in civs.values():
		for key in civ["invites"].keys():
			if invite_left(civ, key) <= 0.0:
				civ["invites"].erase(key)
				push_soon()
	for k in wars:
		if not wars[k]["on"] and now_hours() >= wars[k]["at"]:
			wars[k]["on"] = true
			var ends: PackedStringArray = k.split(":")
			for id in [int(ends[0]), int(ends[1])]:
				tell(id, "The war between %s and %s has begun" % [civs[int(ends[0])]["name"], civs[int(ends[1])]["name"]])
			push()


## Take upkeep when it falls due. Land that is not paid for stops being
## protected, and a civilization nobody pays for is gone in the end.
func daily() -> void:
	if upkeep_day == 0:
		upkeep_day = world.cal_day()
	if world.cal_day() - upkeep_day < upkeep_days():
		return
	upkeep_day = world.cal_day()
	for id in civs.keys():
		var civ: Dictionary = civs[id]
		if world.cal_day() - civ["founded"] < upkeep_days():
			continue
		var cost: int = upkeep(level_for(civ["points"]), _outposts(id))
		if civ["coins"] >= cost:
			civ["coins"] -= cost
			world.count_coins("Upkeep of civilizations", -cost)
			civ["unpaid"] = 0
			# Upkeep keeps what is the civilization's own in repair: its
			# halls, outposts, ramparts, gates, and forge. Members' houses
			# are theirs to mend.
			var mended := PackedInt32Array()
			for node in world.structures.values():
				if node.civ == id and node.weathered(world.cal_day()) > 0.0:
					mended.append(node.id)
			if not mended.is_empty():
				world.cl_mended_many.rpc(mended, world.cal_day())
			tell(id, "%s paid %d coins in upkeep%s" % [civ["name"], cost, ", and its works were mended" if not mended.is_empty() else ""])
			continue
		civ["unpaid"] += 1
		if civ["unpaid"] >= FADE_AFTER:
			disband(id, "%s has faded away: nobody paid for its land." % civ["name"], Vector3.ZERO, false)
		elif civ["unpaid"] >= LAPSE_AFTER:
			tell(id, "%s cannot pay its upkeep of %d coins. Its land is no longer protected." % [civ["name"], cost])
		else:
			tell(id, "%s could not pay its upkeep of %d coins. Give coins at the town hall soon." % [civ["name"], cost])
	push()
