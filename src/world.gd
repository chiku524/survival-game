extends Node3D
## The game world: sky, island, resources, creatures, players, buildings, HUD.
##
## Multiplayer model: one game is the server (a player hosting, or a server
## running on its own). Every game builds the same island from the same seeds,
## so only changes are sent:
##   - each player sends their own position to everyone else
##   - everything else a player does is a request to the server, which decides
##     and tells whoever needs to know
##   - the server holds every character (what they carry, their health and
##     other needs, where they wake up), moves the creatures, and runs the clock
##   - the server saves the world and every character to a file
## Solo play uses the same code with nobody else connected.

const Mat := preload("res://src/materials.gd")
const TerrainScript := preload("res://src/terrain.gd")
const PlayerScript := preload("res://src/player.gd")
const RemotePlayerScript := preload("res://src/remote_player.gd")
const ResourceScript := preload("res://src/resource_node.gd")
const CreatureScript := preload("res://src/creature.gd")
const HudScript := preload("res://src/hud.gd")
const StructureScript := preload("res://src/structure.gd")
const Items := preload("res://src/items.gd")
const Skills := preload("res://src/skills.gd")
const BagScript := preload("res://src/bag.gd")
const TownScript := preload("res://src/town.gd")
const CivScript := preload("res://src/civs.gd")
const CombatScript := preload("res://src/combat.gd")
const Settings := preload("res://src/settings.gd")
const AmbienceScript := preload("res://src/ambience.gd")
const Sounds := preload("res://src/sounds.gd")

## Real seconds for one full in-game day.
const DAY_LENGTH := 480.0
## How many deer, boars, and wolves live on the island.
const CREATURE_COUNTS := [24, 18, 20]
const MAX_HARVEST_DISTANCE := 8.0
const MAX_ATTACK_DISTANCE := 7.5
const MAX_BUILD_DISTANCE := 11.0
const MAX_FEED_DISTANCE := 7.5
const CREATURE_SYNC_INTERVAL := 0.1
const CREATURES_PER_MESSAGE := 24
const TIME_SYNC_INTERVAL := 5.0
const NEEDS_SYNC_INTERVAL := 0.2
const AUTOSAVE_SECONDS := 60.0
const SAVE_VERSION := 2
const DEFAULT_SAVE := "user://world.sav"
## How long a dead player's bag lies there before it rots away.
const BAG_SECONDS := 300.0
## How much weight a chest holds, and a bank box.
const CHEST_LIMIT := 300.0
const BANK_LIMIT := 1000.0
## Market towns: a name, roughly where as a step from the starting point,
## and the region each must be in.
const TOWNS := [["Southport", Vector2(28.0, -6.0), 1], ["Redgate", Vector2(-40.0, -185.0), 3], ["Moorhold", Vector2(110.0, -245.0), 4]]
## The share of a sale the exchange keeps.
const EXCHANGE_FEE := 0.05
const MAX_OFFERS := 10
## Trees and rocks are not drawn beyond this distance.
const RESOURCE_VIEW_DISTANCE := 330.0
## How much colder the last two regions are than anywhere else.
const REGION_COLD := [0.0, 0.0, 0.0, 0.0, 0.15, 0.4]

## Set by the menu before the world enters the scene.
var local_name := "Player"
var host_address := ""

var time_of_day := 8.0
var day := 1
var spawn := Vector3.ZERO
var terrain
var player
var hud
var resources: Array = []
var creatures: Array = []
## Other players' avatars, by network id.
var remote_players := {}
## What each player has in their hand, by network id, for everyone to see.
var shown := {}
var player_names := {}
## Server only: seconds until each used-up resource comes back, by resource id.
var regrow := {}
## Everything players have built, by structure id.
var structures := {}
## Grid slots already built on, so pieces cannot be stacked in one place.
var occupied := {}
var next_structure_id := 1

var sun: DirectionalLight3D
var look_walk := false
## How thick the air is on a clear day.
const HAZE := 0.0012
const MIST := 0.0015
var moon: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var cloud_mat: ShaderMaterial
var rng := RandomNumberGenerator.new()
## Server only: picks where animals come back, separate from the shared `rng`.
var live_rng := RandomNumberGenerator.new()
var creature_timer := 0.0
var time_timer := 0.0
## Decided by the server; `rain_amount` eases towards it on every game.
var raining := false
var rain_amount := 0.0
var weather_timer := 0.0
var rain: GPUParticles3D
var ambience

## Set by the menu: throw away the saved world and start again.
var new_world := false
## Set by the menu: a server with nobody playing on it.
var dedicated := false
var is_host := false
## True for command-line test runs, which do not save unless told where.
var testing := false
## Server: let clients run the command-line self-tests against this world.
var allow_tests := false
## Command line: stand in this region for a screenshot.
var look_region := 0
## Where the world is saved; "" means it is not.
var save_path := ""
var save_timer := AUTOSAVE_SECONDS
var needs_timer := 0.0
## A private random id kept on this PC, so the server knows whose character
## is whose from one session to the next.
var my_key := ""
## Server: every character this world has known, by the player's key.
var characters := {}
## Server: the key each connected player joined with, by network id.
var peer_key := {}
## Server: lines in the water, by network id.
var fishers := {}
## Bags dropped by dead players, by bag id.
var bags := {}
var next_bag_id := 1
## The market towns, as nodes.
var towns: Array = []
## Server: offers waiting at the exchange, by offer id. Each is
## {id, key, kind ("sell" or "buy"), item, amount, price}.
var offers := {}
var next_offer_id := 1
## Server: what each item last changed hands for.
var last_price := {}
## Server: who has asked whom to trade, and trades under way, by network id.
var trade_asks := {}
## Server: where each player was last accepted to be, to catch games that
## claim to move faster than anyone can.
var moves := {}
## Set by a test that wants the first steps guide on screen.
var show_guide := false
## Civilizations. The server runs them; `civ_public` is what every game is
## told: names, colours, levels, land, and which player belongs to which.
var civ
var civ_public := {"civs": [], "rel": {}, "who": {}, "wars": {}}
## Server: who may hurt whom, and how much.
var combat
var trades := {}


func _ready() -> void:
	rng.seed = 42
	live_rng.randomize()
	var shot_path := ""
	var shot_delay := 2.0
	var test_harvest := false
	var test_survival := false
	var test_taming := false
	var test_fishing := false
	var test_cheat := false
	var test_skills := false
	var test_death := false
	var test_market := false
	var test_trade := false
	var test_civ := false
	var test_civs := false
	var test_war := false
	var test_bow := false
	var test_hold := false
	var test_skin := false
	var test_items := false
	var test_seen := false
	var third_view := false
	var test_speed := false
	var test_settings := false
	var save_arg := ""
	var profile := ""
	var time_arg := -1.0
	var rain_arg := false
	weather_timer = live_rng.randf_range(150.0, 360.0)
	var look_at := -1
	var show_menu := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			shot_path = arg.trim_prefix("--screenshot=")
		elif arg.begins_with("--delay="):
			shot_delay = float(arg.trim_prefix("--delay="))
		elif arg.begins_with("--time="):
			time_arg = float(arg.trim_prefix("--time="))
			time_of_day = time_arg
		elif arg.begins_with("--save="):
			save_arg = arg.trim_prefix("--save=")
		elif arg.begins_with("--profile="):
			profile = arg.trim_prefix("--profile=")
		elif arg == "--new-world":
			new_world = true
		elif arg == "--test-cheat":
			test_cheat = true
		elif arg == "--test-skills":
			test_skills = true
		elif arg == "--test-death":
			test_death = true
		elif arg == "--test-market":
			test_market = true
		elif arg == "--test-trade":
			test_trade = true
		elif arg == "--test-civ":
			test_civ = true
		elif arg == "--test-civs":
			test_civs = true
		elif arg == "--test-war":
			test_war = true
		elif arg == "--test-bow":
			test_bow = true
		elif arg == "--test-hold":
			test_hold = true
		elif arg == "--test-seen":
			test_seen = true
		elif arg == "--test-skin":
			test_skin = true
		elif arg == "--test-items":
			test_items = true
		elif arg == "--third":
			third_view = true
		elif arg == "--test-speed":
			test_speed = true
		elif arg == "--test-settings":
			test_settings = true
		elif arg.begins_with("--region="):
			look_region = int(arg.trim_prefix("--region="))
		elif arg == "--allow-test-requests":
			allow_tests = true
		elif arg == "--test-harvest":
			test_harvest = true
		elif arg == "--test-survival":
			test_survival = true
		elif arg.begins_with("--look="):
			look_at = ["deer", "boar", "wolf"].find(arg.trim_prefix("--look="))
		elif arg == "--walking":
			look_walk = true
		elif arg == "--test-taming":
			test_taming = true
		elif arg == "--test-fishing":
			test_fishing = true
		elif arg == "--rain":
			rain_arg = true
			raining = true
			rain_amount = 1.0
			weather_timer = 100000.0
		elif arg == "--menu":
			show_menu = true

	_build_sky()

	terrain = TerrainScript.new()
	add_child(terrain)
	terrain.build()

	# Everything placed with `rng` must happen in the same order in every game.
	_build_towns()
	civ = CivScript.new()
	civ.world = self
	combat = CombatScript.new()
	combat.world = self
	# New players arrive inside the first town, where nothing can hurt them.
	spawn = towns[0].position + Vector3(0.0, 0.5, 9.0)
	_scatter(ResourceScript.Kind.TREE, 900, 1.0, 11.0)
	_scatter(ResourceScript.Kind.ROCK, 300, 0.6, 18.0)
	_scatter(ResourceScript.Kind.BUSH, 260, 0.9, 7.0)

	player = PlayerScript.new()
	player.world = self
	player.terrain = terrain
	player.spawn_point = _spawn_for(multiplayer.get_unique_id())
	# A test never takes the mouse: it would catch whatever is being clicked.
	player.capture_mouse = shot_path == "" and not Settings.frozen
	player.third = third_view
	add_child(player)
	player.global_position = player.spawn_point

	for kind in CREATURE_COUNTS.size():
		for i in CREATURE_COUNTS[kind]:
			var creature = CreatureScript.new()
			creature.world = self
			creature.terrain = terrain
			creature.kind = kind
			creature.index = creatures.size()
			creature.puppet = not multiplayer.is_server()
			# Where it starts decides how tough it is, in every game alike.
			var home: Vector3 = creature_point(kind, false)
			if kind == CreatureScript.Kind.WOLF and i % 3 != 0:
				# Wolves keep to packs of three.
				var leader: Vector3 = creatures[creatures.size() - (i % 3)].global_position
				var beside := Vector3(leader.x + rng.randf_range(-7.0, 7.0), 0.0, leader.z + rng.randf_range(-7.0, 7.0))
				beside.y = terrain.height_at(beside.x, beside.z)
				if beside.y > 1.0:
					home = beside
			creature.tier = terrain.region_at(home.x, home.z)
			add_child(creature)
			creature.global_position = home
			creature.target_pos = creature.global_position
			creatures.append(creature)

	hud = HudScript.new()
	hud.player = player
	player.hud = hud
	add_child(hud)
	_build_rain()
	_update_sky()
	ambience = AmbienceScript.new()
	ambience.world = self
	add_child(ambience)

	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	testing = shot_path != "" or test_harvest or test_survival or test_taming or test_fishing or test_cheat or test_skills or test_death or test_market or test_trade or test_civ or test_civs or test_war or test_bow or test_hold or test_skin or test_items or test_seen or test_settings
	allow_tests = allow_tests or testing
	is_host = multiplayer.is_server()
	my_key = _load_key(profile)
	if is_host:
		if save_arg != "":
			save_path = save_arg
		elif not testing:
			save_path = DEFAULT_SAVE
		if new_world and save_path != "" and FileAccess.file_exists(save_path):
			DirAccess.remove_absolute(save_path)
		_load_world()
		if time_arg >= 0.0:
			time_of_day = time_arg
		if rain_arg:
			raining = true
			rain_amount = 1.0
			weather_timer = 100000.0
		if dedicated:
			# Nobody plays on this game; keep its player out of the world.
			player.set_physics_process(false)
			player.global_position = Vector3(0.0, 500.0, 0.0)
			print("Server ready on %s. The world is saved every minute and when a player leaves." % host_address)
		else:
			var mine: Dictionary = _enter(1, local_name, my_key)
			if mine["has_pos"]:
				player.global_position = mine["pos"]
			player.set_inventory(mine["inventory"], {}, mine["wear"])
			player.skills = mine["skills"]
		civ.push()
	else:
		srv_join.rpc_id(1, local_name, my_key)

	if test_settings:
		_test_settings(shot_path)
	elif test_speed:
		_test_speed()
	elif test_bow:
		_test_bow()
	elif test_hold:
		_test_hold(shot_path)
	elif test_skin:
		_test_skin(shot_path)
	elif test_items:
		_test_items(shot_path)
	elif test_war:
		_test_war(shot_path)
	elif test_seen:
		_test_seen(shot_path)
	elif test_civ:
		_test_civ(shot_path)
	elif test_civs:
		_test_civs(shot_path)
	elif test_market:
		_test_market(shot_path)
	elif test_trade:
		_test_trade(shot_path)
	elif testing:
		_run_debug(shot_path, shot_delay, test_harvest, test_survival, look_at, show_menu, test_taming, test_fishing, test_cheat, test_skills, test_death)


func _process(delta: float) -> void:
	time_of_day += delta * 24.0 / DAY_LENGTH
	if time_of_day >= 24.0:
		time_of_day -= 24.0
		day += 1
	rain_amount = move_toward(rain_amount, 1.0 if raining else 0.0, delta / 12.0)
	rain.emitting = rain_amount > 0.03
	rain.amount_ratio = rain_amount
	rain.global_position = player.global_position + Vector3(0.0, 11.0, 0.0)
	_update_sky()
	var land: Dictionary = claim_at(player.global_position)
	var place: String = terrain.REGION_NAME[maxi(player.region, 1)]
	if player.town != "":
		place = player.town + " (safe)"
	elif not land.is_empty():
		place = "Land of %s" % land["name"]
	var where: String = "%s   facing %s" % [place, player.heading()]
	hud.set_clock(day, time_of_day, (where + "\n" + status_line()).strip_edges())

	if is_host:
		_server_tick(delta)


func _physics_process(delta: float) -> void:
	if is_host:
		_tick_characters(delta)
		_tick_fishing(delta)


func _notification(what: int) -> void:
	# Closing the window, or Ctrl+C on a server.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_world()


func _exit_tree() -> void:
	save_world()


# --- Shared state and requests ----------------------------------------------

func status_line() -> String:
	var count: int = remote_players.size() + 1
	if host_address != "":
		return "Hosting on %s   Players: %d" % [host_address, count]
	if count > 1:
		return "Players: %d" % count
	return ""


func is_night() -> bool:
	return time_of_day < 5.5 or time_of_day > 19.5


## The closest player to a point, as {id, pos, speed}. The id is 0 if there
## is nobody in the world.
func nearest_player(from: Vector3) -> Dictionary:
	var best := {"id": 0, "pos": from, "speed": 0.0}
	var best_dist: float = INF
	if not dedicated:
		best = {"id": multiplayer.get_unique_id(), "pos": player.global_position, "speed": Vector2(player.velocity.x, player.velocity.z).length()}
		best_dist = from.distance_to(player.global_position)
	for id in remote_players:
		var avatar = remote_players[id]
		if avatar.has_target and from.distance_to(avatar.global_position) < best_dist:
			best_dist = from.distance_to(avatar.global_position)
			best = {"id": id, "pos": avatar.global_position, "speed": avatar.speed}
	return best


## Where a player is, or null if they are not in the game.
func player_position(id: int) -> Variant:
	if _is_local(id):
		return player.global_position
	if remote_players.has(id) and remote_players[id].has_target:
		return remote_players[id].global_position
	return null


## True if this network id is the player sitting at this game.
func _is_local(id: int) -> bool:
	return id == multiplayer.get_unique_id() and not dedicated


## The closest wild boar or wolf within `radius`, for tame animals to fight.
func nearest_threat(from: Vector3, radius: float) -> Variant:
	var best = null
	var best_dist: float = radius
	for c in creatures:
		if c.kind == CreatureScript.Kind.DEER or c.is_tame() or not c.is_alive():
			continue
		var d: float = c.global_position.distance_to(from)
		if d < best_dist:
			best_dist = d
			best = c
	return best


## Server: a tame animal has killed something; its owner gets the spoils.
func pet_kill(owner_id: int, victim) -> void:
	if _char(owner_id) == null:
		return
	# The owner gets the meat; the hide is on the body for whoever skins it.
	var drops: Dictionary = victim.drops()
	drops.erase("Hide")
	_grant_all(owner_id, drops)


## True if a campfire is burning within `radius` of the point.
func near_fire(point: Vector3, radius: float) -> bool:
	return near_structure("campfire", point, radius)


func near_structure(kind: String, point: Vector3, radius: float) -> bool:
	for node in structures.values():
		if node.kind == kind and node.position.distance_to(point) < radius:
			return true
	return false


## The name of the market town a point is in, or "". `extra` widens the ring.
func town_at(point: Vector3, extra: float = 0.0) -> String:
	for town in towns:
		if Vector2(point.x - town.position.x, point.z - town.position.z).length() < TownScript.RADIUS + extra:
			return town.town_name
	return ""


## True if the point is beside the exchange stall or the bank of some town.
func _at_service(point: Vector3, kind: String) -> bool:
	for town in towns:
		var service: Node3D = town.exchange if kind == "exchange" else town.bank
		if service.global_position.distance_to(point) < 8.0:
			return true
	return false


## The civilization whose land a point is on, as its public entry, or {}.
## Land whose upkeep is unpaid protects nobody.
func claim_at(point: Vector3) -> Dictionary:
	for entry in civ_public["civs"]:
		if entry["lapsed"]:
			continue
		for claim in entry["claims"]:
			if Vector2(point.x - claim[1], point.z - claim[2]).length() < claim[3]:
				return entry
	return {}


func civ_entry(id: int) -> Dictionary:
	for entry in civ_public["civs"]:
		if entry["id"] == id:
			return entry
	return {}


## The civilization this game's player belongs to, or 0.
func my_civ() -> int:
	return civ_public["who"].get(multiplayer.get_unique_id(), 0)


## How two civilizations stand with each other, in words.
func relation_text(a: int, b: int) -> String:
	var k: String = CivScript.pair(a, b)
	match civ_public["rel"].get(k, ""):
		"ally":
			return "allied"
		"war":
			var hours: float = civ_public["wars"].get(k, 0.0) - (day * 24.0 + time_of_day)
			return "AT WAR" if hours <= 0.0 else "war begins in %d h" % ceili(hours)
	return "neutral"


## Why something cannot be built at a place by a member of civilization
## `mine` (0 for none), or "". Used for the placement preview and by the
## server.
func site_problem(kind: String, pos: Vector3, mine: int) -> String:
	if town_at(pos, 3.0) != "":
		return "Nothing can be built in a town"
	var land: Dictionary = claim_at(pos)
	if not land.is_empty() and land["id"] != mine:
		return "This land belongs to %s" % land["name"]
	if kind != "townhall" and kind != "outpost":
		return ""
	var hall: bool = kind == "townhall"
	var reach: float = CivScript.MAX_HALL_RADIUS if hall else CivScript.OUTPOST_RADIUS
	if hall and mine != 0:
		return "You already belong to a civilization"
	if not hall and mine == 0:
		return "Found a civilization with a town hall first"
	if town_at(pos, reach + 10.0) != "":
		return "Too close to a market town"
	var beside := false
	var outposts := 0
	var level := 1
	for entry in civ_public["civs"]:
		for claim in entry["claims"]:
			var d: float = Vector2(pos.x - claim[1], pos.z - claim[2]).length()
			if entry["id"] == mine:
				level = entry["level"]
				beside = beside or d < claim[3] + reach + 8.0
				if not claim[4]:
					outposts += 1
			elif d < (CivScript.MAX_HALL_RADIUS if claim[4] else claim[3]) + reach + 10.0:
				return "Too close to the land of %s" % entry["name"]
	if not hall and not beside:
		return "An outpost must stand beside your own land"
	if not hall and outposts >= level:
		return "Your civilization needs a higher level for another outpost"
	return ""


