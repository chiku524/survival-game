extends Node3D
## Five treasure charts, all using the island's existing seeded landmarks.
## Save only the last completed objective. Door access, air and rides are
## private to a visit, including when two players solve the same temple.
const Art := preload("res://src/expedition_art.gd")
const Items := preload("res://src/items.gd")
const TITLES := ["", "The Reed Crown", "The Root Choir", "The Kiln Road", "The Bronze Bell", "The Star Loom"]
const LORE := ["", "The reed queen hid her crown where the river climbs.", "Three roots sang the first tree awake.", "The last potter banked a sun beneath the hills.", "A drowned bell still calls the iron ferrymen.", "The weavers stretched a silver road between moons."]
const ORE := ["", "Copper Ore", "Redwood", "Iron Ore", "Cobalt Ore", "Star Ore"]
const TARGET := [0, 5, 2, 7, 1, 6]
const STEPS := ["chart", "falls", "bell", "dig", "climb"]
const VERBS := {"chart":"Read the abandoned chart", "falls":"Slip behind the waterfall", "exit":"Leave the grotto",
	"left":"Turn west sluice • 1 + 2", "right":"Turn east sluice • 2 + 3", "middle":"Turn temple sluice • 3",
	"altar":"Read the temple tide chart", "bell":"Dive to the wreck", "air":"Refill air at the bell", "surface":"Return to the coast",
	"log":"Recover the captain's bearings", "dig":"Excavate with a pickaxe", "climb":"Climb the cliff • 30 stamina",
	"glide":"Deploy the glider • 12 stamina", "fly":"Ride the sky ray • 18 stamina", "finish":"Claim the regional treasure",
	"descend":"Return to the settlement"}
const COST := {"climb":30, "glide":12, "fly":18, "descend":0}
const DEST := {"climb":"peak", "glide":"isle", "fly":"nest", "descend":""}
const SECONDS := {"climb":6.0, "glide":5.0, "fly":6.0, "descend":5.0}
const SWITCH := {"left":3, "right":6, "middle":4}
var world
var routes := []
var visits := {}
var trips := {}
var local_trip := {}
var transport: Node3D
var progress := {}
var lamps := 0
var oxygen := 40.0
var local_area := ""
var local_tier := 0
var old_view := false
var backgrounds := []
var streams := {}
var sea_filter: ColorRect
var visual_wait := 0.0


class Chamber:
	var route
	var area: String
	var position: Vector3
	var outside: Vector3
	var hollow
	var title: String
	var extent: Vector2
	var tier: int
	var BOSS := Vector3(0, 0, -6)

	func contains(at: Vector3) -> bool:
		var d := at - position
		return d.y >= -0.8 and d.y < 8 and absf(d.x) <= extent.x and absf(d.z) <= extent.y

	func admits(peer: int, at: Vector3) -> bool:
		var visit: Dictionary = route.visits.get(peer, {})
		return visit.get("tier") == tier and visit.get("area") == area and contains(at)

	func room_name() -> String:
		return title

	func objective() -> String:
		match area:
			"cave": return "Sluices  %s  →  %s" % [route.pattern(route.lamps), route.pattern(TARGET[tier])]
			"wreck": return "Air %ds • Jump ↑  Sneak ↓ • Find the log" % ceili(route.oxygen)
			"peak": return "Take the glider to the drift island"
			"isle": return "Board the sky ray"
		return "Search the shrine and return home"


func pattern(bits: int) -> String:
	var text := ""
	for i in 3:
		text += "◆" if bits & (1 << i) else "◇"
	return text


func spot(site, radius: float) -> Vector3:
	var best: Vector3 = site.position
	var score := INF
	for n in 24:
		var at: Vector3 = site.position + Vector3.RIGHT.rotated(Vector3.UP, n * 2.4) * (radius + n % 3)
		at.y = world.terrain.height_at(at.x, at.z)
		if at.y < 0.8 or world.terrain.region_at(at.x, at.z) != site.tier:
			continue
		var grade := absf(at.y - site.position.y) * 0.2
		for side in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var p: Vector3 = at + side * 3
			grade += absf(world.terrain.height_at(p.x, p.z) - at.y)
		if grade < score:
			score = grade
			best = at
	return best


