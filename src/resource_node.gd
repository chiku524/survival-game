extends StaticBody3D
## A gatherable world object: tree, rock, or berry bush.
## The server decides what is left in it; this node only shows the result.

const Mat := preload("res://src/materials.gd")
const Sounds := preload("res://src/sounds.gd")

enum Kind { TREE, ROCK, BUSH }

const MAX_STOCK := [4, 4, 1]
const REGROW_SECONDS := [300.0, 420.0, 45.0]
const ITEM := ["Wood", "Stone", "Berries"]
const AMOUNT := [2, 2, 3]
const PROMPT := ["[E] Chop tree", "[E] Mine rock", "[E] Pick berries"]

## Index in the world's resource list; identical on every connected game.
var id := -1
var kind: int = Kind.TREE
var stock := 4
var visual: Node3D
var berries: Node3D
var shape: CollisionShape3D
var base_scale := Vector3.ONE
var fall: Tween


func setup(k: int, rng: RandomNumberGenerator, ground_height: float) -> void:
	kind = k
	stock = MAX_STOCK[kind]
	visual = Node3D.new()
	add_child(visual)
	shape = CollisionShape3D.new()
	add_child(shape)
	var s: float = rng.randf_range(0.8, 1.4)
	base_scale = Vector3.ONE * s
	visual.scale = base_scale

	match kind:
		Kind.TREE:
			# Pines take over on higher ground.
			var pine_chance: float = clampf((ground_height - 2.0) / 5.0, 0.1, 0.85)
			if rng.randf() < pine_chance:
				_build_pine(rng)
			else:
				_build_broadleaf(rng)
			var col := CylinderShape3D.new()
			col.radius = 0.35 * s
			col.height = 3.0 * s
			shape.shape = col
			shape.position.y = 1.5 * s
		Kind.ROCK:
			var grey: float = snappedf(rng.randf_range(0.42, 0.58), 0.04)
			var stretch := Vector3(rng.randf_range(0.9, 1.4), rng.randf_range(0.6, 0.9), rng.randf_range(0.9, 1.4))
			Mat.add_mesh(visual, Mat.rock(rng.randi()), Mat.make(Color(grey, grey * 0.98, grey * 0.94), 0.95), Vector3(0.0, 0.25, 0.0), stretch)
			var col := SphereShape3D.new()
			col.radius = 0.75 * s
			shape.shape = col
			shape.position.y = 0.3 * s
		Kind.BUSH:
			_build_bush(rng)
			var col := SphereShape3D.new()
			col.radius = 0.6 * s
			shape.shape = col
			shape.position.y = 0.45 * s


func prompt_text() -> String:
	return PROMPT[kind] if stock > 0 else ""


func max_stock() -> int:
	return MAX_STOCK[kind]


func regrow_seconds() -> float:
	return REGROW_SECONDS[kind]