## Server: send a player what they may know about their own civilization.
func send_civ(peer: int, state: Dictionary, open: bool) -> void:
	if _is_local(peer):
		hud.civ.show_state(state, open)
	else:
		cl_civ.rpc_id(peer, state, open)


## A player's name as shown over their head, with their civilization.
func _display_name(id: int) -> String:
	var entry: Dictionary = civ_entry(civ_public["who"].get(id, 0))
	var known: String = player_names.get(id, "Player")
	return known if entry.is_empty() else "%s\n%s" % [known, entry["name"]]


@rpc("authority", "call_local", "reliable")
func cl_civs(public: Dictionary) -> void:
	civ_public = public
	for node in structures.values():
		node.set_banner(Color(0.6, 0.6, 0.6), "")
	for entry in public["civs"]:
		for claim in entry["claims"]:
			if structures.has(claim[0]):
				structures[claim[0]].set_banner(CivScript.COLORS[entry["color"]], entry["name"] if claim[4] else "")
	for id in remote_players:
		remote_players[id].set_player_name(_display_name(id))
	hud.civ.refresh()


@rpc("authority", "call_remote", "reliable")
func cl_civ(state: Dictionary, open: bool) -> void:
	hud.civ.show_state(state, open)


## Put each town on the nearest fairly level ground to where it is meant to
## be. Nothing random is used, so every game agrees.
func _build_towns() -> void:
	var start: Vector2 = terrain.start_point()
	for entry in TOWNS:
		var want: Vector2 = start + entry[1]
		var best: Vector2 = want
		var best_rough: float = INF
		for ring in 12:
			for step in 12:
				var a: float = step * TAU / 12.0
				var at: Vector2 = want + Vector2(cos(a), sin(a)) * ring * 5.0
				var low: float = INF
				var high: float = -INF
				for n in 9:
					var b: float = n * TAU / 8.0
					var reach: float = 0.0 if n == 8 else TownScript.RADIUS * 0.7
					var h: float = terrain.height_at(at.x + cos(b) * reach, at.y + sin(b) * reach)
					low = minf(low, h)
					high = maxf(high, h)
				# Dry, not too high, and as flat as can be found nearby.
				var rough: float = high - low + ring * 0.5 + (100.0 if low < 1.2 or high > 12.0 else 0.0)
				if terrain.region_at(at.x, at.y) != entry[2]:
					rough += 100.0
				if rough < best_rough:
					best_rough = rough
					best = at
		var town = TownScript.new()
		add_child(town)
		town.position = Vector3(best.x, terrain.height_at(best.x, best.y), best.y)
		town.setup(entry[0], terrain)
		towns.append(town)


## Why something owned cannot be mended right now, or "" if it can.
func repair_problem(recipe: Dictionary, inventory: Dictionary, wear: Dictionary, at: Vector3) -> String:
	var item: String = recipe["item"]
	var most: int = Items.max_uses(item)
	if most == 0 or not Items.has(inventory, item) or int(wear.get(item, most)) >= most:
		return "Not worn"
	if recipe["station"] != "" and not near_structure(recipe["station"], at, 6.0):
		return "Needs a %s close by" % StructureScript.PIECES[recipe["station"]]["name"].to_lower()
	if not Items.can_afford(inventory, Items.repair_cost(recipe)):
		return "Not enough materials"
	return ""


## Server: a wolf has started hunting; put the wolves around it on edge so
## they join in.
func rouse_pack(wolf) -> void:
	for other in creatures:
		if other != wolf and other.kind == CreatureScript.Kind.WOLF and other.is_alive() and not other.is_tame():
			if other.global_position.distance_to(wolf.global_position) < 30.0:
				other.alert = 8.0


## Why this recipe cannot be made right now, or "" if it can. Used by the
## menu to grey things out and by the server to decide.
func craft_problem(recipe: Dictionary, inventory: Dictionary, skills: Dictionary, at: Vector3) -> String:
	if recipe["once"] and Items.has(inventory, recipe["item"]):
		return "Owned"
	# Anyone can smelt; it is making tools from the bars that takes skill.
	var need: int = Skills.CRAFT_LEVEL[recipe["tier"]] if recipe["once"] else 1
	if Skills.level_of(skills, "Crafting") < need:
		return "Needs Crafting level %d" % need
	if recipe["station"] != "" and not near_structure(recipe["station"], at, 6.0):
		return "Needs a %s close by" % StructureScript.PIECES[recipe["station"]]["name"].to_lower()
	if not Items.can_afford(inventory, recipe["cost"]):
		return "Not enough materials"
	return ""


func send_player_state(pos: Vector3, yaw: float) -> void:
	if not multiplayer.get_peers().is_empty():
		sync_player.rpc(pos, yaw)


func request_harvest(id: int) -> void:
	if is_host:
		_harvest(1, id)
	else:
		srv_harvest.rpc_id(1, id)


func request_attack(index: int) -> void:
	if is_host:
		_attack(1, index)
	else:
		srv_attack.rpc_id(1, index)


func request_place(kind: String, pos: Vector3, yaw: float) -> void:
	if multiplayer.is_server():
		_place(1, kind, pos, yaw)
	else:
		srv_place.rpc_id(1, kind, pos, yaw)


func request_feed(index: int) -> void:
	if is_host:
		_feed(1, index)
	else:
		srv_feed.rpc_id(1, index)


## Ask the server to do something for this player: "craft", "cook", "eat",
## "drink", "bandage", "bed", "cast", and so on. See `_do`.
func request(action: String, arg: Variant = null) -> void:
	if is_host:
		_do(1, action, arg)
	else:
		srv_do.rpc_id(1, action, arg)


func request_command(index: int) -> void:
	if multiplayer.is_server():
		_command(1, index)
	else:
		srv_command.rpc_id(1, index)


func request_remove(id: int) -> void:
	if multiplayer.is_server():
		_remove(1, id)
	else:
		srv_remove.rpc_id(1, id)


## Server: an animal at `from` has bitten someone.
func damage_player(id: int, amount: float, source: String, from: Variant = null) -> void:
	combat.hurt(id, amount, "A %s attacks you" % source.to_lower(), from)


## Where a new animal of this kind should appear. Predators start well away
## from where players begin. Animals coming back do so out of sight and in
## their own region (`region` 0 means anywhere).
func creature_point(kind: int, avoid_players: bool, region: int = 0) -> Vector3:
	var r: RandomNumberGenerator = live_rng if avoid_players else rng
	var point := Vector3.ZERO
	for attempt in 60:
		match kind:
			CreatureScript.Kind.DEER:
				point = _random_land_point(1.0, 9.0, 12.0, r)
			CreatureScript.Kind.BOAR:
				point = _random_land_point(1.0, 9.0, 38.0, r)
			_:
				point = _random_land_point(2.0, 16.0, 55.0, r)
		if not avoid_players:
			break
		var who: Vector3 = nearest_player(point)["pos"]
		if who.distance_to(point) > 35.0 and (region == 0 or terrain.region_at(point.x, point.z) == region):
			break
	return point


# --- Building ---------------------------------------------------------------

## Where a piece would go if the player aimed at `point`, and whether it fits.
## House pieces snap to the grid and to the height of the house they join.
func snap_piece(kind: String, point: Vector3, forward: Vector3, has_hit: bool, normal: Vector3, player_yaw: float, turns: int) -> Dictionary:
	var pos := point
	var yaw := 0.0
	var ok := true
	if not StructureScript.PIECES[kind]["grid"]:
		yaw = player_yaw + turns * PI * 0.5
		ok = has_hit and normal.y > 0.7
		if not has_hit:
			pos.y = terrain.height_at(pos.x, pos.z)
	else:
		var g: float = StructureScript.GRID
		var flat := Vector3(forward.x, 0.0, forward.z).normalized()
		var walling: bool = kind == "wall" or kind == "doorway"
		# Nudge off the surface so a point on a boundary picks a clear side.
		var q := point
		if has_hit:
			q += flat * (-0.1 if walling else 0.3)
		var cx: float = roundf(q.x / g) * g
		var cz: float = roundf(q.z / g) * g
		pos = Vector3(cx, 0.0, cz)
		if walling:
			# Walls stand on whichever edge of the square is nearest the aim.
			var dx: float = q.x - cx
			var dz: float = q.z - cz
			if absf(dx) > absf(dz):
				pos.x += g * 0.5 * (1.0 if dx >= 0.0 else -1.0)
				yaw = PI * 0.5
			else:
				pos.z += g * 0.5 * (1.0 if dz >= 0.0 else -1.0)
		elif kind == "roof":
			yaw = (turns % 2) * PI * 0.5
		pos.y = build_level(pos)
		ok = terrain.height_at(pos.x, pos.z) > terrain.water_level + 0.2 and not occupied.has(_slot_key(kind, pos))
	var why: String = site_problem(kind, pos, my_civ())
	if pos.distance_to(player.global_position) > MAX_BUILD_DISTANCE or why != "":
		ok = false
	return {"pos": pos, "yaw": yaw, "ok": ok, "why": why}


## Floor height for a new house piece: level with the nearest piece already
## standing, or just above the ground for the first one.
func build_level(pos: Vector3) -> float:
	var best: float = 6.5
	var level: float = ceilf((terrain.height_at(pos.x, pos.z) + 0.1) / 0.25) * 0.25
	for node in structures.values():
		if not StructureScript.PIECES[node.kind]["grid"]:
			continue
		var d: float = Vector2(node.position.x - pos.x, node.position.z - pos.z).length()
		if d < best:
			best = d
			level = node.position.y
	return level


func _slot_key(kind: String, pos: Vector3) -> String:
	var group: String = "w" if kind == "doorway" else kind.substr(0, 1)
	return "%s:%d:%d:%d" % [group, roundi(pos.x * 2.0), roundi(pos.y * 4.0), roundi(pos.z * 2.0)]


func _add_structure(id: int, kind: String, pos: Vector3, yaw: float, owner_id: int) -> void:
	var node = StructureScript.new()
	node.id = id
	node.owner_id = owner_id
	node.setup(kind)
	add_child(node)
	node.position = pos
	node.rotation.y = yaw
	structures[id] = node
	if StructureScript.PIECES[kind]["grid"]:
		occupied[_slot_key(kind, pos)] = id


# --- Messages between games -------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func srv_join(player_name: String, key: String) -> void:
	if not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var clean: String = player_name.strip_edges().substr(0, 20)
	if clean == "":
		clean = "Player"
	var c: Dictionary = _enter(id, clean, key)

	var stocks := {}
	for node in resources:
		if node.stock != node.max_stock():
			stocks[node.id] = node.stock
	var built: Array = []
	for node in structures.values():
		built.append([node.id, node.kind, node.position, node.rotation.y, node.owner_id, node.health])
	var tamed: Array = []
	for animal in creatures:
		if animal.is_tame():
			tamed.append([animal.index, animal.owner_id, animal.staying, _owner_name(animal.owner_key)])
	var dropped: Array = []
	for bag in bags.values():
		dropped.append([bag.id, bag.position, bag.label])
	var you := {"inventory": c["inventory"], "wear": c["wear"], "bags": dropped, "skills": c["skills"], "has_pos": c["has_pos"], "pos": c["pos"], "needs": [c["health"], c["hunger"], c["thirst"], c["warmth"]]}
	cl_world_state.rpc_id(id, {"day": day, "time": time_of_day, "names": player_names, "shown": shown, "stocks": stocks, "built": built, "tamed": tamed, "rain": raining, "you": you, "civs": civ.public()})
	cl_player_joined.rpc(id, clean)
	civ.push()
	print("%s joined" % clean)


@rpc("authority", "call_remote", "reliable")
func cl_world_state(state: Dictionary) -> void:
	day = state["day"]
	time_of_day = state["time"]
	raining = state["rain"]
	rain_amount = 1.0 if raining else 0.0
	shown = state["shown"]
	var names: Dictionary = state["names"]
	for id in names:
		player_names[id] = names[id]
		if id != multiplayer.get_unique_id():
			_ensure_remote(id)
	var stocks: Dictionary = state["stocks"]
	for id in stocks:
		resources[id].set_stock(stocks[id], false)
	for entry in state["built"]:
		_add_structure(entry[0], entry[1], entry[2], entry[3], entry[4])
		structures[entry[0]].health = entry[5]
	for entry in state["tamed"]:
		cl_creature_owner(entry[0], entry[1], entry[2], entry[3])
	cl_civs(state["civs"])
	var you: Dictionary = state["you"]
	if you["has_pos"]:
		player.global_position = you["pos"]
	player.set_inventory(you["inventory"], {}, you["wear"])
	player.skills = you["skills"]
	for entry in you["bags"]:
		cl_bag_add(entry[0], entry[1], entry[2])
	var needs: Array = you["needs"]
	player.set_needs(needs[0], needs[1], needs[2], needs[3], false)


@rpc("authority", "call_local", "reliable")
func cl_player_joined(id: int, player_name: String) -> void:
	player_names[id] = player_name
	if id != multiplayer.get_unique_id():
		_ensure_remote(id)
		player.show_message("%s joined" % player_name)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func sync_player(pos: Vector3, yaw: float) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if is_host and not allow_tests and peer_key.has(id) and not _believable(id, pos):
		return
	_ensure_remote(id).set_target(pos, yaw)


## Server: could this player have got from where they last were to `pos`?
## If not, they stay where they were until enough time has gone by, and
## their game is told so.
func _believable(id: int, pos: Vector3) -> bool:
	var now: int = Time.get_ticks_msec()
	if not moves.has(id):
		moves[id] = {"pos": pos, "time": now, "strikes": 0}
		return true
	var m: Dictionary = moves[id]
	var dt: float = clampf((now - m["time"]) / 1000.0, 0.02, 30.0)
	var top: float = PlayerScript.SPRINT_SPEED
	if Items.weight(_char(id)["inventory"]) > Items.carry_limit(_char(id)["inventory"]):
		top = PlayerScript.WALK_SPEED * 0.45
	var flat: float = Vector2(pos.x - m["pos"].x, pos.z - m["pos"].z).length()
	if flat > top * 1.4 * dt + 1.5 or pos.y - m["pos"].y > 9.0 * dt + 1.5:
		m["strikes"] += 1
		if m["strikes"] % 4 == 3:
			cl_correct.rpc_id(id, m["pos"])
		return false
	moves[id] = {"pos": pos, "time": now, "strikes": 0}
	return true


@rpc("authority", "call_remote", "reliable")
func cl_correct(at: Vector3) -> void:
	player.corrected(at)


@rpc("any_peer", "call_remote", "reliable")
func srv_harvest(id: int) -> void:
	if multiplayer.is_server():
		_harvest(multiplayer.get_remote_sender_id(), id)


@rpc("any_peer", "call_remote", "reliable")
func srv_attack(index: int) -> void:
	if multiplayer.is_server():
		_attack(multiplayer.get_remote_sender_id(), index)


@rpc("any_peer", "call_remote", "reliable")
func srv_place(kind: String, pos: Vector3, yaw: float) -> void:
	if multiplayer.is_server():
		_place(multiplayer.get_remote_sender_id(), kind, pos, yaw)


@rpc("any_peer", "call_remote", "reliable")
func srv_remove(id: int) -> void:
	if multiplayer.is_server():
		_remove(multiplayer.get_remote_sender_id(), id)


@rpc("any_peer", "call_remote", "reliable")
func srv_feed(index: int) -> void:
	if multiplayer.is_server():
		_feed(multiplayer.get_remote_sender_id(), index)


@rpc("any_peer", "call_remote", "reliable")
func srv_do(action: String, arg: Variant) -> void:
	if multiplayer.is_server():
		_do(multiplayer.get_remote_sender_id(), action, arg)


@rpc("any_peer", "call_remote", "reliable")
func srv_command(index: int) -> void:
	if multiplayer.is_server():
		_command(multiplayer.get_remote_sender_id(), index)


@rpc("authority", "call_local", "reliable")
func cl_creature_owner(index: int, owner_id: int, staying: bool, owner_name: String) -> void:
	creatures[index].set_owner_state(owner_id, staying, owner_name)


@rpc("authority", "call_remote", "reliable")
func cl_notice(text: String) -> void:
	player.show_message(text)


## What a player has in their hand has changed.
@rpc("authority", "call_local", "reliable")
func cl_shown(id: int, item: String) -> void:
	shown[id] = item
	if remote_players.has(id):
		remote_players[id].hold(item)


## A player has struck at something.
@rpc("authority", "call_local", "reliable")
func cl_swing(id: int) -> void:
	if remote_players.has(id):
		remote_players[id].swing()


@rpc("authority", "call_local", "reliable")
func cl_resource_update(id: int, stock: int) -> void:
	resources[id].set_stock(stock, true)


@rpc("authority", "call_local", "reliable")
func cl_structure_add(id: int, kind: String, pos: Vector3, yaw: float, owner_id: int) -> void:
	_add_structure(id, kind, pos, yaw, owner_id)
	Sounds.play_at(self, pos + Vector3(0.0, 1.0, 0.0), "place", -4.0)


@rpc("authority", "call_local", "reliable")
func cl_structure_remove(id: int) -> void:
	if structures.has(id):
		var node = structures[id]
		occupied.erase(_slot_key(node.kind, node.position))
		structures.erase(id)
		Sounds.play_at(self, node.position + Vector3(0.0, 1.0, 0.0), "place", -5.0, 1.35)
		node.queue_free()


@rpc("authority", "call_remote", "reliable")
func cl_inventory(items: Dictionary, gained: Dictionary, wear: Dictionary) -> void:
	player.set_inventory(items, gained, wear)


@rpc("authority", "call_local", "reliable")
func cl_bag_add(id: int, at: Vector3, label: String) -> void:
	var bag = BagScript.new()
	bag.setup(id, label)
	add_child(bag)
	bag.position = at
	bags[id] = bag


@rpc("authority", "call_local", "reliable")
func cl_bag_remove(id: int) -> void:
	if bags.has(id):
		bags[id].queue_free()
		bags.erase(id)


@rpc("authority", "call_remote", "reliable")
func cl_chest(id: int, items: Dictionary, title: String) -> void:
	hud.show_chest(id, items, title)


@rpc("authority", "call_remote", "reliable")
func cl_exchange(state: Dictionary) -> void:
	hud.market.show_exchange(state)


@rpc("authority", "call_remote", "reliable")
func cl_trade(state: Dictionary) -> void:
	hud.market.show_trade(state)


@rpc("authority", "call_remote", "reliable")
func cl_trade_end(text: String) -> void:
	hud.market.end_trade()
	player.show_message(text)


@rpc("authority", "call_remote", "unreliable_ordered")
func cl_needs(health: float, hunger: float, thirst: float, warmth: float, sheltered: bool, stamina: float) -> void:
	player.set_needs(health, hunger, thirst, warmth, sheltered, stamina)


@rpc("authority", "call_remote", "reliable")
func cl_respawn(at: Vector3, reason: String) -> void:
	player.respawned(at, reason)


@rpc("authority", "call_remote", "reliable")
func cl_fish_bite(keys: String, seconds: float) -> void:
	player.fish_bite(keys, seconds)


@rpc("authority", "call_remote", "reliable")
func cl_xp(skill: String, total: int, gained: int) -> void:
	player.xp_gained(skill, total, gained)


@rpc("authority", "call_remote", "reliable")
func cl_fish_end(text: String) -> void:
	player.stop_fishing(text, false)


@rpc("authority", "call_remote", "reliable")
func cl_hurt(text: String, blocked: bool) -> void:
	player.hurt(text, blocked)


## An arrow has flown: show it for a moment.
@rpc("authority", "call_local", "reliable")
func cl_arrow(from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) < 0.5:
		return
	var shaft := MeshInstance3D.new()
	shaft.mesh = Mat.box(Vector3(0.03, 0.03, 1.0))
	shaft.material_override = Mat.make(Color(0.85, 0.8, 0.65), 0.8)
	add_child(shaft)
	shaft.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT)
	Sounds.play_at(self, from, "swing", -6.0, 1.5)
	Sounds.play_at(self, to, "hit", -8.0, 1.3)
	var t := create_tween()
	t.tween_property(shaft, "global_position", to, clampf(from.distance_to(to) / 90.0, 0.05, 0.5))
	t.tween_interval(0.6)
	t.tween_callback(shaft.queue_free)


