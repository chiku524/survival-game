extends Node3D
## A market town: a palisade with four gates round a paved square, with the
## exchange stall, the bank, a smithy and a carter's wagon on it, houses,
## stalls, a well, and the people who live there. Inside the wall nothing can be hurt, built, or taken apart.
## Everything is laid out from the town's name, so every game agrees.

const Mat := preload("res://src/materials.gd")
const FolkScript := preload("res://src/townsfolk.gd")

const RADIUS := 20.0
## Half the width of a gateway, and of the road through it.
const GATE := 3.5
const ROAD := 1.7
## How far the paved square reaches, and how far a road runs beyond the wall.
const SQUARE := 9.0
const ROAD_OUT := 9.0
## The way in to each gate is kept clear of building this far beyond the
## wall, and this far to each side of the road's middle.
const WAY_OUT := 24.0
const WAY_HALF := 5.5
## Where the four houses stand, out from the middle on each diagonal.
const HOUSE_OUT := 14.5
const NAMES := ["Marta", "Orrin", "Hesk", "Lida", "Bram", "Sela", "Tobin", "Wren", "Ada", "Corwin", "Edda", "Falk", "Greta", "Ivo", "Jory", "Kesa", "Lorn", "Mirel", "Nessa", "Odo", "Perrin", "Runa", "Stell", "Tam"]

var town_name := ""
# Port blue, deepwood jade, kiln red, moor violet and glacial slate.
const ROOFS := ["228195", "287563", "ac482e", "654783", "54799f"]
const EAVES := ["254668", "193f38", "542c35", "352651", "24385c"]
const METALS := ["efaf55", "deb96c", "ffac4b", "d6a7df", "c2edff"]
var district := 0
var bare := false
var paving_cells := {}
var exchange: StaticBody3D
var bank: StaticBody3D
var board: StaticBody3D
var smith: StaticBody3D
var carter: StaticBody3D
## The people of the town, each a body to walk up to.
var folk: Array = []
var terrain
var rng := RandomNumberGenerator.new()
var solid: StaticBody3D


## True where the ground of a town is trodden bare: everywhere inside the
## wall, and along the four roads out. `at` is measured from the middle.
static func paved(at: Vector2) -> bool:
	if at.length() < RADIUS + 0.8:
		return true
	return minf(absf(at.x), absf(at.y)) < ROAD + 0.4 and maxf(absf(at.x), absf(at.y)) < RADIUS + ROAD_OUT


## True on the way in to one of the four gates, where nothing may be built
## so that a town cannot be shut in. `at` is measured from the middle.
static func way_in(at: Vector2) -> bool:
	return minf(absf(at.x), absf(at.y)) < WAY_HALF and maxf(absf(at.x), absf(at.y)) < RADIUS + WAY_OUT


