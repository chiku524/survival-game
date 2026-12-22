extends StaticBody3D
## A gatherable world object: tree, rock, or berry bush.
## The server decides what is left in it; this node only shows the result.

const Balance := preload("res://src/balance.gd")
const Mat := preload("res://src/materials.gd")
const Sounds := preload("res://src/sounds.gd")
const Items := preload("res://src/items.gd")
const Skills := preload("res://src/skills.gd")
const Realms := preload("res://src/realms.gd")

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

## What grows or lies in one region only, by region (index 0 is unused): a
## plant in place of some of the berry bushes, and a mineral in place of
## some of the plain rocks. The first region has neither. The moons'
## follow the island's five.
const PLANT := ["", "", "Mushrooms", "Fireroot", "Moorflax", "Frostbloom", Realms.PLANT[1], Realms.PLANT[2], Realms.PLANT[3]]
const MINERAL := ["", "", "Flint", "Salt", "Coal", "", Realms.MINERAL[1], Realms.MINERAL[2], Realms.MINERAL[3]]
## How many of a region's bushes and plain rocks are its own kind.
const SPECIAL_SHARE := 0.4
## The colour of each: of the fruit or flower, or of the rock and its bits.
const SPECIAL_TINT := {
	"Mushrooms": Color(0.78, 0.6, 0.42), "Fireroot": Color(0.95, 0.42, 0.08), "Moorflax": Color(0.5, 0.62, 0.95), "Frostbloom": Color(0.35, 0.75, 1.0),
	"Flint": Color(0.2, 0.2, 0.23), "Salt": Color(0.93, 0.86, 0.84), "Coal": Color(0.07, 0.07, 0.08),
	"Cinderbloom": Color(1.0, 0.36, 0.08), "Glowcap": Color(0.9, 0.42, 1.0), "Rimeberry": Color(0.5, 0.88, 1.0),
	"Emberglass": Color(0.5, 0.08, 0.04), "Lumen Crystal": Color(0.8, 0.6, 1.0), "Aurorite": Color(0.4, 0.95, 0.65),
	"Starheart": Color(1.0, 0.85, 0.45),
}
## The moons' own things that shine.
const SHINING := ["Frostbloom", "Cinderbloom", "Glowcap", "Rimeberry"]

## Index in the world's resource list; identical on every connected game.
var id := -1
var kind: int = Kind.TREE
## 1 is an ordinary tree or rock; 2 to 5 need skill and better tools.
var tier := 1
## "" for an ordinary one, or the name of what this region's own kind gives.
var special := ""
var stock := 4
## The region it stands in, which sets the colour of its light.
var region := 1
var visual: Node3D
var berries: Node3D
var shape: CollisionShape3D
var base_scale := Vector3.ONE
var fall: Tween


## `rng` must be used the same way whatever the tier, so that every game
## still places everything identically.
func setup(k: int, rng: RandomNumberGenerator, ground_height: float, t: int = 1, what: String = "", where: int = 1) -> void:
	region = clampi(where, 1, Mat.REGION_GLOW.size() - 1)
	kind = k
	tier = t
	special = what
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
			boulder.set_instance_shader_parameter("glow", light())
			if special != "":
				boulder.set_instance_shader_parameter("tint", SPECIAL_TINT[special].lerp(Color(grey, grey, grey), 0.25))
				_build_ore(stretch)
			elif tier > 1:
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
	for mesh in visual.find_children("*", "GeometryInstance3D", true, false):
		mesh.visibility_range_end = distance
		mesh.visibility_range_end_margin = 12.0


func prompt_text() -> String:
	if stock <= 0:
		return ""
	var text: String = "[E] %s %s" % [["Chop", "Mine", "Pick"][kind], label()]
	if special != "":
		text += "\nFound only in this region"
	if tier > 1:
		text += "\n%s level %d and a %s %s or better" % [SKILL[kind], Skills.TIER_LEVEL[tier], Skills.TIER_NAME[tier - 1], "axe" if kind == Kind.TREE else "pickaxe"]
	return text