@rpc("authority", "call_local", "reliable")
func cl_structure_hit(id: int, health: float) -> void:
	if structures.has(id):
		var louder: bool = health < structures[id].health
		structures[id].health = health
		if louder:
			Sounds.play_at(self, structures[id].position + Vector3(0.0, 1.0, 0.0), "hit", -2.0, 0.7)


@rpc("authority", "call_remote", "unreliable_ordered")
func cl_creatures(first: int, data: PackedFloat32Array) -> void:
	for n in data.size() / 6:
		var i: int = first + n
		if i >= creatures.size():
			break
		var o: int = n * 6
		creatures[i].set_target(Vector3(data[o], data[o + 1], data[o + 2]), data[o + 3], int(data[o + 4]), data[o + 5])


@rpc("authority", "call_remote", "reliable")
func cl_time(new_day: int, new_time: float, new_raining: bool) -> void:
	day = new_day
	time_of_day = new_time
	raining = new_raining


# --- Server decisions -------------------------------------------------------

## Check a gather request and, if it is fair, apply it for everyone.
func _harvest(peer: int, id: int) -> void:
	var c = _char(peer)
	if c == null or id < 0 or id >= resources.size():
		return
	var node = resources[id]
	if node.stock <= 0:
		return
	if not _peer_within(peer, node.global_position, MAX_HARVEST_DISTANCE):
		return

	# Better trees and ore need the skill, and a tool one tier below or better.
	var skill: String = ResourceScript.SKILL[node.kind]
	var lvl: int = Skills.level_of(c["skills"], skill)
	var tool_kind: String = ResourceScript.TOOL[node.kind]
	var tool_tier: int = Items.tool_tier(c["inventory"], tool_kind)
	if lvl < Skills.TIER_LEVEL[node.tier]:
		_notice(peer, "You need %s level %d for this" % [skill, Skills.TIER_LEVEL[node.tier]])
		return
	if node.tier > 1 and tool_tier < node.tier - 1:
		_notice(peer, "You need a %s %s or better" % [Skills.TIER_NAME[node.tier - 1], "axe" if tool_kind == "axe" else "pickaxe"])
		return

	var left: int = node.stock - 1
	if left <= 0:
		regrow[id] = node.regrow_seconds()
	cl_resource_update.rpc(id, left)
	var amount: int = ResourceScript.AMOUNT[node.kind]
	# A tool as good as the tree or rock doubles what comes off it.
	if tool_kind != "" and tool_tier >= node.tier:
		amount *= 2
	_wear(peer, Items.best_tool(c["inventory"], tool_kind))
	var gained := {node.item(): amount}
	if node.kind == ResourceScript.Kind.BUSH:
		gained["Berries"] += lvl / 20
		gained["Fiber"] = 2
	_grant_all(peer, gained)
	_xp(peer, skill, ResourceScript.BASE_XP[node.kind] * Skills.TIER_XP[node.tier])


## Check a hit on an animal and hand over meat and hide if it dies.
func _attack(peer: int, index: int) -> void:
	var c = _char(peer)
	if c == null or index < 0 or index >= creatures.size():
		return
	var creature = creatures[index]
	if not creature.is_alive() or creature.is_tame() or not _peer_within(peer, creature.global_position, MAX_ATTACK_DISTANCE):
		return
	if not combat.ready(peer, c, CombatScript.SWING_STAMINA, CombatScript.SWING_SECONDS):
		return
	var struck_with: Dictionary = Items.striking_info(c["inventory"], c.get("held", ""))
	_wear(peer, Items.striking(c["inventory"], c.get("held", "")))
	_push_inventory(peer)
	_hit_creature(peer, c, creature, struck_with["damage"] * (1.0 + Skills.level_of(c["skills"], "Combat") / 100.0))


## Server: a blow or an arrow has landed on an animal.
func _hit_creature(peer: int, c: Dictionary, creature, damage: float) -> void:
	_xp(peer, "Combat", minf(damage, creature.health) * 0.5)
	if creature.take_damage(damage):
		# A practised hunter wastes less of the animal.
		var hunting: int = Skills.level_of(c["skills"], "Hunting")
		var bonus: int = 2 if hunting >= 50 else (1 if hunting >= 20 else 0)
		# The meat is taken at once; the hide stays on the body until skinned.
		var drops: Dictionary = creature.drops()
		drops.erase("Hide")
		for item in drops:
			drops[item] += bonus
		_grant_all(peer, drops)
		_xp(peer, "Hunting", [25.0, 40.0, 50.0][creature.kind] * (1.0 + 1.5 * (creature.tier - 1)))


## Check an offer of food. Enough meals and the animal belongs to the player.
func _feed(peer: int, index: int) -> void:
	var c = _char(peer)
	if c == null or index < 0 or index >= creatures.size():
		return
	var creature = creatures[index]
	var food := ""
	for item in CreatureScript.FOOD[creature.kind]:
		if Items.has(c["inventory"], item):
			food = item
			break
	var problem := ""
	if food == "" or not creature.is_alive() or creature.is_tame():
		problem = "It is not interested"
	elif not _peer_within(peer, creature.global_position, MAX_FEED_DISTANCE):
		problem = "Too far away"
	else:
		problem = creature.feed()
	if problem != "":
		_notice(peer, problem)
		return
	c["inventory"][food] -= 1
	_push_inventory(peer)
	# The rest of a wolf pack holds back and watches while one of them eats.
	if creature.kind == CreatureScript.Kind.WOLF:
		for other in creatures:
			if other != creature and other.kind == creature.kind and not other.is_tame() and other.global_position.distance_to(creature.global_position) < 30.0:
				other.chew_timer = CreatureScript.CHEW_SECONDS
				other.bite_timer = CreatureScript.CHEW_SECONDS + 1.0
				other.alert = 0.0
	var kind_name: String = creature.creature_name().to_lower()
	var needed: int = CreatureScript.FEEDS_TO_TAME[creature.kind]
	if Skills.level_of(c["skills"], "Taming") >= 20:
		needed -= 1
	_xp(peer, "Taming", 75.0 if creature.feeds >= needed else 15.0)
	if creature.feeds >= needed:
		creature.owner_key = peer_key[peer]
		cl_creature_owner.rpc(index, peer, false, c["name"])
		creature.owner_key = peer_key[peer]
		_notice(peer, "The %s is yours now" % kind_name)
	else:
		_notice(peer, "The %s eats from your hand  (%d of %d)" % [kind_name, creature.feeds, needed])


## A player tells their own animal to stay or to follow again.
func _command(peer: int, index: int) -> void:
	if index < 0 or index >= creatures.size():
		return
	var creature = creatures[index]
	if creature.owner_id != peer:
		return
	cl_creature_owner.rpc(index, peer, not creature.staying, player_names.get(peer, "Someone"))
	_notice(peer, "It will %s" % ("follow you" if creature.staying else "stay here"))


func _notice(peer: int, text: String) -> void:
	if _is_local(peer):
		player.show_message(text)
	elif peer_key.has(peer):
		cl_notice.rpc_id(peer, text)


## Check a build request and, if it fits and is paid for, build it for everyone.
func _place(peer: int, kind: String, pos: Vector3, yaw: float) -> void:
	var c = _char(peer)
	if c == null or not StructureScript.PIECES.has(kind):
		return
	var piece: Dictionary = StructureScript.PIECES[kind]
	var taken: bool = piece["grid"] and occupied.has(_slot_key(kind, pos))
	if taken or not _peer_within(peer, pos, MAX_BUILD_DISTANCE + 3.0):
		return
	var problem: String = site_problem(kind, pos, c["civ"])
	if problem == "" and kind == "outpost" and civ.rank(peer) < 1:
		problem = "Only officers can build an outpost"
	if problem != "":
		_notice(peer, problem)
		return
	if not Items.can_afford(c["inventory"], piece["cost"]):
		return
	Items.pay(c["inventory"], piece["cost"])
	_push_inventory(peer)
	cl_structure_add.rpc(next_structure_id, kind, pos, yaw, peer)
	var built = structures[next_structure_id]
	built.owner_key = peer_key[peer]
	next_structure_id += 1
	if kind == "townhall":
		civ.founded(peer, c, built)
	elif kind == "outpost":
		built.civ = c["civ"]
	if kind in ["townhall", "outpost"]:
		civ.push()
	_xp(peer, "Building", 10.0)
	if kind == "bed":
		c["spawn"] = pos + Vector3(0.0, 0.8, 0.0)
		_notice(peer, "You will wake up here from now on")


## Take a piece apart and return half of what it cost.
func _remove(peer: int, id: int) -> void:
	if _char(peer) == null or not structures.has(id):
		return
	var node = structures[id]
	if not _peer_within(peer, node.position, MAX_BUILD_DISTANCE + 3.0):
		return
	var problem: String = civ.remove_problem(peer, _char(peer), node)
	if problem != "":
		# In a war, what cannot be taken apart can be broken down.
		var blow: String = combat.siege(peer, _char(peer), node)
		if blow != "hit":
			_notice(peer, problem if blow == "" else blow)
		return
	if Items.weight(node.items) > 0.0:
		_notice(peer, "Empty the chest first")
		return
	var cost: Dictionary = StructureScript.PIECES[node.kind]["cost"]
	var gone: Array = [node.kind, node.civ, node.position]
	cl_structure_remove.rpc(id)
	civ.removed(gone[0], gone[1], gone[2])
	var back := {}
	for item in cost:
		if int(cost[item]) / 2 > 0:
			back[item] = int(cost[item]) / 2
	_grant_all(peer, back)


func _grant(peer: int, item: String, amount: int) -> void:
	_grant_all(peer, {item: amount})


## Server: add things to what a player carries and tell them.
func _grant_all(peer: int, gained: Dictionary) -> void:
	var c = _char(peer)
	if c == null or gained.is_empty():
		return
	for item in gained:
		c["inventory"][item] = int(c["inventory"].get(item, 0)) + int(gained[item])
	_push_inventory(peer, gained)


## Server: send a player the current list of what they carry.
func _push_inventory(peer: int, gained: Dictionary = {}) -> void:
	var c = _char(peer)
	if c == null:
		return
	if _is_local(peer):
		player.set_inventory(c["inventory"], gained, c["wear"])
	else:
		cl_inventory.rpc_id(peer, c["inventory"], gained, c["wear"])


## Server: one more use of a tool or piece of gear. It breaks when used up.
## The caller sends the inventory afterwards.
func _wear(peer: int, item: String) -> void:
	var c = _char(peer)
	var most: int = Items.max_uses(item)
	if c == null or most == 0 or not Items.has(c["inventory"], item):
		return
	var left: int = int(c["wear"].get(item, most)) - 1
	if left > 0:
		c["wear"][item] = left
		return
	c["inventory"][item] = 0
	c["wear"].erase(item)
	_notice(peer, "Your %s broke" % item.to_lower())


## Server: experience earned in a skill.
func _xp(peer: int, skill: String, amount: float) -> void:
	var c = _char(peer)
	if c == null or amount <= 0.0:
		return
	var gained: int = maxi(roundi(amount), 1)
	var total: int = int(c["skills"].get(skill, 0)) + gained
	c["skills"][skill] = total
	if _is_local(peer):
		player.xp_gained(skill, total, gained)
	else:
		cl_xp.rpc_id(peer, skill, total, gained)


func _peer_within(peer: int, point: Vector3, distance: float) -> bool:
	var from = player_position(peer)
	return from != null and from.distance_to(point) <= distance


# --- Characters (server) ----------------------------------------------------

## The character a connected player is playing, or null.
func _char(peer: int) -> Variant:
	return characters.get(peer_key.get(peer, ""), null)


func _owner_name(key: String) -> String:
	return characters.get(key, {}).get("name", "Someone")


## A player has arrived: find their character from last time, or start one.
func _enter(peer: int, player_name: String, key: String) -> Dictionary:
	key = key.substr(0, 64)
	if key.length() < 8:
		key = "guest-%d" % peer
	# The same key twice at once (two games on one PC) is a second character.
	while key in peer_key.values():
		key += "+"
	peer_key[peer] = key
	if not characters.has(key):
		characters[key] = {"inventory": {}, "skills": {}, "health": 100.0, "hunger": 100.0, "thirst": 100.0, "warmth": 100.0, "pos": Vector3.ZERO, "has_pos": false, "born": day}
	var c: Dictionary = characters[key]
	if not c.has("spawn"):
		c["spawn"] = _spawn_for(peer)
	c["name"] = player_name
	if not c.has("skills"):
		c["skills"] = {}
	for part in ["wear", "bank", "bank_wear", "collect"]:
		if not c.has(part):
			c[part] = {}
	c["sheltered"] = false
	c["shelter_timer"] = 0.0
	c["stamina"] = 100.0
	c["blocking"] = false
	c["next_swing"] = 0
	civ.enter(c, key)
	player_names[peer] = player_name
	# Their animals have been waiting for them.
	for animal in creatures:
		if animal.owner_key == key:
			cl_creature_owner.rpc(animal.index, peer, animal.staying, player_name)
	return c


## Hunger, thirst, warmth, and health for everyone in the world.
func _tick_characters(delta: float) -> void:
	needs_timer -= delta
	var send: bool = needs_timer <= 0.0
	if send:
		needs_timer = NEEDS_SYNC_INTERVAL
	for peer in peer_key.keys():
		var c: Dictionary = _char(peer)
		var at = player_position(peer)
		if at == null:
			continue
		var pos: Vector3 = at
		c["pos"] = pos
		c["has_pos"] = true

		# Running burns food and water faster.
		var speed: float = Vector2(player.velocity.x, player.velocity.z).length() if _is_local(peer) else remote_players[peer].speed
		var effort: float = 2.2 if speed > 6.0 else 1.0
		c["hunger"] = maxf(c["hunger"] - 0.2 * effort * delta, 0.0)
		c["thirst"] = maxf(c["thirst"] - 0.28 * effort * delta, 0.0)
		_tick_warmth(peer, c, pos, delta)
		# Sprinting spends stamina; a raised guard keeps it from coming back.
		if speed > 6.0:
			c["stamina"] = maxf(c["stamina"] - 18.0 * delta, 0.0)
		elif not c["blocking"]:
			c["stamina"] = minf(c["stamina"] + 12.0 * delta, 100.0)
		if c["hunger"] <= 0.0 or c["thirst"] <= 0.0:
			c["health"] -= 2.0 * delta
		elif c["hunger"] > 40.0 and c["thirst"] > 40.0 and c["warmth"] > 20.0:
			c["health"] = minf(c["health"] + 1.0 * delta, 100.0)
		if c["warmth"] <= 0.0:
			c["health"] -= 1.5 * delta
		if c["health"] <= 0.0:
			_kill(peer, "You died.")

		if _is_local(peer):
			player.set_needs(c["health"], c["hunger"], c["thirst"], c["warmth"], c["sheltered"], c["stamina"])
		elif send:
			cl_needs.rpc_id(peer, c["health"], c["hunger"], c["thirst"], c["warmth"], c["sheltered"], c["stamina"])


## Cold comes from the night, the rain, and the water. A campfire warms you
## quickly, a roof keeps the rain off, and hide armor halves the chill.
func _tick_warmth(peer: int, c: Dictionary, pos: Vector3, delta: float) -> void:
	c["shelter_timer"] -= delta
	if c["shelter_timer"] <= 0.0:
		c["shelter_timer"] = 0.5
		var from: Vector3 = pos + Vector3(0.0, 1.7, 0.0)
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, 7.0, 0.0))
		query.exclude = [player.get_rid()]
		var above: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		c["sheltered"] = not above.is_empty() and above["collider"].has_method("structure_kind")

	var cold: float = 0.0
	if is_night():
		cold += 0.2 if c["sheltered"] else 0.4
	if rain_amount > 0.3 and not c["sheltered"]:
		cold += 0.45
	if terrain.water_level - pos.y > 0.5:
		cold += 0.7
	# The moor is chilly and the peaks are freezing, day and night.
	var harsh: float = REGION_COLD[terrain.region_at(pos.x, pos.z)]
	cold += harsh * (0.5 if c["sheltered"] else 1.0)
	cold *= Items.protection(c["inventory"], "insulation")

	var before: float = c["warmth"]
	if near_fire(pos, 7.0):
		c["warmth"] = minf(before + 7.0 * delta, 100.0)
	elif cold > 0.0:
		c["warmth"] = maxf(before - cold * delta, 0.0)
	else:
		c["warmth"] = minf(before + 1.2 * delta, 100.0)
	if before >= 30.0 and c["warmth"] < 30.0:
		_notice(peer, "You are getting cold. Find a fire or a roof")
	elif before > 0.0 and c["warmth"] <= 0.0:
		_notice(peer, "You are freezing")


## A character has died. They keep their skills, tools, and gear, and wake at
## their bed or starting point; everything else they carried is left in a
## bag where they fell.
func _kill(peer: int, reason: String) -> void:
	var c: Dictionary = _char(peer)
	var dropped := {}
	for item in c["inventory"].keys():
		if Items.has(c["inventory"], item) and not Items.kept_on_death(item):
			dropped[item] = c["inventory"][item]
			c["inventory"][item] = 0
	if not dropped.is_empty():
		var at: Vector3 = c["pos"]
		at.y = maxf(terrain.height_at(at.x, at.z), terrain.water_level)
		_drop_bag(at, dropped, "%s's bag" % c["name"], BAG_SECONDS)
		reason += " What you carried is in a bag where you fell."
	for need in ["health", "hunger", "thirst", "warmth", "stamina"]:
		c[need] = 100.0
	c["blocking"] = false
	fishers.erase(peer)
	_push_inventory(peer)
	_send_home(peer, reason)


func _drop_bag(at: Vector3, items: Dictionary, label: String, seconds: float) -> void:
	cl_bag_add.rpc(next_bag_id, at, label)
	bags[next_bag_id].items = items
	bags[next_bag_id].time_left = seconds
	next_bag_id += 1


## Server: the chest or bank box a player is using, as {items, wear, limit,
## title}, or null if they are not beside it. Id -1 is the player's own bank
## box, which is the same at every town.
func _container(peer: int, id: int) -> Variant:
	var c = _char(peer)
	var at = player_position(peer)
	if c == null or at == null:
		return null
	if id == -1:
		if not _at_service(at, "bank"):
			return null
		return {"items": c["bank"], "wear": c["bank_wear"], "limit": BANK_LIMIT, "title": "Your bank box"}
	if not structures.has(id) or structures[id].kind != "chest" or at.distance_to(structures[id].position) > 7.0:
		return null
	# A chest on a civilization's land is for its members only.
	var land: Dictionary = claim_at(structures[id].position)
	if not land.is_empty() and land["id"] != c["civ"]:
		_notice(peer, "This chest belongs to %s" % land["name"])
		return null
	return {"items": structures[id].items, "wear": structures[id].wear, "limit": CHEST_LIMIT, "title": "Chest" if land.is_empty() else "Chest of %s" % land["name"]}


## Server: send a player what is in a chest or bank box they are using.
func _show_chest(peer: int, id: int) -> void:
	var box = _container(peer, id)
	if box == null:
		return
	if _is_local(peer):
		hud.show_chest(id, box["items"], box["title"])
	else:
		cl_chest.rpc_id(peer, id, box["items"], box["title"])


# --- The exchange (server) --------------------------------------------------

