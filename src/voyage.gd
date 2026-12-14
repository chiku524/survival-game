extends RefCounted
## Star skiffs, on the server: where one can fly, what it burns, what can
## be fitted to it, and carrying its pilot and their party across to a moon
## (see realms.gd). Also the moons' waystones, which every game makes.
##
## A skiff goes where it flies: it sets down on the far side and stands
## there until it is flown again. On each world it remembers where it last
## stood, and sets down there when it comes back. Its owner can always get
## home: from any waystone, or by dying, they wake in their bed or town,
## and their skiff comes home after them.
##
## A skiff also flies to the mini planets its pilot holds as NFTs on BOING
## (see realms.gd and boing.gd): one starfuel, no fitting needed, with their
## party as to a moon. Nobody else's skiff goes there.

const Realms := preload("res://src/realms.gd")
const Items := preload("res://src/items.gd")
const WaystoneScript := preload("res://src/waystone.gd")

var world
## Where each moon's waystone stands, by realm, once worked out.
var waystones := {}
var stones := {}
## The skiff each player last had the list of, by peer, to show it again
## when what they hold on BOING has been read.
var showing := {}
## Counted for the tests: trips flown and skiffs called home.
var flights := 0
var recalled := 0


# --- Waystones --------------------------------------------------------------

## Where a moon's waystone stands: the first flat, dry ground found going
## out from a little south of its middle. The same in every game.
func waystone_point(realm: int) -> Vector3:
	if waystones.has(realm):
		return waystones[realm]
	var terrain = world.terrain
	var middle: Vector2 = Realms.center(realm) + Vector2(0.0, Realms.radius(realm) * 0.4)
	var best := Vector3(middle.x, terrain.height_at(middle.x, middle.y), middle.y)
	var found := false
	for ring in 40:
		for n in maxi(ring * 6, 1):
			var a: float = TAU * n / maxi(ring * 6, 1)
			var x: float = middle.x + cos(a) * ring * 6.0
			var z: float = middle.y + sin(a) * ring * 6.0
			var h: float = terrain.height_at(x, z)
			if h < 1.8 or h > 9.0:
				continue
			var rough := 0.0
			for d in [Vector2(8.0, 0.0), Vector2(-8.0, 0.0), Vector2(0.0, 8.0), Vector2(0.0, -8.0)]:
				rough = maxf(rough, absf(terrain.height_at(x + d.x, z + d.y) - h))
			if rough < 1.3:
				best = Vector3(x, h, z)
				found = true
				break
		if found:
			break
	waystones[realm] = best
	return best


func build_waystones() -> void:
	for realm in range(1, Realms.COUNT + 1):
		var stone = WaystoneScript.new()
		stone.setup(realm)
		world.add_child(stone)
		stone.position = waystone_point(realm)
		stones[realm] = stone


## A mini planet's waystone, made the first time it is wanted: in a game
## with a player on that planet. A server checks a waystone by where it
## stands (waystone_point), and needs none made.
func keep_stone(realm: int) -> void:
	if not Realms.is_planet(realm) or stones.has(realm):
		return
	var stone = WaystoneScript.new()
	stone.setup(realm)
	world.add_child(stone)
	stone.position = waystone_point(realm)
	stones[realm] = stone


## Where a skiff sets down on a world it has not stood on before: in a ring
## round the moon's waystone, each skiff in a place of its own. On the
## island, beside its owner's bed or town.
func landing_point(realm: int, id: int, home: Vector3) -> Vector3:
	var terrain = world.terrain
	var middle: Vector3 = waystone_point(realm) if realm > 0 else home
	for attempt in 12:
		var a: float = (id + attempt) * 2.39996
		var d: float = (16.0 if realm > 0 else 12.0) + ((id + attempt) % 4) * 7.0
		var x: float = middle.x + cos(a) * d
		var z: float = middle.z + sin(a) * d
		var h: float = terrain.height_at(x, z)
		var at := Vector3(x, h, z)
		if h > 1.0 and world.town_at(at, 4.0) == "":
			return at
	return Vector3(middle.x + 14.0, terrain.height_at(middle.x + 14.0, middle.z), middle.z)


# --- The skiff's list ---------------------------------------------------------

## Why this player may not fly this skiff, or "".
func pilot_problem(peer: int, c: Dictionary, skiff) -> String:
	var key: String = world.peer_key.get(peer, "")
	if skiff.owner_key == key or skiff.owner_key == "":
		return ""
	var owner: Dictionary = world.characters.get(skiff.owner_key, {})
	if c["civ"] != 0 and int(owner.get("civ", 0)) == c["civ"]:
		return ""
	return "This star skiff is %s's. Only they and the people of their civilization can fly it" % world._owner_name(skiff.owner_key)


