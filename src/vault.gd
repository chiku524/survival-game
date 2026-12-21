extends Node3D
## Two sealed chambers under high ground on the fixed island. Each visitor
## solves and fights independently. Only completed victories persist.
const Mat := preload("res://src/materials.gd")
const Items := preload("res://src/items.gd")
const Balance := preload("res://src/balance.gd")
const Skills := preload("res://src/skills.gd")
const ORIGINS := [Vector3(-676, 2, -652), Vector3(-596, 2, -844)]
const NAMES := ["The Sunken Choir", "The Cinder Court"]
const WARDENS := ["Bell Keeper", "Ash Regent"]
const TREASURE := ["Choir Sword", "Cinder Spear"]
const HEALTH := [480, 850]
const COLOR := [Color("43e4ec"), Color("ff8950")]
const ORDER := [[1, 2, 0], [2, 0, 1]]
const RADIUS := 5.0
const WARNING := 1.1
const BOSS := Vector3(0, 0, -5)
var world
var hollow
var number: int
var outside: Vector3
var title: String
var event: String
var nodes := {}
var trials := {}
var guardian: Node3D
var pulse: MeshInstance3D
var flare: OmniLight3D
var remaining := 0.0
var lit := 0
var inner := false
var shown_hp := 0
var gems := []
var tint: Material
var stone: Material
var trim: Material

class Focus extends StaticBody3D:
	var vault
	var action: String
	var hint: String

	func vault_action() -> Array:
		return [vault.number, action]

	func prompt_text() -> String:
		if action == "strike":
			if vault.shown_hp < 0:
				return "The guardian rests"
			if vault.shown_hp == 0:
				return "Wake the guardian by lighting the three seals"
			return "[Left click] Strike %s   %d HP" % [vault.WARDENS[vault.number], vault.shown_hp]
		return "[E] " + hint


func contains(at: Vector3) -> bool:
	var d := at - position
	return absf(d.x) <= 9.0 and absf(d.z) <= 11.0 and d.y >= -0.6 and d.y <= 6.0


func setup(game, site, index: int) -> void:
	world = game
	hollow = site
	number = index
	title = NAMES[number]
	event = "vault" + str(number)
	position = ORIGINS[number]
	stone = Mat.make(Color("30334c") if number == 0 else Color("49333d"))
	trim = Mat.make(Color("bb8951"), 0.4)
	tint = Mat.glowing(COLOR[number], 2.0)
	var door: Vector3 = site.to_global(Vector3(-1.12, 0, 0.45))
	door.y = world.terrain.height_at(door.x, door.z)
	outside = site.to_global(Vector3(0, 0, 3.5))
	outside.y = world.terrain.height_at(outside.x, outside.z) + 0.45
	_pillar("enter", door - position, "Descend into " + title, 0)
	_pillar("leave", Vector3(0, 0, 9.8), "Return to " + site.title, 0)
	_room()
	for i in 3:
		var count: int = ORDER[number].find(i) + 1
		_pillar(str(i), Vector3(2.1, 0, -0.3) if i == 1 else Vector3((i - 1) * 5, 0, 2), "Touch the seal   " + "◆ ".repeat(count), count)
	_guardian()
	set_process(false)


func _solid(at: Vector3, size: Vector3, action: String = "", hint: String = "") -> StaticBody3D:
	var node := Focus.new() if action != "" else StaticBody3D.new()
	add_child(node)
	node.position = at
	if node is Focus:
		node.vault = self
		node.action = action
		node.hint = hint
		nodes[action] = node
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	node.add_child(shape)
	return node


func _pillar(action: String, foot: Vector3, hint: String, count: int) -> void:
	var post := _solid(foot + Vector3.UP, Vector3(0.86, 2, 0.86), action, hint)
	Mat.add_mesh(post, Mat.box(Vector3(0.8, 1.8, 0.8)), stone, Vector3.ZERO)
	for y in [-0.86, 0.86]:
		Mat.add_mesh(post, Mat.box(Vector3(0.94, 0.14, 0.94)), trim, Vector3.UP * y)
	var crown := Mat.add_mesh(post, Mat.box(Vector3.ONE * 0.43), tint, Vector3.UP * 1.15, Vector3.ONE, Vector3(0.78, 0, 0.78))
	if count > 0:
		gems.append(crown)
		crown.material_override = trim
	for side in 4:
		var rot := side * PI * 0.5
		for n in maxi(count, 1):
			var offset := Vector3(0, 0.42 - n * 0.42, 0.408).rotated(Vector3.UP, rot)
			Mat.add_mesh(post, Mat.box(Vector3(0.24, 0.24, 0.04)), tint, offset, Vector3.ONE, Vector3(0, rot, PI / 4))