## What a player sees at the exchange: for each item the last price and the
## best offers either way, their own offers, and what is waiting for them.
func _show_exchange(peer: int) -> void:
	var c = _char(peer)
	var book := {}
	for item in last_price:
		book[item] = {"last": last_price[item]}
	var own: Array = []
	for offer in offers.values():
		if offer["key"] == peer_key[peer]:
			own.append([offer["id"], offer["kind"], offer["item"], offer["amount"], offer["price"]])
			continue
		if not book.has(offer["item"]):
			book[offer["item"]] = {}
		var entry: Dictionary = book[offer["item"]]
		var kind: String = offer["kind"]
		# The cheapest seller and the highest buyer are the ones that matter.
		var better: bool = not entry.has(kind) or (offer["price"] < entry[kind][0] if kind == "sell" else offer["price"] > entry[kind][0])
		if better:
			entry[kind] = [offer["price"], offer["amount"]]
	var state := {"book": book, "mine": own, "collect": c["collect"]}
	if _is_local(peer):
		hud.market.show_exchange(state)
	else:
		cl_exchange.rpc_id(peer, state)


## Post an offer. Whatever it promises is set aside at once. It is matched
## against waiting offers, best price first, and whatever is left waits.
func _post_offer(peer: int, kind: String, item: String, amount: int, price: int) -> void:
	var c = _char(peer)
	var inv: Dictionary = c["inventory"]
	var key: String = peer_key[peer]
	if kind not in ["sell", "buy"] or not Items.tradeable(item) or amount < 1 or amount > 9999 or price < 1 or price > 100000:
		return
	var mine: int = 0
	for offer in offers.values():
		if offer["key"] == key:
			mine += 1
	if mine >= MAX_OFFERS:
		_notice(peer, "You already have %d offers" % MAX_OFFERS)
		return
	if kind == "sell" and int(inv.get(item, 0)) < amount:
		_notice(peer, "You do not have that many")
		return
	if kind == "buy" and int(inv.get("Coins", 0)) < amount * price:
		_notice(peer, "You do not have enough coins")
		return
	inv[item if kind == "sell" else "Coins"] -= amount if kind == "sell" else amount * price

	var left: int = amount
	var gained := {}
	while left > 0:
		var best = null
		for offer in offers.values():
			if offer["item"] != item or offer["kind"] == kind or offer["key"] == key:
				continue
			if (offer["price"] < price) if kind == "sell" else (offer["price"] > price):
				continue
			if best == null or ((offer["price"] > best["price"]) if kind == "sell" else (offer["price"] < best["price"])):
				best = offer
		if best == null:
			break
		# The deal is done at the price of the offer that was waiting.
		var count: int = mini(left, best["amount"])
		var coins: int = count * best["price"]
		var paid: int = coins - int(ceil(coins * EXCHANGE_FEE))
		var other: Dictionary = characters[best["key"]]
		if kind == "sell":
			gained["Coins"] = int(gained.get("Coins", 0)) + paid
			other["collect"][item] = int(other["collect"].get(item, 0)) + count
		else:
			# The buyer set aside their own price; give back the difference.
			gained[item] = int(gained.get(item, 0)) + count
			gained["Coins"] = int(gained.get("Coins", 0)) + count * (price - best["price"])
			other["collect"]["Coins"] = int(other["collect"].get("Coins", 0)) + paid
		last_price[item] = best["price"]
		best["amount"] -= count
		if best["amount"] <= 0:
			offers.erase(best["id"])
		left -= count
		for id in peer_key:
			if peer_key[id] == best["key"]:
				_notice(id, "Your offer for %s was taken up. Collect at an exchange" % item.to_lower())
	if int(gained.get("Coins", 1)) == 0:
		gained.erase("Coins")
	if left > 0:
		offers[next_offer_id] = {"id": next_offer_id, "key": key, "kind": kind, "item": item, "amount": left, "price": price}
		next_offer_id += 1
	_push_inventory(peer)
	_grant_all(peer, gained)


# --- Trading between two players (server) -----------------------------------

## A player has pressed the trade key. If the player beside them has already
## asked, the trade begins; otherwise that player is asked.
func _trade_ask(peer: int, pos: Vector3) -> void:
	if trades.has(peer):
		return
	var other: int = 0
	var nearest: float = 6.0
	for id in peer_key:
		var at = player_position(id)
		if id != peer and at != null and not trades.has(id) and pos.distance_to(at) < nearest:
			nearest = pos.distance_to(at)
			other = id
	if other == 0:
		_notice(peer, "Nobody is close enough to trade with")
		return
	var asked: Dictionary = trade_asks.get(other, {})
	if asked.get("to", 0) == peer and Time.get_ticks_msec() - asked["at"] < 30000:
		trade_asks.erase(other)
		trade_asks.erase(peer)
		trades[peer] = {"with": other, "offer": {}, "ok": false}
		trades[other] = {"with": peer, "offer": {}, "ok": false}
		_show_trade(peer)
		return
	trade_asks[peer] = {"to": other, "at": Time.get_ticks_msec()}
	_notice(peer, "You ask %s to trade" % player_names.get(other, "them"))
	_notice(other, "%s wants to trade. Press T beside them to agree" % player_names.get(peer, "Someone"))


## Send both sides of a trade how it stands.
func _show_trade(peer: int) -> void:
	for id in [peer, trades[peer]["with"]]:
		var deal: Dictionary = trades[id]
		var theirs: Dictionary = trades[deal["with"]]
		var state := {"with": player_names.get(deal["with"], "They"), "mine": deal["offer"], "theirs": theirs["offer"], "ok_mine": deal["ok"], "ok_theirs": theirs["ok"]}
		if _is_local(id):
			hud.market.show_trade(state)
		else:
			cl_trade.rpc_id(id, state)


func _end_trade(peer: int, text: String) -> void:
	var other: int = trades[peer]["with"]
	trades.erase(peer)
	trades.erase(other)
	for id in [peer, other]:
		if _is_local(id):
			hud.market.end_trade()
			player.show_message(text)
		elif peer_key.has(id):
			cl_trade_end.rpc_id(id, text)


## Both have confirmed: check each still has what they offered, then swap.
func _finish_trade(peer: int) -> void:
	var other: int = trades[peer]["with"]
	for id in [peer, other]:
		var has: Dictionary = _char(id)["inventory"]
		for item in trades[id]["offer"]:
			if int(has.get(item, 0)) < int(trades[id]["offer"][item]):
				_end_trade(peer, "The trade fell through: something offered was no longer there")
				return
	for id in [peer, other]:
		var giver: Dictionary = _char(id)
		var taker: Dictionary = _char(trades[id]["with"])
		for item in trades[id]["offer"]:
			var amount: int = trades[id]["offer"][item]
			if amount <= 0:
				continue
			giver["inventory"][item] -= amount
			taker["inventory"][item] = int(taker["inventory"].get(item, 0)) + amount
			# A tool's wear goes with it.
			if giver["wear"].has(item):
				taker["wear"][item] = giver["wear"][item]
				giver["wear"].erase(item)
	_push_inventory(peer)
	_push_inventory(other)
	_end_trade(peer, "The trade is done")


func _send_home(peer: int, reason: String) -> void:
	var c: Dictionary = _char(peer)
	moves.erase(peer)
	if _is_local(peer):
		player.respawned(c["spawn"], reason)
	else:
		cl_respawn.rpc_id(peer, c["spawn"], reason)


## Everything a player can ask for that only concerns themselves. Each is
## checked here against what the server knows; nothing is taken on trust.
func _do(peer: int, action: String, arg: Variant) -> void:
	var c = _char(peer)
	var at = player_position(peer)
	if c == null or at == null:
		return
	var pos: Vector3 = at
	var inv: Dictionary = c["inventory"]
	match action:
		"craft":
			if typeof(arg) != TYPE_INT or arg < 0 or arg >= Items.RECIPES.size():
				return
			var recipe: Dictionary = Items.RECIPES[arg]
			var problem: String = craft_problem(recipe, inv, c["skills"], pos)
			if problem != "":
				_notice(peer, problem)
				return
			Items.pay(inv, recipe["cost"])
			c["wear"].erase(recipe["item"])
			_grant(peer, recipe["item"], recipe.get("makes", 1))
			var worth: float = 30.0 if recipe["once"] else (12.0 if recipe["station"] == "furnace" else 5.0)
			_xp(peer, recipe.get("skill", "Crafting"), recipe.get("xp", worth) * Skills.TIER_XP[recipe["tier"]])
		"skin":
			if typeof(arg) != TYPE_INT or arg < 0 or arg >= creatures.size():
				return
			var body = creatures[arg]
			if body.gait != CreatureScript.Gait.DEAD or not _peer_within(peer, body.global_position, MAX_FEED_DISTANCE):
				return
			# A practised hand spoils less of the hide.
			var skinning: int = Skills.level_of(c["skills"], "Skinning")
			var hides: int = body.drops()["Hide"] + (2 if skinning >= 50 else (1 if skinning >= 20 else 0))
			# And a knife gets under it better than fingers do.
			var knife: String = Items.carried_with(inv, "skinning")
			if knife != "":
				hides += Items.ITEMS[knife]["skinning"]
				_wear(peer, knife)
			body.skin()
			_grant(peer, "Hide", hides)
			_xp(peer, "Skinning", [20.0, 30.0, 35.0][body.kind] * (1.0 + 1.5 * (body.tier - 1)))
		"repair":
			if typeof(arg) != TYPE_INT or arg < 0 or arg >= Items.RECIPES.size():
				return
			var worn: Dictionary = Items.RECIPES[arg]
			var trouble: String = repair_problem(worn, inv, c["wear"], pos)
			if trouble != "":
				_notice(peer, trouble)
				return
			Items.pay(inv, Items.repair_cost(worn))
			c["wear"].erase(worn["item"])
			_push_inventory(peer)
			_notice(peer, "Your %s is as good as new" % worn["item"].to_lower())
			_xp(peer, "Crafting", 8.0 * Skills.TIER_XP[worn["tier"]])
		"loot":
			if typeof(arg) != TYPE_INT or not bags.has(arg) or pos.distance_to(bags[arg].position) > 7.0:
				return
			var found: Dictionary = bags[arg].items
			cl_bag_remove.rpc(arg)
			_grant_all(peer, found)
		"chest_open":
			if typeof(arg) == TYPE_INT:
				_show_chest(peer, arg)
		"chest_put", "chest_take":
			# arg is [chest id, item, how many].
			if typeof(arg) != TYPE_ARRAY or arg.size() != 3 or typeof(arg[0]) != TYPE_INT or typeof(arg[1]) != TYPE_STRING or typeof(arg[2]) != TYPE_INT:
				return
			var box = _container(peer, arg[0])
			if box == null:
				return
			var chest: Dictionary = box["items"]
			var from: Dictionary = inv if action == "chest_put" else chest
			var to: Dictionary = chest if action == "chest_put" else inv
			var item: String = arg[1]
			var amount: int = mini(arg[2], int(from.get(item, 0)))
			if action == "chest_put":
				# Only as many as the chest has room for.
				amount = mini(amount, int((box["limit"] - Items.weight(chest)) / maxf(Items.weight_of(item), 0.001)))
				if amount <= 0 and int(from.get(item, 0)) > 0:
					_notice(peer, "There is no room for that")
			if amount <= 0:
				return
			from[item] -= amount
			to[item] = int(to.get(item, 0)) + amount
			# A tool's wear travels with it.
			if Items.max_uses(item) > 0:
				var marks: Dictionary = box["wear"]
				if action == "chest_put" and c["wear"].has(item):
					marks[item] = c["wear"][item]
					c["wear"].erase(item)
				elif action == "chest_take" and marks.has(item):
					c["wear"][item] = marks[item]
					marks.erase(item)
			_push_inventory(peer)
			_show_chest(peer, arg[0])
		"exchange_open":
			if _at_service(pos, "exchange"):
				_show_exchange(peer)
		"town_sell":
			# arg is [item, how many]: the town buys anything, cheaply.
			if not _at_service(pos, "exchange") or typeof(arg) != TYPE_ARRAY or arg.size() != 2 or typeof(arg[0]) != TYPE_STRING or typeof(arg[1]) != TYPE_INT:
				return
			if not Items.tradeable(arg[0]):
				return
			var sold: int = mini(arg[1], int(inv.get(arg[0], 0)))
			if sold > 0:
				inv[arg[0]] -= sold
				_grant(peer, "Coins", sold * Items.value_of(arg[0]))
				_show_exchange(peer)
		"offer":
			# arg is ["sell" or "buy", item, how many, coins each].
			if not _at_service(pos, "exchange") or typeof(arg) != TYPE_ARRAY or arg.size() != 4 or typeof(arg[0]) != TYPE_STRING or typeof(arg[1]) != TYPE_STRING or typeof(arg[2]) != TYPE_INT or typeof(arg[3]) != TYPE_INT:
				return
			_post_offer(peer, arg[0], arg[1], arg[2], arg[3])
			_show_exchange(peer)
		"offer_cancel":
			if not _at_service(pos, "exchange") or typeof(arg) != TYPE_INT or not offers.has(arg) or offers[arg]["key"] != peer_key[peer]:
				return
			# Hand back what was set aside for it.
			var gone: Dictionary = offers[arg]
			offers.erase(arg)
			if gone["kind"] == "sell":
				_grant(peer, gone["item"], gone["amount"])
			else:
				_grant(peer, "Coins", gone["amount"] * gone["price"])
			_show_exchange(peer)
		"collect":
			if _at_service(pos, "exchange") and not c["collect"].is_empty():
				var due: Dictionary = c["collect"]
				c["collect"] = {}
				_grant_all(peer, due)
				_show_exchange(peer)
		"trade_ask":
			_trade_ask(peer, pos)
		"trade_add":
			# arg is [item, how many more (or fewer) to offer].
			if trades.has(peer) and typeof(arg) == TYPE_ARRAY and arg.size() == 2 and typeof(arg[0]) == TYPE_STRING and typeof(arg[1]) == TYPE_INT:
				var deal: Dictionary = trades[peer]
				deal["offer"][arg[0]] = clampi(int(deal["offer"].get(arg[0], 0)) + arg[1], 0, int(inv.get(arg[0], 0)))
				deal["ok"] = false
				trades[deal["with"]]["ok"] = false
				_show_trade(peer)
		"trade_ok":
			if trades.has(peer):
				trades[peer]["ok"] = true
				if trades[trades[peer]["with"]]["ok"]:
					_finish_trade(peer)
				else:
					_show_trade(peer)
		"trade_cancel":
			if trades.has(peer):
				_end_trade(peer, "The trade was called off")
		"cook":
			if not near_fire(pos, 6.0):
				return
			var cooked := {}
			var earned := 0.0
			# A better cook sometimes gets an extra portion out of the same meat.
			var luck: float = Skills.level_of(c["skills"], "Cooking") / 200.0
			for item in inv.keys():
				var becomes: String = Items.ITEMS.get(item, {}).get("cooks_to", "")
				if becomes != "" and Items.has(inv, item):
					var portions: int = inv[item]
					earned += 8.0 * Skills.TIER_XP[Items.ITEMS[item]["tier"]] * portions
					for n in mini(inv[item], 200):
						if live_rng.randf() < luck:
							portions += 1
					cooked[becomes] = portions
					inv[item] = 0
			if cooked.is_empty():
				_notice(peer, "You have nothing raw to cook")
			else:
				_grant_all(peer, cooked)
				_xp(peer, "Cooking", earned)
		"eat":
			var food: String = Items.best_food(inv)
			if food == "":
				_notice(peer, "Raw food needs cooking at a campfire" if Items.has_raw(inv) else "Nothing to eat")
				return
			var info: Dictionary = Items.ITEMS[food]
			inv[food] -= 1
			c["hunger"] = minf(c["hunger"] + info["food"], 100.0)
			c["thirst"] = minf(c["thirst"] + info.get("water", 0.0), 100.0)
			_push_inventory(peer)
			_notice(peer, "You eat %s" % ("a berry" if food == "Berries" else food.to_lower()))
		"drink":
			if pos.y < terrain.water_level + 1.0:
				c["thirst"] = minf(c["thirst"] + 25.0, 100.0)
				if Items.has(inv, "Waterskin"):
					inv["Full Waterskin"] = int(inv.get("Full Waterskin", 0)) + int(inv["Waterskin"])
					inv["Waterskin"] = 0
					_push_inventory(peer)
					_notice(peer, "You drink, and fill your waterskin")
				else:
					_notice(peer, "You drink some water")
			elif Items.has(inv, "Full Waterskin"):
				if c["thirst"] >= 95.0:
					_notice(peer, "You are not thirsty")
				else:
					inv["Full Waterskin"] -= 1
					inv["Waterskin"] = int(inv.get("Waterskin", 0)) + 1
					c["thirst"] = minf(c["thirst"] + Items.ITEMS["Full Waterskin"]["drink"], 100.0)
					_push_inventory(peer)
					_notice(peer, "You drink from your waterskin")
		"bandage":
			var dressing: String = Items.best_heal(inv, 100.0 - c["health"])
			if dressing == "":
				_notice(peer, "No bandages. Craft one from fiber (Tab)")
			elif c["health"] >= 100.0:
				_notice(peer, "You are not hurt")
			else:
				inv[dressing] -= 1
				c["health"] = minf(c["health"] + Items.ITEMS[dressing]["heals"], 100.0)
				_push_inventory(peer)
				_notice(peer, "You bandage your wounds" if dressing == "Bandage" else "You rub %s into your wounds" % dressing.to_lower())
		"bed":
			if typeof(arg) == TYPE_INT and structures.has(arg) and structures[arg].kind == "bed" and pos.distance_to(structures[arg].position) < 8.0:
				c["spawn"] = structures[arg].position + Vector3(0.0, 0.8, 0.0)
				_notice(peer, "You will wake up here from now on")
		"fall":
			# Players report their own hard landings; movement is theirs.
			if typeof(arg) == TYPE_FLOAT and arg > PlayerScript.SAFE_FALL_SPEED:
				c["health"] -= (minf(arg, 40.0) - PlayerScript.SAFE_FALL_SPEED) * 6.0
		"unstuck":
			_send_home(peer, "")
		"cast":
			var ok: bool = typeof(arg) == TYPE_VECTOR3 and Items.has(inv, "Fishing Rod")
			ok = ok and pos.distance_to(arg) < PlayerScript.CAST_REACH + 4.0 and terrain.height_at(arg.x, arg.z) < terrain.water_level - 0.3
			if ok:
				_wear(peer, "Fishing Rod")
				_push_inventory(peer)
				# Half the time the best fish this angler can land, else a lesser one.
				var top: int = Skills.tier_for(Skills.level_of(c["skills"], "Fishing"))
				var tier: int = top if live_rng.randf() < 0.5 else live_rng.randi_range(1, top)
				fishers[peer] = {"bite_in": live_rng.randf_range(2.5, 7.0), "keys": "", "time_left": 0.0, "tier": tier}
			else:
				_end_fishing(peer, "You can't fish there")
		"fish_stop":
			fishers.erase(peer)
		"fish_done":
			# The keys must be the ones asked for, and in time.
			var f = fishers.get(peer)
			fishers.erase(peer)
			if f == null or f["keys"] == "" or typeof(arg) != TYPE_STRING or arg != f["keys"] or f["time_left"] < -0.5:
				return
			var fish: String = Items.FISH[f["tier"]]
			var big: bool = f["keys"].length() >= 5 + f["tier"]
			_grant(peer, fish, 2 if big else 1)
			if big:
				_notice(peer, "A big one!  +2 %s" % fish)
			_xp(peer, "Fishing", 6.0 * f["keys"].length() * Skills.TIER_XP[f["tier"]])
		"test_set":
			# Command-line tests only: start with a given backpack.
			if allow_tests and typeof(arg) == TYPE_DICTIONARY:
				c["inventory"] = arg.duplicate()
				_push_inventory(peer)
		"test_xp":
			# Command-line tests only: set skills to given experience.
			if allow_tests and typeof(arg) == TYPE_DICTIONARY:
				for skill in arg:
					c["skills"][skill] = int(arg[skill])
					_xp(peer, skill, 1.0)
		"test_die":
			if allow_tests:
				c["health"] = -5.0
		"test_wear":
			# Command-line tests only: set the uses left on things.
			if allow_tests and typeof(arg) == TYPE_DICTIONARY:
				for worn_item in arg:
					c["wear"][worn_item] = int(arg[worn_item])
				_push_inventory(peer)
		"test_bite":
			if allow_tests and fishers.has(peer):
				fishers[peer]["bite_in"] = 0.3
		"hit":
			if typeof(arg) == TYPE_INT:
				combat.hit(peer, arg)
		"shoot":
			if typeof(arg) == TYPE_VECTOR3:
				combat.shoot(peer, arg)
		"hold":
			# What the player has chosen to hold; "" lets the game choose.
			c["held"] = arg if typeof(arg) == TYPE_STRING and Items.has(c["inventory"], arg) else ""
		"show":
			# What is in the player's hand, chosen or not, for others to see.
			var item: String = arg if typeof(arg) == TYPE_STRING and Items.has(inv, arg) else ""
			if shown.get(peer, "") != item:
				cl_shown.rpc(peer, item)
		"swing":
			cl_swing.rpc(peer)
		"block":
			c["blocking"] = typeof(arg) == TYPE_BOOL and arg and c["stamina"] > 5.0
		"test_born":
			# Command-line tests only: an old hand, not a newcomer.
			if allow_tests:
				c["born"] = -100
		"test_time":
			if allow_tests and typeof(arg) == TYPE_FLOAT:
				time_of_day = arg
				time_timer = 0.0
		"test_day":
			# Command-line tests only: let days go by.
			if allow_tests and typeof(arg) == TYPE_INT:
				day += arg
				time_timer = 0.0
		_:
			if action.begins_with("civ_"):
				civ.handle(peer, c, action, arg)