func setup(title: String, ground, dedicated: bool = false, region: int = 1) -> void:
	district = clampi(region - 1, 0, ROOFS.size() - 1)
	bare = dedicated
	town_name = title
	terrain = ground
	rng.seed = hash("town " + title)
	solid = StaticBody3D.new()
	add_child(solid)
	var wood: Material = Mat.timber()

	# A tall banner in the middle, to be seen from far off.
	Mat.add_mesh(self, _post(0.1, 0.14, 9.0), wood, Vector3(0.0, 4.5, 0.0))
	Mat.add_mesh(self, Mat.sphere(), Mat.timber(Color(0.36, 0.27, 0.19)), Vector3(0.0, 9.02, 0.0), Vector3.ONE * 0.2)
	var flag := MeshInstance3D.new()
	flag.mesh = _flag_mesh()
	flag.material_override = _flag_material(Color(ROOFS[district]))
	flag.position = Vector3(0.08, 8.2, 0.0)
	add_child(flag)
	var sign := Label3D.new()
	sign.text = title
	sign.position.y = 9.8
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size = 0.012
	sign.font_size = 64
	sign.outline_size = 16
	add_child(sign)
	var glow := OmniLight3D.new()
	glow.position.y = 3.0
	glow.light_color = Color(1.0, 0.8, 0.5)
	glow.omni_range = RADIUS
	glow.light_energy = 0.8
	add_child(glow)

	exchange = _service("exchange", Vector3(-5.0, 0.0, 0.0))
	bank = _service("bank", Vector3(6.0, 0.0, 0.0))
	# The notice board faces whoever arrives.
	board = _service("board", Vector3(0.0, 0.0, 4.0))
	# Two that cost coins, at the back of the square.
	smith = _service("smith", Vector3(-6.2, 0.0, -5.2))
	carter = _service("carter", Vector3(6.6, 0.0, -5.4))

	_build_wall()
	if not dedicated:
		_festival_lines()
	_build_paving(dedicated)
	paving_cells.clear()
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_build_house(Vector3(sx, 0.0, sz) * HOUSE_OUT * 0.7071)
	_build_stall(Vector3(-4.5, 0.0, -11.5), Color(0.3, 0.4, 0.5), Color(0.68, 0.32, 0.22))
	_build_stall(Vector3(4.5, 0.0, -11.5), Color(0.36, 0.45, 0.3), Color(0.78, 0.66, 0.38))
	_build_well(Vector3(1.0, 0.0, -5.5))
	var lamp: Material = Mat.glowing(Color(1.0, 0.8, 0.45), 2.5)
	for at in [Vector3(-3.4, 0.0, 7.5), Vector3(3.4, 0.0, 7.5), Vector3(-3.4, 0.0, -7.5), Vector3(3.4, 0.0, -7.5)]:
		var foot: Vector3 = _on_ground(at)
		Mat.add_mesh(self, _post(0.065, 0.09, 2.6), wood, foot + Vector3(0.0, 1.3, 0.0))
		_lantern(foot + Vector3(0.0, 2.78, 0.0), lamp)
	for at in [Vector3(-5.8, 0.0, 5.2), Vector3(5.8, 0.0, 5.2)]:
		_solid_box(Vector3(1.7, 0.12, 0.45), _on_ground(at) + Vector3(0.0, 0.45, 0.0), wood, 0.0, Vector3(1.7, 0.5, 0.45), Vector3(0.0, -0.2, 0.0))
		for side in [-0.7, 0.7]:
			Mat.add_mesh(self, Mat.box(Vector3(0.12, 0.42, 0.4)), wood, _on_ground(at) + Vector3(side, 0.21, 0.0))

	# The people. Their names are dealt from one list, so no two in a town
	# share one.
	var names: Array = NAMES.duplicate()
	for i in names.size():
		var j: int = rng.randi_range(i, names.size() - 1)
		var held = names[i]
		names[i] = names[j]
		names[j] = held
	var door: Vector3 = Vector3(-1.0, 0.0, 1.0) * (HOUSE_OUT - 3.4) * 0.7071
	_batch_fittings()
	_person(names[0], "at the exchange", Vector3(-7.3, 0.0, 0.2), PI, [
		"Bring what you have to the stall. I keep five parts in a hundred of what a sale fetches.",
		"The price is what the last one paid. Sell what nobody else is selling.",
		"Things only found, never made, fetch the most. A pearl, a gem, something out of an old strongbox."])
	_person(names[1], "of the bank", Vector3(8.4, 0.0, 2.2), PI, [
		"Your box is the same box in every town, and nobody opens it but you.",
		"No blade is drawn inside the wall. Outside it, watch yourself.",
		"What is in the box is still there when you wake after dying. What is on your back is not."])
	_person(names[2], "stallkeeper", Vector3(-4.5, 0.0, -12.7), PI, [
		"Follow tracks the way they point and they bring you to the herd's ground, or to the den.",
		"Bears sleep at night and all winter. Creep, and one will not wake.",
		"Deer go in fives. Startle one and they all run."])
	_person(names[3], "stallkeeper", Vector3(4.5, 0.0, -12.7), PI, [
		"A storm puts out a fire that has no roof over it. One piece of wood lights it again.",
		"A raft on your back will carry you over deep water.",
		"Snow comes down as far as the Red Hills in winter. Dress for it or keep a fire."])
	_person(names[4], "of %s" % title, Vector3(2.9, 0.0, -5.0), -1.2, [
		"The old places have strongboxes. Coin in every one, and now and then something nobody can make.",
		"Better trees and better ore lie further from the middle of the island.",
		"Press Enter and speak. Words said aloud carry forty paces."])
	_person(names[5], "of %s" % title, door, atan2(door.x, door.z), [
		"Wolves keep near their den by day and range far at night.",
		"Found a civilization and you can build in stone, and call a piece of land your own.",
		"The board by the banner has work on it, new every day. The town pays better than the stall does."])
	_person(names[6], "the smith", Vector3(-4.3, 0.0, -4.2), PI, [
		"Whatever is worn, I mend for coin. No bench of yours, no bars of yours.",
		"Mend a thing yourself and it costs half of what it took to make. I ask more, and nothing else.",
		"A tool that breaks is gone. One that is only worn can be made new."])
	_person(names[7], "the carter", Vector3(8.7, 0.0, -3.9), PI, [
		"I go to every town, but I take nobody to one they have not walked to first.",
		"The fare goes by the road: ten coins for every hundred paces.",
		"What you carry rides with you."])


## Group identical fittings within this town only. Leave service bodies,
## labels, lights and animated villagers in their original scene hierarchy.
func _batch_fittings() -> void:
	var groups := {}
	for child in get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and child.get_child_count() == 0:
			var key := [child.mesh, child.material_override]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(child)
	for key in groups:
		if groups[key].size() < 3:
			continue
		var transforms := []
		for part in groups[key]:
			transforms.append(part.transform)
			part.free()
		_many(key[0], key[1], transforms)


## One of the things to use here, by its kind.
func service(kind: String) -> StaticBody3D:
	return {"exchange": exchange, "bank": bank, "board": board, "smith": smith, "carter": carter}[kind]


## A point on the ground, measured from the middle of the town.
func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, terrain.height_at(position.x + at.x, position.z + at.z) - position.y, at.z)


