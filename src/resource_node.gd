extends StaticBody3D
## A gatherable world object: tree, rock, or berry bush.
## The server decides what is left in it; this node only shows the result.

const Balance := preload("res://src/balance.gd")
const Mat := preload("res://src/materials.gd")
const Sounds := preload("res://src/sounds.gd")
const Items := preload("res://src/items.gd")
const Skills := preload("res://src/skills.gd")

enum Kind { TREE, ROCK, BUSH }

const MAX_STOCK := Balance.RESOURCE_STOCK
const REGROW_SECONDS := Balance.REGROW_SECONDS
const ITEM := ["Wood", "Stone", "Berries"]
const AMOUNT := Balance.GATHER_AMOUNT
const SKILL := ["Woodcutting", "Mining", "Foraging"]
## The kind of tool each needs: an axe, a pickaxe, or bare hands.
const TOOL := ["axe", "pick", ""]
## Experience for one swing at tier 1.
const BASE_XP := Balance.GATHER_XP
## Leaf colour of the better trees, and the colour of ore in the rock.
const LEAF_TINT := [Color.WHITE, Color.WHITE, Color(0.07, 0.27, 0.13), Color(0.72, 0.25, 0.12), Color(0.25, 0.42, 0.52), Color(0.58, 0.3, 0.8)]
const ORE_TINT := [Color.WHITE, Color.WHITE, Color(0.85, 0.45, 0.2), Color(0.3, 0.32, 0.38), Color(0.15, 0.3, 0.85), Color(0.9, 0.85, 1.0)]

## Index in the world's resource list; identical on every connected game.
var id := -1
var kind: int = Kind.TREE
## 1 is an ordinary tree or rock; 2 to 5 need skill and better tools.
var tier := 1
var stock := 4
var visual: Node3D
var berries: Node3D
var shape: CollisionShape3D
var base_scale := Vector3.ONE
var fall: Tween


## `rng` must be used the same way whatever the tier, so that every game
## still places everything identically.
func setup(k: int, rng: RandomNumberGenerator, ground_height: float, t: int = 1) -> void:
	kind = k
	tier = t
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
			var boulder: MeshInstance3D = Mat.add_mesh(visual, Mat.rock(rng.randi()), Mat.shader("res://shaders/rock.gdshader"), Vector3(0.0, 0.25, 0.0), stretch)
			boulder.set_instance_shader_parameter("tint", Color(grey, grey * 0.97, grey * 0.92))
			boulder.rotation.y = id * 1.7
			if tier > 1:
				_build_ore(stretch)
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


## Take this out of the world for good: it stood where a town is.
func clear() -> void:
	stock = 0
	visible = false
	shape.disabled = true


## Stop drawing this once it is too far away to matter.
func cull_beyond(distance: float) -> void:
	for mesh in visual.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = distance
		mesh.visibility_range_end_margin = 12.0


func prompt_text() -> String:
	if stock <= 0:
		return ""
	var text: String = "[E] %s %s" % [["Chop", "Mine", "Pick"][kind], label()]
	if tier > 1:
		text += "\n%s level %d and a %s %s or better" % [SKILL[kind], Skills.TIER_LEVEL[tier], Skills.TIER_NAME[tier - 1], "axe" if kind == Kind.TREE else "pickaxe"]
	return text


## What this is called on screen.
func label() -> String:
	match kind:
		Kind.TREE:
			return "tree" if tier == 1 else Items.WOOD[tier].to_lower() + " tree"
		Kind.ROCK:
			return "rock" if tier == 1 else Items.ORE[tier].to_lower()
	return "berries"


## What one swing yields.
func item() -> String:
	match kind:
		Kind.TREE:
			return Items.WOOD[tier]
		Kind.ROCK:
			return Items.ORE[tier]
	return "Berries"


func max_stock() -> int:
	return MAX_STOCK[kind]


func regrow_seconds() -> float:
	return regrow_for(kind, tier)


## What one swing at a tree, rock, or bush of this kind and tier yields, and
## how long one takes to come back. The server works from these alone: it
## keeps no tree or rock, only where each one is and what is left of it.
static func item_for(k: int, t: int) -> String:
	match k:
		Kind.TREE:
			return Items.WOOD[t]
		Kind.ROCK:
			return Items.ORE[t]
	return "Berries"


static func regrow_for(k: int, t: int) -> float:
	return REGROW_SECONDS[k] * (1.0 + 0.5 * (t - 1))


