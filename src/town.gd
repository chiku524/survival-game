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


func setup(title: String, ground) -> void:
	town_name = title
	terrain = ground
	rng.seed = hash("town " + title)
	solid = StaticBody3D.new()
	add_child(solid)
	var wood: Material = Mat.timber()

	# A tall banner in the middle, to be seen from far off.
	Mat.add_mesh(self, Mat.box(Vector3(0.22, 9.0, 0.22)), wood, Vector3(0.0, 4.5, 0.0))
	Mat.add_mesh(self, Mat.box(Vector3(1.8, 1.1, 0.06)), Mat.make(Color(0.85, 0.65, 0.15), 0.8), Vector3(1.0, 8.2, 0.0))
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
	_build_paving()
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_build_house(Vector3(sx, 0.0, sz) * HOUSE_OUT * 0.7071)
	_build_stall(Vector3(-4.5, 0.0, -11.5), Color(0.2, 0.42, 0.62), Color(0.75, 0.3, 0.2))
	_build_stall(Vector3(4.5, 0.0, -11.5), Color(0.3, 0.52, 0.25), Color(0.85, 0.75, 0.4))
	_build_well(Vector3(1.0, 0.0, -5.5))
	var lamp: Material = Mat.glowing(Color(1.0, 0.8, 0.45), 2.5)
	for at in [Vector3(-3.4, 0.0, 7.5), Vector3(3.4, 0.0, 7.5), Vector3(-3.4, 0.0, -7.5), Vector3(3.4, 0.0, -7.5)]:
		var foot: Vector3 = _on_ground(at)
		Mat.add_mesh(self, Mat.box(Vector3(0.16, 2.6, 0.16)), wood, foot + Vector3(0.0, 1.3, 0.0))
		Mat.add_mesh(self, Mat.sphere(), lamp, foot + Vector3(0.0, 2.75, 0.0), Vector3.ONE * 0.3)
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
	body.setup(hash(town_name + title), title, role, yaw, lines)
	folk.append(body)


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
	stake.radial_segments = 7
	stake.rings = 1
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0
	tip.bottom_radius = 0.2
	tip.height = 0.45
	tip.radial_segments = 7
	tip.rings = 1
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
			Mat.add_mesh(self, Mat.sphere(), lamp, post + Vector3(-cos(gate) * 0.4, 3.1, -sin(gate) * 0.4), Vector3.ONE * 0.32)
		var over: Vector3 = Vector3(cos(gate), 0.0, sin(gate)) * RADIUS * cos(gap)
		Mat.add_mesh(self, Mat.box(Vector3(GATE * 2.0 + 0.9, 0.35, 0.35)), wood, Vector3(over.x, high + 4.3, over.z), Vector3.ONE, Vector3(0.0, PI * 0.5 - gate, 0.0))
	_many(stake, wood, logs)
	_many(tip, wood, tips)


## Flagstones over the square and along the four roads. They are drawn as
## one mesh that lies on the ground as it is drawn, each stone a little above
## it, so no stone sticks up or leaves a gap under it on a slope.
func _build_paving() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lay := func(x: float, z: float) -> void:
		var at := Vector3(x + rng.randf_range(-0.1, 0.1), 0.0, z + rng.randf_range(-0.1, 0.1))
		# No road is laid on the beach or into the water.
		if _on_ground(at).y + position.y < 1.5:
			return
		var turn: float = rng.randf_range(-0.2, 0.2)
		var along := Vector3(cos(turn), 0.0, sin(turn)) * rng.randf_range(0.43, 0.52)
		var across := Vector3(-sin(turn), 0.0, cos(turn)) * rng.randf_range(0.43, 0.52)
		var shade: float = rng.randf_range(0.8, 1.15)
		_slab(st, at, along, across, Color(0.47, 0.46, 0.44) * shade)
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
	st.generate_normals()
	var paving := MeshInstance3D.new()
	paving.mesh = st.commit()
	paving.material_override = _paving_material()
	add_child(paving)


## How high a stone's top is over the ground, and how far its edge goes in.
const SLAB_PROUD := 0.05
const SLAB_SINK := 0.06
## Points across a stone, each way, so that it follows the ground.
const SLAB_POINTS := 4