## Fish bite when the server says so, and it picks the keys.
func _tick_fishing(delta: float) -> void:
	for peer in fishers.keys():
		var f: Dictionary = fishers[peer]
		if f["keys"] != "":
			f["time_left"] -= delta
			if f["time_left"] < -2.0:
				fishers.erase(peer)
			continue
		f["bite_in"] -= delta
		if f["bite_in"] > 0.0:
			continue
		# A bite: more keys means a bigger fish, and better kinds of fish
		# ask for more keys with less time for each.
		var letters: String = PlayerScript.FISH_KEYS
		var tier: int = f["tier"]
		for i in live_rng.randi_range(4, 7) + tier - 1:
			f["keys"] += letters[live_rng.randi() % letters.length()]
		f["time_left"] = PlayerScript.FISH_BASE_SECONDS + (PlayerScript.FISH_SECONDS_PER_KEY - 0.06 * (tier - 1)) * f["keys"].length()
		if _is_local(peer):
			player.fish_bite(f["keys"], f["time_left"])
		else:
			cl_fish_bite.rpc_id(peer, f["keys"], f["time_left"])


func _end_fishing(peer: int, text: String) -> void:
	fishers.erase(peer)
	if _is_local(peer):
		player.stop_fishing(text, false)
	else:
		cl_fish_end.rpc_id(peer, text)


# --- Saving (server) --------------------------------------------------------

## This PC's private player id, made the first time the game runs.
## `--profile=NAME` keeps a separate one, for running two games on one PC.
func _load_key(profile: String) -> String:
	var path: String = "user://player%s.cfg" % ("" if profile == "" else "-" + profile.validate_filename())
	var config := ConfigFile.new()
	config.load(path)
	var key: String = config.get_value("player", "key", "")
	if key.length() < 16:
		var bytes: PackedByteArray = Crypto.new().generate_random_bytes(16)
		key = bytes.hex_encode()
		config.set_value("player", "key", key)
		config.save(path)
	return key


## Write the world and every character to the save file.
func save_world() -> void:
	if not is_host or save_path == "":
		return
	var built: Array = []
	for node in structures.values():
		built.append([node.id, node.kind, node.position, node.rotation.y, node.owner_key, node.items, node.wear, node.civ, node.health])
	var dropped: Array = []
	for bag in bags.values():
		dropped.append([bag.position, bag.items, bag.label, bag.time_left])
	var stocks := {}
	for node in resources:
		if node.stock != node.max_stock():
			stocks[node.id] = node.stock
	var animals: Array = []
	for animal in creatures:
		animals.append([animal.position, animal.health, not animal.is_alive(), animal.respawn_timer, animal.owner_key, animal.staying, animal.feeds])
	var data := {
		"version": SAVE_VERSION, "day": day, "time": time_of_day,
		"raining": raining, "weather_timer": weather_timer,
		"next_structure_id": next_structure_id, "structures": built,
		"stocks": stocks, "regrow": regrow, "creatures": animals,
		"characters": characters, "bags": dropped,
		"offers": offers, "next_offer_id": next_offer_id, "last_price": last_price,
		"civs": civ.save(),
	}
	# Write beside the old file first, so a crash cannot leave half a save.
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the world to %s" % save_path)
		return
	file.store_var(data)
	file.close()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	DirAccess.rename_absolute(save_path + ".tmp", save_path)


## Bring back a saved world. The island itself is rebuilt from its seed, so
## only what has changed on it is stored.
func _load_world() -> void:
	if save_path == "" or not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(save_path, FileAccess.READ)
	var data = file.get_var() if file != null else null
	if typeof(data) == TYPE_DICTIONARY and data.get("version", 0) == 1:
		# A world from the small island: the land has changed, so buildings
		# and animals cannot be kept, but every character keeps what they
		# carry and all their skills.
		characters = data["characters"]
		for key in characters:
			characters[key]["has_pos"] = false
			characters[key].erase("spawn")
		print("The saved world is from the smaller island. Starting a new world; %d characters keep their skills and belongings." % characters.size())
		return
	if typeof(data) != TYPE_DICTIONARY or data.get("version", 0) != SAVE_VERSION:
		push_warning("The saved world at %s could not be read; starting a new one" % save_path)
		return
	day = data["day"]
	time_of_day = data["time"]
	raining = data["raining"]
	rain_amount = 1.0 if raining else 0.0
	weather_timer = data["weather_timer"]
	characters = data["characters"]
	for entry in data["structures"]:
		_add_structure(entry[0], entry[1], entry[2], entry[3], 0)
		structures[entry[0]].owner_key = entry[4]
		if entry.size() > 6:
			structures[entry[0]].items = entry[5]
			structures[entry[0]].wear = entry[6]
		if entry.size() > 7:
			structures[entry[0]].civ = entry[7]
		if entry.size() > 8:
			structures[entry[0]].health = entry[8]
	next_structure_id = data["next_structure_id"]
	offers = data.get("offers", {})
	next_offer_id = data.get("next_offer_id", 1)
	last_price = data.get("last_price", {})
	civ.restore(data.get("civs", {}))
	for entry in data.get("bags", []):
		_drop_bag(entry[0], entry[1], entry[2], entry[3])
	var stocks: Dictionary = data["stocks"]
	for id in stocks:
		resources[id].set_stock(stocks[id], false)
	regrow = data["regrow"]
	var animals: Array = data["creatures"]
	for i in mini(animals.size(), creatures.size()):
		var a: Array = animals[i]
		creatures[i].restore(a[0], a[1], a[2], a[3], a[4], a[5], a[6], _owner_name(a[4]))
	print("Loaded the saved world: day %d, %d buildings, %d characters, %d civilizations" % [day, structures.size(), characters.size(), civ.civs.size()])


func _server_tick(delta: float) -> void:
	for id in regrow.keys():
		regrow[id] -= delta
		if regrow[id] <= 0.0:
			regrow.erase(id)
			cl_resource_update.rpc(id, resources[id].max_stock())

	# Showers come and go.
	for id in trades.keys():
		if trades.has(id):
			var a = player_position(id)
			var b = player_position(trades[id]["with"])
			if a == null or b == null or a.distance_to(b) > 12.0:
				_end_trade(id, "The trade was called off")

	for id in bags.keys():
		bags[id].time_left -= delta
		if bags[id].time_left <= 0.0:
			cl_bag_remove.rpc(id)

	civ.daily()
	civ.tick()
	combat.tick()

	save_timer -= delta
	if save_timer <= 0.0:
		save_timer = AUTOSAVE_SECONDS
		save_world()

	weather_timer -= delta
	if weather_timer <= 0.0:
		raining = not raining
		weather_timer = live_rng.randf_range(70.0, 150.0) if raining else live_rng.randf_range(220.0, 460.0)
		time_timer = 0.0

	if multiplayer.get_peers().is_empty():
		return
	creature_timer -= delta
	if creature_timer <= 0.0:
		creature_timer = CREATURE_SYNC_INTERVAL
		# Sent a herd at a time, to keep each message small enough to
		# travel in one piece.
		for first in range(0, creatures.size(), CREATURES_PER_MESSAGE):
			var data := PackedFloat32Array()
			for i in range(first, mini(first + CREATURES_PER_MESSAGE, creatures.size())):
				var c = creatures[i]
				data.append(c.global_position.x)
				data.append(c.global_position.y)
				data.append(c.global_position.z)
				data.append(c.rotation.y)
				data.append(float(c.gait))
				data.append(c.health)
			cl_creatures.rpc(first, data)
	time_timer -= delta
	if time_timer <= 0.0:
		time_timer = TIME_SYNC_INTERVAL
		cl_time.rpc(day, time_of_day, raining)


func _ensure_remote(id: int) -> Node3D:
	var known_name: String = _display_name(id)
	if remote_players.has(id):
		remote_players[id].set_player_name(known_name)
		return remote_players[id]
	var avatar = RemotePlayerScript.new()
	avatar.setup(id, known_name)
	add_child(avatar)
	avatar.hold(shown.get(id, ""))
	remote_players[id] = avatar
	return avatar


func _on_peer_disconnected(id: int) -> void:
	if remote_players.has(id):
		player.show_message("%s left" % player_names.get(id, "A player"))
		remote_players[id].queue_free()
		remote_players.erase(id)
	shown.erase(id)
	# Animals whose owner has gone wait where they are until the owner is back.
	if is_host:
		for animal in creatures:
			if animal.owner_id == id:
				cl_creature_owner.rpc(animal.index, -1, animal.staying, player_names.get(id, "Someone"))
		if peer_key.has(id):
			print("%s left" % player_names.get(id, "A player"))
		if trades.has(id):
			_end_trade(id, "The trade was called off")
		trade_asks.erase(id)
		peer_key.erase(id)
		fishers.erase(id)
		moves.erase(id)
		civ.push()
		save_world()
	player_names.erase(id)


# --- World building ---------------------------------------------------------

func _build_sky() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky_mat.sky_cover = _star_texture()

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# Part of the fill light is steady, so dusk and night stay readable.
	env.ambient_light_sky_contribution = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.15
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.ssao_power = 1.6
	env.ssil_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_density = HAZE
	env.fog_aerial_perspective = 0.75
	env.fog_sun_scatter = 0.12
	# Thin mist that the sun's rays show up in, under trees and at dawn.
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = MIST
	env.volumetric_fog_albedo = Color(0.9, 0.93, 1.0)
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_ambient_inject = 0.3
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 150.0
	sun.shadow_blur = 1.2
	# The sun is a disc, not a point: shadows soften with distance.
	sun.light_angular_distance = 0.4
	sun.light_volumetric_fog_energy = 1.0
	add_child(sun)

	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.rotation_degrees = Vector3(-55.0, -120.0, 0.0)
	add_child(moon)

	cloud_mat = Mat.shader("res://shaders/clouds.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(6000.0, 6000.0)
	var clouds := MeshInstance3D.new()
	clouds.mesh = plane
	clouds.material_override = cloud_mat
	clouds.position.y = 280.0
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)


func _update_sky() -> void:
	# 06:00 sunrise, 12:00 overhead, 18:00 sunset.
	var elevation: float = sin((time_of_day - 6.0) / 24.0 * TAU)
	var daylight: float = clampf(elevation * 2.0 + 0.4, 0.0, 1.0)
	var warmth: float = 1.0 - clampf(elevation * 3.0, 0.0, 1.0)

	sun.rotation_degrees = Vector3(-(time_of_day - 6.0) / 24.0 * 360.0, 35.0, 0.0)
	sun.light_energy = daylight * 1.9 * (1.0 - 0.7 * rain_amount)
	sun.light_color = Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.55, 0.3), warmth)
	sun.visible = daylight > 0.01
	moon.light_energy = (1.0 - daylight) * 0.45

	sky_mat.sky_top_color = Color(0.015, 0.02, 0.06).lerp(Color(0.2, 0.4, 0.78), daylight)
	var horizon: Color = Color(0.68, 0.79, 0.9).lerp(Color(0.98, 0.66, 0.45), warmth * 0.75)
	sky_mat.sky_horizon_color = Color(0.04, 0.05, 0.1).lerp(horizon, daylight)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = Color(0.02, 0.03, 0.05).lerp(Color(0.2, 0.3, 0.36), daylight)
	env.fog_light_color = sky_mat.sky_horizon_color
	env.ambient_light_energy = lerpf(0.8, 1.15, daylight)
	env.ambient_light_color = Color(0.3, 0.37, 0.55).lerp(Color(0.7, 0.76, 0.82), daylight)

	var cloud: Color = Color(0.07, 0.08, 0.13).lerp(Color(1.0, 1.0, 1.0), daylight)
	cloud = cloud.lerp(Color(1.0, 0.68, 0.5), warmth * daylight * 0.6)

	# Rain: a grey sky, thick dark cloud, heavy haze, and no stars.
	var grey: Color = Color(0.03, 0.035, 0.045).lerp(Color(0.42, 0.45, 0.5), daylight)
	sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(grey, rain_amount * 0.85)
	sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(grey.lightened(0.15), rain_amount * 0.85)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	env.fog_light_color = sky_mat.sky_horizon_color
	env.fog_density = lerpf(HAZE, 0.006, rain_amount)
	env.volumetric_fog_density = lerpf(MIST, 0.02, rain_amount) * lerpf(1.0, 2.5, warmth * daylight)
	sky_mat.sky_cover_modulate = Color(1.0, 1.0, 1.0, (1.0 - daylight) * (1.0 - rain_amount))
	cloud = cloud.lerp(grey.lightened(0.1), rain_amount * 0.8)
	cloud_mat.set_shader_parameter("cloud_color", Vector3(cloud.r, cloud.g, cloud.b))
	cloud_mat.set_shader_parameter("cover", rain_amount)


## A night sky: a few thousand stars of varying brightness.
func _star_texture() -> ImageTexture:
	var image := Image.create(2048, 1024, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var stars := RandomNumberGenerator.new()
	stars.seed = 99
	for i in 3200:
		# Spread evenly over the sphere rather than bunching at the top.
		var v: float = acos(stars.randf_range(-1.0, 1.0)) / PI
		var x: int = stars.randi_range(0, 2047)
		var y: int = clampi(int(v * 1024.0), 0, 1023)
		var bright: float = pow(stars.randf(), 3.0) * 0.85 + 0.15
		var tint: Color = Color(1.0, 0.95, 0.85).lerp(Color(0.8, 0.88, 1.0), stars.randf())
		image.set_pixel(x, y, Color(tint.r, tint.g, tint.b, bright))
		if bright > 0.7:
			image.set_pixel((x + 1) % 2048, y, Color(tint.r, tint.g, tint.b, bright * 0.5))
	return ImageTexture.create_from_image(image)


## Streaks of rain that fall around the player and stop at roofs.
func _build_rain() -> void:
	var streak := StandardMaterial3D.new()
	streak.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak.albedo_color = Color(0.8, 0.86, 0.95, 0.2)
	streak.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	var quad := QuadMesh.new()
	quad.size = Vector2(0.012, 0.6)
	quad.material = streak

	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(16.0, 0.5, 16.0)
	fall.direction = Vector3(0.08, -1.0, 0.0)
	fall.spread = 2.0
	fall.initial_velocity_min = 20.0
	fall.initial_velocity_max = 24.0
	fall.gravity = Vector3(0.0, -6.0, 0.0)
	fall.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT

	rain = GPUParticles3D.new()
	rain.amount = 3500
	rain.lifetime = 0.6
	rain.process_material = fall
	rain.draw_pass_1 = quad
	rain.emitting = false
	rain.visibility_aabb = AABB(Vector3(-20.0, -20.0, -20.0), Vector3(40.0, 40.0, 40.0))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)


## Players start in a ring around the spawn so they do not overlap.
func _spawn_for(id: int) -> Vector3:
	var a: float = float(id % 12) / 12.0 * TAU
	var x: float = spawn.x + cos(a) * 2.5
	var z: float = spawn.z + sin(a) * 2.5
	return Vector3(x, maxf(terrain.height_at(x, z), 0.0) + 0.5, z)


func _random_land_point(min_h: float, max_h: float, avoid_dist: float, r: RandomNumberGenerator = null) -> Vector3:
	if r == null:
		r = rng
	var limit: float = terrain.play_radius()
	for attempt in 200:
		var x: float = r.randf_range(-limit, limit)
		var z: float = r.randf_range(-limit, limit)
		var h: float = terrain.height_at(x, z)
		if h < min_h or h > max_h:
			continue
		if Vector2(x - spawn.x, z - spawn.z).length() < avoid_dist:
			continue
		return Vector3(x, h, z)
	return Vector3(spawn.x + avoid_dist, terrain.height_at(spawn.x + avoid_dist, spawn.z), spawn.z)


func _scatter(kind: int, count: int, min_h: float, max_h: float) -> void:
	for i in count:
		var p: Vector3 = _random_land_point(min_h, max_h, 5.0)
		var node = ResourceScript.new()
		node.id = resources.size()
		node.setup(kind, rng, p.y, _tier_at(p, node.id, kind))
		node.cull_beyond(RESOURCE_VIEW_DISTANCE)
		if town_at(p, 2.0) != "":
			node.clear()
		add_child(node)
		node.global_position = p
		node.rotation.y = rng.randf() * TAU
		resources.append(node)


## Which tier a tree or rock is. Four in ten everywhere are ordinary. Of the
## rest, most are the tier of the region they stand in and a few are lower.
## Worked out from the id alone, so it is the same in every game.
func _tier_at(p: Vector3, id: int, kind: int) -> int:
	if kind == ResourceScript.Kind.BUSH:
		return 1
	var top: int = terrain.region_at(p.x, p.z)
	var roll: float = float((id * 2654435761) % 1000) / 1000.0
	if roll < 0.4:
		return 1
	if roll < 0.85:
		return top
	return mini(1 + int((roll - 0.85) / 0.15 * top), top)


# --- Test hooks (command line only) -----------------------------------------