func _service(kind: String, offset: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_script(preload("res://src/service.gd"))
	add_child(body)
	body.position = _on_ground(offset)
	body.setup(kind)
	return body


func _person(title: String, role: String, at: Vector3, yaw: float, lines: Array) -> void:
	var body = FolkScript.new()
	add_child(body)
	body.position = _on_ground(at)
	body.setup(hash(town_name + title), title, role, yaw, lines, bare)
	folk.append(body)
	# The stallkeepers trade a glance and a greeting across the aisle.
	if not bare and folk.size() == 4:
		folk[2].neighbour = folk[3]
		folk[3].neighbour = folk[2]
		folk[3].responds = true


## A mesh with something solid where it is. `shape_size` and `shape_shift`
## make what is solid differ from what is seen.
func _solid_box(size: Vector3, at: Vector3, material: Material, yaw: float = 0.0, shape_size: Vector3 = Vector3.ZERO, shape_shift: Vector3 = Vector3.ZERO) -> void:
	if material != null:
		Mat.add_mesh(self, Mat.box(size), material, at, Vector3.ONE, Vector3(0.0, yaw, 0.0))
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size if shape_size == Vector3.ZERO else shape_size
	shape.shape = box
	shape.position = at + shape_shift
	shape.rotation.y = yaw
	solid.add_child(shape)


## Many of one mesh, drawn together.
func _many(mesh: Mesh, material: Material, xforms: Array, colors: Array = []) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not colors.is_empty()
	many.mesh = mesh
	many.instance_count = xforms.size()
	for i in xforms.size():
		many.set_instance_transform(i, xforms[i])
		if not colors.is_empty():
			many.set_instance_color(i, colors[i])
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = material
	add_child(shown)


## Sharpened logs all the way round, but for a gateway to each quarter with a
## lantern on either post and a beam across.
func _build_wall() -> void:
	var wood: Material = Mat.timber()
	var lamp: Material = Mat.glowing(Color(1.0, 0.8, 0.45), 2.5)
	var stake := CylinderMesh.new()
	stake.top_radius = 0.2
	stake.bottom_radius = 0.22
	stake.height = 1.0
	stake.radial_segments = 9
	stake.rings = 2
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0
	tip.bottom_radius = 0.2
	tip.height = 0.45
	tip.radial_segments = 9
	tip.rings = 1
	var roofs := []
	var logs: Array = []
	var tips: Array = []
	var gap: float = GATE / RADIUS
	for quarter in 4:
		var from: float = quarter * PI * 0.5 + gap
		var to: float = (quarter + 1) * PI * 0.5 - gap
		var count: int = ceili((to - from) * RADIUS / 0.42)
		for i in count + 1:
			var a: float = lerpf(from, to, float(i) / count)
			var foot: Vector3 = _on_ground(Vector3(cos(a), 0.0, sin(a)) * RADIUS)
			var tall: float = 2.7 + rng.randf() * 0.35
			# Sunk a little, so that no log stands clear of a slope.
			logs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, tall + 0.6, 1.0)), foot + Vector3(0.0, tall * 0.5 - 0.3, 0.0)))
			tips.append(Transform3D(Basis.IDENTITY, foot + Vector3(0.0, tall + 0.22, 0.0)))
		# What is solid: eight flat lengths to the quarter.
		for i in 8:
			var a: float = lerpf(from, to, (i + 0.5) / 8.0)
			var mid: Vector3 = _on_ground(Vector3(cos(a), 0.0, sin(a)) * RADIUS)
			_solid_box(Vector3((to - from) * RADIUS / 8.0 + 0.3, 5.0, 0.5), mid + Vector3(0.0, 1.5, 0.0), null, PI * 0.5 - a)
		# The gateway at the start of this quarter.
		var gate: float = quarter * PI * 0.5
		var posts: Array = []
		var high: float = -INF
		for side in [-1.0, 1.0]:
			posts.append(_on_ground(Vector3(cos(gate + side * gap), 0.0, sin(gate + side * gap)) * RADIUS))
			high = maxf(high, posts[-1].y)
		# Both posts reach the beam, however the ground lies between them.
		for post in posts:
			var tall: float = high + 4.5 - post.y + 0.8
			_solid_box(Vector3(0.45, tall, 0.45), Vector3(post.x, high + 4.5 - tall * 0.5, post.z), wood, PI * 0.5 - gate)
			# A lantern hung from an iron arm on the inside of each post.
			var hang: Vector3 = post + Vector3(-cos(gate) * 0.55, 3.0, -sin(gate) * 0.55)
			Mat.add_mesh(self, Mat.box(Vector3(0.04, 0.04, 0.5)), _iron(), post + Vector3(-cos(gate) * 0.38, 3.32, -sin(gate) * 0.38), Vector3.ONE, Vector3(0.0, atan2(-cos(gate), -sin(gate)), 0.0))
			_lantern(hang, lamp)
		var over: Vector3 = Vector3(cos(gate), 0.0, sin(gate)) * RADIUS * cos(gap)
		Mat.add_mesh(self, Mat.box(Vector3(GATE * 2.0 + 0.9, 0.35, 0.35)), wood, Vector3(over.x, high + 4.3, over.z), Vector3.ONE, Vector3(0.0, PI * 0.5 - gate, 0.0))
		var gateway := Transform3D(Basis(Vector3.UP, PI * 0.5 - gate), Vector3(over.x, high + 4.47, over.z))
		roofs.append(gateway)
	var gallery := _gate_roof(district)
	_many(gallery, Mat._cache["gate_finish"], roofs)
	# Each log leans a hair from upright and is a little thicker or thinner,
	# from a generator of its own so the rest of the town is laid out as before.
	var lean_rng := RandomNumberGenerator.new()
	lean_rng.seed = hash("stakes " + town_name)
	for i in logs.size():
		var tilt := Basis(Vector3(lean_rng.randf_range(-1.0, 1.0), 0.0, lean_rng.randf_range(-1.0, 1.0)).normalized(), lean_rng.randf_range(0.0, 0.035))
		var girth: float = lean_rng.randf_range(0.85, 1.12)
		var log_xf: Transform3D = logs[i]
		var tall: float = log_xf.basis.get_scale().y
		logs[i] = Transform3D(tilt * log_xf.basis.orthonormalized().scaled(Vector3(girth, tall, girth)), log_xf.origin)
		var tip_xf: Transform3D = tips[i]
		tips[i] = Transform3D(tilt.scaled(Vector3(girth, 1.0, girth)), log_xf.origin + tilt * (tip_xf.origin - log_xf.origin))
	_many(stake, Mat.bark(), logs)
	_many(tip, Mat.timber(Color(0.58, 0.48, 0.36)), tips)