## One flagstone: its top follows the ground, and its edges go down into it.
## `along` and `across` are half its width each way.
func _slab(st: SurfaceTool, mid: Vector3, along: Vector3, across: Vector3, color: Color) -> void:
	var n: int = SLAB_POINTS
	var top := []
	for j in n + 1:
		for i in n + 1:
			var p: Vector3 = mid + along * (2.0 * i / n - 1.0) + across * (2.0 * j / n - 1.0)
			# The corners are worn a little lower than the middle.
			var worn: float = 0.012 * (absf(2.0 * i / n - 1.0) + absf(2.0 * j / n - 1.0))
			top.append(Vector3(p.x, _ground(p) + SLAB_PROUD - worn, p.z))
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
		var a_low := Vector3(a.x, _ground(a) - SLAB_SINK, a.z)
		var b_low := Vector3(b.x, _ground(b) - SLAB_SINK, b.z)
		for v in [a, a_low, b, b, a_low, b_low]:
			st.add_vertex(v)


## The ground as drawn, in the town's own space.
func _ground(p: Vector3) -> float:
	return terrain.ground_at(position.x + p.x, position.z + p.z) - position.y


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
	// The stone colours are given as seen, so made linear here.
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * mix(0.78, 1.12, broad) * mix(0.9, 1.06, fine);
	ROUGHNESS = 0.9;
}
"""


func _paving_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = PAVING_SHADER
	m.shader = shader
	m.set_shader_parameter("noise_tex", Mat.noise_texture())
	return m


## A plank house under thatch, its door towards the square.
func _build_house(at: Vector3) -> void:
	var house := Node3D.new()
	add_child(house)
	house.position = _on_ground(at)
	house.rotation.y = atan2(at.x, at.z)
	var planks: Material = Mat.planks()
	var dark: Material = Mat.make(Color(0.16, 0.12, 0.09), 0.8)
	# The walls go down into the ground, so a slope shows no gap under them.
	Mat.add_mesh(house, Mat.box(Vector3(5.0, 3.8, 4.0)), planks, Vector3(0.0, 0.9, 0.0))
	Mat.add_mesh(house, Mat.box(Vector3(5.3, 1.6, 4.3)), Mat.masonry(), Vector3(0.0, -0.4, 0.0))
	var roof := PrismMesh.new()
	roof.size = Vector3(4.9, 1.9, 5.9)
	Mat.add_mesh(house, roof, Mat.thatch(), Vector3(0.0, 3.72, 0.0), Vector3.ONE, Vector3(0.0, PI * 0.5, 0.0))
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
	Mat.add_mesh(self, Mat.box(Vector3(3.0, 0.08, 1.7)), Mat.make(awning, 0.9), foot + Vector3(0.0, 2.55, 0.0))
	Mat.add_mesh(self, Mat.box(Vector3(0.6, 0.08, 1.72)), Mat.make(Color(0.92, 0.9, 0.82), 0.9), foot + Vector3(0.0, 2.56, 0.0))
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
	Mat.add_mesh(self, water, Mat.make(Color(0.07, 0.12, 0.16), 0.15), foot + Vector3(0.0, 0.9, 0.0))
	for side in [-1.0, 1.0]:
		Mat.add_mesh(self, Mat.box(Vector3(0.14, 2.3, 0.14)), Mat.timber(), foot + Vector3(side * 0.95, 1.15, 0.0))
	var roof := PrismMesh.new()
	roof.size = Vector3(1.5, 0.7, 2.5)
	Mat.add_mesh(self, roof, Mat.thatch(), foot + Vector3(0.0, 2.6, 0.0), Vector3.ONE, Vector3(0.0, PI * 0.5, 0.0))
	Mat.add_mesh(self, Mat.box(Vector3(1.9, 0.1, 0.1)), Mat.timber(), foot + Vector3(0.0, 2.0, 0.0))
	_solid_box(Vector3(1.9, 2.0, 1.9), foot + Vector3(0.0, 0.5, 0.0), null)
