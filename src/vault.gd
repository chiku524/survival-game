extends Node3D
## Two three-room vaults under high ground on the fixed island. Each visitor
## solves and fights independently. Only completed victories persist.
const Mat := preload("res://src/materials.gd")
const Items := preload("res://src/items.gd")
const Balance := preload("res://src/balance.gd")
const Skills := preload("res://src/skills.gd")
const ORIGINS := [Vector3(-676, 2, -660), Vector3(-596, 2, -844)]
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
const Sounds := preload("res://src/sounds.gd")
const CHORD_TIME := 7.0
const GALLERY := ["The Resonant Hall", "The Linked Forge"]
var gates := []
var lamps := []
var signals := []
var emblems := []
var slides := {}
var mask := 0
var seconds := 0.0
var opened := 0
var guardian: Node3D
var pulse: MeshInstance3D
var flare: OmniLight3D
var remaining := 0.0
var lit := 0
var inner := false
var shown_hp := 0
var gems := []
var tint: Material
var crystal: Material
var stone: Material
var masonry: Material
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
				return "Step into the arena to wake the guardian"
			return "[Left click] Strike %s   %d HP" % [vault.WARDENS[vault.number], vault.shown_hp]
		return "[E] " + hint


func contains(at: Vector3) -> bool:
	var d := at - position
	return absf(d.x) <= 9.0 and d.z >= -11.0 and d.z <= 34.0 and d.y >= -0.6 and d.y <= (6.0 if d.z <= 11 else 4.0)


func admits(peer: int, at: Vector3) -> bool:
	if not trials.has(peer):
		return false
	var z := at.z - position.z
	var step: int = trials[peer]["step"]
	return z >= 24.0 or (step >= 3 and z >= 11.0) or step >= 4


func setup(game, site, index: int) -> void:
	world = game
	hollow = site
	number = index
	title = NAMES[number]
	event = "vault" + str(number)
	position = ORIGINS[number]
	stone = Mat.make(Color("30334c") if number == 0 else Color("49333d"))
	masonry = Mat.built(5, Color("485779") if number == 0 else Color("71464b"))
	trim = Mat.built(6, Color("e4a95c"))
	tint = Mat.glowing(COLOR[number], 2.0)
	crystal = Mat.built(7, COLOR[number])
	var door: Vector3 = site.to_global(Vector3(-1.12, 0, 0.45))
	door.y = world.terrain.height_at(door.x, door.z)
	outside = site.to_global(Vector3(0, 0, 3.5))
	outside.y = world.terrain.height_at(outside.x, outside.z) + 0.45
	_pillar("enter", door - position, "Descend into " + title, 0)
	_pillar("leave", Vector3(0, 0, 33.3), "Return to " + site.title, 0)
	_room()
	_galleries()
	for i in 3:
		var count: int = ORDER[number].find(i) + 1
		_pillar(str(i), Vector3(2.65, 0, 25.8) if i == 1 else Vector3((i - 1) * 5.3, 0, 29), "Touch the seal   " + "◆ ".repeat(count), count)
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
	var crown := Mat.add_mesh(post, Mat.box(Vector3.ONE * 0.43), crystal, Vector3.UP * 1.15, Vector3.ONE, Vector3(0.78, 0, 0.78))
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
	lamp.light_color = color.lerp(Color.WHITE, 0.24)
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


# The south two galleries share their floor with the arena. Each doorway
# has permanent jambs and a local grille. The host checks passage separately.
func _block(at: Vector3, size: Vector3) -> void:
	var block := _solid(at, size)
	Mat.add_mesh(block, Mat.box(size), masonry, Vector3.ZERO)