# A tiled gallery and two copper-tipped lantern towers. Each course is
# a ring in the same mesh, instanced across all four gates. The bottom
# of the gallery rests on the old beam and leaves the passage clear.
static func _gate_roof(zone: int) -> ArrayMesh:
	var key := "gate_gallery_%d" % zone
	if Mat._cache.has(key):
		return Mat._cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gold := Color(METALS[zone])
	var blue := Color(EAVES[zone])
	var tile := Color(ROOFS[zone])
	var cream := Color("ffdf9b")
	var build := func(x: float, sides: int, layers: Array) -> void:
		for j in range(1, layers.size()):
			var lo: Array = layers[j - 1]
			var hi: Array = layers[j]
			for i in sides:
				var a := TAU * (i + 0.5) / sides
				var b := a + TAU / sides
				var left := Vector3(cos(a), 0, sin(a))
				var right := Vector3(cos(b), 0, sin(b))
				var bottom := Vector3(x, lo[0], 0)
				var top := Vector3(x, hi[0], 0)
				var scale_lo := Vector3(lo[1], 0, lo[2])
				var scale_hi := Vector3(hi[1], 0, hi[2])
				var p := bottom + scale_lo * left
				var q := bottom + scale_lo * right
				var r := top + scale_hi * left
				var s := top + scale_hi * right
				# The UV marks only the glass, so the lanterns glow after dusk.
				var glass: bool = hi[3] == cream
				st.set_color(hi[3])
				st.set_uv(Vector2(1 if glass else 0, 0))
				for vertex in [p, q, r, q, s, r]:
					st.add_vertex(vertex)
				if glass:
					st.set_color(blue)
					st.set_uv(Vector2.ZERO)
					var jamb := p + left * 0.018
					var crown := r + left * 0.018
					var width := Vector3(-left.z, 0, left.x) * 0.04
					for vertex in [jamb - width, jamb + width, crown - width, jamb + width, crown + width, crown - width]:
						st.add_vertex(vertex)
	build.call(0.0, 4, [
		[0, 5.72, 1.43], [0.09, 5.72, 1.43, gold], [0.18, 5.67, 1.38, blue],
		[0.48, 5.25, 0.73, tile], [0.83, 5.12, 0.16, blue], [0.9, 5.12, 0.14, gold],
		[0.91, 5.12, 0.005, gold]
	])
	for side in [-1, 1]:
		# Distinct silhouettes above the unchanged gate opening. Forest
		# pagodas, squat kiln caps, faceted moor domes and alpine spires.
		var crown: Array = [
			[-0.22, 0.51, 0.51], [0.17, 0.68, 0.68, blue], [0.25, 0.71, 0.71, gold],
			[0.78, 0.58, 0.58, blue], [0.94, 0.64, 0.64, gold],
			[1.52, 0.56, 0.56, cream], [1.61, 0.59, 0.59, blue],
			[1.68, 0.93, 0.93, gold], [1.78, 0.95, 0.95, blue],
			[2.15, 0.52, 0.52, tile], [2.6, 0.26, 0.26, blue],
			[2.66, 0.24, 0.24, gold], [3.1, 0.08, 0.08, tile],
			[3.26, 0.13, 0.13, gold], [3.58, 0.008, 0.008, gold]
		]
		match zone:
			1:
				crown.insert(10, [2.34, 0.86, 0.86, gold])
				crown.insert(11, [2.41, 0.87, 0.87, tile])
			2:
				crown.resize(9)
				crown.append_array([[2.22, 0.56, 0.56, gold], [2.67, 0.54, 0.54, blue], [2.78, 0.65, 0.65, gold], [2.81, 0.008, 0.008, blue]])
			3:
				crown[9] = [2.15, 0.91, 0.91, tile]
				crown[10] = [2.6, 0.6, 0.6, tile]
			4:
				crown[12] = [3.65, 0.12, 0.12, tile]
				crown[13] = [3.8, 0.19, 0.19, gold]
				crown[14] = [4.46, 0.008, 0.008, gold]
		build.call(side * 3.47, [8, 6, 4, 10, 6][zone], crown)
	# A gold-edged arch on each face, plus a pendant at the keystone.
	# These share the gallery draw call and leave the road clear.
	var strip := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
		st.set_color(tint)
		st.set_uv(Vector2(0.55 if tint == cream else 0.0, 0))
		for point in [a, b, c, b, d, c]:
			st.add_vertex(point)
	for face in [-1.0, 1.0]:
		for i in 32:
			var a := PI * i / 32.0
			var b := PI * (i + 1) / 32.0
			var p := Vector3(3.48 * cos(a), -2.24 + 1.92 * sin(a), 0.26 * face)
			var q := Vector3(3.48 * cos(b), -2.24 + 1.92 * sin(b), 0.26 * face)
			strip.call(p, q, Vector3(p.x, 0, p.z), Vector3(q.x, 0, q.z), blue)
			var lip := Vector3(0, -0.065, 0)
			strip.call(p, q, p + lip, q + lip, gold)
			strip.call(p, q, p - Vector3(0, 0, p.z), q - Vector3(0, 0, q.z), tile)
		for layer in 3:
			var mid := Vector3(0, -0.22, (0.34 + layer * 0.015) * face)
			var span: Vector3 = Vector3.RIGHT * [0.55, 0.46, 0.19][layer]
			var tip: Vector3 = Vector3.UP * [0.65, 0.54, 0.36][layer]
			strip.call(mid + tip, mid + span, mid - span, mid - tip, [gold, blue, cream][layer])
	st.generate_normals()
	st.index()
	if Mat._cache.has("gate_finish"):
		Mat._cache[key] = st.commit()
		return Mat._cache[key]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/myth.gdshaderinc"