## `--test-harvest` gathers from the nearest resource and prints the result.
## `--test-survival` crafts everything, fights a wolf, and builds a small house.
## `--screenshot=PATH` saves an image and quits, looking at a house or another
## player if there is one. `--delay=SECONDS` sets how long to wait first.
func _run_debug(shot_path: String, delay: float, test_harvest: bool, test_survival: bool, look_at: int, show_menu: bool, test_taming: bool, test_fishing: bool, test_cheat: bool, test_skills: bool, test_death: bool) -> void:
	await get_tree().create_timer(delay).timeout
	if test_harvest:
		var best = null
		for node in resources:
			if node.stock > 0 and (best == null or node.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
				best = node
		player.global_position = best.global_position + Vector3(1.5, 0.5, 0.0)
		await get_tree().create_timer(0.5).timeout
		request_harvest(best.id)
		await get_tree().create_timer(1.0).timeout
		print("TEST harvest: inventory=%s stock_left=%d players=%d" % [player.inventory, best.stock, remote_players.size() + 1])
	if test_cheat:
		# Ask for things this character cannot pay for; nothing should come.
		request("craft", 2)
		request_place("floor", player.global_position + Vector3(3.0, 0.0, 0.0), 0.0)
		request("fish_done", "WASD")
		request("eat")
		await get_tree().create_timer(1.0).timeout
		print("TEST cheat: inventory=%s structures=%d" % [player.inventory, structures.size()])
	if test_death:
		await _test_death()
	elif look_region > 0:
		# `--region=N` stands at the nearest tree of that region's own tier.
		var tree = _nearest_resource(ResourceScript.Kind.TREE, look_region)
		var at: Vector3 = tree.global_position + Vector3(7.0, 0.0, 7.0)
		player.global_position = Vector3(at.x, terrain.height_at(at.x, at.z) + 0.6, at.z)
		await get_tree().create_timer(0.3).timeout
		player.look_at_point(tree.global_position + Vector3(0.0, 2.5, 0.0))
		await get_tree().create_timer(2.5).timeout
		var beast = nearest_threat(player.global_position, 400.0)
		print("TEST region: %s tree='%s' nearest_predator='%s' health=%.0f bite=%.0f" % [terrain.REGION_NAME[look_region], tree.label(), beast.creature_name(), beast.max_health(), beast.bite()])
	elif test_skills:
		await _test_skills()
	elif test_survival:
		await _test_survival()
	elif test_taming:
		await _test_taming()
	elif test_fishing:
		await _test_fishing()
	elif look_at >= 0:
		# `--look=deer|boar|wolf` stands beside the first animal of that kind.
		for c in creatures:
			if c.kind == look_at:
				c.posed = true
				c.gait = c.Gait.WALK if look_walk else c.Gait.IDLE
				var beside: Vector3 = c.global_position + c.global_transform.basis * Vector3(1.9, 0.0, -1.3)
				player.global_position = Vector3(beside.x, maxf(terrain.height_at(beside.x, beside.z), c.global_position.y - 0.4) + 0.3, beside.z)
				await get_tree().create_timer(0.6).timeout
				player.look_at_point(c.global_position + Vector3(0.0, 0.75, 0.0))
				await get_tree().create_timer(0.1).timeout
				break
	elif shot_path != "" and not structures.is_empty():
		var first: Node3D = structures.values()[0]
		var view: Vector3 = first.position + Vector3(5.5, 0.0, 8.5)
		view.y = maxf(terrain.height_at(view.x, view.z), first.position.y) + 1.2
		player.global_position = view
		player.look_at_point(first.position + Vector3(1.5, 1.7, 0.0))
		await get_tree().create_timer(0.4).timeout
	elif shot_path != "" and not remote_players.is_empty():
		var other: Node3D = remote_players.values()[0]
		player.look_at_point(other.global_position + Vector3(0.0, 1.2, 0.0))
		await get_tree().create_timer(0.3).timeout
	if show_menu:
		request("test_set", {"Wood": 9, "Stone": 3, "Fiber": 4})
		await get_tree().create_timer(0.3).timeout
		hud.toggle_menu()
		await get_tree().create_timer(0.3).timeout
	if shot_path != "":
		var alive: int = 0
		for c in creatures:
			if c.is_alive():
				alive += 1
		var tame: int = 0
		for c in creatures:
			if c.is_tame():
				tame += 1
		print("TEST state: players=%d names=%s structures=%d creatures_alive=%d/%d tame=%d raining=%s warmth=%.1f sheltered=%s" % [remote_players.size() + 1, player_names.values(), structures.size(), alive, creatures.size(), tame, raining, player.warmth, player.sheltered])
		var stored := {}
		for node in structures.values():
			if node.kind == "chest":
				stored = node.items
		print("TEST storage: bags=%d chest=%s weight=%.0f/%d overloaded=%s wear=%s" % [bags.size(), stored, player.carried_weight, int(Items.carry_limit(player.inventory)), player.overloaded(), player.wear])
		print("TEST character: day=%d health=%.0f hunger=%.0f inventory=%s at=%s" % [day, player.health, player.hunger, player.inventory, player.global_position.round()])
		var levels := PackedStringArray()
		for skill in Skills.NAMES:
			if int(player.skills.get(skill, 0)) > 0:
				levels.append("%s %d (%d xp)" % [skill, Skills.level_of(player.skills, skill), player.skills[skill]])
		print("TEST skills: %s" % ", ".join(levels))
		var by_tier := [0, 0, 0, 0, 0, 0]
		for c in creatures:
			by_tier[c.tier] += 1
		print("TEST world: region=%s facing=%s animals_by_region=%s resources=%d fps=%d draw_calls=%d frame_ms=%.1f" % [terrain.REGION_NAME[maxi(player.region, 1)], player.heading(), by_tier.slice(1), resources.size(), Performance.get_monitor(Performance.TIME_FPS), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
		var playing: Array = []
		for node in find_children("*", "", true, false):
			if (node is AudioStreamPlayer or node is AudioStreamPlayer3D) and node.playing and not node.stream_paused:
				for sound in Sounds.cache:
					if Sounds.cache[sound] == node.stream:
						playing.append("%s %.0fdB" % [sound, node.volume_db])
		print("TEST sound: muted=%s playing=%s" % [AudioServer.is_bus_mute(0), playing])
		get_viewport().get_texture().get_image().save_png(shot_path)
		save_world()
		get_tree().quit()


func _test_survival() -> void:
	request("test_set", {"Wood": 90, "Stone": 90, "Fiber": 90, "Hide": 8})
	await get_tree().create_timer(0.4).timeout
	for i in Items.RECIPES.size():
		player.craft(i)
		await get_tree().create_timer(0.15).timeout
	print("TEST craft: inventory=%s damage=%.0f" % [player.inventory, player.attack_damage()])

	# Stand next to a wolf that is on its own, let it bite, then fight back.
	# (Beside a pack the test player is dead before the fight is over.)
	var wolf = null
	var fewest := 999
	for c in creatures:
		if c.kind == CreatureScript.Kind.WOLF and c.is_alive():
			# The weakest first, and of those the loneliest.
			var pack: int = c.tier * 100
			for other in creatures:
				if other != c and other.kind == CreatureScript.Kind.WOLF and other.is_alive() and other.global_position.distance_to(c.global_position) < 40.0:
					pack += 1
			if pack < fewest:
				fewest = pack
				wolf = c
	player.global_position = wolf.global_position + Vector3(1.3, 0.4, 0.0)
	await get_tree().create_timer(2.5).timeout
	var health_after_bites: float = player.health
	# The bites are counted; now patch the test player up, so that a second
	# wolf running in does not end the test before the house is built.
	_char(1)["health"] = 100.0
	for i in 6:
		player.global_position = wolf.global_position + Vector3(1.3, 0.4, 0.0)
		request_attack(wolf.index)
		await get_tree().create_timer(0.3).timeout
	print("TEST combat: wolf_alive=%s wolf_health=%.0f player_health_after_bites=%.0f inventory=%s" % [wolf.is_alive(), wolf.health, health_after_bites, player.inventory])

	# A two-square house with a doorway, a bed inside, and a fire outside.
	var g: float = StructureScript.GRID
	var camp: Vector3 = _test_camp()
	var x0: float = roundf(camp.x / g) * g
	var z0: float = roundf(camp.z / g) * g
	player.global_position = Vector3(x0 + 1.5, terrain.height_at(x0 + 1.5, z0 + 5.0) + 0.6, z0 + 5.0)
	await get_tree().create_timer(0.4).timeout
	var half: float = g * 0.5
	var plan := [
		["floor", x0, z0, 0.0], ["floor", x0 + g, z0, 0.0],
		["wall", x0, z0 - half, 0.0], ["wall", x0 + g, z0 - half, 0.0],
		["doorway", x0, z0 + half, 0.0], ["wall", x0 + g, z0 + half, 0.0],
		["wall", x0 - half, z0, PI * 0.5], ["wall", x0 + g + half, z0, PI * 0.5],
		["roof", x0, z0, PI * 0.5], ["roof", x0 + g, z0, PI * 0.5],
	]
	for entry in plan:
		var pos := Vector3(entry[1], 0.0, entry[2])
		pos.y = build_level(pos)
		player.build_piece(entry[0], pos, entry[3])
		await get_tree().create_timer(0.15).timeout
	var level: float = build_level(Vector3(x0, 0.0, z0))
	player.build_piece("bed", Vector3(x0 + g + 0.6, level, z0 - 0.3), 0.0)
	player.build_piece("campfire", Vector3(x0 - 0.5, terrain.height_at(x0 - 0.5, z0 + 4.5), z0 + 4.5), 0.0)
	await get_tree().create_timer(0.5).timeout
	print("TEST build: structures=%d inventory=%s near_fire=%s" % [structures.size(), player.inventory, near_fire(player.global_position, 8.0)])

	player.global_position = Vector3(x0 + 5.5, maxf(terrain.height_at(x0 + 5.5, z0 + 8.5), level) + 1.2, z0 + 8.5)
	player.look_at_point(Vector3(x0 + 1.5, level + 1.7, z0))
	await get_tree().create_timer(0.5).timeout


## `--test-taming` feeds the nearest wolf until it is tame, checks that it
## follows, tells it to stay, and checks that a deer lets a slow player near.
func _test_taming() -> void:
	request("test_set", {"Raw Meat": 6, "Berries": 6})
	await get_tree().create_timer(0.4).timeout
	var wolf = null
	for c in creatures:
		if c.kind == CreatureScript.Kind.WOLF and c.is_alive():
			if wolf == null or c.global_position.distance_to(player.global_position) < wolf.global_position.distance_to(player.global_position):
				wolf = c
	player.global_position = wolf.global_position + Vector3(1.6, 0.4, 0.0)
	await get_tree().create_timer(0.4).timeout
	for i in 4:
		if wolf.is_tame():
			break
		player.global_position = wolf.global_position + Vector3(1.6, 0.4, 0.0)
		request_feed(wolf.index)
		await get_tree().create_timer(CreatureScript.CHEW_SECONDS + 0.3).timeout
	print("TEST tame: owner=%d me=%d label='%s' health=%.0f meat_left=%d" % [wolf.owner_id, multiplayer.get_unique_id(), wolf.label.text, player.health, player.inventory["Raw Meat"]])

	# Walk off; it should come along. The rest of its pack is still wild and
	# still bites, so the test player is patched up before each part.
	_char(1)["health"] = 100.0
	player.global_position += Vector3(14.0, 0.0, 0.0)
	player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 0.6
	await get_tree().create_timer(4.0).timeout
	var follow_gap: float = wolf.global_position.distance_to(player.global_position)
	var health_after_walk: float = player.health
	_char(1)["health"] = 100.0
	request_command(wolf.index)
	await get_tree().create_timer(0.5).timeout
	var wolf_at: Vector3 = wolf.global_position
	player.global_position += Vector3(0.0, 0.0, 10.0)
	player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 0.6
	await get_tree().create_timer(3.0).timeout
	print("TEST follow: gap_after_follow=%.1f health_after_walk=%.0f staying=%s moved_while_staying=%.1f" % [follow_gap, health_after_walk, wolf.staying, wolf.global_position.distance_to(wolf_at)])
	request_command(wolf.index)
	await get_tree().create_timer(2.5).timeout
	player.look_at_point(wolf.global_position + Vector3(0.0, 0.7, 0.0))
	await get_tree().create_timer(0.3).timeout


## `--test-fishing` crafts a rod, stands on the shore, lands one fish, loses
## one to a wrong key, and leaves a third on the line for the screenshot.
func _test_fishing() -> void:
	request("test_set", {"Wood": 5, "Fiber": 5})
	await get_tree().create_timer(0.4).timeout
	for i in Items.RECIPES.size():
		if Items.RECIPES[i]["item"] == "Fishing Rod":
			player.craft(i)
	await get_tree().create_timer(0.3).timeout

	# Walk outwards from the start until there is water, then step back.
	var water := Vector3.ZERO
	var land := Vector3.ZERO
	for r in range(6, 200, 2):
		for a in 24:
			var p := Vector3(spawn.x + cos(a * TAU / 24.0) * r, 0.0, spawn.z + sin(a * TAU / 24.0) * r)
			if water == Vector3.ZERO and terrain.height_at(p.x, p.z) < -0.9:
				water = p
				var back: Vector3 = (spawn - p).normalized()
				back.y = 0.0
				for step in 40:
					land = p + back * step * 0.5
					if terrain.height_at(land.x, land.z) > 0.25:
						break
	player.global_position = Vector3(land.x, terrain.height_at(land.x, land.z) + 0.3, land.z)
	await get_tree().create_timer(0.5).timeout
	player.look_at_point(Vector3(water.x, terrain.water_level, water.z))
	await get_tree().create_timer(0.3).timeout
	var cast = player._cast_point()
	print("TEST fishing: rod=%d can_cast=%s distance=%.1f" % [player.count("Fishing Rod"), cast != null, land.distance_to(water)])
	if cast == null:
		cast = water

	for attempt in 3:
		player.start_fishing(cast)
		request("cast", cast)
		request("test_bite")
		await get_tree().create_timer(0.9).timeout
		var keys: Array = player.fish_keys.duplicate()
		if attempt == 0:
			for key in keys:
				player.fish_press(key)
			await get_tree().create_timer(0.4).timeout
			print("TEST catch: keys=%s limit=%.1fs inventory=%s" % ["".join(keys), player.fish_limit, player.inventory])
		elif attempt == 1:
			var wrong: String = "W" if keys[0] != "W" else "A"
			player.fish_press(wrong)
			print("TEST wrong key: fishing=%d message='%s'" % [player.fishing, player.message])
		else:
			player.fish_press(keys[0])
			player.fish_press(keys[1])
			await get_tree().create_timer(0.3).timeout


## `--test-market` checks the towns, the safe zone, selling to the town,
## offers, and the bank, with one player.
func _test_market(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var names := PackedStringArray()
	for town in towns:
		names.append("%s at %s in %s" % [town.town_name, town.position.round(), terrain.REGION_NAME[terrain.region_at(town.position.x, town.position.z)]])
	print("TEST towns: %s; spawn is %.0f m from the first" % ["; ".join(names), spawn.distance_to(towns[0].position)])

	var town = towns[0]
	request("test_set", {"Wood": 50, "Stone": 20, "Copper Ore": 4, "Stone Axe": 1})
	player.global_position = town.exchange.global_position + Vector3(0.0, 0.6, -2.0)
	await get_tree().create_timer(0.5).timeout
	var before: float = player.health
	damage_player(multiplayer.get_unique_id(), 20.0, "Wolf")
	player.build_piece("campfire", player.global_position + Vector3(2.0, -0.6, 0.0), 0.0)
	await get_tree().create_timer(0.4).timeout
	print("TEST safe: in_town='%s' health_change=%.0f structures=%d message='%s'" % [player.town, player.health - before, structures.size(), player.message])

	request("exchange_open")
	request("town_sell", ["Wood", 10])
	request("town_sell", ["Copper Ore", 4])
	request("town_sell", ["Stone Axe", 1])
	request("offer", ["sell", "Stone", 12, 5])
	request("offer", ["buy", "Hardwood", 3, 6])
	request("offer", ["buy", "Elderwood", 99, 999])
	await get_tree().create_timer(0.5).timeout
	print("TEST exchange: inventory=%s offers=%s message='%s'" % [player.inventory, hud.market.state["mine"], player.message])
	if shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path)
	request("offer_cancel", hud.market.state["mine"][0][0])
	await get_tree().create_timer(0.4).timeout
	print("TEST cancelled: inventory=%s offers=%d" % [player.inventory, hud.market.state["mine"].size()])
	hud.toggle_menu()

	player.global_position = town.bank.global_position + Vector3(0.0, 0.6, -3.0)
	await get_tree().create_timer(0.5).timeout
	request("chest_open", -1)
	request("chest_put", [-1, "Coins", 20])
	request("chest_put", [-1, "Stone Axe", 1])
	await get_tree().create_timer(0.4).timeout
	request("test_die")
	await get_tree().create_timer(0.6).timeout
	print("TEST bank: carried=%s banked=%s bags=%d" % [player.inventory, _char(multiplayer.get_unique_id())["bank"] if is_host else hud.chest_items, bags.size()])
	player.global_position = spawn + Vector3(0.0, 0.5, 60.0 if false else -45.0)
	await get_tree().create_timer(0.6).timeout
	before = player.health
	damage_player(multiplayer.get_unique_id(), 20.0, "Wolf")
	await get_tree().create_timer(0.3).timeout
	print("TEST outside: in_town='%s' health_change=%.0f" % [player.town, player.health - before])
	save_world()
	get_tree().quit()


## `--test-trade` is run by a host and a client together: one sells at the
## exchange, the other buys, and then they swap goods hand to hand.
func _test_trade(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(1.0).timeout
	var town = towns[0]
	var side: float = -1.0 if is_host else 1.0
	request("test_set", {"Stone": 30} if is_host else {"Coins": 100, "Wood": 5})
	player.global_position = town.exchange.global_position + Vector3(side, 0.6, -2.0)
	await get_tree().create_timer(1.5 if is_host else 3.0).timeout
	request("exchange_open")
	if is_host:
		request("offer", ["sell", "Stone", 10, 4])
	else:
		request("offer", ["buy", "Stone", 6, 5])
	await get_tree().create_timer(3.0 if is_host else 1.5).timeout
	request("collect")
	await get_tree().create_timer(0.5).timeout
	print("TEST exchange: inventory=%s offers=%s last_stone=%s" % [player.inventory, hud.market.state["mine"], hud.market.state["book"].get("Stone", {})])
	hud.toggle_menu()

	await get_tree().create_timer(0.5 if is_host else 1.0).timeout
	request("trade_ask")
	await get_tree().create_timer(2.0 if is_host else 1.5).timeout
	request("trade_add", ["Stone", 5] if is_host else ["Wood", 5])
	request("trade_add", ["Stone", 999] if is_host else ["Coins", -3])
	await get_tree().create_timer(1.5).timeout
	print("TEST trade offers: %s" % hud.market.trade_state)
	if shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path)
	request("trade_ok")
	await get_tree().create_timer(2.0).timeout
	print("TEST traded: inventory=%s message='%s' trade_open=%s" % [player.inventory, player.message, hud.market.trade.visible])
	await get_tree().create_timer(1.0 if is_host else 0.2).timeout
	get_tree().quit()


## Level ground for a town hall, about `far` metres from a place.
func _test_site(from: Vector3, far: float) -> Vector3:
	for ring in 10:
		for step in 16:
			var a: float = step * TAU / 16.0
			var at: Vector3 = from + Vector3(cos(a), 0.0, sin(a)) * (far + ring * 10.0)
			at.y = terrain.height_at(at.x, at.z)
			if at.y > 1.5 and at.y < 12.0 and site_problem("townhall", at, 0) == "":
				return at
	return from


func _test_go(at: Vector3) -> void:
	player.global_position = Vector3(at.x, terrain.height_at(at.x, at.z) + 0.8, at.z)
	player.velocity = Vector3.ZERO


## `--test-civ` founds a civilization with one player, raises its level,
## claims more land, misses its upkeep, and takes the hall down.
func _test_civ(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	request("test_set", {"Wood": 200, "Stone": 150, "Coins": 500, "Iron Bar": 10})
	var site: Vector3 = _test_site(towns[0].position, 100.0)
	print("TEST site: %.0f m from %s; beside the town: '%s'" % [site.distance_to(towns[0].position), towns[0].town_name, site_problem("townhall", towns[0].position + Vector3(45.0, 0.0, 0.0), 0)])
	_test_go(site + Vector3(0.0, 0.0, 7.0))
	await get_tree().create_timer(0.5).timeout
	request_place("outpost", site, 0.0)
	await get_tree().create_timer(0.3).timeout
	print("TEST outpost with no civilization: structures=%d message='%s'" % [structures.size(), player.message])
	request_place("townhall", site, 0.0)
	await get_tree().create_timer(0.5).timeout
	var hall: int = structures.keys()[0]
	print("TEST founded: %s message='%s' land='%s'" % [civ_public["civs"], player.message, claim_at(player.global_position).get("name", "")])
	request("civ_open")
	request("civ_name", "Northwatch")
	request("civ_color", 1)
	request("civ_give", ["Coins", 350])
	request("civ_give", ["Iron Bar", 10])
	await get_tree().create_timer(0.5).timeout
	print("TEST given: %s  inventory=%s" % [hud.civ.state, player.inventory])
	hud.toggle_menu()

	_test_go(site + Vector3(160.0, 0.0, 6.0))
	await get_tree().create_timer(0.4).timeout
	request_place("outpost", site + Vector3(160.0, 0.0, 0.0), 0.0)
	await get_tree().create_timer(0.3).timeout
	print("TEST far outpost: message='%s'" % player.message)
	_test_go(site + Vector3(58.0, 0.0, 6.0))
	await get_tree().create_timer(0.4).timeout
	request_place("outpost", site + Vector3(58.0, 0.0, 0.0), 0.0)
	await get_tree().create_timer(0.4).timeout
	print("TEST outpost: claims=%s land_here='%s'" % [civ_public["civs"][0]["claims"], claim_at(player.global_position).get("name", "")])
	_test_go(site + Vector3(5.0, 0.0, -11.0))
	await get_tree().create_timer(0.4).timeout
	player.look_at_point(site + Vector3(0.0, 3.2, 0.0))
	if shot_path != "":
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "-hall.png"))
	request("civ_open")
	await get_tree().create_timer(0.6).timeout
	if shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path)
	hud.toggle_menu()
	hud.civ.toggle_map()
	await get_tree().create_timer(0.8).timeout
	if shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "-map.png"))
	hud.toggle_menu()

	request("test_day", 6)
	await get_tree().create_timer(0.5).timeout
	print("TEST upkeep paid: coins=%d unpaid=%d message='%s'" % [hud.civ.state["coins"], hud.civ.state["unpaid"], player.message])
	if is_host:
		civ.civs.values()[0]["coins"] = 0
		for i in 2:
			request("test_day", 6)
			await get_tree().create_timer(0.5).timeout
		print("TEST lapsed: unpaid=%d lapsed=%s land='%s' message='%s'" % [hud.civ.state["unpaid"], civ_public["civs"][0]["lapsed"], claim_at(player.global_position).get("name", ""), player.message])
		request("civ_give", ["Coins", 60])
		await get_tree().create_timer(0.5).timeout
		print("TEST paid late: coins=%d unpaid=%d land='%s'" % [hud.civ.state["coins"], hud.civ.state["unpaid"], claim_at(player.global_position).get("name", "")])
	request_remove(hall)
	await get_tree().create_timer(0.6).timeout
	print("TEST hall down: civs=%d my_civ=%d bags=%d structures=%d message='%s'" % [civ_public["civs"].size(), my_civ(), bags.size(), structures.size(), player.message])
	save_world()
	get_tree().quit()


