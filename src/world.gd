extends Node3D
## The game world: sky, island, resources, creatures, players, buildings, HUD.
##
## Multiplayer model: one player hosts and is the server. Every game builds
## the same island from the same seeds, so only changes are sent:
##   - each player sends their own position to everyone else
##   - gathering, building, and attacks are requested from the server, which
##     decides and tells everyone
##   - the server moves the creatures, decides who they bite, and runs the clock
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
const AmbienceScript := preload("res://src/ambience.gd")
const Sounds := preload("res://src/sounds.gd")

## Real seconds for one full in-game day.
const DAY_LENGTH := 480.0
## How many deer, boars, and wolves live on the island.
const CREATURE_COUNTS := [8, 6, 7]
const MAX_HARVEST_DISTANCE := 8.0
const MAX_ATTACK_DISTANCE := 7.5
const MAX_BUILD_DISTANCE := 11.0
const MAX_FEED_DISTANCE := 7.5
const CREATURE_SYNC_INTERVAL := 0.1
const TIME_SYNC_INTERVAL := 5.0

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
var player_names := {}
## Server only: seconds until each used-up resource comes back, by resource id.
var regrow := {}
## Everything players have built, by structure id.
var structures := {}
## Grid slots already built on, so pieces cannot be stacked in one place.
var occupied := {}
var next_structure_id := 1

var sun: DirectionalLight3D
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


func _ready() -> void:
	rng.seed = 42
	live_rng.randomize()
	var shot_path := ""
	var shot_delay := 2.0
	var test_harvest := false
	var test_survival := false
	var test_taming := false
	var test_fishing := false
	weather_timer = live_rng.randf_range(150.0, 360.0)
	var look_at := -1
	var show_menu := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			shot_path = arg.trim_prefix("--screenshot=")
		elif arg.begins_with("--delay="):
			shot_delay = float(arg.trim_prefix("--delay="))
		elif arg.begins_with("--time="):
			time_of_day = float(arg.trim_prefix("--time="))
		elif arg == "--test-harvest":
			test_harvest = true
		elif arg == "--test-survival":
			test_survival = true
		elif arg.begins_with("--look="):
			look_at = ["deer", "boar", "wolf"].find(arg.trim_prefix("--look="))
		elif arg == "--test-taming":
			test_taming = true
		elif arg == "--test-fishing":
			test_fishing = true
		elif arg == "--rain":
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
	spawn = _find_spawn()
	_scatter(ResourceScript.Kind.TREE, 220, 1.0, 8.0)
	_scatter(ResourceScript.Kind.ROCK, 70, 0.6, 12.0)
	_scatter(ResourceScript.Kind.BUSH, 60, 0.9, 5.5)

	player = PlayerScript.new()
	player.world = self
	player.terrain = terrain
	player.spawn_point = _spawn_for(multiplayer.get_unique_id())
	player.capture_mouse = shot_path == ""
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
			add_child(creature)
			creature.global_position = creature_point(kind, false)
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
	if multiplayer.is_server():
		player_names[1] = local_name
	else:
		srv_join.rpc_id(1, local_name)

	if shot_path != "" or test_harvest or test_survival or test_taming or test_fishing:
		_run_debug(shot_path, shot_delay, test_harvest, test_survival, look_at, show_menu, test_taming, test_fishing)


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
	hud.set_clock(day, time_of_day, status_line())

	if multiplayer.is_server():
		_server_tick(delta)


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


## The closest player to a point, as {id, pos, speed}.
func nearest_player(from: Vector3) -> Dictionary:
	var best := {"id": multiplayer.get_unique_id(), "pos": player.global_position, "speed": Vector2(player.velocity.x, player.velocity.z).length()}
	var best_dist: float = from.distance_to(player.global_position)
	for id in remote_players:
		var avatar = remote_players[id]
		if avatar.has_target and from.distance_to(avatar.global_position) < best_dist:
			best_dist = from.distance_to(avatar.global_position)
			best = {"id": id, "pos": avatar.global_position, "speed": avatar.speed}
	return best


## Where a player is, or null if they are not in the game.
func player_position(id: int) -> Variant:
	if id == multiplayer.get_unique_id():
		return player.global_position
	if remote_players.has(id) and remote_players[id].has_target:
		return remote_players[id].global_position
	return null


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
	if owner_id != 1 and not remote_players.has(owner_id):
		return
	var drops: Dictionary = CreatureScript.DROPS[victim.kind]
	for item in drops:
		_grant(owner_id, item, drops[item])