#include "res://shaders/toon.gdshaderinc"
void fragment() {
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.76;
	EMISSION = vec3(1.0, 0.49, 0.115) * night * UV.x * 2.1;
}
"""
	var finish := ShaderMaterial.new()
	finish.shader = shader
	Mat._cache["gate_finish"] = finish
	Mat._cache[key] = st.commit()
	return Mat._cache[key]


## Flagstones over the square and along the four roads. They are drawn as
## one mesh that lies on the ground as it is drawn, each stone a little above
## it, so no stone sticks up or leaves a gap under it on a slope.
func _build_paving(dedicated: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not dedicated:
		# Lay mortar in the square so bright turf does not show through the
		# joints. Follow the terrain grid's diagonal in the same draw call.
		st.set_color(Color("716678"))
		for x in range(-9, 9):
			for z in range(-9, 9):
				if Vector2(x + 0.5, z + 0.5).length() >= SQUARE:
					continue
				var corner := Vector3(x, 0, z)
				for offset in [Vector3.ZERO, Vector3.RIGHT, Vector3.BACK, Vector3.RIGHT, Vector3.RIGHT + Vector3.BACK, Vector3.BACK]:
					var p: Vector3 = corner + offset
					p.y = _ground(p) + 0.012
					st.add_vertex(p)
	var sett_rng := RandomNumberGenerator.new()
	sett_rng.seed = hash("setts " + town_name)
	var lay := func(x: float, z: float) -> void:
		var at := Vector3(x + rng.randf_range(-0.1, 0.1), 0.0, z + rng.randf_range(-0.1, 0.1))
		# No road is laid on the beach or into the water.
		if _on_ground(at).y + position.y < 1.5:
			return
		# Pack the joints along the road too. Sample the surface under
		# each half-metre of the bed, keeping the edges of the road ragged.
		if not dedicated and x * x + z * z >= SQUARE * SQUARE:
			st.set_color(Color("76645f"))
			var pitch := Vector3(0.50, 0, 0.55) if absf(x) > absf(z) else Vector3(0.55, 0, 0.50)
			for dx in [-pitch.x, 0.0]:
				for dz in [-pitch.z, 0.0]:
					for offset in [Vector3.ZERO, Vector3.RIGHT, Vector3.BACK, Vector3.RIGHT, Vector3.RIGHT + Vector3.BACK, Vector3.BACK]:
						var p: Vector3 = Vector3(x + dx, 0, z + dz) + offset * pitch
						p.y = _ground(p) + 0.011
						st.add_vertex(p)
		var turn: float = rng.randf_range(-0.14, 0.14)
		var along := Vector3(cos(turn), 0.0, sin(turn)) * rng.randf_range(0.43, 0.52)
		var across := Vector3(-sin(turn), 0.0, cos(turn)) * rng.randf_range(0.43, 0.52)
		var shade: float = rng.randf_range(0.8, 1.15)
		# Keep all draws from the town RNG above, so the same people
		# receive the same names even when we omit the paving meshes.
		if dedicated:
			return
		# Four setts to each place a stone was once laid, each its own size,
		# turn, and shade of grey, warm or cool.
		for k in 4:
			var corner := Vector3(-0.5 if k % 2 == 0 else 0.5, 0.0, -0.5 if k < 2 else 0.5)
			var mid: Vector3 = at + along * corner.x + across * corner.z
			var twist: float = sett_rng.randf_range(-0.12, 0.12)
			var size_a: float = sett_rng.randf_range(0.91, 0.97) * 0.5
			var size_b: float = sett_rng.randf_range(0.91, 0.97) * 0.5
			var stone: Color = Color(0.73, 0.65, 0.54).lerp(Color(0.53, 0.60, 0.70), sett_rng.randf()) * shade * sett_rng.randf_range(0.86, 1.1)
			_slab(st, mid, along.rotated(Vector3.UP, twist) * size_a, across.rotated(Vector3.UP, twist) * size_b, stone)
	for ix in range(-9, 10):
		for iz in range(-9, 10):
			if Vector2(ix, iz).length() < SQUARE:
				lay.call(float(ix), float(iz))
	for quarter in 4:
		var along := Vector2(cos(quarter * PI * 0.5), sin(quarter * PI * 0.5))
		var across := Vector2(-along.y, along.x)
		var t: float = SQUARE
		while t < RADIUS + ROAD_OUT:
			# The road frays out to nothing at its far end.
			var ragged: float = clampf((t - RADIUS - ROAD_OUT * 0.4) / (ROAD_OUT * 0.6), 0.0, 1.0)
			for lane in [-1.1, 0.0, 1.1]:
				if rng.randf() >= ragged * 0.8:
					var p: Vector2 = along * t + across * lane
					lay.call(p.x, p.y)
			t += 1.0
	if dedicated:
		return
	st.generate_normals()
	var paving := MeshInstance3D.new()
	paving.mesh = st.commit()
	paving.material_override = _paving_material()
	add_child(paving)


## How high a stone's top is over the ground, and how far its edge goes in.
const SLAB_PROUD := 0.033
const SLAB_SINK := 0.06
## Points across a stone, each way, so that it follows the ground.
const SLAB_POINTS := 2


## One flagstone: its top follows the ground, and its edges go down into it.
## `along` and `across` are half its width each way.
func _slab(st: SurfaceTool, mid: Vector3, along: Vector3, across: Vector3, color: Color) -> void:
	var n: int = SLAB_POINTS
	var top := []
	var bottom := []
	for j in n + 1:
		for i in n + 1:
			var p: Vector3 = mid + along * (2.0 * i / n - 1.0) + across * (2.0 * j / n - 1.0)
			# The corners are worn a little lower than the middle.
			var worn: float = 0.005 * (absf(2.0 * i / n - 1.0) + absf(2.0 * j / n - 1.0))
			var y := _ground(p)
			top.append(Vector3(p.x, y + SLAB_PROUD - worn, p.z))
			bottom.append(Vector3(p.x, y - SLAB_SINK, p.z))
	st.set_color(color)
	for j in n:
		for i in n:
			var a: Vector3 = top[j * (n + 1) + i]
			var b: Vector3 = top[j * (n + 1) + i + 1]
			var c: Vector3 = top[(j + 1) * (n + 1) + i]
			var d: Vector3 = top[(j + 1) * (n + 1) + i + 1]
			for v in [a, b, c, b, d, c]:
				st.add_vertex(v)
	# The four edges, darker, going down below the ground.
	st.set_color(color * 0.62)
	var ring := []
	for i in n:
		ring.append(i)
	for j in n:
		ring.append(j * (n + 1) + n)
	for i in range(n, 0, -1):
		ring.append(n * (n + 1) + i)
	for j in range(n, 0, -1):
		ring.append(j * (n + 1))
	for k in ring.size():
		var a: Vector3 = top[ring[k]]
		var b: Vector3 = top[ring[(k + 1) % ring.size()]]
		var a_low: Vector3 = bottom[ring[k]]
		var b_low: Vector3 = bottom[ring[(k + 1) % ring.size()]]
		for v in [a, a_low, b, b, a_low, b_low]:
			st.add_vertex(v)


## The ground as drawn, in the town's own space.
func _ground(p: Vector3) -> float:
	return terrain.ground_at(position.x + p.x, position.z + p.z, paving_cells) - position.y


## Stone with a faint mottle, the colour of each stone carried on its points.
const PAVING_SHADER := """
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float broad = texture(noise_tex, wpos.xz * 0.35).r;
	float fine = texture(noise_tex, wpos.xz * 2.7).r;
	float grit = texture(noise_tex, wpos.xz * 11.0).r;
	// The stone colours are given as seen, so made linear here.
	vec3 col = pow(COLOR.rgb, vec3(2.2)) * mix(0.78, 1.12, broad) * mix(0.9, 1.06, fine) * mix(0.9, 1.05, grit);
	// Mud and moss work in from the edges, and lie in the low places.
	float dirt = smoothstep(0.55, 0.8, broad * 0.6 + fine * 0.4);
	col = mix(col, vec3(0.06, 0.05, 0.035), dirt * 0.35);
	col = mix(col, vec3(0.05, 0.07, 0.03), smoothstep(0.62, 0.78, fine) * smoothstep(0.4, 0.7, broad) * 0.3);
	ALBEDO = col;
	ROUGHNESS = mix(0.82, 0.95, grit);
	// Pitted and worn: tilt the normal by the grain of the stone.
	float height = fine * 0.004 + grit * 0.0015;
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""