## What this is called on screen.
func label() -> String:
	if special != "":
		return special.to_lower()
	match kind:
		Kind.TREE:
			return "tree" if tier == 1 else Items.WOOD[tier].to_lower() + " tree"
		Kind.ROCK:
			return "rock" if tier == 1 else Items.ORE[tier].to_lower()
	return "berries"


## What one swing yields.
func item() -> String:
	if special != "":
		return special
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
static func item_for(k: int, t: int, what: String = "") -> String:
	if what != "":
		return what
	match k:
		Kind.TREE:
			return Items.WOOD[t]
		Kind.ROCK:
			return Items.ORE[t]
	return "Berries"


## Whether the bush or plain rock with this id in this region is the
## region's own kind, and if so what it gives. Worked out from the id alone,
## so every game agrees and nothing else moves.
static func special_for(k: int, t: int, region: int, number: int) -> String:
	if region < 1 or region >= PLANT.size() or k == Kind.TREE or t != 1:
		return ""
	if float((number * 40503 + 977) % 1000) / 1000.0 >= (SPECIAL_SHARE if region < Realms.FIRST_REGION else Realms.SPECIAL_SHARE):
		return ""
	return PLANT[region] if k == Kind.BUSH else MINERAL[region]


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
	if tier > 1 and tier < 5:
		# Ore catches a light of its own, enough to find a seam by in the dark.
		ore.emission_enabled = true
		ore.emission = ORE_TINT[tier].lightened(0.25)
		ore.emission_energy_multiplier = 0.5
	if special != "":
		# Lumps of the mineral itself: dull salt, glassy flint and coal.
		ore = Mat.make(SPECIAL_TINT[special].lightened(0.12), 0.9 if special == "Salt" else 0.25)
		if special in Realms.MINERAL or special == Realms.STARHEART:
			# The moons' minerals are crystals that shine.
			ore = Mat.glowing(SPECIAL_TINT[special].lightened(0.2), 1.4)
	for n in 9:
		var a: float = own.randf() * TAU
		var up: float = own.randf_range(0.15, 0.9)
		var out: float = sqrt(1.0 - up * up) * 0.5
		var at := Vector3(cos(a) * out * stretch.x, 0.25 + up * 0.5 * stretch.y, sin(a) * out * stretch.z)
		var size := own.randf_range(0.12, 0.22)
		if special in ["Coal", "Flint"]:
			Mat.add_mesh(visual, Mat.box(Vector3.ONE), ore, at, Vector3(0.82, 1.12, 0.69) * size, Vector3(a, up, a))
		else:
			var length := 1.7 if special != "" and (special in Realms.MINERAL or special == Realms.STARHEART) else 1.0
			var shard := Mat.loft("ore_prism", [
				[Vector3.DOWN * 0.55, 0.34, 0.38, Color.WHITE],
				[Vector3.UP * 0.42, 0.43, 0.44, Color.WHITE],
				[Vector3.UP * 0.84, 0.01, 0.01, Color.WHITE],
			], 5, false)
			Mat.add_mesh(visual, shard, ore, at, Vector3(1, length, 1) * size, Vector3(0, -a, up - 1.15))



## The colour this glows: its region's, or for one of the better trees
## the colour of its own leaves, and the brighter the better the tree.
func light() -> Color:
	# On a moon every tree glows in the moon's own colour.
	if kind == Kind.TREE and tier > 1 and region < Realms.FIRST_REGION:
		var own: Color = LEAF_TINT[tier]
		return Color.from_hsv(own.h, minf(own.s, 0.75), 1.0)
	return Mat.REGION_GLOW[region]


func light_power() -> float:
	return 1.0 + 0.25 * (tier - 1) if kind == Kind.TREE else 0.8