func setup(w) -> void:
	world = w
	if not w.dedicated:
		var mist := CanvasLayer.new()
		mist.layer = -1
		add_child(mist)
		sea_filter = ColorRect.new()
		sea_filter.color = Color(0.01,0.30,0.44,0.28)
		sea_filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mist.add_child(sea_filter)
		sea_filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sea_filter.hide()
	for tier in range(1, 6):
		var sites := {}
		for site in w.places:
			if site.tier == tier:
				sites[site.kind] = site
		if not sites.has_all(["camp", "hollow", "ruin", "wreck"]):
			continue
		var camp := spot(sites.camp, 24)
		var falls := spot(sites.hollow, 17)
		var bell := spot(sites.wreck, 7)
		var dig := spot(sites.ruin, 21)
		var foot := camp + Vector3(3, 0, -3)
		foot.y = w.terrain.height_at(foot.x, foot.z)
		var cave := Vector3(falls.x, -33, falls.z)
		var wreck := Vector3(bell.x, -33, bell.z)
		var peak := foot + Vector3.UP * 54
		var isle := peak + Vector3(12, -12, -38)
		var nest := isle + Vector3(-44, 22, -9)
		var loc := {"chart":camp, "falls":falls, "bell":bell, "dig":dig, "climb":foot,
			"left":cave + Vector3(-12,0,0), "right":cave + Vector3(12,0,0), "middle":cave + Vector3(0,0,-8),
			"altar":cave + Vector3(0,0,-13), "exit":cave + Vector3(0,0,13),
			"log":wreck + Vector3(0,3,-9), "air":wreck, "surface":wreck + Vector3(0,0,10),
			"glide":peak + Vector3.FORWARD * 3, "fly":isle + Vector3.LEFT * 3,
			"finish":nest + Vector3.FORWARD * 3, "descend":nest + Vector3.BACK * 3}
		var path := {"tier":tier, "points":loc, "rooms":{}, "zone":{}}
		for key in ["cave", "wreck", "peak", "isle", "nest"]:
			var room := Chamber.new()
			room.route = self
			room.tier = tier
			room.area = key
			room.hollow = sites.wreck if key == "wreck" else (sites.hollow if key == "cave" else sites.camp)
			room.title = TITLES[tier] + " • " + key.capitalize()
			room.position = {"cave":cave, "wreck":wreck, "peak":peak, "isle":isle, "nest":nest}[key]
			room.extent = Vector2(15,16) if key == "cave" else (Vector2(7,13) if key == "wreck" else Vector2(6,6))
			room.outside = (bell if key == "wreck" else (falls if key == "cave" else camp)) + Vector3.UP * 0.5
			path.rooms[key] = room
			for action in loc:
				if room.contains(loc[action]):
					path.zone[action] = key
		routes.append(path)
		Art.layout(self, path)


func room_at(at: Vector3):
	if at.y > -24 and at.y < 39:
		return null
	for path in routes:
		for room in path.rooms.values():
			if room.contains(at):
				return room
	return null


func target(path: Dictionary) -> String:
	var step: int = progress.get(path.tier, 0)
	return STEPS[step] if step < STEPS.size() else "chart"


func map_name(path: Dictionary) -> String:
	var step: int = progress.get(path.tier, 0)
	return "%s • %s" % [TITLES[path.tier], "Complete" if step == 5 else VERBS[target(path)]]


func focus(player) -> Array:
	if not local_trip.is_empty():
		return []
	var best := 3.9
	var result := []
	var eye: Vector3 = player._eye()
	for path in routes:
		if local_tier != 0 and path.tier != local_tier:
			continue
		for key in (STEPS if local_area == "" else path.points.keys()):
			if eye.distance_squared_to(path.points[key]) > 25 or path.zone.get(key, "") != local_area or (key == "dig" and progress.get(path.tier, 0) != 3):
				continue
			var offset: Vector3 = path.points[key] + Vector3.UP * 0.8 - eye
			if offset.length() > best or offset.normalized().dot(-player.camera.global_transform.basis.z) < 0.65:
				continue
			best = offset.length()
			result = [path.tier, key]
	return result


func hint(action: Array) -> String:
	var tier: int = action[0]
	var step: int = progress.get(tier, 0)
	var text: String = VERBS[action[1]]
	if action[1] == "chart" and step > 0:
		text = LORE[tier]
	if action[1] == "altar":
		text += "  " + pattern(lamps) + " → " + pattern(TARGET[tier])
	return "[E] %s\n%s • %d/5" % [text, TITLES[tier], step]