func _paving_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = PAVING_SHADER
	m.shader = shader
	m.set_shader_parameter("noise_tex", Mat.noise_texture())
	return m


## Two garlands from the flagpole to the square. Batch the fabric
## and cords into one mesh, without physics or shared random draws.
func _festival_lines() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette := [Color("18bcb3"), Color("ffbf51"), Color("e95355"), Color("fff1ca")]
	for side in [-1, 1]:
		var base := _on_ground(Vector3(side * 8.4, 0, 1.0))
		Mat.add_mesh(self, _post(0.055, 0.09, 4.4), Mat.timber(), base + Vector3.UP * 2.2)
		var end := base + Vector3.UP * 4.4
		var points := PackedVector3Array()
		for i in 33:
			var t := i / 32.0
			points.append(Vector3.UP * 7.1 + (end - Vector3.UP * 7.1) * t - Vector3.UP * (4.6 * t * (1.0 - t)))
		for i in 32:
			var a := points[i]
			var b := points[i + 1]
			var drop := Vector3.DOWN * 0.033
			st.set_color(Color("714334"))
			for v in [a, b, a + drop, b, b + drop, a + drop]:
				st.add_vertex(v)
			if i % 2 == 0:
				st.set_color(palette[((i >> 1) + side + 1) % 4])
				for v in [a + drop, b + drop, (a + b) * 0.5 + Vector3.DOWN * 0.52]:
					st.add_vertex(v)
	st.generate_normals()
	var fabric := StandardMaterial3D.new()
	fabric.vertex_color_use_as_albedo = true
	fabric.vertex_color_is_srgb = true
	fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	Mat.add_mesh(self, st.commit(), fabric, Vector3.ZERO)