## Apply the amount left, as decided by the server.
func set_stock(value: int, animate: bool) -> void:
	if animate and value < stock:
		var at: Vector3 = global_position + Vector3(0.0, 1.0, 0.0)
		Sounds.play_at(self, at, ["chop", "mine", "rustle"][kind], -3.0)
		if value <= 0 and kind == Kind.TREE:
			Sounds.play_at(self, at, "tree_fall", -2.0, 1.0, 70.0)
		elif value <= 0 and kind == Kind.ROCK:
			Sounds.play_at(self, at, "rock_break", -3.0)
	stock = value
	if kind == Kind.BUSH:
		berries.visible = stock > 0
	else:
		shape.set_deferred("disabled", stock <= 0)
		if fall != null:
			fall.kill()
		if stock > 0:
			visual.visible = true
			visual.rotation = Vector3.ZERO
			visual.scale = base_scale
		elif animate and visual.visible:
			# A felled tree topples over; a spent rock crumbles away.
			fall = create_tween()
			if kind == Kind.TREE:
				fall.tween_property(visual, "rotation:x", PI * 0.47, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				fall.tween_interval(1.6)
			else:
				fall.tween_property(visual, "scale", base_scale * 0.05, 0.35)
			fall.tween_callback(visual.hide)
		else:
			visual.visible = false
	if animate and (stock > 0 or kind == Kind.BUSH):
		visual.scale = base_scale * 0.86
		create_tween().tween_property(visual, "scale", base_scale, 0.2)


func _leaves(mesh: Mesh, tint: Color, pos: Vector3, scl: Vector3) -> void:
	var mi: MeshInstance3D = Mat.add_mesh(visual, mesh, Mat.shader("res://shaders/foliage.gdshader"), pos, scl)
	mi.set_instance_shader_parameter("tint", tint)


func _build_broadleaf(rng: RandomNumberGenerator) -> void:
	var lean := Vector3(rng.randf_range(-0.07, 0.07), 0.0, rng.randf_range(-0.07, 0.07))
	Mat.add_mesh(visual, Mat.trunk(), Mat.bark(), Vector3(0.0, 1.6, 0.0), Vector3.ONE, lean)
	var green := Color(rng.randf_range(0.14, 0.24), rng.randf_range(0.36, 0.5), rng.randf_range(0.1, 0.16))
	_leaves(Mat.clump(rng.randi()), green, Vector3(0.0, 3.9, 0.0), Vector3(1.55, 1.25, 1.55))
	for i in rng.randi_range(3, 5):
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(0.8, 1.3)
		var size: float = rng.randf_range(0.75, 1.1)
		var shade: Color = green.lightened(rng.randf_range(0.0, 0.12)) if rng.randf() < 0.5 else green.darkened(rng.randf_range(0.0, 0.15))
		_leaves(Mat.clump(rng.randi()), shade, Vector3(cos(a) * r, rng.randf_range(3.0, 3.8), sin(a) * r), Vector3(size, size * 0.8, size))


func _build_pine(rng: RandomNumberGenerator) -> void:
	Mat.add_mesh(visual, Mat.trunk(), Mat.bark(), Vector3(0.0, 2.2, 0.0), Vector3(0.85, 1.4, 0.85))
	var green := Color(rng.randf_range(0.1, 0.16), rng.randf_range(0.32, 0.42), rng.randf_range(0.17, 0.23))
	var tiers := [[1.9, 1.6], [2.8, 1.35], [3.7, 1.1], [4.5, 0.85], [5.2, 0.55]]
	for tier in tiers:
		var w: float = tier[1]
		_leaves(Mat.cone(), green, Vector3(0.0, tier[0], 0.0), Vector3(w, 1.0, w))


func _build_bush(rng: RandomNumberGenerator) -> void:
	var green := Color(0.16, rng.randf_range(0.38, 0.48), 0.16)
	_leaves(Mat.clump(rng.randi()), green, Vector3(0.0, 0.45, 0.0), Vector3(0.75, 0.6, 0.75))
	_leaves(Mat.clump(rng.randi()), green.lightened(0.08), Vector3(0.4, 0.35, 0.2), Vector3(0.5, 0.42, 0.5))
	_leaves(Mat.clump(rng.randi()), green.darkened(0.08), Vector3(-0.35, 0.32, -0.25), Vector3(0.5, 0.4, 0.5))
	berries = Node3D.new()
	visual.add_child(berries)
	var red: StandardMaterial3D = Mat.make(Color(0.78, 0.08, 0.16), 0.35)
	for i in 12:
		var a: float = rng.randf() * TAU
		var up: float = rng.randf_range(0.1, 0.85)
		var r: float = 0.74 * sqrt(1.0 - up * up)
		Mat.add_mesh(berries, Mat.sphere(), red, Vector3(cos(a) * r, 0.45 + up * 0.58, sin(a) * r), Vector3.ONE * 0.13)
