extends RefCounted
## The island clock defines the event. Only shared progress and individual
## claims need to survive a restart. No event entities enter the animal save.
const Items := preload("res://src/items.gd")
const Skills := preload("res://src/skills.gd")
const Display := preload("res://src/event_display.gd")
enum { STARS, CARAVAN, RUINS, HERD, FOREST, PIRATES, ECLIPSE }
const NAMES := ["Falling Stars", "Wandering Caravan", "Ancient Awakening", "Great Migration", "Corrupted Forest", "Pirate Landing", "Celestial Eclipse"]
const HINTS := ["Mine the meteor with a pickaxe", "Buy a travelling merchant's bundle", "Light the three seals in order", "Record three sightings 20 m apart", "Cleanse three roots with 2 Fiber each", "Defeat the three shore raiders", "Banish Nacre, the Hollow Sun"]
const OFFERS := [{"Salve": 3}, {"Cobalt Ore": 5}, {"Star Filament": 1}, {"Tide Opal": 1}, {"Sun Ruby": 1}]
const PRICE := [18, 35, 65, 90, 90]
const PRIZES := [{"Star Ore": 3, "Aurorite": 1}, {}, {"Lumen Crystal": 2}, {"Hide": 5, "Coins": 30}, {"Glowcap": 3, "Star Filament": 1}, {"Coins": 75, "Sun Ruby": 1}, {"Star Filament": 2, "Tide Opal": 1, "Aurorite": 1}]
const GOAL := [0, 0, 3, 0, 3, 450, 1800]
const RANGE := 4.5
var enabled := true
var stamp := -1
var kind := 0
var progress := 0
var claimed := -1
var point := Vector3.ZERO
var origin := Vector3.ZERO
var end := Vector3.ZERO
var phase := 0
var blood := false
var night_id := -1
var display: Node3D
var last_pulse := -1
var pending := []
var moving_wait := 0.0
var warning := false


func snapshot() -> Array:
	return [stamp, progress]


func restore(data: Array) -> void:
	if data.size() == 2:
		stamp = int(data[0])
		progress = int(data[1])
	# Geometry must be regenerated even on a same-day load.
	origin = Vector3.ZERO


func active() -> bool:
	return stamp > 0 and origin != Vector3.ZERO


func fight() -> bool:
	return kind in [PIRATES, ECLIPSE] and progress < GOAL[kind]


func stage() -> int:
	return int(progress / 150) if kind == PIRATES else progress if kind in [RUINS, FOREST] else 0


func offer() -> int:
	return posmod(int(stamp / 7) + phase, OFFERS.size())


func hint() -> String:
	if claimed >= stamp:
		return "Reward collected"
	if kind == CARAVAN:
		return "%s for %d coins" % [Items.cost_text(OFFERS[offer()]), PRICE[offer()]]
	if GOAL[kind] > 0 and progress >= GOAL[kind]:
		return "Collect the shared victory reward"
	if fight():
		return "%s  ·  %d HP" % ["Raider %d/3" % (stage() + 1) if kind == PIRATES else "Nacre", 150 - progress % 150 if kind == PIRATES else 1800 - progress]
	if kind in [RUINS, FOREST]:
		return "%s  ·  %d/3" % [HINTS[kind], progress]
	return HINTS[kind]


func ground(w, p: Vector3) -> Vector3:
	return Vector3(p.x, w.terrain.height_at(p.x, p.z), p.z)


# Choose a continuous dry passage across a region boundary. Check the
# endpoints before sampling the interior to keep the daily search bounded.
func route(w) -> void:
	var start: Vector2 = w.terrain.start_point()
	var band: float = w.terrain.SIZE * 0.6 / w.terrain.REGIONS
	for i in 48:
		var heading := Vector2.from_angle(stamp * 1.618 + i * 2.4)
		var a := start + heading * (band - 68.0)
		var b := start + heading * (band + 68.0)
		if w.terrain.region_at(a.x, a.y) == w.terrain.region_at(b.x, b.y):
			continue
		var clear := true
		for j in 35:
			var p := a.lerp(b, j / 34.0)
			if w.terrain.height_at(p.x, p.y) < w.terrain.water_level + 0.9:
				clear = false
				break
		if clear:
			origin = ground(w, Vector3(a.x, 0, a.y))
			end = ground(w, Vector3(b.x, 0, b.y))
			return