func _gate(z: float) -> void:
	for side in [-1, 1]:
		_block(Vector3(side * 5.5, 2, z), Vector3(7, 4, 0.7))
		var post := Vector3(side * 2.15, 1.85, z)
		Mat.add_mesh(self, Mat.box(Vector3(0.36, 3.7, 1.0)), trim, post)
		Mat.add_mesh(self, Mat.box(Vector3(0.12, 2.65, 1.06)), tint, post)
		for x in [3.6, 5.3, 7.0]:
			Mat.add_mesh(self, Mat.box(Vector3(0.24, 2.6, 0.77)), trim, Vector3(x * side, 2, z))
			Mat.add_mesh(self, Mat.box(Vector3(0.58, 0.58, 0.83)), tint, Vector3(x * side, 2.3, z), Vector3.ONE, Vector3(0, 0, PI / 4))
	_block(Vector3(0, 3.75, z), Vector3(4, 0.5, 0.7))
	Mat.add_mesh(self, Mat.box(Vector3(4.8, 0.22, 1.0)), trim, Vector3(0, 3.57, z))
	var gate := _solid(Vector3(0, 1.75, z), Vector3(4, 3.5, 0.38))
	gates.append(gate)
	for n in range(-4, 5):
		Mat.add_mesh(gate, Mat.box(Vector3(0.11, 3.5, 0.15)), trim, Vector3(n * 0.44, 0, 0))
	Mat.add_mesh(gate, Mat.box(Vector3(2.0, 2.0, 0.2)), stone, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI / 4))
	for sign_ in [-1, 1]:
		Mat.add_mesh(gate, Mat.box(Vector3(0.2, 1.24, 0.28)), tint, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, sign_ * PI / 4))


func _galleries() -> void:
	_block(Vector3(0, -0.5, 23.5), Vector3(20, 1, 23))
	_block(Vector3(0, 4.25, 23), Vector3(20, 0.5, 24))
	_block(Vector3(0, 2, 34.5), Vector3(20, 4, 1))
	_gate(24)
	_gate(11)
	_lamp(Vector3(0, 3.3, 29), COLOR[number], 2.1)
	_lamp(Vector3(0, 3.4, 17), COLOR[number], 1.8)
	for side in [-1, 1]:
		_block(Vector3(9.5 * side, 2, 22.5), Vector3(1, 4, 23))
		for z in range(13, 34, 4):
			var at := Vector3(side * 8.82, 2, z)
			Mat.add_mesh(self, Mat.rock(z % 3), stone, at, Vector3(1.85, 5.2, 5.2))
			Mat.add_mesh(self, Mat.box(Vector3(0.33, 2.4, 0.33)), crystal, at + Vector3(-side * 1.0, 0, 0), Vector3.ONE, Vector3(0, 0, side * 0.28))
		for z in [14, 21, 27, 32]:
			Mat.add_mesh(self, Mat.box(Vector3(8.8, 0.25, 0.28)), trim, Vector3(side * 4.4, 3.92, z))
		Mat.add_mesh(self, Mat.box(Vector3(0.08, 0.025, 23)), trim, Vector3(side * 1.42, 0.01, 22.5))
	for z in [13, 22, 26, 32]:
		for side in [-1, 1]:
			Mat.add_mesh(self, Mat.box(Vector3(0.66, 0.03, 0.07)), trim, Vector3(side * 0.25, 0.018, z), Vector3.ONE, Vector3(0, -side * 0.55, 0))
	for i in 3:
		var base := Vector3((i - 1) * 4.85, 0, 17.25) if i != 1 else Vector3(-2.25, 0, 13.75)
		var focus := _solid(base + Vector3.UP * 1.1, Vector3(1.4, 2.2, 1.4), "trial" + str(i), "Ring the bell" if number == 0 else "Turn the linked brazier")
		_ring(1.22, base + Vector3.UP * 0.04, trim)
		var lamp := _lamp(base + Vector3.UP * 2.3, COLOR[number], 0.0)
		lamps.append(lamp)
		emblems.append(_ring(0.94, base + Vector3.UP * 0.04, stone))
		if number == 0:
			for side in [-1, 1]:
				Mat.add_mesh(focus, Mat.box(Vector3(0.17, 3.6, 0.21)), trim, Vector3(side * 0.82, 0.74, 0))
			Mat.add_mesh(focus, Mat.box(Vector3(2.08, 0.24, 0.4)), trim, Vector3(0, 1.98, 0))
			Mat.add_mesh(focus, Mat.box(Vector3(0.09, 0.85, 0.09)), trim, Vector3(0, 1.49, 0))
			Mat.add_mesh(focus, Mat.sphere(), trim, Vector3(0, 0.4, 0), Vector3(1.17, 1.56, 1.17))
			Mat.add_mesh(focus, Mat.cone(), trim, Vector3(0, 0.19, 0), Vector3(0.77, 0.73, 0.77))
			var rim := _ring(0.74, base + Vector3.UP * 0.8, trim)
			rim.scale.y = 1.3
			signals.append(Mat.add_mesh(focus, Mat.sphere(), stone, Vector3(0, -0.52, 0), Vector3.ONE * 0.44))
			for side in [-1, 1]:
				Mat.add_mesh(focus, Mat.box(Vector3(0.15, 0.6, 0.24)), tint, Vector3(0.82 * side, 1.46, 0))
		else:
			Mat.add_mesh(focus, Mat.box(Vector3(1.22, 1.1, 1.22)), stone, Vector3(0, -0.55, 0), Vector3.ONE, Vector3(0, PI / 4, 0))
			Mat.add_mesh(focus, Mat.cone(), trim, Vector3(0, 0.14, 0), Vector3(0.86, 0.6, 0.86), Vector3(PI, 0, 0))
			for n in 6:
				var angle := n * PI / 3
				var edge := Vector3(sin(angle), 0, cos(angle)) * 0.73
				Mat.add_mesh(focus, Mat.cone(), trim, edge + Vector3.UP * 0.59, Vector3(0.11, 0.42, 0.11))
			signals.append(Mat.add_mesh(focus, Mat.box(Vector3.ONE * 0.72), stone, Vector3(0, 1.06, 0), Vector3.ONE, Vector3(0.78, 0, 0.78)))
			if i != 1:
				var path := Vector3(-2.25, 0, 13.75) - base
				Mat.add_mesh(self, Mat.box(Vector3(0.13, 0.03, path.length())), tint, base + path * 0.5, Vector3.ONE, Vector3(0, atan2(path.x, path.z), 0))