func sync(peer: int, c: Dictionary) -> void:
	var v: Dictionary = visits.get(peer, {})
	var packet := {"progress":c.get("atlas", {}).duplicate(), "tier":v.get("tier", 0), "area":v.get("area", ""),
		"lamps":v.get("lamps", 0), "oxygen":v.get("oxygen", 40.0)}
	if world._is_local(peer):
		receive(packet)
	else:
		world.cl_world_state.rpc_id(peer, {"atlas":packet})


func receive(packet: Dictionary) -> void:
	progress = packet.progress
	local_tier = packet.tier
	local_area = packet.area
	lamps = packet.lamps
	oxygen = packet.oxygen
	if sea_filter != null:
		sea_filter.visible = local_area == "wreck"
	refresh_streams()
	if local_trip.size() > 0:
		end_view()


func refresh_streams() -> void:
	for tier in streams:
		for i in 3:
			streams[tier][i].visible = tier == local_tier and (lamps & (1 << i)) != 0


func save(peer: int, c: Dictionary, tier: int, step: int) -> void:
	if not c.has("atlas"):
		c.atlas = {}
	if step > c.atlas.get(tier, 0):
		c.atlas[tier] = step
		world.saving.soon(world.saving.char_part(world.peer_key[peer]))


func move(peer: int, c: Dictionary, path: Dictionary, zone: String, at: Vector3, text: String) -> void:
	if zone == "":
		visits.erase(peer)
		c.erase("expedition_return")
	else:
		visits[peer] = {"area":zone, "tier":path.tier, "lamps":0, "oxygen":40.0}
		c["expedition_return"] = path.rooms[zone].outside
	sync(peer, c)
	world.voyage._carry(peer, at, text)
	if world.remote_players.has(peer):
		var avatar = world.remote_players[peer]
		avatar.global_position = at
		avatar.set_target(at, avatar.rotation.y)


func use(peer: int, c: Dictionary, at: Vector3, arg: Variant) -> void:
	if not arg is Array or arg.size() != 2 or not arg[0] is int or not arg[1] is String:
		return
	var tier: int = arg[0]
	var action: String = arg[1]
	if tier < 1 or tier > routes.size() or c.health <= 0 or trips.has(peer):
		return
	var path: Dictionary = routes[tier - 1]
	if tier != path.tier or not path.points.has(action) or at.distance_to(path.points[action]) > 4.2:
		return
	var v: Dictionary = visits.get(peer, {})
	if path.zone.get(action, "") != v.get("area", "") or v.get("tier", tier) != tier:
		return
	var step: int = c.get("atlas", {}).get(tier, 0)
	if action in STEPS and STEPS.find(action) > step:
		world._notice(peer, "Follow the chart on N • " + VERBS[STEPS[step]])
		return
	match action:
		"chart":
			save(peer, c, tier, 1)
			world._notice(peer, LORE[tier] + "  •  N to track the chart")
		"falls", "bell":
			var area := "cave" if action == "falls" else "wreck"
			move(peer, c, path, area, path.rooms[area].position + Vector3(0,0.4,8), "Find the temple sluices" if area == "cave" else "40 seconds of air • Jump to rise, sneak to dive")
			return
		"exit", "surface":
			move(peer, c, path, "", path.rooms[v.area].outside, "Back on the island")
			return
		"left", "right", "middle":
			v.lamps = int(v.lamps) ^ int(SWITCH[action])
		"altar":
			if v.lamps != TARGET[tier]:
				world._notice(peer, "Match the three lights using the sluices")
				return
			save(peer, c, tier, 2)
			world._notice(peer, "The wreck is marked. Leave by the southern passage.")
		"air":
			v.oxygen = 40.0
		"log":
			if absf(at.y - path.points.log.y) > 1.6:
				world._notice(peer, "Swim up to the wreck deck with Jump")
				return
			save(peer, c, tier, 3)
			world._notice(peer, "Cache marked • return to the diving bell")
		"dig":
			if step != 3:
				return
			var tool := Items.best_tool(c.inventory, "pick")
			if tool == "":
				world._notice(peer, "Bring a pickaxe to excavate the cache")
				return
			world._wear(peer, tool)
			save(peer, c, tier, 4)
			world._grant_all(peer, {ORE[tier]:3, "Coins":tier * 15})
			world._notice(peer, "Flight chart recovered • climb at the settlement")
		"finish":
			if step != 4:
				world._notice(peer, "This shrine has already yielded its treasure")
				return
			save(peer, c, tier, 5)
			world._grant_all(peer, {"Star Filament":tier, "Coins":100 * tier, "Lumen Crystal":tier})
			world._notice(peer, TITLES[tier] + " • expedition complete!")
		"climb", "glide", "fly", "descend":
			if c.stamina < COST[action] or c.blocking or world.hauls.has(peer):
				world._notice(peer, "Rest, lower your guard and release any siege engine")
				return
			c.stamina -= COST[action]
			var next: String = DEST[action]
			var dest: Vector3 = path.rooms[next].position + Vector3.UP * 0.4 if next != "" else path.points.chart + Vector3.UP * 0.5
			var trip := {"action":action, "from":at, "to":dest, "time":0.0, "tier":tier}
			trips[peer] = trip
			c["expedition_return"] = path.points.chart + Vector3.UP * 0.5
			if world._is_local(peer):
				begin_view(trip.duplicate())
			else:
				world.cl_world_state.rpc_id(peer, {"journey":trip})
			return
	sync(peer, c)