func locate(w) -> void:
	var sites := []
	var theme := "wreck" if kind == PIRATES else ("ruin" if kind in [RUINS, ECLIPSE] else "camp")
	for place in w.places:
		if place.kind == theme:
			sites.append(place)
	if sites.is_empty():
		sites = w.places
	var place = sites[posmod(int((stamp - 1) / 7), sites.size())]
	origin = place.position
	var best := -INF
	for i in 16:
		var radius := 7.0 if kind in [PIRATES, RUINS] else (36.0 if kind == FOREST else 16.0)
		var p := ground(w, place.position + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16 + stamp) * radius)
		if p.y < w.terrain.water_level + 0.3 or w.town_at(p) != "":
			continue
		var score := -absf(p.y - place.position.y)
		if kind == FOREST:
			score += 30.0 * w.terrain.wooded(p.x, p.z)
		if score > best:
			best = score
			origin = p
	end = origin
	if kind in [HERD, CARAVAN]:
		route(w)
	point = origin


func update_point(w) -> void:
	phase = mini(3, int(w.time_of_day / 6.0))
	if kind in [HERD, CARAVAN]:
		# Walk out and back twice. Even late arrivals can follow the herd.
		var fraction := pingpong(w.time_of_day / 6.0, 1.0)
		point = ground(w, origin.lerp(end, fraction))
	elif kind in [RUINS, FOREST] and progress < 3:
		var next := ground(w, origin + Vector3.RIGHT.rotated(Vector3.UP, progress * TAU / 3) * 3)
		point = next if next.y > w.terrain.water_level else origin
	else:
		point = origin


func step(w, delta: float) -> void:
	if not enabled or w.places.is_empty() or (not w.is_host and not w.received_spawn):
		return
	var today: int = w.day
	# Both halves of the same night share a hunt reward.
	night_id = today - (1 if w.time_of_day < 5.5 else 0)
	var was_red := blood
	blood = w.is_night() and posmod(night_id, 4) == 2
	if blood and not was_red and not w.dedicated and w.hud != null:
		w.hud.chat_add(0, "Island", "Blood Moon • Predators see farther. Your first wild predator kill earns Star Filament.")
	if stamp != today or not active():
		if is_instance_valid(display):
			display.queue_free()
			display = null
		if stamp != today:
			progress = 0
		stamp = today
		kind = posmod(today - 1, NAMES.size())
		last_pulse = -1
		locate(w)
		if not pending.is_empty() and pending[0] <= stamp:
			if pending[0] == stamp:
				progress = pending[1]
			pending = []
		moving_wait = 0
		if not w.dedicated and w.hud != null:
			w.hud.chat_add(0, "Island", NAMES[kind] + "  ·  " + HINTS[kind] + "  ·  N for map")
	moving_wait -= delta
	if moving_wait <= 0:
		update_point(w)
		moving_wait = 0.1
	var seconds: float = w.time_of_day * w.DAY_LENGTH / 24.0
	var pulse := int(seconds / 6.0)
	warning = fight() and fmod(seconds, 6.0) >= 4.4
	if w.is_host and fight() and pulse != last_pulse:
		if last_pulse == pulse - 1 and last_pulse >= 0:
			strike_back(w)
		last_pulse = pulse
	if w.dedicated or w.player == null:
		return
	var near: bool = w.player.global_position.distance_squared_to(point) < 120.0 * 120.0
	if near and not is_instance_valid(display):
		display = Display.new()
		w.add_child(display)
	if is_instance_valid(display):
		display.visible = near
		if near:
			display.present(self, w, delta)


func hunt_reward(c: Dictionary) -> bool:
	if not blood or c.get("blood_hunt", -1) >= night_id:
		return false
	c["blood_hunt"] = night_id
	return true


func strike_back(w) -> void:
	for peer in w.peer_key.keys():
		var pos = w.player_position(peer)
		if pos is Vector3 and pos.distance_to(point) <= 6.0 and w.town_at(pos) == "":
			w.combat.wild_hit(peer, 24.0 if kind == ECLIPSE else 14.0, NAMES[kind] + " • shockwave", point)