func _room() -> void:
	for y in [-0.5, 6.5]:
		var slab := _solid(Vector3.UP * y, Vector3(20, 1, 24))
		Mat.add_mesh(slab, Mat.box(Vector3(20, 1, 24)), masonry, Vector3.ZERO)
	for side in [-1, 1]:
		_block(Vector3(side * 9.5, 3, 0), Vector3(1, 6, 22))
		if side == -1:
			_block(Vector3(0, 3, -11.5), Vector3(20, 6, 1))
			_block(Vector3(0, 5, 11.5), Vector3(20, 2, 1))
		for z in range(-9, 10, 3):
			var p := Vector3(8.7 * side, 3, z)
			Mat.add_mesh(self, Mat.rock(absi(z) % 3), stone, p, Vector3(2.1, 7.6, 3.7), Vector3(0, z, 0.13 * side))
			if z % 2 == 0:
				Mat.add_mesh(self, Mat.box(Vector3(0.35, 3, 0.35)), crystal, p * Vector3(0.83, 1, 1), Vector3.ONE, Vector3(0.2, 0, -0.19 * side))
		for z in [-8, -1, 7]:
			var p := Vector3(6.7 * side, 3, z)
			Mat.add_mesh(self, Mat.box(Vector3(1, 6, 1)), masonry, p, Vector3.ONE, Vector3(0, PI / 4, 0))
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
	# Overlapping shell plates, flared pauldrons and a recessed faceplate.
	var white := Color.WHITE
	var shell := Mat.loft("guardian_cuirass", [
		[Vector3(0, -1.0, 0), 0.53, 0.45, white],
		[Vector3(0, -0.75, 0), 0.74, 0.53, white],
		[Vector3(0, -0.24, 0.02), 0.84, 0.62, white],
		[Vector3(0, 0.39, 0.03), 1.08, 0.75, white],
		[Vector3(0, 0.76, 0), 0.94, 0.65, white],
		[Vector3(0, 1.04, 0), 0.48, 0.43, white]], 12)
	Mat.add_mesh(guardian, shell, stone, Vector3.ZERO)
	var helm := Mat.loft("guardian_helm", [
		[Vector3(0, 0.93, 0.08), 0.21, 0.32, white],
		[Vector3(0, 1.19, 0.06), 0.48, 0.49, white],
		[Vector3(0, 1.56, 0), 0.59, 0.56, white],
		[Vector3(0, 1.81, -0.03), 0.45, 0.44, white],
		[Vector3(0, 1.99, -0.05), 0.09, 0.11, white]], 10)
	Mat.add_mesh(guardian, helm, stone, Vector3.ZERO)
	var plate := Mat.loft("guardian_pauldron", [
		[Vector3(0, -0.36, 0), 0.68, 0.66, white],
		[Vector3(0, -0.22, 0), 0.65, 0.62, white],
		[Vector3(0, 0.19, 0), 0.51, 0.54, white],
		[Vector3(0, 0.36, 0), 0.26, 0.31, white]], 10)
	var crest := Mat.box(Vector3.ONE)
	var jewel := Vector3(0, 0.24, 0.81)
	Mat.add_mesh(guardian, crest, trim, jewel, Vector3(0.72, 0.72, 0.13), Vector3(0, 0, PI / 4))
	Mat.add_mesh(guardian, crest, crystal, jewel + Vector3.BACK * 0.09, Vector3(0.48, 0.48, 0.27), Vector3(0.28, 0, PI / 4))
	if number == 0:
		# The Keeper's suspended bell and its resonating halo.
		var halo := TorusMesh.new()
		halo.inner_radius = 0.88
		halo.outer_radius = 0.97
		halo.rings = 40
		halo.ring_segments = 6
		Mat.add_mesh(guardian, halo, trim, Vector3(0, 1.54, -0.49), Vector3.ONE, Vector3(PI / 2, 0, 0))
		Mat.add_mesh(guardian, Mat.sphere(), tint, Vector3(0, 2.48, -0.49), Vector3.ONE * 0.22)
	for side in [-1, 1]:
		var s := float(side)
		var slope := Vector3(0, 0, 0.24 * s)
		Mat.add_mesh(guardian, crest, tint, Vector3(0.225 * s, 1.43, 0.55), Vector3(0.41, 0.085, 0.1), slope)
		Mat.add_mesh(guardian, crest, trim, Vector3(0.264 * s, 1.57, 0.53), Vector3(0.59, 0.12, 0.15), slope)
		Mat.add_mesh(guardian, crest, trim, Vector3(0.46 * s, 1.28, 0.34), Vector3(0.16, 0.6, 0.19), -slope)
		Mat.add_mesh(guardian, crest, trim, Vector3(0.58 * s, 0.38, 0.66), Vector3(0.82, 0.13, 0.11), slope * 2.1)
		var shoulder := Vector3(1.17 * s, 0.79, 0.06)
		Mat.add_mesh(guardian, plate, trim, shoulder, Vector3.ONE, -slope)
		Mat.add_mesh(guardian, plate, stone, shoulder + Vector3.UP * 0.15, Vector3(0.95, 1, 0.96), -slope)
		Mat.add_mesh(guardian, Mat.rock(1), stone, Vector3(1.54 * s, -0.26, 0.38), Vector3(1.15, 1.45, 1.18))
		Mat.add_mesh(guardian, crest, tint, Vector3(1.54 * s, -0.26, 0.96), Vector3(0.26, 0.26, 0.13), Vector3(0, 0, PI / 4))
		Mat.add_mesh(guardian, plate, trim, Vector3(1.5 * s, -0.03, 0.37), Vector3(0.95, 0.34, 1.0), -slope)
		Mat.add_mesh(guardian, crest, trim, Vector3(s * 0.49, -1.05, 0), Vector3(0.75, 0.21, 0.95))
		Mat.add_mesh(guardian, crest, stone, Vector3(s * 0.49, -1.22, 0), Vector3(0.63, 1.15, 0.8))
		Mat.add_mesh(guardian, plate, stone, Vector3(0.49 * s, -1.58, 0.16), Vector3(0.79, 0.9, 1.07))
		if number == 1:
			# Swept, ember-tipped horns and jagged shoulder spurs.
			Mat.add_mesh(guardian, Mat.cone(), trim, Vector3(0.69 * s, 1.94, 0), Vector3(0.25, 0.96, 0.24), Vector3(0, 0, -s * 0.58))
			for n in 2:
				Mat.add_mesh(guardian, Mat.cone(), tint if n == 0 else trim, Vector3((1.35 + 0.27 * n) * s, 1.21, 0), Vector3(0.14, 0.49, 0.14), Vector3(0, 0, -s * 0.55))
		else:
			Mat.add_mesh(guardian, Mat.cone(), trim, Vector3(0.38 * s, 1.9, 0.2), Vector3(0.135, 0.48, 0.12), Vector3(0, 0, -s * 0.18))
	preload("res://src/beast_art.gd").new("guardian_%d" % number).regent(guardian, number == 1)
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
		trials[peer] = {"step": 0, "hp": 0, "clock": 0.0, "warning": false, "mask": 0, "seconds": 0.0}
		_travel(peer, position + Vector3(0, 0.2, 31), title + "  ·  Light the seals from fewest diamonds to most")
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
	if action.begins_with("trial"):
		if step == 3 and pos.z - position.z < 24.0:
			_play(peer, trial, int(action.right(1)))
		return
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
	trial["mask"] = 0 if number == 0 else 2
	_send_gallery(peer, trial)
	world._notice(peer, "The north gate opens into " + GALLERY[number])