## True if a campfire is burning within `radius` of the point.
func near_fire(point: Vector3, radius: float) -> bool:
	for node in structures.values():
		if node.kind == "campfire" and node.position.distance_to(point) < radius:
			return true
	return false


func send_player_state(pos: Vector3, yaw: float) -> void:
	if not multiplayer.get_peers().is_empty():
		sync_player.rpc(pos, yaw)


func request_harvest(id: int, boosted: bool) -> void:
	if multiplayer.is_server():
		_harvest(1, id, boosted)
	else:
		srv_harvest.rpc_id(1, id, boosted)


func request_attack(index: int, damage: float) -> void:
	if multiplayer.is_server():
		_attack(1, index, damage)
	else:
		srv_attack.rpc_id(1, index, damage)


func request_place(kind: String, pos: Vector3, yaw: float) -> void:
	if multiplayer.is_server():
		_place(1, kind, pos, yaw)
	else:
		srv_place.rpc_id(1, kind, pos, yaw)


func request_feed(index: int, food: String) -> void:
	if multiplayer.is_server():
		_feed(1, index, food)
	else:
		srv_feed.rpc_id(1, index, food)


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


## Server: an animal has bitten someone.
func damage_player(id: int, amount: float, source: String) -> void:
	if id == multiplayer.get_unique_id():
		player.take_damage(amount, source)
	else:
		cl_hurt.rpc_id(id, amount, source)


## Where a new animal of this kind should appear. Predators start well away
## from where players begin, and animals come back out of sight.
func creature_point(kind: int, avoid_players: bool) -> Vector3:
	var r: RandomNumberGenerator = live_rng if avoid_players else rng
	var point := Vector3.ZERO
	for attempt in 20:
		match kind:
			CreatureScript.Kind.DEER:
				point = _random_land_point(1.0, 6.0, 12.0, r)
			CreatureScript.Kind.BOAR:
				point = _random_land_point(1.0, 5.5, 38.0, r)
			_:
				point = _random_land_point(3.0, 14.0, 55.0, r)
		if not avoid_players:
			break
		var who: Vector3 = nearest_player(point)["pos"]
		if who.distance_to(point) > 35.0:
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
	if pos.distance_to(player.global_position) > MAX_BUILD_DISTANCE:
		ok = false
	return {"pos": pos, "yaw": yaw, "ok": ok}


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
func srv_join(player_name: String) -> void:
	if not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var clean: String = player_name.strip_edges().substr(0, 20)
	if clean == "":
		clean = "Player"
	player_names[id] = clean

	var stocks := {}
	for node in resources:
		if node.stock != node.max_stock():
			stocks[node.id] = node.stock
	var built: Array = []
	for node in structures.values():
		built.append([node.id, node.kind, node.position, node.rotation.y, node.owner_id])
	var tamed: Array = []
	for c in creatures:
		if c.is_tame():
			tamed.append([c.index, c.owner_id, c.staying])
	cl_world_state.rpc_id(id, {"day": day, "time": time_of_day, "names": player_names, "stocks": stocks, "built": built, "tamed": tamed, "rain": raining})
	cl_player_joined.rpc(id, clean)
	print("%s joined" % clean)


@rpc("authority", "call_remote", "reliable")
func cl_world_state(state: Dictionary) -> void:
	day = state["day"]
	time_of_day = state["time"]
	raining = state["rain"]
	rain_amount = 1.0 if raining else 0.0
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
	for entry in state["tamed"]:
		cl_creature_owner(entry[0], entry[1], entry[2])


@rpc("authority", "call_local", "reliable")
func cl_player_joined(id: int, player_name: String) -> void:
	player_names[id] = player_name
	if id != multiplayer.get_unique_id():
		_ensure_remote(id)
		player.show_message("%s joined" % player_name)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func sync_player(pos: Vector3, yaw: float) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	_ensure_remote(id).set_target(pos, yaw)


@rpc("any_peer", "call_remote", "reliable")
func srv_harvest(id: int, boosted: bool) -> void:
	if multiplayer.is_server():
		_harvest(multiplayer.get_remote_sender_id(), id, boosted)


@rpc("any_peer", "call_remote", "reliable")
func srv_attack(index: int, damage: float) -> void:
	if multiplayer.is_server():
		_attack(multiplayer.get_remote_sender_id(), index, damage)


@rpc("any_peer", "call_remote", "reliable")
func srv_place(kind: String, pos: Vector3, yaw: float) -> void:
	if multiplayer.is_server():
		_place(multiplayer.get_remote_sender_id(), kind, pos, yaw)