func aimed(player) -> bool:
	if not active() or claimed >= stamp or point.distance_squared_to(player.global_position) > RANGE * RANGE:
		return false
	if fight() and point.distance_to(player.global_position) > player._weapon_reach() + 1.0:
		return false
	var dir: Vector3 = point + Vector3.UP - player._eye()
	return dir.length_squared() < 2.25 or dir.normalized().dot(-player.camera.global_transform.basis.z) > 0.80


func action() -> Array:
	return [stamp, progress, offer()]


func sync(w, data: Array) -> void:
	# Reliable progress can arrive ahead of the periodic clock packet.
	if data[0] > stamp:
		pending = data
	elif data[0] == stamp:
		progress = data[1]
		if active():
			update_point(w)


func contribute(w, amount: int) -> void:
	progress = mini(GOAL[kind], progress + amount)
	update_point(w)
	w.saving.soon("world")
	for id in w.peer_key:
		if not w._is_local(id):
			w.cl_world_state.rpc_id(id, {"island": snapshot()})


func use(w, peer: int, c: Dictionary, at: Vector3, arg: Variant) -> void:
	if not active() or stamp != w.day or not arg is Array or arg.size() != 3 or not arg[0] is int or not arg[1] is int or not arg[2] is int or arg[0] != stamp:
		return
	if c.health <= 0 or c.get("island_claim", -1) >= stamp or at.distance_to(point) > RANGE:
		return
	if not fight() and arg[1] != progress:
		return
	var loot: Dictionary = PRIZES[kind]
	match kind:
		STARS:
			var pick := Items.best_tool(c.inventory, "pick")
			if pick == "":
				w._notice(peer, "Bring a pickaxe to mine the meteor")
				return
			w._wear(peer, pick)
		CARAVAN:
			if arg[2] != offer() or c.inventory.get("Coins", 0) < PRICE[offer()]:
				w._notice(peer, "Current offer • " + hint())
				return
			c.inventory.Coins -= PRICE[offer()]
			loot = OFFERS[offer()]
		HERD:
			var trail: Dictionary = c.get("migration", {})
			if trail.get("day") != stamp:
				trail = {"day": stamp, "count": 0}
			if trail.has("last") and point.distance_to(trail.last) < 20:
				w._notice(peer, "Follow the herd another %d m" % ceili(20 - point.distance_to(trail.last)))
				return
			trail.last = point
			trail.count += 1
			c["migration"] = trail
			if trail.count < 3:
				w.saving.soon(w.saving.char_part(w.peer_key[peer]))
				w._notice(peer, "Sighting %d/3 • follow the herd for 20 m" % trail.count)
				return
		RUINS, FOREST:
			if progress < 3:
				if kind == FOREST:
					if c.inventory.get("Fiber", 0) < 2:
						w._notice(peer, "Bring two Fiber to bind this root")
						return
					c.inventory.Fiber -= 2
					w._push_inventory(peer)
					w.saving.soon(w.saving.char_part(w.peer_key[peer]))
				contribute(w, 1)
				if progress < 3:
					w._notice(peer, "Follow the beacon to the next " + ("seal" if kind == RUINS else "root"))
					return
		PIRATES, ECLIPSE:
			if fight():
				var weapon := Items.striking(c.inventory, c.get("held", ""))
				var info := Items.striking_info(c.inventory, c.get("held", ""))
				if at.distance_to(point) > info.reach + 1.0 or not w.combat.ready_with(peer, c, info):
					return
				var damage: float = info.damage * (1.0 + Skills.level_of(c.skills, "Combat") / 100.0)
				if info.get("socket") == 1:
					damage *= 1.1
				w.field_event(peer, "hit", 1)
				w._wear(peer, weapon)
				w._push_inventory(peer)
				contribute(w, mini(150 - progress % 150, roundi(damage)) if kind == PIRATES else roundi(damage))
				if fight():
					return
	c["island_claim"] = stamp
	w._grant_all(peer, loot)
	w.saving.soon(w.saving.char_part(w.peer_key[peer]))
	w.field_event(peer, "island_claim", stamp)
	w._notice(peer, NAMES[kind] + " • " + Items.cost_text(loot))