# Values -20 through -27 carry the three active bits. The server alone
# decides when a chord times out and when the guardian gate opens.
func _send_gallery(peer: int, trial: Dictionary) -> void:
	world.field_event(peer, event, -20 - trial["mask"])


func _play(peer: int, trial: Dictionary, index: int) -> void:
	if number == 0:
		if trial["mask"] & (1 << index):
			return
		if trial["mask"] == 0:
			trial["seconds"] = CHORD_TIME
		trial["mask"] |= 1 << index
	else:
		# Toggle this flame and its immediate neighbours along the links.
		trial["mask"] ^= [3, 7, 6][index]
	if trial["mask"] == 7:
		trial["step"] = 4
		trial["seconds"] = 0.0
		world._notice(peer, "The guardian gate opens to the north")
	_send_gallery(peer, trial)


func _awaken(peer: int, trial: Dictionary) -> void:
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
	var loot := {"Glowcap": number + 1, "Star Filament": 1}
	loot["Tide Opal" if number == 0 else "Sun Ruby"] = 1
	var relic := "Choir Locket" if number == 0 else "Ashen Seal"
	if not c.get("relic_" + str(number), false):
		loot[relic] = 1
		c["relic_" + str(number)] = true
	if first:
		loot[TREASURE[number]] = 1
	world._grant_all(peer, loot)
	world.commons.completed(peer,number)
	world.saving.soon(world.saving.char_part(world.peer_key[peer]))
	world._notice(peer, WARDENS[number] + " falls!  " + (TREASURE[number] if first else "Glowcaps recovered"))