func _leaves(mesh: Mesh, tint: Color, parent: Node3D, needles: bool = false) -> void:
	# Sea-green shade under the crowns. A few lowland trees bloom in
	# coral and pearl, chosen by resource ID without changing world seeds.
	tint = Color(tint.r * 0.88, tint.g * 0.94, tint.b * 1.25)
	if kind == Kind.TREE and not needles and tier == 1 and region == 1 and posmod(id, 5) == 1:
		tint = Color("e57592").lerp(Color("ffd6bb"),posmod(id, 13) / 16.0)
	if kind == Kind.TREE and tier > 1 and region < Realms.FIRST_REGION:
		tint = tint.lerp(LEAF_TINT[tier], 0.75)
	else:
		# Each region's woods have a cast of their own.
		tint = tint.lerp(Mat.REGION_LEAF[region], 0.0 if region == 1 else 0.55)
	var mi: MeshInstance3D = Mat.add_mesh(parent, mesh, Mat.foliage(needles), Vector3.ZERO)
	mi.set_instance_shader_parameter("tint", tint)
	mi.set_instance_shader_parameter("glow", light())
	mi.set_instance_shader_parameter("glow_power", light_power())


func _trunk(mesh: Mesh, parent: Node3D) -> void:
	var mi: MeshInstance3D = Mat.add_mesh(parent, mesh, Mat.living_bark(), Vector3.ZERO)
	mi.set_instance_shader_parameter("glow", light())
	mi.set_instance_shader_parameter("glow_power", light_power())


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
	_trunk(meshes[0], whole)
	_leaves(meshes[1], green, whole)


func _build_pine(rng: RandomNumberGenerator) -> void:
	var green := Color(rng.randf_range(0.1, 0.16), rng.randf_range(0.32, 0.42), rng.randf_range(0.17, 0.23))
	var whole := Node3D.new()
	whole.rotation.y = id * 2.4
	whole.scale = Vector3.ONE * 0.9
	visual.add_child(whole)
	var meshes: Array = Mat.pine(id)
	_trunk(meshes[0], whole)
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
	var red: StandardMaterial3D = Mat.make(Color(0.55, 0.05, 0.13), 0.3)
	if special in SHINING:
		red = Mat.glowing(SPECIAL_TINT[special], 0.7)
	elif special != "":
		red = Mat.make(SPECIAL_TINT[special], 0.6)
	if special == "Mushrooms" or special == "Glowcap":
		# A low tuft with the caps standing round it.
		whole.scale = Vector3(0.5, 0.3, 0.5)
	# Each plant repeats the same mesh and material twelve times. Keep
	# the placement RNG unchanged, and hide the whole crop on harvest.
	var crop: Mesh
	var spots: Array[Transform3D] = []
	var stems: Array[Transform3D] = []
	for i in 12:
		var a: float = rng.randf() * TAU
		var up: float = rng.randf_range(0.1, 0.85)
		var r: float = 0.74 * sqrt(1.0 - up * up)
		match special:
			"Mushrooms", "Glowcap":
				var out: float = 0.35 + up * 0.75
				var tall: float = 0.1 + (i % 3) * 0.07
				var stem := Vector3(cos(a) * out, 0, sin(a) * out)
				stems.append(Transform3D(Basis.from_scale(Vector3(0.047, tall, 0.047)), stem + Vector3.UP * tall * 0.5))
				crop = Mat.loft("velvet_cap", [
					[Vector3.DOWN * 0.025, 0.035, 0.035, Color.WHITE],
					[Vector3.ZERO, 0.117, 0.117, Color.WHITE],
					[Vector3.UP * 0.059, 0.081, 0.081, Color.WHITE],
					[Vector3.UP * 0.086, 0.005, 0.005, Color.WHITE],
				], 10)
				spots.append(Transform3D(Basis.from_euler(Vector3(up * 0.26, a, 0)), stem + Vector3.UP * tall))
			"Fireroot", "Cinderbloom", "Moorflax", "Frostbloom":
				var flame := special in ["Fireroot", "Cinderbloom"]
				var at := Vector3(cos(a) * r, 0.53 + up * 0.61, sin(a) * r)
				crop = _blossom(flame)
				spots.append(Transform3D(Basis.from_euler(Vector3(0, -a, up * 0.55 - 0.72)), at))
			"Rimeberry":
				crop = _berry_bunch()
				spots.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 1.65), Vector3(cos(a) * r, 0.5 + up * 0.6, sin(a) * r)))
			_:
				# A bunch of small berries on short stalks, turned each its own way.
				crop = _berry_bunch()
				spots.append(Transform3D(Basis(Vector3.UP, a * 3.0), Vector3(cos(a) * r, 0.45 + up * 0.58, sin(a) * r)))
	_crop_mesh(crop, red, spots)
	if not stems.is_empty():
		_crop_mesh(Mat.limb(), Mat.make(Color("eadcc2")), stems)