## A half-timbered house under glazed slate, its door towards the square.
func _build_house(at: Vector3) -> void:
	var house := Node3D.new()
	add_child(house)
	house.position = _on_ground(at)
	house.rotation.y = atan2(at.x, at.z)
	var plaster := Mat.make(Color("ffe2b1"), 0.91)
	var beams := []
	var tile := Mat.slates(Color(ROOFS[district]) if at.x * at.z > 0 else Color(ROOFS[district]).lerp(Color(EAVES[district]), 0.42))
	for x in [-2.44, -1.54, -0.26, 2.44]:
		beams.append(house.transform * Transform3D(Basis.from_scale(Vector3(0.14, 2.5, 0.16)), Vector3(x, 1.63, -2.0)))
	for y in [0.51, 2.53, 2.76]:
		beams.append(house.transform * Transform3D(Basis.from_scale(Vector3(5.24, 0.12, 4.22)), Vector3(0, y, 0)))
	# Corner posts, braces and deep eaves use the same instanced timbers.
	var panes := []
	for sign_x in [-1.0, 1.0]:
		var wall_x: float = sign_x * 2.5
		for z in [-1.95, -0.68, 0.68, 1.95]:
			beams.append(house.transform * Transform3D(Basis.from_scale(Vector3(0.16, 2.15, 0.14)), Vector3(wall_x, 1.5, z)))
		for sign_z in [-1.0, 1.0]:
			var brace := Basis(Vector3.RIGHT, sign_z * 0.52) * Basis.from_scale(Vector3(0.14, 2.13, 0.115))
			beams.append(house.transform * Transform3D(brace, Vector3(wall_x, 1.51, sign_z * 1.32)))
			beams.append(house.transform * Transform3D(Basis.from_scale(Vector3(0.22, 0.15, 1.45)), Vector3(wall_x, 1.62 + sign_z * 0.55, 0)))
		beams.append(house.transform * Transform3D(Basis.from_scale(Vector3(0.16, 1.1, 0.06)), Vector3(wall_x, 1.62, 0)))
		beams.append(house.transform * Transform3D(Basis.from_scale(Vector3(5.91, 0.14, 0.16)), Vector3(0, 2.75, 2.38 * sign_x)))
		panes.append(house.transform * Transform3D(Basis.from_scale(Vector3(0.055, 1.04, 1.23)), Vector3(wall_x, 1.62, 0)))
	_many(Mat.box(Vector3.ONE), Mat.glowing(Color("ffdba1"), 0.48), panes)
	_many(Mat.box(Vector3.ONE), Mat.timber(Color("623846")), beams)
	Mat.add_mesh(house, Mat.box(Vector3(5.98, 0.12, 0.18)), Mat.make(Color("e6a453"), 0.4), Vector3(0, 4.65, 0))
	var dark: Material = Mat.make(Color(0.16, 0.12, 0.09), 0.8)
	# The walls go down into the ground, so a slope shows no gap under them.
	Mat.add_mesh(house, Mat.box(Vector3(5.0, 3.8, 4.0)), plaster, Vector3(0.0, 0.9, 0.0))
	Mat.add_mesh(house, Mat.box(Vector3(5.3, 1.6, 4.3)), Mat.masonry(), Vector3(0.0, -0.4, 0.0))
	var roof := PrismMesh.new()
	roof.size = Vector3(4.9, 1.9, 5.9)
	Mat.add_mesh(house, roof, tile, Vector3(0.0, 3.72, 0.0), Vector3.ONE, Vector3(0.0, PI * 0.5, 0.0))
	Mat.add_mesh(house, Mat.box(Vector3(1.0, 1.9, 0.08)), dark, Vector3(-0.9, 1.35, -2.01))
	Mat.add_mesh(house, Mat.box(Vector3(1.0, 0.8, 0.06)), Mat.glowing(Color(1.0, 0.75, 0.4), 0.7), Vector3(1.2, 1.7, -2.01))
	for bar in [Vector3(1.0, 0.07, 0.09), Vector3(0.07, 0.8, 0.09)]:
		Mat.add_mesh(house, Mat.box(bar), dark, Vector3(1.2, 1.7, -2.02))
	Mat.add_mesh(house, Mat.box(Vector3(0.7, 1.6, 0.7)), Mat.masonry(Color(0.4, 0.38, 0.37)), Vector3(1.6, 4.0, 0.9))
	_solid_box(Vector3(5.0, 5.0, 4.0), house.position + Vector3(0.0, 1.5, 0.0), null, house.rotation.y)


## A stall that is only for show: a counter under an awning, with wares.
func _build_stall(at: Vector3, awning: Color, wares: Color) -> void:
	var foot: Vector3 = _on_ground(at)
	var wood: Material = Mat.planks()
	_solid_box(Vector3(2.6, 0.9, 1.0), foot + Vector3(0.0, 0.45, 0.0), wood)
	for x in [-1.25, 1.25]:
		for z in [-0.6, 0.6]:
			Mat.add_mesh(self, Mat.box(Vector3(0.12, 2.5, 0.12)), Mat.timber(), foot + Vector3(x, 1.25, z))
	Mat.market_canopy(self, foot, awning)
	for i in 5:
		Mat.add_mesh(self, Mat.sphere(), Mat.make(wares.lerp(Color(0.5, 0.4, 0.3), rng.randf() * 0.4), 0.8), foot + Vector3(-0.9 + i * 0.45, 1.0, rng.randf_range(-0.2, 0.2)), Vector3(0.3, 0.24, 0.3))
	# A barrel beside it.
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.32
	barrel.bottom_radius = 0.32
	barrel.height = 0.9
	barrel.radial_segments = 10
	Mat.add_mesh(self, barrel, wood, foot + Vector3(1.95, 0.45, 0.2))
	_solid_box(Vector3(0.6, 0.9, 0.6), foot + Vector3(1.95, 0.45, 0.2), null)