## Starfuel burned to fly to a world.
static func fuel_to(realm: int) -> int:
	return Realms.PLANET_FUEL if Realms.is_planet(realm) else Realms.FUEL[realm]


## Why a skiff cannot fly to a world now, or "".
func trip_problem(c: Dictionary, skiff, realm: int) -> String:
	if Realms.is_planet(realm):
		if not Realms.planet_of(realm) in world.boing.planets_of(c):
			return "Only whoever holds its NFT can fly there"
	elif skiff.fitted < Realms.NEEDS_FITTED[realm]:
		return "Needs the %s" % Realms.FITTINGS[Realms.NEEDS_FITTED[realm] - 1]["name"].to_lower()
	var fuel: int = fuel_to(realm)
	if int(c["inventory"].get("Starfuel", 0)) < fuel:
		return "Needs %d starfuel" % fuel
	return ""


func show(peer: int, c: Dictionary, skiff) -> void:
	var here: int = world.terrain.realm_at(skiff.position.x, skiff.position.z)
	showing[peer] = skiff.id
	# What the pilot holds on BOING is read again if it is old, and the list
	# shown again if it has changed.
	world.boing.read_planets(c, func() -> void: _show_again(peer, skiff.id))
	var rows: Array = []
	var worlds: Array = range(Realms.COUNT + 1)
	var held: Array = world.boing.planets_of(c)
	for n in held:
		worlds.append(Realms.realm_of_planet(n))
	for realm in worlds:
		if realm == here:
			continue
		var problem: String = trip_problem(c, skiff, realm)
		var cost: String = "no fuel" if fuel_to(realm) == 0 else "%d starfuel" % fuel_to(realm)
		var title: String = Realms.TITLE[realm] if realm <= Realms.COUNT else "Your planet %s" % Realms.planet_words(Realms.planet_of(realm))
		rows.append(["%d:fly:%d" % [skiff.id, realm], title, cost, "Fly" if problem == "" else "", problem])
	if skiff.fitted < Realms.FITTINGS.size():
		var fitting: Dictionary = Realms.FITTINGS[skiff.fitted]
		var can: bool = Items.can_afford(c["inventory"], fitting["cost"])
		rows.append(["%d:fit:%d" % [skiff.id, skiff.fitted], "Fit the %s" % fitting["name"].to_lower(), Items.cost_text(fitting["cost"]), "Fit" if can else "", "" if can else "Not enough"])
	var fitted_text: String = "Nothing is fitted to it yet." if skiff.fitted == 0 else "Fitted: %s." % ", ".join(Realms.FITTINGS.slice(0, skiff.fitted).map(func(f): return f["name"].to_lower()))
	var hint: String = "You are on %s. A star skiff carries you, and those of your party within %d m of it, to the moons. Each trip out burns starfuel, made at a furnace; the way home to the island costs none. Each fitting lets it fly one moon further, and is made of what is found on the moon before. %s" % [Realms.name_of(here), int(Realms.ABOARD), fitted_text]
	hint += " " + world.boing.planets_hint(c)
	world._send_list(peer, {"title": "Star skiff", "action": "skiff_do", "rows": rows, "hint": hint, "empty": ""})


## A row's button was pressed: "id:fly:realm" or "id:fit:n".
func act(peer: int, c: Dictionary, pos: Vector3, key: String) -> void:
	var parts: PackedStringArray = key.split(":")
	if parts.size() != 3 or not parts[0].is_valid_int() or not parts[2].is_valid_int():
		return
	var skiff = world.structures.get(int(parts[0]))
	if skiff == null or skiff.kind != "skiff" or skiff.position.distance_to(pos) > Realms.ABOARD + 2.0:
		return
	var problem: String = pilot_problem(peer, c, skiff)
	if problem != "":
		world._notice(peer, problem)
		return
	var n: int = int(parts[2])
	if parts[1] == "fly" and n >= 0 and (n <= Realms.COUNT or Realms.is_planet(n)):
		fly(peer, c, skiff, n)
	elif parts[1] == "fit" and n == skiff.fitted and n < Realms.FITTINGS.size():
		fit(peer, c, skiff)
		show(peer, c, skiff)


func fit(peer: int, c: Dictionary, skiff) -> void:
	var fitting: Dictionary = Realms.FITTINGS[skiff.fitted]
	if not Items.can_afford(c["inventory"], fitting["cost"]):
		world._notice(peer, "The %s takes %s" % [fitting["name"].to_lower(), Items.cost_text(fitting["cost"])])
		return
	Items.pay(c["inventory"], fitting["cost"])
	world._push_inventory(peer)
	world.cl_skiff.rpc(skiff.id, skiff.fitted + 1)
	world.saving.soon("built-%02d" % world.saving.area_of(skiff.position.x, skiff.position.z))
	world._notice(peer, "The %s is fitted. %s" % [fitting["name"].to_lower(), fitting["info"]])