@rpc("any_peer", "call_remote", "reliable")
func srv_remove(id: int) -> void:
	if multiplayer.is_server():
		_remove(multiplayer.get_remote_sender_id(), id)


@rpc("any_peer", "call_remote", "reliable")
func srv_feed(index: int, food: String) -> void:
	if multiplayer.is_server():
		_feed(multiplayer.get_remote_sender_id(), index, food)


@rpc("any_peer", "call_remote", "reliable")
func srv_command(index: int) -> void:
	if multiplayer.is_server():
		_command(multiplayer.get_remote_sender_id(), index)


@rpc("authority", "call_local", "reliable")
func cl_creature_owner(index: int, owner_id: int, staying: bool) -> void:
	creatures[index].set_owner_state(owner_id, staying, player_names.get(owner_id, "Someone"))


@rpc("authority", "call_remote", "reliable")
func cl_notice(text: String) -> void:
	player.show_message(text)


@rpc("authority", "call_local", "reliable")
func cl_resource_update(id: int, stock: int) -> void:
	resources[id].set_stock(stock, true)


@rpc("authority", "call_local", "reliable")
func cl_structure_add(id: int, kind: String, pos: Vector3, yaw: float, owner_id: int) -> void:
	_add_structure(id, kind, pos, yaw, owner_id)
	Sounds.play_at(self, pos + Vector3(0.0, 1.0, 0.0), "place", -4.0)
	if kind == "bed" and owner_id == multiplayer.get_unique_id():
		player.spawn_point = pos + Vector3(0.0, 0.8, 0.0)
		player.show_message("You will wake up here from now on")


@rpc("authority", "call_local", "reliable")
func cl_structure_remove(id: int) -> void:
	if structures.has(id):
		var node = structures[id]
		occupied.erase(_slot_key(node.kind, node.position))
		structures.erase(id)
		Sounds.play_at(self, node.position + Vector3(0.0, 1.0, 0.0), "place", -5.0, 1.35)
		node.queue_free()


@rpc("authority", "call_remote", "reliable")
func cl_grant(item: String, amount: int) -> void:
	player.add_item(item, amount)


@rpc("authority", "call_remote", "reliable")
func cl_hurt(amount: float, source: String) -> void:
	player.take_damage(amount, source)


@rpc("authority", "call_remote", "unreliable_ordered")
func cl_creatures(data: PackedFloat32Array) -> void:
	for i in mini(creatures.size(), data.size() / 6):
		var o: int = i * 6
		creatures[i].set_target(Vector3(data[o], data[o + 1], data[o + 2]), data[o + 3], int(data[o + 4]), data[o + 5])


@rpc("authority", "call_remote", "reliable")
func cl_time(new_day: int, new_time: float, new_raining: bool) -> void:
	day = new_day
	time_of_day = new_time
	raining = new_raining


# --- Server decisions -------------------------------------------------------

## Check a gather request and, if it is fair, apply it for everyone.
func _harvest(peer: int, id: int, boosted: bool) -> void:
	if id < 0 or id >= resources.size():
		return
	var node = resources[id]
	if node.stock <= 0:
		return
	if not _peer_within(peer, node.global_position, MAX_HARVEST_DISTANCE):
		return

	var left: int = node.stock - 1
	if left <= 0:
		regrow[id] = node.regrow_seconds()
	cl_resource_update.rpc(id, left)
	var amount: int = ResourceScript.AMOUNT[node.kind]
	if boosted and node.kind != ResourceScript.Kind.BUSH:
		amount *= 2
	_grant(peer, ResourceScript.ITEM[node.kind], amount)
	if node.kind == ResourceScript.Kind.BUSH:
		_grant(peer, "Fiber", 2)


## Check a hit on an animal and hand over meat and hide if it dies.
func _attack(peer: int, index: int, damage: float) -> void:
	if index < 0 or index >= creatures.size():
		return
	var creature = creatures[index]
	if not creature.is_alive() or creature.is_tame() or not _peer_within(peer, creature.global_position, MAX_ATTACK_DISTANCE):
		return
	if creature.take_damage(clampf(damage, 1.0, 40.0)):
		var drops: Dictionary = CreatureScript.DROPS[creature.kind]
		for item in drops:
			_grant(peer, item, drops[item])