func _lamp(at: Vector3, color: Color, power: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	add_child(lamp)
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = power
	lamp.omni_range = 10
	return lamp


func _ring(radius: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - 0.06
	mesh.outer_radius = radius + 0.06
	mesh.rings = 64
	mesh.ring_segments = 6
	return Mat.add_mesh(self, mesh, material, at)


func _room() -> void:
	for y in [-0.5, 6.5]:
		var slab := _solid(Vector3.UP * y, Vector3(20, 1, 24))
		Mat.add_mesh(slab, Mat.box(Vector3(20, 1, 24)), stone, Vector3.ZERO)
	for side in [-1, 1]:
		for wall in [_solid(Vector3(side * 9.5, 3, 0), Vector3(1, 6, 22)), _solid(Vector3(0, 3, side * 11.5), Vector3(20, 6, 1))]:
			Mat.add_mesh(wall, Mat.box(wall.get_child(0).shape.size), stone, Vector3.ZERO)
		for z in range(-9, 10, 3):
			var p := Vector3(8.7 * side, 3, z)
			Mat.add_mesh(self, Mat.rock(absi(z) % 3), stone, p, Vector3(2.1, 7.6, 3.7), Vector3(0, z, 0.13 * side))
			if z % 2 == 0:
				Mat.add_mesh(self, Mat.box(Vector3(0.35, 3, 0.35)), tint, p * Vector3(0.83, 1, 1), Vector3.ONE, Vector3(0.2, 0, -0.19 * side))
		for z in [-8, -1, 7]:
			var p := Vector3(6.7 * side, 3, z)
			Mat.add_mesh(self, Mat.box(Vector3(1, 6, 1)), stone, p, Vector3.ONE, Vector3(0, PI / 4, 0))
			for y in [-2.7, 1.8, 2.7]:
				Mat.add_mesh(self, Mat.box(Vector3(1.35, 0.23, 1.35)), trim, p + Vector3.UP * y)
		_lamp(Vector3(side * 4, 3.6, 4), COLOR[number], 1.4)
	# A broken sun behind the guardian, with the seal colors repeated above.
	for r in [2.2, 2.5]:
		var halo := _ring(r, Vector3(0, 2.9, -10.78), tint if r < 2.4 else trim)
		halo.rotation.x = PI / 2
	for i in 16:
		var angle := i * TAU / 16.0
		var spoke := Vector3(sin(angle), cos(angle), 0)
		Mat.add_mesh(self, Mat.box(Vector3(0.18, 0.42, 0.13)), trim, Vector3(0, 2.9, -10.64) + spoke * 2.65, Vector3.ONE, Vector3(0, 0, -angle))
	for side in [-1, 1]:
		for z in [-8, -1, 7]:
			for n in 3:
				var a := (n + 1) * PI / 9.0
				var p := Vector3(side * (6.7 - 2.2 * (1 - cos(a))), 3.7 + 2.2 * sin(a), z)
				Mat.add_mesh(self, Mat.box(Vector3(0.49, 1.05, 0.84)), trim, p, Vector3.ONE, Vector3(0, 0, side * a))
			Mat.add_mesh(self, Mat.box(Vector3(9.6, 0.44, 0.72)), trim, Vector3(0, 5.85, z))
		for x in [3.6, 4.6, 5.6]:
			Mat.add_mesh(self, Mat.box(Vector3(0.4, 4, 0.44)), tint, Vector3(x * side, 2.9, -10.8), Vector3.ONE, Vector3(0, 0, side * 0.14))
	for x in range(-8, 9, 2):
		Mat.add_mesh(self, Mat.box(Vector3(0.025, 0.01, 22)), trim, Vector3(x, 0.002, 0))
	for z in range(-10, 11, 2):
		Mat.add_mesh(self, Mat.box(Vector3(18, 0.01, 0.025)), trim, Vector3(0, 0.002, z))
	_ring(RADIUS, BOSS + Vector3.UP * 0.02, trim)
	_ring(2.0, BOSS + Vector3.UP * 0.03, tint)
	pulse = _ring(RADIUS, BOSS + Vector3.UP * 0.08, Mat.glowing(Color("ff3020"), 3.5))
	pulse.hide()
	flare = _lamp(BOSS + Vector3(0, 3.8, 2.5), COLOR[number], 3)


func _guardian() -> void:
	var core := _solid(BOSS + Vector3.UP * 1.9, Vector3(2, 3.8, 1.6), "strike")
	guardian = Node3D.new()
	core.add_child(guardian)
	Mat.add_mesh(guardian, Mat.sphere(), stone, Vector3.ZERO, Vector3(2.1, 2.35, 1.55))
	Mat.add_mesh(guardian, Mat.box(Vector3.ONE * 0.58), tint, Vector3(0, 0.15, 0.76), Vector3.ONE, Vector3(0.3, 0, PI / 4))
	Mat.add_mesh(guardian, Mat.box(Vector3(1.15, 0.88, 1.05)), stone, Vector3(0, 1.4, 0))
	Mat.add_mesh(guardian, Mat.box(Vector3(1.05, 0.12, 0.12)), tint, Vector3(0, 1.46, 0.56))
	for side in [-1, 1]:
		Mat.add_mesh(guardian, Mat.box(Vector3(1.08, 0.85, 1.25)), trim, Vector3(side * 1.16, 0.67, 0), Vector3.ONE, Vector3(0, 0, -side * 0.3))
		Mat.add_mesh(guardian, Mat.rock(1), stone, Vector3(1.54 * side, -0.26, 0.38), Vector3(1.2, 1.45, 1.2))
		Mat.add_mesh(guardian, Mat.box(Vector3(0.75, 0.21, 0.95)), trim, Vector3(side * 0.49, -1.05, 0))
		Mat.add_mesh(guardian, Mat.box(Vector3(0.63, 1.15, 0.8)), stone, Vector3(side * 0.49, -1.22, 0))
		for n in 3:
			Mat.add_mesh(guardian, Mat.cone(), trim if n != 1 else tint, Vector3(side * (0.16 + n * 0.23), 1.98, 0), Vector3(0.28, 0.44 + n * 0.19, 0.28), Vector3(0, 0, -side * 0.18 * n))
	guardian.rotation.x = 0.24

# Every seal and hit is checked against the player's position on the host.
func use(peer: int, c: Dictionary, pos: Vector3, action: String) -> void:
	if not nodes.has(action) or c["health"] <= 0:
		return
	var target: Vector3 = nodes[action].global_position
	if action == "strike":
		if contains(pos) and trials.has(peer):
			_strike(peer, c, pos, trials[peer])
		return
	if pos.distance_to(target) > Balance.REACH + 0.8:
		return
	if action == "enter":
		if not hollow.title in c["found"]:
			world._notice(peer, "Search the strongbox to unseal this passage")
			return
		if world.fishers.has(peer) or world.hauls.has(peer):
			world._notice(peer, "Stop fishing or hauling first")
			return
		trials[peer] = {"step": 0, "hp": 0, "clock": 0.0, "warning": false}
		_travel(peer, position + Vector3(0, 0.2, 7), title + "  ·  Light the seals from fewest diamonds to most")
		world.field_event(peer, event, 0)
		return
	if not contains(pos):
		return
	if action == "leave":
		trials.erase(peer)
		world.field_event(peer, event, 0)
		_travel(peer, outside, "Back at " + hollow.title)
		return
	if not trials.has(peer):
		return
	var trial: Dictionary = trials[peer]
	var step: int = trial["step"]
	if step >= 3:
		return
	if int(action) != ORDER[number][step]:
		trial["step"] = 0
		world.field_event(peer, event, 0)
		world._notice(peer, "The seals fade. Count the diamonds from one to three")
		return
	trial["step"] += 1
	if step < 2:
		world.field_event(peer, event, -10 - step)
		world._notice(peer, "Seal %d of 3 lit" % (step + 1))
		return
	trial["hp"] = float(HEALTH[number])
	trial["clock"] = 3.5
	world.field_event(peer, event, HEALTH[number])
	world._notice(peer, WARDENS[number] + " awakens. Roll or leave the ring when it flashes!")


func _travel(peer: int, to: Vector3, message: String) -> void:
	world.voyage._carry(peer, to, message)
	# Never interpolate an underground arrival through the surface or a town.
	if world.remote_players.has(peer):
		var avatar = world.remote_players[peer]
		avatar.global_position = to
		avatar.set_target(to, avatar.rotation.y)


func _strike(peer: int, c: Dictionary, pos: Vector3, trial: Dictionary) -> void:
	if trial["hp"] <= 0:
		return
	var info: Dictionary = Items.striking_info(c["inventory"], c.get("held", ""))
	if pos.distance_to(position + BOSS) > info["reach"] + 1.0 or not world.combat.ready_with(peer, c, info):
		return
	var weapon := Items.striking(c["inventory"], c.get("held", ""))
	world._wear(peer, weapon)
	world._push_inventory(peer)
	var hits: int = world.combat.chain_hit(peer, -2 - number, weapon)
	var damage: float = info["damage"] * (1.0 + Skills.level_of(c["skills"], "Combat") / 100.0)
	trial["hp"] -= damage * (Balance.FINISHER if hits == 3 else 1.0)
	world.field_event(peer, "hit", hits)
	if trial["hp"] > 0:
		world.field_event(peer, event, ceili(trial["hp"]))
		return
	world.field_event(peer, event, -1)
	world.combat.chains.erase(peer)
	var key := "vault_day_" + str(number)
	if c.get(key, -1) >= world.day:
		world._notice(peer, "The vault has already yielded its treasure today")
		return
	var first: bool = not c.has(key)
	c[key] = world.day
	var loot := {"Glowcap": number + 1}
	if first:
		loot[TREASURE[number]] = 1
	world._grant_all(peer, loot)
	world.saving.soon(world.saving.char_part(world.peer_key[peer]))
	world._notice(peer, WARDENS[number] + " falls!  " + (TREASURE[number] if first else "Glowcaps recovered"))


func tick(delta: float) -> void:
	if trials.is_empty():
		return
	for peer in trials.keys():
		var trial: Dictionary = trials[peer]
		if trial["hp"] <= 0:
			continue
		var at = world.player_position(peer)
		if at == null or not contains(at):
			trials.erase(peer)
			continue
		trial["clock"] -= delta
		if not trial["warning"] and trial["clock"] <= WARNING:
			trial["warning"] = true
			trial["clock"] = WARNING
			trial["outer"] = number == 1 and trial["hp"] < HEALTH[number] * 0.5 and not trial.get("outer", false)
			world.field_event(peer, event, -3 if trial["outer"] else -2)
		elif trial["clock"] <= 0:
			trial["warning"] = false
			trial["clock"] = 3.2 - number * 0.35
			if trial["hp"] < HEALTH[number] * 0.5:
				trial["clock"] -= 0.7
			var offset: Vector3 = at - position - BOSS
			var distance := Vector2(offset.x, offset.z).length()
			if distance <= RADIUS and (not trial["outer"] or distance > 2.0):
				world.combat.wild_hit(peer, 18.0 + 8.0 * number, WARDENS[number] + " unleashes a shockwave", position + BOSS)


# Local presentation uses the existing reliable, authority-only field events.
func show_state(value: int) -> void:
	if value == -2 or value == -3:
		inner = value == -3
		remaining = WARNING
		pulse.show()
		flare.light_color = Color("ff3524")
		set_process(true)
		return
	if value <= -10:
		lit = -9 - value
		gems[ORDER[number][lit - 1]].material_override = tint
		return
	shown_hp = value
	lit = 0 if value == 0 else 3
	for gem in gems:
		gem.material_override = trim if value == 0 else tint
	if value <= 0:
		remaining = 0
		pulse.hide()
		flare.light_color = COLOR[number]
		set_process(false)
	guardian.rotation.x = 0.24 if value == 0 else 0.0
	guardian.position.y = -1.25 if value == -1 else 0.0
	guardian.scale = Vector3.ONE * (0.37 if value == -1 else 1.0)
	nodes["strike"].get_child(0).set_deferred("disabled", value == -1)


func objective() -> String:
	if shown_hp < 0:
		return "Use the pillar at the south exit"
	if shown_hp == 0:
		return "Count diamonds from 1 to 3    ·    %d/3 lit" % lit
	if remaining > 0:
		return "Move inside the inner ring or roll!" if inner else "Leave the gold ring or roll!"
	return "%s    ·    %d HP" % [WARDENS[number], shown_hp]


func _process(delta: float) -> void:
	remaining = maxf(0, remaining - delta)
	var fraction := remaining / WARNING
	var size := lerpf(0.4 if inner else 0.02, 1.0, fraction)
	pulse.scale = Vector3(size, 1 + 6 * (1 - fraction), size)
	guardian.position.y = sin(fraction * PI) * 0.55
	if remaining == 0:
		pulse.hide()
		flare.light_color = COLOR[number]
		set_process(false)