## `--test-civs` is run by a host and a client together: one founds a town
## and takes the other in; the other leaves, founds its own, is kept off
## the first one's land, and the two ally.
func _test_civs(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	var began: int = Time.get_ticks_msec()
	var until := func(t: float) -> void:
		await get_tree().create_timer(maxf(t - (Time.get_ticks_msec() - began) / 1000.0, 0.05)).timeout
	var other: int = remote_players.keys()[0]
	await until.call(1.0)
	request("test_set", {"Wood": 200, "Stone": 150, "Coins": 300})
	var site: Vector3 = _test_site(towns[0].position, 100.0)
	_test_go(site + Vector3(0.0 if is_host else 3.0, 0.0, 7.0))
	await until.call(2.5)
	if is_host:
		request_place("townhall", site, 0.0)
	await until.call(4.0)
	if is_host:
		request("civ_open")
		request("civ_name", "Northwatch")
		request("civ_invite", other)
	await until.call(5.5)
	if not is_host:
		request("civ_open")
		await get_tree().create_timer(0.4).timeout
		print("TEST invited: %s message='%s'" % [hud.civ.state["invites"], player.message])
		request("civ_join", hud.civ.state["invites"][0][0])
	await until.call(7.0)
	if is_host:
		for m in hud.civ.state["members"]:
			if not m[4]:
				request("civ_rank", [m[0], 1])
		request_place("chest", site + Vector3(5.0, 0.0, 6.0), 0.0)
	else:
		request_place("floor", site + Vector3(9.0, 0.0, 9.0), 0.0)
	await until.call(8.5)
	print("TEST together: my_civ=%d rank=%s members=%s structures=%d land='%s' tag='%s'" % [my_civ(), hud.civ.state.get("rank"), hud.civ.state.get("members"), structures.size(), claim_at(player.global_position).get("name", ""), remote_players[other].label.text.replace("\n", " / ")])
	if not is_host:
		request("civ_leave")
	await until.call(10.0)
	var second: Vector3 = _test_site(site, 135.0)
	if not is_host:
		_test_go(second + Vector3(0.0, 0.0, 7.0))
	await until.call(11.0)
	if not is_host:
		request_place("townhall", second, 0.0)
	await until.call(12.5)
	if not is_host:
		print("TEST second town: %.0f m away, civs=%d my_civ=%d" % [second.distance_to(site), civ_public["civs"].size(), my_civ()])
		_test_go(site + Vector3(3.0, 0.0, 7.0))
	await until.call(13.5)
	if not is_host:
		var before: int = structures.size()
		request_place("floor", site + Vector3(12.0, 0.0, 9.0), 0.0)
		await get_tree().create_timer(0.4).timeout
		var said: String = player.message
		for id in structures:
			if structures[id].kind == "chest":
				request("chest_open", id)
			if structures[id].kind == "townhall" and structures[id].position.distance_to(site) < 1.0:
				request_remove(id)
		await get_tree().create_timer(0.4).timeout
		print("TEST kept out: built=%d message='%s' then '%s' chest_open=%s" % [structures.size() - before, said, player.message, hud.chest_panel.visible])
	await until.call(15.0)
	var theirs: int = 0
	for entry in civ_public["civs"]:
		if entry["id"] != my_civ():
			theirs = entry["id"]
	if is_host:
		request("civ_give", ["Coins", 150])
		request("civ_rel", [theirs, "ally"])
	await until.call(16.5)
	if not is_host:
		request("civ_open")
		await get_tree().create_timer(0.3).timeout
		print("TEST offer: asks=%s" % [hud.civ.state["asks"]])
		request("civ_rel", [theirs, "ally"])
	await until.call(18.0)
	print("TEST allied: relations=%s civs=%s message='%s'" % [civ_public["rel"], civ_public["civs"].map(func(e): return e["name"]), player.message])
	if is_host:
		_test_go((site + second) * 0.5)
		hud.civ.toggle_map()
		await get_tree().create_timer(0.8).timeout
		if shot_path != "":
			get_viewport().get_texture().get_image().save_png(shot_path)
		request("civ_rel", [theirs, "war"])
	await until.call(19.5)
	print("TEST war: relations=%s message='%s'" % [civ_public["rel"], player.message])
	await get_tree().create_timer(1.5 if is_host else 0.2).timeout
	get_tree().quit()


## `--test-seen` is run by a host and a client together: each holds
## something and strikes, and each reports what it saw the other do. The host
## holds a sword and the client a torch, after dark.
func _test_seen(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	var other: int = remote_players.keys()[0]
	var theirs = remote_players[other]
	await get_tree().create_timer(1.0).timeout
	var empty: String = theirs.shown
	if is_host:
		request("test_time", 23.5)
	else:
		player.global_position += Vector3(3.0, 0.0, 0.0)
		player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 0.6
	request("test_set", {"Iron Sword": 1, "Torch": 1, "Stone Axe": 1})
	await get_tree().create_timer(1.5).timeout
	# Nothing was chosen yet, so each shows the best thing carried.
	var unchosen: String = theirs.shown
	var want: String = "Iron Sword" if is_host else "Torch"
	while player.held != want:
		player.cycle_held(1)
	await get_tree().create_timer(1.0).timeout
	for i in 3:
		player._swing()
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(1.0).timeout
	player.look_at_point(theirs.global_position + Vector3(0.0, 1.3, 0.0))
	await get_tree().create_timer(0.5).timeout
	print("TEST seen: before='%s' unchosen='%s' now='%s' lit=%s swings=%d apart=%.1f" % [empty, unchosen, theirs.shown, theirs.glow != null, theirs.swings, theirs.global_position.distance_to(player.global_position)])
	if shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path)
	# Emptying the pack empties the hand that others see.
	request("test_set", {})
	await get_tree().create_timer(1.5).timeout
	print("TEST seen after losing it: now='%s' lit=%s" % [theirs.shown, theirs.glow != null])
	if is_host:
		# Let the client finish before the game it is in goes away.
		await get_tree().create_timer(3.0).timeout
	get_tree().quit()


## `--test-war` is run by a host and a client together: blows, blocking and
## arrows in the wild, land where nobody may fight, a declared war, a town
## hall broken down, and the spoils.
func _test_war(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	var began: int = Time.get_ticks_msec()
	var until := func(t: float) -> void:
		await get_tree().create_timer(maxf(t - (Time.get_ticks_msec() - began) / 1000.0, 0.05)).timeout
	var other: int = remote_players.keys()[0]
	var me: int = multiplayer.get_unique_id()
	await until.call(1.0)
	request("test_set", {"Wood": 200, "Stone": 150, "Coins": 300, "Spear": 1, "Bow": 1, "Arrow": 10, "Stone Axe": 1, "Battering Ram": 1, "Copper Armor": 1})
	if is_host:
		request("test_time", 13.0)
	var site: Vector3 = _test_site(towns[0].position, 100.0)
	var wild: Vector3 = site + Vector3(0.0, 0.0, 12.0)
	_test_go(wild + Vector3(-1.2 if is_host else 1.2, 0.0, 0.0))
	await until.call(2.5)
	if is_host:
		request("hit", other)
	await until.call(3.5)
	if is_host:
		print("TEST newcomer: message='%s'" % player.message)
	else:
		print("TEST newcomer: health=%.0f" % player.health)
	request("test_born")
	await until.call(4.5)
	if is_host:
		request("hit", other)
	await until.call(5.5)
	if not is_host:
		print("TEST blow: health=%.0f message='%s' armor_uses=%s" % [player.health, player.message, player.wear.get("Copper Armor")])
		player.look_at_point(remote_players[other].global_position + Vector3(0.0, 1.5, 0.0))
		player._block(true)
	await until.call(6.5)
	var before: float = player.health
	if is_host:
		request("hit", other)
	await until.call(7.5)
	if not is_host:
		print("TEST blocked: health_change=%.0f stamina=%.0f message='%s'" % [player.health - before, player.stamina, player.message])
		player._block(false)
	else:
		_test_go(wild + Vector3(-9.0, 0.0, 0.0))
	await until.call(8.0)
	before = player.health
	await until.call(8.7)
	if is_host:
		var aim: Vector3 = remote_players[other].global_position + Vector3(0.0, 1.0, 0.0) - (player.global_position + Vector3(0.0, 1.55, 0.0))
		request("shoot", aim.normalized())
	await until.call(9.5)
	if is_host:
		print("TEST arrow loosed: arrows=%d stamina=%.0f" % [player.count("Arrow"), player.stamina])
		_test_go(site + Vector3(0.0, 0.0, 7.0))
	else:
		print("TEST arrow: health_change=%.0f message='%s'" % [player.health - before, player.message])
	await until.call(10.5)
	var second: Vector3 = _test_site(site, 135.0)
	if is_host:
		request_place("townhall", site, 0.0)
	else:
		_test_go(second + Vector3(0.0, 0.0, 7.0))
	await until.call(11.5)
	if not is_host:
		request_place("townhall", second, 0.0)
	await until.call(12.5)
	request("civ_give", ["Coins", 200])
	if not is_host:
		_test_go(site + Vector3(1.5, 0.0, 7.0))
	await until.call(14.0)
	var theirs: int = 0
	for entry in civ_public["civs"]:
		if entry["id"] != my_civ():
			theirs = entry["id"]
	var hall: int = -1
	for id in structures:
		if structures[id].kind == "townhall" and structures[id].position.distance_to(site) < 1.0:
			hall = id
	if is_host:
		request("hit", other)
	else:
		request("civ_rel", [theirs, "war"])
	await until.call(15.0)
	print("TEST peace on claimed land: message='%s' health=%.0f" % [player.message, player.health])
	if is_host:
		request("test_day", 4)
	await until.call(16.0)
	if not is_host:
		request("civ_rel", [theirs, "war"])
	await until.call(17.0)
	if not is_host:
		request("civ_open")
		request_remove(hall)
	await until.call(18.0)
	print("TEST declared: relation='%s' message='%s' hall=%.0f" % [relation_text(theirs, my_civ()), player.message, structures[hall].health])
	if not is_host:
		print("TEST war chest: treasury=%d" % hud.civ.state["coins"])
		hud.toggle_menu()
	if is_host:
		request("test_day", 1)
	await until.call(19.5)
	print("TEST begun: relation='%s' message='%s'" % [relation_text(theirs, my_civ()), player.message])
	before = player.health
	if is_host:
		request("hit", other)
	else:
		for i in 3:
			request_remove(hall)
			await get_tree().create_timer(1.1).timeout
	await until.call(23.5)
	if is_host:
		print("TEST siege: hall=%.0f of %.0f" % [structures[hall].health, structures[hall].max_health()])
		if shot_path != "":
			hud.civ.toggle_map()
			await get_tree().create_timer(0.6).timeout
			get_viewport().get_texture().get_image().save_png(shot_path)
			hud.toggle_menu()
		structures[hall].health = 100.0
	else:
		print("TEST fight on claimed land in a war: health_change=%.0f message='%s'" % [player.health - before, player.message])
	await until.call(25.0)
	if not is_host:
		request_remove(hall)
	await until.call(26.5)
	request("civ_open")
	await get_tree().create_timer(0.5).timeout
	print("TEST fallen: civs=%s my_civ=%d treasury=%s bags=%d halls=%d message='%s'" % [civ_public["civs"].map(func(e): return e["name"]), my_civ(), hud.civ.state.get("coins"), bags.size(), structures.values().filter(func(n): return n.kind == "townhall").size(), player.message])
	await get_tree().create_timer(1.5 if is_host else 0.2).timeout
	get_tree().quit()


## `--test-bow` makes arrows and shoots the nearest deer.
func _test_bow() -> void:
	await get_tree().create_timer(2.0).timeout
	request("test_set", {"Wood": 10, "Stone": 10, "Fiber": 20})
	for i in Items.RECIPES.size():
		if Items.RECIPES[i]["item"] in ["Bow", "Arrow"]:
			request("craft", i)
	await get_tree().create_timer(0.4).timeout
	print("TEST made: %s" % player.inventory)
	var deer = null
	for animal in creatures:
		if animal.kind == CreatureScript.Kind.DEER and (deer == null or animal.global_position.distance_to(player.global_position) < deer.global_position.distance_to(player.global_position)):
			deer = animal
	var shots := 0
	while deer.is_alive() and shots < 6:
		var at: Vector3 = deer.global_position
		player.global_position = Vector3(at.x + 9.0, terrain.height_at(at.x + 9.0, at.z) + 0.6, at.z)
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(0.15).timeout
		var aim: Vector3 = deer.global_position + Vector3(0.0, 0.7, 0.0) - (player.global_position + Vector3(0.0, 1.55, 0.0))
		request("shoot", aim.normalized())
		shots += 1
		await get_tree().create_timer(1.0).timeout
		print("TEST shot %d: deer_health=%.0f of %.0f arrows=%d stamina=%.0f" % [shots, deer.health, deer.max_health(), player.count("Arrow"), player.stamina])
	print("TEST hunted: alive=%s inventory=%s bow_uses=%s skills=%s" % [deer.is_alive(), player.inventory, player.wear.get("Bow"), player.skills])
	get_tree().quit()


## `--test-skin`: kill a deer, skin the body, tan the hides, make a pack,
## and scroll the open menu with the wheel.
func _test_skin(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	request("test_set", {"Spear": 1})
	var deer = null
	for animal in creatures:
		if animal.kind == CreatureScript.Kind.DEER and (deer == null or animal.global_position.distance_to(player.global_position) < deer.global_position.distance_to(player.global_position)):
			deer = animal
	deer.posed = true
	var at: Vector3 = deer.global_position
	player.global_position = Vector3(at.x + 1.8, at.y + 0.3, at.z)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.5).timeout
	var blows := 0
	while deer.is_alive() and blows < 12:
		request_attack(deer.index)
		blows += 1
		await get_tree().create_timer(0.5).timeout
	deer.posed = false
	player.look_at_point(deer.global_position + Vector3(0.0, 0.4, 0.0))
	await get_tree().create_timer(0.6).timeout
	print("TEST killed: blows=%d body=%s solid=%s inventory=%s prompt='%s'" % [blows, deer.gait == CreatureScript.Gait.DEAD, not deer.shape.disabled, player.inventory, player.prompt.replace("\n", " / ")])
	if shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "-body.png"))
	request_attack(deer.index)
	await get_tree().create_timer(0.3).timeout
	request("skin", deer.index)
	await get_tree().create_timer(0.4).timeout
	print("TEST skinned: gone=%s shown=%s inventory=%s skinning_xp=%s message='%s'" % [deer.gait == CreatureScript.Gait.GONE, deer.visible, player.inventory, player.skills.get("Skinning", 0), player.message])
	request("skin", deer.index)
	await get_tree().create_timer(0.3).timeout
	print("TEST skinned twice: hides=%d" % player.count("Hide"))
	request("test_set", {"Spear": 1, "Hide": 9, "Wood": 6, "Fiber": 10})
	var leather := -1
	var pack := -1
	for i in Items.RECIPES.size():
		if Items.RECIPES[i]["item"] == "Leather":
			leather = i
		elif Items.RECIPES[i]["item"] == "Leather Pack":
			pack = i
	request("craft", leather)
	await get_tree().create_timer(0.3).timeout
	print("TEST no rack: leather=%d message='%s'" % [player.count("Leather"), player.message])
	var here: Vector3 = player.global_position
	player.build_piece("rack", Vector3(here.x + 2.0, terrain.height_at(here.x + 2.0, here.z), here.z), 0.0)
	await get_tree().create_timer(0.4).timeout
	for i in 4:
		request("craft", leather)
	await get_tree().create_timer(0.4).timeout
	print("TEST tanned: structures=%d leather=%d hides=%d skinning_xp=%s limit=%.0f" % [structures.size(), player.count("Leather"), player.count("Hide"), player.skills.get("Skinning", 0), Items.carry_limit(player.inventory)])
	request("craft", pack)
	await get_tree().create_timer(0.4).timeout
	print("TEST pack: owned=%d limit=%.0f crafting_xp=%s skinning_xp=%s" % [player.count("Leather Pack"), Items.carry_limit(player.inventory), player.skills.get("Crafting", 0), player.skills.get("Skinning", 0)])
	if shot_path != "":
		player.global_position = Vector3(here.x + 2.6, terrain.height_at(here.x + 2.6, here.z + 3.0) + 0.3, here.z + 3.0)
		player.look_at_point(Vector3(here.x + 2.0, terrain.height_at(here.x + 2.0, here.z) + 1.0, here.z))
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png(shot_path)
	# The wheel scrolls the open menu instead of closing it.
	player.hud.toggle_menu()
	await get_tree().create_timer(0.3).timeout
	var lists: Array = player.hud.menu.find_children("*", "ScrollContainer", true, false)
	var before: Array = []
	for list in lists:
		before.append(list.scroll_vertical if list.is_visible_in_tree() else -1)
	for i in 3:
		var turn := InputEventMouseButton.new()
		turn.button_index = MOUSE_BUTTON_WHEEL_DOWN
		turn.pressed = true
		turn.position = Vector2(20.0, 20.0)
		Input.parse_input_event(turn)
	await get_tree().create_timer(0.3).timeout
	var after: Array = []
	for list in lists:
		after.append(list.scroll_vertical if list.is_visible_in_tree() else -1)
	print("TEST wheel in menu: open=%s scroll before=%s after=%s" % [player.hud.menu_open, before, after])
	get_tree().quit()


func _recipe(item: String) -> int:
	for i in Items.RECIPES.size():
		if Items.RECIPES[i]["item"] == item:
			return i
	return -1