## Check an offer of food. Enough meals and the animal belongs to the player.
func _feed(peer: int, index: int, food: String) -> void:
	if index < 0 or index >= creatures.size():
		return
	var creature = creatures[index]
	var problem := ""
	if not creature.is_alive() or creature.is_tame() or not creature.eats(food):
		problem = "It is not interested"
	elif not _peer_within(peer, creature.global_position, MAX_FEED_DISTANCE):
		problem = "Too far away"
	else:
		problem = creature.feed()
	if problem != "":
		# Hand the food back.
		_grant(peer, food, 1)
		_notice(peer, problem)
		return
	var kind_name: String = creature.creature_name().to_lower()
	var needed: int = CreatureScript.FEEDS_TO_TAME[creature.kind]
	if creature.feeds >= needed:
		cl_creature_owner.rpc(index, peer, false)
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
	cl_creature_owner.rpc(index, peer, not creature.staying)
	_notice(peer, "It will %s" % ("follow you" if creature.staying else "stay here"))


func _notice(peer: int, text: String) -> void:
	if peer == 1:
		player.show_message(text)
	else:
		cl_notice.rpc_id(peer, text)


## Check a build request and, if it fits, build it for everyone.
func _place(peer: int, kind: String, pos: Vector3, yaw: float) -> void:
	if not StructureScript.PIECES.has(kind):
		return
	var piece: Dictionary = StructureScript.PIECES[kind]
	var taken: bool = piece["grid"] and occupied.has(_slot_key(kind, pos))
	if taken or not _peer_within(peer, pos, MAX_BUILD_DISTANCE + 3.0):
		# Give back what the player paid.
		for item in piece["cost"]:
			_grant(peer, item, piece["cost"][item])
		return
	cl_structure_add.rpc(next_structure_id, kind, pos, yaw, peer)
	next_structure_id += 1


## Take a piece apart and return half of what it cost.
func _remove(peer: int, id: int) -> void:
	if not structures.has(id):
		return
	var node = structures[id]
	if not _peer_within(peer, node.position, MAX_BUILD_DISTANCE + 3.0):
		return
	var cost: Dictionary = StructureScript.PIECES[node.kind]["cost"]
	cl_structure_remove.rpc(id)
	for item in cost:
		var back: int = int(cost[item]) / 2
		if back > 0:
			_grant(peer, item, back)


func _grant(peer: int, item: String, amount: int) -> void:
	if peer == 1:
		player.add_item(item, amount)
	else:
		cl_grant.rpc_id(peer, item, amount)


func _peer_within(peer: int, point: Vector3, distance: float) -> bool:
	var from: Vector3 = player.global_position
	if peer != 1:
		if not remote_players.has(peer):
			return false
		from = remote_players[peer].global_position
	return from.distance_to(point) <= distance


func _server_tick(delta: float) -> void:
	for id in regrow.keys():
		regrow[id] -= delta
		if regrow[id] <= 0.0:
			regrow.erase(id)
			cl_resource_update.rpc(id, resources[id].max_stock())

	# Showers come and go.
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
		var data := PackedFloat32Array()
		for c in creatures:
			data.append(c.global_position.x)
			data.append(c.global_position.y)
			data.append(c.global_position.z)
			data.append(c.rotation.y)
			data.append(float(c.gait))
			data.append(c.health)
		cl_creatures.rpc(data)
	time_timer -= delta
	if time_timer <= 0.0:
		time_timer = TIME_SYNC_INTERVAL
		cl_time.rpc(day, time_of_day, raining)


func _ensure_remote(id: int) -> Node3D:
	var known_name: String = player_names.get(id, "Player")
	if remote_players.has(id):
		remote_players[id].set_player_name(known_name)
		return remote_players[id]
	var avatar = RemotePlayerScript.new()
	avatar.setup(id, known_name)
	add_child(avatar)
	remote_players[id] = avatar
	return avatar


