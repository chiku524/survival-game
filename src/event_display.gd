extends Node3D
## Local, proximity-built art. The server has no visual nodes or collision
## bodies for these temporary sites.
const Mat := preload("res://src/materials.gd")
const COLORS := ["62eaff", "ffb446", "ffe89f", "a8ffcd", "c673ff", "ff6947", "a9a2ff"]
var model: Node3D
var signal_gem: Node3D
var hazard: Node3D
var herd := []
var actors := []
var wheels := []
var title: Label3D
var last := ""
var elapsed := 0.0
var ground_wait := 0.0
var gold := Mat.make(Color("ebb65b"))
var dark := Mat.make(Color("302540"))
var wood := Mat.make(Color("7d4332"))
var light: Material


func piece(parent, pos: Vector3, size: Vector3, paint: Material, rot := Vector3.ZERO, round_shape := false) -> MeshInstance3D:
	return Mat.add_mesh(parent, Mat.sphere() if round_shape else Mat.box(Vector3.ONE), paint, pos, size, rot)


func ring(parent, pos: Vector3, radius: float, paint: Material, upright := false) -> Node3D:
	var loop := TorusMesh.new()
	loop.inner_radius = radius - 0.04
	loop.outer_radius = radius + 0.04
	loop.rings = 40
	loop.ring_segments = 6
	return Mat.add_mesh(parent, loop, paint, pos, Vector3.ONE, Vector3(PI / 2 if upright else 0.0, 0, 0))


func traveller(x: float, raider: bool) -> void:
	var actor := preload("res://src/remote_player.gd").new()
	actor.setup(721 + int(x) if raider else 603, "", true)
	actor.position.x = x
	actor.rotation.y = PI
	actor.hold("Iron Sword" if raider else "Torch")
	if raider:
		actor.dress_gear({"armor": "Leather Armor", "boots": "Dawnwatch Boots", "dye": 1})
		piece(actor.head, Vector3.UP * 0.19, Vector3(0.35, 0.076, 0.36), light, Vector3(0, 0, 0.15), true)
	else:
		piece(actor.head, Vector3.UP * 0.25, Vector3(0.65, 0.11, 0.67), gold, Vector3(0, 0, 0.1), true)
		piece(actor.head, Vector3.UP * 0.32, Vector3(0.42, 0.21, 0.42), wood, Vector3.ZERO, true)
	model.add_child(actor)
	actors.append(actor)


# Reuse the animal rig off-tree. Only its meshes travel with the caravan
# of stags, so they cannot collide, fight, breed or enter an animal save.
func stag(i: int) -> void:
	var animal := preload("res://src/creature.gd").new()
	animal.kind = animal.Kind.ELK if i % 3 == 0 else animal.Kind.DEER
	animal.index = i
	animal.model = Node3D.new()
	animal._build_kind()
	var deer := animal.model
	model.add_child(deer)
	herd.append({"body": deer, "legs": animal.legs, "knees": animal.knees, "head": animal.head})
	animal.free()
	deer.position = Vector3((i % 3 - 1) * 2.3 + sin(i), 0, (i / 3 - 1.5) * 2.1)
	deer.scale = Vector3.ONE * (1.25 if i % 3 == 0 else 0.95)


