extends "res://src/world.gd"
## The world with its self-tests added. Each `--test-NAME` option plays a
## part of the game by itself and prints lines beginning TEST, which
## tools/test.ps1 reads to say whether it passed. Nothing here runs in an
## ordinary game: main.gd uses this script only when a test is asked for.


## Run whichever test the command line asked for.
func _start_tests(on: Dictionary, shot_path: String, delay: float, look_at: int, show_menu: bool) -> void:
	if dedicated and get_parent().test_port and "--test-load-duel" in OS.get_cmdline_user_args():
		_prepare_load_duel()
	if on["settings"]:
		_test_settings(shot_path)
	elif on["speed"]:
		_test_speed()
	elif on["bow"]:
		_test_bow()
	elif on["hold"]:
		_test_hold(shot_path)
	elif on["skin"]:
		_test_skin(shot_path)
	elif on["items"]:
		_test_items(shot_path)
	elif on["war"]:
		_test_war(shot_path)
	elif on["realwar"]:
		_test_realwar()
	elif on["weapons"]:
		_test_weapons()
	elif on["blows"]:
		_test_blows()
	elif on["torch"]:
		_test_torch()
	elif on["night"]:
		_test_night()
	elif on["animals"]:
		_test_animals()
	elif on["beasts"]:
		_test_beasts()
	elif on["hunt"]:
		_test_hunt()
	elif on["warpets"]:
		_test_warpets()
	elif on["windup"]:
		_test_windup()
	elif on["pack"]:
		_test_pack(shot_path)
	elif on["farm"]:
		_test_farm(shot_path)
	elif on["meals"]:
		_test_meals(shot_path)
	elif on["wilds"]:
		_test_wilds()
	elif on["gather"]:
		_test_gather(shot_path)
	elif on["chart"]:
		_test_chart(shot_path)
	elif on["raft"]:
		_test_raft(shot_path)
	elif on["weather"]:
		_test_weather(shot_path)
	elif on["kinds"]:
		_test_kinds(shot_path)
	elif on["finds"]:
		_test_finds(shot_path)
	elif on["talk"]:
		_test_talk(shot_path)
	elif on["town"]:
		_test_town(shot_path)
	elif on["jobs"]:
		_test_jobs(shot_path)
	elif on["spend"]:
		_test_spend(shot_path)
	elif on["boing"]:
		_test_boing()
	elif on["skiff"]:
		_test_skiff(shot_path)
	elif on["planets"]:
		_test_planets(shot_path)
	elif on["ride"]:
		_test_ride()
	elif on["prices"]:
		_test_prices(shot_path)
	elif on["party"]:
		_test_party(shot_path)
	elif on["works"]:
		_test_works(shot_path)
	elif on["siege"]:
		_test_siege(shot_path)
	elif on["ranks"]:
		_test_ranks(shot_path)
	elif on["places"]:
		_test_places(shot_path)
	elif on["house"]:
		_test_house(shot_path)
	elif on["seen"]:
		_test_seen(shot_path)
	elif on["far"]:
		_test_far()
	elif on["pieces"]:
		_test_pieces()
	elif on["moves"]:
		_test_moves()
	elif on["saving"] > 0:
		_test_saving(on["saving"])
	elif on["civ"]:
		_test_civ(shot_path)
	elif on["civs"]:
		_test_civs(shot_path)
	elif on["market"]:
		_test_market(shot_path)
	elif on["trade"]:
		_test_trade(shot_path)
	elif testing:
		_run_debug(shot_path, delay, on["harvest"], on["survival"], look_at, show_menu, on["taming"], on["fishing"], on["cheat"], on["skills"], on["death"])


## `--test-harvest` gathers from the nearest resource and prints the result.
## `--test-survival` crafts everything, fights a wolf, and builds a small house.
## `--screenshot=PATH` saves an image and quits, looking at a house or another
## player if there is one. `--delay=SECONDS` sets how long to wait first.
func _run_debug(shot_path: String, delay: float, test_harvest: bool, test_survival: bool, look_at: int, show_menu: bool, test_taming: bool, test_fishing: bool, test_cheat: bool, test_skills: bool, test_death: bool) -> void:
	await get_tree().create_timer(delay).timeout
	if test_harvest:
		var best: Dictionary = field.nearest(player.global_position, ResourceScript.Kind.TREE)
		player.global_position = best["pos"] + Vector3(1.5, 0.5, 0.0)
		await get_tree().create_timer(0.5).timeout
		request_harvest(best["id"])
		await get_tree().create_timer(1.0).timeout
		print("TEST harvest: inventory=%s stock_left=%d shown=%s players=%d" % [player.inventory, stock_of(best), nodes[best["id"]].stock if nodes.has(best["id"]) else "not made", remote_players.size() + 1])
	if test_cheat:
		# Ask for things this character cannot pay for; nothing should come.
		request("craft", 2)
		request_place("floor", player.global_position + Vector3(3.0, 0.0, 0.0), 0.0)
		request("fish_done", "WASD")
		request("eat")
		await get_tree().create_timer(1.0).timeout
		print("TEST cheat: inventory=%s structures=%d" % [player.inventory, structures.size()])
	if test_death:
		await _test_death(shot_path)
	elif shot_path != "" and "--view-gate" in OS.get_cmdline_user_args() and not towns.is_empty():
		# Review the third-person outfit, grass and town skyline together.
		var centre: Vector3 = towns[0].position
		var view := centre + Vector3(2.8, 0.0, -30.0)
		view.y = terrain.ground_at(view.x, view.z) + 0.3
		player.global_position = view
		player.third = true
		player.look_at_point(centre + Vector3(0, 3.0, -19.5))
		await get_tree().create_timer(2.0).timeout
	elif look_region > 0:
		# `--region=N` stands at the nearest tree of that region's own tier.
		var tree: Dictionary = _nearest_resource(ResourceScript.Kind.TREE, look_region)
		var at: Vector3 = tree["pos"] + Vector3(7.0, 0.0, 7.0)
		player.global_position = Vector3(at.x, terrain.height_at(at.x, at.z) + 0.6, at.z)
		await get_tree().create_timer(0.3).timeout
		player.look_at_point(tree["pos"] + Vector3(0.0, 2.5, 0.0))
		await get_tree().create_timer(2.5).timeout
		var beast = nearest_threat(player.global_position, 400.0)
		print("TEST region: %s tree='%s' nearest_predator='%s' health=%.0f bite=%.0f" % [terrain.REGION_NAME[look_region], nodes[tree["id"]].label() if nodes.has(tree["id"]) else "not made", beast.creature_name(), beast.max_health(), beast.bite()])
	elif test_skills:
		await _test_skills(shot_path)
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
				# A shadowcat looked at by day has already gone; bring it back to be seen.
				c._show_state()
				c.model.visible = true
				var big: float = CreatureScript.KIND_SCALE[c.kind]
				var beside: Vector3 = c.global_position + c.global_transform.basis * Vector3(1.9, 0.0, -1.3) * big
				player.global_position = Vector3(beside.x, maxf(terrain.height_at(beside.x, beside.z), c.global_position.y - 0.4) + 0.3, beside.z)
				await get_tree().create_timer(0.6).timeout
				player.look_at_point(c.global_position + Vector3(0.0, 0.75 * big, 0.0))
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
		if "--sample-frames" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
			# Let streaming finish before timing the rendered view in wall time.
			for frame in 150:
				await RenderingServer.frame_post_draw
			var times := PackedFloat64Array()
			var calls := PackedInt32Array()
			var start := Time.get_ticks_usec()
			for frame in 120:
				await RenderingServer.frame_post_draw
				var now := Time.get_ticks_usec()
				times.append((now - start) / 1000.0)
				start = now
				calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			times.sort()
			calls.sort()
			print("TEST frame sample: median_ms=%.2f p95_ms=%.2f median_draws=%d" % [times[59], times[113], calls[59]])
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
		print("TEST storage: bags=%d chest=%s weight=%.0f wear=%s" % [bags.size(), stored, player.carried_weight, player.wear])
		print("TEST character: day=%d health=%.0f hunger=%.0f inventory=%s at=%s" % [day, player.health, player.hunger, player.inventory, player.global_position.round()])
		var levels := PackedStringArray()
		for skill in Skills.NAMES:
			if int(player.skills.get(skill, 0)) > 0:
				levels.append("%s %d (%d xp)" % [skill, Skills.level_of(player.skills, skill), player.skills[skill]])
		print("TEST skills: %s" % ", ".join(levels))
		var by_tier := [0, 0, 0, 0, 0, 0]
		for c in creatures:
			by_tier[c.tier] += 1
		print("TEST world: region=%s facing=%s animals_by_region=%s resources=%d fps=%d draw_calls=%d frame_ms=%.1f" % [terrain.REGION_NAME[maxi(player.region, 1)], player.heading(), by_tier.slice(1), nodes.size(), Performance.get_monitor(Performance.TIME_FPS), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
		var playing: Array = []
		for node in find_children("*", "", true, false):
			if (node is AudioStreamPlayer or node is AudioStreamPlayer3D) and node.playing and not node.stream_paused:
				for sound in Sounds.cache:
					if Sounds.cache[sound] == node.stream:
						playing.append("%s %.0fdB" % [sound, node.volume_db])
		print("TEST sound: muted=%s playing=%s" % [AudioServer.is_bus_mute(0), playing])
		_test_capture(shot_path)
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
		if c.kind == CreatureScript.Kind.WOLF and c.legend < 0 and c.is_alive():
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
	print("TEST pet index: %s" % (tame_animals.get(wolf.index) == wolf))
	print("TEST tame: owner=%d me=%d label='%s' health=%.0f meat_left=%d" % [wolf.owner_id, multiplayer.get_unique_id(), wolf.label.text, player.health, player.inventory["Raw Meat"]])

	# Walk off; it should come along. The rest of its pack is still wild and
	# still bites, so the test player is patched up before each part.
	_char(1)["health"] = 100.0
	# Inland: a wolf will not follow anyone into the sea.
	player.global_position += _test_inland(player.global_position, 14.0)
	player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 0.6
	await get_tree().create_timer(4.0).timeout
	var follow_gap: float = wolf.global_position.distance_to(player.global_position)
	var health_after_walk: float = player.health
	_char(1)["health"] = 100.0
	request_command(wolf.index)
	await get_tree().create_timer(0.5).timeout
	var wolf_at: Vector3 = wolf.global_position
	player.global_position += _test_inland(player.global_position, 10.0)
	player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 0.6
	await get_tree().create_timer(3.0).timeout
	print("TEST follow: gap_after_follow=%.1f health_after_walk=%.0f staying=%s moved_while_staying=%.1f" % [follow_gap, health_after_walk, wolf.staying, wolf.global_position.distance_to(wolf_at)])
	# Pushed off its spot, it goes back there. The wild pack is put down
	# first: one of them near the spot is a thing it would guard against
	# before it went back.
	var spot: Vector3 = wolf.stay_at
	for c in creatures:
		if not c.is_tame() and not c.kind in CreatureScript.PREY and c.is_alive() and c.global_position.distance_to(spot) < 60.0:
			c.take_damage(100000.0)
	_char(1)["health"] = 100.0
	wolf.global_position += _test_inland(wolf.global_position, 12.0)
	# Onto the ground there, not into the side of a hill.
	wolf.global_position.y = terrain.height_at(wolf.global_position.x, wolf.global_position.z) + 0.6
	var pushed: float = wolf.global_position.distance_to(spot)
	await get_tree().create_timer(4.0).timeout
	print("TEST stays put: pushed=%.0f back_gap=%.1f" % [pushed, wolf.global_position.distance_to(spot)])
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
	# A practised angler lands no better fish than the rod will hold.
	request("test_xp", {"Fishing": Skills.xp_for(35)})
	await get_tree().create_timer(0.3).timeout
	var angler: Dictionary = _char(1)
	var plain: int = fish_top(angler)
	angler["inventory"]["Copper Rod"] = 1
	var copper: String = "%s tier %d" % [Items.best_rod(angler["inventory"]), fish_top(angler)]
	angler["inventory"]["Star Rod"] = 1
	var star: String = "%s tier %d" % [Items.best_rod(angler["inventory"]), fish_top(angler)]
	angler["inventory"].erase("Copper Rod")
	angler["inventory"].erase("Star Rod")
	print("TEST rods: Fishing level %d: a plain rod lands tier %d, %s, %s; uses %d, %d, %d" % [Skills.level_of(player.skills, "Fishing"), plain, copper, star, Items.max_uses("Fishing Rod"), Items.max_uses("Copper Rod"), Items.max_uses("Star Rod")])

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
		_test_capture(shot_path)
	request("offer_cancel", hud.market.state["mine"][0][0])
	await get_tree().create_timer(0.4).timeout
	print("TEST cancelled: inventory=%s offers=%d" % [player.inventory, hud.market.state["mine"].size()])
	# A tool can be offered unused, and not worn. Two carried: when the worn
	# one breaks the other is new.
	request("offer", ["sell", "Stone Axe", 1, 40])
	await get_tree().create_timer(0.4).timeout
	var unused: String = "axes=%d offers=%d" % [player.count("Stone Axe"), hud.market.state["mine"].size()]
	for offer in hud.market.state["mine"]:
		if offer[2] == "Stone Axe":
			request("offer_cancel", offer[0])
	await get_tree().create_timer(0.4).timeout
	request("test_wear", {"Stone Axe": 1})
	request("offer", ["sell", "Stone Axe", 1, 40])
	await get_tree().create_timer(0.4).timeout
	var worn: String = "axes=%d offers=%d message='%s'" % [player.count("Stone Axe"), hud.market.state["mine"].size(), player.message]
	_char(1)["inventory"]["Stone Axe"] = 2
	_wear(1, "Stone Axe")
	print("TEST gear: unused: %s; worn: %s; two, and one breaks: axes=%d worn=%s" % [unused, worn, int(_char(1)["inventory"]["Stone Axe"]), _char(1)["wear"].has("Stone Axe")])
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
	_test_regional_trade()
	save_world()
	get_tree().quit()


# Both peers reach each checkpoint before either proceeds. Reliable channel
# zero orders the ready/ack packets after the preceding gameplay RPCs. Retry
# ready while the host is still in an earlier stage (e.g. taking a screenshot).
func _sync_test(stage: String, settle := 0.0) -> void:
	var api := multiplayer as SceneMultiplayer
	var peer: int = remote_players.keys()[0] if is_host and not remote_players.is_empty() else 1
	var token := ("checkpoint/" + stage).to_ascii_buffer()
	var ready := {}
	var sync := func(id: int, packet: PackedByteArray):
		if id == peer and packet == token:
			ready[id] = true
	api.peer_packet.connect(sync)
	var deadline := Time.get_ticks_msec() + 30000
	while not ready.has(peer):
		if Time.get_ticks_msec() >= deadline or not remote_players.has(peer):
			api.peer_packet.disconnect(sync)
			push_error("Test peer unavailable at " + stage)
			get_tree().quit(1)
			await get_tree().process_frame
			return
		if not is_host:
			api.send_bytes(token,peer)
		await get_tree().create_timer(0.08).timeout
	api.peer_packet.disconnect(sync)
	if is_host:
		api.send_bytes(token,peer)
	# Movement, map snapshots and visual transitions have their own clocks.
	if settle > 0.0:
		await get_tree().create_timer(settle).timeout


## `--test-party`, with two players: they become friends, form a party, share
## experience and a hunt while near and not while apart, see each other on
## the map, speak to the party, and part again.
func _test_party(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await _sync_test("party")
	var other: int = remote_players.keys()[0]
	var them: String = player_names[other]
	var ui = hud.social
	var town = towns[0]
	_test_go(town.position + Vector3(-1.5 if is_host else 1.5, 0.0, -3.0))

	# Friends: one asks, the other sees it in the window and agrees.
	var asked := ""
	await _sync_test("party/meet", 1.0)
	if is_host:
		hud.chat_send("/friend nobody at all")
		await get_tree().create_timer(0.3).timeout
		asked = player.message
		hud.chat_send("/friend " + them)
	await _sync_test("party/friend request")
	if not is_host:
		asked = player.message
		request("social_open")
	await _sync_test("party/friend window")
	if not is_host:
		asked += "' in the window %s open=%s '" % [ui.state["asks"], ui.panel.visible]
		request("friend_ask", them)
	await _sync_test("party/accepted")
	request("social_look")
	await _sync_test("party/friends")
	print("TEST friends: first '%s'; now %s; message '%s'" % [asked, ui.state["friends"].map(func(f): return [f[1], f[2], f[3]]), player.message])
	if not is_host:
		hud.toggle_menu()

	# A party: one asks, the other joins.
	await _sync_test("party/friends read")
	if is_host:
		hud.chat_send("/party " + them)
	await _sync_test("party/invitation")
	var invited := ""
	if not is_host:
		invited = player.message
		request("social_look")
	await _sync_test("party/party window")
	if not is_host:
		invited += "' and in the window '%s" % ui.state["invite"]
		hud.chat_send("/join")
	await _sync_test("party/joined")
	request("social_open" if is_host else "social_look")
	await _sync_test("party/roster")
	if ui.state.get("friends",[]).is_empty() or ui.state.get("party",[]).is_empty():
		push_error("Missing friend or party after joining")
		get_tree().quit(1)
		return
	print("TEST party: asked '%s'; with %s; friend row says in party=%s; message '%s'%s" % [invited, ui.state["party"].map(func(m): return [m[1], m[2]]), ui.state["friends"][0][3], player.message, "; on the server %s" % [social.parties.values().map(func(p): return p.size())] if is_host else ""])
	if is_host:
		if shot_path != "":
			await get_tree().create_timer(0.2).timeout
			_test_capture(shot_path)
		hud.toggle_menu()

	# Experience and a hunt, shared with whoever is near.
	var skill := func(of: int, which: String) -> int: return int(_char(of)["skills"].get(which, 0))
	await _sync_test("party/roster read")
	if is_host:
		var target = creatures[0]
		var opening: bool = not combat.battle.link(self, 1, target) and combat.battle.link(self, other, target) and target.link_until == 0.0
		var rescue: Dictionary = _char(other)
		rescue.health = 0.0
		var down: bool = combat.battle.down(self, other)
		_do(other, "ascend", ["path", 0])
		down = down and Ascension.selected(rescue) == -1
		print("TEST crossfire: %s down=%s" % [opening, down])
	if not is_host:
		await _test_until(func(): return player.down_left > 0)
		print("TEST downed client: %s" % (player.down_left > 0))
	await _sync_test("party/down")
	if is_host:
		var before_rescue: Vector3 = player.global_position
		player.global_position = player_position(other) + Vector3(0.8, 0, 0)
		_char(1).stamina = 100.0
		request("bandage")
		print("TEST rescue: %s" % (_char(other).health == 35.0 and _char(1).stamina == 80.0 and not combat.battle.fallen.has(other)))
		player.global_position = before_rescue
	else:
		await _test_until(func(): return player.down_left == 0)
		print("TEST back up: %s" % (player.down_left == 0))
	await _sync_test("party/revived", 0.35)
	if is_host:
		_char(other)["jobs"] = {"Southport": {"test": {"what": CreatureScript.Kind.WOLF, "have": 0, "need": 3}}}
		# Somebody who has done nothing has no share; once they have
		# earned something of their own they do.
		_xp(1, "Foraging", 100.0)
		var idle: int = skill.call(other, "Foraging")
		_xp(other, "Foraging", 5.0)
		_xp(1, "Foraging", 100.0)
		print("TEST idle: standing by, the other had %d of 100 Foraging; having earned 5, they have %d and the earner %d" % [idle, skill.call(other, "Foraging"), skill.call(1, "Foraging")])
		_xp(1, "Hunting", 100.0)
		_xp(1, "Crafting", 100.0)
		_xp(1, "Combat", 1.0)
		_kill_counts(1, CreatureScript.Kind.WOLF)
	await _sync_test("party/shared xp")
	if is_host:
		print("TEST shared: of 100 Hunting, 100 Crafting and 1 Combat the earner has %d, %d, %d and the other %d, %d, %d; the other's hunt has %d of 3" % [skill.call(1, "Hunting"), skill.call(1, "Crafting"), skill.call(1, "Combat"), skill.call(other, "Hunting"), skill.call(other, "Crafting"), skill.call(other, "Combat"), _char(other)["jobs"]["Southport"]["test"]["have"]])
	else:
		print("TEST shared: this game was told of Hunting %d, Crafting %d" % [int(player.skills.get("Hunting", 0)), int(player.skills.get("Crafting", 0))])
		_test_go(town.position + Vector3(120.0, 0.0, -3.0))
	await _sync_test("party/separated", 2.0)
	if is_host:
		_xp(1, "Hunting", 100.0)
		_kill_counts(1, CreatureScript.Kind.WOLF)
	request("social_look")
	var map_by := Time.get_ticks_msec() + 6000
	var here := Vector2(player.global_position.x, player.global_position.z)
	while Time.get_ticks_msec() < map_by:
		if friends.has(other) and friends[other].distance_to(here) >= 120 and friend_kinds.get(other,0) == 6:
			break
		await get_tree().process_frame
	await _sync_test("party/map")
	var far: float = friends.get(other, Vector2.INF).distance_to(Vector2(player.global_position.x, player.global_position.z))
	if is_host:
		print("TEST listed: '%s'" % hud.party_lines().replace("\n", " / "))
		print("TEST apart: the other has Hunting %d, hunt %d of 3; they are '%s'; on the map %d m off, shown as %s" % [skill.call(other, "Hunting"), _char(other)["jobs"]["Southport"]["test"]["have"], ui.state["party"][0][2], roundi(far), friend_kinds.get(other, 0)])
		hud.chat_send("/p Are you there?")
	else:
		print("TEST listed: '%s'" % hud.party_lines().replace("\n", " / "))
		print("TEST apart: the other is '%s'; on the map %d m off, shown as %s" % [ui.state["party"][0][2], roundi(far), friend_kinds.get(other, 0)])
	await _sync_test("party/chat")
	var heard: Array = hud.chat_lines[-1] if not hud.chat_lines.is_empty() else []
	var said: String = "%s: %s" % [hud.CHAT_NAMES[heard[0]], heard[2]] if not heard.is_empty() else ""

	# Leaving ends a party of two, and friends can be undone.
	if not is_host:
		hud.chat_send("/leave")
	await _sync_test("party/left")
	var parted: String = player.message
	if is_host:
		hud.chat_send("/p Hello?")
	request("social_look")
	await _sync_test("party/empty roster")
	var alone: String = "%s '%s'" % [ui.state["party"], player.message if is_host else ""]
	if is_host:
		hud.chat_send("/unfriend " + them)
	var goodbye: String = player.message
	await _sync_test("party/unfriended")
	request("social_look")
	# Map snapshots are periodic and independent of the social window RPC.
	var clear_by := Time.get_ticks_msec() + 6000
	while friends.has(other) and Time.get_ticks_msec() < clear_by:
		await get_tree().process_frame
	await _sync_test("party/cleared map")
	print("TEST parted: heard '%s'; then '%s'; party %s; friends %s%s" % [said, parted, alone, ui.state["friends"], "; message '%s'; on the server parties %d, shown on the map %s" % [goodbye, social.parties.size(), friends.keys()] if is_host else "; shown on the map %s" % [friends.keys()]])
	if true:
		# With no party any more nothing is listed; the hunt in hand can be
		# asked for; and the button goes round the channels of somebody in
		# no civilization.
		var listed: String = hud.party_lines()
		request("hunts")
		await get_tree().create_timer(0.4).timeout
		var round: Array = []
		hud.chat_channel = 0
		for n in 3:
			hud._next_channel()
			round.append(hud.chat_channel)
		print("TEST after: listed '%s'; hunts '%s'; the button goes %s" % [listed, player.message, round])
		print("TEST hunts shown: '%s' shown=%s" % [hud.hunt_label.text.replace("\n", " / "), hud.hunt_label.visible])
	hud.close_menu()
	await _sync_test("commons")
	request("commons",["match",0])
	if is_host:
		request("commons",["send",them,"Meet at the vault"])
	await get_tree().create_timer(1.0).timeout
	var matched: bool = not commons.marker.is_empty() and commons.marker.get("point") == vaults[0].hollow.position
	if is_host:
		var me = _char(1)
		var ally = _char(other)
		var inbox: Array = ally.get("inbox",[])
		var mailed: bool = inbox.size() == 1 and inbox[0][2] == "Meet at the vault" and not me.has("inbox")
		var team: int = social.party_of.get(peer_key[1],0)
		commons.completed(1,0)
		var shared: bool = commons.marker.get("progress") == "1/2"
		commons.completed(other,0)
		shared = shared and commons.marker.is_empty() and not commons.goals.has(team)
		var before_me: int = me.inventory.get("Lumen Crystal",0)
		var before_them: int = ally.inventory.get("Lumen Crystal",0)
		commons.boss([1,other])
		var loot: bool = me.inventory.get("Lumen Crystal",0) == before_me+1 and ally.inventory.get("Lumen Crystal",0) == before_them+1
		print("TEST commons: match=%s mail=%s goal=%s loot=%s" % [matched,mailed,shared,loot])
		await get_tree().create_timer(4.0).timeout
	else:
		request("commons",["tab",1])
		await get_tree().create_timer(0.5).timeout
		print("TEST post panel: %s" % (hud.social.commons_panel != null and hud.social.commons_panel.visible and hud.social.paper != null))
		request("test_set",{"Fiber":6})
		request("enqueue",[_recipe("Bandage"),2,false])
		await get_tree().create_timer(0.4).timeout
		var visible: bool = hud.queue_line.visible and hud.queue_line.text.contains("Bandage")
		await get_tree().create_timer(1.7).timeout
		print("TEST remote queue: %s" % (visible and not hud.queue_line.visible and player.count("Bandage") == 2 and player.count("Fiber") == 0))
	get_tree().quit()


## `--test-prices` makes sales at the exchange over several days and reads
## back what the window says each day sold for.
func _test_prices(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var town = towns[0]
	var market = hud.market
	# Someone to buy from, who is not here.
	characters["test-seller"] = {"collect": {}}
	request("test_set", {"Coins": 5000, "Wood": 3})
	player.global_position = town.exchange.global_position + Vector3(0.0, 0.6, -2.0)
	await get_tree().create_timer(0.5).timeout
	market.picked = "Stone"
	request("exchange_open")
	await get_tree().create_timer(0.4).timeout
	print("TEST before: history of %s=%s words='%s' list='%s'" % [market.history_of, market.history, market.past.text, _test_goods_note("Stone")])

	var first: int = day
	time_of_day = 12.0
	# The day, the thing, the price, and how many.
	for deal in [[0, "Stone", 4, 10], [1, "Stone", 6, 5], [1, "Stone", 5, 5], [3, "Stone", 3, 20], [4, "Wood", 5, 6], [5, "Wood", 3, 6], [5, "Stone", 7, 8], [5, "Stone", 9, 2]]:
		day = first + deal[0]
		offers[next_offer_id] = {"id": next_offer_id, "key": "test-seller", "kind": "sell", "item": deal[1], "amount": deal[3], "price": deal[2]}
		next_offer_id += 1
		request("offer", ["buy", deal[1], deal[3], deal[2]])
		await get_tree().create_timer(0.15).timeout
	await get_tree().create_timer(0.4).timeout
	print("TEST sold: stone %d, coins %d; history of %s=%s; book stone=%s wood=%s" % [player.count("Stone"), player.count("Coins"), market.history_of, market.history, market.state["book"].get("Stone", {}), market.state["book"].get("Wood", {})])
	print("TEST words: '%s'; in the list stone '%s', wood '%s'; chart rows %d over %d days" % [market.past.text.replace("\n", " / "), _test_goods_note("Stone"), _test_goods_note("Wood"), market.chart.rows.size(), market.chart.span])
	var pointed: Array = []
	for ago in [3, 2, 0]:
		market.chart.point_at(34.0 + (market.chart.span - 1 - ago + 0.5) * (market.chart.size.x - 34.0) / market.chart.span)
		pointed.append(market.chart.words_for(market.chart.pointed))
	print("TEST pointed at: '%s'; '%s'; '%s'; off the chart '%s'" % [pointed[0], pointed[1], pointed[2], market.chart.words_for(-1)])
	if shot_path != "":
		await get_tree().create_timer(0.3).timeout
		_test_capture(shot_path)
	market.chart.pointed = -1

	# Picking another thing asks for its days.
	market._on_pick("Wood")
	await get_tree().create_timer(0.4).timeout
	var wood: String = "%s=%s '%s'" % [market.history_of, market.history, market.past.text.replace("\n", " / ")]
	market._on_pick("Iron Bar")
	await get_tree().create_timer(0.4).timeout
	print("TEST picked: %s; then %s=%s '%s'" % [wood, market.history_of, market.history, market.past.text])
	market._on_pick("Stone")

	# Days go by and the old ones are forgotten; the last price is not.
	day = first + 16
	request("exchange_look", "Stone")
	await get_tree().create_timer(0.4).timeout
	var later: String = str(market.history)
	day = first + 30
	request("exchange_look", "Stone")
	await get_tree().create_timer(0.4).timeout
	var gone: String = "%s '%s'" % [market.history, market.past.text]
	request("exchange_open")
	await get_tree().create_timer(0.4).timeout
	var last: int = market.state["book"]["Stone"]["last"]
	# A sale then starts the log afresh.
	offers[next_offer_id] = {"id": next_offer_id, "key": "test-seller", "kind": "sell", "item": "Stone", "amount": 1, "price": 8}
	next_offer_id += 1
	request("offer", ["buy", "Stone", 1, 8])
	await get_tree().create_timer(0.4).timeout
	print("TEST later: after 16 days %s; after 30 %s, last still %d; a sale then %s, kept on the server %s" % [later, gone, last, market.history, price_log["Stone"].size()])

	# Not from across the square, and not for what the exchange does not take.
	market.history = ["nothing"]
	request("exchange_look", "Coins")
	_test_go(town.exchange.global_position + Vector3(0.0, 0.0, -16.0))
	await get_tree().create_timer(0.5).timeout
	request("exchange_look", "Stone")
	await get_tree().create_timer(0.4).timeout
	# What is kept comes back the same from a save.
	var kept: bool = bytes_to_var(var_to_bytes(price_log)) == price_log
	print("TEST refused: for coins and from 16 m off the answer was %s; saved and read the same=%s" % [market.history, kept])
	characters.erase("test-seller")
	get_tree().quit()


## What the exchange's list says beside a thing.
func _test_goods_note(item: String) -> String:
	for card in hud.market.goods.get_children():
		if not card.is_queued_for_deletion() and card.get_meta("name").text == item:
			return card.get_meta("tag").text
	return "?"


## Wait until `done` says so, or `most` seconds have gone by.
func _wait_until(done: Callable, most: float) -> void:
	var until: int = Time.get_ticks_msec() + int(most * 1000.0)
	while not done.call() and Time.get_ticks_msec() < until:
		await get_tree().create_timer(0.1).timeout


## `--test-trade` is run by a host and a client together: one sells at the
## exchange, the other buys, and then they swap goods hand to hand.
func _test_trade(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(1.0).timeout
	var town = towns[0]
	var side: float = -1.0 if is_host else 1.0
	request("test_set", {"Stone": 30} if is_host else {"Coins": 100, "Wood": 5})
	hud.market.picked = "Stone"
	player.global_position = town.exchange.global_position + Vector3(side, 0.6, -2.0)
	await get_tree().create_timer(1.5 if is_host else 3.0).timeout
	request("exchange_open")
	if is_host:
		request("offer", ["sell", "Stone", 10, 4])
		await _test_until(func(): return not offers.is_empty())
	# The resting sell order sets the price. Neither peer may collect
	# before the server has matched the buyer, even with uneven drawing.
	await _sync_test("trade/listed")
	if is_host:
		await _test_until(func(): return last_price.has("Stone"))
	else:
		request("offer", ["buy", "Stone", 6, 5])
		await _test_until(func(): return player.count("Stone") > 0)
	request("collect")
	await _test_until(func(): return hud.market.history_of == "Stone" and not hud.market.history.is_empty())
	print("TEST exchange: inventory=%s offers=%s last_stone=%s history of %s=%s" % [player.inventory, hud.market.state["mine"], hud.market.state["book"].get("Stone", {}), hud.market.history_of, hud.market.history])
	hud.toggle_menu()

	await get_tree().create_timer(0.5 if is_host else 1.0).timeout
	# Each step waits for the one before it to be seen, not only for a time:
	# on a slow machine (software drawing, as on CI) the two games drift
	# seconds apart. An ask lasts 30 seconds, so it is made again until the
	# other has asked too and the trade opens.
	for ask in 30:
		if hud.market.trade.visible:
			break
		request("trade_ask")
		await _wait_until(func(): return hud.market.trade.visible, 4.0)
	request("trade_add", ["Stone", 5] if is_host else ["Wood", 5])
	request("trade_add", ["Stone", 999] if is_host else ["Coins", -3])
	await _wait_until(func(): return not hud.market.trade_state.get("mine", {}).is_empty() and not hud.market.trade_state.get("theirs", {}).is_empty(), 30.0)
	await get_tree().create_timer(1.5).timeout
	print("TEST trade offers: %s" % hud.market.trade_state)
	if shot_path != "":
		_test_capture(shot_path)
	request("trade_ok")
	await _wait_until(func(): return not hud.market.trade.visible, 30.0)
	await get_tree().create_timer(0.5).timeout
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


## The stand-in sidecar for --test-boing: it makes game wallets, hands out
## one link to sign and one to export, says the link has been signed once
## `test_signed` is set, and gives every wallet 1.5 BOING.
var test_signed := false
var test_signed_for := ""
var test_sidecar_calls: Array = []
## Once set, the stand-in moves coins too: every payment is done the first
## time it is asked about, and a withdrawal of 13 is over the daily limit.
var test_coins := false
var test_left := 5000
var test_payments := {}
## NFTs for rare finds the stand-in says the game wallet holds: token -> item.
var test_nfts := {}
var test_chronicles: Array = []
## The mini planets the stand-in says each address holds (--test-planets).
var test_planet_nfts := {}


func _test_sidecar(method: String, path: String, body, done: Callable) -> void:
	test_sidecar_calls.append(method + " " + path)
	var reply = null
	if method == "POST" and path == "/api/wallet":
		reply = {"address": "0x" + "cd".repeat(32), "made": true}
	elif method == "POST" and path == "/api/wallet/export":
		reply = {"code": "KEYCODE2", "url": "http://sidecar.test/export/KEYCODE2", "seconds": 600}
	elif method == "POST" and path == "/api/challenge":
		test_signed_for = str(body["character"])
		reply = {"code": "TESTCODE", "url": "http://sidecar.test/link/TESTCODE", "seconds": 600}
	elif path == "/api/link/TESTCODE":
		reply = {"state": "linked", "character": test_signed_for, "address": "0x" + "ab".repeat(32)} if test_signed else {"state": "waiting"}
	elif path.begins_with("/api/balance/"):
		reply = {"balance": "1500000000000000000", "boing": "1.5"}
		if test_coins:
			reply["coins"] = "40"
	elif path.begins_with("/api/bank"):
		reply = {"coins": test_coins, "items": test_coins, "titles": test_coins, "chronicles": test_coins, "names": test_coins, "planets": test_planets_on, "left": test_left}
	elif path.begins_with("/api/planets/"):
		reply = {"planets": test_planet_nfts.get(path.trim_prefix("/api/planets/"), [])}
	elif test_coins and method == "POST" and path == "/api/chronicle":
		test_chronicles.append(body)
		reply = {"id": body["id"], "state": "done", "uri": "boing://blob/0x" + "c4".repeat(32)}
	elif path.begins_with("/api/items/"):
		var list: Array = []
		for token in test_nfts:
			list.append({"token": token, "item": test_nfts[token]})
		reply = {"items": list}
	elif test_coins and method == "POST" and path in ["/api/item/out", "/api/item/in", "/api/title", "/api/charter", "/api/name"]:
		var kind: String = {"/api/item/out": "item_out", "/api/item/in": "item_in", "/api/title": "title", "/api/charter": "charter", "/api/name": "name"}[path]
		test_payments[str(body["id"])] = {"kind": kind, "amount": 0, "item": body.get("item", ""), "token": body.get("token", "0x" + "5e".repeat(32))}
		reply = {"id": body["id"], "state": "pending"}
	elif test_coins and method == "POST" and (path == "/api/withdraw" or path == "/api/deposit"):
		if path == "/api/withdraw" and int(body["amount"]) == 13:
			done.call_deferred(409, {"error": "limit", "left": 5, "words": "You can take out 5 more coins today."})
			return
		test_payments[str(body["id"])] = {"kind": path.trim_prefix("/api/"), "amount": int(body["amount"])}
		reply = {"id": body["id"], "state": "pending", "amount": body["amount"]}
	elif path.begins_with("/api/payment/"):
		var paid = test_payments.get(path.trim_prefix("/api/payment/"))
		if paid != null:
			if not paid.has("counted"):
				paid["counted"] = true
				if paid["kind"] == "withdraw":
					test_left -= int(paid["amount"])
				elif paid["kind"] == "item_out":
					test_nfts[paid["token"]] = paid["item"]
				elif paid["kind"] == "item_in":
					test_nfts.erase(paid["token"])
			reply = {"state": "done", "kind": paid["kind"], "amount": paid["amount"]}
		else:
			done.call_deferred(404, {"error": "no such payment", "state": "unknown"})
			return
	# Answered later, as a real call would be.
	done.call_deferred(200 if reply != null else 404, reply)


## `--test-boing` goes to the bank through a stand-in for the sidecar: the
## character gets a game wallet, asks for its key, links a wallet of its own,
## sees both with their balances, and unlinks its own.
func _test_boing() -> void:
	await get_tree().create_timer(2.0).timeout
	var town = towns[0]
	var c: Dictionary = _char(1)
	var calls := func(start: String) -> int:
		return test_sidecar_calls.filter(func(call_made): return call_made.begins_with(start)).size()
	var wait := func(seconds: float) -> void:
		await get_tree().create_timer(seconds).timeout
	var had: String = c.get("wallet", "")
	_test_go(town.bank.global_position + Vector3(0.0, 0.0, 3.0))
	await wait.call(0.8)
	request("chest_open", -1)
	await wait.call(0.2)
	var first: String = hud.wallet_words()
	await wait.call(0.8)
	var made: String = hud.wallet_words()
	print("TEST boing wallet: had '%s'; first '%s'; then '%s'; kept '%s'; made %d time(s)" % [had, first, made, c.get("wallet", ""), test_sidecar_calls.count("POST /api/wallet")])
	request("boing_export", -1)
	await wait.call(0.5)
	print("TEST boing export: '%s'" % hud.wallet_words())
	request("boing_link", -1)
	await wait.call(0.5)
	var asked: String = hud.wallet_words()
	# Asking twice while a link waits gives the same link, not a new one.
	request("boing_link", -1)
	await wait.call(0.3)
	var challenges: int = calls.call("POST /api/challenge")
	test_signed = true
	await wait.call(boing.POLL_SECONDS + 1.0)
	print("TEST boing link: asked '%s'; challenges %d; then '%s'; kept '%s'" % [asked, challenges, hud.wallet_words(), c.get("boing", "")])
	# The Esc menu shows both wallets too, wherever the player is.
	hud.open_panel(hud.pause_panel)
	await wait.call(0.5)
	print("TEST boing esc: '%s'; coins '%s'" % [hud.you_words(), hud.you_coins.text])
	# News for a window that has been shut leaves it shut.
	hud.close_menu()
	boing._show(1)
	await wait.call(0.3)
	var shut: bool = not hud.chest_panel.visible
	request("chest_open", -1)
	await wait.call(0.3)
	request("boing_unlink", -1)
	await wait.call(0.5)
	print("TEST boing unlink: stayed shut=%s; balances read %d time(s); now '%s'; kept own '%s' game '%s'; message '%s'" % [shut, calls.call("GET /api/balance/"), hud.wallet_words(), c.get("boing", ""), c.get("wallet", ""), player.message])
	# Coins move: take some out, bring some in, and one over the day's limit.
	test_coins = true
	boing.coins_on = null
	boing.bank_read.clear()
	boing.balances.clear()
	request("test_set", {"Coins": 100})
	request("chest_open", -1)
	await wait.call(0.5)
	var offered: String = hud.wallet_words()
	var flow_before: int = int(coin_flow.get("Taken out to BOING", 0))
	request("boing_withdraw", 30)
	await wait.call(0.3)
	var sending: String = hud.wallet_words()
	var held: int = int(c["inventory"].get("Coins", 0))
	var kept: int = c.get("boing_pay", {}).size()
	await wait.call(boing.POLL_SECONDS + 1.0)
	print("TEST boing withdraw: offered '%s'; sending '%s'; coins %d kept %d; then coins %d kept %d; message '%s'; flow %d" % [offered, sending, held, kept, int(c["inventory"].get("Coins", 0)), c.get("boing_pay", {}).size(), player.message, int(coin_flow.get("Taken out to BOING", 0)) - flow_before])
	request("boing_deposit", 20)
	await wait.call(boing.POLL_SECONDS + 1.0)
	print("TEST boing deposit: coins %d kept %d; message '%s'; now '%s'" % [int(c["inventory"].get("Coins", 0)), c.get("boing_pay", {}).size(), player.message, hud.wallet_words()])
	request("boing_withdraw", 13)
	await wait.call(0.5)
	var over: String = player.message
	request("boing_withdraw", 500)
	await wait.call(0.3)
	print("TEST boing limit: coins %d kept %d; over '%s'; too many '%s'" % [int(c["inventory"].get("Coins", 0)), c.get("boing_pay", {}).size(), over, player.message])
	# A title, earned and minted; and a rare find out as an NFT and back in.
	boing.award(peer_key[1], "founder")
	var told: String = player.message
	boing.award(peer_key[1], "founder")
	await wait.call(boing.POLL_SECONDS + 1.0)
	print("TEST boing title: told '%s'; titles %s; minted %d time(s)" % [told, c.get("titles", {}), test_payments.values().filter(func(p): return p["kind"] == "title").size()])
	request("test_set", {"Star Shard": 1})
	await wait.call(0.3)
	request("chest_open", -1)
	await wait.call(0.5)
	var finds: String = hud.wallet_words()
	request("boing_item_out", "Star Shard")
	await wait.call(0.3)
	var gone: int = int(c["inventory"].get("Star Shard", 0))
	await wait.call(boing.POLL_SECONDS + 1.5)
	var held_out: String = hud.wallet_words()
	var after_out: int = int(c["inventory"].get("Star Shard", 0))
	request("boing_item_in", test_nfts.keys()[0] if not test_nfts.is_empty() else "")
	await wait.call(boing.POLL_SECONDS + 1.5)
	print("TEST boing finds: offered '%s'; carried %d then %d; held '%s'; brought in %d, nfts left %d" % [finds, gone, after_out, held_out, int(c["inventory"].get("Star Shard", 0)), test_nfts.size()])
	hud.open_panel(hud.pause_panel)
	await wait.call(0.5)
	print("TEST boing titles esc: '%s'" % hud.you_words())
	hud.close_menu()
	# A civilization led by the player: its charter, and its .boing name.
	civ.civs[990] = {"id": 990, "name": "Test Hold", "color": 0, "members": {peer_key[1]: 2}, "invites": {}, "coins": 0, "points": 0, "unpaid": 0, "founded": cal_day()}
	c["civ"] = 990
	boing.charter(peer_key[1], "Test Hold")
	request("test_set", {"Coins": 400})
	await wait.call(0.3)
	request("chest_open", -1)
	await wait.call(0.5)
	var offer: String = hud.wallet_words()
	request("boing_name", -1)
	await wait.call(0.3)
	var paid: int = int(c["inventory"].get("Coins", 0))
	await wait.call(boing.POLL_SECONDS + 1.5)
	print("TEST boing name: offer has '%s'; coins %d then %d; civ name '%s'; charters %d" % ["Claim test-hold.boing for Test Hold" if offer.contains("Claim test-hold.boing for Test Hold, for a year, to your own wallet or game wallet: 300 coins. [Claim name]") else offer, paid, int(c["inventory"].get("Coins", 0)), civ.civs[990].get("boing_name", ""), test_payments.values().filter(func(p): return p["kind"] == "charter").size()])
	civ.civs.erase(990)
	c["civ"] = 0
	# A house of four pieces in the wild: its deed out, and brought in by
	# somebody else, whose the house then is.
	var spot: Vector3 = town.position + Vector3(260.0, 0.0, 260.0)
	var pieces_made: Array = []
	for i in 4:
		var piece = StructureScript.new()
		piece.kind = "floor" if i == 0 else "wall"
		piece.owner_key = peer_key[1]
		piece.position = spot + Vector3(1.5 * i, 0.0, 0.0)
		structures[970000 + i] = piece
		pieces_made.append(piece)
	var homes: Array = boing.houses(peer_key[1], c)
	request("chest_open", -1)
	await wait.call(0.5)
	var deed_line: String = hud.wallet_words()
	request("boing_deed", 970000)
	await wait.call(boing.POLL_SECONDS + 1.5)
	var in_deed: int = c.get("deeds", {}).values()[0].size() if not c.get("deeds", {}).is_empty() else 0
	var left_houses: int = boing.houses(peer_key[1], c).size()
	var buyer: String = "account:somebody"
	characters[buyer] = {"name": "Somebody", "inventory": {}, "wallet": "0x" + "ef".repeat(32)}
	var token: String = ""
	for t in test_nfts:
		if str(test_nfts[t]).begins_with("Deed "):
			token = t
	var told_buyer: String = boing._deed_in(buyer, str(test_nfts.get(token, "")))
	print("TEST boing deed: houses %d; line has deed=%s; in the deed %d; houses left %d; nft '%s'; buyer told '%s'; owners %s; maker's deeds %d" % [homes.size(), deed_line.contains("Your house of 4 pieces in ") and deed_line.contains("[Deed out]"), in_deed, left_houses, str(test_nfts.get(token, "")).get_slice(":", 1).strip_edges(), told_buyer, pieces_made.map(func(n): return n.owner_key == buyer), c.get("deeds", {}).size()])
	for i in 4:
		structures.erase(970000 + i)
		pieces_made[i].free()
	characters.erase(buyer)
	# The season ends: its history goes out as a chronicle, and the history
	# says where it is kept.
	civ.record("Test Hold was founded")
	boing.season_seen = floori(cal_day() / float(Balance.SEASON_DAYS)) - 0
	boing._chronicle(floori(cal_day() / float(Balance.SEASON_DAYS)))
	await wait.call(boing.POLL_SECONDS * 2 + 1.5)
	var last: Array = civ.annals[civ.annals.size() - 1]
	print("TEST boing chronicle: sent %d; title '%s'; has entry %s; history '%s'" % [test_chronicles.size(), test_chronicles[0]["title"] if not test_chronicles.is_empty() else "", str(test_chronicles[0]["text"]).contains("Test Hold was founded") if not test_chronicles.is_empty() else false, last[1]])
	test_coins = false
	# Away from the bank the bank does nothing.
	_test_go(town.bank.global_position + Vector3(0.0, 0.0, 40.0))
	await wait.call(0.5)
	request("boing_link", -1)
	request("boing_export", -1)
	await wait.call(0.3)
	print("TEST boing away: challenges asked %d, exports %d, wallets made %d in all" % [calls.call("POST /api/challenge"), calls.call("POST /api/wallet/export"), test_sidecar_calls.count("POST /api/wallet")])
	get_tree().quit()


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
	request("civ_banner", [5, 3, 4])
	request("civ_banner", [99, 3, 4])
	request("civ_banner", "a cross")
	request("civ_give", ["Coins", 350])
	request("civ_give", ["Iron Bar", 10])
	await get_tree().create_timer(0.5).timeout
	print("TEST given: %s  inventory=%s" % [hud.civ.state, player.inventory])
	var cloth: Image = BannerScript.texture(1, civ_public["civs"][0]["banner"]).get_image()
	print("TEST banner: %s '%s'; corner=%s arm=%s middle=%s; on the flag=%s" % [civ_public["civs"][0]["banner"], BannerScript.words(civ_public["civs"][0]["banner"]), cloth.get_pixel(2, 2).to_html(false), cloth.get_pixel(2, 19).to_html(false), cloth.get_pixel(30, 22).to_html(false), structures[hall].banner.albedo_texture != null])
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
		_test_capture(shot_path.replace(".png", "-hall.png"))
	request("civ_open")
	await get_tree().create_timer(0.6).timeout
	if shot_path != "":
		_test_capture(shot_path)
	hud.toggle_menu()
	hud.civ.toggle_map()
	await get_tree().create_timer(0.8).timeout
	if shot_path != "":
		_test_capture(shot_path.replace(".png", "-map.png"))
	hud.toggle_menu()

	_test_guild(site)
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


## `--test-jobs`: a town's notice board has three jobs a day, the same
## whenever it is asked and different the next day. Things are handed in for
## coins, once; a hunt is taken, counted as the animals die, and paid at the
## board; and nothing is paid to somebody who is not standing at it.
## `--test-spend` has the smith mend things, rents a second bank box and lets
## the rent run out, and rides with the carter.
func _test_spend(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var town = towns[0]
	var c: Dictionary = _char(1)
	var coins := func() -> int:
		return int(c["inventory"].get("Coins", 0))
	var pause := func() -> void:
		await get_tree().create_timer(0.3).timeout
	# Stand in front of something, looking a little down at it.
	var face := func(thing: Node3D, back: float) -> void:
		hud.close_menu()
		_test_go(thing.global_position + Vector3(0.0, 0.0, back))
		player.rotation.y = 0.0
		player.camera.rotation.x = -0.6
		await get_tree().create_timer(0.8).timeout
	var axe: int = Items.max_uses("Stone Axe")
	var pick: int = Items.max_uses("Iron Pickaxe")
	print("TEST prices: a stone axe half worn %d, nearly gone %d, new %d; an iron pickaxe half worn %d; a torch %d; a pearl %d" % [Items.mend_price("Stone Axe", axe / 2), Items.mend_price("Stone Axe", 1), Items.mend_price("Stone Axe", axe), Items.mend_price("Iron Pickaxe", pick / 2), Items.mend_price("Torch", 5), Items.mend_price("Pearl", 0)])

	if shot_path != "":
		# The back of the square, where the smithy and the wagon stand.
		_test_go(town.position + Vector3(0.0, 0.0, 1.5))
		player.rotation.y = 0.0
		player.camera.rotation.x = -0.12
		await get_tree().create_timer(1.2).timeout
		_test_capture(shot_path.replace(".png", "-square.png"))

	# The smith.
	request("test_set", {"Stone Axe": 1, "Iron Pickaxe": 1, "Bow": 1, "Coins": 2})
	request("test_wear", {"Stone Axe": axe / 2, "Iron Pickaxe": 1})
	await face.call(town.smith, 1.8)
	var asked: String = player.prompt
	player._interact()
	await pause.call()
	var rows: Array = hud.board_state["rows"]
	print("TEST smith: prompt='%s' open=%s title='%s' rows=%s" % [asked, hud.board_panel.visible, hud.board_title.text, rows.map(func(r): return "%s/%d/%s/%s" % [r[1], r[2], r[3], r[4]])])
	request("smith_do", "Stone Axe")
	await pause.call()
	var short: String = player.message
	c["inventory"]["Coins"] = 500
	request("smith_do", "Stone Axe")
	await pause.call()
	var one: String = player.message
	var after_one: int = coins.call()
	var axe_new: bool = not c["wear"].has("Stone Axe") and c["wear"].has("Iron Pickaxe")
	request("test_wear", {"Bow": 40})
	request("smith_do", "all")
	await pause.call()
	var all: String = player.message
	var after_all: int = coins.call()
	var none_worn: bool = c["wear"].is_empty()
	var list_now: int = hud.board_state["rows"].size()
	# Not from the far side of the square.
	request("test_wear", {"Bow": 40})
	var here: Vector3 = player.global_position
	_test_go(here + Vector3(0.0, 0.0, 14.0))
	request("smith_do", "Bow")
	await pause.call()
	print("TEST mended: with 2 coins '%s'; with 500 '%s' coins to %d, axe as new and pickaxe not=%s; all '%s' coins to %d, nothing worn=%s, rows left %d; from 14 m off coins %d" % [short, one, after_one, axe_new, all, after_all, none_worn, list_now, coins.call() - after_all])

	# The bank's second box.
	var stone: float = Items.weight_of("Stone")
	request("test_set", {"Stone": 1000, "Coins": 300})
	await face.call(town.bank, 3.0)
	request("chest_open", -1)
	await pause.call()
	var offer: String = "%s [%s]" % [hud.chest_rent_text.text, hud.chest_rent_button.text]
	request("chest_put", [-1, "Stone", 1000])
	await pause.call()
	var first: float = int(c["bank"].get("Stone", 0)) * stone
	request("bank_rent", -1)
	await pause.call()
	var rented: String = player.message
	var rent_coins: int = coins.call()
	request("chest_put", [-1, "Stone", 1000])
	await pause.call()
	var second: float = int(c["bank"].get("Stone", 0)) * stone
	var terms: String = hud.chest_rent_text.text
	print("TEST box: offered '%s'; one box took %d by weight; renting '%s' coins 300 to %d; two took %d; then '%s'" % [offer, roundi(first), rented, rent_coins, roundi(second), terms])
	day += 8
	request("test_set", {"Stone": 5, "Coins": 1000})
	request("chest_open", -1)
	await pause.call()
	var lapsed: String = "%s [%s]" % [hud.chest_rent_text.text, hud.chest_rent_button.text]
	request("chest_put", [-1, "Stone", 1])
	await pause.call()
	var full: String = player.message
	request("chest_take", [-1, "Stone", 10])
	await pause.call()
	var taken: int = player.count("Stone")
	var asked_for := 0
	for i in 6:
		request("bank_rent", -1)
		await pause.call()
		asked_for += 1
		if player.message.ends_with("already"):
			break
	print("TEST lapsed: eight days on '%s'; one more stone '%s'; ten taken out, carrying %d; paid ahead %d times for %d coins, then '%s'" % [lapsed, full, taken, asked_for - 1, 1000 - coins.call(), player.message])

	# The carter.
	await face.call(town.carter, 2.3)
	asked = player.prompt
	player._interact()
	await pause.call()
	rows = hud.board_state["rows"]
	print("TEST carter: prompt='%s' title='%s' rows=%s; been to %s" % [asked, hud.board_title.text, rows.map(func(r): return "%s/%d/%s/%s" % [r[1], r[2], r[3], r[4]]), c["towns"]])
	var far = towns.filter(func(t): return t.town_name == "Highwatch")[0]
	var near = towns.filter(func(t): return t.town_name == "Westmere")[0]
	request("carter_do", "Westmere")
	var stranger: String = player.message
	# As if they had walked there once.
	c["towns"].append("Westmere")
	c["inventory"]["Coins"] = 5
	request("carter_do", "Westmere")
	var poor: String = player.message
	c["inventory"]["Coins"] = 500
	request("carter_open")
	await pause.call()
	if shot_path != "":
		await get_tree().create_timer(0.5).timeout
		_test_capture(shot_path)
	var put_back: int = corrections
	request("carter_do", "Westmere")
	var set_down: String = player.message
	await get_tree().create_timer(1.0).timeout
	print("TEST rode: unknown town '%s'; with 5 coins '%s'; with 500 '%s', now in '%s', %.0f m from where they were, fare %d of %d, panel open=%s, put back %d times; to %s would be %d" % [stranger, poor, set_down, town_at(player.global_position), player.global_position.distance_to(town.carter.global_position), 500 - coins.call(), carter_fare(town, near), hud.menu_open, corrections - put_back, far.town_name, carter_fare(town, far)])
	# Walking into a town is what makes the carter go there.
	var east = towns.filter(func(t): return t.town_name == "Eastwick")[0]
	_test_go(east.position + Vector3(3.0, 0.0, 3.0))
	await get_tree().create_timer(1.0).timeout
	await face.call(east.carter, 2.3)
	request("carter_open")
	await pause.call()
	print("TEST coins counted: %s; the command says '%s'" % [coin_flow, admin.command("coins")])
	print("TEST walked: been to %s; from %s the carter goes to %s" % [c["towns"], east.town_name, hud.board_state["rows"].filter(func(r): return r[3] == "Ride").map(func(r): return r[0])])
	get_tree().quit()


## `--test-ride`, with two players: the one who joined has the smith mend an
## axe, rents a second box, and rides to another town, and the host sees it.
## `--test-skiff` looks over the three moons (their land, waystones,
## animals, and what grows there), builds a star skiff, finds what it cannot
## yet do, flies to the Ember Moon, mines emberglass there, fits a keel,
## flies on to the Glimmer Moon, comes home by the waystone with the skiff
## after it, and checks that the skiff is saved with its fitting.
func _test_skiff(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var wait := func(seconds: float) -> void:
		await get_tree().create_timer(seconds).timeout
	# The moons.
	var regions: Array = []
	var dry := 0
	var found: Array = []
	var best: Array = []
	for r in range(1, Realms.COUNT + 1):
		var middle: Vector2 = Realms.CENTER[r]
		regions.append(terrain.region_at(middle.x, middle.y))
		if voyage.waystone_point(r).y > 1.5 and terrain.realm_at(voyage.waystone_point(r).x, voyage.waystone_point(r).z) == r:
			dry += 1
		var specials := {}
		var top := 0
		for record in field.on_moon(r):
			if record["special"] != "":
				specials[record["special"]] = true
			top = maxi(top, record["tier"])
		found.append(specials.keys())
		best.append(top)
	var animals := [0, 0, 0, 0]
	var astray := 0
	for animal in creatures:
		animals[animal.realm] += 1
		if animal.realm > 0 and terrain.realm_at(animal.lair.x, animal.lair.z) != animal.realm:
			astray += 1
	var round_trip := 0
	for piece in terrain.all_pieces():
		if terrain.piece_number(terrain.piece_cell(piece)) == piece:
			round_trip += 1
	var name_of: String = ""
	for animal in creatures:
		if animal.realm == 1 and animal.kind == CreatureScript.Kind.WOLF:
			name_of = animal.creature_name()
			break
	print("TEST moons: regions %s; waystones on dry ground %d; animals %s astray %d, an Ember wolf is '%s'; found there %s; best tier %s; pieces %d of %d find their way back" % [regions, dry, animals, astray, name_of, found, best, round_trip, terrain.all_pieces()])

	# Build one just outside the first town.
	var site: Vector3 = _test_site(towns[0].position, 40.0)
	_test_go(site + Vector3(0.0, 0.0, 6.0))
	await wait.call(0.6)
	request("test_xp", {"Building": 2000})
	request("test_set", {"Ironwood": 30, "Cobalt Bar": 12, "Star Bar": 4, "Leather": 6, "Fiber": 20})
	await wait.call(0.3)
	request_place("skiff", site, 0.0)
	await wait.call(0.6)
	var skiff = null
	for node in structures.values():
		if node.kind == "skiff":
			skiff = node
	if skiff == null:
		print("TEST built: no skiff; message '%s'" % player.message)
		get_tree().quit()
		return
	request("skiff_open", skiff.id)
	await wait.call(0.4)
	var rows: Array = hud.board_state.get("rows", []).map(func(row): return "%s/%s/%s/%s" % [row[1], row[2], row[3], row[4]])
	print("TEST built: left %s; open=%s title='%s'; rows %s" % [player.inventory, hud.menu_open, hud.board_title.text, rows])
	hud.close_menu()
	if shot_path != "":
		await _test_view(_test_clear_view(skiff.position, 12.0), skiff.position + Vector3(0.0, 2.6, 0.0), 17.0, shot_path.replace(".png", "-skiff.png"))
		_test_go(skiff.position + Vector3(0.0, 0.0, 6.0))
		await wait.call(0.4)

	# Off to the Ember Moon.
	var before: Vector3 = player.global_position
	request("test_set", {"Starfuel": 3, "Iron Pickaxe": 1, "Star Bar": 4})
	await wait.call(0.3)
	var put_back: int = corrections
	request("skiff_do", "%d:fly:1" % skiff.id)
	await wait.call(2.5)
	var realm_now: int = terrain.realm_at(player.global_position.x, player.global_position.z)
	print("TEST flew: realm %d '%s' %d m from the skiff, which is on realm %d; %d m from home; starfuel left %d; message '%s'; put back %d times" % [realm_now, terrain.REGION_NAME[player.region], roundi(player.global_position.distance_to(skiff.position)), terrain.realm_at(skiff.position.x, skiff.position.z), roundi(before.distance_to(player.global_position)), player.count("Starfuel"), player.message, corrections - put_back])
	if shot_path != "":
		var cone: Vector3 = Realms.centre3(1) + Vector3(-70.0, 0.0, -50.0)
		var from: Vector3 = skiff.position + (skiff.position - cone).normalized() * 14.0 + Vector3(4.0, 0.0, 0.0)
		await _test_view(from, cone + Vector3(0.0, 18.0, 0.0), 20.0, shot_path.replace(".png", "-ember.png"))
		request("test_time", 9.0)

	# Emberglass, from one of its rocks.
	var rock: Dictionary = {}
	for record in field.on_moon(1):
		if record["special"] == "Emberglass" and (rock.is_empty() or record["pos"].distance_to(player.global_position) < rock["pos"].distance_to(player.global_position)):
			rock = record
	_test_go(rock["pos"] + Vector3(1.6, 0.0, 0.0))
	await wait.call(1.0)
	request_harvest(rock["id"])
	await wait.call(0.6)
	var mined: int = player.count("Emberglass")
	# The sea of fire burns.
	var sea := Vector3.ZERO
	for n in 64:
		var a: float = n * TAU / 64.0
		var at: Vector3 = Realms.centre3(1) + Vector3(cos(a), 0.0, sin(a)) * (Realms.RADIUS - 40.0)
		if terrain.height_at(at.x, at.z) < -1.2:
			sea = at
			break
	var health: float = player.health
	player.global_position = Vector3(sea.x, terrain.water_level - 1.0, sea.z)
	await wait.call(2.5)
	print("TEST ember moon: mined emberglass %d; in the sea of fire for a while, health %.0f to %.0f" % [mined, health, player.health])

	# A keel, and on to the Glimmer Moon.
	_test_go(skiff.position + Vector3(0.0, 0.0, 5.0))
	request("test_set", {"Emberglass": 16, "Star Bar": 4, "Starfuel": 3})
	await wait.call(0.6)
	request("skiff_do", "%d:fit:0" % skiff.id)
	await wait.call(0.6)
	var fitted_message: String = player.message
	var rows_now: Array = hud.board_state.get("rows", []).map(func(row): return "%s/%s/%s" % [row[1], row[3], row[4]])
	request("skiff_do", "%d:fly:2" % skiff.id)
	await wait.call(2.5)
	print("TEST fitted: fitted %d shown %s; '%s'; rows %s; then realm %d, skiff on %d, starfuel %d" % [skiff.fitted, skiff.keel.visible, fitted_message, rows_now, terrain.realm_at(player.global_position.x, player.global_position.z), terrain.realm_at(skiff.position.x, skiff.position.z), player.count("Starfuel")])
	if shot_path != "":
		hud.close_menu()
		await _test_view(_test_clear_view(voyage.waystone_point(2), 17.0), voyage.waystone_point(2) + Vector3(0.0, 3.0, 0.0), 19.6, shot_path.replace(".png", "-glimmer.png"))
		var rime: Vector3 = voyage.waystone_point(3)
		await _test_view(rime + Vector3(14.0, 0.0, 16.0), rime + Vector3(0.0, 6.0, 0.0), 23.0, shot_path.replace(".png", "-rime.png"))
		request("test_time", 9.0)
		await wait.call(0.3)

	# Home by the waystone, and the skiff after.
	var stone: Vector3 = voyage.waystone_point(2)
	_test_go(stone + Vector3(0.0, 0.0, 2.6))
	for n in 4:
		player.look_at_point(stone + Vector3(0.0, 1.8, 0.0))
		await wait.call(0.2)
	var prompt: String = player.prompt
	request("waystone", 2)
	await wait.call(2.0)
	var dock: Vector3 = skiff.docks.get(0, Vector3.INF)
	print("TEST home: prompt '%s'; realm %d, %d m from the town; skiff on realm %d, %d m from where it was built; called home %d; '%s'" % [prompt.replace("\n", " / "), terrain.realm_at(player.global_position.x, player.global_position.z), roundi(player.global_position.distance_to(towns[0].position)), terrain.realm_at(skiff.position.x, skiff.position.z), roundi(skiff.position.distance_to(site)), voyage.recalled, player.message])

	# Saved with its fitting and where it has stood.
	saving._begin_round()
	var part: Variant = saving._make("built-%02d" % saving.area_of(skiff.position.x, skiff.position.z))
	var entry: Array = []
	for one in part if part != null else []:
		if one[1] == "skiff":
			entry = one
	print("TEST saved: kind '%s' fitted %s docks on %s" % [entry[1] if not entry.is_empty() else "", entry[9][0] if not entry.is_empty() else "", (entry[9][1].keys() if not entry.is_empty() else [])])
	get_tree().quit()


## `--test-planets` looks over the mini planets (their rarities, names,
## land, waystones and what grows on them), then, with a stand-in sidecar,
## builds a star skiff and finds it cannot fly to a planet whose NFT it does
## not hold; is given planet 7's NFT, flies there, mines it, builds on it,
## and comes home by its waystone; and checks what was built there is saved.
func _test_planets(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var wait := func(seconds: float) -> void:
		await get_tree().create_timer(seconds).timeout
	# Every planet, worked out from its number.
	var rarities := [0, 0, 0, 0, 0]
	var looks := [0, 0, 0, 0]
	var names := {}
	var regions := {}
	var dry := 0
	var own := 0
	for n in range(1, Realms.PLANETS + 1):
		var realm: int = Realms.realm_of_planet(n)
		rarities[Realms.planet_rarity(n)] += 1
		looks[Realms.planet_look(n)] += 1
		names[Realms.planet_name(n)] = true
		var middle: Vector2 = Realms.center(realm)
		if terrain.realm_at(middle.x, middle.y) == realm and Realms.planet_at(middle.x, middle.y) == n:
			own += 1
		regions[terrain.region_at(middle.x, middle.y)] = true
		if n % 16 == 7:
			var stone: Vector3 = voyage.waystone_point(realm)
			if stone.y > 1.5 and terrain.realm_at(stone.x, stone.z) == realm:
				dry += 1
	var keys: Array = regions.keys()
	keys.sort()
	print("TEST planet list: rarities %s; looks %s; names %d; own middles %d; regions %s; waystones on dry ground %d of 16; planet 7 is '%s'" % [rarities, looks.slice(1), names.size(), own, keys, dry, Realms.planet_words(7)])
	# What grows on a Legendary planet, and on a Common one.
	for n in [7, 1]:
		var specials := {}
		var tiers := [0, 0, 0, 0, 0, 0]
		for record in field.on_planet(n):
			if record["special"] != "":
				specials[record["special"]] = true
			tiers[record["tier"]] += 1
		var found: Array = specials.keys()
		found.sort()
		print("TEST planet %d: %s; found %s; trees and rocks by tier %s" % [n, Realms.RARITY[Realms.planet_rarity(n)], found, tiers.slice(1)])

	# A skiff, built just outside the first town.
	var c: Dictionary = _char(1)
	var wallet: String = "0x" + "cd".repeat(32)
	c["wallet"] = wallet
	var site: Vector3 = _test_site(towns[0].position, 40.0)
	_test_go(site + Vector3(0.0, 0.0, 6.0))
	await wait.call(0.6)
	request("test_xp", {"Building": 2000})
	request("test_xp", {"Mining": 99999})
	request("test_set", {"Ironwood": 30, "Cobalt Bar": 12, "Star Bar": 4, "Leather": 6, "Fiber": 20, "Starfuel": 2, "Star Pickaxe": 1, "Wood": 10, "Stone": 6})
	await wait.call(0.3)
	request_place("skiff", site, 0.0)
	await wait.call(0.6)
	var skiff = null
	for node in structures.values():
		if node.kind == "skiff":
			skiff = node
	if skiff == null:
		print("TEST planet none: no skiff; message '%s'" % player.message)
		get_tree().quit()
		return
	var planet: int = 7
	var realm: int = Realms.realm_of_planet(planet)
	# Holding no planet, there is none in the list, and flying to one is refused.
	request("skiff_open", skiff.id)
	await wait.call(0.6)
	var rows: Array = hud.board_state.get("rows", []).map(func(row): return "%s/%s/%s/%s" % [row[1], row[2], row[3], row[4]])
	var hint: String = str(hud.board_state.get("hint", ""))
	request("skiff_do", "%d:fly:%d" % [skiff.id, realm])
	await wait.call(0.4)
	print("TEST planet none: rows %s; hint tells of planets %s; flying there anyway: realm %d, '%s'" % [rows, hint.contains("Mini planets: whoever holds"), terrain.realm_at(player.global_position.x, player.global_position.z), player.message])

	# Given the NFT, it shows once read again, and the skiff flies there.
	test_planet_nfts[wallet] = [planet]
	boing.held_planets.clear()
	hud.close_menu()
	request("skiff_open", skiff.id)
	await wait.call(0.8)
	rows = hud.board_state.get("rows", []).map(func(row): return "%s/%s/%s/%s" % [row[1], row[2], row[3], row[4]])
	var reads: int = test_sidecar_calls.count("GET /api/planets/" + wallet)
	request("skiff_do", "%d:fly:%d" % [skiff.id, realm])
	await wait.call(2.5)
	var at: Vector3 = player.global_position
	print("TEST planet flew: rows %s; read %d time(s); realm %d '%s', skiff on realm %d, %d m from it; starfuel left %d; message '%s'" % [rows, reads, terrain.realm_at(at.x, at.z), terrain.place_name(at.x, at.z), terrain.realm_at(skiff.position.x, skiff.position.z), roundi(at.distance_to(skiff.position)), player.count("Starfuel"), player.message])
	hud.close_menu()

	# Starheart, from one of its rocks: a Legendary planet gives three times as much.
	var rock: Dictionary = {}
	for record in field.on_planet(planet):
		if record["special"] == Realms.STARHEART and (rock.is_empty() or record["pos"].distance_to(at) < rock["pos"].distance_to(at)):
			rock = record
	var mined := 0
	if not rock.is_empty():
		_test_go(rock["pos"] + Vector3(1.6, 0.0, 0.0))
		await wait.call(1.0)
		request_harvest(rock["id"])
		await wait.call(0.6)
		mined = player.count(Realms.STARHEART)
	# Something built there is kept with the planet.
	var fire_at: Vector3 = skiff.position + Vector3(0.0, 0.0, 9.0)
	fire_at.y = terrain.height_at(fire_at.x, fire_at.z)
	_test_go(fire_at + Vector3(3.0, 0.0, 0.0))
	await wait.call(0.6)
	request_place("campfire", fire_at, 0.0)
	await wait.call(0.6)
	saving._begin_round()
	var area: int = saving.area_of(fire_at.x, fire_at.z)
	var part: Variant = saving._make("built-%02d" % area)
	var kinds: Array = []
	for one in part if part != null else []:
		kinds.append(one[1])
	kinds.sort()
	print("TEST planet mined: starheart %d; built there %s in area %d, the planet's own %s; queued %s" % [mined, kinds, area, area == saving._island_areas() + Realms.COUNT + planet - 1, saving.queue.has("built-%02d" % area)])

	if shot_path != "":
		# Pictures for the README and the site, without the screen's panels.
		hud.visible = false
		var hand_scale: Vector3 = player.hand.scale
		player.hand.scale = Vector3.ONE * 0.0001
		var stone: Vector3 = voyage.waystone_point(realm)
		await _test_view(_test_clear_view(stone, 15.0), stone + Vector3(0.0, 3.0, 0.0), 21.0, shot_path.replace(".png", "-planet-%d-night.png" % planet))
		await _test_view(_test_clear_view(stone, 15.0), stone + Vector3(0.0, 3.0, 0.0), 10.0, shot_path.replace(".png", "-planet-%d-day.png" % planet))
		# Two more, of other looks and rarities, seen from above their waystones.
		for other in [8, 13]:
			var there: Vector3 = voyage.waystone_point(Realms.realm_of_planet(other))
			await _test_view(_test_high_view(there, 30.0), there + Vector3(0.0, 2.0, 0.0), 17.0, shot_path.replace(".png", "-planet-%d.png" % other))
		hud.visible = true
		player.hand.scale = hand_scale
		_test_go(at)
		request("test_time", 12.0)
		await wait.call(0.5)

	# Home by the planet's waystone, and the skiff after.
	var home_stone: Vector3 = voyage.waystone_point(realm)
	_test_go(home_stone + Vector3(0.0, 0.0, 2.6))
	for n in 4:
		player.look_at_point(home_stone + Vector3(0.0, 1.8, 0.0))
		await wait.call(0.2)
	var prompt: String = player.prompt
	request("waystone", realm)
	await wait.call(2.0)
	print("TEST planet home: prompt '%s'; realm %d; skiff on realm %d" % [prompt.replace("\n", " / "), terrain.realm_at(player.global_position.x, player.global_position.z), terrain.realm_at(skiff.position.x, skiff.position.z)])
	get_tree().quit()


## The highest dry ground this far from a place, but not far above it, to
## look down on it from.
func _test_high_view(at: Vector3, far: float) -> Vector3:
	var best: Vector3 = at + Vector3(far, 0.0, 0.0)
	var best_h: float = -INF
	for n in 24:
		var a: float = n * TAU / 24.0
		var from: Vector3 = at + Vector3(cos(a), 0.0, sin(a)) * far
		var h: float = terrain.height_at(from.x, from.z)
		if h > 1.5 and h < at.y + 9.0 and h > best_h:
			best_h = h
			best = from
	return best


## Somewhere this far from a place, on dry ground, with no tree or rock
## between it and the place, to look at it from. Front quarters first.
func _test_clear_view(at: Vector3, far: float) -> Vector3:
	for n in 16:
		var a: float = -2.2 + n * TAU / 16.0
		var from: Vector3 = at + Vector3(cos(a), 0.0, sin(a)) * far
		if terrain.height_at(from.x, from.z) < 1.0:
			continue
		var clear := true
		for piece in [terrain.piece_at(from.x, from.z), terrain.piece_at(at.x, at.z)]:
			for record in field.in_piece(terrain.piece_number(piece)):
				var p: Vector3 = record["pos"]
				var t: float = clampf((p - from).dot(at - from) / from.distance_squared_to(at), 0.0, 1.0)
				if Vector2(p.x, p.z).distance_to(Vector2(from.x, from.z).lerp(Vector2(at.x, at.z), t)) < 3.5 and record["kind"] != ResourceScript.Kind.BUSH:
					clear = false
		if clear:
			return from
	return at + Vector3(far, 0.0, 0.0)


## Stand somewhere, look at something, at an hour of the day, and keep a
## picture of it, with time for the ground round it to be made.
func _test_view(from: Vector3, target: Vector3, hour: float, path: String) -> void:
	request("test_time", hour)
	_test_go(from)
	for n in 14:
		player.look_at_point(target)
		await get_tree().create_timer(0.25).timeout
	_test_capture(path)


func _test_ride() -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await _sync_test("ride")
	var began: int = Time.get_ticks_msec()
	var until := func(t: float) -> void:
		await get_tree().create_timer(maxf(t - (Time.get_ticks_msec() - began) / 1000.0, 0.05)).timeout
	var other: int = remote_players.keys()[0]
	var town = towns[0]
	await until.call(1.0)
	request("test_set", {"Stone Axe": 1, "Coins": 400})
	request("test_wear", {"Stone Axe": 10})
	await until.call(2.5)
	if is_host:
		# As if the other had walked to Westmere once.
		_char(other)["towns"].append("Westmere")
		await _sync_test("ride/arrived", 0.3)
		var them: Dictionary = _char(other)
		print("TEST seen: the other is in '%s' with %d coins, an axe worn=%s, a box paid for %d days" % [town_at(player_position(other)), int(them["inventory"].get("Coins", 0)), them["wear"].has("Stone Axe"), int(them.get("bank_rent", 0)) - cal_day()])
		await _sync_test("ride/done", 0.5)
		get_tree().quit()
		return
	_test_go(town.smith.global_position + Vector3(0.0, 0.0, 2.0))
	await until.call(4.0)
	request("smith_open")
	await until.call(5.0)
	var title: String = hud.board_title.text
	var rows: Array = hud.board_state.get("rows", [])
	request("smith_do", "Stone Axe")
	await until.call(6.0)
	print("TEST smith: title='%s' rows=%d message='%s' worn after=%s rows after=%d" % [title, rows.size(), player.message, player.wear.has("Stone Axe"), hud.board_state.get("rows", []).size()])
	hud.close_menu()
	_test_go(town.bank.global_position + Vector3(0.0, 0.0, 3.0))
	await until.call(7.5)
	request("chest_open", -1)
	await until.call(8.5)
	var offer: String = hud.chest_rent_text.text
	request("bank_rent", -1)
	await until.call(9.5)
	print("TEST box: offered '%s'; message '%s'; then '%s'" % [offer, player.message, hud.chest_rent_text.text])
	hud.close_menu()
	_test_go(town.carter.global_position + Vector3(0.0, 0.0, 2.3))
	await until.call(11.0)
	request("carter_open")
	await until.call(12.0)
	var rides: Array = hud.board_state.get("rows", []).filter(func(r): return r[3] == "Ride").map(func(r): return r[0])
	var put_back: int = corrections
	request("carter_do", "Westmere")
	await until.call(14.0)
	print("TEST rode: could ride to %s; now in '%s'; coins %d; panel open=%s; put back %d times" % [rides, town_at(player.global_position), player.count("Coins"), hud.menu_open, corrections - put_back])
	await _sync_test("ride/arrived")
	await _sync_test("ride/done")
	get_tree().quit()


func _test_jobs(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var town = towns[0]
	var first: Array = jobs_at(town)
	var texts := func(jobs: Array) -> Array:
		return jobs.map(func(job): return "%s for %d" % [job["text"], job["pay"]])
	var sound := true
	for place in towns:
		for d in 20:
			var tier: int = terrain.region_at(place.position.x, place.position.z)
			var jobs: Array = Jobs.today(place.town_name, tier, d)
			if jobs.size() != 3 or jobs[0]["what"] == jobs[1]["what"]:
				sound = false
			for job in jobs:
				if job["pay"] < Balance.JOB_LEAST or job["need"] < 1 or (job["kind"] == "bring" and not Items.ITEMS.has(job["what"])):
					sound = false
	print("TEST board: %s today %s; asked again the same=%s; tomorrow the same=%s; at %s %s; every town's on twenty days sound=%s" % [town.town_name, texts.call(first), texts.call(jobs_at(town)) == texts.call(first), texts.call(Jobs.today(town.town_name, 1, day + 1)) == texts.call(first), towns[1].town_name, texts.call(jobs_at(towns[1])), sound])

	# Walk up to the board and read it.
	var coins := func() -> int:
		return int(_char(1)["inventory"].get("Coins", 0))
	var stand: Vector3 = town.board.global_position + Vector3(0.0, 0.0, 2.0)
	player.global_position = Vector3(stand.x, terrain.height_at(stand.x, stand.z) + 0.8, stand.z)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	player.camera.rotation.x = 0.0
	await get_tree().create_timer(0.8).timeout
	var asked: String = player.prompt
	player._interact()
	await get_tree().create_timer(0.4).timeout
	print("TEST read: prompt='%s' open=%s title='%s' rows=%s" % [asked, hud.board_panel.visible, hud.board_title.text, hud.board_state["rows"].map(func(r): return "%s/%s/%s" % [r[1], r[3], r[4]])])

	# Hand in with nothing, then with enough, then again.
	var bring: Dictionary = first[0]
	request("board_do", bring["key"])
	await get_tree().create_timer(0.3).timeout
	var short: String = player.message
	request("test_set", {bring["what"]: bring["need"] + 3, "Coins": 5})
	await get_tree().create_timer(0.3).timeout
	request("board_do", bring["key"])
	await get_tree().create_timer(0.3).timeout
	var paid: String = player.message
	var after: int = coins.call()
	var left: int = int(_char(1)["inventory"].get(bring["what"], 0))
	request("board_do", bring["key"])
	await get_tree().create_timer(0.3).timeout
	print("TEST brought: with none '%s'; with enough '%s' coins 5 to %d, %d left; again '%s' coins %d" % [short, paid, after, left, player.message, coins.call()])

	# Take the hunt, kill what it asks for, and collect.
	var hunt: Dictionary = first[2]
	request("board_do", hunt["key"])
	await get_tree().create_timer(0.3).timeout
	var took: String = player.message
	request("board_do", hunt["key"])
	await get_tree().create_timer(0.3).timeout
	var early: String = player.message
	_job_kill(1, CreatureScript.Kind.HARE)
	for i in hunt["need"]:
		_job_kill(1, hunt["what"])
	await get_tree().create_timer(0.3).timeout
	var last: String = player.message
	request("board_open")
	await get_tree().create_timer(0.3).timeout
	var row: Array = hud.board_state["rows"][2]
	var before: int = coins.call()
	# Not from the far side of the square.
	var here: Vector3 = player.global_position
	player.global_position = here + Vector3(0.0, 0.0, -14.0)
	request("board_do", hunt["key"])
	await get_tree().create_timer(0.3).timeout
	var away: int = coins.call() - before
	player.global_position = here
	request("board_do", hunt["key"])
	await get_tree().create_timer(0.3).timeout
	print("TEST hunted: took '%s'; too soon '%s'; a hare counts=%s; after the last '%s'; the row then '%s/%s'; paid from 14 m off %d, at the board %d of %d, message '%s'" % [took, early, _char(1)["jobs"][town.town_name].get(hunt["key"], {}).get("have", 0) > hunt["need"], last, row[3], row[4], away, coins.call() - before, hunt["pay"], player.message])
	if shot_path != "":
		await get_tree().create_timer(0.5).timeout
		_test_capture(shot_path)

	# No more than three hunts in hand, and tomorrow the board is new.
	var refused := ""
	for i in 4:
		day += 1
		request("board_open")
		request("board_do", "%d/2" % cal_day())
		await get_tree().create_timer(0.3).timeout
		refused = player.message
	var rows: Array = hud.board_state["rows"]
	print("TEST next days: after taking four more hunts, in hand %d, the last answer '%s'; rows on the board %d, of them from earlier days %d; today's first job open again=%s" % [_char(1)["jobs"][town.town_name].size(), refused, rows.size(), rows.filter(func(r): return r[1].ends_with("(taken earlier)")).size(), rows[0][3] == "Hand in"])
	get_tree().quit()


## `--test-town`: every market town has a wall that stops a walker and four
## gateways that do not, six people with different names, room to stand
## where newcomers arrive, and no grass inside; and one of its people can be
## walked up to and spoken with.
func _test_town(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var space := get_world_3d().direct_space_state
	var walls := 0
	var gates := 0
	var crowded := 0
	var people: Array = []
	var named := true
	var matching := true
	var districts := {}
	var paving := not _paving_near(Vector3(100000, 0, 100000))
	for town in towns:
		for offset in [Vector3.ZERO, Vector3.RIGHT * 31.0, Vector3.BACK * 31.0, Vector3.FORWARD * 31.0, Vector3.LEFT * 31.0]:
			var tile_centre := _cell(town.position + offset, TerrainScript.GRASS_CELL)
			var centre := Vector3(tile_centre.x + 0.5, 0, tile_centre.y + 0.5) * TerrainScript.GRASS_CELL
			paving = paving and _paving_near(centre)
		# The dedicated path keeps every collision and villager identity.
		var mirror := TownScript.new()
		mirror.position = town.position
		mirror.setup(town.town_name, terrain, true, town.district + 1)
		districts[TownScript._gate_roof(town.district)] = true
		matching = matching and mirror.folk.size() == town.folk.size() and mirror.solid.get_child_count() == town.solid.get_child_count()
		for i in mini(mirror.folk.size(), town.folk.size()):
			var person = mirror.folk[i]
			matching = matching and person.title == town.folk[i].title and person.position == town.folk[i].position and person.figure == null
		for i in mini(mirror.solid.get_child_count(), town.solid.get_child_count()):
			var a = mirror.solid.get_child(i)
			var b = town.solid.get_child(i)
			matching = matching and a.transform == b.transform and a.shape.size == b.shape.size
		for kind in ["board", "smith", "carter", "bank", "exchange"]:
			matching = matching and mirror.service(kind).position == town.service(kind).position
		mirror.free()
		var cells := {}
		for x in range(-16, 17):
			for z in range(-16, 17):
				var px: float = town.position.x + x * 0.23
				var pz: float = town.position.z + z * 0.27
				paving = paving and terrain.ground_at(px, pz, cells) == terrain.ground_at(px, pz)
		var mid: Vector3 = town.position
		for i in 8:
			# Between the gateways, a walker is stopped.
			var a: float = (i + 0.5) * PI / 4.0
			var out := Vector3(cos(a), 0.0, sin(a))
			var foot: float = terrain.height_at(mid.x + out.x * 20.0, mid.z + out.z * 20.0) + 1.0
			var across := PhysicsRayQueryParameters3D.create(Vector3(mid.x + out.x * 18.8, foot, mid.z + out.z * 18.8), Vector3(mid.x + out.x * 23.0, foot, mid.z + out.z * 23.0))
			across.exclude = [player.get_rid()]
			var struck: Dictionary = space.intersect_ray(across)
			if not struck.is_empty() and town.is_ancestor_of(struck["collider"]):
				walls += 1
		for i in 4:
			var a: float = i * PI / 2.0
			var out := Vector3(cos(a), 0.0, sin(a))
			var clear := true
			for lane in [-2.6, 0.0, 2.6]:
				var side: Vector3 = Vector3(-out.z, 0.0, out.x) * lane
				var foot: float = terrain.height_at(mid.x + out.x * 20.0, mid.z + out.z * 20.0) + 1.0
				var through := PhysicsRayQueryParameters3D.create(Vector3(mid.x + out.x * 15.0, foot, mid.z + out.z * 15.0) + side, Vector3(mid.x + out.x * 27.0, foot, mid.z + out.z * 27.0) + side)
				through.exclude = [player.get_rid()]
				var met: Dictionary = space.intersect_ray(through)
				if not met.is_empty() and town.is_ancestor_of(met["collider"]):
					clear = false
			if clear:
				gates += 1
		# Where newcomers arrive, and where the market is used from.
		var spots: Array = [town.exchange.global_position + Vector3(0.0, 0.0, -2.0), town.exchange.global_position + Vector3(0.0, 0.0, 2.0), town.bank.global_position + Vector3(0.0, 0.0, 3.0)]
		for id in 12:
			spots.append(_spawn_for(id, towns.find(town)))
		for spot in spots:
			var body := PhysicsShapeQueryParameters3D.new()
			var capsule := CapsuleShape3D.new()
			capsule.radius = 0.35
			capsule.height = 1.6
			body.shape = capsule
			body.transform = Transform3D(Basis.IDENTITY, Vector3(spot.x, terrain.height_at(spot.x, spot.z) + 1.1, spot.z))
			body.exclude = [player.get_rid()]
			if not space.intersect_shape(body, 1).is_empty():
				crowded += 1
		var names := {}
		for person in town.folk:
			names[person.folk_name()] = true
			if person.lines.is_empty() or person.prompt_text() == "":
				named = false
		people.append(town.folk.size())
		if names.size() != town.folk.size():
			named = false
	print("TEST town parity: dedicated=%s paving=%s regional=%d" % [matching, paving, districts.size()])
	print("TEST walls: %d towns; stopped at the wall %d of %d times; gateways clear %d of %d; places to stand that are taken %d" % [towns.size(), walls, towns.size() * 8, gates, towns.size() * 4, crowded])
	print("TEST people: in each town %s; all named apart and with something to say=%s" % [people, named])

	var town = towns[0]
	var mid: Vector3 = town.position
	print("TEST bare: in the square=%s under the wall=%s on the road out=%s beside the road=%s far off=%s" % [trodden(mid.x + 3.0, mid.z + 3.0), trodden(mid.x + 14.2, mid.z + 14.2), trodden(mid.x + 1.0, mid.z + 26.0), trodden(mid.x + 6.0, mid.z + 26.0), trodden(mid.x + 60.0, mid.z)])
	# Walk up to the keeper of the exchange and speak.
	var keeper = town.folk[0]
	var stand: Vector3 = keeper.global_position + Vector3(0.0, 0.0, 1.8)
	player.global_position = Vector3(stand.x, terrain.height_at(stand.x, stand.z) + 0.8, stand.z)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	player.camera.rotation.x = 0.0
	await get_tree().create_timer(0.8).timeout
	var asked: String = player.prompt
	var before: int = hud.chat_lines.size()
	player._interact()
	await get_tree().create_timer(0.3).timeout
	var first: String = player.message
	player._interact()
	await get_tree().create_timer(0.3).timeout
	var said: Array = hud.chat_lines.slice(before)
	print("TEST spoken to: prompt='%s' says '%s' then something else=%s; among what was said %d, from %s; they look at the player=%s" % [asked, first, player.message != first and player.message != "", said.size(), said[0][1] if said.size() > 0 else "", absf(angle_difference(keeper.rotation.y, PI)) < 0.3])
	hud.close_menu()
	# A look at the town from inside its south gate.
	var view: Vector3 = mid + Vector3(1.5, 0.0, 17.0)
	player.global_position = Vector3(view.x, terrain.height_at(view.x, view.z) + 0.8, view.z)
	player.rotation.y = 0.0
	player.camera.rotation.x = -0.02
	time_of_day = 10.0
	await get_tree().create_timer(1.5).timeout
	if shot_path != "":
		_test_capture(shot_path)
		# And the bank, from across the square.
		var bank_at: Vector3 = town.bank.global_position
		var from: Vector3 = bank_at + town.bank.global_transform.basis.z * 9.0 + Vector3(2.5, 0.0, 0.0)
		player.global_position = Vector3(from.x, terrain.height_at(from.x, from.z) + 0.8, from.z)
		player.look_at_point(bank_at + Vector3(0.0, 1.6, 0.0))
		await get_tree().create_timer(1.0).timeout
		_test_capture(shot_path.replace(".png", "-bank.png"))
	get_tree().quit()


## `--test-talk` is run by a host and a client together. They speak aloud, to
## their civilization, and to the world; one mutes the other and undoes it;
## one walks out of earshot; one talks too fast; and a line is typed by key.
func _test_talk(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await _sync_test("talk")
	var began: int = Time.get_ticks_msec()
	var until := func(t: float) -> void:
		await get_tree().create_timer(maxf(t - (Time.get_ticks_msec() - began) / 1000.0, 0.05)).timeout
	var other: int = remote_players.keys()[0]
	# Isolate player chat from the rotating island announcement.
	events.enabled = false
	var mark := [hud.chat_lines.size()]
	# What has been heard since this was last asked, in a settled order.
	var heard := func() -> Array:
		var lines: Array = hud.chat_lines.slice(mark[0]).map(func(l): return "%s %s: %s" % [hud.CHAT_NAMES[l[0]], l[1], l[2]])
		mark[0] = hud.chat_lines.size()
		lines.sort()
		return lines
	await until.call(1.0)
	if is_host:
		_char(1)["name"] = "Ansel"
		_char(other)["name"] = "Bryn"
		request("test_set", {"Wood": 200, "Stone": 150, "Coins": 300})
	var site: Vector3 = _test_site(towns[0].position, 100.0)
	_test_go(site + Vector3(0.0 if is_host else 3.0, 0.0, 7.0))
	await until.call(2.5)
	if is_host:
		request_place("townhall", site, 0.0)
		hud.chat_send("  Hello\tthere  ")
	var notes: Array = [""]
	if not is_host:
		hud.chat_send("/c Anyone of mine?")
		await get_tree().create_timer(0.4).timeout
		notes[0] = player.message
	await until.call(3.5)
	print("TEST aloud: heard=%s message='%s'" % [heard.call(), notes[0]])
	hud.chat_send("/n")
	await until.call(4.0)
	if is_host:
		request("civ_open")
		request("civ_name", "Northwatch")
		request("civ_invite", other)
	await until.call(5.5)
	if not is_host:
		request("civ_open")
		await get_tree().create_timer(0.4).timeout
		request("civ_join", hud.civ.state["invites"][0][0])
		hud.close_menu()
	await until.call(7.0)
	if is_host:
		hud.close_menu()
		hud.chat_send("/c Council at dusk")
	else:
		hud.chat_send("/w Good day, world")
	await until.call(8.0)
	print("TEST channels: heard=%s" % [heard.call()])
	if not is_host:
		hud.chat_send("/mute ansel")
		await get_tree().create_timer(0.4).timeout
		notes.append(player.message)
	await until.call(9.5)
	if is_host:
		hud.chat_send("/n Can you hear me")
		hud.chat_send("/w Or now")
		hud.chat_send("/c Or this")
	await until.call(10.5)
	if is_host:
		print("TEST muted: heard=%s muted by the other=%d" % [heard.call(), _char(other).get("muted", []).size()])
	else:
		hud.chat_send("/muted")
		await get_tree().create_timer(0.4).timeout
		print("TEST muted: heard=%s message='%s' then '%s'" % [heard.call(), notes[1], player.message])
		hud.chat_send("/unmute Ansel")
		await get_tree().create_timer(0.4).timeout
		notes.append(player.message)
		hud.chat_send("/mute Nobody")
		await get_tree().create_timer(0.4).timeout
		notes.append(player.message)
	await until.call(13.5)
	if is_host:
		hud.chat_send("/n Back again")
	await until.call(14.5)
	if not is_host:
		print("TEST unmuted: heard=%s message='%s' then '%s'" % [heard.call(), notes[2], notes[3]])
		_test_go(site + Vector3(180.0, 0.0, 7.0))
	await until.call(17.5)
	if is_host:
		heard.call()
		hud.chat_send("x".repeat(300))
		await get_tree().create_timer(0.3).timeout
		var long: Array = hud.chat_lines.slice(mark[0])
		print("TEST long: 300 letters came to %d" % (long[0][2].length() if long.size() > 0 else -1))
	await until.call(20.0)
	if is_host:
		heard.call()
		hud.chat_send("/n Where did you go")
		hud.chat_send("/w Come back")
	await until.call(21.0)
	if not is_host:
		print("TEST far: %d m apart, heard=%s" % [roundi(player.global_position.distance_to(site)), heard.call()])
		for i in 8:
			hud.chat_send("/w line %d" % i)
		await get_tree().create_timer(0.4).timeout
		notes.append(player.message)
	await until.call(22.0)
	if is_host:
		print("TEST fast: heard %d of 8" % heard.call().filter(func(l): return l.begins_with("World Bryn")).size())
		# A line typed key by key.
		hud.open_chat()
		await get_tree().process_frame
		var open: bool = hud.chat_row.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
		for letter in "hi":
			var key := InputEventKey.new()
			key.pressed = true
			key.unicode = letter.unicode_at(0)
			key.keycode = OS.find_keycode_from_string(letter.to_upper())
			key.physical_keycode = key.keycode
			Input.parse_input_event(key)
			await get_tree().process_frame
		var typed: String = hud.chat_edit.text
		var enter := InputEventKey.new()
		enter.pressed = true
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		Input.parse_input_event(enter)
		await get_tree().create_timer(0.3).timeout
		var got: Array = hud.chat_lines.slice(mark[0])
		print("TEST typed: box open=%s typed='%s' box open after=%s heard='%s'" % [open, typed, hud.chat_row.visible, got[0][2] if got.size() > 0 else ""])
		announce("The server stops soon")
	else:
		print("TEST fast: message='%s'" % notes[4])
	await until.call(23.5)
	if not is_host:
		var last: Array = hud.chat_lines[-1]
		print("TEST word: %s '%s' shown=%d" % [hud.CHAT_NAMES[last[0]], last[2], hud.chat_log.get_child_count()])
		_test_go(site + Vector3(3.0, 0.0, 7.0))
	# A word to one player, and to nobody.
	await until.call(24.5)
	if is_host:
		heard.call()
		hud.chat_send("/tell bryn A quiet word")
		await get_tree().create_timer(0.4).timeout
		hud.chat_send("/tell Nobody hello")
		await get_tree().create_timer(0.4).timeout
		print("TEST tell: heard=%s; to nobody '%s'" % [heard.call(), player.message])
	await until.call(26.0)
	if not is_host:
		var word: Array = hud.chat_lines[-1]
		print("TEST told: %s %s: %s" % [hud.CHAT_NAMES[word[0]], word[1], word[2]])
	else:
		# Reading back what was said.
		for i in 20:
			hud.chat_add(2, "", "back %d" % i)
		hud.open_chat()
		hud.chat_page(1)
		await get_tree().create_timer(0.3).timeout
		var rows: int = hud.chat_log.get_child_count()
		var page: Array = [hud.chat_log.get_child(0).text, hud.chat_log.get_child(rows - 1).text, rows]
		if shot_path != "":
			_test_capture(shot_path.replace(".png", "-back.png"))
		hud.chat_add(2, "", "newer")
		var kept: String = hud.chat_log.get_child(0).text
		hud.chat_page(-1)
		hud.chat_page(-1)
		var latest: String = hud.chat_log.get_child(hud.chat_log.get_child_count() - 1).text
		hud.toggle_menu()
		print("TEST read back: a page up shows '%s' to '%s' in %d rows; a new line leaves '%s' first; back down ends with '%s' at %d" % [page[0], page[1], page[2], kept, latest, hud.chat_back_by])
	# Once both may speak again, a few lines for the picture.
	await until.call(31.0)
	if is_host:
		hud.chat_send("/n Meet me at the hall")
		hud.chat_send("/c Northwatch, we ride at dawn")
		hud.chat_send("/w Selling iron bars at Tinker's Rest")
	await until.call(32.5)
	if not is_host:
		hud.chat_send("/n On my way")
		hud.open_chat()
		hud.chat_edit.text = "On my way"
	else:
		await until.call(33.0)
		player.look_at_point(remote_players[other].global_position + Vector3(0.0, 1.9, 0.0))
	await until.call(33.5)
	# Words said aloud are over the head of whoever said them, for a while.
	var over = remote_players[other].words
	print("TEST spoken: over the other's head '%s' shown=%s" % [over.text, over.visible])
	if not is_host:
		print("TEST own words: over one's own head '%s' shown=%s at %.1f" % [player.figure.words.text, player.figure.words.visible, player.figure.words.position.y])
	if shot_path != "":
		_test_capture(shot_path)
	await until.call(38.8)
	print("TEST spoken later: shown=%s" % over.visible)
	await get_tree().create_timer(1.5 if is_host else 0.2).timeout
	get_tree().quit()


## `--test-works` is run by a host and a client together. The host founds a
## civilization and the client joins it. A rampart is staked out, and each
## brings part of what it needs; a gate goes on its end and a great forge is
## raised. Then the client leaves, and finds the gate and the works shut to
## them.
func _test_works(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await _sync_test("works")
	var other: int = remote_players.keys()[0]
	var kinds := func() -> Array:
		var out: Array = []
		for node in structures.values():
			out.append(node.kind)
		out.sort()
		return out
	var find := func(kind: String):
		for node in structures.values():
			if node.kind == kind:
				return node
		return null
	await _sync_test("works/start", 0.5)
	request("test_set", {"Wood": 200, "Stone": 150, "Coins": 300} if is_host else {"Stone": 50, "Iron Bar": 3})
	var site: Vector3 = _test_site(towns[0].position, 100.0)
	var wall: Vector3 = site + Vector3(0.0, 0.0, 16.0)
	wall.y = terrain.height_at(wall.x, wall.z)
	_test_go(site + Vector3(0.0 if is_host else 3.0, 0.0, 9.0))
	await _sync_test("works/site", 1.0)
	if is_host:
		request_place("townhall", site, 0.0)
	await _sync_test("works/hall", 0.35)
	if is_host:
		request("civ_open")
		request("civ_name", "Northwatch")
		request("civ_invite", other)
	await _sync_test("works/invitation")
	if not is_host:
		request("civ_open")
	await _sync_test("works/invite window")
	if not is_host:
		request("civ_join", hud.civ.state["invites"][0][0])
	await _sync_test("works/member", 0.5)
	if hud.menu_open:
		hud.toggle_menu()
	var off_land: String = site_problem("rampartsite", site + Vector3(90.0, 0.0, 0.0), my_civ())
	if not is_host:
		# A member who is no officer cannot stake one out.
		request_place("rampartsite", wall, 0.0)
	await _sync_test("works/rejected placement")
	if not is_host:
		print("TEST staking: off the land '%s'; a member '%s'; sites %d" % [off_land, player.message, structures.size() - 1])
	await _sync_test("works/officer check")
	if is_host:
		request_place("rampartsite", wall, 0.0)
	await _sync_test("works/stake")
	var first = find.call("rampartsite")
	if first == null:
		push_error("Rampart site missing after placement")
		get_tree().quit(1)
		return
	if is_host:
		print("TEST staked: '%s'; needs %s; wood left %d; prompt '%s'" % [player.message, first.needs, player.count("Wood"), first.prompt_text().replace("\n", " / ")])
	await _sync_test("works/empty site inspected")
	if not is_host:
		request("work_give", first.id)
	await _sync_test("works/first delivery")
	first = find.call("rampartsite")
	if not is_host:
		print("TEST first hands: '%s'; needs %s; %d%% raised, stonework %.2f m; carrying %s" % [player.message, first.needs, roundi(first.work_done() * 100.0), first.course.scale.y, player.inventory])
		print("TEST whose: a member reads '%s'" % first.prompt_text().split("\n")[0].split(",")[0])
	else:
		request("test_set", {"Wood": 200, "Stone": 400, "Hardwood": 60, "Iron Bar": 30, "Copper Bar": 20, "Iron Ore": 4, "Coins": 300})
	await _sync_test("works/site inspected")
	if is_host:
		# With nothing it needs: nothing is taken. Then the rest.
		var before: Dictionary = first.needs.duplicate()
		request_place("forgesite", site + Vector3(-9.0, 0.0, 13.0), 0.0)
		await get_tree().create_timer(0.3).timeout
		var too_soon: String = player.message
		request("work_give", first.id)
		await get_tree().create_timer(0.4).timeout
		var wall_now = find.call("rampart")
		print("TEST raised: it needed %s; a forge at level 1 '%s'; now %s; health %d; civilization's points %d; stone left %d" % [before, too_soon, kinds.call(), wall_now.health if wall_now != null else -1, hud.civ.state.get("points", -1), player.count("Stone")])
	await _sync_test("works/rampart")
	if not is_host:
		print("TEST seen by the other: %s; heard '%s'" % [kinds.call(), player.message])
	await _sync_test("works/rampart inspected")
	if is_host:
		# A gate aimed near the end of the rampart goes on the end of it.
		var joined: Array = line_snap(wall + Vector3(5.2, 0.0, 0.7), 1.0)
		var corner: Array = line_snap(wall + Vector3(-3.4, 0.0, 2.6), 1.0)
		var apart: Array = line_snap(wall + Vector3(0.0, 0.0, 9.0), 1.0)
		print("TEST line: on the end %.1f m along, turned %.2f, joined %s; a corner %.1f m along and %.1f across, turned %.2f; 9 m off joined %s" % [joined[0].x - wall.x, joined[1], joined[2], corner[0].x - wall.x, corner[0].z - wall.z, corner[1], apart[2]])
		request_place("rampartsite", wall + Vector3(0.5, 0.0, 0.5), 0.0)
		await get_tree().create_timer(0.3).timeout
		var on_top: String = player.message
		request_place("gatesite", joined[0], joined[1])
		await get_tree().create_timer(0.4).timeout
		request("work_give", find.call("gatesite").id)
		await get_tree().create_timer(0.4).timeout
		print("TEST gate: on top of the rampart '%s'; now %s; level %d; '%s'" % [on_top, kinds.call(), hud.civ.state.get("level", 0), player.message])
	await _sync_test("works/gate", 0.4)
	var gate = find.call("gate")
	var through := func() -> bool:
		return _wall_between(gate.position + Vector3(0.0, 0.0, -2.0), gate.position + Vector3(0.0, 0.0, 2.0))
	if is_host:
		var shut: bool = through.call()
		_test_go(gate.position + Vector3(0.0, 0.0, -4.0))
		await get_tree().create_timer(0.3).timeout
		request("door", gate.id)
		await get_tree().create_timer(0.5).timeout
		print("TEST opened: way through blocked when shut %s, when open %s; open=%s leaves swung %s" % [shut, through.call(), gate.open, absf(gate.leaves[0].rotation.y) > 1.0])
		_test_go(site + Vector3(-9.0, 0.0, 8.0))
		await get_tree().create_timer(0.3).timeout
		request_place("forgesite", site + Vector3(-9.0, 0.0, 13.0), 0.0)
		await get_tree().create_timer(0.4).timeout
		request("work_give", find.call("forgesite").id)
	await _sync_test("works/forge", 0.35)
	if not is_host:
		# A member shuts the gate.
		var was: bool = gate.open
		_test_go(gate.position + Vector3(1.0, 0.0, -4.0))
		await get_tree().create_timer(0.3).timeout
		request("door", gate.id)
		await get_tree().create_timer(0.5).timeout
		print("TEST member at the gate: it was open=%s, now open=%s; forge standing %s" % [was, gate.open, find.call("forge") != null])
		print("TEST whose gate: '%s'" % gate.prompt_text().split("\n")[0])
	else:
		var forge = find.call("forge")
		_test_go(forge.position + Vector3(0.0, 0.0, -3.0))
		await get_tree().create_timer(0.4).timeout
		var bar := -1
		var axe := -1
		for i in Items.RECIPES.size():
			if Items.RECIPES[i]["item"] == "Iron Bar":
				bar = i
			if Items.RECIPES[i]["item"] == "Iron Axe":
				axe = i
		var had: int = player.count("Iron Bar")
		request("craft", bar)
		await get_tree().create_timer(0.4).timeout
		print("TEST forge: '%s'; iron bars from one smelting with no coal %d; a metal tool there: '%s'; prompt '%s'" % [player.message, player.count("Iron Bar") - had, craft_problem(Items.RECIPES[axe], {"Iron Bar": 9, "Redwood": 9, "Fiber": 9}, {"Crafting": 999999}, player.global_position), forge.prompt_text()])
		_test_go(site + Vector3(0.0, 0.0, 9.0))
	await _sync_test("works/gate closed")
	if is_host:
		# Three sites may stand unfinished, and no more.
		var said: Array = []
		await get_tree().create_timer(0.8).timeout
		for i in 4:
			var at: Array = line_snap(wall + Vector3(-5.5 - 6.0 * i, 0.0, 0.0), 0.0)
			_test_go(at[0] + Vector3(0.0, 0.0, -5.0))
			await get_tree().create_timer(0.25).timeout
			request_place("rampartsite", at[0], at[1])
			await get_tree().create_timer(0.25).timeout
			said.append(player.message.left(26))
		print("TEST many sites: %s; now %s" % [said, kinds.call()])
		_test_go(site + Vector3(0.0, 0.0, 9.0))
	else:
		request("civ_leave")
	await _sync_test("works/sites", 0.35)
	if not is_host:
		# No longer one of them: the gate and the works are shut.
		var open_was: bool = gate.open
		_test_go(find.call("rampartsite").position + Vector3(0.0, 0.0, -4.0))
		await get_tree().create_timer(0.5).timeout
		request("work_give", find.call("rampartsite").id)
		await get_tree().create_timer(0.4).timeout
		var at_site: String = player.message
		_test_go(gate.position + Vector3(1.0, 0.0, -4.0))
		await get_tree().create_timer(0.3).timeout
		request("door", gate.id)
		await get_tree().create_timer(0.4).timeout
		var at_gate: String = player.message
		print("TEST a stranger: gate open=%s then %s '%s'; at a site '%s'; iron bars kept %d" % [open_was, gate.open, at_gate, at_site, player.count("Iron Bar")])
	await _sync_test("works/stranger checked")
	if is_host:
		# Part of what a site was brought comes back when it is taken apart.
		var part = find.call("rampartsite")
		request("test_set", {"Stone": 40})
		_test_go(part.position + Vector3(0.0, 0.0, -5.0))
		await get_tree().create_timer(0.4).timeout
		request("work_give", part.id)
		await get_tree().create_timer(0.4).timeout
		var needs: Dictionary = part.needs.duplicate()
		_test_go(part.position + Vector3(0.0, 0.0, -5.0))
		await get_tree().create_timer(0.3).timeout
		request_remove(part.id)
		await get_tree().create_timer(0.4).timeout
		print("TEST taken apart: it needed %s; back came %s; way through the shut gate blocked %s" % [needs, player.inventory, through.call()])
	await _sync_test("works/salvage")
	if is_host and shot_path != "":
		request("door", gate.id)
		_test_go(wall + Vector3(4.0, 0.0, -12.0))
		await get_tree().create_timer(0.3).timeout
		player.look_at_point(wall + Vector3(1.0, 2.0, 0.0))
		await get_tree().create_timer(0.8).timeout
		_test_capture(shot_path)
		_test_go(wall + Vector3(-12.0, 0.0, 12.0))
		await get_tree().create_timer(0.3).timeout
		player.look_at_point(site + Vector3(-9.0, 2.0, 13.0))
		await get_tree().create_timer(0.8).timeout
		_test_capture(shot_path.replace(".png", "-forge.png"))
	await _sync_test("works/screenshots")
	await get_tree().create_timer(1.0 if is_host else 0.2).timeout
	get_tree().quit()


## `--test-civs` is run by a host and a client together: one founds a town
## and takes the other in; the other leaves, founds its own, is kept off
## the first one's land, and the two ally.
func _test_civs(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	# Signal after both inventory requests, independently of transient notices.
	var other: int = remote_players.keys()[0]
	request("test_set", {"Wood": 200, "Stone": 150, "Coins": 300})
	await _sync_test("civs")
	var began: int = Time.get_ticks_msec()
	var until := func(t: float) -> void:
		await get_tree().create_timer(maxf(t - (Time.get_ticks_msec() - began) / 1000.0, 0.05)).timeout
	await until.call(1.0)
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
	var early := ""
	if is_host:
		# Nobody is an ally yet.
		hud.chat_send("/a Too soon")
		await get_tree().create_timer(0.3).timeout
		early = player.message
		request("civ_give", ["Coins", 150])
		request("civ_rel", [theirs, "ally"])
	await until.call(16.5)
	if not is_host:
		request("civ_open")
		await get_tree().create_timer(0.3).timeout
		print("TEST offer: asks=%s" % [hud.civ.state["asks"]])
		request("civ_rel", [theirs, "ally"])
	await until.call(17.3)
	if not is_host:
		hud.chat_send("/a Allies, hear me")
	await until.call(18.0)
	print("TEST allies channel: before '%s'; heard %s" % [early, hud.chat_lines.filter(func(l): return l[0] == 6).map(func(l): return "%s %s: %s" % [hud.CHAT_NAMES[l[0]], l[1], l[2]])])
	print("TEST allied: relations=%s civs=%s message='%s'" % [civ_public["rel"], civ_public["civs"].map(func(e): return e["name"]), player.message])
	if is_host:
		_test_go((site + second) * 0.5)
		hud.civ.toggle_map()
		await get_tree().create_timer(0.8).timeout
		if shot_path != "":
			_test_capture(shot_path)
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
	var want: String = "Iron Sword" if is_host else "Torch"
	await _wait_until(func(): return player.count(want) > 0, 10.0)
	var unchosen: String = theirs.shown
	for i in Items.holdable(player.inventory).size() + 1:
		if player.held == want:
			break
		player.cycle_held(1)
	# The torch signals that the client is ready. Each side records
	# the other's three swings before the next phase can begin.
	if is_host:
		await _wait_until(func(): return theirs.shown == "Torch", 12.0)
		for i in 3:
			player._swing()
			await get_tree().create_timer(0.5).timeout
	await _wait_until(func(): return theirs.swings >= 3, 15.0)
	player.look_at_point(theirs.global_position + Vector3(0.0, 1.3, 0.0))
	await get_tree().create_timer(0.5).timeout
	print("TEST seen: before='%s' unchosen='%s' now='%s' lit=%s swings=%d apart=%.1f" % [empty, unchosen, theirs.shown, theirs.glow != null, theirs.swings, theirs.global_position.distance_to(player.global_position)])
	if shot_path != "":
		_test_capture(shot_path)
	if not is_host:
		for i in 3:
			player._swing()
			await get_tree().create_timer(0.5).timeout
		# The host drops its sword after seeing the third swing.
		await _wait_until(func(): return theirs.shown == "", 10.0)
	request("test_set", {})
	await _wait_until(func(): return theirs.shown == "" and player.count(want) == 0, 10.0)
	print("TEST seen after losing it: now='%s' lit=%s" % [theirs.shown, theirs.glow != null])
	if is_host:
		# Let the client finish before the game it is in goes away.
		await get_tree().create_timer(3.0).timeout
	else:
		# Keep this avatar available while the host inspects its hand.
		await get_tree().create_timer(1.0).timeout
	get_tree().quit()


## `--test-far` is run by a host and a client together. The client goes a long
## way off and comes back: while it is away it must stop being told of the
## host and of animals that are out of view, and then be told again.
func _test_far() -> void:
	if is_host:
		# Compare grid queries against a full scan at cell boundaries and
		# exact radii, including negative coordinates and vertical distance.
		var saved := near_cells
		near_cells = {}
		var points: Array[Vector3] = [Vector3(-128,0,0), Vector3(-64,0,0), Vector3(-1,0,-1), Vector3.ZERO, Vector3(0,65,0), Vector3(64,0,0), Vector3(64,0,64)]
		for i in points.size():
			near_cells.get_or_add(_cell(points[i], NEAR_CELL), []).append([i, points[i]])
		var exact := true
		for origin in points:
			for radius: float in [0.0, 1.5, 64.0, 130.0]:
				var found := _peers_near(origin, radius)
				for i in points.size():
					exact = exact and found.has(i) == (origin.distance_to(points[i]) <= radius)
		near_cells = saved
		print("TEST grid matches full scan: %s" % exact)
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	var other: int = remote_players.keys()[0]
	var theirs = remote_players[other]
	# A peer record can arrive before a nearby position snapshot. Begin
	# together and allow the unreliable movement stream to catch up.
	await _sync_test("far/start", 2.0)
	await _wait_until(func(): return theirs.has_target and theirs.visible, 4.0)
	var start: Vector3 = player.global_position
	print("TEST near: other_seen=%s %s" % [theirs.has_target and theirs.visible, _animals_seen()])
	await _sync_test("far/near")
	if not is_host:
		var town: Vector3 = towns[3].position
		player.global_position = Vector3(town.x, terrain.height_at(town.x, town.z + 9.0) + 1.0, town.z + 9.0)
	await get_tree().create_timer(4.0).timeout
	var apart: float = start.distance_to(player.global_position) if not is_host else start.distance_to(theirs.target_pos)
	print("TEST far: apart=%d other_seen=%s %s" % [int(apart), theirs.has_target and theirs.visible, _animals_seen()])
	await _sync_test("far/away")
	if not is_host:
		player.global_position = start
	await get_tree().create_timer(4.0).timeout
	print("TEST back: apart=%d other_seen=%s %s" % [int(player.global_position.distance_to(theirs.global_position)), theirs.has_target and theirs.visible, _animals_seen()])
	await _sync_test("far/returned")
	if is_host:
		await get_tree().create_timer(0.5).timeout
	get_tree().quit()


## `--test-pieces` is run by a host and a client together. The host cuts a
## tree beside the first town, which the client is near, and one beside a
## town far off. The client must hear of the near one at once and of the far
## one only when it goes there; and the far trees must be made when it
## arrives and cleared away when it has left.
func _test_pieces() -> void:
	if is_host:
		while remote_players.is_empty():
			await get_tree().create_timer(0.2).timeout
		# A menu query can arrive just as the server broadcasts the clock.
		# Force that ordering before the population reply on the same channel.
		multiplayer.peer_connected.connect(func(id: int):
			cl_time.rpc_id(id, day, time_of_day, weather)
			print("TEST clock sent to probe"), CONNECT_ONE_SHOT)
	else:
		# A client may spend many frames waiting for an authoritative spawn.
		var waiting := not received_spawn
		await admitted
		print("TEST spawn: gated=%s ready=%s corrections=%d" % [waiting, received_spawn, corrections])
	await get_tree().create_timer(2.0).timeout
	var near_tree: Dictionary = field.nearest(towns[0].position, ResourceScript.Kind.TREE, 1)
	var far_tree: Dictionary = field.nearest(towns[1].position, ResourceScript.Kind.TREE, 1)
	var start: Vector3 = player.global_position
	if is_host:
		var visitor: int = remote_players.keys()[0]
		var counter := next_structure_id
		next_structure_id += 1
		cl_structure_add.rpc(counter,"stall",player_position(visitor) + Vector3.RIGHT * 2.5,0.0,1)
		structures[counter].owner_key = peer_key[1]
		structures[counter].home = {"item":"Stone","price":3,"stock":1}
		_grant(visitor,"Coins",3)
		await _test_swing(far_tree, 2)
		await _test_swing(near_tree, 1)
		player.global_position = start
		await get_tree().create_timer(0.5).timeout
		print("TEST cut: near=%d far=%d of %d, %d m apart" % [stock_of(near_tree), stock_of(far_tree), ResourceScript.MAX_STOCK[0], int(near_tree["pos"].distance_to(far_tree["pos"]))])
		# The rendered client may still be loading. Keep serving stock
		# updates until it finishes. The harness bounds the whole test.
		while not remote_players.is_empty():
			await get_tree().create_timer(0.2).timeout
	else:
		await get_tree().create_timer(4.0).timeout
		print("TEST told: near=%d near_shown=%s far_known=%s far_made=%s pieces=%d trees=%d" % [stock_of(near_tree), nodes[near_tree["id"]].stock if nodes.has(near_tree["id"]) else "not made", stocks.has(far_tree["id"]), nodes.has(far_tree["id"]), grown.size(), nodes.size()])
		player.global_position = far_tree["pos"] + Vector3(2.0, 0.6, 0.0)
		await get_tree().create_timer(3.0).timeout
		print("TEST arrived: far=%d far_shown=%s near_made=%s" % [stock_of(far_tree), nodes[far_tree["id"]].stock if nodes.has(far_tree["id"]) else "not made", nodes.has(near_tree["id"])])
		# Verify a remote swing reaches the server and both replies arrive.
		var before: int = player.count("Wood")
		request_harvest(far_tree["id"])
		await get_tree().create_timer(0.8).timeout
		print("TEST client cut: wood=%d stock=%d" % [player.count("Wood") - before, stock_of(far_tree)])
		player.global_position = start
		await get_tree().create_timer(4.0).timeout
		print("TEST back: far_made=%s near_made=%s pieces=%d" % [nodes.has(far_tree["id"]), nodes.has(near_tree["id"]), grown.size()])
		var complete := true
		var total := 0
		for cell in grown:
			var made: Array = grown[cell]
			total += made.size()
			if not growing.has(cell):
				complete = complete and made.size() == field.in_piece(terrain.piece_number(cell)).size()
			for node in made:
				complete = complete and nodes.get(node.id) == node
		print("TEST streamed resources consistent: %s" % (complete and total == nodes.size() and total > 0))
		var stall = structures.values().filter(func(n): return n.kind == "stall")[0]
		var stone: int = player.count("Stone")
		var balance: int = player.count("Coins")
		request("homestead",[stall.id,"open"])
		await get_tree().create_timer(0.5).timeout
		var menu: bool = hud.home_box != null and hud.menu_open
		request("homestead",[stall.id,"withdraw"])
		request("homestead",[stall.id,"buy Stone 3"])
		request("homestead",[stall.id,"buy Stone 3"])
		await get_tree().create_timer(0.7).timeout
		print("TEST remote stall: menu=%s bought=%s" % [menu,player.count("Stone") == stone+1 and player.count("Coins") == balance-3])
		var main = get_parent()
		var result: Dictionary = await main.check_count("127.0.0.1:%d" % main.test_port)
		print("TEST online count: %s" % (result.get("players") == 2 and result.get("max",0) >= 2 and result.get("version") == NET_VERSION))
	get_tree().quit()


## `--test-saving` changes a little of the world, sees that only the parts
## that changed are written, and leaves a note of what it left. Then the game
## is started again with `--test-saving-again`, which sees whether the world
## came back as the note says. `--test-oldsave` is started on a world kept
## the old way, in one file.
func _test_saving(stage: int) -> void:
	await get_tree().create_timer(2.0).timeout
	var note_path: String = save_path + ".note"
	var tree: Dictionary = field.nearest(towns[0].position, ResourceScript.Kind.TREE, 1)
	var camp: Vector3 = _test_camp()
	if stage == 3:
		# The character in the old file was played on the PC that made it, and
		# is this game's own only there. Elsewhere this game is a newcomer, so
		# what was kept is read from the character that came back with it.
		var kept_wood: int = player.count("Wood")
		for kept in characters.values():
			kept_wood = maxi(kept_wood, int(kept.get("inventory", {}).get("Wood", 0)))
		print("TEST old save: structures=%d wood=%d parts=%d old_file=%s kept_as_old=%s" % [structures.size(), kept_wood, DirAccess.get_files_at(saving.folder).size(), FileAccess.file_exists(save_path), FileAccess.file_exists(save_path + ".old")])
		get_tree().quit()
		return
	if stage == 2:
		var counters := structures.values().filter(func(s): return s.kind == "stall")
		print("TEST economy restored: %s" % (commons.ledger.get("scores",{}).get(peer_key[1],{}).get("total") == 6 and _char(1).get("inbox",[]).size() == 1 and _char(1).get("cargo",{}).get("item") == "Wood"))
		print("TEST stall restored: %s" % (counters.size() == 1 and counters[0].home == {"item":"Wood","stock":3,"price":5,"coins":17} and counters[0].owner_key == peer_key[1]))
		print("TEST atlas restored: %s" % (atlas.progress.get(2) == 4 and atlas.progress.get(5) == 5))
		print("TEST guardian restored: %s" % (myths.beasts[0].stage() == 2 and myths.beasts[0].health == 800.0 and myths.beasts[6].owner_id == 1))
		print("TEST event restored: %s" % (events.kind == events.RUINS and events.progress == 2 and events.claimed == day - 1))
		var restored: Dictionary = _char(1).get("ascension", {})
		print("TEST paths restored: %s" % (restored.get("path") == 2 and player.outfit.get("hair") == 8 and restored.kits[1].gear.boots == "Nightglass Boots"))
		print("TEST gear restored: %s" % (player.outfit.get("boots") == "Nightglass Boots" and player.outfit.get("dye") == 2 and player.count("Tide Fine Greatsword") == 1 and Wear.in_use(player.wear, "Tide Fine Greatsword", 100) == 37))
		print("TEST mastery restored: %s" % (player.mastery.get("Longbow") == 20 and player.mastery.get("Glaive") == 5))
		var note: Dictionary = FileAccess.open(note_path, FileAccess.READ).get_var()
		var chest = structures.values().filter(func(piece): return piece.kind == "chest")
		for piece in structures.values():
			if piece.kind == "door":
				print("TEST door loaded: open=%s locked=%s swung=%s" % [piece.open, piece.locked, piece.leaf.rotation.y > 1.0])
		for piece in structures.values():
			if piece.kind == "sign":
				print("TEST sign loaded: '%s' shown='%s'" % [piece.text, piece.faces[0].text])
		for piece in structures.values():
			if piece.kind == "rampartsite":
				print("TEST site loaded: needs %s, %d%% raised, stonework shown %s" % [piece.needs, roundi(piece.work_done() * 100.0), piece.course.visible])
			if piece.kind == "gate":
				print("TEST gate loaded: open=%s swung=%s" % [piece.open, absf(piece.leaves[0].rotation.y) > 1.0])
		var plot = plots.values()[0] if plots.size() == 1 else null
		print("TEST plot loaded: %s" % ["planted=%s growth=%.2f wet=%.0f stage=%d" % [plot.planted, plot.growth, plot.wet, plot.crop_shown] if plot != null else "none"])
		print("TEST loaded: structures=%s inventory=%s stock=%s day_time=%s chest=%s place=%s backups=%d" % [
			structures.size() == note["structures"], player.inventory == note["inventory"], stock_of(tree) == note["stock"],
			absf(time_of_day - note["time"]) < 0.5, not chest.is_empty() and chest[0].items == note["chest"],
			player.global_position.distance_to(note["at"]) < 2.0, DirAccess.get_directories_at(saving._backup_folder()).size()])
		get_tree().quit()
		return

	request("test_set", {"Wood": 40, "Stone": 9, "Fiber": 4, "Seeds": 1})
	request("test_xp", {"Building": 200})
	await _test_swing(tree, 1)
	player.global_position = camp + Vector3(0.0, 0.6, 4.0)
	await get_tree().create_timer(0.5).timeout
	request_place("chest", camp, 0.0)
	request_place("plot", camp + Vector3(-5.0, 0.0, 0.0), 0.0)
	await get_tree().create_timer(0.3).timeout
	request("plot", plots.keys()[0])
	request_place("doorway", camp + Vector3(6.0, 0.3, -1.5), 0.0)
	request_place("door", camp + Vector3(6.0, 0.3, -1.5), 0.0)
	await get_tree().create_timer(0.3).timeout
	request_place("sign", camp + Vector3(-5.0, 0.0, 3.0), 0.0)
	await get_tree().create_timer(0.3).timeout
	for piece in structures.values():
		if piece.kind == "door":
			piece.open = true
			piece.locked = true
		if piece.kind == "sign":
			request("sign", [piece.id, "Seeds"])
	plots.values()[0].growth = 0.5
	plots.values()[0].wet = 100.0
	_add_structure(next_structure_id,"stall",camp + Vector3(0,0,3),0,1)
	structures[next_structure_id].owner_key = peer_key[1]
	structures[next_structure_id].home = {"item":"Wood","stock":3,"price":5,"coins":17}
	commons.award(1,"route",6)
	_char(1).inbox = [[1,"Mira","At the guild hall",day]]
	_char(1).mail_number = 1
	_char(1).cargo = {"start":0,"end":1,"day":day,"item":"Wood","pay":24}
	next_structure_id += 1
	request_place("floor", camp + Vector3(6.0, 0.3, 0.0), 0.0)
	# A civilization's works, put up here without one: a site part filled
	# and a gate left open.
	for work in ["rampartsite", "gate"]:
		cl_structure_add.rpc(next_structure_id, work, camp + Vector3(-14.0 if work == "gate" else 14.0, 0.0, -9.0), 0.5, 1)
		next_structure_id += 1
	for piece in structures.values():
		if piece.kind == "rampartsite":
			piece.needs = {"Stone": 77, "Wood": 20}
		if piece.kind == "gate":
			piece.open = true
	await get_tree().create_timer(0.5).timeout
	var chest = structures.values().filter(func(piece): return piece.kind == "chest")[0]
	chest.items = {"Stone": 5}
	_char(1)["mastery"] = {"Longbow": 20, "Glaive": 5}
	var wearer: Dictionary = _char(1)
	wearer.inventory["Tide Fine Greatsword"] = 1
	wearer.inventory["Nightglass Boots"] = 1
	wearer["equipment"] = {"boots": "Nightglass Boots"}
	wearer["dye"] = 2
	request("ascend", ["path", 2])
	request("ascend", ["hair", 8])
	request("ascend", ["save", 1])
	day = 3
	events.step(self, 0.2)
	events.contribute(self, 2)
	wearer["island_claim"] = day - 1
	wearer["atlas"] = {2:4, 5:5}
	myths.beasts[0].health = 800.0
	myths.beasts[6].owner_key = peer_key[1]
	myths.beasts[6].set_owner_state(1, true, wearer.name)
	saving.soon("animals")
	Wear.set_in_use(wearer.wear, "Tide Fine Greatsword", 37)
	saving.soon(saving.char_part(peer_key[1]))
	saving.flush()
	var first: int = saving.parts_written
	# Nothing has happened since: nothing is written.
	saving.flush()
	var idle: int = saving.parts_written - first
	# One more cut of the tree, a moment later: the world's clock, the
	# animals, this character, and the area the tree is in.
	await _test_swing(tree, 1)
	saving.wrote.clear()
	# Emulate a shutdown while the dedicated server's replacement is outstanding.
	saving._write("world", true)
	var scheduled: bool = saving.write_task >= 0
	saving.flush()
	print("TEST save worker drained: %s" % (scheduled and saving.write_task == -1 and saving.wrote.count("world") == 1))
	var after_cut: Array = saving.wrote.duplicate()
	after_cut.sort()
	# A backup in the ordinary way: at the end of a round, a few files a step.
	saving.round_wait = 0.0
	saving.backup_wait = 0.0
	# Up to 30 seconds: a file a frame is slow where frames are (as on CI).
	for wait in 150:
		await get_tree().create_timer(0.2).timeout
		if saving.backups_made >= 1 and saving.copying.is_empty():
			break
	# Copies are named by the second they are made in, so the one made on the
	# spot below has to fall in a later second.
	await get_tree().create_timer(1.2).timeout
	var in_turn: String = "%d of %d files" % [saving._files(saving._backup_folder().path_join(DirAccess.get_directories_at(saving._backup_folder())[0])).size(), DirAccess.get_files_at(saving.folder).size()] if saving.backups_made == 1 and saving.copying.is_empty() else "not made"
	# And one made on the spot.
	saving.backup_now()
	print("TEST saved: parts=%d files=%d written_again_at_once=%d after_one_cut=%s backup_in_turn=%s backups=%d" % [first, DirAccess.get_files_at(saving.folder).size(), idle, after_cut, in_turn, DirAccess.get_directories_at(saving._backup_folder()).size()])
	await get_tree().create_timer(0.3).timeout
	var note := FileAccess.open(note_path, FileAccess.WRITE)
	note.store_var({"structures": structures.size(), "inventory": player.inventory, "stock": stock_of(tree), "time": time_of_day, "chest": chest.items, "at": player.global_position})
	note.close()
	get_tree().quit()


var pipeline_counters := {}
var draw_start_ms := 0
var measuring := RID()
var peak_cpu_ms := 0.0
var peak_gpu_ms := 0.0
var gpu_total_ms := 0.0
var peak_calls := 0
var peak_primitives := 0
var max_draw_ms := 0
var max_draw_end_ms := 0
var long_draws := 0
var stalled_ms := 0
var draw_end_ms := 0
var world_end_ms := 0


func _process(delta: float) -> void:
	super._process(delta)
	world_end_ms = Time.get_ticks_msec()


func _before_draw() -> void:
	draw_start_ms = Time.get_ticks_msec()


func _after_draw() -> void:
	draw_end_ms = Time.get_ticks_msec()
	# GPU timestamps can arrive several frames late. Keep window peaks,
	# rather than attributing a delayed value to a particular frame.
	peak_cpu_ms = maxf(peak_cpu_ms, RenderingServer.viewport_get_measured_render_time_cpu(measuring))
	var gpu_ms := RenderingServer.viewport_get_measured_render_time_gpu(measuring)
	peak_gpu_ms = maxf(peak_gpu_ms, gpu_ms)
	gpu_total_ms += gpu_ms
	peak_calls = maxi(peak_calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	peak_primitives = maxi(peak_primitives, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	if draw_start_ms > 0 and draw_end_ms - draw_start_ms > max_draw_ms:
		max_draw_ms = draw_end_ms - draw_start_ms
		max_draw_end_ms = roundi(Time.get_unix_time_from_system() * 1000.0)
	if draw_start_ms > 0 and draw_end_ms - draw_start_ms >= 100:
		long_draws += 1
		stalled_ms += draw_end_ms - draw_start_ms


## Only the private loopback harness can request this fixture. Keep normal
## movement validation and combat rules. The two bot peers send the actions.
func _prepare_load_duel() -> void:
	while peer_key.size() < 100 or not crowd_physics:
		await get_tree().create_timer(0.2).timeout
	if not strict_moves or Engine.physics_ticks_per_second != 30:
		push_error("Expected strict movement and a crowded server")
		return
	var site := _test_site(towns[0].position, 100.0)
	for n in [1, 2]:
		var id: Variant = player_names.find_key("Stand-in %d" % n)
		if id == null:
			push_error("Missing combat peer %d" % n)
			return
		var c: Dictionary = _char(id)
		var at: Vector3 = site + Vector3.RIGHT * (2.0 * (n - 1))
		at.y = terrain.height_at(at.x, at.z) + 0.1
		c["pos"] = at
		c["born"] = -100
		c["health"] = 100.0
		c["inventory"] = {"Copper Sword": 1, "Bow": 1, "Arrow": 3} if n == 1 else {"Wooden Shield": 1}
		moves[id] = _fresh_move(at)
		moves[id]["told"] = Time.get_ticks_msec()
		_push_inventory(id)
		cl_carried.rpc_id(id, at, "Load duel")
	print("TEST duel ready players=%d physics_hz=%d strict=%s" % [peer_key.size(), Engine.physics_ticks_per_second, strict_moves])


func _log_interrupted_window() -> void:
	print("TEST interrupted end_ms=%d last_draw_ms=%d since_draw_ms=%d long_draws=%d stalled_ms=%d" % [roundi(Time.get_unix_time_from_system() * 1000.0), draw_end_ms - draw_start_ms, Time.get_ticks_msec() - draw_end_ms, long_draws, stalled_ms])


## Loopback benchmark only. Use ordinary movement, stamina and swing requests.
func exercise_player() -> void:
	for counter in ClassDB.class_get_integer_constant_list("Performance"):
		if "PIPELINE_COMPILATIONS" in counter:
			var monitor := ClassDB.class_get_integer_constant("Performance", counter)
			pipeline_counters[monitor] = counter.get_slice("COMPILATIONS_", 1)
	print("TEST reduced_gpu=%s fps_cap=%d scale=%.2f" % [reduced_rendering, Engine.max_fps, get_viewport().scaling_3d_scale])
	multiplayer.server_disconnected.connect(_log_interrupted_window)
	print("TEST MSAA mode=%d" % get_viewport().msaa_3d)
	measuring = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(measuring, true)
	RenderingServer.frame_pre_draw.connect(_before_draw)
	RenderingServer.frame_post_draw.connect(_after_draw)
	var worst := 0
	var breakdown := ""
	var start := Time.get_ticks_msec()
	var last := start
	var path := 0.0
	var window := 0
	var windows := 2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--test-windows="):
			windows = clampi(arg.trim_prefix("--test-windows=").to_int(), 2, 4320)
	var initial := {}
	for monitor in pipeline_counters:
		initial[monitor] = int(Performance.get_monitor(monitor))
	var hits := 0
	var intervals := PackedInt32Array()
	var before: Vector3 = player.global_position
	while is_inside_tree():
		var elapsed := last - start
		# Alternate the incomplete final lap so long sessions revisit
		# the same area rather than steadily walking toward the ocean.
		var leg := (elapsed / 2000 + (2 if window >= 2 and window % 2 == 0 else 0)) % 4
		player.driven = {"move": [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][leg], "sprint": (elapsed / 8000) % 2 == 0}
		if elapsed >= (hits + 1) * 1500 and player.swing_timer <= 0.0:
			player._swing()
			hits += 1
		var counts := PackedInt64Array()
		for monitor in pipeline_counters:
			counts.append(int(Performance.get_monitor(monitor)))
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var now := Time.get_ticks_msec()
		intervals.append(now - last)
		if now - last > worst:
			worst = now - last
			if last <= world_end_ms and world_end_ms <= draw_start_ms and draw_start_ms <= draw_end_ms and draw_end_ms <= now:
				breakdown = "elapsed=%d world=%d nodes=%d draw=%d next=%d" % [now - start, world_end_ms - last, draw_start_ms - world_end_ms, draw_end_ms - draw_start_ms, now - draw_end_ms]
			else:
				breakdown = "no complete draw"
			breakdown += " end_ms=%d" % roundi(Time.get_unix_time_from_system() * 1000.0)
			var idx := 0
			for monitor in pipeline_counters:
				breakdown += " %s=%d" % [pipeline_counters[monitor], int(Performance.get_monitor(monitor)) - counts[idx]]
				idx += 1

		last = now
		var here: Vector3 = player.global_position
		path += Vector2(here.x - before.x, here.z - before.z).length()
		before = here
		if now - start >= 20000:
			player.driven = {}
			intervals.sort()
			print("TEST %s metres=%d swings=%d frames=%d p99_ms=%d max_ms=%d" % ["active" if window == 0 else "settled", int(path), hits, intervals.size(), intervals[ceili(intervals.size() * 0.99) - 1], intervals[-1]])
			var over_budget := 0
			var stalls := 0
			for ms in intervals:
				if ms > 25:
					over_budget += 1
				if ms > 50:
					stalls += 1
			var detailed := 0
			for avatar in remote_players.values():
				if avatar.has_target and avatar.compact_id == 0:
					detailed += 1
			print("TEST budget fps=%.1f over_25ms=%d over_50ms=%d detailed=%d resources=%d sweep=%d/%d" % [1000.0 * intervals.size() / (now - start), over_budget, stalls, detailed, nodes.size(), grow_cursor, grow_order.size()])
			print("TEST longest interval in ms: ", breakdown)
			print("TEST render cpu_ms=%.2f gpu_ms=%.2f calls=%d primitives=%d draws_at_least_100ms=%d stalled_ms=%d video_mib=%.1f max_draw_ms=%d draw_end_ms=%d" % [peak_cpu_ms, peak_gpu_ms, peak_calls, peak_primitives, long_draws, stalled_ms, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, max_draw_ms, max_draw_end_ms])
			peak_cpu_ms = 0.0
			# Viewport time excludes other GPU processes, and is only a
			# work estimate because timestamps arrive asynchronously.
			print("TEST viewport gpu_ms_per_second=%.1f" % (gpu_total_ms * 1000.0 / (now - start)))
			gpu_total_ms = 0.0
			peak_gpu_ms = 0.0
			peak_calls = 0
			peak_primitives = 0
			max_draw_ms = 0
			max_draw_end_ms = 0
			long_draws = 0
			stalled_ms = 0
			worst = 0
			window += 1
			var compiled := ""
			for monitor in pipeline_counters:
				var current := int(Performance.get_monitor(monitor))
				compiled += " %s=%d" % [pipeline_counters[monitor], current - initial[monitor]]
				initial[monitor] = current
			print("TEST pacing recovery_frames=%d current_cap=%d" % [recovery_frames, Engine.max_fps])
			print("TEST interval %d/%d day=%d corrections=%d pipelines%s" % [window, windows, day, corrections, compiled])
			if window >= windows:
				RenderingServer.frame_pre_draw.disconnect(_before_draw)
				RenderingServer.frame_post_draw.disconnect(_after_draw)
				RenderingServer.viewport_set_measure_render_time(measuring, false)
				return
			intervals.clear()
			hits = 0
			path = 0.0
			start = now


## `--test-moves` is run by a host and a client together. The host builds a
## wall; the client walks honestly, then tries to walk through the wall, to go
## three times as fast as anyone can, and to rise into the air, and is put
## back each time. Then it falls nine metres and the server takes the cost.
func _test_moves() -> void:
	if not is_host:
		var actor := RemotePlayerScript.new()
		actor.setup(17, "Traveller", false, false, true)
		add_child(actor)
		actor.hold("Torch")
		actor.set_target(Vector3(11, 4, 12), 0.4)
		actor.swing()
		actor.walk(4.0, 0.016)
		var body := actor.body
		var torch := actor.tool
		var compact := actor.head == null and actor.legs.size() == 2
		var other_rig := RemotePlayerScript.new()
		other_rig.setup(21, "Companion", false, false, true)
		add_child(other_rig)
		var torso := actor.roll_body.get_child(0) as MeshInstance3D
		var other_torso := other_rig.roll_body.get_child(0) as MeshInstance3D
		var shared := torso.mesh == other_torso.mesh and torso.mesh != null
		var unique: bool = torso.get_instance_shader_parameter("far_fabric") != other_torso.get_instance_shader_parameter("far_fabric")
		print("TEST shared rig: mesh=%s dyes=%s" % [shared, unique])
		other_rig.free()
		actor.detail()
		actor.walk(4.0, 0.016)
		print("TEST crowd detail: %s" % (compact and actor.head != null and actor.body == body and actor.tool == torch and torch.get_parent() == actor.hand and actor.swing_time > 0.0 and actor.position == Vector3(11, 4, 12)))
		actor.hold("Dual Daggers")
		actor.dress_gear({"armor":"Copper Armor","dye":1})
		var blade := actor.tool
		var second := actor.offhand
		var stable := second != null
		for pass_index in 3:
			actor.simplify()
			actor.speak_for("Hi")
			actor.walk(3.0, 1.0)
			stable = stable and actor.compact_id == 17 and actor.head == null and actor.knees.is_empty() and actor.speech_left == 0.0 and second.get_parent() == actor.arms[0]
			actor.detail()
			actor.walk(3.0, 0.016)
			stable = stable and actor.knees.size() == 2 and actor.elbows.size() == 2 and actor.body == body and actor.tool == blade and blade.get_parent() == actor.hand and second.get_parent() == actor.elbows[0] and not actor.armor_parts.is_empty()
		print("TEST crowd round trips: %s" % stable)
		actor.free()
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(2.0).timeout
	var site: Vector3 = _test_camp()
	if is_host:
		request("test_set", {"Wood": 20})
		player.global_position = site + Vector3(0.0, 0.6, 5.0)
		await get_tree().create_timer(0.5).timeout
		request_place("wall", site, 0.0)
		# And a floor on posts, to be stood on and walked off.
		request_place("floor", _moves_ground(site + Vector3(6.0, 0.0, 3.0)) + Vector3(0.0, 1.5, 0.0), 0.0)
		await get_tree().create_timer(0.5).timeout
		print("TEST built: pieces=%d" % structures.size())
		player.global_position = _moves_ground(site + Vector3(25.0, 0.0, -25.0)) + Vector3(0.0, 0.6, 0.0)
		while not remote_players.is_empty():
			await get_tree().create_timer(0.3).timeout
		print("TEST put back: speed=%d air=%d wall=%d ground=%d" % [refused["speed"], refused["air"], refused["wall"], refused["ground"]])
		get_tree().quit()
		return

	while structures.size() < 2:
		await get_tree().create_timer(0.2).timeout
	# The wall runs east and west; this side of it is the south.
	var near: Vector3 = _moves_ground(site + Vector3(0.0, 0.0, 3.0))
	request("test_strict", false)
	player.global_position = near
	await get_tree().create_timer(1.0).timeout
	request("test_strict", true)
	await get_tree().create_timer(0.6).timeout

	var before: int = corrections
	await _moves_walk(near + Vector3(0.0, 0.0, 9.0), 4.5)
	await _moves_walk(near, 4.5)
	await get_tree().create_timer(0.8).timeout
	print("TEST honest: put_back=%d, %.1f m from where it began" % [corrections - before, player.global_position.distance_to(near)])

	before = corrections
	await _moves_walk(site + Vector3(0.0, 0.0, -3.0), 4.5)
	await get_tree().create_timer(1.5).timeout
	print("TEST wall: side=%s put_back=%d" % ["south" if player.global_position.z > site.z else "north", corrections - before])

	before = corrections
	var from: Vector3 = player.global_position
	await _moves_walk(from + Vector3(0.0, 0.0, 75.0), 25.0)
	await get_tree().create_timer(1.5).timeout
	print("TEST fast: went %d m of 75, put_back=%d" % [int(player.global_position.distance_to(from)), corrections - before])

	before = corrections
	from = player.global_position
	for i in 180:
		player.global_position = from + Vector3(0.0, minf(i / 60.0 * 3.0, 6.0), 0.0)
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame
	await get_tree().create_timer(1.5).timeout
	print("TEST flew: height=%d put_back=%d" % [int(player.global_position.y - terrain.height_at(player.global_position.x, player.global_position.z)), corrections - before])

	# Up nine metres with the server not looking, then down with it looking.
	var health: float = player.health
	request("test_strict", false)
	await get_tree().create_timer(0.5).timeout
	from = player.global_position + Vector3(0.0, 9.0, 0.0)
	for i in 40:
		if i == 20:
			request("test_strict", true)
		player.global_position = from
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame
	await get_tree().create_timer(3.0).timeout
	print("TEST fell: health_change=%d height=%d" % [int(player.health - health), int(player.global_position.y - terrain.height_at(player.global_position.x, player.global_position.z))])

	# Now honestly, with the game's own walking: sprint and jump until out of
	# breath and beyond, there and back.
	before = corrections
	from = player.global_position
	player.rotation.y = PI
	player.driven = {"move": Vector2(0.0, -1.0), "sprint": true, "jump": true}
	await get_tree().create_timer(7.0).timeout
	var furthest: float = player.global_position.distance_to(from)
	player.rotation.y = 0.0
	await get_tree().create_timer(5.0).timeout
	player.driven = {}
	await get_tree().create_timer(0.8).timeout
	print("TEST ran: %d m out, put_back=%d" % [int(furthest), corrections - before])

	# Stand on the floor, which is well off the ground, for longer than anyone
	# can hang in the air; then walk off the edge of it.
	var deck = structures.values().filter(func(piece): return piece.kind == "floor")[0]
	request("test_strict", false)
	await get_tree().create_timer(0.5).timeout
	player.global_position = deck.position + Vector3(0.0, 0.1, 0.0)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(1.0).timeout
	request("test_strict", true)
	await get_tree().create_timer(0.6).timeout
	before = corrections
	player.rotation.y = 0.0
	await get_tree().create_timer(2.5).timeout
	var stood: String = "above_it=%.1f over_ground=%.1f" % [player.global_position.y - deck.position.y, player.global_position.y - terrain.height_at(player.global_position.x, player.global_position.z)]
	player.driven = {"move": Vector2(0.0, -1.0), "sprint": false, "jump": true}
	await get_tree().create_timer(1.2).timeout
	player.driven = {}
	await get_tree().create_timer(1.0).timeout
	print("TEST deck: %s, then off it: over_ground=%.1f put_back=%d" % [stood, player.global_position.y - terrain.height_at(player.global_position.x, player.global_position.z), corrections - before])

	# And down the steepest hillside on the island, then back up it.
	var hill: Array = _moves_hill()
	request("test_strict", false)
	await get_tree().create_timer(0.5).timeout
	player.global_position = _moves_ground(hill[0]) + Vector3(0.0, 0.5, 0.0)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(1.0).timeout
	request("test_strict", true)
	await get_tree().create_timer(0.6).timeout
	before = corrections
	from = player.global_position
	player.rotation.y = atan2(-hill[1].x, -hill[1].y)
	player.driven = {"move": Vector2(0.0, -1.0), "sprint": true, "jump": false}
	await get_tree().create_timer(3.0).timeout
	player.driven["jump"] = true
	await get_tree().create_timer(3.0).timeout
	var down: float = from.y - player.global_position.y
	player.rotation.y += PI
	await get_tree().create_timer(5.0).timeout
	player.driven = {}
	await get_tree().create_timer(0.8).timeout
	print("TEST hill: slope=%.2f went down %d m, put_back=%d" % [hill[2], int(down), corrections - before])
	# Simulate the long hike, then enable normal validation at the door.
	var trail: Dictionary = atlas.routes[0]
	request("test_strict", false)
	await get_tree().create_timer(0.4).timeout
	for action in ["chart","falls"]:
		player.global_position = trail.points[action] + Vector3.UP * 0.4
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(0.9).timeout
		request("expedition", [1,action])
	await _wait_until(func(): return atlas.local_area == "cave", 3)
	request("test_strict", true)
	await get_tree().create_timer(0.5).timeout
	before = corrections
	player.rotation.y = 0
	player.driven = {"move":Vector2.UP, "jump":false, "sprint":false}
	await get_tree().create_timer(0.8).timeout
	player.driven = {}
	var room = vault_at(player.global_position)
	print("TEST remote grotto: entered=%s chart=%s stable=%s" % [room == trail.rooms.cave, atlas.progress.get(1) == 1, corrections == before])
	get_tree().quit()


## The top of the steepest hillside on the island, which way is down, and how
## steep it is (height lost for each metre along).
func _moves_hill() -> Array:
	var best: Array = [Vector3.ZERO, Vector2.RIGHT, 0.0]
	for xi in range(-48, 49):
		for zi in range(-48, 49):
			var x: float = xi * 25.0
			var z: float = zi * 25.0
			var h: float = terrain.height_at(x, z)
			if h < 8.0:
				continue
			for way in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				var low: float = terrain.height_at(x + way.x * 30.0, z + way.y * 30.0)
				if low > 2.0 and (h - low) / 30.0 > best[2]:
					best = [Vector3(x, h, z), way, (h - low) / 30.0]
	return best


func _moves_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, terrain.height_at(at.x, at.z) + 0.05, at.z)


## Carry the test player along the ground to a place at a steady speed.
func _moves_walk(to: Vector3, speed: float) -> void:
	var from: Vector3 = player.global_position
	var steps: int = maxi(ceili(Vector2(to.x - from.x, to.z - from.z).length() / speed * 60.0), 1)
	for i in steps:
		player.global_position = _moves_ground(from.lerp(to, float(i + 1) / steps))
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame


## How many animals this game is showing, and how far off the furthest is.
func _animals_seen() -> String:
	var count := 0
	var furthest := 0.0
	for animal in creatures:
		if not animal.lost:
			count += 1
			furthest = maxf(furthest, animal.global_position.distance_to(player.global_position))
	return "animals_seen=%d of %d furthest=%d m" % [count, creatures.size(), int(furthest)]


## `--test-ranks` is run by a host and a client together. The host leads a
## civilization and the client is invited: an invitation runs out, a chest
## is kept for officers, and coins are taken from the treasury by rank.
func _test_ranks(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	var other: int = remote_players.keys()[0]
	var chest := func():
		for node in structures.values():
			if node.kind == "chest":
				return node
		return null
	await get_tree().create_timer(1.0).timeout
	request("test_set", {"Wood": 200, "Stone": 150, "Coins": 400} if is_host else {"Wood": 5})
	var site: Vector3 = _test_site(towns[0].position, 100.0)
	await _sync_test("ranks")
	var mark := func(step: int) -> Vector3:
		return site + Vector3(-3.0 if is_host else 3.0, 0.0, 7.0 + step * 0.8)
	_test_go(mark.call(0))
	await get_tree().create_timer(1.5).timeout
	if is_host:
		request_place("townhall", site, 0.0)
		await _test_until(func(): return my_civ() != 0)
		request("civ_name", "Northwatch")
		request("civ_give", ["Coins", 300])
		request("civ_invite", other)
		await _sync_test("ranks/issued")
		var at: Vector3 = site + Vector3(0.0, 0.0, 10.0)
		request_place("chest", Vector3(at.x, terrain.height_at(at.x, at.z), at.z), 0.0)
		request("civ_open")
		await get_tree().create_timer(0.6).timeout
		print("TEST asked: message='%s' still to ask %d" % [player.message, hud.civ.state["free"].size()])
		hud.toggle_menu()
		# Four days go by, and the invitation with them.
		await _sync_test("ranks/invited")
		request("test_day", 4)
		await get_tree().create_timer(0.8).timeout
		request("civ_open")
		await get_tree().create_timer(0.5).timeout
		print("TEST to ask again: %d" % hud.civ.state["free"].size())
		hud.toggle_menu()
		_test_go(mark.call(1))
		await _sync_test("ranks/day")
		await _sync_test("ranks/expired")
		request("civ_invite", other)
		await _sync_test("ranks/joined")
		var box = chest.call()
		request("door_lock", box.id)
		await _test_until(func(): return player.message.begins_with("This chest"))
		print("TEST kept: locked=%s message='%s'" % [box.locked, player.message])
		await _sync_test("ranks/member")
		request("civ_open")
		await get_tree().create_timer(0.5).timeout
		for m in hud.civ.state["members"]:
			if not m[4]:
				request("civ_rank", [m[0], 1])
		hud.toggle_menu()
		await _sync_test("ranks/officer")
		# The leader: everything but the next upkeep.
		request("civ_open")
		await get_tree().create_timer(0.5).timeout
		var s: Dictionary = hud.civ.state
		var was: Array = [s["coins"], s["upkeep"], s["draw"], s["points"], player.count("Coins")]
		if shot_path != "":
			_test_capture(shot_path)
		request("civ_take", 1000)
		await get_tree().create_timer(0.4).timeout
		var took: int = player.count("Coins") - was[4]
		request("civ_take", 1)
		await get_tree().create_timer(0.4).timeout
		var said: String = player.message
		# The officer's disconnect notification would overwrite this denial.
		await _sync_test("ranks/denial-recorded")
		# Putting back what was taken earns nothing; more than that does.
		request("civ_give", ["Coins", took + 50 + 20])
		await get_tree().create_timer(0.5).timeout
		s = hud.civ.state
		print("TEST the leader: treasury %d, upkeep %d, may take %d; took %d; one more '%s'; gave back %d and treasury %d, points %d to %d" % [was[0], was[1], was[2], took, said, took + 70, s["coins"], was[3], s["points"]])
		print("TEST ledger: %s" % [s.get("ledger", []).map(func(e): return "%s took %d" % [e[1], e[2]])])
		hud.toggle_menu()
		if shot_path != "":
			_test_go(box.position + Vector3(1.4, 0.0, -2.2))
			player.look_at_point(box.position + Vector3(0.0, 0.4, 0.0))
			await get_tree().create_timer(0.7).timeout
			_test_capture(shot_path.replace(".png", "-chest.png"))
		save_world()
		await get_tree().create_timer(2.0).timeout
		get_tree().quit()
		return
	await _sync_test("ranks/issued")
	request("civ_open")
	await get_tree().create_timer(0.5).timeout
	print("TEST invited: %s message='%s'" % [hud.civ.state["invites"], player.message])
	hud.toggle_menu()
	_test_go(mark.call(1))
	await _sync_test("ranks/invited")
	await _sync_test("ranks/day")
	request("civ_open")
	await get_tree().create_timer(0.5).timeout
	var had: Array = hud.civ.state["invites"]
	hud.toggle_menu()
	request("civ_join", civ_public["civs"][0]["id"])
	await _test_until(func(): return player.message.contains("run out"))
	print("TEST run out: shown after four days %s; my_civ=%d message='%s'" % [had, my_civ(), player.message])
	_test_go(mark.call(2))
	await _sync_test("ranks/expired")
	await _test_until(func(): return player.message.contains("invites you"))
	request("civ_join", civ_public["civs"][0]["id"])
	await _test_until(func(): return my_civ() != 0)
	request("civ_open")
	await get_tree().create_timer(0.5).timeout
	print("TEST joined: my_civ=%d rank=%s" % [my_civ(), hud.civ.state.get("rank")])
	hud.toggle_menu()
	_test_go(mark.call(3))
	await _sync_test("ranks/joined")
	var box = chest.call()
	await _test_until(func(): return box.locked)
	# A member: the chest is shut to them, and so is the treasury.
	request("chest_open", box.id)
	await get_tree().create_timer(0.4).timeout
	var first: String = player.message
	request("door_lock", box.id)
	await get_tree().create_timer(0.4).timeout
	var second: String = player.message
	request("civ_take", 10)
	await get_tree().create_timer(0.4).timeout
	print("TEST banded: %s" % box.band.visible)
	print("TEST a member: chest '%s' open=%s; unlocking it '%s'; coins '%s' have %d; prompt '%s'" % [first, hud.chest_panel.visible, second, player.message, player.count("Coins"), box.prompt_text()])
	_test_go(mark.call(4))
	await _sync_test("ranks/member")
	await _test_until(func(): return player.message.contains("is now officer"))
	# An officer: the chest opens, and fifty coins a day come out.
	request("chest_open", box.id)
	await get_tree().create_timer(0.4).timeout
	var opened: bool = hud.chest_panel.visible
	hud.toggle_menu()
	request("civ_open")
	await get_tree().create_timer(0.5).timeout
	print("TEST banner seen: an officer sees it=%s and its choices=%s" % [hud.civ.banner_box.visible and hud.civ.banner_view.texture != null, hud.civ.banner_picks.visible])
	var may: int = hud.civ.state["draw"]
	hud.toggle_menu()
	request("civ_take", 30)
	await get_tree().create_timer(0.4).timeout
	var one: int = player.count("Coins")
	request("civ_take", 50)
	await get_tree().create_timer(0.4).timeout
	var two: int = player.count("Coins")
	request("civ_take", 5)
	await get_tree().create_timer(0.4).timeout
	print("TEST an officer: chest open=%s; may take %d; coins %d then %d then %d; message='%s'; may take now %d" % [opened, may, one, two, player.count("Coins"), player.message, hud.civ.state["draw"]])
	_test_go(mark.call(5))
	await _sync_test("ranks/officer")
	await _test_until(func(): return player.message.contains("took 230"))
	await _sync_test("ranks/denial-recorded")
	get_tree().quit()


## `--test-siege` is run by a host and a client together. The client builds
## a ram and a catapult, wheels the ram up to the host's land before there
## is a war and into it once there is one, rams the hall, and throws a
## stone at it; the host tries the ram's shafts and takes an axe to it.
func _test_siege(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await _sync_test("siege")
	var find := func(kind: String):
		for node in structures.values():
			if node.kind == kind:
				return node
		return null
	var engines := func() -> Array:
		var out: Array = []
		for node in structures.values():
			if node.kind in StructureScript.ENGINES:
				out.append(node.kind)
		out.sort()
		return out
	var ground := func(at: Vector3) -> Vector3:
		return Vector3(at.x, terrain.height_at(at.x, at.z), at.z)
	# Walk in short steps, as somebody with the shafts in hand would.
	var walk := func(to: Vector3, stop: float) -> void:
		for i in 120:
			var left: Vector3 = to - player.global_position
			left.y = 0.0
			if left.length() <= stop + 0.05:
				break
			player.look_at_point(to + Vector3(0.0, 1.5, 0.0))
			_test_go(player.global_position + left.normalized() * minf(0.8, left.length() - stop))
			await get_tree().create_timer(0.07).timeout
	await _sync_test("siege/kit")
	request("test_set", {"Wood": 200, "Stone": 150, "Coins": 300, "Stone Axe": 1, "Hardwood": 80, "Iron Bar": 20, "Fiber": 40, "Hide": 6})
	request("test_xp", {"Building": Skills.xp_for(8)})
	request("test_born")
	if is_host:
		request("test_time", 13.0)
	var site: Vector3 = _test_site(towns[0].position, 100.0)
	var second: Vector3 = _test_site(site, 135.0)
	var home: Vector3 = site if is_host else second
	var out: Vector3 = second - site
	out.y = 0.0
	out = out.normalized()
	var side := Vector3(-out.z, 0.0, out.x)
	var radius: float = CivScript.hall_radius(1)
	var park: Vector3 = ground.call(site + out * (radius + 8.0))
	_test_go(home + Vector3(0.0, 0.0, 7.0))
	await _sync_test("siege/homes", 1.0)
	if not is_host:
		request_place("ram", ground.call(home + Vector3(4.0, 0.0, 9.0)), 0.0)
	await _sync_test("siege/rejected")
	if not is_host:
		print("TEST no civilization: '%s' engines=%s" % [player.message, engines.call()])
	request_place("townhall", home, 0.0)
	await _sync_test("siege/halls", 0.6)
	request("civ_give", ["Coins", 200])
	if not is_host:
		_test_go(park + out * 3.0)
	await _sync_test("siege/park", 1.0)
	var theirs: int = 0
	for entry in civ_public["civs"]:
		if entry["id"] != my_civ():
			theirs = entry["id"]
	var hall = null
	for node in structures.values():
		if node.kind == "townhall" and node.position.distance_to(site) < 1.0:
			hall = node
	if not is_host:
		request_place("ram", park, 0.0)
		request_place("catapult", ground.call(park + side * 6.0), 0.0)
	else:
		_test_go(park + side * -2.5)
	await _sync_test("siege/engines", 0.4)
	var ram = find.call("ram")
	var cat = find.call("catapult")
	if ram == null or cat == null or hall == null:
		push_error("Siege setup missing hall or engines: %s" % [engines.call()])
		get_tree().quit(1)
		return
	if is_host:
		request("haul", ram.id)
	else:
		print("TEST built: engines=%s hardwood=%d whose=%s prompt='%s'" % [engines.call(), player.count("Hardwood"), ram.civ == my_civ(), ram.prompt_text().replace("\n", " | ")])
	await _sync_test("siege/ownership", 0.4)
	if is_host:
		print("TEST not theirs: '%s' in hand=%d" % [player.message, player.hauling])
		_test_go(site + side * 9.0)
	else:
		player.look_at_point(site + Vector3(0.0, 1.5, 0.0))
		request("haul", ram.id)
	await _sync_test("siege/held", 0.4)
	if not is_host:
		print("TEST in hand: %s holder=%s solid=%s" % [player.hauling == ram.id, ram.holder == multiplayer.get_unique_id(), ram.collision_layer == 1])
		# Towards the hall with no war on: it stops at the edge of their land.
		await walk.call(site, radius - 9.0)
	await _sync_test("siege/border", 0.3)
	if not is_host:
		print("TEST no war: the ram is %s their land, %.0f m from where it was built; in hand=%d; message='%s'" % ["outside" if claim_at(ram.position).is_empty() else "inside", ram.position.distance_to(park), player.hauling, player.message])
		request("civ_rel", [theirs, "war"])
	await _sync_test("siege/challenge")
	if is_host:
		request("test_day", 4)
	await _sync_test("siege/grace", 0.4)
	if not is_host:
		request("civ_rel", [theirs, "war"])
	await _sync_test("siege/declaration")
	if is_host:
		request("test_day", 1)
	await _sync_test("siege/war", 0.6)
	if not is_host:
		print("TEST at war: relation='%s'" % relation_text(theirs, my_civ()))
		_test_go(ram.position + out * Balance.ENGINE_AHEAD)
		player.look_at_point(site + Vector3(0.0, 1.5, 0.0))
	await _sync_test("siege/ram", 0.5)
	if not is_host:
		request("haul", ram.id)
		await get_tree().create_timer(0.5).timeout
		await walk.call(site, 8.8)
	await _sync_test("siege/approach", 0.3)
	if not is_host:
		request("engine_use", 0.0)
		await get_tree().create_timer(1.9).timeout
		request("engine_use", 0.0)
	await _sync_test("siege/strikes", 0.5)
	print("TEST rammed: the ram is %.1f m from the hall; hall=%.0f of %.0f" % [Vector2(ram.position.x - site.x, ram.position.z - site.z).length(), hall.health, hall.max_health()])
	if not is_host:
		# Let go of the ram, and go back for the catapult.
		request("haul", ram.id)
		_test_go(cat.position + out * Balance.ENGINE_AHEAD)
		player.look_at_point(site + Vector3(0.0, 1.5, 0.0))
	await _sync_test("siege/catapult", 0.5)
	if is_host:
		_test_go(ram.position + side * 2.5)
	else:
		request("haul", cat.id)
	await _sync_test("siege/aim", 0.6)
	if is_host:
		request_remove(ram.id)
	else:
		var far: float = Vector2(cat.position.x - site.x, cat.position.z - site.z).length()
		request("engine_use", far)
		await get_tree().create_timer(0.5).timeout
		var first: String = player.message
		request("engine_use", far)
		await get_tree().create_timer(0.5).timeout
		print("TEST ring: shown=%s, %.0f m from the catapult and %.1f m from the hall" % [player.landing != null and player.landing.visible, Vector2(player.landing.global_position.x - cat.position.x, player.landing.global_position.z - cat.position.z).length() if player.landing != null else -1.0, Vector2(player.landing.global_position.x - site.x, player.landing.global_position.z - site.z).length() if player.landing != null else -1.0])
		print("TEST thrown: from %.0f m; stone=%d; again at once '%s'; in hand=%s; first '%s'" % [far, player.count("Stone"), player.message, player.hauling == cat.id, first])
	await _sync_test("siege/shot")
	if is_host:
		print("TEST struck by hand: ram=%.0f of %.0f; the client let go=%s solid=%s" % [ram.health, ram.max_health(), ram.holder == 0, ram.collision_layer == 1])
		# Sound, it cannot be taken; beaten down, it can.
		request("haul", ram.id)
		await get_tree().create_timer(0.4).timeout
		var sound: String = player.message
		ram.health = 100.0
		request("haul", ram.id)
		await get_tree().create_timer(0.4).timeout
		print("TEST captured: sound '%s' in hand=%s; beaten down mine=%s in hand=%s" % [sound, false, ram.civ == my_civ(), player.hauling == ram.id])
		request("haul", ram.id)
		await get_tree().create_timer(0.2).timeout
		if shot_path != "":
			_test_go(ram.position + side * 7.0 + out * 5.0)
			player.look_at_point(ram.position + Vector3(0.0, 1.2, 0.0))
			await get_tree().create_timer(0.7).timeout
			_test_capture(shot_path)
			_test_go(cat.position + side * 5.0 + out * 5.5)
			player.look_at_point(cat.position + Vector3(0.0, 1.4, 0.0))
			await get_tree().create_timer(0.7).timeout
			_test_capture(shot_path.replace(".png", "-2.png"))
	await _sync_test("siege/landed", 1.0)
	print("TEST landed: hall=%.0f of %.0f" % [hall.health, hall.max_health()])
	if not is_host:
		request("haul", cat.id)
		await get_tree().create_timer(0.4).timeout
		var had: int = player.count("Hardwood")
		request_remove(cat.id)
		await get_tree().create_timer(0.6).timeout
		print("TEST taken apart: engines=%s hardwood %d more" % [engines.call(), player.count("Hardwood") - had])
	await _sync_test("siege/dismantled")
	await get_tree().create_timer(0.5 if is_host else 0.2).timeout
	get_tree().quit()


## `--test-war` is run by a host and a client together: blows, blocking and
## arrows in the wild, land where nobody may fight, a declared war, a town
## hall broken down, and the spoils.
func _test_war(shot_path: String) -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await _sync_test("war")
	var began: int = Time.get_ticks_msec()
	var until := func(t: float) -> void:
		await get_tree().create_timer(maxf(t - (Time.get_ticks_msec() - began) / 1000.0, 0.05)).timeout
	var other: int = remote_players.keys()[0]
	var me: int = multiplayer.get_unique_id()
	await until.call(1.0)
	request("test_set", {"Wood": 200, "Stone": 150, "Coins": 300, "Spear": 1, "Bow": 1, "Arrow": 10, "Stone Axe": 1, "Copper Armor": 1})
	if is_host:
		request("test_time", 13.0)
	var site: Vector3 = _test_site(towns[0].position, 100.0)
	var wild: Vector3 = site + Vector3(0.0, 0.0, 12.0)
	_test_go(wild + Vector3(-1.2 if is_host else 1.2, 0.0, 0.0))
	await until.call(2.5)
	if is_host:
		request("hit", other)
	await until.call(3.5)
	await _sync_test("war/newcomer")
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
	await _sync_test("war/blocking")
	var before: float = player.health
	await _sync_test("war/block health")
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
	await _sync_test("war/aim")
	if is_host:
		request("shoot", CombatScript.aim(player.global_position + Vector3(0.0, 1.55, 0.0), remote_players[other].global_position + Vector3(0.0, 1.0, 0.0), Balance.ARROW_SPEED))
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
	await _sync_test("war/halls")
	request("civ_give", ["Coins", 200])
	# The host's town has an outpost as well, away from the other town.
	var away: Vector3 = (site - second).normalized()
	away.y = 0.0
	var post: Vector3 = site + away.normalized() * (CivScript.hall_radius(1) + CivScript.OUTPOST_RADIUS)
	post.y = terrain.height_at(post.x, post.z)
	if not is_host:
		_test_go(site + Vector3(1.5, 0.0, 7.0))
	else:
		_test_go(post + Vector3(0.0, 0.0, 4.0))
		await get_tree().create_timer(0.5).timeout
		request_place("outpost", post, 0.0)
		await get_tree().create_timer(0.4).timeout
		print("TEST outpost: '%s' outposts=%d" % [site_problem("outpost", post, my_civ()), structures.values().filter(func(n): return n.kind == "outpost").size()])
		_test_go(site + Vector3(0.0, 0.0, 7.0))
	await until.call(14.0)
	await _sync_test("war/outpost")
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
	await _sync_test("war/declared")
	print("TEST declared: relation='%s' message='%s' hall=%.0f" % [relation_text(theirs, my_civ()), player.message, structures[hall].health])
	if not is_host:
		print("TEST war chest: treasury=%d" % hud.civ.state["coins"])
		hud.toggle_menu()
	if is_host:
		request("test_day", 1)
	await until.call(19.5)
	await _sync_test("war/battle")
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
		# A design is one civilization's alone on its colour; a plain one is not.
		var rival: Dictionary = civ.civs[2]
		var plain = rival.get("banner", [0, 0, 0])
		rival["banner"] = [3, 2, 1]
		print("TEST flown: by another '%s'; by itself '%s'; another colour '%s'; plain '%s'" % [civ.flown_by(int(rival["color"]), [3, 2, 1], 1), civ.flown_by(int(rival["color"]), [3, 2, 1], 2), civ.flown_by((int(rival["color"]) + 1) % 8, [3, 2, 1], 1), civ.flown_by(int(rival["color"]), [0, 0, 0], 1)])
		rival["banner"] = plain
		# The host sleeps by the hall that is about to fall.
		_char(1)["bed"] = true
		_char(1)["spawn"] = site + Vector3(3.0, 0.8, 3.0)
		if shot_path != "":
			hud.civ.toggle_map()
			await get_tree().create_timer(0.6).timeout
			_test_capture(shot_path)
			hud.toggle_menu()
		structures[hall].health = 10.0
	else:
		print("TEST fight on claimed land in a war: health_change=%.0f message='%s'" % [player.health - before, player.message])
	await until.call(25.0)
	await _sync_test("war/capture")
	if not is_host:
		request_remove(hall)
	await until.call(26.5)
	request("civ_open")
	await get_tree().create_timer(0.5).timeout
	print("TEST history: %s; standing %s" % [hud.civ.state.get("annals", []).map(func(e): return e[1]), civ_public["civs"].map(func(e): return [e["name"], e["won"]])])
	if is_host and shot_path != "":
		hud.toggle_menu()
		hud.civ.toggle_annals()
		await get_tree().create_timer(0.5).timeout
		_test_capture(shot_path.replace(".png", "-annals.png"))
		hud.toggle_menu()
	if is_host:
		print("TEST not counted: taken=%s; counted for the victor %d of %d; told as %s" % [structures.values().filter(func(n): return n.kind == "outpost").map(func(n): return n.taken), civ._outposts(2, false), civ._outposts(2), civ_public["civs"][0]["claims"].filter(func(e): return not e[4]).map(func(e): return e[5])])
	if is_host:
		print("TEST unbedded: bed=%s; wakes %.0f m from the hall, in the town '%s'" % [_char(1)["bed"], _char(1)["spawn"].distance_to(site), town_at(_char(1)["spawn"])])
	print("TEST taken: outposts=%d; the land at the hall is '%s' and at the outpost '%s'; halls=%d" % [structures.values().filter(func(n): return n.kind == "outpost").size(), claim_at(site).get("name", ""), claim_at(post).get("name", ""), structures.values().filter(func(n): return n.kind == "townhall").size()])
	print("TEST fallen: civs=%s my_civ=%d treasury=%s bags=%d halls=%d message='%s'" % [civ_public["civs"].map(func(e): return e["name"]), my_civ(), hud.civ.state.get("coins"), bags.size(), structures.values().filter(func(n): return n.kind == "townhall").size(), player.message])
	await _sync_test("war/done", 0.5 if is_host else 0.0)
	get_tree().quit()


## Wait until something is so, or ten seconds.
## `--test-blows`: a boar draws back before it strikes, the strike lands on a
## player who stays, misses one who steps away, and a boar that is hit
## flinches.
func _test_blows() -> void:
	await get_tree().create_timer(2.0).timeout
	# The weakest boar, and of those the one with the fewest hunters about.
	var boar = null
	var fewest := 999
	for c in creatures:
		if c.kind == CreatureScript.Kind.BOAR and c.is_alive():
			var others: int = c.tier * 100
			for other in creatures:
				if other != c and other.kind != CreatureScript.Kind.DEER and other.is_alive() and other.global_position.distance_to(c.global_position) < 40.0:
					others += 1
			if others < fewest:
				fewest = others
				boar = c
	var rearing := func() -> bool: return boar.gait == CreatureScript.Gait.REAR
	var done := func() -> bool: return boar.gait != CreatureScript.Gait.REAR
	player.global_position = boar.global_position + Vector3(1.3, 0.4, 0.0)
	await _test_until(rearing)
	var before: float = player.health
	print("TEST draws back: rearing=%s health=%.0f" % [rearing.call(), before])
	await _test_until(done)
	await get_tree().create_timer(0.2).timeout
	print("TEST strikes: health_change=%.0f message='%s'" % [player.health - before, player.message])
	# Stay for the next one to begin, then step away before it lands.
	player.global_position = boar.global_position + Vector3(1.3, 0.4, 0.0)
	await _test_until(rearing)
	before = player.health
	var was_rearing: bool = rearing.call()
	player.global_position = boar.global_position + Vector3(5.0, 0.4, 0.0)
	await _test_until(done)
	await get_tree().create_timer(0.2).timeout
	print("TEST stepped away: rearing=%s health_change=%.0f" % [was_rearing, player.health - before])
	request("test_set", {"Spear": 1})
	player.global_position = boar.global_position + Vector3(1.3, 0.4, 0.0)
	await get_tree().create_timer(0.2).timeout
	request_attack(boar.index)
	await get_tree().create_timer(0.05).timeout
	print("TEST flinches: reeling=%s health=%.0f of %.0f" % [boar.reel > 0.0, boar.health, boar.max_health()])
	get_tree().quit()


## The weakest living animal of a kind, and of those the one with the fewest
## hunters about it.
func _test_lone(kind: int):
	var found = null
	var fewest := 999
	for c in creatures:
		if c.kind == kind and c.is_alive():
			var others: int = c.tier * 100
			for other in creatures:
				if other != c and not other.kind in CreatureScript.PREY and other.is_alive() and other.global_position.distance_to(c.global_position) < 40.0:
					others += 1
			if others < fewest:
				fewest = others
				found = c
	return found


## `--test-animals`: the animals that keep to their own regions are all in
## them, a ram leaves alone a player who keeps their distance and strikes one
## who does not, a bear's blow is slow to come, and a snowcat hunts by day.
func _test_animals() -> void:
	await get_tree().create_timer(2.0).timeout
	request("test_time", 12.0)
	var parts := PackedStringArray()
	var astray := 0
	for kind in CreatureScript.NAME.size():
		var homes: Array = Balance.CREATURE_REGIONS[kind]
		if homes.is_empty():
			continue
		var count := 0
		# The island's own: the moons' animals are looked at in --test-skiff.
		for c in creatures:
			if c.legend < 0 and c.kind == kind and c.realm == 0:
				count += 1
				if not c.tier in homes or terrain.region_at(c.global_position.x, c.global_position.z) != c.tier:
					astray += 1
		parts.append("%s=%d" % [CreatureScript.NAME[kind].to_lower(), count])
	print("TEST regions: %s astray=%d of %d animals" % [" ".join(parts), astray, creatures.filter(func(c): return c.legend < 0 and c.realm == 0).size()])

	# A client-side animal starts dormant, sleeps after stale data, then
	# snaps directly to its next reported position without a frame of travel.
	var copy := CreatureScript.new()
	copy.world = self
	copy.terrain = terrain
	copy.puppet = true
	copy.kind = CreatureScript.Kind.DEER
	add_child(copy)
	var dormant := copy.lost and not copy.is_physics_processing()
	copy.set_target(player.global_position, 0.0, CreatureScript.Gait.IDLE, 10.0)
	var live := copy.is_physics_processing() and copy.visible
	copy.seen_ms -= STALE_MS + 1
	copy._physics_process(0.016)
	var asleep := copy.lost and not copy.visible and not copy.is_physics_processing()
	var back: Vector3 = player.global_position + Vector3.RIGHT * 3.0
	copy.set_target(back, 1.0, CreatureScript.Gait.IDLE, 10.0)
	var resumed := copy.is_physics_processing() and copy.global_position.is_equal_approx(back)
	print("TEST dormancy: initial=%s live=%s stale=%s resumed=%s" % [dormant, live, asleep, resumed])
	# Force an off-phase frame, then step into range. Deferred walking
	# must catch up once and the stale-data path must clear it.
	copy._dress()
	copy.index = 1 - int(Engine.get_physics_frames() % 3) + 3
	copy.global_position = back + Vector3.RIGHT * 80.0
	copy.gait = CreatureScript.Gait.WALK
	var phase_before := copy.phase
	copy._pose_visible(0.016)
	var deferred := copy.phase == phase_before and copy.pose_elapsed > 0.0
	copy.global_position = back
	copy._pose_visible(0.016)
	var caught_up := is_equal_approx(copy.phase - phase_before, 0.032 * 6.5) and copy.pose_elapsed == 0.0
	copy.global_position = back + Vector3.RIGHT * 80.0
	copy._pose_visible(0.016)
	copy._lose_target()
	print("TEST distant poses: deferred=%s caught_up=%s reset=%s" % [deferred, caught_up, copy.pose_elapsed == 0.0])
	copy.queue_free()

	var ram = _test_lone(CreatureScript.Kind.RAM)
	# This is about one ram: the rest of its herd is sent off out of the way.
	var mates: Array = ram.group
	mates.erase(ram)
	ram.group = [ram]
	ram.lair = ram.global_position
	ram.alert = 0.0
	# It stands where it is for this: one that wandered up to the player
	# would rightly go for them.
	ram.gait = CreatureScript.Gait.IDLE
	ram.timer = 10.0
	for other in mates:
		other.global_position = ram.global_position + Vector3(-70.0, 0.0, 0.0)
		other.alert = 0.0
	_test_go(ram.global_position + Vector3(8.0, 0.0, 0.0))
	await get_tree().create_timer(2.5).timeout
	print("TEST ram at a distance: name='%s' health_change=%.0f charging=%s" % [ram.creature_name(), player.health - 100.0, ram.gait == CreatureScript.Gait.RUN])
	var began: float = player.health
	var hurt := func() -> bool: return player.health < began - 1.0
	for i in 20:
		_test_go(ram.global_position + Vector3(1.3, 0.0, 0.0))
		await get_tree().create_timer(0.25).timeout
		if hurt.call():
			break
	print("TEST ram too close: health_change=%.0f message='%s'" % [player.health - began, player.message])

	_char(1)["health"] = 100.0
	var bear = _test_lone(CreatureScript.Kind.BEAR)
	began = 100.0
	var rearing := func() -> bool: return bear.gait == CreatureScript.Gait.REAR
	for i in 20:
		_test_go(bear.global_position + Vector3(1.6, 0.0, 0.0))
		await get_tree().create_timer(0.1).timeout
		if rearing.call():
			break
	var drew_back: int = Time.get_ticks_msec()
	await _test_until(hurt)
	print("TEST bear: name='%s' drew_back_ms=%d windup=%.2f reach=%.1f health_change=%.0f message='%s'" % [bear.creature_name(), Time.get_ticks_msec() - drew_back, bear.windup(), bear.reach(), player.health - began, player.message])

	_char(1)["health"] = 100.0
	var cat = _test_lone(CreatureScript.Kind.SNOWCAT)
	_test_go(cat.global_position + Vector3(14.0, 0.0, 0.0))
	await get_tree().create_timer(0.3).timeout
	_char(1)["health"] = 100.0
	await _test_until(hurt)
	print("TEST snowcat by day: name='%s' hour=%.0f health_change=%.0f message='%s'" % [cat.creature_name(), time_of_day, player.health - began, player.message])

	_char(1)["health"] = 100.0
	var hare = _test_lone(CreatureScript.Kind.HARE)
	request("test_set", {"Spear": 1})
	_test_go(hare.global_position + Vector3(1.5, 0.0, 0.0))
	await get_tree().create_timer(0.4).timeout
	request_attack(hare.index)
	await get_tree().create_timer(0.4).timeout
	print("TEST hare: name='%s' alive=%s inventory=%s" % [hare.creature_name(), hare.is_alive(), player.inventory])
	get_tree().quit()


# UI notices can be replaced while the joining client loads. Wait for an
# explicit ready message, then start both clocks on the same reliable event.
var sparring_ready := false
var sparring_start := false


func _do(peer: int, action: String, arg: Variant) -> void:
	if allow_tests and action == "test_sparring" and peer_key.has(peer):
		sparring_ready = true
		return
	super._do(peer, action, arg)


func _apply_field_event(kind: String, value: int) -> void:
	if kind == "sparring":
		sparring_start = true
		return
	super._apply_field_event(kind, value)


func _combat_barrier() -> void:
	while remote_players.is_empty():
		await get_tree().process_frame
	if is_host:
		while not sparring_ready:
			await get_tree().process_frame
		sparring_ready = false
		field_event(remote_players.keys()[0], "sparring", 1)
	else:
		sparring_start = false
		request("test_sparring")
		while not sparring_start:
			await get_tree().process_frame


## `--test-windup` is run by a host and a client together. The host's axe is
## drawn back before it lands, and the client sees that before it is hurt.
## Stepping away while it is drawn back, the client is not hit. Struck with a
## sword while drawing the axe back, the host's blow never comes.
func _test_windup() -> void:
	await _combat_barrier()
	var began: int = Time.get_ticks_msec()
	var clock := func() -> float: return (Time.get_ticks_msec() - began) / 1000.0
	var until := func(t: float) -> void:
		while clock.call() < t:
			await get_tree().process_frame
	var other: int = remote_players.keys()[0]
	request("test_set", {"Copper Sword": 1, "Copper Axe": 1})
	request("test_born")
	var wild: Vector3 = _test_site(towns[0].position, 100.0) + Vector3(0.0, 0.0, 12.0)
	_test_go(wild + Vector3(-1.2 if is_host else 1.2, 0.0, 0.0))
	await until.call(3.0)
	request("hold", "Copper Axe" if is_host else "Copper Sword")
	# The harm done to the other since `mark`, as the host knows it.
	var mark: float = 0.0
	var harm := func(since: float) -> float: return since - _char(other)["health"]

	# One blow, watched.
	await until.call(4.0)
	if is_host:
		mark = _char(other)["health"]
		request("hit", other)
		var at_once: float = harm.call(mark)
		await get_tree().create_timer(0.25).timeout
		var early: float = harm.call(mark)
		await get_tree().create_timer(0.45).timeout
		print("TEST drawn back: harm at_once=%.0f after_a_quarter_second=%.0f after_it_landed=%.0f" % [at_once, early, harm.call(mark)])
	else:
		var was: float = player.health
		var seen := false
		var in_time := false
		while clock.call() < 5.0:
			if remote_players[other].wind_time > 0.0 and not seen:
				seen = true
				in_time = player.health > was - 1.0
			await get_tree().process_frame
		print("TEST seen: drawn_back=%s before_the_blow=%s health_change=%.0f" % [seen, in_time, player.health - was])

	# The client steps away as soon as it sees the axe go back.
	await until.call(6.0)
	if is_host:
		mark = _char(other)["health"]
		request("hit", other)
		await until.call(7.0)
		print("TEST stepped away: harm=%.0f" % harm.call(mark))
	else:
		while clock.call() < 7.0:
			if remote_players[other].wind_time > 0.0:
				_test_go(wild + Vector3(9.0, 0.0, 0.0))
				break
			await get_tree().process_frame
		await until.call(7.2)
		_test_go(wild + Vector3(1.2, 0.0, 0.0))

	# The client's sword lands while the host's axe is still drawn back.
	await until.call(8.5)
	await _combat_barrier()
	var mine: float = player.health
	if is_host:
		mark = _char(other)["health"]
		request("hit", other)
	else:
		await get_tree().create_timer(0.05).timeout
		request("hit", other)
	await until.call(9.6)
	if is_host:
		print("TEST cut short: my_health_change=%.0f harm=%.0f blows_waiting=%d" % [player.health - mine, harm.call(mark), combat.blows.size()])
	await until.call(10.0)
	if not is_host:
		request("dodge")
		await _wait_until(func(): return player.dodge_cooldown > 0, 2.0)
		print("TEST dodge receipt: rolling=%s" % [player.dodge_cooldown > 0])
	else:
		await _wait_until(func(): return combat.dodges.has(other), 2.5)
		print("TEST dodge request: accepted=%s" % [combat.dodges.has(other)])
	await until.call(11.0)
	var room = vaults[0]
	if is_host:
		_char(other)["found"].append(room.hollow.title)
		# Establish the same movement baseline as a real server before the
		# carry, so queued packets from the entrance cannot undo the trip.
		await _wait_until(func(): return player_position(other).distance_to(room.nodes["enter"].global_position) < 4.0, 5.0)
		strict_moves = true
		print("TEST vault gate: ", player_position(other), " baseline ", moves[other]["pos"])
		await _wait_until(func(): return room.trials.has(other), 15.0)
		var arrived: bool = room.trials.has(other)
		print("TEST vault travel host: ", player_position(other), " baseline ", moves[other]["pos"])
		# Exercise the same field events as a remote puzzle completion, without
		# teleporting the visitor past any gates or changing the host's room.
		if arrived:
			for rune in room.ORDER[0]:
				var key := str(rune)
				room.use(other, _char(other), room.nodes[key].global_position, key)
			print("TEST private gate: remote=%s host=%s" % [room.trials[other]["step"] == 3, room.opened])
		await _wait_until(func(): return not room.trials.has(other), 20.0)
		print("TEST vault departure: ", player_position(other), " corrections ", refused)
		print("TEST remote vault: entered=%s left=%s" % [arrived, not room.trials.has(other)])
	else:
		player.global_position = room.nodes["enter"].global_position + Vector3(0, -0.7, 1.3).rotated(Vector3.UP, room.hollow.rotation.y)
		await get_tree().create_timer(0.9).timeout
		request("vault", [0, "enter"])
		await _wait_until(func(): return room.contains(player.global_position), 12.0)
		var arrived: bool = room.contains(player.global_position)
		print("TEST vault travel client: ", player.global_position, " ", player.message)
		await _wait_until(func(): return room.opened == 1, 5.0)
		print("TEST remote gate: opened=%s" % room.opened)
		await get_tree().create_timer(0.6).timeout
		request("vault", [0, "leave"])
		await _wait_until(func(): return player.global_position.distance_to(room.outside) < 2, 12.0)
		print("TEST vault travel: arrived=%s returned=%s" % [arrived, player.global_position.distance_to(room.outside) < 2])
	await get_tree().create_timer(1.5 if is_host else 0.2).timeout
	get_tree().quit()


## `--test-warpets` is run by a host and a client together. The host has a
## tame boar. Before there is a war it leaves the client alone and the client
## cannot hurt it. Once their civilizations are at war it goes for the
## client, and the client kills it.
func _test_warpets() -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await _sync_test("warpets")
	var began: int = Time.get_ticks_msec()
	var until := func(t: float) -> void:
		await get_tree().create_timer(maxf(t - (Time.get_ticks_msec() - began) / 1000.0, 0.05)).timeout
	var other: int = remote_players.keys()[0]
	request("test_set", {"Wood": 200, "Stone": 150, "Coins": 300, "Copper Sword": 1})
	request("test_born")
	var site: Vector3 = _test_site(towns[0].position, 100.0)
	var second: Vector3 = _test_site(site, 135.0)
	var wild: Vector3 = site + Vector3(0.0, 0.0, 12.0)
	var boar = null
	if is_host:
		request("test_time", 13.0)
		# The taming itself is another test's business.
		boar = _test_lone(CreatureScript.Kind.BOAR)
		boar.owner_key = peer_key[1]
		cl_creature_owner.rpc(boar.index, 1, false, player_names.get(1, "Someone"))
		boar.owner_key = peer_key[1]
	_test_go(wild + Vector3(-2.0 if is_host else 2.0, 0.0, 0.0))
	await until.call(4.0)
	if not is_host:
		for c in creatures:
			if c.is_tame():
				boar = c
	var before: float = player.health
	await until.call(6.0)
	if not is_host:
		request_attack(boar.index)
	await until.call(7.0)
	if is_host:
		print("TEST before the war: boar_health=%.0f of %.0f gap_to_other=%.0f" % [boar.health, boar.max_health(), boar.global_position.distance_to(remote_players[other].global_position)])
		_test_go(site + Vector3(0.0, 0.0, 7.0))
	else:
		print("TEST before the war: health_change=%.0f foe=%s label='%s'" % [player.health - before, pet_is_foe(boar), boar.label.text])
		_test_go(second + Vector3(0.0, 0.0, 7.0))
	await until.call(8.5)
	request_place("townhall", site if is_host else second, 0.0)
	await until.call(9.5)
	request("civ_give", ["Coins", 200])
	await until.call(10.5)
	if is_host:
		request("test_day", 4)
	await until.call(11.5)
	var theirs: int = 0
	for entry in civ_public["civs"]:
		if entry["id"] != my_civ():
			theirs = entry["id"]
	if not is_host:
		request("civ_rel", [theirs, "war"])
	await until.call(12.5)
	if is_host:
		request("test_day", 1)
	await until.call(13.5)
	_test_go(wild + Vector3(-2.0 if is_host else 2.0, 0.0, 0.0))
	await until.call(14.5)
	before = player.health
	await until.call(20.0)
	if not is_host:
		print("TEST in the war: relation='%s' health_change=%.0f message='%s' foe=%s" % [relation_text(theirs, my_civ()), player.health - before, player.message, pet_is_foe(boar)])
		for i in 6:
			if boar.is_alive() and not boar.lost:
				_test_go(boar.global_position + Vector3(1.6, 0.0, 0.0))
				await get_tree().create_timer(0.15).timeout
				request_attack(boar.index)
			await get_tree().create_timer(0.5).timeout
	var heard := ""
	while Time.get_ticks_msec() - began < 25000:
		if player.message.begins_with("Your "):
			heard = player.message
		await get_tree().create_timer(0.1).timeout
	if is_host:
		print("TEST struck back: boar_alive=%s tame=%s message='%s'" % [boar.is_alive(), boar.is_tame(), heard])
	else:
		print("TEST killed: boar_alive=%s tame=%s meat=%d" % [boar.is_alive(), boar.is_tame(), player.count("Raw Meat")])
	await get_tree().create_timer(1.5 if is_host else 0.2).timeout
	get_tree().quit()


## `--test-hunt` is run by a host and a client together, against Old Tusk
## with a sixth of its health. For eight seconds the host strikes it alone,
## from in front, and it gains on them. Then the client strikes from behind
## while the host holds its eye, and it dies; both have a tusk.
func _test_hunt() -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	# Both keep time from the same moment, which the host names.
	await _sync_test("hunt")
	var began: int = Time.get_ticks_msec()
	var clock := func() -> float: return (Time.get_ticks_msec() - began) / 1000.0
	var tusk = null
	for c in creatures:
		if c.kind == CreatureScript.Kind.TUSK:
			tusk = c
	request("test_set", {"Copper Sword": 1, "Star Armor": 1})
	_test_go(tusk.lair + Vector3(2.0 if is_host else -14.0, 0.0, 0.0))
	await get_tree().create_timer(3.0 - clock.call()).timeout
	if is_host:
		tusk.health = 1000.0
		tusk.harm.clear()
	var turned := false
	var told_alone := false
	# Stand so far to one side of it, moving only when it has moved.
	var stand := func(aside: float) -> void:
		var want: Vector3 = tusk.global_position + Vector3(aside, 0.0, 0.0)
		if Vector2(want.x - player.global_position.x, want.z - player.global_position.z).length() > 0.5:
			_test_go(want)
	while clock.call() < 80.0 and tusk.is_alive():
		if is_host:
			_char(1)["health"] = 100.0
			stand.call(2.0)
			request_attack(tusk.index)
			if clock.call() >= 11.0 and not told_alone:
				told_alone = true
				print("TEST alone: from 1000 to %.0f in eight seconds, facing=%s" % [tusk.health, tusk.facing(player.global_position)])
		elif clock.call() >= 11.0 and not tusk.lost:
			stand.call(-3.6)
			request_attack(tusk.index)
			turned = turned or player.message.begins_with("Its hide")
		await get_tree().create_timer(0.7).timeout
	var took: float = clock.call() - 11.0
	await get_tree().create_timer(1.0).timeout
	if is_host:
		print("TEST together: dead=%s seconds=%.0f tusks=%d message='%s'" % [not tusk.is_alive(), took, player.count("Great Tusk"), player.message])
	else:
		print("TEST helper: tusks=%d turned=%s message='%s'" % [player.count("Great Tusk"), turned, player.message])
	await get_tree().create_timer(1.5 if is_host else 0.2).timeout
	get_tree().quit()


## `--test-beasts`: each great beast is at a lair in its own region, away from
## the towns. Old Tusk hits whoever is in reach, its hide turns three quarters
## of a blow from in front and none of one from behind, it mends, and when it
## dies it leaves a tusk that a knife can be made of.
func _test_beasts() -> void:
	await get_tree().create_timer(2.0).timeout
	request("test_time", 12.0)
	var great: Array = []
	for c in creatures:
		if c.kind in CreatureScript.GREAT:
			great.append(c)
	var parts := PackedStringArray()
	var near_town := 0
	for c in great:
		parts.append("%s in %s %.0f" % [c.creature_name(), terrain.REGION_NAME[terrain.region_at(c.lair.x, c.lair.z)], c.max_health()])
		if town_at(c.lair, 100.0) != "":
			near_town += 1
	print("TEST beasts: %s near_a_town=%d" % ["; ".join(parts), near_town])
	var tusk = great[0]
	print("TEST pets: would_fight=%s" % (nearest_threat(great[1].global_position, 3.0) == great[1]))

	request("test_set", {"Copper Sword": 1})
	_test_go(tusk.global_position + Vector3(3.0, 0.0, 0.0))
	var began: float = 100.0
	var hurt := func() -> bool: return player.health < began - 1.0
	await _test_until(func(): return hud.threats.has(tusk) or hurt.call())
	var warned: bool = hud.threats.has(tusk) and not hurt.call()
	await _test_until(hurt)
	await get_tree().process_frame
	print("TEST strike warning: before=%s cleared=%s" % [warned, not hud.threats.has(tusk)])
	print("TEST struck: health_change=%.0f message='%s' windup=%.1f" % [player.health - began, player.message, tusk.windup()])

	_char(1)["health"] = 100.0
	var me: String = peer_key.get(1, "")
	tusk.harm.clear()
	request_attack(tusk.index)
	print("TEST from in front: facing=%s counted=%.0f of 52 message='%s'" % [tusk.facing(player.global_position), tusk.harm.get(me, 0.0), player.message])
	var behind: Vector3 = tusk.global_position + tusk.global_transform.basis.z * 3.0
	print("TEST from behind: facing=%s left_of_52=%.0f, in front %.0f" % [tusk.facing(behind), tusk.turned(behind, 52.0, "nobody"), tusk.turned(player.global_position, 52.0, "nobody")])

	tusk.health = tusk.max_health() - 2000.0
	var low: float = tusk.health
	await get_tree().create_timer(2.0).timeout
	print("TEST mends in a fight: gained=%.0f" % (tusk.health - low))
	_test_go(tusk.lair + Vector3(60.0, 0.0, 0.0))
	low = tusk.health
	await get_tree().create_timer(2.0).timeout
	print("TEST mends left alone: gained=%.0f" % (tusk.health - low))

	_char(1)["health"] = 100.0
	_test_go(tusk.global_position + Vector3(3.0, 0.0, 0.0))
	await get_tree().create_timer(0.6).timeout
	_char(1)["health"] = 100.0
	tusk.health = 5.0
	request_attack(tusk.index)
	await get_tree().create_timer(0.3).timeout
	print("TEST fallen: alive=%s tusks=%d meat=%d back_in=%.0f message='%s'" % [tusk.is_alive(), player.count("Great Tusk"), player.count("Raw Meat"), tusk.respawn_timer, player.message])

	var recipe := -1
	for i in Items.RECIPES.size():
		if Items.RECIPES[i]["item"] == "Tusk Knife":
			recipe = i
	request("test_set", {"Great Tusk": 1, "Hardwood": 2, "Leather": 1})
	request("test_xp", {"Crafting": 200000})
	request("craft", recipe)
	await get_tree().create_timer(0.3).timeout
	print("TEST made: inventory=%s mend_cost=%s" % [player.inventory, Items.repair_cost(Items.RECIPES[recipe])])
	var foe = great[1]
	_test_go(foe.global_position + foe.global_transform.basis.z * 2.0)
	var hunter: Dictionary = _char(1)
	hunter["pos"] = player.global_position
	hunter["health"] = 100.0
	hunter["next_swing"] = 0
	hunter["stamina"] = 1.0
	request("dodge")
	var tired: bool = not combat.dodges.has(1)
	hunter["stamina"] = 100.0
	request("dodge")
	hunter["next_swing"] = 0
	request("dodge")
	damage_player(1, 10.0, "Wolf", foe.global_position)
	var evaded: bool = hunter["health"] == 100.0 and hunter["stamina"] == 100.0 - Balance.DODGE_COST and player.dodge_left > 0.0
	combat.dodges[1] -= Balance.DODGE_MS + 1
	damage_player(1, 10.0, "Wolf", foe.global_position)
	var expired: bool = hunter["health"] < 100.0
	request("test_set", {"Copper Sword": 1})
	# Start two hits in. The finisher earns mastery 1 on the fifth valid hit.
	var sword := Items.discipline("Copper Sword")
	hunter.get_or_add("mastery", {})[sword] = 2
	var initial_xp: int = hunter["skills"].get("Combat", 0)
	var hits := []
	for i in 3:
		hunter["next_swing"] = 0
		var hp: float = foe.health
		request_attack(foe.index)
		request_attack(foe.index) # Inside the cooldown, this must not count.
		hits.append(hp - foe.health)
	# Exercise both edges of the opening without relying on rendering speed.
	combat.dodges[1] = Time.get_ticks_msec() - Balance.PERFECT_MS - 1
	damage_player(1, 10.0, "Bear", foe.global_position, foe.index)
	var ordinary: bool = not combat.counters.has(1)
	combat.dodges[1] = Time.get_ticks_msec()
	damage_player(1, 10.0, "Bear", foe.global_position, foe.index)
	var specific: bool = combat.counters.has(1) and not combat.take_counter(1, tusk.index)
	if combat.counters.has(1):
		combat.counters[1]["until"] = -1
	var elapsed: bool = not combat.take_counter(1, foe.index)
	var mastered: float = hits[0] * 1.03
	var combo: bool = hunter.mastery[sword] == 5 and hits[0] > 0 and hits[1] == hits[0] and is_equal_approx(float(hits[2]), mastered * Balance.FINISHER) and hud.hit_count == 3 and not combat.chains.has(1)
	combat.dodges[1] = Time.get_ticks_msec()
	damage_player(1, 10.0, "Bear", foe.global_position, foe.index)
	hunter["next_swing"] = 0
	hunter["stamina"] = 100.0
	# A combo can level Combat. Compare both blows at the same skill level.
	print("TEST counter levels: %d -> %d" % [Skills.level(initial_xp), Skills.level_of(hunter["skills"], "Combat")])
	hunter["skills"]["Combat"] = initial_xp
	var before_counter: float = foe.health
	request_attack(foe.index)
	print("TEST counter damage: base=%.3f counter=%.3f" % [hits[0], before_counter - foe.health])
	var boosted: bool = hunter.mastery[sword] == 6 and is_equal_approx(before_counter - foe.health, mastered * (1.0 + Balance.COUNTER_BONUS))
	print("TEST counter: ordinary=%s specific=%s expired=%s boosted=%s spent=%s" % [ordinary, specific, elapsed, boosted, not combat.take_counter(1, foe.index)])
	combat.chain_hit(1, 1, "Copper Sword")
	var changed: bool = combat.chain_hit(1, 2, "Copper Sword") == 1
	combat.chains[1]["until"] = -1
	var timeout: bool = combat.chain_hit(1, 2, "Copper Sword") == 1
	var arts := 0
	for weapon in Balance.ARTS:
		var hit_number := 1
		if weapon == "Choir Sword":
			hit_number = 3
		elif weapon == "Cinder Spear":
			hit_number = 2
		var fraction := 1.0 if weapon == "Flintwake Sword" else 0.24
		var active := CombatScript.active_art(weapon, hit_number, weapon == "Aurorite Sword", weapon == "Tidecall Spear", fraction)
		if active and not CombatScript.active_art(weapon, 1, false, false, 0.25) and hud.describe(weapon).contains(Balance.ARTS[weapon][0]):
			arts += 1
	request("test_set", {"Choir Sword": 1, "Moonlace Tea": 1})
	request("eat", "Moonlace Tea")
	hunter["stamina"] = 70.0
	hunter["next_swing"] = 0
	combat.chain_hit(1, foe.index, "Choir Sword")
	combat.chain_hit(1, foe.index, "Choir Sword")
	var before_bell: float = foe.health
	var expected: float = 88.0 * (1.0 + Skills.level_of(hunter["skills"], "Combat") / 100.0) * (Balance.FINISHER + 0.6)
	request_attack(foe.index)
	var bell := is_equal_approx(before_bell - foe.health, expected)
	var refund := is_equal_approx(hunter["stamina"], 80.0 - Items.swing_stamina(Items.ITEMS["Choir Sword"]))
	print("TEST arts: count=%d bell=%s refund=%s" % [arts, bell, refund])
	var trail_found := false
	for track in tracks:
		if track.get("emberhide", false):
			var prints := _draw_tracks(track)
			trail_found = track_text(track).begins_with("Emberhide bear") and prints.get_child(0).texture_emission != null
			prints.queue_free()
			break
	var prize := false
	var stronger := false
	for animal in creatures:
		if animal.emberhide:
			var bite_power: float = animal.bite()
			animal.owner_id = 1
			stronger = animal.tier >= 2 and is_equal_approx(bite_power, animal.bite() * 1.25)
			animal.owner_id = 0
			var purse: int = player.count("Coins")
			var threads: int = player.count("Star Filament")
			var before_day := day
			var before_hour := time_of_day
			day = 2
			time_of_day = 21.0
			events.step(self, 0.2)
			_hit_creature(1, hunter, animal, animal.health + 1.0)
			day = 3
			time_of_day = 2.0
			events.step(self, 0.2)
			print("TEST Blood Moon hunt: %s" % (player.count("Star Filament") == threads + 1 and events.blood and not events.hunt_reward(hunter)))
			day = before_day
			time_of_day = before_hour
			events.step(self, 0.2)
			prize = player.count("Coins") == purse + 5 * animal.tier
			break
	print("TEST Emberhide: trail=%s wild=%s prize=%s" % [trail_found, stronger, prize])
	print("TEST evasion: tired=%s dodged=%s expired=%s combo=%s reset=%s" % [tired, evaded, expired, combo, changed and timeout])
	_test_disciplines(foe, hunter)
	_test_plunge(foe, hunter)
	_test_myths(hunter)
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func _test_myths(hunter: Dictionary) -> void:
	request("test_set", {"Glowcap": 4, "Cobalt Bar": 12, "Fiber": 24})
	request("test_xp", {"Crafting": Skills.xp_for(30)})
	var checked := 0
	var tactics := true
	var habitats := true
	var storm := myths.beasts[1] as Node
	weather = W_CLEAR
	storm._simulate(0.1)
	var hidden: bool = not storm.is_alive()
	weather = W_STORM
	storm._simulate(0.1)
	hidden = hidden and storm.is_alive() and storm.descent > 0
	var fox = myths.beasts[6]
	var sylvaris = myths.beasts[0]
	player.global_position = sylvaris.lair + Vector3.UP
	hunter.health = 100.0
	hunter.blocking = false
	combat.dodges.erase(1)
	myths.cast(self, sylvaris, sylvaris.lair, 3.0, 1.0, 12)
	myths.step(self, 0.5)
	tactics = tactics and hunter.health == 100.0
	myths.step(self, 0.6)
	tactics = tactics and hunter.health < 100.0
	var after: float = hunter.health
	combat.dodges[1] = Time.get_ticks_msec()
	myths.cast(self, sylvaris, sylvaris.lair, 3.0, 1.0, 12)
	myths.step(self, 1.1)
	tactics = tactics and hunter.health == after
	for animal in myths.beasts:
		animal._dress()
		animal._animate(0.01)
		habitats = habitats and not animal.puppet and animal.dressed
		if not animal.guardian():
			continue
		if animal.legend == animal.TIDE:
			habitats = habitats and animal.lair.y < terrain.water_level
		if animal.legend == animal.DRAGON:
			habitats = habitats and animal.realm == 2
		var ok: bool = animal.diet().is_empty() and animal.plates.get_child_count() == 2
		for rank in range(1, 4):
			animal.health = animal.max_health() * (1.0 - (rank - 1) * 0.35)
			animal._animate(0.02)
			ok = ok and animal.stage() == rank and animal.plates.get_child(0).visible == (rank == 1) and animal.plates.get_child(1).visible == (rank < 3)
			var hit: float = animal.armored_hit(100, 10, peer_key[1])
			ok = ok and is_equal_approx(hit, [0.0, 55.0, 78.0, 100.0][rank]) and animal.armored_hit(100, 80, peer_key[1]) == 100
			myths.zones.clear()
			animal.cast(animal.lair + Vector3.RIGHT * 2)
			tactics = tactics and myths.zones.size() == rank
		myths.zones.clear()
		_hit_creature(1, hunter, animal, 5000.0)
		if ok and player.count(Items.Catalog.SPOILS[animal.legend]) == 1 and animal.respawn_timer == Balance.GREAT_RESPAWN:
			checked += 1
	var family := false
	var rare := false
	for animal in creatures:
		if animal.juvenile and animal.group.size() > 1 and animal.meals_needed() < CreatureScript.FEEDS_TO_TAME[animal.kind] and animal.shape.shape.height < CreatureScript.BODY_HEIGHT[animal.kind]:
			family = true
		if animal.rare_coat:
			animal._dress()
			rare = animal.glow_power > 2.0
	player.global_position = fox.global_position + Vector3.RIGHT
	_sort_players()
	fox._think(0.1)
	var guide: bool = fox.velocity.dot(fox.treasure - fox.global_position) > 0
	for n in 3:
		fox.chew_timer = 0
		request_feed(fox.index)
	guide = guide and fox.owner_id == 1 and player.count("Glowcap") == 1 and myths.clue(self, player.global_position).begins_with("Nymbra")
	_add_structure(987655, "workbench", player.global_position, 0.0, 1)
	var crafted := 0
	for charm in Items.Catalog.CHARMS:
		request("craft", _recipe(charm))
		request("gear", [charm, "equip"])
		if Gear.worn(hunter, "accessory") == charm:
			crafted += 1
	print("TEST myths: bosses=%d charms=%d zones=%s storm=%s habitats=%s guide=%s family=%s rare=%s" % [checked, crafted, tactics, hidden, habitats, guide, family, rare])


func _test_plunge(foe, hunter: Dictionary) -> void:
	var start: Vector3 = player.global_position
	request("test_set", {"Greatsword": 1})
	player.hold("Greatsword")
	var aim: Vector3 = foe.shape.global_position
	hunter.next_swing = 0
	hunter.stamina = 100.0
	foe.health = 5000.0
	combat.clear_actions(1)
	player.global_position.y = terrain.height_at(start.x, start.z)
	request("technique", [foe.index, "leap", aim])
	var grounded: bool = foe.health == 5000.0 and hunter.stamina == 100.0
	player.velocity = Vector3.UP * 5.0
	player.move_and_slide()
	player.global_position.y += 0.72
	request("technique", [foe.index, "leap", aim])
	print("TEST plunge: grounded=%s air=%s" % [grounded, foe.health < 5000.0 and hunter.stamina < 100.0])
	player.velocity = Vector3.ZERO
	player.global_position = start


func _test_disciplines(foe, hunter: Dictionary) -> void:
	var arts = combat.techniques
	combat.clear_actions(1)
	foe.health = 10000.0
	foe.gait = CreatureScript.Gait.IDLE
	foe.posture = 0.0
	foe.stagger_left = 0.0
	hunter.health = 100.0
	hunter.stamina = 100.0
	hunter.next_swing = 0
	hunter.blocking = false
	var centre: Vector3 = foe.shape.global_position
	player.look_at(Vector3(centre.x, player.global_position.y, centre.z))
	request("block", true)
	damage_player(1, 15.0, "Beast", foe.global_position, foe.index)
	var parried: bool = hunter.health == 100 and combat.take_counter(1, foe.index)
	request("block", false)
	player.rotate_y(PI)
	arts.guard_ready.clear()
	request("block", true)
	damage_player(1, 15.0, "Beast", foe.global_position, foe.index)
	var rear: bool = hunter.health < 100.0
	request("block", false)
	player.rotate_y(PI)
	var count := 0
	var reject := true
	for item in Items.BASE_ITEMS:
		if not Items.ITEMS[item].has("art"):
			continue
		request("test_set", {item: 1, "Arrow": 2})
		player.hold(item)
		hunter.next_swing = 0
		hunter.stamina = 100.0
		arts.recovery.clear()
		var old: float = foe.health
		request("technique", [foe.index, "heavy", centre])
		request("technique", [foe.index, "art", Vector3.INF])
		reject = reject and foe.health == old and hunter.stamina == 100.0
		request("technique", [foe.index, "art", centre])
		var after: float = foe.health
		hunter.next_swing = 0
		request("technique", [foe.index, "art", centre])
		reject = reject and foe.health == after
		if old > after and hunter.get("mastery", {}).get(item, 0) == 1 and (item != "Longbow" or hunter.inventory.Arrow == 1):
			count += 1
		else:
			print("TEST missed art ", item, " held=", hunter.held, " target=", centre, " at=", player.global_position)
	var broken: bool = foe.stagger_left > 0.0
	foe.stagger_left = 0.0
	hunter.stamina = 100.0
	hunter.next_swing = 0
	request("charge")
	arts.charges[1].start -= 900
	var hp: float = foe.health
	request("technique", [foe.index, "heavy", centre])
	var charged: bool = foe.health < hp and not arts.charges.has(1)
	# A full charge can complete a light, light, heavy combo even when
	# the charge used up the last of the chain window.
	var combo: bool = hud.hit_count == 2
	hunter.next_swing = 0
	request("charge")
	arts.charges[1].start -= 900
	combat.chains[1].until = Time.get_ticks_msec() - 300
	request("technique", [foe.index, "heavy", centre])
	combo = combo and hud.hit_count == 3 and not combat.chains.has(1)
	var wet_before := rain_amount
	var wet_damage := 0.0
	var dry_damage := 0.0
	request("test_set", {"Arcane Staff": 1})
	player.hold("Arcane Staff")
	for wet in [false, true]:
		rain_amount = 1.0 if wet else 0.0
		hunter.next_swing = 0
		hunter.stamina = 100.0
		foe.stagger_left = 0.0
		foe.posture = 0.0
		hp = foe.health
		request("technique", [foe.index, "light", centre])
		if wet:
			wet_damage = hp - foe.health
		else:
			dry_damage = hp - foe.health
	rain_amount = wet_before
	var elemental: bool = wet_damage > dry_damage and dry_damage > 0.0 and foe.element == "Lightning" and foe.elemental_until > age
	var start_health: float = hunter.health
	var legendary := true
	rain_amount = 0.0
	for weapon in ["Tide Master Heartfire", "Raincaller"]:
		request("test_set", {weapon: 1})
		player.hold(weapon)
		arts.recovery.clear()
		foe.posture = 99.0
		foe.stagger_left = 0.0
		hunter.next_swing = 0
		hunter.stamina = 100.0
		hunter.health = 60.0
		hp = foe.health
		request("technique", [foe.index, "art", centre])
		legendary = legendary and foe.health < hp and (hunter.health == 68.0 if weapon != "Raincaller" else hunter.mastery.get("Arcane Staff", 0) == 4)
	rain_amount = wet_before
	hunter.health = start_health
	print("TEST legendary: %s" % legendary)
	request("test_set", {"Longbow": 1})
	player.hold("Longbow")
	hunter.stamina = 100.0
	hunter.next_swing = 0
	hp = foe.health
	request("technique", [foe.index, "light", centre])
	reject = reject and foe.health == hp and hunter.stamina == 100.0 and hunter.mastery.Longbow == 1
	var ranks: bool = arts.rank(4) == 0 and arts.rank(5) == 1 and arts.rank(500) == 10 and arts.rank(900) == 10
	print("TEST disciplines: combo=%s elemental=%s ranks=%s" % [combo, elemental, ranks])
	print("TEST disciplines: arts=%d rejected=%s parry=%s rear=%s break=%s charged=%s" % [count, reject, parried, rear, broken, charged])


## A place `far` metres from `from` with dry ground all the way between: an
## animal will not follow anyone into the water.
func _test_dry(from: Vector3, far: float) -> Vector3:
	for i in 16:
		var way := Vector3(cos(i * TAU / 16.0), 0.0, sin(i * TAU / 16.0))
		var dry := true
		for step in range(1, 9):
			var at: Vector3 = from + way * far * (step / 6.0)
			if terrain.height_at(at.x, at.z) < 1.0 or town_at(at, 10.0) != "":
				dry = false
		if dry:
			return from + way * far
	return from + Vector3(far, 0.0, 0.0)


## `--test-night`: a shadowcat hunts a player in the dark from further off
## than a wolf would, is gone at first light, and is back after dark, away
## from anyone. It cannot be fed.
func _test_night() -> void:
	await get_tree().create_timer(2.0).timeout
	request("test_time", 0.0)
	request("test_set", {"Raw Meat": 3})
	# They are all gone by day; give them a moment of dark to come out.
	await get_tree().create_timer(1.5).timeout
	# The weakest shadowcat, and of those the one with the fewest hunters about.
	var cat = null
	var fewest := 999
	for c in creatures:
		if c.kind == CreatureScript.Kind.CAT and c.is_alive():
			var others: int = c.tier * 100
			for other in creatures:
				if other != c and other.kind != CreatureScript.Kind.DEER and other.is_alive() and other.global_position.distance_to(c.global_position) < 45.0:
					others += 1
			if others < fewest:
				fewest = others
				cat = c
	print("TEST shadowcat: name='%s' health=%.0f bite=%.0f run=%.1f sprint=%.1f" % [cat.creature_name(), cat.max_health(), cat.bite(), CreatureScript.RUN_SPEED[cat.kind], PlayerScript.SPRINT_SPEED])
	# Twenty metres off: further than a wolf sees, not further than this does.
	_test_go(_test_dry(cat.global_position, 20.0))
	var began: float = player.health
	var bitten := func() -> bool: return player.health < began - 1.0
	await _test_until(bitten)
	print("TEST hunted in the dark: health_change=%.0f message='%s'" % [player.health - began, player.message])
	print("cat: gap=%.1f gait=%d awake=%s far=%s alert=%.1f hour=%.1f night=%s town='%s' fire=%s torch=%s at=%s player=%s near=%s" % [cat.global_position.distance_to(player.global_position), cat.gait, cat.awake, cat.far, cat.alert, time_of_day, is_night(), town_at(player.global_position), near_fire(player.global_position, 6.5), torch_lit(1), cat.global_position, player.global_position, nearest_player(cat.global_position)])
	request_feed(cat.index)
	await get_tree().create_timer(0.3).timeout
	print("TEST fed: message='%s' meat=%d tame=%s" % [player.message, player.count("Raw Meat"), cat.is_tame()])
	request("test_time", 12.0)
	var gone := func() -> bool: return cat.gait == CreatureScript.Gait.GONE
	await _test_until(gone)
	print("TEST first light: gone=%s seen=%s" % [gone.call(), cat.visible])
	_char(1)["health"] = 100.0
	await get_tree().create_timer(1.5).timeout
	print("TEST by day: still_gone=%s" % gone.call())
	request("test_time", 0.0)
	var back := func() -> bool: return cat.is_alive()
	await _test_until(back)
	print("TEST after dark: back=%s far=%s" % [back.call(), cat.global_position.distance_to(player.global_position) > 35.0])
	get_tree().quit()


## `--test-torch`: a wolf leaves a player with a lit torch alone, the torch
## burns down, and once it is out the wolf attacks.
func _test_torch() -> void:
	await get_tree().create_timer(2.0).timeout
	request("test_set", {"Torch": 1})
	await get_tree().create_timer(0.3).timeout
	while player.held != "Torch":
		player.cycle_held(1)
	# The weakest wolf, and of those the loneliest.
	var wolf = null
	var fewest := 999
	for c in creatures:
		if c.kind == CreatureScript.Kind.WOLF and c.is_alive():
			var pack: int = c.tier * 100
			for other in creatures:
				if other != c and other.kind != CreatureScript.Kind.DEER and other.is_alive() and other.global_position.distance_to(c.global_position) < 40.0:
					pack += 1
			if pack < fewest:
				fewest = pack
				wolf = c
	var beside := func() -> void:
		player.global_position = wolf.global_position + Vector3(1.3, 0.4, 0.0)
		player.velocity = Vector3.ZERO
	var began: float = player.health
	for i in 8:
		beside.call()
		await get_tree().create_timer(0.5).timeout
	print("TEST torch lit beside a wolf: lit=%s health_change=%.0f seconds_left=%s of %d" % [torch_lit(1), player.health - began, player.wear.get("Torch", Items.max_uses("Torch")), Items.max_uses("Torch")])
	# In a storm, in the open, it burns twice as fast.
	var left := func() -> int: return int(_char(1)["wear"].get("Torch", Items.max_uses("Torch")))
	var at_first: int = left.call()
	await get_tree().create_timer(4.0).timeout
	var calm: int = at_first - left.call()
	weather = W_STORM
	at_first = left.call()
	await get_tree().create_timer(4.0).timeout
	var stormy: int = at_first - left.call()
	weather = W_CLEAR
	print("TEST torch in a storm: four seconds burn %d in the calm and %d in a storm, under a roof=%s" % [calm, stormy, _char(1).get("sheltered", false)])
	# Nearly burned down: it goes out, and the wolf comes on.
	request("test_wear", {"Torch": 2})
	var out := func() -> bool: return player.count("Torch") == 0
	await _test_until(out)
	print("TEST torch out: torches=%d held='%s' message='%s'" % [player.count("Torch"), player.held, player.message])
	began = player.health
	for i in 10:
		beside.call()
		await get_tree().create_timer(0.5).timeout
		if player.health < began - 1.0:
			break
	print("TEST wolf in the dark: health_change=%.0f message='%s'" % [player.health - began, player.message])
	get_tree().quit()


## `--test-weapons` is run by a host and a client together. The host strikes
## and the client says what it felt: a sword swings faster than an axe, an
## axe is harder on a raised guard, a spear reaches where a sword does not,
## and a thrown spear lands, lies there, and can be taken back.
func _test_weapons() -> void:
	await _combat_barrier()
	var began: int = Time.get_ticks_msec()
	var until := func(t: float) -> void:
		while Time.get_ticks_msec() - began < t * 1000.0:
			await get_tree().process_frame
	var other: int = remote_players.keys()[0]
	await until.call(1.0)
	request("test_set", {"Copper Sword": 1, "Copper Spear": 1, "Copper Axe": 1} if is_host else {"Wooden Shield": 1, "Star Armor": 1})
	request("test_born")
	var wild: Vector3 = _test_site(towns[0].position, 100.0) + Vector3(0.0, 0.0, 12.0)
	_test_go(wild + Vector3(-1.2 if is_host else 1.2, 0.0, 0.0))
	# Five tries at each, faster than an axe or a spear allows.
	if is_host:
		day = 3
		events.step(self, 0.2)
	var at := 3.0
	for weapon in ["Copper Sword", "Copper Axe"]:
		await until.call(at)
		if is_host:
			request("hold", weapon)
			# Weapon cooldowns use wall time. A scaled scene timer can drift
			# far enough under load for the axe to allow an extra strike.
			# When a late frame crosses two scheduled times, keep the next
			# sword input out of the 150 ms cooldown. Still send five tries.
			var previous_try := 0
			for i in 5:
				await until.call(at + 0.2 + 0.3 * i)
				while weapon == "Copper Sword" and Time.get_ticks_msec() - previous_try < 220:
					await get_tree().process_frame
				previous_try = Time.get_ticks_msec()
				request("hit", other)
		await until.call(at + 3.0)
		if is_host:
			print("TEST flurry with %s: uses=%s of %d stamina=%.0f" % [weapon, player.wear.get(weapon), Items.max_uses(weapon), player.stamina])
		at += 5.0
	await until.call(11.0)
	if is_host:
		events.contribute(self, 1)
		myths.cast(self, myths.beasts[0], player.global_position + Vector3.RIGHT * 10, 2.0, 0.75, 0.0)
	# A stalled host can still be finishing the axe flurry when the
	# defender's clock reaches the guard phase. Finish the cast first.
	await _combat_barrier()
	await until.call(13.0)
	if not is_host:
		await _wait_until(func(): return myths.warnings_seen > 0 and myths.zones.is_empty() and events.progress == 1, 2.0)
		print("TEST myth warning: %s" % (myths.warnings_seen > 0 and myths.zones.is_empty()))
		print("TEST shared event: %s" % (events.kind == events.RUINS and events.progress == 1))
	if is_host:
		print("TEST remote gear: %s" % (remote_players[other].outfit.get("armor") == "Star Armor"))
	if not is_host:
		print("TEST flurries: health=%.0f" % player.health)
		player.look_at_point(remote_players[other].global_position + Vector3(0.0, 1.5, 0.0))
		player._block(true)
	# One blow of each on a raised guard.
	at = 14.0
	for weapon in ["Copper Sword", "Copper Axe"]:
		await until.call(at)
		var health: float = player.health
		var breath: float = player.stamina
		if is_host:
			request("hold", weapon)
		await until.call(at + 0.5)
		await _combat_barrier()
		if is_host:
			print("TEST guard seen before %s: %s" % [weapon, remote_players[other].guard_time > 0.0])
			request("hit", other)
		await get_tree().create_timer(0.8).timeout
		if not is_host:
			print("TEST guard against %s: health_change=%.1f breath_change=%.0f shield_uses=%s message='%s'" % [weapon, player.health - health, player.stamina - breath, player.wear.get("Wooden Shield"), player.message])
		at += 2.0
	await until.call(18.0)
	if not is_host:
		player._block(false)
	else:
		# Five and a half metres off: too far for a sword, not for a spear.
		_test_go(wild + Vector3(-4.3, 0.0, 0.0))
	at = 19.0
	for weapon in ["Copper Sword", "Copper Spear"]:
		await until.call(at)
		var health: float = player.health
		if is_host:
			request("hold", weapon)
		await until.call(at + 0.5)
		await _combat_barrier()
		if is_host:
			print("TEST guard seen after it dropped, before %s: %s" % [weapon, remote_players[other].guard_time > 0.0])
			request("hit", other)
		await get_tree().create_timer(0.8).timeout
		if not is_host:
			print("TEST at five and a half metres with %s: health_change=%.0f" % [weapon, player.health - health])
		at += 2.0
	await until.call(23.0)
	if is_host:
		_test_go(wild + Vector3(-10.0, 0.0, 0.0))
	await until.call(23.6)
	var before: float = player.health
	await until.call(24.2)
	await _combat_barrier()
	if is_host:
		request("throw", CombatScript.aim(player.global_position + Vector3(0.0, 1.55, 0.0), remote_players[other].global_position + Vector3(0.0, 1.0, 0.0), Balance.SPEAR_SPEED))
	# Inspect the throw after impact on both machines, before looting it.
	if is_host:
		await _wait_until(func(): return not bags.is_empty(), 3.0)
	else:
		await _wait_until(func(): return player.health < before - 2.0, 3.0)
	await _combat_barrier()
	if is_host:
		print("TEST thrown: spears=%d bags=%d stamina=%.0f" % [player.count("Copper Spear"), bags.size(), player.stamina])
		if not bags.is_empty():
			var id: int = bags.keys()[0]
			_test_go(bags[id].position + Vector3(-1.5, 0.0, 0.0))
			await get_tree().create_timer(0.6).timeout
			request("loot", id)
	else:
		print("TEST spear thrown at me: health_change=%.0f message='%s' bags=%d" % [player.health - before, player.message, bags.size()])
		# Every blow that was not blocked staggered: five with the sword, three
		# with the axe, the spear's thrust, and the thrown spear.
		print("TEST staggered: times=%d" % player.staggers)
	await until.call(26.5)
	if is_host:
		print("TEST taken back: spears=%d uses=%s bags=%d" % [player.count("Copper Spear"), player.wear.get("Copper Spear"), bags.size()])
		# With no spear in hand there is nothing to throw.
		request("hold", "Copper Sword")
		await get_tree().create_timer(0.3).timeout
		request("throw", Vector3(1.0, 0.0, 0.0))
		await get_tree().create_timer(0.5).timeout
		print("TEST throw a sword: message='%s' swords=%d" % [player.message, player.count("Copper Sword")])
		# Thrown level, away from anyone, a spear comes down some way off.
		request("hold", "Copper Spear")
		await get_tree().create_timer(0.6).timeout
		request("throw", Vector3(-1.0, 0.0, 0.0))
		await get_tree().create_timer(1.5).timeout
		var fell: float = -1.0
		for id in bags:
			fell = Vector2(bags[id].position.x - player.global_position.x, bags[id].position.z - player.global_position.z).length()
		print("TEST thrown level: fell=%.1f m off, spears=%d" % [fell, player.count("Copper Spear")])
	await until.call(30.5)
	await _combat_barrier()
	if not is_host:
		request("ascend", ["path", 2])
		request("ascend", ["hair", 7])
		await _test_until(func(): return hud.paths.data.get("hair") == 7)
		print("TEST remote path: %s" % (hud.paths.data.get("path") == 2))
	else:
		var look = remote_players[other]
		await _test_until(func(): return look.outfit.get("hair") == 7)
		print("TEST remote style: %s" % (look.outfit.get("hair") == 7 and not look.outfit.has("path") and _char(other).ascension.path == 2))
	await _combat_barrier()
	await get_tree().create_timer(1.5 if is_host else 0.2).timeout
	get_tree().quit()


func _test_until(so: Callable) -> void:
	var began: int = Time.get_ticks_msec()
	while not so.call() and Time.get_ticks_msec() - began < 10000:
		await get_tree().create_timer(0.1).timeout


## `--test-realwar`: a war in a world that goes by the real clock. The client
## moves that clock on, declares war, and breaks the host's hall; the host
## says what it saw.
func _test_realwar() -> void:
	while remote_players.is_empty():
		await get_tree().create_timer(0.2).timeout
	await _sync_test("realwar")
	await get_tree().create_timer(1.0).timeout
	request("test_set", {"Wood": 200, "Stone": 150, "Coins": 300, "Stone Axe": 1})
	request("test_born")
	if not is_host:
		request("test_clock", [10.0, 0.0])
	var site: Vector3 = _test_site(towns[0].position, 100.0)
	var second: Vector3 = _test_site(site, 135.0)
	_test_go((site if is_host else second) + Vector3(0.0, 0.0, 7.0))
	await get_tree().create_timer(1.5).timeout
	# Build in order and bring the client back into view of the host's hall
	# before looking it up in the replicated structures.
	if is_host:
		request_place("townhall", site, 0.0)
		await _test_until(func(): return my_civ() != 0)
	await _sync_test("realwar/host hall")
	if not is_host:
		request_place("townhall", second, 0.0)
		await _test_until(func(): return my_civ() != 0)
	request("civ_give", ["Coins", 200])
	if not is_host:
		_test_go(site + Vector3(1.5, 0.0, 7.0))
	await _sync_test("realwar/halls", 1.5)
	var halls := func() -> Array:
		return structures.values().filter(func(n): return n.kind == "townhall" and n.position.distance_to(site) < 1.0)
	await _test_until(func(): return civ_public["civs"].size() == 2 and halls.call().size() == 1)
	var hall = halls.call()[0]
	var theirs: int = 0
	for entry in civ_public["civs"]:
		if entry["id"] != my_civ():
			theirs = entry["id"]
	if is_host:
		await _test_until(func(): return hall.health < hall.max_health())
		print("TEST real evening: hall=%.0f" % hall.health)
		await _test_until(func(): return hall.health == hall.max_health())
		print("TEST real next day: hall=%.0f" % hall.health)
		await _test_until(func(): return player.message.contains("upkeep"))
		request("civ_open")
		await get_tree().create_timer(0.6).timeout
		print("TEST real upkeep: message='%s' treasury=%s due=%s" % [player.message, hud.civ.state.get("coins"), hud.civ.state.get("due")])
		await _test_until(func(): return player.message.contains("surrendered"))
		await get_tree().create_timer(3.0).timeout
		get_tree().quit()
		return
	request("civ_rel", [theirs, "war"])
	await _test_until(func(): return player.message.contains("recently"))
	print("TEST real new town: message='%s'" % player.message)
	# Three real days on, the town is no longer new.
	request("test_clock", [-1.0, 72.0])
	request("civ_rel", [theirs, "war"])
	await _test_until(func(): return relation_text(theirs, my_civ()).begins_with("war begins"))
	print("TEST real declared: real=%s relation='%s' message='%s'" % [real_days, relation_text(theirs, my_civ()), player.message])
	# A day and an hour on, at eleven in the morning: at war, out of hours.
	request("test_clock", [-1.0, 25.0])
	await _test_until(func(): return player.message.contains("has begun"))
	request_remove(hall.id)
	await _test_until(func(): return player.message.begins_with("Buildings"))
	print("TEST real morning: relation='%s' hall=%.0f message='%s'" % [relation_text(theirs, my_civ()), hall.health, player.message])
	request("test_clock", [20.0, 0.0])
	request_remove(hall.id)
	await _test_until(func(): return hall.health < hall.max_health())
	print("TEST real evening: hall=%.0f" % hall.health)
	# The next day what was damaged is made good.
	await get_tree().create_timer(0.5).timeout
	request("test_clock", [-1.0, 24.0])
	await _test_until(func(): return hall.health == hall.max_health())
	print("TEST real next day: hall=%.0f" % hall.health)
	# A week of real days brings the upkeep.
	await get_tree().create_timer(0.5).timeout
	request("test_clock", [-1.0, 120.0])
	await _test_until(func(): return player.message.contains("upkeep"))
	await get_tree().create_timer(1.5).timeout
	request("civ_rel", [theirs, "surrender"])
	request("civ_rel", [theirs, "war"])
	await _test_until(func(): return player.message.contains("truce"))
	print("TEST real truce: message='%s'" % player.message)
	await get_tree().create_timer(0.3).timeout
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
		request("shoot", CombatScript.aim(player.global_position + Vector3(0.0, 1.55, 0.0), deer.global_position + Vector3(0.0, 0.7, 0.0), Balance.ARROW_SPEED))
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
		_test_capture(shot_path.replace(".png", "-body.png"))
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
	print("TEST tanned: structures=%d leather=%d hides=%d skinning_xp=%s" % [structures.size(), player.count("Leather"), player.count("Hide"), player.skills.get("Skinning", 0)])
	# With no limit on what is carried, a pack is no longer made.
	print("TEST pack: can be made=%s" % (pack >= 0))
	if shot_path != "":
		player.global_position = Vector3(here.x + 2.6, terrain.height_at(here.x + 2.6, here.z + 3.0) + 0.3, here.z + 3.0)
		player.look_at_point(Vector3(here.x + 2.0, terrain.height_at(here.x + 2.0, here.z) + 1.0, here.z))
		await get_tree().create_timer(0.5).timeout
		_test_capture(shot_path)
	# The wheel scrolls the open menu instead of closing it.
	player.hud.toggle_menu()
	await get_tree().create_timer(0.3).timeout
	# OptionButton popups contain their own hidden scroll areas. The wheel
	# handler only considers visible lists, in scene order.
	var lists: Array = player.hud.menu.find_children("*", "ScrollContainer", true, false).filter(
		func(list): return list.is_visible_in_tree())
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
	print("TEST knife: blows=%d hides=%d, %d more than without, wear=%s" % [blows, player.count("Hide"), player.count("Hide") - deer.drops()["Hide"], player.wear])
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
		_test_capture(shot_path)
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
			_test_capture(shot_path.replace(".png", "-%s.png" % item.to_lower().replace(" ", "-")))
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
			_test_capture(shot_path.replace(".png", "-first-%s.png" % item.to_lower().replace(" ", "-")))
		request("test_time", 23.5)
		await get_tree().create_timer(2.0).timeout
		_test_capture(shot_path.replace(".png", "-night-first.png"))
		player.third = true
		await get_tree().create_timer(0.8).timeout
		_test_capture(shot_path.replace(".png", "-night.png"))
	get_tree().quit()


func _check_traveller_motion(figure, hz: int) -> bool:
	var dt := 1.0 / hz
	figure.hold("")
	figure.rotation.y = PI - 0.1
	figure.walk(0.0, dt)
	for frame in range(roundi(hz * 0.5)):
		figure.rotation.y = wrapf(figure.rotation.y + 3.0 * dt, -PI, PI)
		figure.walk(4.0, dt)
	var turning: bool = figure.glance.x < -0.10 and figure.head.rotation.y > 0.1 and figure.trail.x < -0.02 and figure.cloak.rotation.z < -0.08
	figure.motion = "swim"
	var pull := 0.0
	var reverse := 0.0
	for frame in 3 * hz:
		figure.walk(2.0, dt)
		var difference: float = figure.elbows[0].rotation.x - figure.elbows[1].rotation.x
		pull = maxf(pull, difference)
		reverse = minf(reverse, difference)
	var swimming: bool = pull > 0.55 and reverse < -0.55 and figure.cloak.rotation.x < -0.5
	figure.guard()
	figure.walk(0.0, 0.15)
	var defended: bool = absf(figure.arms[0].rotation.x - 1.4) < 0.25
	figure.motion = "climb"
	var reaching := false
	for frame in 3 * hz:
		figure.walk(0.0, dt)
		if figure.arms[0].rotation.x > 2.7 and figure.elbows[0].rotation.x < 0.32 and figure.elbows[1].rotation.x > 0.8:
			reaching = true
	var climbing: bool = reaching and figure.glance.y > 0.1 and figure.head.rotation.x > 0.15
	figure.motion = ""
	for frame in 2 * hz:
		figure.walk(0.0, dt)
	var reset: bool = figure.trail.length() < 0.001 and absf(figure.head.rotation.y) < 0.001 and absf(figure.cloak.rotation.x) < 0.001
	figure.swing()
	figure.gather_pose = "pluck"
	for frame in range(roundi(hz * 0.25)):
		figure.walk(0.0, dt)
	var gather: bool = figure.head.rotation.x < -0.1 and figure.arms[0].rotation.x < -0.1
	for frame in hz:
		figure.walk(0.0, dt)
	print("TEST motion %d turn=%s swim=%s guard=%s climb=%s rest=%s gather=%s" % [hz, turning, swimming, defended, climbing, reset, gather])
	return turning and swimming and defended and climbing and reset and gather


## `--test-hold`: turn the wheel through what is carried, and see that a
## blow is struck with whatever is held.
func _test_hold(shot_path: String) -> void:
	# A slow frame during a swing used to send the arm past its target.
	var figure := RemotePlayerScript.new()
	figure.setup(2011, "Test", true)
	figure.hold("Stone Axe")
	figure.swing()
	figure.walk(5.0, 0.25)
	var bounded: bool = figure.arms[1].rotation.x > 0.0 and figure.arms[1].rotation.x <= 1.901
	var attached: bool = figure.tool != null and figure.tool.get_parent() == figure.hand
	for frame in 60:
		figure.walk(0.0, 1.0 / 60.0)
	var settled: bool = absf(figure.legs[0].rotation.x) < 0.001 and absf(figure.arms[1].rotation.x - figure.carry) < 0.001
	figure.blink_in = 0.125
	figure.walk(0.0, 0.01)
	var shut: bool = not figure.eyes[0].visible and not figure.eyes[1].visible
	figure.walk(0.0, 0.14)
	var opened: bool = figure.eyes[0].visible and figure.eyes[1].visible
	var rest: float = figure.cloak.rotation.x
	figure.walk(6.0, 0.15)
	var lifted: bool = figure.cloak.rotation.x < rest - 0.1
	var flowers: ArrayMesh = terrain._blossom_mesh()
	print("TEST traveller: blink=%s cloak=%s petals=%s" % [shut and opened, lifted, flowers.surface_get_array_index_len(0) == 99])
	figure.speak_for("Welcome to the market")
	for frame in 30:
		figure.walk(0.0, 1.0 / 60.0)
	var speaking: bool = figure.jaw > 0.2 and figure.elbows[0].rotation.x > 0.6
	figure.guard()
	figure.walk(0.0, 0.15)
	var alert: bool = figure.focus > 0.8 and figure.eyes[0].scale.y < 0.03
	for frame in 150:
		figure.walk(0.0, 1.0 / 60.0)
	var relaxed: bool = figure.focus < 0.001 and figure.jaw < 0.001 and figure.elbows[0].rotation.x < 0.15
	var distant: ArrayMesh = TerrainScript._tuft_mesh(true)
	print("TEST expressions: speak=%s guard=%s rest=%s far_triangles=%d" % [speaking, alert, relaxed, distant.surface_get_array_index_len(0) / 3])
	figure.hold("Bow")
	var grip: MeshInstance3D = figure.tool.get_node("Grip")
	var centre: Vector3 = figure.tool.transform * (grip.transform * grip.get_aabb().get_center())
	print("TEST bow seated=%s" % [centre.length() < 0.002])
	for hz in [30, 60, 120]:
		if not _check_traveller_motion(figure, hz):
			push_error("Unexpected traveller pose at %d FPS" % hz)
	figure.free()
	var near_count := TerrainScript._grass_count(1000, 20.0)
	var mid_count := TerrainScript._grass_count(1000, 65.0)
	var far_count := TerrainScript._grass_count(1000, 90.0)
	print("TEST grass detail: full=%s graded=%s distant=%s" % [near_count == 1000, near_count > mid_count and mid_count > far_count, far_count in [220, 221]])
	var grass: ArrayMesh = TerrainScript._tuft_mesh()
	var meadow := MultiMesh.new()
	meadow.transform_format = MultiMesh.TRANSFORM_3D
	meadow.mesh = terrain.tuft
	meadow.instance_count = 1
	var stable_detail := true
	for step in [[20, terrain.tuft], [40, terrain.mid_tuft], [36, terrain.mid_tuft], [63, terrain.far_tuft], [57, terrain.far_tuft], [55, terrain.mid_tuft], [32, terrain.tuft]]:
		terrain._grass_detail(meadow, step[0])
		stable_detail = stable_detail and meadow.mesh == step[1]
	print("TEST meadow transitions: stable=%s middle_triangles=%d" % [stable_detail, terrain.mid_tuft.surface_get_array_index_len(0) / 3])
	print("TEST walking: bounded=%s attached=%s settled=%s tuft=%d/%d" % [bounded, attached, settled, grass.surface_get_array_len(0), grass.surface_get_array_index_len(0)])
	await get_tree().create_timer(2.0).timeout
	player.cycle_held(1)
	print("TEST empty hands: held='%s' message='%s'" % [player.held, player.message])
	request("test_set", {"Spear": 1, "Stone Axe": 1, "Copper Axe": 1, "Stone Pickaxe": 1, "Bow": 1, "Arrow": 3})
	await get_tree().create_timer(0.4).timeout
	var training = player.practice
	var origin: Vector3 = player.global_position
	_test_go(towns[0].position + Vector3(0, 0, 3))
	player.rotation.y = 0
	await get_tree().create_timer(0.5).timeout
	training.toggle(player)
	var trained := false
	if training.target != null:
		player.look_at_point(training.target.global_position + Vector3.UP * 1.33)
		await get_tree().create_timer(0.15).timeout
		var stock: Dictionary = player.inventory.duplicate()
		player._primary()
		var first_hit: float = training.total
		trained = training.count == 1 and first_hit > 0 and player.inventory == stock
		for i in 2:
			await _test_until(func(): return player.swing_timer <= 0.0)
			player._primary()
		trained = trained and training.count == 3 and training.best > first_hit and player.inventory == stock
		if shot_path != "":
			await get_tree().create_timer(0.25).timeout
			_test_capture(shot_path.replace(".png", "-training.png"))
		training.clear()
		player.driven = {"move": Vector2.RIGHT}
		await get_tree().physics_frame
		await get_tree().physics_frame
		var start_roll: Vector3 = player.global_position
		_char(1).next_swing = 0
		request("dodge")
		player.driven = {}
		await get_tree().create_timer(0.2).timeout
		print("TEST roll: %s" % (player.global_position.x - start_roll.x > 0.5))
		await get_tree().create_timer(0.4).timeout
	player.global_position = origin
	player.velocity = Vector3.ZERO
	print("TEST training: %s" % trained)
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
		_test_capture(shot_path)
	request("test_set", {"Spear": 1, "Bow": 0})
	await get_tree().create_timer(0.4).timeout
	print("TEST bow gone: held='%s' shows '%s'" % [player.held, player.hand_item])
	get_tree().quit()


## `--test-speed` is for a client of a server that is not taking test
## requests: it walks a little, then claims to be far away, and reports
## whether the server put it back. It does not count as a test on the
## server, so it is checked like any player.
func _test_speed() -> void:
	# Same cell, different winners. Exclude a closer underground player,
	# include a neighbour, preserve tie order and invalidate on the next step.
	near_cells.clear()
	wildlife_candidates.clear()
	near_cells[Vector2i(-1, 0)] = [[-2, Vector3(-1, 0, 2), 2.0, false]]
	near_cells[Vector2i.ZERO] = [[-3, Vector3(1, 0, 2), 0.0, true], [-4, Vector3(3, 0, 2), 3.0, false]]
	var first := nearest_player(Vector3(1, 0, 2))
	var second := nearest_player(Vector3(4, 0, 2))
	var search_ok: bool = first.id == -2 and second.id == -4 and second.speed == 3.0
	_sort_players()
	search_ok = search_ok and nearest_player(Vector3(1, 0, 2)).id >= 0
	print("TEST wildlife search: exact=%s" % search_ok)
	# Compare every distant island vertex with the original nine samples.
	var points: PackedVector3Array = terrain.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var exact := points.size() == 129 * 129
	for p in points:
		var low := INF
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				low = minf(low, terrain.height_at(p.x + dx * 10.0, p.z + dz * 10.0))
		if absf(p.y - (low - terrain.FAR_SINK)) > 0.0001:
			exact = false
			break
	print("TEST terrain: exact=%s" % exact)
	# Verify both windings and coordinates on the tile under the player.
	terrain.stand_on(player.global_position)
	var tile: Array = terrain.ground[terrain.piece_at(player.global_position.x, player.global_position.z)]
	var faces: PackedVector3Array = tile[1].shape.get_faces()
	var arrays: Array = tile[0].mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# Godot's previous trimesh conversion rounds vertex positions.
	var old: PackedVector3Array = tile[0].mesh.create_trimesh_shape().get_faces()
	var matches := faces.size() == indices.size() and old.size() == faces.size() and not faces.is_empty()
	if matches:
		for i in faces.size():
			if faces[i] != verts[indices[i]] or faces[i].distance_to(old[i]) > 0.0001:
				matches = false
				break
	print("TEST ground collision: identical=%s" % matches)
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
	var sky_ready := sky_mat.sky_cover != null and sky_mat.sky_cover.get_width() == 2048
	var cleaned := not get_parent().has_node("MaterialWarmup")
	if DisplayServer.get_name() != "headless":
		cleaned = cleaned and not get_parent().horizon.is_started() and get_parent().generator == null
		cleaned = cleaned and far_surfaces.size() == Realms.COUNT + 1
	print("TEST startup assets: sky=%s audio=%s prepass_released=%s" % [sky_ready, Sounds.cache.has("step"), cleaned])
	show_guide = true
	var guide = hud.get_children().filter(func(n): return n.has_method("_keys"))[0]
	await get_tree().create_timer(0.3).timeout
	print("TEST guide: '%s'" % guide.label.text.replace("\n", " / "))
	if shot_path != "":
		_test_capture(shot_path.replace(".png", "-guide.png"))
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
	var profiles: OptionButton = hud.settings.preset
	var switches: PopupMenu = hud.settings.effects.get_popup()
	var levels_ok := profiles.item_count == 5
	for level in 5:
		profiles.item_selected.emit(level)
		levels_ok = levels_ok and Settings.quality == level and Settings.effect("mist") == (level >= 2)
		levels_ok = levels_ok and Settings.effect("ao") == (level >= 1)
	profiles.item_selected.emit(1)
	await get_tree().process_frame
	await get_tree().process_frame
	var medium := env.ssao_enabled and not env.ssil_enabled and is_equal_approx(get_viewport().scaling_3d_scale, minf(0.9, original_scale))
	switches.index_pressed.emit(Settings.EFFECTS.keys().find("indirect"))
	await get_tree().process_frame
	await get_tree().process_frame
	var custom := env.ssil_enabled and not env.volumetric_fog_enabled and Settings.overrides.size() == 1
	profiles.item_selected.emit(2)
	await get_tree().process_frame
	await get_tree().process_frame
	print("TEST graphics: presets=%s medium=%s custom=%s reset=%s" % [levels_ok, medium, custom, Settings.overrides.is_empty() and env.volumetric_fog_enabled])
	var picker: OptionButton = hud.settings.frame_limit
	var paced := Engine.max_fps == Settings.frame_cap(original_fps, 120, false)
	if original_fps == 0 or original_fps > 60:
		var stamp := pressure_window_ms + 1000
		for n in 3:
			_track_pressure(stamp + n, 15000)
		paced = paced and recovery_until_ms == 0
		_track_pressure(stamp + 3, 15000)
		paced = paced and Engine.max_fps == Settings.frame_cap(original_fps, 90, false)
		_track_pressure(stamp + 6004, 2000)
		paced = paced and Engine.max_fps == Settings.frame_cap(original_fps, 120, false)
		_track_pressure(pressure_window_ms + 1, 120000)
		paced = paced and Engine.max_fps == 60
		_track_pressure(pressure_window_ms + 2002, 5000)
		paced = paced and Engine.max_fps == Settings.frame_cap(original_fps, 90, false)
		var heavy := pressure_window_ms + 1000
		for n in 4:
			_track_pressure(heavy + n * 50, 32000)
		paced = paced and Engine.max_fps == 60
		_apply_frame_limit()
		stamp = pressure_window_ms
		for n in 100:
			_track_pressure(stamp + n * 10, 3000)
		for n in 100:
			_track_pressure(stamp + 1000 + n * 10, 7000)
		paced = paced and recovery_until_ms == 0
		_track_pressure(stamp + 2000, 2000)
		paced = paced and Engine.max_fps == Settings.frame_cap(original_fps, 90, false)
		_track_pressure(stamp + 5001, 2000)
		paced = paced and Engine.max_fps == Settings.frame_cap(original_fps, 120, false)
	picker.select(Settings.FPS_LIMITS.find(90))
	picker.item_selected.emit(picker.selected)
	await get_tree().create_timer(0.1).timeout
	paced = paced and Engine.max_fps == Settings.frame_cap(original_fps, 90, false)
	hud.settings.gpu_box.button_pressed = true
	await get_tree().create_timer(0.2).timeout
	var grass_sample := MultiMesh.new()
	grass_sample.transform_format = MultiMesh.TRANSFORM_3D
	grass_sample.mesh = terrain.tuft
	grass_sample.instance_count = 1000
	terrain._grass_detail(grass_sample, 10.0)
	var grass_ok := grass_sample.visible_instance_count == 1000
	terrain._grass_detail(grass_sample, 70.0)
	grass_ok = grass_ok and grass_sample.visible_instance_count < TerrainScript._grass_count(1000, 70.0)
	var lighter := Engine.max_fps > 0 and Engine.max_fps <= 60 and not env.ssil_enabled and not env.volumetric_fog_enabled
	lighter = lighter and not env.ssao_enabled and is_zero_approx(sun.light_angular_distance)
	lighter = lighter and get_viewport().msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(get_viewport().scaling_3d_scale, minf(original_scale, 0.8))
	paced = paced and picker.disabled and Settings.fps_limit == 90
	hud.settings.gpu_box.button_pressed = false
	await get_tree().create_timer(0.2).timeout
	terrain._grass_detail(grass_sample, 70.0)
	grass_ok = grass_ok and grass_sample.visible_instance_count == TerrainScript._grass_count(1000, 70.0)
	print("TEST grass settings: restored=%s" % grass_ok)
	paced = paced and not picker.disabled and Engine.max_fps == Settings.frame_cap(original_fps, 90, false)
	picker.select(Settings.FPS_LIMITS.find(0))
	picker.item_selected.emit(picker.selected)
	await get_tree().create_timer(0.1).timeout
	paced = paced and Settings.frame_cap(45, 120, false) == 45 and Settings.frame_cap(30, 0, true) == 30
	print("TEST frame pacing: %s" % paced)
	var restored := Engine.max_fps == original_fps and env.ssil_enabled and env.volumetric_fog_enabled
	restored = restored and env.ssao_enabled and is_equal_approx(sun.light_angular_distance, 0.62)
	restored = restored and get_viewport().msaa_3d == original_msaa and is_equal_approx(get_viewport().scaling_3d_scale, original_scale)
	print("TEST render settings: lighter=%s restored=%s" % [lighter, restored])
	hud.settings.sliders["fov"].value = 90.0
	hud.settings.sliders["sensitivity"].value = 1.5
	await get_tree().create_timer(0.5).timeout
	print("TEST sliders: fov=%.0f sensitivity=%.2f camera_fov=%.0f frozen=%s" % [Settings.fov, Settings.sensitivity, player.camera.fov, Settings.frozen])
	if shot_path != "":
		_test_capture(shot_path)
	hud.settings.close()
	await get_tree().create_timer(0.2).timeout
	print("TEST closed: menu_open=%s settings_visible=%s" % [hud.menu_open, hud.settings.visible])
	# The menu Esc opens, and the list of keys behind its Controls button.
	# (A test takes no key presses, so the panels are opened directly.)
	hud.open_panel(hud.pause_panel)
	await get_tree().create_timer(0.3).timeout
	var paused: bool = hud.pause_panel.visible
	if shot_path != "":
		_test_capture(shot_path.replace(".png", "-pause.png"))
	hud.open_panel(hud.help_panel)
	await get_tree().create_timer(0.3).timeout
	var listed: bool = hud.help_panel.visible and not hud.pause_panel.visible
	if shot_path != "":
		_test_capture(shot_path.replace(".png", "-controls.png"))
	hud.toggle_menu()
	await get_tree().create_timer(0.3).timeout
	print("TEST esc menu: menu=%s controls=%s then open=%s" % [paused, listed, hud.menu_open])
	get_tree().quit()


## `--test-death` stores things in a chest, wears and mends a tool, dies,
## and goes back for the bag.
func _test_death(shot_path: String = "") -> void:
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

	# Two of one tool, each as worn as it is: the one in use is the most
	# worn, and the least worn is what is put away.
	var kept_inventory: Dictionary = _char(1)["inventory"].duplicate()
	var was_at: Vector3 = player.global_position
	var by_chest: Vector3 = structures[chest].position + Vector3(1.5, 0.0, 0.0)
	player.global_position = Vector3(by_chest.x, terrain.height_at(by_chest.x, by_chest.z) + 0.6, by_chest.z)
	await get_tree().create_timer(0.3).timeout
	var worn_of := func(wear: Dictionary) -> Array: return Wear.worn(wear, "Stone Axe")
	request("test_set", {"Stone Axe": 2})
	request("test_wear", {"Stone Axe": 30})
	request("chest_put", [chest, "Stone Axe", 2])
	request("chest_take", [chest, "Stone Axe", 1])
	request("test_wear", {"Stone Axe": 50})
	request("chest_take", [chest, "Stone Axe", 1])
	await get_tree().create_timer(0.3).timeout
	var both: Array = worn_of.call(_char(1)["wear"])
	var shows = player.wear.get("Stone Axe", "full")
	request("chest_put", [chest, "Stone Axe", 1])
	await get_tree().create_timer(0.3).timeout
	print("TEST two worn: carried %s shows %s; one put away: kept %s chest %s" % [both, shows, worn_of.call(_char(1)["wear"]), worn_of.call(structures[chest].wear)])
	request("chest_take", [chest, "Stone Axe", 1])
	request("test_set", kept_inventory)
	_char(1)["wear"].erase("Stone Axe")
	player.global_position = was_at
	await get_tree().create_timer(0.3).timeout

	var fell_at: Vector3 = player.global_position
	struck[1] = [fell_at + Vector3(4.0, 0.0, 0.0), Time.get_ticks_msec()]
	request("enqueue",[_recipe("Bandage"),2,false])
	var waiting: bool = batches.has(1)
	request("test_die")
	print("TEST death clears queue: %s" % (waiting and batches.is_empty() and not hud.queue_line.visible))
	await get_tree().create_timer(0.3).timeout
	if shot_path != "":
		# Back to look at the body from a few steps off.
		var home: Vector3 = player.global_position
		player.global_position = fell_at + Vector3(2.6, 0.3, 2.2)
		player.look_at_point(fell_at + Vector3(0.0, 0.4, 0.0))
		await get_tree().create_timer(0.9).timeout
		_test_capture(shot_path.replace(".png", "-fallen.png"))
		player.global_position = home
	await get_tree().create_timer(0.6).timeout
	var bodies: Array = get_children().filter(func(n): return n is Node3D and n.get_script() == RemotePlayerScript and n.own)
	print("TEST fell from a blow: facing it, yaw %.2f" % (bodies[-1].rotation.y if bodies.size() > 0 else 9.0))
	print("TEST fell: seen=%d bodies=%d lying=%s on the ground=%s" % [fallen, bodies.size(), bodies.size() > 0 and absf(bodies[-1].rotation.x - (PI * 0.5 - _lie_on(bodies[-1].global_position, bodies[-1].rotation.y).x)) < 0.05, bodies.size() > 0 and absf(bodies[-1].position.y - terrain.height_at(fell_at.x, fell_at.z)) < 0.5])
	print("TEST died: kept=%s bags=%d back_at_start=%s message='%s'" % [player.inventory, bags.size(), player.global_position.distance_to(fell_at) > 5.0 or fell_at.distance_to(_spawn_for(multiplayer.get_unique_id())) < 5.0, player.message])
	var bag = bags.values()[0]
	player.global_position = bag.position + Vector3(1.0, 0.6, 0.0)
	await get_tree().create_timer(0.4).timeout
	request("loot", bag.id)
	await get_tree().create_timer(0.4).timeout
	print("TEST looted: inventory=%s bags=%d" % [player.inventory, bags.size()])
	request("test_die")
	await get_tree().create_timer(0.6).timeout
	# A heavy load slows nobody: a sprint with 200 stone goes at a sprint's
	# pace, and the server's check of each step lets it.
	request("test_set", {"Stone": 200})
	await get_tree().create_timer(0.4).timeout
	var heavy_from: Vector3 = player.global_position
	var was_strict: bool = strict_moves
	strict_moves = true
	moves.erase(1)
	var heavy_refused := 0
	player.driven = {"move": Vector2(0.0, -1.0), "sprint": true}
	for tick in 15:
		await get_tree().create_timer(0.1).timeout
		if not _judge_move(1, player.global_position):
			heavy_refused += 1
	player.driven = {}
	strict_moves = was_strict
	var heavy_went: float = Vector2(player.global_position.x - heavy_from.x, player.global_position.z - heavy_from.z).length()
	print("TEST heavy: weight=%.0f went %.1f m in 1.5 s, faster than a walk=%s, steps refused %d" % [player.carried_weight, heavy_went, heavy_went > PlayerScript.WALK_SPEED * 1.5, heavy_refused])
	request("test_set", {"Wood": 4})
	player.global_position = here + Vector3(-2.0, 1.0, -3.0)
	player.look_at_point(Vector3(here.x + 1.5, here.y + 0.3, here.z))
	await get_tree().create_timer(0.5).timeout
	request("chest_open", chest)
	await get_tree().create_timer(0.4).timeout


## `--test-skills` checks that better trees and ore are locked behind skill
## and tools, then smelts a bar and makes a copper axe.
func _test_skills(shot_path: String) -> void:
	var counts := {}
	for node in field.everything():
		var key: String = "%s%d" % [["tree", "rock", "bush"][node["kind"]], node["tier"]]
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
	print("TEST unlocked: hardwood=%d copper_ore=%d prompt='%s'" % [player.count("Hardwood"), player.count("Copper Ore"), nodes[tree["id"]].prompt_text().replace("\n", " / ") if nodes.has(tree["id"]) else "out of view"])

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
	player.global_position = here + Vector3.UP
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.4).timeout
	request("test_set", {"Flint": 3, "Copper Bar": 2, "Hardwood": 1, "Salt": 3, "Redwood": 2, "Iron Bar": 2})
	request("test_xp", {"Crafting": Skills.xp_for(40)})
	request("craft", _recipe("Flintwake Sword"))
	request("craft", _recipe("Tidecall Spear"))
	var paid: bool = player.count("Flint") == 0 and player.count("Salt") == 0
	print("TEST forge: flint=%d tide=%d paid=%s" % [player.count("Flintwake Sword"), player.count("Tidecall Spear"), paid])
	player.global_position = here + Vector3(0.0, 1.0, -3.5)
	player.look_at_point(here + Vector3(1.0, 0.8, 1.2))
	await get_tree().create_timer(0.4).timeout
	await _test_ascension(shot_path)


func _test_ascension(shot_path: String) -> void:
	request("test_set", {"Copper Armor": 1, "Star Armor": 1, "Copper Sword": 1})
	var c: Dictionary = _char(1)
	c.skills = {}
	request("ascend", ["path", 0])
	request("ascend", ["branch", 1])
	request("ascend", ["title", 0])
	request("ascend", ["path", 6])
	var a: Dictionary = c.ascension
	var locked: bool = a == {"path": 0}
	c.skills = {"Combat": 4500, "Hunting": 900, "Taming": 900, "Crafting": 900}
	var effects := true
	for i in 6:
		request("ascend", ["path", i])
		request("ascend", ["branch", 0])
		request("ascend", ["branch", 3])
		c.health = 60.0
		request("ascend", ["cast", 0])
		request("ascend", ["path", -1])
		effects = effects and a.path == i and a.until == age + 18.0
		match i:
			0: effects = effects and is_equal_approx(Ascension.incoming(c, age, false, true), 0.612)
			1: effects = effects and Ascension.strike(c, age, "Copper Sword").x > 1.32
			2: effects = effects and Ascension.strike(c, age, "Bow").x > 1.39
			3: effects = effects and Ascension.strike(c, age, "Arcane Staff").x > 1.39
			4: effects = effects and c.health == 82 and Ascension.xp_factor(c, "Foraging") > 1.1
			5: effects = effects and Ascension.strike(c, age, "", true).x == 1.25 and Ascension.xp_factor(c, "Building") == 1.0
		if i == 2:
			effects = effects and snares.has(1)
			snares[1].expires = age
			Ascension.step_snares(self)
			effects = effects and snares.is_empty()
		a.until = age
		request("ascend", ["cast", 0])
		effects = effects and not Ascension.active(c, age)
		a.ready = age
	request("ascend", ["path", 0])
	request("ascend", ["title", 0])
	request("ascend", ["hair", 7])
	request("ascend", ["pigment", 4])
	c.equipment = {"armor": "Star Armor"}
	request("ascend", ["skin", "Copper Armor"])
	player.hold("Copper Sword")
	request("ascend", ["save", 0])
	c.equipment = {}
	player.hold("")
	c.inventory.erase("Copper Sword")
	request("ascend", ["wear", 0])
	var atomic: bool = c.equipment.is_empty()
	c.inventory["Copper Sword"] = 1
	request("ascend", ["wear", 0])
	var gear: bool = atomic and player.held == "Copper Sword" and Gear.worn(c, "armor") == "Star Armor" and outfits[1].get("skin") == "Copper Armor"
	var saved: bool = bytes_to_var(var_to_bytes(a)) == a and outfits[1].get("honor") == Ascension.TITLES[0]
	print("TEST ascension: locked=%s effects=%s gear=%s saved=%s" % [locked, effects, gear, saved])
	hud.paths.open()
	await get_tree().create_timer(0.4).timeout
	if shot_path != "":
		_test_capture(shot_path.replace(".png", "-paths.png"))
	hud.close_menu()


## The record (see field.gd) of the nearest tree, rock, or bush of a tier.
func _nearest_resource(kind: int, tier: int) -> Dictionary:
	return field.nearest(player.global_position, kind, tier)


## Dry, fairly low ground just outside the first town, for tests that build.
## The step of this length, out of eight ways to go, that ends on the highest
## ground.
func _test_inland(from: Vector3, length: float) -> Vector3:
	var best := Vector3(length, 0.0, 0.0)
	var best_height: float = -INF
	for n in 8:
		var step := Vector3(cos(n * TAU / 8.0), 0.0, sin(n * TAU / 8.0)) * length
		var height: float = terrain.height_at(from.x + step.x, from.z + step.z)
		if height > best_height:
			best_height = height
			best = step
	return best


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


func _test_swing(node: Dictionary, times: int) -> void:
	player.global_position = node["pos"] + Vector3(1.6, 0.6, 0.0)
	await get_tree().create_timer(0.4).timeout
	for i in times:
		request_harvest(node["id"])
		await get_tree().create_timer(0.25).timeout


## `--test-pack`: the number keys and the screen of what is carried.
func _test_pack(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	player.use_quick(0)
	print("TEST empty key: held='%s' message='%s'" % [player.held, player.message])
	var kit := {"Wood": 40, "Stone": 12, "Copper Ore": 6, "Iron Bar": 3, "Fiber": 9, "Hide": 4, "Leather": 2, "Coins": 150, "Berries": 8, "Stew": 2, "Cooked Meat": 3, "Raw Meat": 2, "Raw Trout": 1, "Cooked Pike": 1, "Bandage": 2, "Salve": 1, "Full Waterskin": 1, "Copper Sword": 1, "Spear": 1, "Stone Axe": 1, "Iron Pickaxe": 1, "Bow": 1, "Arrow": 20, "Torch": 1, "Iron Armor": 1, "Fur Coat": 1, "Wooden Shield": 1, "Leather Pack": 1, "Knife": 1, "Fishing Rod": 1, "Great Tusk": 1}
	request("test_set", kit)
	await get_tree().create_timer(0.4).timeout
	# Check the cell lookup against the original nine-cell wake rule.
	_wake_creatures()
	var home := _cell(player.global_position, CREATURE_VIEW)
	var exact := true
	for animal in creatures:
		var offset := (_cell(animal.global_position, CREATURE_VIEW) - home).abs()
		if animal.awake != (offset.x <= 1 and offset.y <= 1):
			exact = false
	print("TEST wake: exact=%s" % exact)
	# Report timings for comparison, without enforcing a machine-specific limit.
	var started := Time.get_ticks_usec()
	for i in 80:
		_wake_creatures()
	var herd_us := (Time.get_ticks_usec() - started) / 80
	hud.toggle_menu()
	started = Time.get_ticks_usec()
	for i in 40:
		hud.refresh_menu()
	var menu_us := (Time.get_ticks_usec() - started) / 40
	var find_recipe := func(query: String) -> Array:
		hud.craft_search.text = query
		hud.craft_search.text_changed.emit(query)
		var matches := []
		for i in hud.craft_buttons.size():
			if hud.craft_buttons[i].visible:
				matches.append(Items.RECIPES[i]["item"])
		return matches
	var results: Array = find_recipe.call("  FLINT   sword  ")
	var found: bool = results == ["Flintwake Sword"]
	var card: Button = hud.craft_buttons[_recipe("Flintwake Sword")]
	var counts: bool = card.tooltip_text.contains("0/3 Flint") and card.disabled
	if shot_path != "":
		await get_tree().create_timer(0.35).timeout
		_test_capture(shot_path.replace(".png", "-find.png"))
	hud.craft_ready.button_pressed = true
	var filtered: bool = hud.craft_none.visible and not card.visible
	hud.craft_ready.button_pressed = false
	var station: bool = find_recipe.call("campfire jam") == ["Bramble Jam"]
	var restored: bool = find_recipe.call("").size() == Items.RECIPES.size()
	player.wear["Stone Axe"] = 1
	hud.refresh_menu()
	hud.craft_ready.button_pressed = true
	# Both Axe and Pickaxe match. Repairing only the axe must leave the pick.
	var axes: Array = find_recipe.call("stone axe")
	var axe_card: Button = hud.craft_buttons[_recipe("Stone Axe")]
	var repair: bool = axes == ["Stone Axe", "Stone Pickaxe"] and axe_card.tooltip_text.contains("Repair: 40/2 Wood")
	player.wear.erase("Stone Axe")
	hud.refresh_menu()
	var owned: bool = not axe_card.visible and hud.craft_buttons[_recipe("Stone Pickaxe")].visible
	hud.craft_ready.button_pressed = false
	print("TEST repair filter: worn=%s owned=%s" % [repair, owned])
	print("TEST find: recipe=%s cost=%s ready=%s station=%s reset=%s" % [found, counts, filtered, station, restored])
	hud.toggle_menu()
	print("TEST timing: herd_us=%d menu_us=%d creatures=%d" % [herd_us, menu_us, creatures.size()])
	print("TEST keys filled: %s" % [Settings.quick])
	# A key holds what is on it, and pressed again puts it away.
	player.use_quick(2)
	await get_tree().create_timer(0.3).timeout
	var first: String = player.held
	var shown: String = player.hand_item
	player.use_quick(2)
	await get_tree().create_timer(0.3).timeout
	print("TEST key 3: held='%s' shows '%s', pressed again held='%s' shows '%s'" % [first, shown, player.held, player.hand_item])
	# Food goes on a key from the screen; wood cannot.
	hud.toggle_pack()
	hud.pack_search.text = "  sWoRd "
	hud.pack_search.text_changed.emit(hud.pack_search.text)
	var sword_only: bool = hud.pack_slots[0].item == "Copper Sword" and not hud.pack_slots[1].visible
	hud.pack_search.text = "unobtainium"
	hud.pack_search.text_changed.emit(hud.pack_search.text)
	var empty: bool = hud.pack_none.visible and not hud.pack_slots[0].visible
	hud.pack_search.text = ""
	hud.pack_search.text_changed.emit("")
	print("TEST pack search: sword=%s empty=%s restored=%s" % [sword_only, empty, hud.pack_slots[1].visible])
	hud.pack_pick("Berries")
	var ordered := true
	for mode in [1, 2, 3, 0]:
		hud.pack_sort.select(mode)
		hud.pack_sort.item_selected.emit(mode)
		var last := INF
		var previous := ""
		for slot in hud.pack_slots:
			if not slot.visible:
				continue
			var value: float = player.count(slot.item)
			if mode == 1:
				value *= Items.weight_of(slot.item)
			if (mode in [1, 2] and value > last) or (mode == 3 and slot.item < previous):
				ordered = false
			previous = slot.item
			last = value
		ordered = ordered and hud.pack_item == "Berries"
	hud.pack_key(6)
	hud.pack_search.text = "sword  COP"
	hud.pack_search.text_changed.emit(hud.pack_search.text)
	print("TEST sort: order=%s terms=%s" % [ordered, hud.pack_slots[0].item == "Copper Sword" and hud.pack_slots[0].visible and not hud.pack_slots[1].visible])
	hud.pack_search.clear()
	hud._fill_pack()
	hud.pack_pick("Wood")
	hud.pack_key(7)
	print("TEST put on keys: key7='%s' key8='%s' message='%s'" % [Settings.quick[6], Settings.quick[7], player.message])
	hud.pack_pick("Bandage")
	hud.pack_key(7)
	hud.toggle_pack()
	player.use_quick(6)
	await get_tree().create_timer(0.4).timeout
	var after_key := [player.count("Berries"), player.count("Stew")]
	player._eat()
	await get_tree().create_timer(0.4).timeout
	print("TEST eating: key 7 left berries=%d stew=%d, the eat key left berries=%d stew=%d pike=%d" % [after_key[0], after_key[1], player.count("Berries"), player.count("Stew"), player.count("Cooked Pike")])
	# Badly hurt, the bandage key uses the bandage, not the salve that would be picked.
	_char(1)["health"] = 30.0
	await get_tree().create_timer(0.6).timeout
	player.use_quick(7)
	await get_tree().create_timer(0.6).timeout
	print("TEST dressing: health=%d bandages=%d salve=%d" % [roundi(player.health), player.count("Bandage"), player.count("Salve")])
	# The screen itself.
	hud.toggle_pack()
	hud.pack_pick("Copper Sword")
	var squares := 0
	for slot in hud.pack_slots:
		if slot.visible:
			squares += 1
	print("TEST screen: open=%s squares=%d of %d things, first='%s' last='%s'" % [hud.pack_panel.visible, squares, Items.sorted(player.inventory).size(), hud.pack_slots[0].item, hud.pack_slots[squares - 1].item])
	print("TEST in use: %s" % [hud.in_use()])
	print("TEST chosen: name='%s' button='%s' about=%s" % [hud.pack_name.text, hud.pack_use.text, hud.pack_about.text.split("
")])
	if shot_path != "":
		await get_tree().create_timer(0.5).timeout
		_test_capture(shot_path)
	# Real key presses, which a test otherwise ignores.
	var press := func(code: int) -> void:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = true
		Settings.frozen = false
		player._unhandled_input(event)
		Settings.frozen = true
	hud.pack_pick("Salve")
	press.call(KEY_6)
	var on_six: String = Settings.quick[5]
	press.call(KEY_I)
	var shut: bool = not hud.pack_panel.visible and not hud.menu_open
	press.call(KEY_I)
	var reopened: bool = hud.pack_panel.visible
	press.call(KEY_I)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var caught: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	press.call(KEY_1)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("TEST keys pressed: key6='%s' closed=%s reopened=%s mouse_caught=%s held='%s'" % [on_six, shut, reopened, caught, player.held])
	if shot_path != "":
		player.look_at_point(player.global_position + Vector3(4.0, 1.4, 4.0))
		await get_tree().create_timer(0.6).timeout
		_test_capture(shot_path.replace(".png", "-bar.png"))
	# The sword is lost and a better one made: it takes the dead key.
	hud.pack_pick("Torch")
	hud.pack_key(7)
	kit["Copper Sword"] = 0
	request("test_set", kit)
	await get_tree().create_timer(0.4).timeout
	var faded: String = "%s x%d" % [Settings.quick[0], player.count(Settings.quick[0])]
	kit["Iron Sword"] = 1
	request("test_set", kit)
	await get_tree().create_timer(0.4).timeout
	print("TEST replaced: key1 was '%s', now '%s'; held='%s'" % [faded, Settings.quick[0], player.held])
	_test_equipment()
	_test_poses()
	await _test_journal(shot_path)
	get_tree().quit()


func _test_poses() -> void:
	var actor = RemotePlayerScript.new()
	add_child(actor)
	actor.setup(17, "", true)
	actor.dress_gear({"dye":2})
	var dyed: bool = actor.cloak.get_instance_shader_parameter("cloth_dye").is_equal_approx(Color("258f92"))
	actor.dress_gear({})
	dyed = dyed and actor.cloak.get_instance_shader_parameter("cloth_dye").is_equal_approx(actor.original_dye)
	actor.slope = 0.55
	for i in 30:
		actor.walk(0.0, 0.016)
	var planted: bool = actor.legs[1].position.y - actor.legs[0].position.y > 0.08
	actor.motion = "swim"
	for i in 30:
		actor.walk(0.0, 0.016)
	var swim: bool = actor.swim_weight > 0.98 and actor.arms[1].rotation.z > 0.25
	actor.motion = "climb"
	for i in 30:
		actor.walk(0.0, 0.016)
	var climb: bool = actor.swim_weight < 0.02 and actor.arms[0].rotation.x > 1.3
	actor.motion = ""
	actor.hold("Stone Pickaxe")
	actor.swing()
	actor.walk(0.0, 0.05)
	var tools: bool = actor.equipment_pose == "pick" and actor.arms[1].rotation.x > 2.0
	actor.hold("Stone Axe")
	actor.swing()
	actor.walk(0.0, 0.05)
	tools = tools and actor.arms[1].rotation.y < -0.3
	print("TEST poses: dye=%s planted=%s swim=%s climb=%s tools=%s" % [dyed, planted, swim, climb, tools])
	actor.queue_free()


func _test_equipment() -> void:
	var c: Dictionary = _char(1)
	var kit := {"Iron Armor": 1, "Hide Armor": 1, "Greatsword": 2, "Star Filament": 1,
		"Sun Ruby": 1, "Iron Bar": 2, "Choir Locket": 1, "Dawnwatch Armor": 1,
		"Dawnwatch Boots": 1, "Dawnwatch Gloves": 1, "Leather": 2, "Fiber": 2, "Copper Bar": 2}
	request("test_set", kit)
	var old: bool = player.outfit.get("armor") == "Iron Armor"
	request("gear", ["Hide Armor", "equip"])
	old = old and player.outfit.get("armor") == "Hide Armor"
	request("gear", ["Hide Armor", "equip"])
	old = old and not player.outfit.has("armor")
	request("gear", ["Hide Armor", "auto"])
	old = old and player.outfit.get("armor") == "Iron Armor"
	Gear.act(self, 1, c, Vector3(90000, 0, 0), ["Greatsword", "flame"])
	var guarded: bool = player.count("Sun Ruby") == 1
	_add_structure(987654, "workbench", player.global_position, 0.0, 1)
	request("test_xp", {"Crafting": Skills.xp_for(5)})
	request("craft", _recipe("Dawnwatch Helmet"))
	for item in ["Dawnwatch Armor", "Dawnwatch Helmet", "Dawnwatch Boots", "Dawnwatch Gloves", "Choir Locket"]:
		request("gear", [item, "equip"])
	request("gear", ["Dawnwatch Helmet", "dye"])
	var slots: bool = Gear.matching(player.outfit) == "Dawnwatch" and Gear.reduction(player.outfit) < 0.45 and player.outfit.get("dye") == 1 and player.outfit.get("accessory") == "Choir Locket" and player.figure.armor_parts.size() > 0
	Wear.set_worn(c.wear, "Greatsword", [17, 42])
	request("gear", ["Greatsword", "flame"])
	request("gear", ["Flame Greatsword", "reforge"])
	var made := "Flame Fine Greatsword"
	var forged: bool = player.count(made) == 1 and player.count("Greatsword") == 1 and Wear.in_use(c.wear, made, 100) == 17 and Wear.in_use(c.wear, "Greatsword", 100) == 42 and player.count("Iron Bar") == 0
	request("gear", [made, "reforge"])
	guarded = guarded and player.count(made) == 1 and player.count("Sun Ruby") == 0
	hud.toggle_pack()
	hud.pack_pick(made)
	var menu: bool = hud.gear_menu.visible and hud.gear_menu.get_popup().item_count >= 3
	hud.toggle_pack()
	request("gear", [made, "salvage"])
	var recovered: bool = player.count(made) == 0 and player.count("Sun Ruby") == 1 and player.count("Greatsword") == 1
	var quality := Gear.crafted("Greatsword", {"Crafting": 99999999}) == "Master Greatsword" and Items.discipline("Tide Master Raincaller") == "Arcane Staff"
	print("TEST equipment: old=%s slots=%s guarded=%s forged=%s menu=%s salvage=%s quality=%s" % [old, slots, guarded, forged, menu, recovered, quality])


## `--test-farm`: seeds from bushes, a plot planted, watered, rained on, and
## harvested.
func _test_farm(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	request("test_set", {"Wood": 8, "Fiber": 4, "Full Waterskin": 1})
	var bush: Dictionary = field.nearest(towns[0].position, ResourceScript.Kind.BUSH, 1)
	# A bush is bare after one picking, so it is filled again each time.
	var two := 0
	for i in 3:
		await _test_swing(bush, 1)
		_set_stock(bush["id"], 1)
		if i == 1:
			two = player.count("Seeds")
	print("TEST seeds: after two pickings %d, after three %d" % [two, player.count("Seeds")])
	var camp: Vector3 = _test_camp() + Vector3(-9.0, 0.0, -9.0)
	camp.y = terrain.height_at(camp.x, camp.z)
	player.global_position = camp + Vector3(0.0, 0.6, 3.0)
	await get_tree().create_timer(0.5).timeout
	request_place("plot", camp, 0.0)
	var beside: Vector3 = camp + Vector3(3.0, 0.0, 0.0)
	beside.y = terrain.height_at(beside.x, beside.z)
	request_place("plot", beside, 0.0)
	await get_tree().create_timer(0.4).timeout
	var plot = plots.values()[0]
	var bare = plots.values()[1]
	print("TEST built: plots=%d wood_left=%d prompt='%s'" % [plots.size(), player.count("Wood"), plot.prompt_text()])
	request("plot", bare.id)
	await get_tree().create_timer(0.3).timeout
	print("TEST planted: planted=%s seeds=%d prompt='%s'" % [bare.planted, player.count("Seeds"), bare.prompt_text()])
	request("plot", plot.id)
	await get_tree().create_timer(0.3).timeout
	print("TEST no seeds: planted=%s message='%s'" % [plot.planted, player.message])
	# Half a day dry, then watered for half a day.
	request("test_grow", DAY_LENGTH * 0.5)
	await get_tree().create_timer(0.2).timeout
	var grown: Array = _test_grown()
	var dry: float = grown[0]
	request("plot", grown[1].id)
	await get_tree().create_timer(0.3).timeout
	var tended = grown[1]
	print("TEST dry half day: growth=%.2f stage=%d; watered: wet=%s full=%d empty=%d prompt='%s'" % [dry, tended.crop_shown, tended.wet > 0.0, player.count("Full Waterskin"), player.count("Waterskin"), tended.prompt_text()])
	request("test_grow", DAY_LENGTH * 0.5)
	await get_tree().create_timer(0.2).timeout
	print("TEST wet half day: growth=%.2f stage=%d" % [tended.growth, tended.crop_shown])
	if shot_path != "":
		player.global_position = tended.position + Vector3(-1.5, 1.6, -3.0)
		player.look_at_point(tended.position + Vector3(-1.5, 0.0, 0.0))
		await get_tree().create_timer(0.6).timeout
		_test_capture(shot_path.replace(".png", "-growing.png"))
	# A day and a half more: the water runs out after half a day of it.
	request("test_grow", DAY_LENGTH * 1.5)
	await get_tree().create_timer(0.2).timeout
	var before_rain: float = tended.growth
	raining = true
	request("test_grow", DAY_LENGTH * 0.5)
	await get_tree().create_timer(0.2).timeout
	print("TEST then a day and a half: growth=%.2f wet=%s; half a day of rain: growth=%.2f wet=%s stage=%d prompt='%s'" % [before_rain, false, tended.growth, tended.wet > 0.0, tended.crop_shown, tended.prompt_text()])
	raining = false
	if shot_path != "":
		await get_tree().create_timer(0.6).timeout
		_test_capture(shot_path)
	request("plot", tended.id)
	await get_tree().create_timer(0.3).timeout
	print("TEST harvest: squash=%d seeds=%d planted=%s message='%s'" % [player.count("Squash"), player.count("Seeds"), tended.planted, player.message])
	player._eat()
	await get_tree().create_timer(0.3).timeout
	print("TEST eaten: squash=%d" % player.count("Squash"))
	_test_settlement(tended)
	if shot_path != "":
		await _settlement_view(tended.position,shot_path)
	get_tree().quit()


## The plot with something planted, and how far it has grown.
func _test_grown() -> Array:
	for plot in plots.values():
		if plot.planted:
			return [plot.growth, plot]
	return [0.0, null]


## `--test-places`: the places to find are set out one of each kind in each
## region, clear of towns and of each other, and a strongbox is searched once.
func _test_places(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var by_region: Array = [0, 0, 0, 0, 0, 0]
	var kinds := {}
	var apart: float = INF
	var from_town: float = INF
	var wrong := 0
	var shores := 0
	var visitors := [0, 0]
	var misplaced := 0
	for place in places:
		for i in 2:
			var flock := place.get_node_or_null("Sunfins" if i == 0 else "Veilwings") as MultiMeshInstance3D
			if flock == null:
				continue
			visitors[i] += flock.multimesh.instance_count
			var expected: bool = place.kind == "wreck" if i == 0 else place.kind in ["ruin", "hollow"]
			if not expected or flock.multimesh.instance_count != (2 if i == 0 else 4):
				misplaced += 1
		by_region[place.tier] += 1
		kinds[place.kind] = int(kinds.get(place.kind, 0)) + 1
		if terrain.region_at(place.position.x, place.position.z) != place.tier or place.position.y < terrain.water_level:
			wrong += 1
		if place.kind == "wreck" and place.position.y < terrain.water_level + 1.4:
			shores += 1
		for other in places:
			if other != place:
				apart = minf(apart, place.position.distance_to(other.position))
		for town in towns:
			from_town = minf(from_town, place.position.distance_to(town.position))
	by_region.remove_at(0)
	print("TEST visitors: sunfins=%d veilwings=%d misplaced=%d" % [visitors[0], visitors[1], misplaced])
	print("TEST places: %d; by region %s; kinds %s; misplaced %d; wrecks on a shore %d; nearest two %d m apart; nearest to a town %d m" % [places.size(), by_region, kinds, wrong, shores, int(apart), int(from_town)])
	# Nothing grows through the middle of one.
	var growing := 0
	for spot in places:
		var px: int = int((spot.position.x + terrain.SIZE * 0.5) / terrain.PIECE)
		var pz: int = int((spot.position.z + terrain.SIZE * 0.5) / terrain.PIECE)
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				if px + dx < 0 or pz + dz < 0 or px + dx >= terrain.PIECES or pz + dz >= terrain.PIECES:
					continue
				for record in field.in_piece((pz + dz) * terrain.PIECES + px + dx):
					if Vector2(record["pos"].x - spot.position.x, record["pos"].z - spot.position.z).length() < PlaceScript.BARE:
						growing += 1
	var heard: Array = _char(1)["known"].duplicate()
	var heard_at: float = INF
	for spot in places:
		heard_at = minf(heard_at, spot.position.distance_to(_char(1)["spawn"]))
	var nearest: bool = heard.size() == 1 and absf(place_at(Vector3.ZERO, INF).position.x) >= 0.0 and places.filter(func(p): return p.title == heard[0])[0].position.distance_to(_char(1)["spawn"]) <= heard_at + 0.01
	print("TEST leads: growing through them %d; a newcomer has heard of %s, the nearest=%s; north of here is %s, east %s, south-west %s" % [growing, heard, nearest, compass(Vector3.ZERO, Vector3(0.0, 0.0, -9.0)), compass(Vector3.ZERO, Vector3(9.0, 0.0, 1.0)), compass(Vector3.ZERO, Vector3(-5.0, 0.0, 5.0))])
	time_of_day = 12.0
	request("test_set", {"Wood": 10, "Stone": 5})
	var place = places[1]
	var out: Vector3 = place.position - place.cache.global_position
	out.y = 0.0
	player.global_position = place.cache.global_position + out.normalized() * 1.4 + Vector3(0.0, 0.7, 0.0)
	await get_tree().create_timer(1.2).timeout
	var told: String = player.message
	player.look_at_point(place.cache.global_position + Vector3(0.0, 0.3, 0.0))
	await get_tree().create_timer(0.4).timeout
	var prompt: String = place.cache.prompt_text()
	var aimed: Dictionary = player._aim(player.AIM_REACH)
	var seen: bool = not aimed.is_empty() and aimed["collider"] == place.cache
	player._interact()
	await get_tree().create_timer(0.4).timeout
	var first: String = "%s: '%s' aimed=%s prompt='%s' got=%s message='%s' prompt after='%s' on the map=%s" % [place.title, told, seen, prompt, player.inventory, player.message, place.cache.prompt_text(), place.searched]
	# What there is to read, and where the note inside leads.
	var known: Array = _char(1)["known"]
	var lead = places.filter(func(p): return p.title == known[known.size() - 1])[0]
	var others: Array = places.filter(func(p): return p != place and p.title not in heard and p != lead and p.position.distance_to(place.position) < lead.position.distance_to(place.position))
	var note: String = "open=%s title='%s' text='%s'; known=%s, nearer ones passed over %d, on the map: searched=%s lead=%s outline only=%s" % [hud.note_panel.visible, hud.note_title.text, hud.note_text.text.replace("\n", " "), known, others.size(), place.searched, lead.known, not lead.searched]
	hud.close_menu()
	player._interact()
	await get_tree().create_timer(0.3).timeout
	note += "; read again: open=%s lead told again=%s" % [hud.note_panel.visible, "strongbox tells" in hud.note_text.text]
	hud.close_menu()
	print("TEST note: %s" % note)
	if shot_path != "":
		player._interact()
		await get_tree().create_timer(0.5).timeout
		_test_capture(shot_path.replace(".png", "-note.png"))
		hud.close_menu()
		hud.civ.toggle_map()
		await get_tree().create_timer(0.5).timeout
		_test_capture(shot_path.replace(".png", "-map.png"))
		hud.close_menu()
	# Somebody else at the same strongbox finds it as full as the first did.
	var me: String = peer_key[1]
	peer_key.erase(1)
	var other: Dictionary = _enter(1, "Brannoch", "a second player")
	request("search", place.title)
	await get_tree().create_timer(0.4).timeout
	var theirs: String = "coins=%d stone=%d found=%s message='%s'" % [int(other["inventory"].get("Coins", 0)), int(other["inventory"].get("Stone", 0)), other["found"], player.message]
	hud.close_menu()
	peer_key[1] = me
	_push_inventory(1)
	_push_found(1, _char(1))
	await get_tree().create_timer(0.2).timeout
	print("TEST second: theirs: %s; the first still has coins=%d found=%s" % [theirs, player.count("Coins"), _char(1)["found"]])
	request("search", place.title)
	request("search", places[5].title)
	await get_tree().create_timer(0.4).timeout
	var again: String = "coins=%d message='%s' found=%s" % [player.count("Coins"), player.message, _char(1)["found"]]
	request_place("campfire", place.position + Vector3(9.0, terrain.height_at(place.position.x + 9.0, place.position.z) - place.position.y, 0.0), 0.0)
	await get_tree().create_timer(0.4).timeout
	print("TEST search: %s; again and from afar: %s; building there: pieces=%d message='%s'; clock='%s'" % [first, again, structures.size(), player.message, place_near])
	# Walking up to one puts it on the map; saying so from far away does not.
	var camp = places[0]
	request("seen", places[9].title)
	player.global_position = Vector3(camp.position.x + 20.0, terrain.height_at(camp.position.x + 20.0, camp.position.z) + 1.0, camp.position.z)
	await get_tree().create_timer(1.4).timeout
	print("TEST walked up: %s known=%s outline on the map=%s; one claimed from afar known=%s" % [camp.title, camp.title in _char(1)["known"], camp.known and not camp.searched, places[9].title in _char(1)["known"]])
	if shot_path != "":
		for i in places.size():
			var shown = places[i]
			var back: Vector3 = Vector3(3.5, 0.0, 9.0).rotated(Vector3.UP, shown.rotation.y)
			var eye: Vector3 = shown.position + back
			player.global_position = Vector3(eye.x, terrain.height_at(eye.x, eye.z) + 1.2, eye.z)
			await get_tree().create_timer(1.6).timeout
			player.global_position = Vector3(eye.x, terrain.height_at(eye.x, eye.z) + 1.2, eye.z)
			player.look_at_point(shown.position + Vector3(0.0, 1.2, 0.0))
			await get_tree().create_timer(0.9).timeout
			_test_capture(shot_path.replace(".png", "-%d-%s.png" % [shown.tier, shown.kind]))
	get_tree().quit()


func _test_lakeside(at: Vector3, shot_path: String) -> void:
	# Use the regular rig builder so this covers both seeded hairstyles,
	# including skinning, head materials and the equipment-free silhouette.
	var cast: Array[Node3D] = []
	for style in [6, 7]:
		for n in 8:
			var actor := RemotePlayerScript.new()
			actor.setup(6 * (n + 1) + (12 if style == 6 else 3), "", true)
			if actor.hair_style != style:
				actor.free()
				continue
			add_child(actor)
			actor.global_position = at + Vector3(0.3 if style == 6 else -0.3, 0.0, 0.0)
			actor.rotation.y = 2.55 if style == 6 else -0.32
			cast.append(actor)
			break
	print("TEST lakeside: both styles=%s" % (cast.size() == 2))
	# These camera cuts need continuous rendering. On-demand checks still
	# exercise both meshes but skip the gallery to avoid stale frames.
	if shot_path != "" and DisplayServer.get_name() != "headless" and RenderingServer.render_loop_enabled:
		hud.visible = false
		var view := Camera3D.new()
		add_child(view)
		view.current = true
		view.fov = 27.0
		var centre := at + Vector3.UP * 1.627
		view.global_position = centre + Vector3(0,0.08,-1.87)
		view.look_at(centre)
		await get_tree().create_timer(0.35).timeout
		_test_capture(shot_path.replace(".png", "-travellers.png"))
		for actor in cast:
			actor.visible = false
		# Follow a short trail down a sandy bank, then frame a water entry.
		var bank := at
		var heading: Vector3 = (player.global_position - at).slide(Vector3.UP).normalized()
		for j in 240:
			bank = at + heading * (j * 0.25)
			bank.y = terrain.ground_at(bank.x, bank.z)
			if bank.y > terrain.water_level + 0.68:
				break
		var along := heading.cross(Vector3.UP)
		for j in 7:
			var foot := bank + along * (j - 3) * 0.53
			foot.y = terrain.ground_at(foot.x, foot.z)
			var ahead := foot + along * 0.1
			var across := foot + heading * 0.1
			ahead.y = terrain.ground_at(ahead.x, ahead.z)
			across.y = terrain.ground_at(across.x, across.z)
			var normal := (ahead - foot).cross(across - foot).normalized()
			player.trails.contact(self, foot, along, normal, 1.0 if j % 2 else -1.0, 0.6, true)
		view.fov = 52.0
		view.global_position = bank - heading * 1.3 + Vector3.UP * 2.35
		view.look_at(bank)
		await get_tree().create_timer(0.35).timeout
		_test_capture(shot_path.replace(".png", "-tracks.png"))
		view.global_position = at + Vector3(0, 0.94, 1.45)
		view.look_at(at + Vector3.UP * 0.24)
		player.trails.contact(self, at - Vector3.UP * 0.25, Vector3.FORWARD, Vector3.UP, 1.0, 1.0, false)
		await get_tree().create_timer(0.21).timeout
		_test_capture(shot_path.replace(".png", "-splash.png"))
		view.fov = 54.0
		view.global_position = at + Vector3.UP * 1.2
		for hour in [17.5, 22.0]:
			time_of_day = hour
			_update_sky()
			var key := sun if hour < 18.0 else moon
			var direction := key.global_basis.z.slide(Vector3.UP).normalized()
			view.look_at(view.global_position + direction - Vector3.UP * (0.08 if hour < 18.0 else 0.44))
			await get_tree().create_timer(0.4).timeout
			_test_capture(shot_path.replace(".png", "-sunset.png" if hour < 18.0 else "-moon.png"))
		player.camera.current = true
		view.free()
		hud.visible = true
	for actor in cast:
		actor.free()


## `--test-raft`: a raft is made, carries its owner over deep water faster
## than they could swim it, keeps them dry, and is not there without one.
func _test_raft(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	time_of_day = 12.0
	var camp: Vector3 = _test_camp()
	player.global_position = camp + Vector3(0.0, 0.6, 3.0)
	request("test_set", {"Wood": 60, "Stone": 20, "Fiber": 12})
	await get_tree().create_timer(0.3).timeout
	var without: String = player.world.craft_problem(Items.RECIPES[_recipe("Raft")], player.inventory, player.skills, player.global_position)
	request_place("workbench", camp, 0.0)
	await get_tree().create_timer(0.4).timeout
	request("craft", _recipe("Raft"))
	await get_tree().create_timer(0.4).timeout
	print("TEST raft made: without a workbench '%s'; rafts=%d weight %d; left %s" % [without, player.count("Raft"), roundi(Items.weight_of("Raft")), player.inventory])
	# The nearest water deep enough, looking outward from the camp, with
	# deep water for some way beyond it in one of eight directions.
	var from := Vector3.ZERO
	var way := Vector3.ZERO
	for ring in range(1, 60):
		for n in 16:
			var at: Vector3 = camp + Vector3(cos(n * TAU / 16.0), 0.0, sin(n * TAU / 16.0)) * ring * 10.0
			if terrain.height_at(at.x, at.z) > terrain.water_level - 2.0 or from != Vector3.ZERO:
				continue
			for m in 8:
				var dir := Vector3(cos(m * TAU / 8.0), 0.0, sin(m * TAU / 8.0))
				var clear := true
				for step in range(0, 45, 3):
					clear = clear and terrain.height_at(at.x + dir.x * step, at.z + dir.z * step) < terrain.water_level - 1.6
				if clear:
					from = at
					way = dir
					break
	strict_moves = true
	# Swum first, with no raft.
	var swam := false
	var dry_deck := false
	var results: Array = []
	var put_back := 0
	for carried in [false, true]:
		request("test_set", {"Raft": 1, "Stone": 80} if carried else {"Stone": 20})
		player.global_position = Vector3(from.x, terrain.water_level - 1.0, from.z)
		player.rotation.y = atan2(-way.x, -way.z)
		await get_tree().create_timer(1.2).timeout
		var start: Vector3 = player.global_position
		var warm: float = _char(1)["warmth"]
		_char(1)["warmth"] = 100.0
		player.driven = {"move": Vector2(0.0, -1.0)}
		# The server's check of every step, as it would be for somebody
		# who had joined, made on this player's own steps.
		moves.erase(1)
		# Forty render timers accumulate frame overshoot on a busy GPU.
		# Sample the same forty positions over exactly four physics seconds.
		if player.trails != null:
			player.trails.clear_marks()
		var duration := 4 * Engine.physics_ticks_per_second
		var elapsed := 0
		for tick in 40:
			var target := roundi((tick + 1) * duration / 40.0)
			while elapsed < target:
				await get_tree().physics_frame
				elapsed += 1
			if not _judge_move(1, player.global_position):
				put_back += 1
		var went: float = Vector2(player.global_position.x - start.x, player.global_position.z - start.z).length()
		results.append("%s: aboard=%s on the server=%s feet %.1f m above the water, %.1f m in 4 s, warmth lost=%s" % ["with a raft and 80 stone" if carried else "swimming", player.aboard, afloat(_char(1), player.global_position), player.global_position.y - terrain.water_level, went, _char(1)["warmth"] < 99.5])
		if player.trails != null:
			if carried:
				dry_deck = player.trails.spray == 0 and player.trails.boots == 0
			else:
				swam = player.trails.spray > 0
		if carried and shot_path != "":
			player.third = true
			await get_tree().create_timer(0.8).timeout
			_test_capture(shot_path)
			player.third = false
		player.driven = {}
	print("TEST afloat: %s; %s; steps the server would refuse: %d" % [results[0], results[1], put_back])
	# Ashore again it is only a load.
	player.global_position = camp + Vector3(0.0, 0.6, 3.0)
	await get_tree().create_timer(0.8).timeout
	print("TEST ashore: aboard=%s raft shown=%s; a bite from a raft comes in %d%% of the time" % [player.aboard, player.raft != null and player.raft.visible, roundi(Balance.RAFT_BITE * 100.0)])
	if player.trails != null:
		var marks = player.trails
		var site := _test_site(camp, 90.0)
		site.y = terrain.ground_at(site.x, site.z)
		marks.clear_marks()
		marks.follow_neighbour(self, 2, site + Vector3.RIGHT * 1.2, false)
		marks.follow_neighbour(self, 2, site, false)
		marks.follow_neighbour(self, 3, site + Vector3.RIGHT * 1.2, false)
		marks.follow_neighbour(self, 3, site + Vector3.RIGHT * 20.0, false)
		var nearby: bool = marks.boots == 1
		marks.clear_marks()
		for i in 45:
			marks.contact(self, site, Vector3.FORWARD, Vector3.UP, 1.0 if i % 2 else -1.0, 0.5, true)
		var bounded: bool = marks.boots == 45 and marks.multimesh.instance_count == marks.CAPACITY
		marks.contact(self, site + Vector3.UP * 2.0, Vector3.FORWARD, Vector3.UP, 1.0, 0.5, true)
		bounded = bounded and marks.boots == 45
		marks._process(12.0)
		print("TEST trails: swim=%s raft=%s bounded=%s expired=%s nearby=%s" % [swam, dry_deck, bounded, not marks.visible and not marks.is_processing(), nearby])
	await _test_lakeside(Vector3(from.x, terrain.water_level, from.z), shot_path)
	# Exercise actual walking separately from the gallery's staged contacts.
	if player.trails != null:
		var lane := _test_site(camp, 90.0)
		_test_go(lane)
		await get_tree().create_timer(0.8).timeout
		player.trails.clear_marks()
		player.driven = {"move": Vector2.UP}
		await get_tree().create_timer(1.35).timeout
		player.driven = {}
		print("TEST trail walk: alternating=%s" % (player.trails.boots >= 2 and player.trails.multimesh.get_instance_custom_data(0).a * player.trails.multimesh.get_instance_custom_data(1).a < 0.0))
	get_tree().quit()


## `--test-finds`: seven things are found and never made; a strongbox holds
## a relic for some characters and not others; each relic does what it says;
## and a pearl and a gem come only by luck.
func _test_finds(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	time_of_day = 12.0
	weather_timer = 100000.0
	var c: Dictionary = _char(1)
	var made: Array = []
	for recipe in Items.RECIPES:
		if recipe["item"] in Items.FOUND_ONLY:
			made.append(recipe["item"])
	var icons = load("res://src/item_icon.gd")
	var plain: Array = Items.FOUND_ONLY.filter(func(item): return icons.look(item)[0] == "dot" or not Items.ITEMS.has(item))
	print("TEST found only: %d things, recipes that make one %s, without a picture %s, worth %s" % [Items.FOUND_ONLY.size(), made, plain, Items.FOUND_ONLY.map(func(item): return Items.value_of(item))])

	# Which strongboxes hold a relic for this character, and for another.
	var me: String = player_names.get(1, "")
	var mine: Array = []
	var theirs: Array = []
	var by_region: Array = [0, 0, 0, 0, 0, 0]
	var holds = null
	var empty = null
	for place in places:
		if relic_at(me, place) != "":
			mine.append(place.title)
			by_region[place.tier] += 1
			if holds == null:
				holds = place
		elif empty == null:
			empty = place
		if relic_at("Somebody Else", place) != "":
			theirs.append(place.title)
	print("TEST relics: for '%s' %d of %d strongboxes hold one, by region %s; for another name %d, the same ones=%s; asked twice the same=%s" % [me, mine.size(), places.size(), by_region.slice(1), theirs.size(), mine == theirs, relic_at(me, holds) == relic_at(me, holds)])
	var got: Array = []
	for place in [holds, empty]:
		var out: Vector3 = place.position - place.cache.global_position
		out.y = 0.0
		player.global_position = place.cache.global_position + out.normalized() * 1.4 + Vector3(0.0, 0.7, 0.0)
		request("test_set", {})
		await get_tree().create_timer(0.5).timeout
		request("search", place.title)
		await get_tree().create_timer(0.3).timeout
		var relics: Array = Items.FOUND_ONLY.filter(func(item): return player.count(item) > 0)
		got.append("region %d: %s message='%s'" % [place.tier, relics, player.message])
		if place == holds and shot_path != "":
			hud.close_menu()
			hud.toggle_pack()
			hud.pack_pick(relics[0])
			await get_tree().create_timer(0.6).timeout
			_test_capture(shot_path)
			hud.toggle_pack()
	print("TEST searched: one that holds, %s; one that does not, %s" % [got[0], got[1]])

	# What each relic does.
	request("test_set", {})
	await get_tree().create_timer(0.2).timeout
	var breath_without: float = Items.breath_back(c["inventory"])
	var far: Vector3 = player.global_position
	var seen: Array = []
	var cold: Array = []
	weather = W_RAIN
	settle_weather()
	for carried in [{}, {"Old Compass": 1, "Ember Stone": 1, "Star Shard": 1, "Quiet Charm": 1}]:
		c["inventory"] = carried.duplicate()
		c["chart"] = Chart.blank()
		c["shelter_timer"] = 0.0
		c["warmth"] = 80.0
		_tick_warmth(1, c, far, 1.0)
		c["sheltered"] = false
		c["warmth"] = 80.0
		c["shelter_timer"] = 10.0
		_tick_warmth(1, c, far, 1.0)
		seen.append(Chart.count(c["chart"]))
		cold.append("%.2f" % (80.0 - c["warmth"]))
	var hears: float = notice_scale(1)
	var breath_with: float = Items.breath_back(c["inventory"])
	weather = W_CLEAR
	settle_weather()
	c["warmth"] = 100.0
	print("TEST relics at work: squares of the map uncovered at a stand %d without a compass and %d with; rain costs %s a second without an ember stone and %s with; breath back times %.1f and %.1f with a star shard; animals notice from %d%% as far with a charm, %d%% for nobody" % [seen[0], seen[1], cold[0], cold[1], breath_without, breath_with, roundi(hears * 100.0), roundi(notice_scale(0) * 100.0)])

	# A lodestone, and luck: a gem from a rock and a pearl from a fish.
	var rock := {}
	var start: Vector3 = towns[0].position
	for piece in terrain.PIECES * terrain.PIECES:
		for record in field.in_piece(piece):
			if record["kind"] == ResourceScript.Kind.ROCK and record["tier"] == 1 and record["special"] == "" and record["pos"].y > 3.0 and stock_of(record) >= 3:
				if rock.is_empty() or record["pos"].distance_to(start) < rock["pos"].distance_to(start):
					rock = record
	player.global_position = rock["pos"] + Vector3(1.6, 1.0, 0.0)
	await get_tree().create_timer(0.6).timeout
	var stone: Array = []
	for carried in [{"Stone Pickaxe": 1}, {"Stone Pickaxe": 1, "Lodestone": 1}, {"Stone Pickaxe": 1}]:
		force_rare = stone.size() == 2
		request("test_set", carried)
		await get_tree().create_timer(0.2).timeout
		_harvest(1, rock["id"])
		await get_tree().create_timer(0.2).timeout
		stone.append(player.count("Stone"))
	var gems: int = player.count("Uncut Gem")
	var gem_said: String = player.message
	force_rare = false
	request("test_set", {})
	await get_tree().create_timer(0.2).timeout
	var pearls: Array = []
	for lucky in [false, true]:
		force_rare = lucky
		fishers[1] = {"bite_in": 0.0, "keys": "WASD", "time_left": 5.0, "tier": 1}
		request("fish_done", "WASD")
		await get_tree().create_timer(0.2).timeout
		pearls.append(player.count("Pearl"))
	force_rare = false
	print("TEST luck: a blow of the pickaxe gives %d stone, %d with a lodestone; with no luck %d gems, with luck %d message='%s'; a catch with no luck %d pearls, with luck %d message='%s'" % [stone[0], stone[1], 0, gems, gem_said, pearls[0], pearls[1], player.message])
	get_tree().quit()


## `--test-kinds`: deer, rams, and elk are in herds that keep together and
## bolt together; wolves share a den and range further at night; a bear
## sleeps at its den by night and in winter; and tracks lead to all of them.
func _test_kinds(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	time_of_day = 12.0
	weather_timer = 100000.0
	var K = CreatureScript.Kind
	# Use a detached test animal to check boundaries without changing the herd.
	var animal_test := CreatureScript.new()
	var limits := not _crowd_rate_active(23, false) and _crowd_rate_active(24, false)
	limits = limits and _crowd_rate_active(16, true) and not _crowd_rate_active(15, true)
	print("TEST crowded clock: %s" % limits)
	var paced := animal_test._wild_stride(true, 60.0, false) == 1 and animal_test._wild_stride(true, 61.0, false) == 3
	paced = paced and animal_test._wild_stride(true, 135.0, false) == 6 and animal_test._wild_stride(false, 135.0, false) == 1
	paced = paced and animal_test._wild_stride(true, 32.0, false, true) == 1
	paced = paced and animal_test._wild_stride(true, 45.0, false, true) == 2
	animal_test.gait = CreatureScript.Gait.RUN
	paced = paced and animal_test._wild_stride(true, 45.0, false, true) == 1
	animal_test.gait = CreatureScript.Gait.IDLE
	animal_test.alert = 1.0
	paced = paced and animal_test._wild_stride(true, 45.0, false, true) == 1
	paced = paced and animal_test._wild_stride(true, 135.0, false) == 1
	animal_test.alert = 0.0
	animal_test.owner_id = 3
	paced = paced and animal_test._wild_stride(true, INF, true) == 1
	animal_test.free()
	# Exercise dedicated grid reuse synchronously, before the next physics step.
	var previous_mode := dedicated
	dedicated = true
	var probe := RemotePlayerScript.new()
	var wearer := {"inventory": {"Hide Armor": 1, "Iron Armor": 1}, "equipment": {}}
	var warm_ok := is_equal_approx(probe.warmth_multiplier(wearer), 0.8)
	wearer.equipment.armor = "Hide Armor"
	warm_ok = warm_ok and is_equal_approx(probe.warmth_multiplier(wearer), 0.5)
	wearer.equipment.armor = ""
	warm_ok = warm_ok and is_equal_approx(probe.warmth_multiplier(wearer), 1.0)
	wearer.inventory["Fur Coat"] = 1
	warm_ok = warm_ok and is_equal_approx(probe.warmth_multiplier(wearer), 0.3)
	wearer.inventory.erase("Fur Coat")
	warm_ok = warm_ok and is_equal_approx(probe.warmth_multiplier(wearer), 1.0)
	print("TEST insulation refresh: %s" % warm_ok)
	probe.setup(-17, "", false, true)
	add_child(probe)
	remote_players[-17] = probe
	probe.has_target = true
	probe.global_position = Vector3(1, 1, 1)
	_sort_players()
	var grid_ok: bool = nearest_player(Vector3.ZERO).id == -17
	var reused := grid_reuses
	probe.global_position.x = 2.0
	probe.speed = 5.0
	_sort_players()
	var winner := nearest_player(Vector3.ZERO)
	grid_ok = grid_ok and grid_reuses == reused + 1 and winner.pos == probe.global_position and winner.speed == 5.0
	probe.global_position.x = NEAR_CELL * 4.0
	_sort_players()
	grid_ok = grid_ok and nearest_player(Vector3.ZERO).id == 0 and nearest_player(probe.global_position).id == -17
	probe.has_target = false
	_sort_players()
	grid_ok = grid_ok and nearest_player(probe.global_position).id == 0
	remote_players.erase(-17)
	probe.free()
	dedicated = previous_mode
	_sort_players()
	print("TEST wildlife grid: %s" % grid_ok)
	print("TEST wildlife scheduling: %s" % paced)
	# How they were put down.
	var herds := {K.DEER: 0, K.RAM: 0, K.ELK: 0, K.WOLF: 0}
	var widest := 0.0
	var shared := true
	# The island's: the moons have their own (see --test-skiff).
	for animal in creatures:
		# Solitary legends reuse elk and wolf forms and have a one-member group.
		if herds.has(animal.kind) and animal.realm == 0 and animal.legend < 0:
			if animal.group[0] == animal:
				herds[animal.kind] += 1
			widest = maxf(widest, animal.global_position.distance_to(animal.group[0].global_position))
			shared = shared and animal.lair == animal.group[0].lair and animal.group.size() <= Balance.GROUP_SIZE[animal.kind]
	var wolf_dens := 0
	var island_dens: Array = dens.filter(func(den): return terrain.realm_at(den["at"].x, den["at"].z) == 0)
	for den in island_dens:
		wolf_dens += 1 if den["kind"] == K.WOLF else 0
	print("TEST herds: deer %d of %d, rams %d of %d, elk %d of %d, wolf packs %d of %d; furthest from its leader %.0f m; each shares its ground=%s; dens: wolves %d bears %d" % [herds[K.DEER], Balance.GROUP_SIZE[K.DEER], herds[K.RAM], Balance.GROUP_SIZE[K.RAM], herds[K.ELK], Balance.GROUP_SIZE[K.ELK], herds[K.WOLF], Balance.GROUP_SIZE[K.WOLF], widest, shared, wolf_dens, island_dens.size() - wolf_dens])

	# The herd of deer nearest the start, on ground with room round it.
	var start: Vector3 = player.global_position
	var first = null
	for animal in creatures:
		if animal.kind == K.DEER and animal.group[0] == animal and (first == null or animal.lair.distance_to(start) < first.lair.distance_to(start)):
			var room := true
			for n in 8:
				room = room and terrain.height_at(animal.lair.x + cos(n * TAU / 8.0) * 34.0, animal.lair.z + sin(n * TAU / 8.0) * 34.0) > 1.5
			if room and town_at(animal.lair, 60.0) == "":
				first = animal
	var herd: Array = first.group
	# One is carried off thirty metres. With the player too far to frighten
	# it, it walks back.
	var watch := Vector3.ZERO
	for n in 8:
		var at: Vector3 = first.lair + Vector3(cos(n * TAU / 8.0), 0.0, sin(n * TAU / 8.0)) * 62.0
		if watch == Vector3.ZERO and terrain.height_at(at.x, at.z) > 1.0:
			watch = Vector3(at.x, terrain.height_at(at.x, at.z) + 1.0, at.z)
	player.global_position = watch
	await get_tree().create_timer(1.5).timeout
	# Keep the leader grazing while we measure the stray's return. Otherwise
	# both deer can walk at the same speed in the same direction for 30 s.
	first.gait = CreatureScript.Gait.IDLE
	first.timer = 35.0
	var stray = herd[3]
	stray.global_position = first.global_position + Vector3(-30.0, 0.0, 0.0)
	stray.timer = 0.0
	await get_tree().create_timer(1.0).timeout
	var gap_before: float = stray.global_position.distance_to(stray.leader().global_position)
	for tick in 30:
		await get_tree().create_timer(1.0).timeout
		if stray.global_position.distance_to(stray.leader().global_position) < Balance.HERD_SPREAD + 2.0:
			break
	first.timer = 0.0
	var gap_after: float = stray.global_position.distance_to(stray.leader().global_position)
	var spread := 0.0
	for animal in herd:
		spread = maxf(spread, animal.global_position.distance_to(first.global_position))
	print("TEST together: watched from %.0f m, a stray %.0f m from its leader is back within %d m=%s; the herd of %d is within %.0f m of its leader, which is %.0f m from its ground" % [player.global_position.distance_to(first.lair), gap_before, roundi(Balance.HERD_SPREAD + 2.0), gap_after < Balance.HERD_SPREAD + 2.0, herd.size(), spread, first.global_position.distance_to(first.lair)])
	if shot_path != "":
		player.global_position = first.global_position + Vector3(0.0, 1.0, 16.0)
		player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 1.0
		player.look_at_point(first.global_position + Vector3(0.0, 0.8, 0.0))
		await get_tree().create_timer(1.0).timeout
		_test_capture(shot_path.replace(".png", "-herd.png"))
	# The player runs at one of them: all of them bolt.
	var target = herd[1]
	var from: Vector3 = target.global_position + (target.global_position - first.global_position).normalized() * 13.0
	if (target.global_position - first.global_position).length() < 0.5:
		from = target.global_position + Vector3(13.0, 0.0, 0.0)
	player.global_position = Vector3(from.x, terrain.height_at(from.x, from.z) + 0.6, from.z)
	await get_tree().create_timer(0.6).timeout
	player.look_at_point(target.global_position + Vector3(0.0, 1.0, 0.0))
	player.driven = {"move": Vector2(0.0, -1.0), "sprint": true, "jump": false}
	var ran := {}
	for tick in 30:
		await get_tree().create_timer(0.1).timeout
		player.look_at_point(target.global_position + Vector3(0.0, 1.0, 0.0))
		for animal in herd:
			if animal.gait == CreatureScript.Gait.RUN:
				ran[animal.index] = true
	player.driven = {}
	print("TEST bolt: the player ran at one deer and %d of %d ran" % [ran.size(), herd.size()])

	# A bear: awake by day, asleep at its den by night and in winter.
	var bear = null
	for animal in creatures:
		if animal.kind == K.BEAR and animal.legend < 0 and town_at(animal.lair, 60.0) == "" and (bear == null or animal.lair.distance_to(start) < bear.lair.distance_to(start)):
			bear = animal
	bear.global_position = bear.lair
	var by_day: bool = bear.asleep()
	var range_day: float = bear.roam()
	season_fixed = 3
	var in_winter: bool = bear.asleep()
	season_fixed = 0
	time_of_day = 0.5
	var by_night: bool = bear.asleep()
	var range_night: float = bear.roam()
	# Standing still three metres from it in the dark: it sleeps on.
	# Clear the sprint velocity from the deer chase. Teleporting also
	# counts as movement, so measure only after the player settles.
	_test_go(bear.lair + Vector3.RIGHT * 3.0)
	await get_tree().create_timer(1.2).timeout
	var night_health: float = _char(1)["health"]
	var lost := 0.0
	var woke := false
	for tick in 25:
		await get_tree().create_timer(0.1).timeout
		lost = maxf(lost, night_health - _char(1)["health"])
		woke = woke or bear.gait == CreatureScript.Gait.RUN or bear.gait == CreatureScript.Gait.REAR or bear.wind > 0.0
	var slept_on: bool = not woke and lost == 0.0
	# The same place at noon.
	time_of_day = 12.0
	for tick in 30:
		await get_tree().create_timer(0.1).timeout
		woke = woke or bear.gait == CreatureScript.Gait.RUN or bear.gait == CreatureScript.Gait.REAR or bear.wind > 0.0
	print("TEST bear: asleep by day=%s in winter=%s by night=%s; it goes %d m from its den by day and %d by night; a player standing still 3 m off at night is left alone=%s (health lost %d); at noon it goes for them=%s" % [by_day, in_winter, by_night, roundi(range_day), roundi(range_night), slept_on, roundi(lost), woke])
	player.global_position = start
	_char(1)["health"] = 100.0

	# Wolves and their den, and the tracks that lead there.
	var wolf = null
	for animal in creatures:
		if animal.kind == K.WOLF and animal.group[0] == animal and (wolf == null or animal.lair.distance_to(start) < wolf.lair.distance_to(start)):
			# One whose tracks did not run straight into water.
			for track in tracks:
				if track["home"] == animal.lair:
					wolf = animal
					break
	var day_range: float = wolf.roam()
	time_of_day = 0.5
	var night_range: float = wolf.roam()
	time_of_day = 12.0
	var lead_home := true
	var kinds := {}
	for track in tracks:
		lead_home = lead_home and track["to"].distance_to(track["home"]) < track["at"].distance_to(track["home"])
		kinds[CreatureScript.NAME[track["kind"]]] = true
	var trail: Array = []
	for track in tracks:
		if track["home"] == wolf.lair:
			trail.append(track)
	var names: Array = kinds.keys()
	names.sort()
	print("TEST tracks: wolves go %d m from the den by day and %d by night; %d lots of tracks, of %s; every lot points nearer home=%s; the wolves' trail has %d, the first '%s'" % [roundi(day_range), roundi(night_range), tracks.size(), names, lead_home, trail.size(), track_text(trail[0]) if not trail.is_empty() else ""])
	if shot_path != "" and not trail.is_empty():
		var at: Vector3 = trail[0]["at"]
		player.global_position = at + Vector3(0.0, 0.6, 0.0) - (trail[0]["to"] - at).normalized() * 2.2
		player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 0.6
		await get_tree().create_timer(1.5).timeout
		player.look_at_point(at + (trail[0]["to"] - at).normalized() * 0.5)
		await get_tree().create_timer(1.0).timeout
		print("TEST drawn: tracks near the player are drawn=%s" % (trail[0]["node"] != null))
		_test_capture(shot_path.replace(".png", "-tracks.png"))
		for animal in wolf.group:
			animal.global_position = wolf.lair + Vector3(animal.index % 3 - 1.0, 0.0, 0.5)
		player.global_position = wolf.lair + Vector3(2.5, 1.0, 11.0)
		player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 1.0
		player.look_at_point(wolf.lair + Vector3(0.0, 0.8, -2.0))
		await get_tree().create_timer(0.7).timeout
		_test_capture(shot_path)
	get_tree().quit()


## `--test-weather`: the seasons, what each kind of weather costs in warmth,
## a storm putting out a fire in the open and not one under a roof, the
## fire lit again, and fog shortening what animals see.
func _test_weather(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	time_of_day = 12.0
	weather_timer = 100000.0
	var c: Dictionary = _char(1)
	var camp: Vector3 = _test_camp()
	var year: Array = []
	for d in [0, 4, 5, 10, 15, 19, 20]:
		day = d
		year.append("day %d %s, snow from region %d up" % [d, Balance.SEASONS[season()], snow_line()])
	day = 0
	print("TEST seasons: %s" % "; ".join(year))

	# Somewhere dry in the third region, which is under snow only in winter.
	var hills := Vector3.ZERO
	for ring in range(1, 200):
		for n in 24:
			var at := Vector3(cos(n * TAU / 24.0) * ring * 20.0, 0.0, sin(n * TAU / 24.0) * ring * 20.0)
			if hills == Vector3.ZERO and terrain.region_at(at.x, at.z) == 3 and terrain.height_at(at.x, at.z) > terrain.water_level + 3.0:
				hills = Vector3(at.x, terrain.height_at(at.x, at.z), at.z)
	var lines: Array = []
	for spot in [["meadows", camp], ["red hills", hills]]:
		for s in [0, 3]:
			season_fixed = s
			var row: Array = []
			for w in [W_CLEAR, W_RAIN, W_STORM]:
				weather = w
				settle_weather()
				c["warmth"] = 80.0
				c["shelter_timer"] = 10.0
				c["sheltered"] = false
				_tick_warmth(1, c, spot[1], 1.0)
				row.append("%.2f" % (80.0 - c["warmth"]))
			lines.append("%s in %s (snow=%s): clear %s, falling %s, storm %s" % [spot[0], Balance.SEASONS[s].to_lower(), snows_at(spot[1]), row[0], row[1], row[2]])
	weather = W_CLEAR
	settle_weather()
	time_of_day = 0.5
	var nights: Array = []
	for s in 4:
		season_fixed = s
		c["warmth"] = 80.0
		c["shelter_timer"] = 10.0
		_tick_warmth(1, c, camp, 1.0)
		nights.append("%.2f" % (80.0 - c["warmth"]))
	time_of_day = 12.0
	season_fixed = 0
	c["warmth"] = 100.0
	print("TEST cold a second: %s; a night in the meadows by season %s" % ["; ".join(lines), nights])

	# Compare the same emitter and sky under different seasons and light.
	_update_sky()
	var noon := env.fog_sun_scatter
	time_of_day = 6.25
	_update_sky()
	var scatter := env.fog_sun_scatter > noon
	var petals := fall_season == 0 and leaf_fall.amount_ratio < 1.0
	season_fixed = 2
	time_of_day = 12.0
	_update_sky()
	var leaves := fall_season == 2 and is_equal_approx(leaf_fall.amount_ratio, 1.0)
	season_fixed = 0
	_update_sky()
	print("TEST weather art: petals=%s leaves=%s scatter=%s" % [petals, leaves, scatter])
	# Two fires, one with a floor built over it.
	player.global_position = camp + Vector3(0.0, 0.6, 3.0)
	request("test_set", {"Wood": 10, "Stone": 6})
	await get_tree().create_timer(0.3).timeout
	var spots: Array = [camp + Vector3(-3.0, 0.0, 0.0), camp + Vector3(3.0, 0.0, 0.0)]
	var ids: Array = []
	for at in spots:
		at.y = terrain.height_at(at.x, at.z)
		request_place("campfire", at, 0.0)
		ids.append(next_structure_id - 1)
	var lid: int = next_structure_id
	next_structure_id += 1
	cl_structure_add.rpc(lid, "floor", structures[ids[1]].position + Vector3(0.0, 3.0, 0.0), 0.0, 1)
	await get_tree().create_timer(0.4).timeout
	var roofs: Array = [_roofed(structures[ids[0]].position), _roofed(structures[ids[1]].position)]
	weather = W_STORM
	settle_weather()
	var rounds := 0
	while structures[ids[0]].lit and rounds < 40:
		_douse()
		rounds += 1
	for i in 20:
		_douse()
	var open_fire = structures[ids[0]]
	print("TEST storm: roof over them %s; the open fire lit=%s after %s, the roofed one lit=%s; fire near the open one=%s near the roofed one=%s; prompt '%s'" % [roofs, open_fire.lit, "a few tries" if rounds < 40 else "forty tries", structures[ids[1]].lit, near_fire(open_fire.position, 2.0), near_fire(structures[ids[1]].position, 2.0), open_fire.prompt_text()])
	if shot_path != "":
		player.look_at_point(open_fire.position + Vector3(0.0, 0.4, 0.0))
		await get_tree().create_timer(2.5).timeout
		_test_capture(shot_path.replace(".png", "-storm.png"))
	var said: Array = []
	request("light", ids[0])
	await get_tree().create_timer(0.2).timeout
	said.append(player.message)
	weather = W_CLEAR
	settle_weather()
	request("light", ids[0])
	await get_tree().create_timer(0.2).timeout
	said.append(player.message)
	request("test_set", {"Wood": 3})
	await get_tree().create_timer(0.2).timeout
	request("light", ids[0])
	await get_tree().create_timer(0.2).timeout
	said.append(player.message)
	print("TEST relit: in the storm '%s'; with no wood '%s'; with wood '%s' lit=%s wood left %d" % [said[0], said[1], said[2], open_fire.lit, player.count("Wood")])

	weather = W_FOG
	settle_weather()
	print("TEST fog: animals see %d%% as far; in clear weather %d%%" % [roundi(sight_scale() * 100.0), 100])
	if shot_path != "":
		await get_tree().create_timer(2.0).timeout
		_test_capture(shot_path.replace(".png", "-fog.png"))
		# Winter in the red hills, with snow coming down.
		season_fixed = 3
		weather = W_RAIN
		player.global_position = hills + Vector3(0.0, 1.0, 0.0)
		settle_weather()
		await get_tree().create_timer(5.0).timeout
		_test_capture(shot_path)
		weather = W_STORM
		settle_weather()
		await get_tree().create_timer(4.0).timeout
		_test_capture(shot_path.replace(".png", "-blizzard.png"))
	get_tree().quit()


## `--test-chart`: the map uncovers as the player goes, and shows their
## bed, the bag they dropped, and markers of their own.
func _test_chart(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var c: Dictionary = _char(1)
	var home: Vector2i = Chart.cell(player.global_position.x, player.global_position.z, terrain.SIZE)
	var all: int = Chart.CELLS * Chart.CELLS
	var begun: int = Chart.count(chart)
	# Somewhere well away, in the second region.
	var far: Vector3 = places[5].position + Vector3(30.0, 0.0, 0.0)
	var there: Vector2i = Chart.cell(far.x, far.z, terrain.SIZE)
	var before: String = "home=%s there=%s" % [Chart.seen(chart, home.x, home.y), Chart.seen(chart, there.x, there.y)]
	player.global_position = Vector3(far.x, terrain.height_at(far.x, far.z) + 1.0, far.z)
	await get_tree().create_timer(1.4).timeout
	print("TEST uncover: squares %d m wide; at the start %d of %d seen, %s; after going there: there=%s on the server=%s, %d more seen; versions agree=%s" % [roundi(terrain.SIZE / Chart.CELLS), begun, all, before, Chart.seen(chart, there.x, there.y), Chart.seen(c["chart"], there.x, there.y), Chart.count(chart) - begun, Chart.count(chart) == Chart.count(c["chart"])])
	# Markers: named, trimmed, counted, and taken off.
	request("mark", ["  The good fishing  ", far.x, far.z])
	request("mark", ["A name that is far too long to fit on any map", far.x + 200.0, far.z])
	request("mark", ["", far.x, far.z + 200.0])
	request("mark", ["Off the edge", terrain.SIZE, 0.0])
	await get_tree().create_timer(0.3).timeout
	var named: Array = marks.map(func(mark): return mark[0])
	for i in Balance.MAP_MARKS:
		request("mark", ["More", 10.0 * i, 0.0])
	await get_tree().create_timer(0.3).timeout
	var full: String = "%d message='%s'" % [marks.size(), player.message]
	request("unmark", 1)
	request("unmark", 99)
	await get_tree().create_timer(0.3).timeout
	print("TEST marks: %s; filled to %s; one taken off: %d, second is now '%s'" % [named, full, marks.size(), marks[1][0]])
	for i in range(marks.size() - 1, 1, -1):
		request("unmark", i)
	# A bed, and the bag left by dying.
	var camp: Vector3 = _test_camp()
	player.global_position = camp + Vector3(0.0, 0.6, 3.0)
	request("test_set", {"Wood": 20, "Fiber": 10, "Hide": 4, "Stone": 9})
	await get_tree().create_timer(0.4).timeout
	var no_bed: bool = wake_bed
	request_place("bed", camp, 0.0)
	await get_tree().create_timer(0.4).timeout
	var bed: String = "before=%s after=%s at the bed=%s" % [no_bed, wake_bed, Vector2(wake.x - camp.x, wake.z - camp.z).length() < 0.1]
	var fell: Vector3 = _test_inland(camp, 60.0) + camp
	player.global_position = Vector3(fell.x, terrain.height_at(fell.x, fell.z) + 0.6, fell.z)
	await get_tree().create_timer(0.4).timeout
	request("test_die")
	await get_tree().create_timer(0.7).timeout
	var own: Array = bags.values().filter(func(bag): return bag.label == "%s's bag" % player_names[1])
	print("TEST bed and bag: bed %s; bags of mine on the map %d, %d m from where I woke" % [bed, own.size(), roundi(own[0].position.distance_to(player.global_position)) if own.size() > 0 else -1])
	hud.civ.toggle_map()
	await get_tree().create_timer(0.6).timeout
	if shot_path != "":
		_test_capture(shot_path)
	var view = hud.civ.map_view
	var point: Vector2 = view.spot(player.global_position.x, player.global_position.z)
	var under: Vector2 = view.part_at(point)
	for i in 3:
		view.zoom_at(point, true)
	var same: bool = view.part_at(point).distance_to(under) < 0.001 and view.spot(player.global_position.x, player.global_position.z).distance_to(point) < 1.0
	var corner: Vector2 = view.part_at(Vector2.ZERO)
	var near: float = view.zoom
	# Navigate to the dropped bag after zooming. No saved mark is created.
	var original_marks := marks.duplicate(true)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.shift_pressed = true
	click.position = view.spot(own[0].position.x, own[0].position.z)
	click.pressed = true
	view._gui_input(click)
	click.pressed = false
	view._gui_input(click)
	var bag_target: bool = view.destination_name == "Your bag" and view.destination.distance_to(Vector2(own[0].position.x, own[0].position.z)) < 0.1
	var east: Vector2 = view.destination - Vector2.RIGHT * 20.0
	var turning: bool = view.bearing(east, 0.0).is_equal_approx(Vector2.RIGHT) and view.bearing(east, -PI / 2.0).is_equal_approx(Vector2.UP)
	await get_tree().create_timer(0.4).timeout
	if shot_path != "":
		_test_capture(shot_path.replace(".png", "-near.png"))
	var was: Vector2 = view.centre
	view.slide(Vector2(40.0, 0.0))
	var slid: float = (was.x - view.centre.x) * view.size.x * view.zoom
	view.slide(Vector2(100000.0, 100000.0))
	var edge: Vector2 = view.centre
	for i in 3:
		view.zoom_at(point, false)
	print("TEST map near: drawn %.0f times; the place under the pointer stayed=%s; the corner is inside=%s; slid %.0f of 40; at the edge the middle is %.3f, %.3f; back out %.0f times at %.2f, %.2f" % [near, same, corner.x >= 0.0 and corner.y >= 0.0 and corner.x <= 1.0, slid, edge.x, edge.y, view.zoom, view.centre.x, view.centre.y])
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = view.spot(marks[0][1], marks[0][2])
	view._gui_input(click)
	var cleared: bool = view.destination_name.is_empty() and marks == original_marks
	view.guide_to(view.spot(towns[0].position.x, towns[0].position.z))
	var selected: bool = view.destination_name == towns[0].town_name
	hud.civ.toggle_map()
	await get_tree().create_timer(0.4).timeout
	var shown: bool = hud.guide.visible and hud.guide_name.text == towns[0].town_name
	if shot_path != "":
		_test_capture(shot_path.replace(".png", "-guide.png"))
	view.destination = Vector2(player.global_position.x, player.global_position.z)
	hud._update_guide()
	var arrived: bool = view.destination_name.is_empty() and not hud.guide.visible
	print("TEST navigation: bag=%s turning=%s cleared=%s town=%s hud=%s arrived=%s" % [bag_target, turning, cleared, selected, shown, arrived])
	var hollow = moonfall_site()
	var toward := Vector3(0, 0, 7).rotated(Vector3.UP, hollow.rotation.y)
	_test_go(hollow.position + toward)
	player.look_at_point(hollow.cache.global_position + Vector3.UP)
	await get_tree().create_timer(1.5).timeout
	player.look_at_point(hollow.cache.global_position + Vector3.UP)
	await get_tree().create_timer(0.3).timeout
	if shot_path != "":
		_test_capture(shot_path.replace(".png", "-moonfall.png"))
	var sensed: bool = hud.guide.visible and hud.guide_name.text == "Search the strongbox" and view.destination_name.is_empty()
	view.destination_name = "Camp"
	view.destination = Vector2(player.position.x + 30.0, player.position.z)
	hud._update_guide()
	var preferred: bool = hud.guide_name.text == "Camp"
	view.destination_name = ""
	var chest: Vector3 = hollow.cache.global_position
	_test_go(chest + toward.normalized())
	request("moonfall", hollow.title)
	var locked: bool = not c.has("moonfall_day")
	request("search", hollow.title)
	hud.close_menu()
	var coins: int = player.count("Coins")
	var gems: int = player.count("Glowcap")
	_test_go(chest + toward * 2.0)
	request("moonfall", hollow.title)
	hud._update_guide()
	var resumed: bool = hud.guide.visible and hud.guide_name.text == "Moonfall"
	var far_denied: bool = not c.has("moonfall_day")
	_test_go(chest + toward.normalized())
	request("moonfall", hollow.title)
	request("moonfall", hollow.title)
	hud._update_guide()
	print("TEST shard guide: sensed=%s preferred=%s resumed=%s cleared=%s" % [sensed, preferred, resumed, not hud.guide.visible])
	var once: bool = player.count("Coins") == coins + 8 * hollow.tier and player.count("Glowcap") == gems + 1 and c.get("moonfall_day") == day and not hollow.moonfall
	day += 1
	_refresh_moonfall()
	var rotated: bool = moonfall_site() != hollow and moonfall_site().moonfall and not hollow.moonfall
	print("TEST Moonfall: locked=%s distance=%s once=%s rotated=%s" % [locked, far_denied, once, rotated])
	await _test_vaults(shot_path)
	_test_island_events()
	_test_expeditions()
	get_tree().quit()


func _test_expeditions() -> void:
	var c: Dictionary = _char(1)
	request("test_set", {"Stone Pickaxe":1})
	var completed := 0
	var blocked := true
	var dive := true
	var rides := true
	var map_ok := true
	var seen := {}
	var view = hud.civ.map_view
	for path in atlas.routes:
		var tier: int = path.tier
		var use := func(key: String):
			player.global_position = path.points[key] + Vector3.BACK * 1.5
			atlas.tick(0.21)
			request("expedition", [tier, key])
		var mark: Vector3 = path.points.chart
		view.guide_to(view.spot(mark.x, mark.z))
		map_ok = map_ok and view.destination_name == atlas.map_name(path)
		blocked = blocked and not _judge_move(1, path.rooms.cave.position) and not _judge_move(1, path.rooms.nest.position)
		use.call("falls")
		blocked = blocked and not atlas.visits.has(1)
		use.call("chart")
		request("expedition", [tier, "falls"])
		blocked = blocked and not atlas.visits.has(1)
		use.call("falls")
		if atlas.local_area != "cave":
			print("TEST failed grotto ", tier, path.points)
			continue
		use.call("altar")
		blocked = blocked and atlas.progress[tier] == 1 and not atlas.visits[1].area == "wreck"
		var goal: int = atlas.TARGET[tier]
		seen[goal] = true
		for lever in ["left","right","middle"]:
			var bit: int = {"left":1,"right":2,"middle":4}[lever]
			if (atlas.lamps ^ goal) & bit:
				use.call(lever)
		use.call("altar")
		use.call("exit")
		use.call("bell")
		if atlas.local_area != "wreck":
			print("TEST failed dive ", tier, atlas.progress)
			continue
		atlas.tick(18.0)
		dive = dive and atlas.oxygen < 23
		use.call("air")
		dive = dive and atlas.oxygen == 40
		atlas.tick(41.0)
		dive = dive and atlas.local_area == "" and not atlas.visits.has(1)
		use.call("bell")
		use.call("log")
		use.call("surface")
		use.call("dig")
		var coins: int = player.count("Coins")
		use.call("dig")
		blocked = blocked and player.count("Coins") == coins
		c.stamina = 1.0
		use.call("climb")
		blocked = blocked and not atlas.trips.has(1)
		c.stamina = 100.0
		c.blocking = false
		for action in ["climb","glide","fly","descend"]:
			if action == "descend":
				use.call("finish")
				use.call("finish")
				if atlas.progress[tier] == 5 and player.count("Coins") == coins + 100 * tier and c.stamina == 40:
					completed += 1
			use.call(action)
			if not atlas.trips.has(1):
				rides = false
				print("TEST failed ride ", tier, action)
				break
			var trip: Dictionary = atlas.trips[1]
			rides = rides and not _judge_move(1, trip.to)
			atlas.ride_frame(2.0)
			rides = rides and player.global_position.distance_to(trip.to) > 1
			atlas.tick(7.0)
			rides = rides and atlas.local_trip.is_empty() and player.global_position.distance_to(trip.to) < 0.1
	print("TEST expeditions: regions=%d puzzles=%d blocked=%s diving=%s rides=%s map=%s" % [completed, seen.size(), blocked, dive, rides, map_ok])


func _test_island_events() -> void:
	var c: Dictionary = _char(1)
	var checked := 0
	var guards := true
	var route := true
	var pulse := true
	var view = hud.civ.map_view
	for i in events.NAMES.size():
		day = 8 + i
		time_of_day = 6.1
		events.step(self, 0.2)
		request("test_set", {"Coins": 100, "Fiber": 6, "Star Sword": 1})
		c.health = 100.0
		c.stamina = 100.0
		c.next_swing = 0
		c.blocking = false
		c.held = "Star Sword"
		var cmd := events.action()
		events.use(self, 1, c, events.point + Vector3.RIGHT * 50, cmd)
		guards = guards and events.progress == 0 and events.claimed < day
		view.guide_to(view.spot(events.point.x, events.point.z))
		route = route and view.tracking_day == day and events.point.y > terrain.water_level
		player.global_position = events.point
		events.step(self, 0.01)
		request("island", [day - 1, 0, events.offer()])
		request("island", [day, null, "bad"])
		guards = guards and events.progress == 0 and events.claimed < day
		match i:
			events.STARS:
				request("island", cmd)
				guards = guards and events.claimed < day
				request("test_set", {"Stone Pickaxe": 1})
				player._interact()
				guards = guards and player.count("Star Ore") == 3 and player.condition("Stone Pickaxe") < 1.0
			events.CARAVAN, events.HERD:
				route = route and terrain.region_at(events.origin.x, events.origin.z) != terrain.region_at(events.end.x, events.end.z)
				if i == events.CARAVAN:
					player._primary()
					guards = guards and player.count("Coins") == 100
					time_of_day = 12.1
					events.step(self, 0.2)
					player.global_position = events.point
					request("island", cmd)
					guards = guards and player.count("Coins") == 100
					request("island", events.action())
					guards = guards and player.count("Coins") == 100 - events.PRICE[events.offer()]
				else:
					for frame in 12:
						events.step(self, 0.01)
					route = route and events.display.herd.size() == 12
					for t in [6.1, 6.1, 7.4, 8.7]:
						time_of_day = t
						events.step(self, 0.2)
						player.global_position = events.point
						request("island", events.action())
						if t == 6.1:
							guards = guards and c.migration.count == 1
			events.RUINS, events.FOREST:
				for n in 3:
					player.global_position = events.point
					request("island", events.action())
					request("island", cmd)
					guards = guards and events.progress == n + 1
				if i == events.FOREST:
					guards = guards and player.count("Fiber") == 0
			events.PIRATES, events.ECLIPSE:
				combat.dodges.erase(1)
				time_of_day = 6.25
				events.step(self, 0.2)
				pulse = pulse and events.warning
				time_of_day = 6.31
				events.step(self, 0.2)
				pulse = pulse and c.health < 100.0
				c.next_swing = 0
				player.swing_timer = 0.0
				player._primary()
				var first := events.progress
				request("island", events.action())
				guards = guards and first > 0 and events.progress == first
				for swing in 22:
					if not events.fight():
						break
					c.next_swing = 0
					c.stamina = 100.0
					request("island", events.action())
		var inv: Dictionary = c.inventory.duplicate()
		request("island", events.action())
		if events.claimed == day and c.inventory == inv:
			checked += 1
	day = 18
	time_of_day = 20.0
	events.step(self, 0.2)
	var red := events.blood
	day += 1
	time_of_day = 2.0
	events.step(self, 0.2)
	red = red and events.blood
	time_of_day = 6.0
	events.step(self, 0.2)
	print("TEST island: events=%d guards=%s route=%s shockwave=%s blood=%s" % [checked, guards, route, pulse, red and not events.blood])


func _test_vaults(shot_path: String) -> void:
	var c: Dictionary = _char(1)
	request("test_set", {"Iron Sword": 1})
	for vault in vaults:
		var i: int = vault.number
		var door: Vector3 = vault.nodes["enter"].global_position
		var entry: Vector3 = door + Vector3(0, -0.7, 1.3).rotated(Vector3.UP, vault.hollow.rotation.y)
		player.global_position = entry
		if not vault.hollow.title in c["found"]:
			request("vault", [i, "enter"])
			if vault.trials.has(1):
				print("TEST locked vault entered")
				return
			player.global_position = vault.hollow.cache.global_position + Vector3.UP
			request("search", vault.hollow.title)
			hud.close_menu()
		player.global_position = vault.outside + Vector3.RIGHT * 15
		request("vault", [i, "enter"])
		var denied: bool = not vault.trials.has(1) and not _judge_move(1, vault.position)
		player.global_position = entry
		player.look_at_point(door)
		player._interact()
		if not vault.trials.has(1):
			print("TEST vault entrance failed ", i, " ", player.message)
			return
		await get_tree().create_timer(1.0).timeout
		var previous_strict: bool = strict_moves
		strict_moves = true
		_sort_players()
		var landed: bool = vault.contains(player.global_position) and player.is_on_floor() and _judge_move(1, player.global_position) and nearest_player(vault.position + Vector3.UP * 12)["id"] == 0
		strict_moves = previous_strict
		if shot_path != "":
			_test_capture(shot_path.replace(".png", "-vault%d.png" % i))
		var t: Dictionary = vault.trials[1]
		var order: Array = vault.ORDER[i]
		request("vault", [i, str(order[0])])
		var safe: bool = t["step"] == 0
		for rune in [order[0], order[2], order[0], order[1], order[2]]:
			var mark: Vector3 = vault.nodes[str(rune)].global_position
			player.global_position = mark + Vector3(0, -0.9, 1.4)
			player.look_at_point(mark)
			player._interact()
		await get_tree().physics_frame
		await get_tree().physics_frame
		var solved: bool = safe and t["step"] == 3 and t["hp"] == 0 and vault.opened == 1
		var crossing := func(z: float) -> bool:
			var from := Transform3D(Basis.IDENTITY, vault.position + Vector3(0, 0.15, z + 1.6))
			return not player.test_move(from, Vector3(0, 0, -3.2))
		var first: bool = crossing.call(24) and not crossing.call(11) and not _judge_move(1, vault.position)
		vault.trials[-99] = {"step": 0}
		var separate: bool = not vault.admits(-99, vault.position + Vector3(0, 0, 17))
		vault.trials.erase(-99)
		player.global_position = vault.position + Vector3(0, 0.1, 23.5)
		player.look_at_point(vault.position + Vector3(0, 0.55, 14))
		await get_tree().create_timer(0.35).timeout
		if shot_path != "":
			_test_capture(shot_path.replace(".png", "-gallery%d.png" % i))
		var touch := func(n: int) -> void:
			var point: Vector3 = vault.nodes["trial" + str(n)].global_position
			player.global_position = point + Vector3(0, -1.0, 1.65)
			player.look_at_point(point)
			player._interact()
		var retry := false
		if i == 0:
			touch.call(0)
			touch.call(0)
			retry = t["mask"] == 1
			vault.tick(7.5)
			retry = retry and t["mask"] == 0 and vault.opened == 1
			for n in [0, 1, 2]:
				touch.call(n)
		else:
			touch.call(1)
			retry = t["mask"] == 5 and vault.opened == 1
			touch.call(1)
			touch.call(0)
			touch.call(2)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var second: bool = crossing.call(11) and t["step"] == 4 and t["hp"] == 0 and vault.opened == 2
		player.global_position = vault.position + Vector3(0, 0.1, 7)
		player.look_at_point(vault.position + Vector3(0, 1.6, -5))
		vault.tick(0.01)
		solved = solved and t["step"] == 5 and t["hp"] == vault.HEALTH[i]
		print("TEST gates %d: first=%s private=%s retry=%s second=%s" % [i, first, separate, retry, second])
		if shot_path != "":
			await get_tree().create_timer(0.25).timeout
			_test_capture(shot_path.replace(".png", "-guardian%d.png" % i))
		var centre: Vector3 = vault.position + vault.BOSS
		player.global_position = centre + Vector3(0, 0.1, 6)
		request("vault", [i, "strike"])
		var distant: bool = t["hp"] == vault.HEALTH[i]
		c["health"] = 100.0
		vault.tick(4.0)
		var warned: bool = vault.pulse.visible
		vault.tick(1.2)
		var avoided: bool = c["health"] == 100.0
		player.global_position = centre + Vector3(0, 0.1, 2.7)
		c["pos"] = player.global_position
		player.look_at_point(centre + Vector3.UP * 1.8)
		vault.tick(4.0)
		vault.tick(1.2)
		var hurt: bool = c["health"] < 100.0
		if i == 1:
			var full: float = t["hp"]
			t["hp"] = full * 0.4
			player.global_position = centre + Vector3(0, 0.1, 1.7)
			var previous: float = c["health"]
			vault.tick(4.0)
			hurt = hurt and vault.inner
			vault.tick(1.2)
			hurt = hurt and c["health"] == previous
			t["hp"] = full
			player.global_position = centre + Vector3(0, 0.1, 2.7)
		var item: String = vault.TREASURE[i]
		for n in 20:
			if t["hp"] <= 0:
				break
			c["next_swing"] = 0
			c["stamina"] = 100.0
			player.swing_timer = 0
			player._primary()
			var hp: float = t["hp"]
			request("vault", [i, "strike"])
			distant = distant and hp == t["hp"]
		var won: bool = t["hp"] <= 0 and player.count(item) == 1 and c.get("vault_day_" + str(i)) == day
		var caps: int = player.count("Glowcap")
		var relic := "Choir Locket" if i == 0 else "Ashen Seal"
		var gem := "Tide Opal" if i == 0 else "Sun Ruby"
		var threads: int = player.count("Star Filament")
		won = won and threads > 0 and player.count(gem) == 1 and player.count(relic) == 1
		for repeat_day in [day, day + 1]:
			day = repeat_day
			t["hp"] = 1.0
			c["next_swing"] = 0
			c["stamina"] = 100.0
			request("vault", [i, "strike"])
		won = won and player.count(gem) == 2 and player.count(relic) == 1 and player.count("Star Filament") == threads + 1
		won = won and player.count(item) == 1 and player.count("Glowcap") == caps + i + 1 and Items.mend_price(item, 1) > 0
		request("hold", item)
		await get_tree().process_frame
		player.global_position = vault.position + Vector3(0, 0.1, 31)
		player.look_at_point(vault.nodes["leave"].global_position)
		player._interact()
		var left: bool = player.global_position.is_equal_approx(vault.outside) and not vault.trials.has(1)
		print("TEST vault %d: denied=%s landed=%s solved=%s range=%s pulse=%s won=%s returned=%s" % [i, denied, landed, solved, distant, warned and avoided and hurt, won, left])


## `--test-gather`: what grows or lies in one region only, and what it is
## good for.
func _test_gather(shot_path: String) -> void:
	var clusters_ok := ResourceScript._berry_bunch().surface_get_array_index_len(0) > 0
	for variety in ["", "Mushrooms", "Glowcap", "Rimeberry", "Fireroot", "Cinderbloom", "Moorflax", "Frostbloom"]:
		var plant := ResourceScript.new()
		var local_rng := RandomNumberGenerator.new()
		local_rng.seed = 811
		plant.setup(ResourceScript.Kind.BUSH, local_rng, 4.0, 1, variety)
		plant.cull_beyond(RESOURCE_VIEW_DISTANCE)
		var groups := 2 if variety in ["Mushrooms", "Glowcap"] else 1
		clusters_ok = clusters_ok and plant.berries.get_child_count() == groups
		for cluster in plant.berries.get_children():
			clusters_ok = clusters_ok and cluster is MultiMeshInstance3D and cluster.multimesh.instance_count == 12 and cluster.visibility_range_end == RESOURCE_VIEW_DISTANCE
			clusters_ok = clusters_ok and cluster.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plant.set_stock(0, false)
		clusters_ok = clusters_ok and not plant.berries.visible
		plant.set_stock(1, false)
		clusters_ok = clusters_ok and plant.berries.visible
		plant.free()
	print("TEST crop clusters: %s" % clusters_ok)
	await get_tree().create_timer(2.0).timeout
	# Every third piece of the map: what is where.
	var where := {}
	var first := {}
	var shares: Array = [0, 0, 0, 0]
	for piece in range(0, terrain.PIECES * terrain.PIECES, 3):
		for record in field.in_piece(piece):
			var region: int = terrain.region_at(record["pos"].x, record["pos"].z)
			if record["kind"] == ResourceScript.Kind.BUSH and region > 1:
				shares[0] += 1
				shares[1] += 1 if record["special"] != "" else 0
			if record["kind"] == ResourceScript.Kind.ROCK and record["tier"] == 1 and region in [2, 3, 4]:
				shares[2] += 1
				shares[3] += 1 if record["special"] != "" else 0
			if record["special"] == "":
				continue
			if not where.has(record["special"]):
				where[record["special"]] = []
			# One on dry ground well above the water, to walk up to.
			if not first.has(record["special"]) and record["pos"].y > 3.0:
				first[record["special"]] = record
			if region not in where[record["special"]]:
				where[record["special"]].append(region)
	var names: Array = where.keys()
	names.sort()
	var found: Array = []
	for item in names:
		found.append("%s in %s" % [item, where[item]])
	print("TEST only there: %s; of bushes outside the first region %d%%, of plain rocks in the middle three %d%%" % ["; ".join(found), roundi(100.0 * shares[1] / maxi(shares[0], 1)), roundi(100.0 * shares[3] / maxi(shares[2], 1))])
	# Pick one of each, bare handed, then a rock with a pickaxe.
	time_of_day = 12.0
	request("test_set", {})
	var got: Array = []
	for item in names:
		var record: Dictionary = first[item]
		if shot_path != "":
			var eye: Vector3 = record["pos"] + Vector3(3.2, 0.0, 0.0)
			eye.y = terrain.height_at(eye.x, eye.z) + 1.0
			player.global_position = eye
			await get_tree().create_timer(1.5).timeout
			player.global_position = eye
			player.look_at_point(record["pos"] + Vector3(0.0, 0.5, 0.0))
			await get_tree().create_timer(0.8).timeout
			_test_capture(shot_path.replace(".png", "-%s.png" % item.to_lower()))
		await _test_swing(record, 1)
		var prompt: String = nodes[record["id"]].prompt_text().replace("\n", " / ") if nodes.has(record["id"]) else "out of view"
		got.append("%s=%d" % [item, player.count(item)])
		if item in ["Flint", "Mushrooms"]:
			got.append("prompt '%s'" % prompt)
	request("test_set", {"Stone Pickaxe": 1})
	await _test_swing(first["Coal"], 1)
	print("TEST picked: %s; coal with a pickaxe=%d; berries=%d stone=%d" % [", ".join(got), player.count("Coal"), player.count("Berries"), player.count("Stone")])
	# What they are good for.
	var camp: Vector3 = _test_camp()
	player.global_position = camp + Vector3(0.0, 0.6, 3.0)
	request("test_set", {"Wood": 40, "Stone": 40, "Fiber": 20, "Copper Ore": 4, "Coal": 1, "Flint": 1, "Raw Meat": 1, "Salt": 1, "Mushrooms": 3, "Berries": 5, "Cooked Meat": 1, "Fireroot": 2, "Frostbloom": 2, "Moorflax": 2})
	await get_tree().create_timer(0.3).timeout
	request_place("furnace", camp, 0.0)
	request_place("campfire", camp + Vector3(3.0, terrain.height_at(camp.x + 3.0, camp.z) - camp.y, 0.0), 0.0)
	await get_tree().create_timer(0.4).timeout
	request("craft", _recipe("Copper Bar"))
	request("craft", _recipe("Copper Bar"))
	request("craft", _recipe("Arrow"))
	request("craft", _recipe("Arrow"))
	for dish in ["Salted Meat", "Mushroom Soup", "Fireroot Stew", "Bloom Tea", "Poultice"]:
		request("craft", _recipe(dish))
	await get_tree().create_timer(0.5).timeout
	var made: Array = []
	for item in ["Copper Bar", "Coal", "Arrow", "Flint", "Salted Meat", "Mushroom Soup", "Fireroot Stew", "Bloom Tea", "Poultice", "Berries"]:
		made.append("%s=%d" % [item, player.count(item)])
	print("TEST made: %s" % ", ".join(made))
	_char(1)["health"] = 10.0
	var hurt: int = roundi(_char(1)["health"])
	request("bandage")
	request("eat", "Fireroot Stew")
	await get_tree().create_timer(0.4).timeout
	print("TEST used: health %d to %d, poultices left %d; after the stew meal='%s' for %d s; worth %s; pictures missing %s" % [hurt, roundi(_char(1)["health"]), player.count("Poultice"), _char(1).get("meal", ""), roundi(_char(1).get("meal_left", 0.0)), [Items.value_of("Mushrooms"), Items.value_of("Coal"), Items.value_of("Frostbloom"), Items.value_of("Berries")], Items.ITEMS.keys().filter(func(item): return load("res://src/item_icon.gd").look(item)[0] == "dot")])
	if shot_path != "":
		hud.toggle_menu()
		await get_tree().create_timer(0.6).timeout
		_test_capture(shot_path)
	request("test_set", {"Berries": 4, "Squash": 1, "Cooked Trout": 1, "Mushrooms": 2, "Salt": 1, "Glowcap": 1, "Rimeberry": 2})
	for dish in ["Bramble Jam", "Delver Chowder", "Moonlace Tea"]:
		request("craft", _recipe(dish))
	var prepared: bool = player.count("Moonlace Tea") == 1 and player.count("Cooked Trout") == 0
	request("eat", "Bramble Jam")
	var bush: Dictionary = first["Mushrooms"]
	# A bush has one pick. On a normal seed drop the jam adds a second.
	_set_stock(bush["id"], 1)
	_char(1)["foraged"] = Balance.SEED_EVERY - 1
	await _test_swing(bush, 1)
	var seed_bonus: bool = player.count("Seeds") == 2
	request("eat", "Delver Chowder")
	var vein: Dictionary = first["Flint"]
	_set_stock(vein["id"], 2)
	await _test_swing(vein, 1)
	var plain: int = player.count("Flint")
	var early: bool = plain == ResourceScript.AMOUNT[ResourceScript.Kind.ROCK]
	await _test_swing(vein, 1)
	var rich: bool = player.count("Flint") == plain * 2 + Balance.LAST_CUT
	print("TEST provisions: brewed=%s early=%s seed=%s ore=%s" % [prepared, early, seed_bonus, rich])
	get_tree().quit()


## `--test-wilds`: a chest outside claimed land opens only for whoever built
## it, and one player can only build so much out there.
func _test_wilds() -> void:
	await get_tree().create_timer(2.0).timeout
	var camp: Vector3 = _test_camp()
	var me: String = peer_key[1]
	player.global_position = camp + Vector3(0.0, 0.6, 3.0)
	request("test_set", {"Wood": 60})
	await get_tree().create_timer(0.4).timeout
	request_place("chest", camp, 0.0)
	await get_tree().create_timer(0.4).timeout
	var chest = structures.values().filter(func(piece): return piece.kind == "chest")[0]
	request("chest_open", chest.id)
	request("chest_put", [chest.id, "Wood", 5])
	await get_tree().create_timer(0.4).timeout
	var mine: String = "title='%s' holds=%s" % [hud.chest_title.text, chest.items]
	hud.close_menu()
	# The same chest, built by somebody else.
	characters["someone else"] = {"name": "Brannoch", "civ": 0}
	chest.owner_key = "someone else"
	request("chest_open", chest.id)
	request("chest_take", [chest.id, "Wood", 5])
	await get_tree().create_timer(0.4).timeout
	var kept_out: String = "open=%s holds=%s message='%s'" % [hud.chest_panel.visible, chest.items, player.message]
	chest.items = {}
	request_remove(chest.id)
	await get_tree().create_timer(0.4).timeout
	print("TEST chest owner: mine: %s; another's: %s; taking it apart empty: there=%s message='%s'" % [mine, kept_out, structures.has(chest.id), player.message])
	# Somebody of the same civilization may open it.
	characters["someone else"]["civ"] = 7
	_char(1)["civ"] = 7
	request("chest_open", chest.id)
	await get_tree().create_timer(0.4).timeout
	print("TEST chest shared: open=%s title='%s'" % [hud.chest_panel.visible, hud.chest_title.text])
	hud.close_menu()
	_char(1)["civ"] = 0
	characters.erase("someone else")
	chest.owner_key = me
	# Room for two more pieces, and no more.
	var allowed: int = wild_limit(_char(1))
	wild_room = wild_built(me) + 2
	hud.chat_send("/room")
	await get_tree().create_timer(0.3).timeout
	var room_said: Array = [player.message]
	hud.toggle_menu()
	await get_tree().create_timer(0.3).timeout
	var menu_said: Array = [hud.build_hint.text]
	hud.toggle_menu()
	var said: Array = []
	for i in 3:
		var at := Vector3(camp.x + 3.0 + i * 1.5, 0.0, camp.z - 4.0)
		request_place("sign", Vector3(at.x, terrain.height_at(at.x, at.z), at.z), 0.0)
		await get_tree().create_timer(0.3).timeout
		said.append(player.message)
	hud.chat_send("/room")
	await get_tree().create_timer(0.3).timeout
	room_said.append(player.message)
	print("TEST room: before '%s'; when full '%s'" % room_said)
	hud.toggle_menu()
	await get_tree().create_timer(0.3).timeout
	menu_said.append(hud.build_hint.text)
	hud.toggle_menu()
	print("TEST room on the menu: before '%s'; when full '%s'" % menu_said)
	# The way in to a town's gate is kept clear of building.
	var gate: Vector3 = towns[0].position
	var ways: Array = []
	for off in [Vector3(0.0, 0.0, -30.0), Vector3(8.0, 0.0, -30.0), Vector3(0.0, 0.0, -50.0), Vector3(-40.0, 0.0, 3.0)]:
		ways.append(site_problem("campfire", gate + off, 0))
	print("TEST way in: at %s %s" % [towns[0].town_name, ways])
	var signs: Array = structures.values().filter(func(piece): return piece.kind == "sign")
	var stood: int = signs.size()
	var free: Vector3 = signs[0].position
	request_remove(signs[0].id)
	await get_tree().create_timer(0.3).timeout
	request_place("sign", free, 0.0)
	await get_tree().create_timer(0.3).timeout
	var again: int = structures.values().filter(func(piece): return piece.kind == "sign").size()
	wild_room = Balance.WILD_PIECES
	request("test_xp", {"Building": Skills.xp_for(11)})
	await get_tree().create_timer(0.3).timeout
	print("TEST wild limit: at level 1 %d; with room for two: signs=%d %s; one taken apart and built again: signs=%d built=%d; at level %d %d" % [allowed, stood, said, again, wild_built(me), Skills.level_of(player.skills, "Building"), wild_limit(_char(1))])
	get_tree().quit()


## `--test-meals`: the dishes are cooked at a fire, each helps in its own way
## for a while, one at a time, and the eat key leaves them alone.
func _test_meals(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var camp: Vector3 = _test_camp()
	player.global_position = camp + Vector3(0.0, 0.6, 3.0)
	request("test_set", {"Wood": 5, "Stone": 3, "Cooked Meat": 3, "Cooked Fish": 1, "Squash": 2, "Berries": 8})
	await get_tree().create_timer(0.4).timeout
	var made: Array = []
	var try_all := func() -> void:
		for i in Items.RECIPES.size():
			if Items.RECIPES[i]["item"] in ["Stew", "Fish Broth", "Baked Squash", "Hearty Roast"]:
				player.craft(i)
	try_all.call()
	await get_tree().create_timer(0.4).timeout
	var without_fire: int = player.count("Stew") + player.count("Fish Broth") + player.count("Baked Squash") + player.count("Hearty Roast")
	request_place("campfire", camp, 0.0)
	await get_tree().create_timer(0.4).timeout
	try_all.call()
	await get_tree().create_timer(0.5).timeout
	for dish in ["Stew", "Fish Broth", "Baked Squash", "Hearty Roast"]:
		made.append(player.count(dish))
	print("TEST cooked: without a fire %d; at one %s; left meat=%d squash=%d berries=%d" % [without_fire, made, player.count("Cooked Meat"), player.count("Squash"), player.count("Berries")])
	# The eat key takes plain food and leaves the dishes.
	player._eat()
	await get_tree().create_timer(0.4).timeout
	print("TEST eat key: berries=%d dishes=%d meal='%s'" % [player.count("Berries"), player.count("Stew") + player.count("Fish Broth") + player.count("Baked Squash") + player.count("Hearty Roast"), player.meal])
	# Away from the fire, at night: how fast the cold comes with and without stew.
	var c: Dictionary = _char(1)
	var out: Vector3 = _test_dry(camp, 40.0)
	out.y = terrain.height_at(out.x, out.z) + 0.6
	player.global_position = out
	request("test_time", 1.0)
	await get_tree().create_timer(0.5).timeout
	c["warmth"] = 100.0
	_tick_warmth(1, c, out, 10.0)
	var cold_plain: float = 100.0 - c["warmth"]
	player.use_item("Stew")
	await get_tree().create_timer(0.4).timeout
	c["warmth"] = 100.0
	_tick_warmth(1, c, out, 10.0)
	print("TEST stew: meal='%s' left=%d message='%s' cold in ten seconds %.1f, with stew %.1f" % [player.meal, roundi(player.meal_left), player.message, cold_plain, 100.0 - c["warmth"]])
	if shot_path != "":
		request("test_time", 12.0)
		await get_tree().create_timer(0.6).timeout
		_test_capture(shot_path)
	# Breath: two seconds of standing, with stew and then with baked squash.
	c["stamina"] = 0.0
	await get_tree().create_timer(2.0).timeout
	var back_plain: float = c["stamina"]
	player.use_item("Baked Squash")
	await get_tree().create_timer(0.4).timeout
	c["stamina"] = 0.0
	await get_tree().create_timer(2.0).timeout
	print("TEST baked squash: meal='%s' breath back in two seconds %.0f, before it %.0f, times %.2f" % [player.meal, c["stamina"], back_plain, c["stamina"] / maxf(back_plain, 0.1)])
	# A hearty roast is a dish for the legs too.
	player.use_item("Hearty Roast")
	await get_tree().create_timer(0.4).timeout
	print("TEST hearty roast: meal='%s' breath back times %.2f; the server agrees=%s" % [player.meal, Items.breath_back(player.inventory, player.meal), c["meal"] == player.meal])
	# It wears off.
	c["meal_left"] = 0.5
	await get_tree().create_timer(1.2).timeout
	print("TEST worn off: meal='%s' breath back times %.2f message='%s'" % [player.meal, Items.breath_back({}, player.meal), player.message])
	# A table: plain food fills a quarter more beside it, and a dish helps
	# a quarter longer.
	request("test_set", {"Wood": 8, "Cooked Meat": 2, "Stew": 1, "Fish Broth": 1})
	await get_tree().create_timer(0.3).timeout
	c["hunger"] = 10.0
	request("eat", "Cooked Meat")
	await get_tree().create_timer(0.3).timeout
	var filled: int = roundi(c["hunger"] - 10.0)
	request_place("table", Vector3(out.x + 2.0, terrain.height_at(out.x + 2.0, out.z), out.z), 0.0)
	await get_tree().create_timer(0.3).timeout
	c["hunger"] = 10.0
	request("eat", "Cooked Meat")
	await get_tree().create_timer(0.3).timeout
	var at_table: String = "%d message='%s'" % [roundi(c["hunger"] - 10.0), player.message]
	player.use_item("Stew")
	await get_tree().create_timer(0.3).timeout
	print("TEST table: built=%s; cooked meat fills %d, at a table %s; stew there lasts %d: '%s'" % [near_structure("table", out, 5.0), filled, at_table, roundi(player.meal_left), player.message])
	# And dying ends it.
	player.use_item("Fish Broth")
	await get_tree().create_timer(0.4).timeout
	var before_death: String = player.meal
	c["health"] = 0.5
	c["hunger"] = 0.0
	await get_tree().create_timer(1.5).timeout
	print("TEST died: meal before='%s' after='%s'" % [before_death, player.meal])
	get_tree().quit()


## `--test-house`: stone walls, a window, a door that opens and locks,
## stairs, and a floor above.
func _test_house(shot_path: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var g: float = StructureScript.GRID
	# The most level spot near the camp: the foot of the stairs has to be
	# on the ground.
	var camp: Vector3 = _test_camp()
	var flattest: float = INF
	for dx in range(-18, 19, 3):
		for dz in range(-18, 19, 3):
			var at: Vector3 = _test_camp() + Vector3(dx, 0.0, dz)
			var low: float = INF
			var top: float = -INF
			for step in [Vector3.ZERO, Vector3(0.0, 0.0, 3.0), Vector3(0.0, 0.0, 6.0), Vector3(1.5, 0.0, 0.0), Vector3(-1.5, 0.0, 0.0), Vector3(0.0, 0.0, -3.0)]:
				var h: float = terrain.height_at(at.x + step.x, at.z + step.z)
				low = minf(low, h)
				top = maxf(top, h)
			if top - low < flattest and low > 1.8 and town_at(at, 14.0) == "":
				flattest = top - low
				camp = at
	camp.y = terrain.height_at(camp.x, camp.z)
	player.global_position = camp + Vector3(0.0, 0.8, 6.0)
	request("test_set", {"Wood": 60, "Stone": 40, "Fiber": 10, "Iron Bar": 3})
	await get_tree().create_timer(0.4).timeout
	var west := Vector3(-1.0, 0.0, 0.0)
	var first: Dictionary = snap_piece("floor", camp, Vector3(0.0, 0.0, -1.0), false, Vector3.UP, 0.0, 0)
	var p: Vector3 = first["pos"]
	request_place("floor", p, 0.0)
	await get_tree().create_timer(0.3).timeout
	# A new builder has wood and nothing else: stone is refused, by the
	# game and by the server, and the wheel passes over it.
	var early: Dictionary = snap_piece("stonewall", p + Vector3(-1.3, 0.0, 0.1), west, true, Vector3.UP, 0.0, 0)
	request_place("stonewall", early["pos"], early["yaw"])
	player.start_building("wall")
	player._cycle_piece(1)
	var wheel: String = player.build_kind
	player._cycle_piece(1)
	wheel += ", " + player.build_kind
	player.stop_building()
	await get_tree().create_timer(0.3).timeout
	print("TEST skill: one floor gives %d; stone at level %d: ok=%s pieces=%d message=%s; wheel from wall: %s; levels: window %d door %d stairs %d stone %d iron door %d" % [player.skills.get("Building", 0), Skills.level_of(player.skills, "Building"), early["ok"], structures.size(), player.message, wheel, StructureScript.level_for("window"), StructureScript.level_for("door"), StructureScript.level_for("stairs"), StructureScript.level_for("stonewall"), StructureScript.level_for("irondoor")])
	request("test_xp", {"Building": 2000})
	await get_tree().create_timer(0.3).timeout
	request_place("stonewall", early["pos"], early["yaw"])
	await get_tree().create_timer(0.3).timeout
	var stone_xp: int = int(player.skills["Building"]) - 2001
	request_remove(occupied[_slot_key("wall", early["pos"])])
	await get_tree().create_timer(0.3).timeout
	# A stone wall aimed at the floor near its west edge.
	var wall: Dictionary = snap_piece("stonewall", p + Vector3(-1.3, 0.0, 0.1), west, true, Vector3.UP, 0.0, 0)
	request_place("stonewall", wall["pos"], wall["yaw"])
	request_place("window", p + Vector3(g * 0.5, 0.0, 0.0), PI * 0.5)
	request_place("stonedoorway", p + Vector3(0.0, 0.0, -g * 0.5), 0.0)
	await get_tree().create_timer(0.3).timeout
	print("TEST walls: stone wall on the west edge=%s ok=%s; pieces=%d; health wood %d stone %d iron door %d" % [wall["pos"].is_equal_approx(p + Vector3(-g * 0.5, 0.0, 0.0)), wall["ok"], structures.size(), StructureScript.PIECES["wall"]["health"], StructureScript.PIECES["stonewall"]["health"], StructureScript.PIECES["irondoor"]["health"]])
	# A door only where there is a doorway, and one to a doorway.
	var in_wall: String = fit_problem("door", wall["pos"], wall["yaw"])
	request_place("door", wall["pos"], wall["yaw"])
	request_place("door", p + Vector3(0.0, 0.0, -g * 0.5), 0.0)
	request_place("irondoor", p + Vector3(0.0, 0.0, -g * 0.5), 0.0)
	await get_tree().create_timer(0.3).timeout
	var doors: Array = structures.values().filter(func(piece): return piece.kind in StructureScript.DOORS)
	print("TEST door fits: in a wall: %s; doors=%d iron_bars_left=%d" % [in_wall, doors.size(), player.count("Iron Bar")])
	var door = doors[0]
	# The floor above: aimed high at the inside of the west wall.
	var above: Dictionary = snap_piece("floor", p + Vector3(-1.4, 2.5, 0.0), west, true, Vector3(1.0, 0.0, 0.0), 0.0, 0)
	var nowhere: Dictionary = snap_piece("floor", p + Vector3(6.0, 2.5, 0.0), Vector3(1.0, 0.0, 0.0), true, Vector3(-1.0, 0.0, 0.0), 0.0, 0)
	request_place("floor", above["pos"], 0.0)
	request_place("stairs", p + Vector3(0.0, 0.0, g), 0.0)
	await get_tree().create_timer(0.3).timeout
	print("TEST floor above: over the room=%s up=%.1f ok=%s; with nothing under it ok=%s: %s; over the stairs: %s" % [Vector2(above["pos"].x - p.x, above["pos"].z - p.z).length() < 0.01, above["pos"].y - p.y, above["ok"], nowhere["ok"], nowhere["why"], fit_problem("floor", p + Vector3(0.0, StructureScript.STOREY, g), 0.0)])
	# A wall up there, aimed at the upper floor, and a roof over it.
	var high: Dictionary = snap_piece("wall", p + Vector3(-1.2, 3.0, 0.1), west, true, Vector3.UP, 0.0, 0)
	request_place("wall", high["pos"], high["yaw"])
	request_place("roof", p + Vector3(0.0, StructureScript.STOREY, 0.0), 0.0)
	await get_tree().create_timer(0.3).timeout
	print("TEST wall above: up=%.1f ok=%s level_still=%s pieces=%d" % [high["pos"].y - p.y, high["ok"], is_equal_approx(build_level(p + Vector3(0.3, 0.0, 0.3)), p.y), structures.size()])
	# Walk up the stairs.
	player.global_position = p + Vector3(0.0, 0.4, g + 2.6)
	player.velocity = Vector3.ZERO
	player.look_at_point(player.global_position + Vector3(0.0, 1.6, -6.0))
	await get_tree().create_timer(0.5).timeout
	var foot: float = player.global_position.y
	player.driven = {"move": Vector2(0.0, -1.0), "sprint": false, "jump": false}
	await get_tree().create_timer(1.6).timeout
	player.driven = {}
	await get_tree().create_timer(0.5).timeout
	print("TEST stairs: climbed=%.1f over_the_room=%s on_floor=%s" % [player.global_position.y - foot, absf(player.global_position.z - p.z) < g * 0.5 and absf(player.global_position.x - p.x) < g * 0.5, player.is_on_floor()])
	# The door.
	player.global_position = p + Vector3(0.0, 0.4, -4.0)
	await get_tree().create_timer(0.4).timeout
	var shut_at: Vector3 = door.leaf_shape.position
	request("door", door.id)
	await get_tree().create_timer(0.3).timeout
	var opened: String = "open=%s moved=%.1f prompt=%s" % [door.open, door.leaf_shape.position.distance_to(shut_at), door.prompt_text()]
	if shot_path != "":
		player.global_position = p + Vector3(-4.0, 3.6, -6.5)
		player.look_at_point(p + Vector3(0.0, 2.6, 0.5))
		await get_tree().create_timer(0.6).timeout
		_test_capture(shot_path)
		player.global_position = p + Vector3(6.0, 3.6, 8.5)
		player.look_at_point(p + Vector3(0.0, 2.4, 1.0))
		await get_tree().create_timer(0.6).timeout
		_test_capture(shot_path.replace(".png", "-back.png"))
		player.global_position = p + Vector3(0.0, 0.4, -4.0)
		await get_tree().create_timer(0.3).timeout
	request("door", door.id)
	request("door_lock", door.id)
	await get_tree().create_timer(0.3).timeout
	print("TEST door: %s; then shut and locked: open=%s locked=%s message=%s" % [opened, door.open, door.locked, player.message])
	# To anyone but its builder it is locked, and stays so.
	door.owner_key = "someone else"
	request("door", door.id)
	await get_tree().create_timer(0.3).timeout
	var refused: String = player.message
	request("door_lock", door.id)
	await get_tree().create_timer(0.3).timeout
	print("TEST stranger: open=%s: %s; locked=%s: %s" % [door.open, refused, door.locked, player.message])
	# A doorway cannot be taken from round its door.
	door.owner_key = peer_key[1]
	var frame = structures[occupied[_slot_key("wall", door.position)]]
	request_remove(frame.id)
	await get_tree().create_timer(0.3).timeout
	print("TEST doorway: still_there=%s message=%s" % [structures.has(frame.id), player.message])
	# Ten days on, wood has weathered a quarter and stone a twentieth.
	var upper = structures[occupied[_slot_key("wall", high["pos"])]]
	var stone = structures[occupied[_slot_key("wall", wall["pos"])]]
	day += 10
	await get_tree().create_timer(0.3).timeout
	var wood: int = player.count("Wood")
	var before: String = "wood wall %.2f sound %d of %d costs %s stains %d; stone wall %.2f" % [upper.weathered(cal_day()), upper.sound(cal_day()), upper.max_health(), Items.cost_text(upper.mend_cost(cal_day())), upper.marks.filter(func(mark): return mark.visible).size(), stone.weathered(cal_day())]
	request("mend", upper.id)
	await get_tree().create_timer(0.3).timeout
	print("TEST weather: after 10 days %s; mended: %.2f wood_spent=%d stains %d message=%s" % [before, upper.weathered(cal_day()), wood - player.count("Wood"), upper.marks.filter(func(mark): return mark.visible).size(), player.message])
	# Thirty more: the door is as weathered as wood gets. Mended, it can be
	# rebuilt in iron where it hangs, and it stays locked.
	day += 30
	await get_tree().create_timer(0.3).timeout
	var worst: String = "door %.2f stains %d costs %s" % [door.weathered(cal_day()), door.marks.filter(func(mark): return mark.visible).size(), Items.cost_text(door.mend_cost(cal_day()))]
	var hung: Vector3 = door.position
	if shot_path != "":
		player.global_position = p + Vector3(-3.0, 1.0, -5.5)
		player.look_at_point(p + Vector3(-0.3, 1.5, -1.5))
		await get_tree().create_timer(0.6).timeout
		_test_capture(shot_path.replace(".png", "-worn.png"))
		player.global_position = p + Vector3(6.0, 3.6, 8.5)
		player.look_at_point(p + Vector3(0.0, 2.4, 1.0))
		await get_tree().create_timer(0.6).timeout
		_test_capture(shot_path.replace(".png", "-worn-back.png"))
		player.global_position = p + Vector3(0.0, 0.4, -4.0)
		await get_tree().create_timer(0.3).timeout
	request("mend", door.id)
	await get_tree().create_timer(0.3).timeout
	var bars: int = player.count("Iron Bar")
	wood = player.count("Wood")
	request("mend", door.id)
	await get_tree().create_timer(0.3).timeout
	var iron = structures[occupied[_slot_key("door", hung)]]
	print("TEST rebuilt: after 40 days %s; then it is %s locked=%s mine=%s iron_spent=%d wood_change=%d weathered=%.2f doors=%d" % [worst, iron.kind, iron.locked, iron.owner_key == peer_key[1], bars - player.count("Iron Bar"), player.count("Wood") - wood, iron.weathered(cal_day()), structures.values().filter(func(piece): return piece.kind in StructureScript.DOORS).size()])
	request("mend", stone.id)
	await get_tree().create_timer(0.3).timeout
	var stone_said: String = player.message
	request("mend", iron.id)
	await get_tree().create_timer(0.3).timeout
	print("TEST nothing to do: stone wall after 40 days %.2f: %s; the new iron door: %s" % [stone.weathered(cal_day()), stone_said, player.message])
	# A practised builder gets more back from taking a piece apart.
	wood = player.count("Wood")
	request_remove(occupied[_slot_key("wall", high["pos"])])
	await get_tree().create_timer(0.3).timeout
	var skilled: int = player.count("Wood") - wood
	var was: int = Skills.level_of(player.skills, "Building")
	request("test_xp", {"Building": 0})
	await get_tree().create_timer(0.3).timeout
	wood = player.count("Wood")
	request_remove(occupied[_slot_key("floor", above["pos"])])
	await get_tree().create_timer(0.3).timeout
	var floor_back: int = player.count("Wood") - wood
	# A sign: its builder writes on it, a stranger cannot.
	request_place("sign", Vector3(p.x + 3.0, terrain.height_at(p.x + 3.0, p.z - 5.0), p.z - 5.0), 0.0)
	await get_tree().create_timer(0.3).timeout
	var board = structures.values().filter(func(piece): return piece.kind == "sign")[0]
	request("sign", [board.id, "  Tools and\tnails, the long box by the door  "])
	await get_tree().create_timer(0.3).timeout
	var written: String = board.text
	board.owner_key = "someone else"
	request("sign", [board.id, "Mine now"])
	await get_tree().create_timer(0.3).timeout
	print("TEST sign: text='%s' shown='%s' letters=%d prompt=%s; a stranger: text='%s' message=%s" % [written, board.faces[1].text, written.length(), board.prompt_text(), board.text, player.message])
	if shot_path != "":
		player.global_position = board.position + Vector3(0.6, 0.6, -2.4)
		player.look_at_point(board.position + Vector3(0.0, 1.3, 0.0))
		await get_tree().create_timer(0.6).timeout
		_test_capture(shot_path.replace(".png", "-sign.png"))
	var worn := func() -> int:
		return structures.values().filter(func(piece): return piece.weathered(cal_day()) >= Balance.WEATHER_MEND_FROM and piece.position.distance_to(player.global_position) <= Balance.MEND_ALL_REACH).size()
	var worn_before: int = worn.call()
	request("test_set", {"Wood": 2})
	await get_tree().create_timer(0.3).timeout
	request("mend_all")
	await get_tree().create_timer(0.4).timeout
	var some: String = player.message
	var worn_between: int = worn.call()
	request("test_set", {"Wood": 400, "Stone": 400, "Iron Bar": 40})
	await get_tree().create_timer(0.3).timeout
	request("mend_all")
	await get_tree().create_timer(0.4).timeout
	var all_said: String = player.message
	request("mend_all")
	await get_tree().create_timer(0.4).timeout
	print("TEST mended all: %d weathered; with 2 wood '%s' leaving %d; with plenty '%s' leaving %d; again '%s'" % [worn_before, some, worn_between, all_said, worn.call(), player.message])
	print("TEST taking apart: a stone wall gave %d; wood back from a wall at level %d: %d; from a floor at level %d: %d" % [stone_xp, was, skilled, Skills.level_of(player.skills, "Building"), floor_back])
	# Whoever runs the world reads what is on the signs and blanks one; the
	# host of a game has the same through the talk box.
	var stood_at: Vector3 = player.global_position
	player.global_position = board.position + Vector3(0.6, 0.6, -2.4)
	await get_tree().create_timer(0.2).timeout
	var reports: Array = []
	for i in 2:
		hud.chat_send("/report a test")
		await get_tree().create_timer(0.3).timeout
		reports.append(player.message)
	reports.append(admin.command("reports"))
	var listed: String = admin.command("signs")
	hud._chat_entered("/admin wipe %d" % board.id)
	await get_tree().create_timer(0.3).timeout
	var wiped: String = player.message
	reports.append(admin.command("reports"))
	hud.chat_send("/report")
	await get_tree().create_timer(0.3).timeout
	reports.append(player.message)
	player.global_position = stood_at
	print("TEST report: '%s'; again '%s'; listed '%s'; once wiped '%s'; with nothing written '%s'" % reports)
	hud._chat_entered("/admin players")
	await get_tree().create_timer(0.2).timeout
	print("TEST signs: listed '%s'; wiped '%s' and it reads '%s'; again '%s'; players '%s'" % [listed.left(60), wiped.left(15), board.text, admin.command("wipe %d" % board.id).left(40), player.message])
	# A piece built after one was taken apart teaches nothing; the next does.
	_char(1)["unbuilt"] = 0
	var post := func(n: int) -> Vector3:
		return Vector3(p.x + 6.0 + n * 1.5, terrain.height_at(p.x + 6.0 + n * 1.5, p.z - 6.0), p.z - 6.0)
	var learnt: Array = []
	var known := func() -> int:
		return int(player.skills.get("Building", 0))
	var had_xp: int = known.call()
	request_place("sign", post.call(0), 0.0)
	await get_tree().create_timer(0.3).timeout
	learnt.append(known.call() - had_xp)
	request_remove(structures.values().filter(func(piece): return piece.kind == "sign" and piece != board)[0].id)
	await get_tree().create_timer(0.3).timeout
	had_xp = known.call()
	request_place("sign", post.call(1), 0.0)
	await get_tree().create_timer(0.3).timeout
	learnt.append(known.call() - had_xp)
	had_xp = known.call()
	request_place("sign", post.call(2), 0.0)
	await get_tree().create_timer(0.3).timeout
	learnt.append(known.call() - had_xp)
	print("TEST rebuilt teaches nothing: a sign %d; after taking it apart the next %d; the one after %d" % learnt)
	# The history has a window of its own, filled by asking the server.
	hud.civ.toggle_annals()
	request("civ_look")
	await get_tree().create_timer(0.4).timeout
	var shown: bool = hud.civ.annals_panel.visible
	var told: bool = hud.civ.state.has("annals")
	hud.toggle_menu()
	print("TEST history window: open=%s told=%s; shut=%s; the key is %s" % [shown, told, not hud.civ.annals_panel.visible, OS.get_keycode_string(Settings.ACTIONS.filter(func(a): return a[0] == "history")[0][2])])
	get_tree().quit()


func _settlement_view(at: Vector3, shot: String) -> void:
	# A separate inspection camera leaves the player's position alone.
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = at + Vector3(1.6,4.1,10)
	camera.fov = 53
	camera.look_at(at+Vector3.UP,Vector3.UP)
	camera.current = true
	var homes_at := {"warren":Vector3(0.54,0,2.7),"stall":Vector3(-3,0,0.5),"lodge":Vector3(0,0,0.5),
		"lantern":Vector3(1.55,0,1),"kitchen":Vector3(3.15,0,0.5),"cistern":Vector3(3.12,0,2.65),
		"glasshouse":Vector3(-2.9,0,-3.6),"smithy":Vector3(2.0,0,-3),"benchseat":Vector3(-4.1,0,2.6)}
	for node in structures.values():
		if homes_at.has(node.kind):
			node.position = at + homes_at[node.kind]
			node.position.y = terrain.height_at(node.position.x,node.position.z)
		elif node.kind != "plot":
			node.hide()
	hud.hide()
	await get_tree().create_timer(0.45).timeout
	_test_capture(shot.replace(".png","-homes.png"))


func _test_settlement(plot) -> void:
	var at: Vector3 = plot.position
	player.global_position = at + Vector3.UP
	var town := {}
	var pieces := ["flagstone","plaster","ridge","lantern","benchseat","bed","chest"] + StructureScript.HOMES
	for i in pieces.size():
		var kind: String = pieces[i]
		var pos := at + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / pieces.size()) * 3
		_add_structure(next_structure_id,kind,at if kind == "glasshouse" else pos,0,1)
		var node = structures[next_structure_id]
		node.owner_key = peer_key[1]
		town[kind] = node
		next_structure_id += 1
	hud.toggle_menu()
	var find = hud.search_build
	find.text = "flagstone"
	find.text_changed.emit(find.text)
	var grid: bool = hud.build_buttons.filter(func(b): return b.visible).size() == 1 and _slot_key("floor",at) == _slot_key("flagstone",at) and _slot_key("plaster",at) == _slot_key("wall",at) and _slot_key("ridge",at) == _slot_key("roof",at)
	hud.close_menu()
	var rock: Dictionary = field.nearest(at,ResourceScript.Kind.ROCK)
	grid = grid and site_problem("warren",rock.pos,0) == "Leave room for the boulder"
	var stations := near_structure("workbench",at,5) and near_structure("rack",at,5) and near_structure("furnace",at,5) and near_structure("campfire",at,5) and near_structure("table",at,5)
	request("test_set", {"Wood":1,"Coins":100,"Squash":5,"Raw Meat":5,"Full Waterskin":1})
	var c = _char(1)
	var box = town.chest
	box.items = {"Fiber":2,"Wood":2}
	request("supply_craft",0)
	var supply: bool = box.items.Wood == 2 and c.inventory.Wood == 1
	box.items.Stone = 2
	box.owner_key = "foreign"
	request("supply_craft",0)
	supply = supply and box.items.Wood == 2
	box.owner_key = peer_key[1]
	request("supply_craft",0)
	supply = supply and box.items.Wood == 0 and box.items.Fiber == 0 and player.count("Stone Axe") == 1
	plot.wet = 0
	plot.planted = true
	plot.growth = 0
	request("homestead",[town.cistern.id,"water"])
	_grow_crops(10)
	var crops: bool = plot.wet > 0 and is_equal_approx(plot.growth,15.0/Balance.CROP_SECONDS) and player.count("Waterskin") == 1
	homes.canopy(town.glasshouse,false)
	crops = crops and not homes.sheltered(at)
	homes.canopy(town.glasshouse,true)
	request("homestead",[town.kitchen.id,"cook"])
	stations = stations and player.count("Cooked Meat") == 5
	var pen = town.warren
	request("homestead",[pen.id,"pair"])
	request("homestead",[pen.id,"breed"])
	request("homestead",[pen.id,"litter"])
	var breeding: bool = pen.home.get("count",0) == 2 and pen.home.has("due")
	pen.home.due = day
	request("homestead",[pen.id,"litter"])
	request("homestead",[pen.id,"harvest"])
	breeding = breeding and pen.home.get("count",0) == 3 and player.count("Leather") == 1
	var inn = town.lodge
	request("homestead",[inn.id,"invite9"])
	var refused: bool = inn.home.is_empty()
	request("homestead",[inn.id,"invite0"])
	request("homestead",[inn.id,"garden"])
	var resident: bool = refused and homes.free_bed(town.smithy) == -1 and inn.residents != null and player.count("Squash") == 3
	inn.home.harvest = day-1
	for i in 2:
		request("homestead",[inn.id,"garden"])
	resident = resident and player.count("Squash") == 5
	_grant(1,"Wood",6)
	var stall = town.stall
	request("homestead",[stall.id,"stock"])
	request("homestead",[stall.id,"price"])
	var coins: int = player.count("Coins")
	stall.owner_key = "foreign"
	request("homestead",[stall.id,"withdraw"])
	request("homestead",[stall.id,"buy Wood 1"])
	var shop: bool = stall.home.get("stock",0) == 1 and player.count("Coins") == coins
	for i in 2:
		request("homestead",[stall.id,"buy Wood 3"])
	shop = shop and player.count("Coins") == coins-3 and stall.home.get("coins",0) == 3
	stall.owner_key = peer_key[1]
	request("homestead",[stall.id,"collect"])
	shop = shop and player.count("Coins") == coins and stall.home.get("coins",0) == 0
	request("homestead",[inn.id,"watch"])
	for i in 3:
		if not homes.raids.is_empty():
			request("homestead",[homes.raids.keys()[0],"open"])
	request("homestead",[inn.id,"watch"])
	var watch: bool = homes.raids.is_empty() and player.count("Coins") == coins+25
	inn.home.watch = day-1
	request("homestead",[inn.id,"watch"])
	homes.tick(76)
	watch = watch and homes.raids.is_empty() and player.count("Coins") == coins+25
	print("TEST homestead: grid=%s stations=%s supply=%s crops=%s breeding=%s resident=%s shop=%s watch=%s" % [grid,stations,supply,crops,breeding,resident,shop,watch])
	hud.close_menu()


func _test_regional_trade() -> void:
	var c = _char(1)
	request("test_set",{"Coins":100,"Wood":12,"Fiber":12,"Leather":12,"Stone":12,"Squash":12})
	player.global_position = towns[0].position
	commons.refresh()
	var stock: Array = commons.stock_at(0)
	var price := commons.price(0,0,true)
	var before: int = stock[0]
	request("commons",["buy",0,0,price-1,day])
	var prices: bool = stock[0] == before
	player.global_position += Vector3.UP * 45
	request("commons",["buy",0,0,price,day])
	prices = prices and stock[0] == before
	player.global_position = towns[0].position
	request("commons",["buy",0,0,price,day])
	prices = prices and stock[0] == before-1 and c.inventory.Coins == 100-price
	request("commons",["sell",0,0,commons.price(0,0,false),day])
	prices = prices and stock[0] == before and c.inventory.Coins < 100
	var saved := [events.stamp,events.kind,events.origin,events.point]
	events.stamp = 1
	events.kind = events.CARAVAN
	events.origin = player.global_position + Vector3.RIGHT
	events.point = events.origin
	var caravan := towns.size()
	var supply := commons.stock_at(caravan)
	var initial: int = supply[0]
	request("commons",["buy",caravan,0,commons.price(caravan,0,true),day])
	prices = prices and supply[0] == initial-1 and stock[0] == before
	events.stamp = saved[0]
	events.kind = saved[1]
	events.origin = saved[2]
	events.point = saved[3]
	var job := commons.offer(0)
	var start: int = c.inventory.Coins
	request("commons",["accept",0,job.end,job.item,day])
	request("commons",["deliver"])
	var contract: bool = c.has("cargo") and c.inventory.Coins == start
	player.global_position = towns[job.end].position
	request("commons",["deliver"])
	request("commons",["deliver"])
	contract = contract and not c.has("cargo") and c.inventory.Coins == start+job.pay
	request("commons",["tab",3])
	var standings: bool = commons.standings().size() == 1 and commons.standings()[0][1] == 6
	commons.ledger.season -= 1
	commons.refresh()
	standings = standings and commons.standings().is_empty()
	print("TEST economy: prices=%s contract=%s standings=%s" % [prices,contract,standings])
	hud.close_menu()


func _test_guild(site: Vector3) -> void:
	var c = _char(1)
	var where := site + Vector3(9,0,4)
	player.global_position = where + Vector3(0,0.6,3)
	var old: Dictionary = c.inventory.duplicate()
	var points: int = civ.civs[c.civ].points
	request("test_set",{"Wood":86,"Stone":50,"Copper Bar":6})
	var id := next_structure_id
	request_place("guildsite",where,0)
	request("work_give",id)
	var hall = structures.get(id+1)
	var made: bool = hall != null and hall.kind == "guildhall" and hall.civ == c.civ
	if made:
		_grant(1,"Fiber",2)
		request("chest_put",[hall.id,"Fiber",2])
		var guild: int = c.civ
		c.civ = 0
		request("chest_take",[hall.id,"Fiber",2])
		made = hall.items.get("Fiber",0) == 2
		c.civ = guild
		request("chest_take",[hall.id,"Fiber",2])
		made = made and player.count("Fiber") == 2
		cl_structure_remove.rpc(hall.id)
	print("TEST guild: %s" % made)
	civ.civs[c.civ].points = points
	request("test_set",old)
	hud.close_menu()


func _test_journal(shot_path: String) -> void:
	request("test_set",{"Fiber":7,"Hide Armor":1,"Iron Armor":1})
	hud.close_menu()
	hud.toggle_pack()
	hud.pack_pick("Hide Armor")
	hud.toggle_fitting()
	hud.favorite_button.pressed.emit()
	hud.protect_button.pressed.emit()
	request("gear",["Hide Armor","salvage"])
	var inventory_ok: bool = player.message.contains("Unlock") and hud.mannequin.outfit.get("armor") == "Hide Armor" and player.outfit.get("armor") != "Hide Armor" and hud.pack_about.text.contains("Defense")
	if shot_path != "":
		await get_tree().create_timer(0.4).timeout
		_test_capture(shot_path.replace(".png","-preview.png"))
	hud.pack_sort.select(4)
	hud._fill_pack()
	inventory_ok = inventory_ok and hud.pack_slots[0].item == "Hide Armor" and not hud.pack_slots[1].visible
	hud.close_menu()
	hud.toggle_menu()
	hud.recipe_sort.select(1)
	hud._filter_recipes()
	var sorted_ok := true
	for i in range(1,Items.RECIPES.size()):
		var name: String = Items.RECIPES[i].item
		for j in range(i):
			if name < Items.RECIPES[j].item and hud.craft_buttons[i].get_index() > hud.craft_buttons[j].get_index():
				sorted_ok = false
	var index := _recipe("Bandage")
	request("enqueue",[index,11,false])
	var queue_ok := batches.is_empty()
	hud.quantity.select(3)
	hud._on_craft(index)
	queue_ok = queue_ok and hud.queue_button.tooltip_text.contains("Bandage")
	_step_batches(1)
	_step_batches(1)
	_step_batches(1)
	queue_ok = queue_ok and player.count("Bandage") == 2 and player.count("Fiber") == 1 and batches.is_empty()
	request("enqueue",[index,1,false])
	hud.queue_button.pressed.emit()
	queue_ok = queue_ok and batches.is_empty()
	var book = hud.journal
	book.open()
	var pages: bool = book.panel.visible and not book.entries.is_empty()
	book.show_page(1)
	pages = pages and book.entries.size() > 1
	book.show_page(2)
	pages = pages and book.entries.size() >= 23
	if shot_path != "":
		await get_tree().create_timer(0.3).timeout
		_test_capture(shot_path.replace(".png","-journal.png"))
	book.show_page(3)
	book.search.text = "Fiber"
	book.render(0)
	pages = pages and book.rows.get_child_count() >= 3
	wake_bed = true
	book.show_page(4)
	pages = pages and "Homeward" in Settings.badges
	book.show_page(5)
	book.rows.get_child(1).button_pressed = false
	book.timer = 0
	book.track("Test town",towns[0].position)
	book.update(0.2)
	var display: bool = not Settings.display.Minimap and not book.radar.visible and hud.civ.map_view.destination_name == "Test town"
	display = display and Settings.pad_key(JOY_BUTTON_DPAD_RIGHT) == Settings.key("journal") and Settings.pad_key(JOY_BUTTON_X) == Settings.key("use")
	print("TEST field book: pack=%s sorted=%s queue=%s pages=%s display=%s" % [inventory_ok,sorted_ok,queue_ok,pages,display])


# The CI software renderer can draw a single frame at each capture point.
# Ordinary interactive, benchmark and desktop rendering remain continuous.
func _test_capture(path: String) -> void:
	if "--disable-render-loop" in OS.get_cmdline_args():
		RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(path)
