extends RefCounted

const Beast := preload("res://src/legend.gd")
const Mat := preload("res://src/materials.gd")
var beasts := []
var zones := []
var warnings_seen := 0


# Append after the last moon animal. Never consume the main RNG stream or
# move an existing animal index, including when loading an older world.
func populate(w) -> void:
	var pick := RandomNumberGenerator.new()
	pick.seed = 584107
	for id in Beast.NAMES.size():
		var animal := Beast.new()
		animal.legend = id
		animal.world = w
		animal.terrain = w.terrain
		animal.index = w.creatures.size()
		animal.kind = Beast.FORMS[id]
		animal.puppet = not w.multiplayer.is_server()
		animal.tier = 4
		if id == Beast.DRAGON:
			animal.realm = 2
			animal.lair = w.moon_point(2, pick)
		else:
			animal.lair = habitat(w, animal)
		animal.position = animal.lair
		animal.group = [animal]
		w.add_child(animal)
		w.creatures.append(animal)
		beasts.append(animal)
		if id == Beast.TIDE and not w.dedicated:
			sunken_ruins(w, animal.lair)


func habitat(w, animal) -> Vector3:
	var id: int = animal.legend
	var theme: String = ["camp", "ruin", "camp", "wreck", "", "ruin", "hollow"][id]
	var tier: int = [2, 3, 3, 2, 4, 4, 1][id]
	var site
	for place in w.places:
		if place.kind == theme and (site == null or absi(place.tier - tier) < absi(site.tier - tier)):
			site = place
	if site == null:
		site = w.places[0]
	var best: Vector3 = site.position
	var score := -INF
	if id == Beast.FOX:
		animal.treasure = site.cache.global_position
	for n in 48:
		var radius := (13.0 if id == Beast.TIDE else 28.0) + 6.0 * (n % 4)
		var p: Vector3 = site.position + Vector3.RIGHT.rotated(Vector3.UP, n * 2.4) * radius
		p.y = w.terrain.height_at(p.x, p.z)
		if w.town_at(p, 20.0) != "":
			continue
		var merit := 0.0
		if id == Beast.TIDE:
			merit = -absf(p.y + 2.4)
		else:
			if p.y < 1.0:
				continue
			merit = -absf(site.position.y - p.y)
			if id == Beast.BLOOM:
				merit += 25 * w.terrain.wooded(p.x, p.z)
			if id == Beast.FOX:
				for j in 10:
					var along := p.lerp(site.position, j * 0.1)
					if w.terrain.height_at(along.x, along.z) < 0.4:
						merit -= 100.0
		if merit > score:
			best = p
			score = merit
	return best


# A bonded fox can scent other unsearched caches as the owner explores.
func clue(w, pos: Vector3) -> String:
	if beasts.size() <= Beast.FOX:
		return ""
	if w.terrain.realm_at(pos.x, pos.z) == 2:
		var den: Vector3 = beasts[Beast.DRAGON].lair
		return "Aetherwing • %d m %s" % [roundi(pos.distance_to(den)), w.compass(pos, den)]
	var fox = beasts[Beast.FOX]
	if fox.owner_id != w.multiplayer.get_unique_id() or fox.staying or not fox.visible or pos.distance_squared_to(fox.global_position) > 225:
		return ""
	var limit := 160.0
	var scent := ""
	for place in w.places:
		if not place.searched:
			var target: Vector3 = place.cache.global_position
			var distance := pos.distance_to(target)
			if distance < limit:
				limit = distance
				scent = "Nymbra • cache %d m %s" % [roundi(distance), w.compass(pos, target)]
	return scent


func sunken_ruins(w, at: Vector3) -> void:
	var stone := Mat.make(Color("24616a"))
	var pearl := Mat.glowing(Color("57fff4"), 2.0)
	for i in 8:
		var here := at + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8) * 6
		here.y = w.terrain.height_at(here.x, here.z)
		var tall := 2.5 + sin(i * 5.7)
		Mat.add_mesh(w, Mat.box(Vector3(0.8, tall, 0.8)), stone, here + Vector3.UP * tall * 0.5)
		Mat.add_mesh(w, Mat.box(Vector3(1.1, 0.14, 1.1)), pearl, here + Vector3.UP * tall)


# A cast is one network message per nearby observer. Each client draws its
# own warning, only the host applies the hit after the wind-up.
func cast(w, animal, at: Vector3, radius: float, delay: float, damage: float) -> void:
	at.y = w.terrain.height_at(at.x, at.z) + 0.13
	if animal.legend == Beast.TIDE:
		at.y = maxf(w.terrain.water_level + 0.1, at.y)
	var data := [animal.legend, at, radius, delay]
	zones.append({"data": data, "left": delay, "damage": damage})
	for peer in w.peer_key:
		var pos = w.player_position(peer)
		if pos is Vector3 and pos.distance_squared_to(at) < 80.0 * 80.0:
			if w._is_local(peer):
				show_zone(w, data)
			else:
				w.cl_world_state.rpc_id(peer, {"myth_zone": data})


func show_zone(w, data: Array) -> void:
	warnings_seen += 1
	var radius: float = data[2]
	var tint := Mat.glowing(Color(Beast.COLORS[data[0]]), 2.4)
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - 0.10
	mesh.outer_radius = radius
	mesh.rings = 40
	mesh.ring_segments = 6
	var ring := Mat.add_mesh(w, mesh, tint, data[1])
	var pulse := Mat.add_mesh(ring, mesh, tint, Vector3.ZERO, Vector3.ONE * 0.1)
	if data[0] == Beast.FIRE:
		Mat.add_mesh(ring, Mat.sphere(), tint, Vector3.ZERO, Vector3(radius * 1.85, 0.034, radius * 1.85))
	var fx := ring.create_tween()
	fx.tween_property(pulse, "scale", Vector3.ONE, data[3])
	fx.tween_property(ring, "scale:y", 12.0, 0.13)
	fx.tween_callback(ring.queue_free)


func step(w, delta: float) -> void:
	for i in range(zones.size() - 1, -1, -1):
		var zone: Dictionary = zones[i]
		zone.left -= delta
		if zone.left > 0:
			continue
		zones.remove_at(i)
		var data: Array = zone.data
		var source = beasts[data[0]]
		if not source.is_alive() or (source.legend == Beast.STORM and w.weather != w.W_STORM):
			continue
		for peer in w.peer_key.keys():
			var pos = w.player_position(peer)
			if pos == null or absf(pos.y - data[1].y) > 5 or w.town_at(pos) != "":
				continue
			var flat: Vector3 = pos - data[1]
			flat.y = 0
			if flat.length() <= data[2]:
				w.combat.wild_hit(peer, zone.damage, source.creature_name() + " • " + Beast.ARTS[source.legend], data[1])


func fallen(w, animal, killer: int) -> void:
	var part: String = w.Items.Catalog.SPOILS[animal.legend]
	var winners := []
	for peer in w.peer_key:
		var key: String = w.peer_key[peer]
		if peer == killer or animal.harm.get(key, 0.0) >= animal.max_health() * w.Balance.GREAT_SHARE:
			winners.append(peer)
			w._grant(peer, part, 1)
			w.saving.soon(w.saving.char_part(key))
	w.commons.boss(winners)
	w.saving.soon("animals")
	w.announce(animal.creature_name() + " has fallen. The hunters recovered " + part + ".")
