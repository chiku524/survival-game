extends "res://src/world.gd"
## A stand-in player: something that joins a world, walks about, and swings
## its arm, so that a server can be tried with a crowd nobody had to gather.
##
## It is the world script with everything taken out. Being the same script is
## what lets it talk to a real server: both ends must agree on every message.
## It builds no island and shows nothing; it only answers messages by doing
## nothing, and sends where it is as a real game would.
##
## crowd.gd makes these. See "Trying a crowd" in the README.

## Which stand-in this is, from 1.
var number := 0
## The island's heights, shared by every stand-in.
var land
## True to start in the first town, as newcomers do; otherwise anywhere.
var together := false
var assigned := false
var joined := false
var duelist := false
var duel_ready := false
var duel_health := 100.0
var duel_hits: Array = []
var duel_corrections := 0
var here := Vector3.ZERO
var facing := 0.0
var goal := Vector3.ZERO
var pace := 4.0
## Breath for sprinting, kept as a real game keeps it.
var wind := 100.0
var send_wait := 0.0
var act_wait := 4.0
var dice := RandomNumberGenerator.new()
## Messages about other players and animals that reached this stand-in.
var heard := 0
var needs_received := 0
## The name to join under, or "" for "Stand-in" and its number.
var called := ""
## Set once the server has let this stand-in in, and what it was carrying.
var inside := false
var carried := {}
## Why the server would not let it in, if it would not.
var away := ""
## The last thing the server said to this stand-in alone, and to everyone.
var noted := ""
var told := ""
## The last thing this stand-in heard said: [channel, speaker, words].
var said: Array = []


func _ready() -> void:
	pass


func _physics_process(_delta: float) -> void:
	pass


func _exit_tree() -> void:
	pass


## The server has answered: say who this is.
func begin() -> void:
	dice.seed = number * 7919 + 1
	var town: Vector2 = land.start_point() + TOWNS[0][1]
	here = _on_land(town.x + dice.randf_range(-6.0, 6.0), town.y + 9.0 + dice.randf_range(-6.0, 6.0))
	if not together and not assigned:
		# As a real crowd would begin: around the towns of the first region,
		# some in the streets and some a few minutes' walk out.
		var first: Array = TOWNS.filter(func(entry): return entry[2] == 1)
		town = land.start_point() + first[number % first.size()][1]
		for attempt in 200:
			var x: float = town.x + dice.randf_range(-170.0, 170.0)
			var z: float = town.y + dice.randf_range(-170.0, 170.0)
			if land.height_at(x, z) > 1.0:
				here = _on_land(x, z)
				break
	goal = here
	local_name = called if called != "" else "Stand-in %d" % number
	_join_server("stand-in-%04d" % number)


func _process(delta: float) -> void:
	if not joined:
		return
	if duelist:
		if duel_ready:
			here = _on_land(move_toward(here.x, goal.x, 3.0 * delta), here.z)
			send_wait -= delta
			if send_wait <= 0.0:
				send_wait = PlayerScript.NET_INTERVAL
				srv_move.rpc_id(1, here, -PI / 2.0 if number == 1 else PI / 2.0)
		return
	var way := Vector2(goal.x - here.x, goal.z - here.z)
	if way.length() < 1.0:
		_new_goal()
	else:
		var speed: float = pace if wind > 0.0 else minf(pace, PlayerScript.WALK_SPEED)
		if speed > PlayerScript.WALK_SPEED:
			wind = maxf(wind - 18.0 * delta, 0.0)
		else:
			wind = minf(wind + 12.0 * delta, 100.0)
		var step: Vector2 = way.normalized() * speed * delta
		if land.height_at(here.x + step.x, here.z + step.y) < 0.4:
			# The sea is that way.
			_new_goal()
		else:
			here = _on_land(here.x + step.x, here.z + step.y)
			facing = atan2(-step.x, -step.y)

	send_wait -= delta
	if send_wait <= 0.0:
		send_wait = PlayerScript.NET_INTERVAL
		srv_move.rpc_id(1, here, facing)

	act_wait -= delta
	if act_wait <= 0.0:
		act_wait = dice.randf_range(3.0, 8.0)
		srv_do.rpc_id(1, "swing", null)


func _on_land(x: float, z: float) -> Vector3:
	# On the ground, or afloat as a swimmer is, low in the water.
	return Vector3(x, maxf(land.height_at(x, z), land.water_level - 1.4) + 0.1, z)


## Somewhere dry within a short walk. One time in five it is run to.
func _new_goal() -> void:
	pace = PlayerScript.SPRINT_SPEED if dice.randf() < 0.2 else PlayerScript.WALK_SPEED
	for attempt in 20:
		var x: float = here.x + dice.randf_range(-80.0, 80.0)
		var z: float = here.z + dice.randf_range(-80.0, 80.0)
		if Vector2(x, z).length() < land.play_radius() and land.height_at(x, z) > 1.0:
			goal = Vector3(x, 0.0, z)
			return
	goal = here


# --- What the server says ------------------------------------------------------
# Only where the stand-in has been put matters to it; the rest is counted or
# thrown away. Every message a game can be sent needs an answer here, or the
# real one would run and look for an island that was never built.

func cl_world_state(state: Dictionary) -> void:
	if state.has("queue_status") or state.has("commons") or state.has("homestead") or state.has("home_menu") or state.has("atlas") or state.has("journey") or state.has("myth_zone") or state.has("island") or state.has("event") or state.has("outfit") or state.has("impact"):
		return
	var you: Dictionary = state["you"]
	inside = true
	joined = true
	carried = you["inventory"]
	if you["has_pos"] or assigned:
		here = you["pos"] if you["has_pos"] else you["spawn"]
		goal = here


func _turned_away(reason: String) -> void:
	away = reason
	joined = false