## A stone well under a little roof.
func _build_well(at: Vector3) -> void:
	var foot: Vector3 = _on_ground(at)
	var ring := CylinderMesh.new()
	ring.top_radius = 1.0
	ring.bottom_radius = 1.05
	ring.height = 1.3
	ring.radial_segments = 14
	Mat.add_mesh(self, ring, Mat.masonry(), foot + Vector3(0.0, 0.25, 0.0))
	var water := CylinderMesh.new()
	water.top_radius = 0.78
	water.bottom_radius = 0.78
	water.height = 0.04
	water.radial_segments = 14
	Mat.add_mesh(self, water, Mat.make(Color(0.05, 0.38, 0.46), 0.15), foot + Vector3(0.0, 0.9, 0.0))
	for side in [-1.0, 1.0]:
		Mat.add_mesh(self, Mat.box(Vector3(0.14, 2.3, 0.14)), Mat.timber(), foot + Vector3(side * 0.95, 1.15, 0.0))
	var roof := PrismMesh.new()
	roof.size = Vector3(1.5, 0.7, 2.5)
	Mat.add_mesh(self, roof, Mat.thatch(), foot + Vector3(0.0, 2.6, 0.0), Vector3.ONE, Vector3(0.0, PI * 0.5, 0.0))
	Mat.add_mesh(self, Mat.box(Vector3(1.9, 0.1, 0.1)), Mat.timber(), foot + Vector3(0.0, 2.0, 0.0))
	_solid_box(Vector3(1.9, 2.0, 1.9), foot + Vector3(0.0, 0.5, 0.0), null)


## A round post or pole, `bottom` thick at the foot and `top` at the head,
## centred on its middle.
static func _post(top: float, bottom: float, tall: float) -> CylinderMesh:
	var key := "town_post_%.2f_%.2f_%.1f" % [top, bottom, tall]
	if not Mat._cache.has(key):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = tall
		m.radial_segments = 10
		Mat._cache[key] = m
	return Mat._cache[key]


static func _iron() -> StandardMaterial3D:
	var m: StandardMaterial3D = Mat.make(Color(0.12, 0.11, 0.1), 0.6)
	m.metallic = 0.7
	return m


## A lantern: an iron frame and cap round panes lit from within, hanging
## with its middle at `at`.
func _lantern(at: Vector3, lamp: Material) -> void:
	var iron: StandardMaterial3D = _iron()
	Mat.add_mesh(self, Mat.box(Vector3(0.15, 0.22, 0.15)), lamp, at)
	for corner in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
		Mat.add_mesh(self, Mat.box(Vector3(0.025, 0.26, 0.025)), iron, at + corner * 0.085)
	Mat.add_mesh(self, Mat.box(Vector3(0.22, 0.03, 0.22)), iron, at + Vector3(0.0, -0.13, 0.0))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.02
	cap.bottom_radius = 0.15
	cap.height = 0.1
	cap.radial_segments = 4
	Mat.add_mesh(self, cap, iron, at + Vector3(0.0, 0.18, 0.0), Vector3.ONE, Vector3(0.0, PI * 0.25, 0.0))
	Mat.add_mesh(self, Mat.box(Vector3(0.05, 0.05, 0.05)), iron, at + Vector3(0.0, 0.25, 0.0))


## A banner of cloth, fixed along its left edge, finely divided so that it
## can ripple in the wind.
static func _flag_mesh() -> PlaneMesh:
	if not Mat._cache.has("town_flag"):
		var m := PlaneMesh.new()
		m.size = Vector2(1.8, 1.1)
		m.subdivide_width = 16
		m.subdivide_depth = 8
		m.orientation = PlaneMesh.FACE_Z
		m.center_offset = Vector3(0.9, 0.0, 0.0)
		Mat._cache["town_flag"] = m
	return Mat._cache["town_flag"]


const FLAG_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 cloth : source_color = vec3(0.7, 0.52, 0.2);
varying float free_end;
void vertex() {
	// Still at the pole; more and more free towards the far end.
	free_end = clamp(VERTEX.x / 1.8, 0.0, 1.0);
	float wave = sin(VERTEX.x * 3.2 - TIME * 4.0) * 0.12 + sin(VERTEX.x * 6.1 - TIME * 6.3 + VERTEX.y * 2.0) * 0.04;
	VERTEX.z += wave * free_end;
	// The free corner sags a little.
	VERTEX.y -= free_end * free_end * 0.08;
	NORMAL = normalize(vec3(-cos(VERTEX.x * 3.2 - TIME * 4.0) * 0.38 * free_end, 0.0, 1.0));
}
void fragment() {
	float weave = texture(noise_tex, UV * vec2(40.0, 25.0)).r;
	float fade = texture(noise_tex, UV * 0.8).r;
	vec3 col = cloth * mix(0.86, 1.06, weave) * mix(0.82, 1.08, fade);
	// The hem is stitched in a darker thread.
	float hem = step(0.94, max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0);
	// The crescent and four-pointed ember are drawn in flag space.
	vec2 p = (UV - 0.5) * vec2(1.64, 1.0);
	float moon = (1.0 - smoothstep(0.28, 0.30, length(p))) * smoothstep(0.235, 0.255, length(p - vec2(0.105, -0.065)));
	vec2 ray = sqrt(abs(p - vec2(0.13, -0.05)));
	float star = 1.0 - smoothstep(0.37, 0.42, ray.x + ray.y);
	float gold = max(hem, max(moon, star));
	col = mix(col, vec3(1.0, 0.63, 0.18), gold);
	EMISSION = vec3(0.38, 0.16, 0.025) * gold;
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	BACKLIGHT = col * 0.6;
}
"""


static func _flag_material(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = FLAG_SHADER
	m.shader = shader
	m.set_shader_parameter("noise_tex", Mat.noise_texture())
	m.set_shader_parameter("cloth", color)
	return m