func _crop_mesh(mesh: Mesh, material: Material, spots: Array[Transform3D]) -> void:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = spots.size()
	for i in spots.size():
		instances.set_instance_transform(i, spots[i])
	var cluster := MultiMeshInstance3D.new()
	cluster.multimesh = instances
	cluster.material_override = material
	# The bush already casts a shadow. Its centimetre-scale fruit does
	# not need to run through every overlapping sun shadow cascade.
	cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	berries.add_child(cluster)


## Build a single shared mesh per bloom. Upright spikes for the warm
## regions and an open six-point star in the moors and peaks.
static func _blossom(flame: bool) -> ArrayMesh:
	var key := "field_flower_%s" % flame
	if not Mat._cache.has(key):
		var flower := Mat.LoftBatch.new()
		for i in 6:
			var turn := Basis(Vector3.UP, i * TAU / 6.0)
			if flame:
				turn = turn * Basis(Vector3.BACK, 0.76 + 0.24 * (i % 2))
			var first := flower.verts.size()
			flower.add([
				[Vector3.ZERO, 0.015, 0.012, Color.WHITE],
				[Vector3(0.078, 0.024, 0), 0.043, 0.017, Color.WHITE],
				[Vector3(0.145, 0.065, 0), 0.001, 0.002, Color.WHITE],
			], 5, false)
			for j in range(first, flower.verts.size()):
				flower.verts[j] = turn * flower.verts[j]
				flower.normals[j] = turn * flower.normals[j]
		Mat._cache[key] = flower.commit()
	return Mat._cache[key]


## Six berries hanging together, one mesh, so a bush draws as before.
static func _berry_bunch() -> ArrayMesh:
	if Mat._cache.has("berry_bunch"):
		return Mat._cache["berry_bunch"]
	# Assemble from CPU arrays once. At distance each berry keeps its
	# centre and radius but only needs eight triangles for the silhouette.
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 8
	ball.rings = 5
	var source := ball.get_mesh_arrays()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var distant := PackedInt32Array()
	var spots: Array = [Vector3(0.0, 0.0, 0.0), Vector3(0.04, -0.02, 0.01), Vector3(-0.03, -0.025, 0.03), Vector3(0.01, -0.05, -0.035), Vector3(-0.035, 0.01, -0.02), Vector3(0.03, 0.025, -0.02)]
	for i in spots.size():
		var size: float = [0.026, 0.024, 0.022, 0.02, 0.023, 0.018][i]
		var base := points.size()
		for p in source[Mesh.ARRAY_VERTEX]:
			points.append(spots[i] + p * size)
		normals.append_array(source[Mesh.ARRAY_NORMAL])
		for index in source[Mesh.ARRAY_INDEX]:
			indices.append(base + index)
		base = points.size()
		for axis in [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
			points.append(spots[i] + axis * size)
			normals.append(axis)
		for j in 4:
			var a := base + 2 + j
			var b := base + 2 + (j + 1) % 4
			distant.append_array([base, a, b, base + 1, b, a])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var bunch := ArrayMesh.new()
	bunch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.014: distant})
	Mat._cache["berry_bunch"] = bunch
	return Mat._cache["berry_bunch"]