func tick(delta: float) -> void:
	if trials.is_empty():
		return
	for peer in trials.keys():
		var trial: Dictionary = trials[peer]
		if trial["seconds"] > 0:
			trial["seconds"] = maxf(0, trial["seconds"] - delta)
			if trial["seconds"] == 0:
				trial["mask"] = 0
				_send_gallery(peer, trial)
				world._notice(peer, "The chord faded. Ring all three bells again")
		if trial["step"] == 4:
			var visitor = world.player_position(peer)
			if visitor != null and contains(visitor) and visitor.z - position.z < 10.5:
				trial["step"] = 5
				_awaken(peer, trial)
			continue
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
func _display_gallery(bits: int, doors: int) -> void:
	opened = doors
	for i in gates.size():
		var gate: StaticBody3D = gates[i]
		var locked := i >= opened
		gate.get_child(0).set_deferred("disabled", not locked)
		if locked:
			if slides.has(i):
				slides[i].kill()
				slides.erase(i)
			gate.position.y = 1.75
		elif not slides.has(i):
			var slide := create_tween()
			slides[i] = slide
			slide.tween_property(gate, "position:y", -1.95, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			Sounds.play(self, "vault_bell", -8, 0.5, 0)
	if number == 0:
		if bits == 0 or bits == 7:
			seconds = 0.0
		elif mask == 0:
			seconds = CHORD_TIME
	for i in 3:
		var active := (bits & (1 << i)) != 0
		signals[i].material_override = tint if active else stone
		emblems[i].material_override = tint if active else stone
		if number == 1:
			signals[i].position.y = 1.06 if active else 0.52
		lamps[i].light_energy = 1.6 if active else 0.0
		if number == 0 and active and not (mask & (1 << i)):
			Sounds.play(self, "vault_bell", -3, [1.0, 1.25, 1.5][i], 0)
	if number == 1 and mask != bits and doors > 0:
		Sounds.play(self, "sizzle", -5)
	mask = bits
	set_process(seconds > 0.0 or remaining > 0.0)


func show_state(value: int) -> void:
	if value <= -20:
		lit = 3
		for gem in gems:
			gem.material_override = tint
		_display_gallery(-20 - value, 2 if value == -27 else 1)
		return
	if value == 0:
		_display_gallery(0, 0)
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
		flare.light_color = COLOR[number].lerp(Color.WHITE, 0.24)
		set_process(false)
	guardian.rotation.x = 0.24 if value == 0 else 0.0
	guardian.position.y = -1.25 if value == -1 else 0.0
	guardian.scale = Vector3.ONE * (0.37 if value == -1 else 1.0)
	nodes["strike"].get_child(0).set_deferred("disabled", value == -1)


func room_name() -> String:
	var z: float = world.player.global_position.z - position.z
	if z >= 24:
		return "1/3   ·   Hall of Seals"
	return "2/3   ·   " + GALLERY[number] if z >= 11 else "3/3   ·   " + WARDENS[number]


func objective() -> String:
	if opened == 1:
		if world.player.global_position.z - position.z >= 24:
			return "Go north through the open gate"
		if number == 1:
			return "Light all three. Each flips itself and its neighbours"
		if mask == 0:
			return "Ring all three bells within 7 seconds"
		return "Complete the chord    ·    %.1f s" % seconds
	if opened == 2 and shown_hp == 0:
		return "Enter the guardian chamber to the north"
	if shown_hp < 0:
		return "Return south through both gates to leave"
	if shown_hp == 0:
		return "Count diamonds from 1 to 3    ·    %d/3 lit" % lit
	if remaining > 0:
		return "Move inside the inner ring or roll!" if inner else "Leave the gold ring or roll!"
	return "%s    ·    %d HP" % [WARDENS[number], shown_hp]


func _process(delta: float) -> void:
	seconds = maxf(0.0, seconds - delta)
	if remaining <= 0:
		set_process(seconds > 0)
		return
	remaining = maxf(0, remaining - delta)
	var fraction := remaining / WARNING
	var size := lerpf(0.4 if inner else 0.02, 1.0, fraction)
	pulse.scale = Vector3(size, 1 + 6 * (1 - fraction), size)
	guardian.position.y = sin(fraction * PI) * 0.55
	if remaining == 0:
		pulse.hide()
		flare.light_color = COLOR[number].lerp(Color.WHITE, 0.24)
		set_process(false)