func cl_correct(to: Vector3) -> void:
	if duelist and duel_ready:
		duel_corrections += 1
	here = to
	goal = here


func cl_respawn(to: Vector3, _reason: String) -> void:
	here = to
	goal = here


func cl_players(ids: PackedInt32Array, data: PackedFloat32Array) -> void:
	# Catch unused slots in a partial packet and mismatched position arrays.
	assert(ids.size() > 0 and ids.size() <= PLAYERS_PER_MESSAGE)
	assert(data.size() == ids.size() * 4 and not ids.has(0))
	heard += ids.size()


func cl_creatures(data: PackedFloat32Array) -> void:
	assert(data.size() > 0 and data.size() % CREATURE_FLOATS == 0)
	assert(data.size() <= CREATURES_PER_MESSAGE * CREATURE_FLOATS)
	heard += data.size() / CREATURE_FLOATS


func cl_friends(_ids: PackedInt32Array, _spots: PackedVector2Array, _kinds: PackedByteArray) -> void:
	pass


func cl_social(_state: Dictionary, _open: bool) -> void:
	pass


func cl_civs(_public: Dictionary) -> void:
	pass


func cl_civ(_state: Dictionary, _open: bool) -> void:
	pass


func cl_player_joined(_id: int, _player_name: String) -> void:
	pass


func cl_creature_owner(_index: int, _owner_id: int, _staying: bool, _owner_name: String) -> void:
	pass


func cl_notice(text: String) -> void:
	noted = text


func cl_announce(text: String) -> void:
	told = text


func cl_said(channel: int, speaker: String, text: String) -> void:
	said = [channel, speaker, text]


func cl_spoke(_id: int, _text: String) -> void:
	pass


func cl_room(_standing: int, _most: int) -> void:
	pass


func cl_hunts(_lines: PackedStringArray) -> void:
	pass


func cl_shown(_id: int, _item: String) -> void:
	pass


func cl_swing(_id: int) -> void:
	pass


func cl_windup(_id: int, _seconds: float) -> void:
	pass


func cl_plot(_id: int, _planted: bool, _growth: float, _wet: bool) -> void:
	pass


func cl_meal(_kind: String, _seconds: float) -> void:
	pass


func cl_work(_id: int, _needs: Dictionary) -> void:
	pass


func cl_whose(_id: int, _whose: int) -> void:
	pass


func cl_skiff(_id: int, _fitted: int) -> void:
	pass


func cl_skiff_flown(_id: int, _from: Vector3, _to: Vector3) -> void:
	pass


func cl_fell(_id: int, _at: Vector3, _yaw: float) -> void:
	pass


func cl_haul(_id: int, _peer: int, _pos: Vector3, _yaw: float, _whose: int) -> void:
	pass


func cl_engine_at(_id: int, _pos: Vector3, _yaw: float) -> void:
	pass


func cl_engine_work(_id: int, _to: Vector3, _seconds: float) -> void:
	pass


func cl_sign(_id: int, _text: String) -> void:
	pass


func cl_found(_names: Array, _known: Array) -> void:
	pass


func cl_note(_title: String, _lead: String) -> void:
	pass


func cl_map(_marks: Array, _wake: Vector3, _bed: bool) -> void:
	pass


func cl_mended_many(_ids: PackedInt32Array, _day: int) -> void:
	pass


func cl_mended(_id: int, _day: int) -> void:
	pass


func cl_door(_id: int, _open: bool, _locked: bool) -> void:
	pass


func cl_resource_update(_id: int, _stock: int) -> void:
	pass


func cl_stocks(_pieces: PackedInt32Array, _ids: PackedInt32Array, _left: PackedByteArray) -> void:
	heard += 1


func cl_structure_add(_id: int, _kind: String, _pos: Vector3, _yaw: float, _owner_id: int) -> void:
	pass


func cl_structure_remove(_id: int) -> void:
	pass


func cl_inventory(items: Dictionary, _gained: Dictionary, _wear: Dictionary) -> void:
	carried = items


func cl_bag_add(_id: int, _at: Vector3, _label: String) -> void:
	pass


func cl_bag_remove(_id: int) -> void:
	pass


func cl_chest(_id: int, _items: Dictionary, _title: String, _more: Dictionary) -> void:
	pass


func cl_carried(to: Vector3, _text: String) -> void:
	if duelist and _text == "Load duel":
		duel_ready = true
	here = to
	goal = here


func cl_exchange(_state: Dictionary) -> void:
	pass


func cl_prices(_item: String, _rows: Array) -> void:
	pass


func cl_board(_state: Dictionary) -> void:
	pass


func cl_trade(_state: Dictionary) -> void:
	pass


func cl_trade_end(_text: String) -> void:
	pass


func cl_needs(_health: float, _hunger: float, _thirst: float, _warmth: float, _sheltered: bool, stamina: float) -> void:
	needs_received += 1
	duel_health = _health
	wind = stamina


func cl_fish_bite(_keys: String, _seconds: float) -> void:
	pass


func cl_xp(_skill: String, _total: int, _gained: int) -> void:
	pass


func cl_fish_end(_text: String) -> void:
	pass


func cl_hurt(_text: String, _blocked: bool, _stagger: bool) -> void:
	if duelist:
		duel_hits.append([_text, _blocked, _stagger])


func cl_guard(_id: int) -> void:
	pass


func cl_shot(_id: int, _from: Vector3, _vel: Vector3, _spear: bool) -> void:
	pass


func cl_shot_end(_id: int, _at: Vector3) -> void:
	pass


func cl_structure_hit(_id: int, _health: float) -> void:
	pass


func cl_time(_new_day: int, _new_time: float, _new_weather: int) -> void:
	pass


func cl_fire(_id: int, _lit: bool) -> void:
	pass