func build(e) -> void:
	if model != null:
		model.queue_free()
	herd.clear()
	actors.clear()
	wheels.clear()
	model = Node3D.new()
	add_child(model)
	var done: bool = e.GOAL[e.kind] > 0 and e.progress >= e.GOAL[e.kind]
	light = Mat.glowing(Color("72ffbe") if done else Color(COLORS[e.kind]), 2.3)
	signal_gem = piece(model, Vector3.UP * 3.7, Vector3.ONE * 0.35, light, Vector3(PI / 4, 0, PI / 4))
	title = Label3D.new()
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.position.y = 4.45
	title.pixel_size = 0.007
	title.visibility_range_end = 42
	model.add_child(title)
	hazard = ring(model, Vector3.UP * 0.18, 6, Mat.glowing(Color("ff3324"), 3.0))
	ring(model, Vector3.UP * 0.13, 1.15, light)
	if done:
		piece(model, Vector3.UP * 0.48, Vector3(1.2, 0.83, 0.77), wood)
		for side in [-1, 1]:
			piece(model, Vector3(0.35 * side, 0.48, 0), Vector3(0.09, 0.9, 0.81), gold)
		return
	match e.kind:
		e.STARS, e.FOREST:
			for i in 9:
				var dir := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9)
				Mat.add_mesh(model, Mat.rock(i % 3), dark, dir * 1.3, Vector3(1.1, 0.61, 1.1))
				piece(model, dir * 0.52 + Vector3.UP * 0.58, Vector3(0.23, 1.4 + sin(i), 0.23), light, Vector3(dir.z, 0, -dir.x) * 0.52)
			if e.kind == e.FOREST:
				piece(model, Vector3.UP, Vector3(0.58, 3.2, 0.58), wood)
				for side in [-1, 1]:
					piece(model, Vector3(0.58 * side, 2.1, 0), Vector3(0.28, 1.9, 0.3), dark, Vector3(0, 0, -side * 0.75))
		e.CARAVAN, e.PIRATES:
			var pirate: bool = e.kind == e.PIRATES
			traveller(0, pirate)
			piece(model, Vector3(0, 0.75, -1.7), Vector3(2.9, 0.73, 1.5), wood)
			for side in [-1, 1]:
				piece(model, Vector3(side, 1.4, -1.7), Vector3(0.1, 2.1, 0.1), gold)
				if pirate:
					ring(model, Vector3(side, 0.55, -0.94), 0.53, dark, true)
				else:
					for axle in [-2.22, -1.18]:
						var wheel := ring(model, Vector3(1.5 * side, 0.55, axle), 0.53, dark, true)
						wheel.rotation.y = PI / 2
						piece(wheel, Vector3.ZERO, Vector3(0.08, 0.1, 1.02), wood)
						piece(wheel, Vector3.ZERO, Vector3(1.02, 0.1, 0.08), wood)
						wheels.append(wheel)
			for i in 7:
				piece(model, Vector3((i - 3) * 0.45, 2.4, -1.7), Vector3(0.45, 0.18, 2.1), light if i % 2 else dark, Vector3(0.13, 0, 0))
			if pirate:
				for i in range(e.stage(), 2):
					traveller(-2 if i == 0 else 2, true)
		e.RUINS:
			piece(model, Vector3.UP, Vector3(0.9, 2.1, 0.9), dark)
			for i in e.progress + 1:
				ring(model, Vector3.UP * (1.3 + 0.26 * i), 0.73, light)
		e.ECLIPSE:
			ring(model, Vector3.UP * 2, 1.39, light, true)
			piece(model, Vector3.UP * 2, Vector3.ONE * 2.35, dark, Vector3.ZERO, true)
			for side in [-1, 1]:
				piece(model, Vector3(0.42 * side, 2, 1.03), Vector3(0.59, 0.11, 0.24), light, Vector3(0, 0, side * 0.34))
				for i in 5:
					piece(model, Vector3((1.25 + i * 0.33) * side, 2.26, 0), Vector3(0.26, 2.6 - i * 0.3, 0.34), gold if i % 2 else light, Vector3(0, 0, -side * (0.19 + i * 0.21)))


func present(e, w, delta: float) -> void:
	var key := str(e.kind, "/", e.stage(), "/", e.fight())
	if key != last:
		last = key
		build(e)
	if e.kind in [e.HERD, e.CARAVAN] and global_position.distance_squared_to(e.point) < 4.0:
		global_position = global_position.lerp(e.point, 1.0 - exp(-14.0 * delta))
	else:
		global_position = e.point
	elapsed += delta
	signal_gem.position.y = 3.73 + sin(elapsed * 2.6) * 0.16
	signal_gem.rotation.y += delta
	for actor in actors:
		if hazard.visible and not e.warning and e.fight():
			actor.swing()
		actor.walk(1.1 if e.kind == e.CARAVAN else 0.0, delta)
	hazard.visible = e.warning
	title.text = e.NAMES[e.kind] + "\n" + ("Dodge!  •  6 m" if e.warning else e.hint())
	if e.fight():
		var to_player: Vector3 = w.player.global_position - e.point
		model.rotation.y = atan2(to_player.x, to_player.z)
	if e.kind not in [e.HERD, e.CARAVAN]:
		return
	var dir: Vector3 = e.end - e.origin
	model.rotation.y = atan2(-dir.x, -dir.z) + (PI if e.phase % 2 else 0.0)
	if e.kind == e.CARAVAN:
		# The merchant faces local +Z with the wagon trailing behind.
		model.rotation.y += PI
		for wheel in wheels:
			wheel.rotate_object_local(Vector3.UP, -delta * dir.length() / (0.53 * w.DAY_LENGTH / 4.0))
		return
	# Spread construction across frames as the herd enters view.
	if herd.size() < 12:
		stag(herd.size())
		ground_wait = 0.0
	ground_wait -= delta
	for i in herd.size():
		var deer: Node3D = herd[i].body
		if ground_wait <= 0:
			deer.global_position = e.ground(w, deer.global_position)
		for j in 4:
			var phase: float = elapsed * 5 + i + [0.0, PI, PI * 0.5, PI * 1.5][j]
			herd[i].legs[j].rotation.x = sin(phase) * 0.32
			herd[i].knees[j].rotation.x = maxf(0, cos(phase)) * 0.47
		herd[i].head.rotation.y = 0.18 * sin(elapsed * 1.4 + i)
	if ground_wait <= 0:
		ground_wait = 0.15