## Fly a skiff to another world, with its pilot and those of their party
## standing near it.
func fly(peer: int, c: Dictionary, skiff, realm: int) -> bool:
	var here: int = world.terrain.realm_at(skiff.position.x, skiff.position.z)
	if realm == here:
		return false
	var problem: String = trip_problem(c, skiff, realm)
	if problem != "":
		world._notice(peer, problem)
		return false
	c["inventory"]["Starfuel"] = int(c["inventory"].get("Starfuel", 0)) - fuel_to(realm)
	world._push_inventory(peer)
	var from: Vector3 = skiff.position
	skiff.docks[here] = from
	var to: Vector3 = skiff.docks.get(realm, Vector3.INF)
	if to == Vector3.INF or _taken(to, skiff.id):
		to = landing_point(realm, skiff.id, world.characters[skiff.owner_key]["spawn"] if world.characters.has(skiff.owner_key) else world.spawn)
	var aboard: Array = [peer]
	for mate in world.social.mates(peer):
		var at = world.player_position(mate)
		if at != null and at.distance_to(from) <= Realms.ABOARD:
			aboard.append(mate)
	for id in world._peers_near(from, 60.0):
		if not id in aboard:
			world.chat_to(id, world.SAY_NEAR, "%s's star skiff rises into the dark, bound for %s" % [c["name"], Realms.name_of(realm)])
	_move_skiff(skiff, to)
	for i in aboard.size():
		var who: int = aboard[i]
		var a: float = i * 1.3
		var spot: Vector3 = to + Vector3(cos(a) * 4.5, 0.0, sin(a) * 4.5 + 4.0)
		spot.y = maxf(world.terrain.height_at(spot.x, spot.z), world.terrain.water_level) + 0.6
		var text: String = "The star skiff sets down on %s" % Realms.name_of(realm) if realm > 0 else "The star skiff brings you home to the island"
		if Realms.is_planet(realm):
			text = "The star skiff sets down on %s" % Realms.planet_words(Realms.planet_of(realm))
		_carry(who, spot, text)
	flights += 1
	return true


## Show a player the skiff's list again, if they are still at it, once
## what they hold on BOING has been read and has changed.
func _show_again(peer: int, id: int) -> void:
	if showing.get(peer, -1) != id:
		return
	var c = world._char(peer)
	var skiff = world.structures.get(id)
	var at = world.player_position(peer)
	if c == null or skiff == null or at == null or skiff.position.distance_to(at) > Realms.ABOARD + 2.0:
		return
	show(peer, c, skiff)


## Whether another skiff stands where this one would set down.
func _taken(at: Vector3, id: int) -> bool:
	for node in world.structures.values():
		if node.id != id and node.position.distance_to(at) < 7.0:
			return true
	return false


func _move_skiff(skiff, to: Vector3) -> void:
	var from: Vector3 = skiff.position
	var before: int = world.saving.area_of(from.x, from.z)
	world.cl_skiff_flown.rpc(skiff.id, from, to)
	world.saving.soon("built-%02d" % before)
	world.saving.soon("built-%02d" % world.saving.area_of(to.x, to.z))


## Put a player somewhere else at once, as the carter does.
func _carry(peer: int, to: Vector3, text: String) -> void:
	var c = world._char(peer)
	if c == null:
		return
	if world.trades.has(peer):
		world._end_trade(peer, "The trade fell through: one of you flew away")
	if world.hauls.has(peer):
		world._let_go(world.hauls[peer])
	c["pos"] = to
	world.moves[peer] = world._fresh_move(to)
	world.moves[peer]["told"] = Time.get_ticks_msec()
	if world._is_local(peer):
		world.player.carried(to, text)
	else:
		world.cl_carried.rpc_id(peer, to, text)


## A player at a waystone goes home: to their bed, or their town.
func go_home(peer: int, c: Dictionary) -> void:
	_carry(peer, c["spawn"], "The waystone carries you home")
	recall(peer, c)


## Bring a player's skiffs to the world they are now waking on, if they
## are standing on another: each sets down where it last stood there.
func recall(peer: int, c: Dictionary) -> void:
	var key: String = world.peer_key.get(peer, "")
	var home: Vector3 = c["spawn"]
	var realm: int = world.terrain.realm_at(home.x, home.z)
	for node in world.structures.values():
		if node.kind != "skiff" or node.owner_key != key:
			continue
		var here: int = world.terrain.realm_at(node.position.x, node.position.z)
		if here == realm:
			continue
		node.docks[here] = node.position
		var to: Vector3 = node.docks.get(realm, Vector3.INF)
		if to == Vector3.INF or _taken(to, node.id):
			to = landing_point(realm, node.id, home)
		_move_skiff(node, to)
		recalled += 1
		world._notice(peer, "Your star skiff has come home after you, to %s" % Realms.name_of(realm))