func _on_peer_disconnected(id: int) -> void:
	if remote_players.has(id):
		player.show_message("%s left" % player_names.get(id, "A player"))
		remote_players[id].queue_free()
		remote_players.erase(id)
	player_names.erase(id)
	# Animals whose owner has gone turn wild again.
	if multiplayer.is_server():
		for c in creatures:
			if c.owner_id == id:
				cl_creature_owner.rpc(c.index, 0, false)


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
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssil_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.03
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.fog_enabled = true
	env.fog_density = 0.0009
	env.fog_aerial_perspective = 0.6
	env.fog_sun_scatter = 0.12
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 170.0
	sun.shadow_blur = 1.5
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
	sun.light_energy = daylight * 1.15 * (1.0 - 0.6 * rain_amount)
	sun.light_color = Color(1.0, 0.97, 0.9).lerp(Color(1.0, 0.6, 0.36), warmth)
	sun.visible = daylight > 0.01
	moon.light_energy = (1.0 - daylight) * 0.2

	sky_mat.sky_top_color = Color(0.02, 0.03, 0.09).lerp(Color(0.18, 0.42, 0.85), daylight)
	sky_mat.sky_horizon_color = Color(0.05, 0.07, 0.14).lerp(Color(0.64, 0.78, 0.92), daylight)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = Color(0.02, 0.03, 0.05).lerp(Color(0.2, 0.3, 0.36), daylight)
	env.fog_light_color = sky_mat.sky_horizon_color
	env.ambient_light_energy = lerpf(0.35, 0.65, daylight)

	var cloud: Color = Color(0.07, 0.08, 0.13).lerp(Color(1.0, 1.0, 1.0), daylight)
	cloud = cloud.lerp(Color(1.0, 0.68, 0.5), warmth * daylight * 0.6)

	# Rain: a grey sky, thick dark cloud, heavy haze, and no stars.
	var grey: Color = Color(0.03, 0.035, 0.045).lerp(Color(0.42, 0.45, 0.5), daylight)
	sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(grey, rain_amount * 0.85)
	sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(grey.lightened(0.15), rain_amount * 0.85)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	env.fog_light_color = sky_mat.sky_horizon_color
	env.fog_density = lerpf(0.0009, 0.006, rain_amount)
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


func _find_spawn() -> Vector3:
	for r in range(0, 60, 3):
		for a in 12:
			var x: float = cos(a * TAU / 12.0) * r
			var z: float = sin(a * TAU / 12.0) * r
			var h: float = terrain.height_at(x, z)
			if h > 1.8 and h < 5.0:
				return Vector3(x, h + 0.5, z)
	return Vector3(0.0, terrain.height_at(0.0, 0.0) + 0.5, 0.0)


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
		node.setup(kind, rng, p.y)
		add_child(node)
		node.global_position = p
		node.rotation.y = rng.randf() * TAU
		resources.append(node)


# --- Test hooks (command line only) -----------------------------------------