func begin_view(data: Dictionary) -> void:
	old_view = world.player.third
	world.player.third = true
	world.player.stop_fishing("", false)
	local_trip = data
	var delta_pos: Vector3 = data.to - data["from"]
	world.player.rotation.y = atan2(-delta_pos.x, -delta_pos.z) if data.action != "climb" else 0.0
	world.player.camera.rotation.x = 0.32 if data.action == "climb" else -0.18
	transport = Art.vehicle(world.player, data.action)
	world.player.prompt = {"climb":"Climbing", "glide":"Gliding", "fly":"Riding the sky ray", "descend":"Returning home"}[data.action]


func end_view() -> void:
	if not local_trip.is_empty():
		world.player.third = old_view
		world.player.prompt = ""
		local_trip.clear()
	if is_instance_valid(transport):
		transport.queue_free()
		transport = null


func sample(trip: Dictionary) -> Vector3:
	var t := clampf(trip.time / SECONDS[trip.action], 0.0, 1.0)
	var high: float = {"climb":0.0, "glide":1.5, "fly":10.0, "descend":7.0}[trip.action]
	return trip["from"].lerp(trip.to, smoothstep(0.0, 1.0, t)) + Vector3.UP * sin(t * PI) * high


func ride_frame(delta: float) -> void:
	local_trip.time += delta
	var p = world.player
	p.global_position = sample(local_trip)
	p.velocity = Vector3.ZERO
	p.third = true
	p.figure.motion = "climb" if local_trip.action == "climb" else ""
	p.figure.slope = 0.0
	p._update_camera(delta, 0.0, false)
	if local_trip.action != "climb":
		transport.rotation.z = 0.08 * sin(local_trip.time * 1.6)
		if local_trip.action == "fly":
			for wing in transport.get_children():
				if wing.has_meta("wing"):
					wing.rotation.z = wing.get_meta("wing") * 0.32 * sin(local_trip.time * 3.2)


func cancel(peer: int) -> void:
	visits.erase(peer)
	trips.erase(peer)
	if world._is_local(peer):
		end_view()
		local_area = ""
		local_tier = 0
		if sea_filter != null:
			sea_filter.hide()


func tick(delta: float) -> void:
	if local_area == "wreck":
		oxygen = maxf(0.0, oxygen - delta)
	visual_wait -= delta
	if not world.dedicated and visual_wait <= 0 and world.player != null:
		visual_wait = 0.2
		for entry in backgrounds:
			var close: bool = (entry.area != "dig" or progress.get(entry.path.tier, 0) == 3) and world.player.global_position.distance_squared_to(entry.at) < entry.radius * entry.radius
			if close and entry.node == null:
				entry.node = Art.paint(self, entry)
			if entry.node != null:
				entry.node.visible = close
	if not world.is_host:
		return
	for peer in trips.keys():
		var trip: Dictionary = trips[peer]
		trip.time += delta
		var path: Dictionary = routes[trip.tier - 1]
		if trip.time >= SECONDS[trip.action]:
			trips.erase(peer)
			move(peer, world._char(peer), path, DEST[trip.action], trip.to, "Landed • " + TITLES[trip.tier])
		elif world.remote_players.has(peer):
			var avatar = world.remote_players[peer]
			avatar.set_target(sample(trip), avatar.rotation.y)
	for peer in visits.keys():
		var v: Dictionary = visits[peer]
		if v.area != "wreck":
			continue
		v.oxygen -= delta
		if v.oxygen <= 0:
			var path: Dictionary = routes[v.tier - 1]
			move(peer, world._char(peer), path, "", path.rooms.wreck.outside, "Out of air • the diving bell hauled you up")