## `--test-items`: the knife, waterskin, salve, stew, dried meat, fur coat,
## shield, sword and torch, and the view from behind the shoulder.
func _test_items(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var camp: Vector3 = _test_camp()
	player.global_position = camp + Vector3(0.0, 0.5, 0.0)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.5).timeout
	request("test_set", {"Wood": 40, "Stone": 20, "Fiber": 40, "Leather": 8, "Hide": 6, "Berries": 9, "Cooked Meat": 2, "Raw Meat": 2, "Bandage": 1})
	await get_tree().create_timer(0.3).timeout
	for item in ["Knife", "Torch", "Wooden Shield", "Fur Coat", "Waterskin", "Salve", "Stew", "Dried Meat"]:
		request("craft", _recipe(item))
	await get_tree().create_timer(0.4).timeout
	print("TEST made by hand: %s; stew=%d dried=%d message='%s'" % [["Knife", "Torch", "Wooden Shield", "Fur Coat", "Waterskin", "Salve"].map(func(i): return player.count(i)), player.count("Stew"), player.count("Dried Meat"), player.message])
	player.build_piece("campfire", Vector3(camp.x + 2.5, terrain.height_at(camp.x + 2.5, camp.z), camp.z), 0.0)
	player.build_piece("rack", Vector3(camp.x - 2.5, terrain.height_at(camp.x - 2.5, camp.z), camp.z), 0.0)
	await get_tree().create_timer(0.4).timeout
	request("craft", _recipe("Stew"))
	request("craft", _recipe("Dried Meat"))
	await get_tree().create_timer(0.4).timeout
	print("TEST at fire and rack: stew=%d dried=%d cooking_xp=%s best_food=%s" % [player.count("Stew"), player.count("Dried Meat"), player.skills.get("Cooking", 0), Items.best_food(player.inventory)])
	print("TEST coat and shield: cold x%.2f, guard x%.2f, kept on death %s" % [Items.protection(player.inventory, "insulation"), 0.3 * Items.protection(player.inventory, "block"), [Items.kept_on_death("Fur Coat"), Items.kept_on_death("Wooden Shield"), Items.kept_on_death("Torch")]])
	# The waterskin: empty away from water, filled at it, drunk from on land.
	var me: Dictionary = _char(1)
	me["thirst"] = 30.0
	request("drink")
	await get_tree().create_timer(0.3).timeout
	print("TEST dry skin: thirst=%.0f skins=%d/%d" % [me["thirst"], player.count("Waterskin"), player.count("Full Waterskin")])
	var shore: Vector3 = camp
	for step in 400:
		shore = camp + Vector3(0.0, 0.0, step * 1.0)
		if terrain.height_at(shore.x, shore.z) < terrain.water_level - 0.2:
			break
		shore = camp + Vector3(step * 1.0, 0.0, 0.0)
		if terrain.height_at(shore.x, shore.z) < terrain.water_level - 0.2:
			break
	player.global_position = Vector3(shore.x, terrain.water_level + 0.2, shore.z)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.3).timeout
	request("drink")
	await get_tree().create_timer(0.3).timeout
	print("TEST at water: thirst=%.0f skins=%d/%d message='%s'" % [me["thirst"], player.count("Waterskin"), player.count("Full Waterskin"), player.message])
	player.global_position = camp + Vector3(0.0, 0.5, 0.0)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.5).timeout
	me["thirst"] = 30.0
	player.thirst = 30.0
	player.look_at_point(player.global_position + Vector3(0.0, 3.0, -6.0))
	await get_tree().create_timer(0.3).timeout
	var asked: String = player.prompt
	player._interact()
	await get_tree().create_timer(0.3).timeout
	print("TEST on land: prompt='%s' thirst=%.0f skins=%d/%d" % [asked, me["thirst"], player.count("Waterskin"), player.count("Full Waterskin")])
	# Wounds: a scratch takes the bandage, a bad one the salve.
	me["health"] = 80.0
	request("bandage")
	await get_tree().create_timer(0.3).timeout
	var after_scratch: float = me["health"]
	var left := [player.count("Bandage"), player.count("Salve")]
	me["health"] = 20.0
	request("bandage")
	await get_tree().create_timer(0.3).timeout
	print("TEST wounds: 80 -> %.0f leaving %s; 20 -> %.0f leaving %s" % [after_scratch, left, me["health"], [player.count("Bandage"), player.count("Salve")]])
	# A sword is what is shown and struck with; the torch is on the wheel.
	request("test_set", {"Spear": 1, "Iron Sword": 1, "Torch": 1, "Knife": 1})
	await get_tree().create_timer(0.4).timeout
	print("TEST sword: shows '%s' damage %.0f can hold %s" % [player.hand_item, player.attack_damage(), Items.holdable(player.inventory)])
	while player.held != "Torch":
		player.cycle_held(1)
	print("TEST torch: shows '%s' lit=%s damage %.0f" % [player.hand_item, player.torch.visible, player.attack_damage()])
	# The knife gets one more hide.
	var deer = null
	for animal in creatures:
		if animal.kind == CreatureScript.Kind.DEER and (deer == null or animal.global_position.distance_to(player.global_position) < deer.global_position.distance_to(player.global_position)):
			deer = animal
	deer.posed = true
	var at: Vector3 = deer.global_position
	player.global_position = Vector3(at.x + 1.8, at.y + 0.3, at.z)
	player.velocity = Vector3.ZERO
	player.cycle_held(1)
	await get_tree().create_timer(0.5).timeout
	var blows := 0
	while deer.is_alive() and blows < 12:
		request_attack(deer.index)
		blows += 1
		await get_tree().create_timer(0.5).timeout
	request("skin", deer.index)
	await get_tree().create_timer(0.4).timeout
	print("TEST knife: blows=%d hides=%d wear=%s" % [blows, player.count("Hide"), player.wear])
	# From behind the shoulder: the body shows, and aim still reaches.
	var fire := Vector3(camp.x + 2.5, terrain.height_at(camp.x + 2.5, camp.z) + 0.3, camp.z)
	player.global_position = camp + Vector3(-0.8, 0.5, 0.0)
	player.velocity = Vector3.ZERO
	player.third = true
	await get_tree().create_timer(0.8).timeout
	# Sweep the aim across the fire until the crosshair finds it.
	var seen := ""
	for step in 40:
		player.look_at_point(fire + Vector3(-1.0 + step * 0.05, 0.0, 0.0))
		await get_tree().process_frame
		await get_tree().physics_frame
		await get_tree().physics_frame
		if player.prompt.contains("Take apart"):
			seen = player.prompt.replace("\n", " / ")
			break
	if shot_path != "":
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png(shot_path)
	print("TEST third person: body=%s hand=%s camera %.1f m behind, prompt='%s'" % [player.figure.visible, player.hand.visible, player.camera.global_position.distance_to(player.global_position + Vector3(0.0, 1.65, 0.0)), seen])
	# Each thing in the hand, seen from the side, and the torch after dark.
	if shot_path != "":
		request("test_set", {"Spear": 1, "Iron Sword": 1, "Torch": 1, "Stone Axe": 1, "Bow": 1})
		await get_tree().create_timer(0.3).timeout
		var view := Camera3D.new()
		add_child(view)
		view.global_position = player.global_position + player.global_transform.basis * Vector3(1.5, 2.3, -1.5)
		view.look_at(player.global_position + Vector3(0.0, 1.2, 0.0))
		view.fov = 55.0
		for item in ["Iron Sword", "Spear", "Stone Axe", "Bow", "Torch"]:
			while player.held != item:
				player.cycle_held(1)
			view.current = true
			await get_tree().create_timer(0.6).timeout
			get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "-%s.png" % item.to_lower().replace(" ", "-")))
		player.camera.current = true
		view.queue_free()
	player.third = false
	await get_tree().create_timer(0.6).timeout
	print("TEST first person again: body=%s hand=%s camera %.2f m from the eye" % [player.figure.visible, player.hand.visible, player.camera.global_position.distance_to(player.global_position + Vector3(0.0, 1.65, 0.0))])
	if shot_path != "":
		for item in ["Iron Sword", "Torch"]:
			while player.held != item:
				player.cycle_held(1)
			await get_tree().create_timer(0.5).timeout
			get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "-first-%s.png" % item.to_lower().replace(" ", "-")))
		request("test_time", 23.5)
		await get_tree().create_timer(2.0).timeout
		get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "-night-first.png"))
		player.third = true
		await get_tree().create_timer(0.8).timeout
		get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "-night.png"))
	get_tree().quit()


## `--test-hold`: turn the wheel through what is carried, and see that a
## blow is struck with whatever is held.
func _test_hold(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	player.cycle_held(1)
	print("TEST empty hands: held='%s' message='%s'" % [player.held, player.message])
	request("test_set", {"Spear": 1, "Stone Axe": 1, "Copper Axe": 1, "Stone Pickaxe": 1, "Bow": 1, "Arrow": 3})
	await get_tree().create_timer(0.4).timeout
	print("TEST can hold: %s; by default shows '%s', damage %.0f" % [Items.holdable(player.inventory), player.hand_item, player.attack_damage()])
	var seen: Array = []
	for i in 6:
		player.cycle_held(1)
		seen.append("%s (%s, %.0f)" % [player.held if player.held != "" else "best", player.hand_item, player.attack_damage()])
	print("TEST wheel down: %s" % [seen])
	player.cycle_held(-1)
	print("TEST wheel up: held='%s'" % player.held)
	# Strike the nearest boar once with the axe, then once left to choose.
	var boar = null
	for animal in creatures:
		if animal.kind == CreatureScript.Kind.BOAR and (boar == null or animal.global_position.distance_to(player.global_position) < boar.global_position.distance_to(player.global_position)):
			boar = animal
	boar.posed = true
	var results: Array = []
	for choice in ["Stone Axe", "Stone Pickaxe", ""]:
		while player.held != choice:
			player.cycle_held(1)
		var at: Vector3 = boar.global_position
		player.global_position = Vector3(at.x + 1.6, at.y + 0.3, at.z)
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(0.5).timeout
		var before: float = boar.health
		request_attack(boar.index)
		await get_tree().create_timer(0.6).timeout
		results.append("%s: -%.0f" % [choice if choice != "" else "best", before - boar.health])
	print("TEST blows on a boar: %s wear=%s" % [results, player.wear])
	# Losing the thing held goes back to the best.
	while player.held != "Bow":
		player.cycle_held(1)
	if shot_path != "":
		player.look_at_point(player.global_position + Vector3(4.0, 1.4, 4.0))
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png(shot_path)
	request("test_set", {"Spear": 1, "Bow": 0})
	await get_tree().create_timer(0.4).timeout
	print("TEST bow gone: held='%s' shows '%s'" % [player.held, player.hand_item])
	get_tree().quit()


## `--test-speed` is for a client of a server that is not taking test
## requests: it walks a little, then claims to be far away, and reports
## whether the server put it back. It does not count as a test on the
## server, so it is checked like any player.
func _test_speed() -> void:
	await get_tree().create_timer(3.0).timeout
	var start: Vector3 = player.global_position
	for i in 10:
		player.global_position += Vector3(0.3, 0.0, 0.0)
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.5).timeout
	print("TEST walked: %.1f m from the start" % player.global_position.distance_to(start))
	var honest: Vector3 = player.global_position
	player.global_position += Vector3(0.0, 0.0, -70.0)
	player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 1.0
	await get_tree().create_timer(1.5).timeout
	print("TEST jumped 70 m: now %.1f m from where the server last agreed" % player.global_position.distance_to(honest))
	get_tree().quit()


## `--test-settings` shows the first steps guide, changes a key, and opens
## the settings screen.
func _test_settings(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	show_guide = true
	var guide = hud.get_children().filter(func(n): return n.has_method("_keys"))[0]
	await get_tree().create_timer(0.3).timeout
	print("TEST guide: '%s'" % guide.label.text.replace("\n", " / "))
	if shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "-guide.png"))
	request("test_set", {"Wood": 5, "Fiber": 3, "Stone": 3})
	await get_tree().create_timer(0.4).timeout
	print("TEST guide after gathering: '%s'" % guide.label.text.replace("\n", " / "))
	Settings.bind("use", KEY_G)
	Settings.bind("take_apart", KEY_E)
	hud.write_help()
	print("TEST keys: G is '%s', E is '%s', X is '%s'; prompt='%s'" % [Settings.action_for(KEY_G), Settings.action_for(KEY_E), Settings.action_for(KEY_X), Settings.show("[E] Open chest / [X] Take apart")])
	print("TEST help: %s" % hud.help.text.split("\n")[2])
	hud.open_panel(hud.settings)
	hud.settings.open()
	hud.settings.sliders["fov"].value = 90.0
	hud.settings.sliders["sensitivity"].value = 1.5
	await get_tree().create_timer(0.5).timeout
	print("TEST sliders: fov=%.0f sensitivity=%.2f camera_fov=%.0f frozen=%s" % [Settings.fov, Settings.sensitivity, player.camera.fov, Settings.frozen])
	if shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path)
	hud.settings.close()
	await get_tree().create_timer(0.2).timeout
	print("TEST closed: menu_open=%s settings_visible=%s" % [hud.menu_open, hud.settings.visible])
	get_tree().quit()


## `--test-death` stores things in a chest, wears and mends a tool, dies,
## and goes back for the bag.
func _test_death() -> void:
	request("test_set", {"Wood": 30, "Stone": 6, "Fiber": 10, "Raw Meat": 2})
	player.global_position = _test_camp() + Vector3(0.0, 0.6, 0.0)
	await get_tree().create_timer(0.4).timeout
	request("craft", 0)
	var here: Vector3 = player.global_position
	player.build_piece("chest", Vector3(here.x + 1.5, terrain.height_at(here.x + 1.5, here.z), here.z), 0.0)
	await get_tree().create_timer(0.5).timeout
	var chest: int = structures.keys()[0]
	request("chest_open", chest)
	request("chest_put", [chest, "Wood", 8])
	request("chest_put", [chest, "Raw Meat", 1])
	request("chest_take", [chest, "Wood", 3])
	request("chest_put", [chest, "Wood", 9999])
	await get_tree().create_timer(0.5).timeout
	print("TEST chest: carried=%s chest_shown=%s weight=%.1f" % [player.inventory, hud.chest_items, player.carried_weight])
	if hud.menu_open:
		hud.toggle_menu()

	var tree = _nearest_resource(ResourceScript.Kind.TREE, 1)
	await _test_swing(tree, 3)
	print("TEST wear: axe_uses_left=%s of %d" % [player.wear.get("Stone Axe", "full"), Items.max_uses("Stone Axe")])
	request("test_wear", {"Stone Axe": 2})
	request("repair", 0)
	await get_tree().create_timer(0.4).timeout
	print("TEST repair: axe_condition=%.2f message='%s' inventory=%s" % [player.condition("Stone Axe"), player.message, player.inventory])
	request("test_wear", {"Stone Axe": 1})
	await _test_swing(tree, 1)
	await get_tree().create_timer(0.3).timeout
	print("TEST broke: axe=%d message='%s'" % [player.count("Stone Axe"), player.message])
	request("craft", 0)
	await get_tree().create_timer(0.3).timeout

	var fell_at: Vector3 = player.global_position
	request("test_die")
	await get_tree().create_timer(0.6).timeout
	print("TEST died: kept=%s bags=%d back_at_start=%s message='%s'" % [player.inventory, bags.size(), player.global_position.distance_to(fell_at) > 5.0 or fell_at.distance_to(_spawn_for(multiplayer.get_unique_id())) < 5.0, player.message])
	var bag = bags.values()[0]
	player.global_position = bag.position + Vector3(1.0, 0.6, 0.0)
	await get_tree().create_timer(0.4).timeout
	request("loot", bag.id)
	await get_tree().create_timer(0.4).timeout
	print("TEST looted: inventory=%s bags=%d" % [player.inventory, bags.size()])
	request("test_die")
	await get_tree().create_timer(0.6).timeout
	request("test_set", {"Stone": 80})
	await get_tree().create_timer(0.4).timeout
	print("TEST heavy: weight=%.0f overloaded=%s" % [player.carried_weight, player.overloaded()])
	request("test_set", {"Wood": 4})
	player.global_position = here + Vector3(-2.0, 1.0, -3.0)
	player.look_at_point(Vector3(here.x + 1.5, here.y + 0.3, here.z))
	await get_tree().create_timer(0.5).timeout
	request("chest_open", chest)
	await get_tree().create_timer(0.4).timeout


## `--test-skills` checks that better trees and ore are locked behind skill
## and tools, then smelts a bar and makes a copper axe.
func _test_skills() -> void:
	var counts := {}
	for node in resources:
		var key: String = "%s%d" % [["tree", "rock", "bush"][node.kind], node.tier]
		counts[key] = int(counts.get(key, 0)) + 1
	print("TEST tiers: %s" % counts)
	print("TEST curve: level 2=%d 15=%d 35=%d 55=%d 75=%d 99=%d xp" % [Skills.xp_for(2), Skills.xp_for(15), Skills.xp_for(35), Skills.xp_for(55), Skills.xp_for(75), Skills.xp_for(99)])

	var tree = _nearest_resource(ResourceScript.Kind.TREE, 2)
	var rock = _nearest_resource(ResourceScript.Kind.ROCK, 2)
	request("test_set", {"Wood": 40, "Stone": 40, "Fiber": 30})
	await _test_swing(tree, 1)
	print("TEST locked by skill: hardwood=%d message='%s'" % [player.count("Hardwood"), player.message])
	request("test_xp", {"Woodcutting": Skills.xp_for(15), "Mining": Skills.xp_for(15)})
	await _test_swing(tree, 1)
	print("TEST locked by tool: hardwood=%d message='%s'" % [player.count("Hardwood"), player.message])
	request("craft", 0)
	request("craft", 1)
	await _test_swing(tree, 2)
	await _test_swing(rock, 2)
	print("TEST unlocked: hardwood=%d copper_ore=%d prompt='%s'" % [player.count("Hardwood"), player.count("Copper Ore"), tree.prompt_text().replace("\n", " / ")])

	var bar: int = -1
	var axe: int = -1
	for i in Items.RECIPES.size():
		if Items.RECIPES[i]["item"] == "Copper Bar":
			bar = i
		elif Items.RECIPES[i]["item"] == "Copper Axe":
			axe = i
	request("craft", bar)
	await get_tree().create_timer(0.4).timeout
	print("TEST no furnace: bars=%d message='%s'" % [player.count("Copper Bar"), player.message])
	var here: Vector3 = player.global_position
	player.build_piece("furnace", Vector3(here.x + 2.0, terrain.height_at(here.x + 2.0, here.z), here.z), 0.0)
	player.build_piece("workbench", Vector3(here.x, terrain.height_at(here.x, here.z + 2.5), here.z + 2.5), 0.0)
	await get_tree().create_timer(0.4).timeout
	request("craft", bar)
	request("craft", bar)
	await get_tree().create_timer(0.3).timeout
	request("craft", axe)
	await get_tree().create_timer(0.4).timeout
	print("TEST smelted: bars=%d copper_axe=%d message='%s'" % [player.count("Copper Bar"), player.count("Copper Axe"), player.message])
	request("test_xp", {"Crafting": Skills.xp_for(5)})
	request("craft", axe)
	await get_tree().create_timer(0.4).timeout
	var before: int = player.count("Hardwood")
	await _test_swing(tree, 1)
	print("TEST copper axe: owned=%d hardwood_per_swing=%d damage=%.0f" % [player.count("Copper Axe"), player.count("Hardwood") - before, player.attack_damage()])
	player.global_position = here + Vector3(0.0, 1.0, -3.5)
	player.look_at_point(here + Vector3(1.0, 0.8, 1.2))
	await get_tree().create_timer(0.4).timeout


func _nearest_resource(kind: int, tier: int) -> Node3D:
	var best: Node3D = null
	for node in resources:
		if node.kind == kind and node.tier == tier:
			if best == null or node.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
				best = node
	return best


## Dry, fairly low ground just outside the first town, for tests that build.
func _test_camp() -> Vector3:
	var town: Vector3 = towns[0].position
	for ring in range(2, 8):
		for step in 12:
			var a: float = step * TAU / 12.0
			var at := Vector3(town.x + cos(a) * (TownScript.RADIUS + ring * 6.0), 0.0, town.z + sin(a) * (TownScript.RADIUS + ring * 6.0))
			at.y = terrain.height_at(at.x, at.z)
			if at.y > 1.8 and at.y < 6.0 and town_at(at, 10.0) == "":
				return at
	return town + Vector3(TownScript.RADIUS + 15.0, 0.0, 0.0)


func _test_swing(node: Node3D, times: int) -> void:
	player.global_position = node.global_position + Vector3(1.6, 0.6, 0.0)
	await get_tree().create_timer(0.4).timeout
	for i in times:
		request_harvest(node.id)
		await get_tree().create_timer(0.25).timeout