## `--test-harvest` gathers from the nearest resource and prints the result.
## `--test-survival` crafts everything, fights a wolf, and builds a small house.
## `--screenshot=PATH` saves an image and quits, looking at a house or another
## player if there is one. `--delay=SECONDS` sets how long to wait first.
func _run_debug(shot_path: String, delay: float, test_harvest: bool, test_survival: bool, look_at: int, show_menu: bool, test_taming: bool, test_fishing: bool) -> void:
	await get_tree().create_timer(delay).timeout
	if test_harvest:
		var best = null
		for node in resources:
			if node.stock > 0 and (best == null or node.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
				best = node
		player.global_position = best.global_position + Vector3(1.5, 0.5, 0.0)
		await get_tree().create_timer(0.5).timeout
		request_harvest(best.id, false)
		await get_tree().create_timer(1.0).timeout
		print("TEST harvest: inventory=%s stock_left=%d players=%d" % [player.inventory, best.stock, remote_players.size() + 1])
	if test_survival:
		await _test_survival()
	elif test_taming:
		await _test_taming()
	elif test_fishing:
		await _test_fishing()
	elif look_at >= 0:
		# `--look=deer|boar|wolf` stands beside the first animal of that kind.
		for c in creatures:
			if c.kind == look_at:
				player.global_position = c.global_position + Vector3(2.6, 0.5, 1.6)
				await get_tree().create_timer(0.25).timeout
				player.look_at_point(c.global_position + Vector3(0.0, 0.7, 0.0))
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
		player.inventory = {"Wood": 9, "Stone": 3, "Fiber": 4}
		hud.toggle_menu()
		await get_tree().create_timer(0.3).timeout
	if shot_path != "":
		var alive: int = 0
		for c in creatures:
			if c.is_alive():
				alive += 1
		print("TEST state: players=%d names=%s structures=%d creatures_alive=%d/%d raining=%s warmth=%.1f sheltered=%s" % [remote_players.size() + 1, player_names, structures.size(), alive, creatures.size(), raining, player.warmth, player.sheltered])
		var playing: Array = []
		for node in find_children("*", "", true, false):
			if (node is AudioStreamPlayer or node is AudioStreamPlayer3D) and node.playing and not node.stream_paused:
				for sound in Sounds.cache:
					if Sounds.cache[sound] == node.stream:
						playing.append("%s %.0fdB" % [sound, node.volume_db])
		print("TEST sound: muted=%s playing=%s" % [AudioServer.is_bus_mute(0), playing])
		get_viewport().get_texture().get_image().save_png(shot_path)
		get_tree().quit()


func _test_survival() -> void:
	for item in ["Wood", "Stone", "Fiber"]:
		player.inventory[item] = 90
	player.inventory["Hide"] = 8
	for i in Items.RECIPES.size():
		player.craft(i)
	print("TEST craft: inventory=%s damage=%.0f" % [player.inventory, player.attack_damage()])

	# Stand next to the nearest wolf, let it bite, then fight back.
	var wolf = null
	for c in creatures:
		if c.kind == CreatureScript.Kind.WOLF and c.is_alive():
			if wolf == null or c.global_position.distance_to(player.global_position) < wolf.global_position.distance_to(player.global_position):
				wolf = c
	player.global_position = wolf.global_position + Vector3(1.3, 0.4, 0.0)
	await get_tree().create_timer(2.5).timeout
	var health_after_bites: float = player.health
	for i in 6:
		player.global_position = wolf.global_position + Vector3(1.3, 0.4, 0.0)
		request_attack(wolf.index, player.attack_damage())
		await get_tree().create_timer(0.3).timeout
	print("TEST combat: wolf_alive=%s wolf_health=%.0f player_health_after_bites=%.0f inventory=%s" % [wolf.is_alive(), wolf.health, health_after_bites, player.inventory])
	player.health = 100.0

	# A two-square house with a doorway, a bed inside, and a fire outside.
	var g: float = StructureScript.GRID
	var x0: float = roundf((spawn.x + 9.0) / g) * g
	var z0: float = roundf(spawn.z / g) * g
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
	player.inventory = {"Raw Meat": 6, "Berries": 6}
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
		player.inventory["Raw Meat"] -= 1
		request_feed(wolf.index, "Raw Meat")
		await get_tree().create_timer(CreatureScript.CHEW_SECONDS + 0.3).timeout
	print("TEST tame: owner=%d me=%d label='%s' health=%.0f meat_left=%d" % [wolf.owner_id, multiplayer.get_unique_id(), wolf.label.text, player.health, player.inventory["Raw Meat"]])

	# Walk off; it should come along.
	player.global_position += Vector3(14.0, 0.0, 0.0)
	player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 0.6
	await get_tree().create_timer(4.0).timeout
	var follow_gap: float = wolf.global_position.distance_to(player.global_position)
	request_command(wolf.index)
	await get_tree().create_timer(0.5).timeout
	var wolf_at: Vector3 = wolf.global_position
	player.global_position += Vector3(0.0, 0.0, 10.0)
	player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 0.6
	await get_tree().create_timer(3.0).timeout
	print("TEST follow: gap_after_follow=%.1f staying=%s moved_while_staying=%.1f" % [follow_gap, wolf.staying, wolf.global_position.distance_to(wolf_at)])
	request_command(wolf.index)
	await get_tree().create_timer(2.5).timeout
	player.look_at_point(wolf.global_position + Vector3(0.0, 0.7, 0.0))
	await get_tree().create_timer(0.3).timeout


## `--test-fishing` crafts a rod, stands on the shore, lands one fish, loses
## one to a wrong key, and leaves a third on the line for the screenshot.
func _test_fishing() -> void:
	player.inventory = {"Wood": 5, "Fiber": 5}
	for i in Items.RECIPES.size():
		if Items.RECIPES[i]["item"] == "Fishing Rod":
			player.craft(i)

	# Walk outwards from the start until there is water, then step back.
	var water := Vector3.ZERO
	var land := Vector3.ZERO
	for r in range(6, 130, 2):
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
		player.fish_timer = 0.4
		await get_tree().create_timer(0.7).timeout
		var keys: Array = player.fish_keys.duplicate()
		if attempt == 0:
			for key in keys:
				player.fish_press(key)
			print("TEST catch: keys=%s limit=%.1fs inventory=%s" % ["".join(keys), player.fish_limit, player.inventory])
		elif attempt == 1:
			var wrong: String = "W" if keys[0] != "W" else "A"
			player.fish_press(wrong)
			print("TEST wrong key: fishing=%d message='%s'" % [player.fishing, player.message])
		else:
			player.fish_press(keys[0])
			player.fish_press(keys[1])
			await get_tree().create_timer(0.3).timeout