## Apply the amount left, as decided by the server.
func set_stock(value: int, animate: bool) -> void:
	if not visible:
		return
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


## Nuggets of ore showing in the rock. Uses its own random numbers.
func _build_ore(stretch: Vector3) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = id * 977 + 5
	var ore: StandardMaterial3D = Mat.glowing(ORE_TINT[tier], 1.2) if tier == 5 else Mat.make(ORE_TINT[tier], 0.35)
	ore.metallic = 0.0 if tier == 5 else 0.8
	for n in 9:
		var a: float = own.randf() * TAU
		var up: float = own.randf_range(0.15, 0.9)
		var out: float = sqrt(1.0 - up * up) * 0.5
		Mat.add_mesh(visual, Mat.sphere(), ore, Vector3(cos(a) * out * stretch.x, 0.25 + up * 0.5 * stretch.y, sin(a) * out * stretch.z), Vector3.ONE * own.randf_range(0.12, 0.22))


func _leaves(mesh: Mesh, tint: Color, parent: Node3D, needles: bool = false) -> void:
	# Real leaves are duller than paint.
	tint = Color(tint.r * 0.8, tint.g * 0.74, tint.b * 0.72)
	if kind == Kind.TREE and tier > 1:
		tint = tint.lerp(LEAF_TINT[tier], 0.75)
	var mi: MeshInstance3D = Mat.add_mesh(parent, mesh, Mat.foliage(needles), Vector3.ZERO)
	mi.set_instance_shader_parameter("tint", tint)


## The numbers drawn here once shaped the old crowns. They are still drawn,
## in the same order, so that everything in the world stays where it was.
func _build_broadleaf(rng: RandomNumberGenerator) -> void:
	var lean := Vector3(rng.randf_range(-0.07, 0.07), 0.0, rng.randf_range(-0.07, 0.07))
	var green := Color(rng.randf_range(0.14, 0.24), rng.randf_range(0.36, 0.5), rng.randf_range(0.1, 0.16))
	var variant: int = rng.randi()
	for i in rng.randi_range(3, 5):
		rng.randf()
		rng.randf_range(0.8, 1.3)
		rng.randf_range(0.75, 1.1)
		if rng.randf() < 0.5:
			rng.randf_range(0.0, 0.12)
		else:
			rng.randf_range(0.0, 0.15)
		rng.randi()
		rng.randf_range(3.0, 3.8)
	var whole := Node3D.new()
	whole.rotation = Vector3(lean.x, (variant >> 4) % 628 * 0.01, lean.z)
	visual.add_child(whole)
	var meshes: Array = Mat.tree(variant)
	Mat.add_mesh(whole, meshes[0], Mat.bark(), Vector3.ZERO)
	_leaves(meshes[1], green, whole)


func _build_pine(rng: RandomNumberGenerator) -> void:
	var green := Color(rng.randf_range(0.1, 0.16), rng.randf_range(0.32, 0.42), rng.randf_range(0.17, 0.23))
	var whole := Node3D.new()
	whole.rotation.y = id * 2.4
	whole.scale = Vector3.ONE * 0.9
	visual.add_child(whole)
	var meshes: Array = Mat.pine(id)
	Mat.add_mesh(whole, meshes[0], Mat.bark(), Vector3.ZERO)
	_leaves(meshes[1], Color(green.r * 1.25, green.g * 1.15, green.b * 0.8), whole, true)


func _build_bush(rng: RandomNumberGenerator) -> void:
	var green := Color(0.16, rng.randf_range(0.38, 0.48), 0.16)
	var variant: int = rng.randi()
	rng.randi()
	rng.randi()
	var whole := Node3D.new()
	whole.rotation.y = (variant >> 4) % 628 * 0.01
	visual.add_child(whole)
	_leaves(Mat.shrub(variant), green, whole)
	berries = Node3D.new()
	visual.add_child(berries)
	var red: StandardMaterial3D = Mat.make(Color(0.78, 0.08, 0.16), 0.35)
	for i in 12:
		var a: float = rng.randf() * TAU
		var up: float = rng.randf_range(0.1, 0.85)
		var r: float = 0.74 * sqrt(1.0 - up * up)
		Mat.add_mesh(berries, Mat.sphere(), red, Vector3(cos(a) * r, 0.45 + up * 0.58, sin(a) * r), Vector3.ONE * 0.13)
