extends StaticBody3D
## Procedural island: a noise heightmap that sinks below the water near the
## edges, covered in grass and surrounded by sea. The same seed always gives
## the same island, which is what keeps multiplayer worlds identical.
##
## The island is split into five regions. Players start in the south, in the
## first; each one further from there is higher, wilder, and richer.
##
## The island is far too large to build at once. The ground a player walks on
## is made a piece at a time as they come near and dropped when they have
## gone; one coarse sheet stands in for everything further off.

const Mat := preload("res://src/materials.gd")

const SIZE := 2560.0
## The island is cut into square pieces this wide. Ground, and the trees and
## rocks on it, are made and kept by the piece.
const PIECE := 64.0
const PIECES := 40
## Metres between the points of the ground that is walked on.
const STEP := 2.0
## How many pieces away from the player the walked-on ground reaches.
const GROUND_REACH := 5
## Metres between the points of the far-off sheet, and how far it is sunk so
## that it never shows through the real ground.
const FAR_STEP := 20.0
const FAR_SINK := 1.2
const REGIONS := 5
const REGION_NAME := ["", "Meadowlands", "Deepwood", "Red Hills", "Ironmoor", "Starfall Peaks"]
const GRASS_CELL := 32.0
const GRASS_PER_CELL := 3000
const GRASS_VIEW_DISTANCE := 95.0
## How many places in each chunk of grass are tried for a glowing plant.
const GLOW_PLANTS_PER_CELL := 150
## Grass colours by region: lush, dark, rust, moor, and frost.
const GRASS_FRESH := [Color.WHITE, Color(0.31, 0.41, 0.18), Color(0.2, 0.31, 0.14), Color(0.5, 0.42, 0.23), Color(0.33, 0.37, 0.27), Color(0.56, 0.53, 0.4)]
const GRASS_DRY := [Color.WHITE, Color(0.55, 0.52, 0.3), Color(0.36, 0.38, 0.2), Color(0.6, 0.45, 0.26), Color(0.5, 0.46, 0.34), Color(0.7, 0.66, 0.52)]

var water_level := 0.0
var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var wobble := FastNoiseLite.new()
var woods := FastNoiseLite.new()
## Whose surroundings to keep built: this game's own player.
var follow: Node3D
## Pieces of ground made so far, by where they are: the mesh and its shape.
var ground := {}
var soil: ShaderMaterial
var piece_indices := PackedInt32Array()
## Grass chunks made so far, by grid cell. Empty cells are kept as null.
var grass_cells := {}
## Asked of each blade: true where no grass is to grow, as in a town.
var bare := Callable()
var tuft: ArrayMesh
var grass_mat: ShaderMaterial
var tidy_timer := 0.0


func _init() -> void:
	noise.seed = 1337
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.011
	noise.fractal_octaves = 4
	detail.seed = 7331
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	detail.frequency = 0.06
	detail.fractal_octaves = 2
	wobble.seed = 4242
	wobble.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	wobble.frequency = 0.006
	woods.seed = 9001
	woods.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	woods.frequency = 0.009
	# The ground is a layer of its own: players stand on it, while animals
	# are simply put at its height and never have to push against it.
	collision_layer = 2
	collision_mask = 0


## Radius the player and creatures are kept inside.
func play_radius() -> float:
	return SIZE * 0.5 - 6.0


## Where new players arrive: the middle of the south.
func start_point() -> Vector2:
	return Vector2(0.0, SIZE * 0.25)


## How far through the regions a place is, from 1.0 (the start) up to just
## under 6.0. The whole part is the region; the borders wander a little.
func region_value(x: float, z: float) -> float:
	var far: float = Vector2(x, z).distance_to(start_point()) / (SIZE * 0.6)
	far += wobble.get_noise_2d(x, z) * 0.03
	return 1.0 + clampf(far, 0.0, 0.999) * REGIONS


## The region a place is in, from 1 to 5.
func region_at(x: float, z: float) -> int:
	return int(region_value(x, z))


func height_at(x: float, z: float) -> float:
	# The land gets hillier region by region.
	var rise: float = region_value(x, z) - 1.0
	var h: float = noise.get_noise_2d(x, z) * (10.0 + 1.5 * rise) + 3.0 + 0.5 * rise
	h += detail.get_noise_2d(x, z) * 0.9
	var d: float = Vector2(x, z).length() / (SIZE * 0.5)
	var edge: float = clampf((d - 0.8) / 0.2, 0.0, 1.0)
	return h - edge * edge * 22.0


## The height of the ground as it is drawn: straight between its points,
## STEP apart, as the triangles of a piece lie. Things laid flat on the ground,
## like paving, follow this so that they neither float nor sink.
func ground_at(x: float, z: float) -> float:
	var gx: float = (x + SIZE * 0.5) / STEP
	var gz: float = (z + SIZE * 0.5) / STEP
	var cx: float = floorf(gx)
	var cz: float = floorf(gz)
	var u: float = gx - cx
	var v: float = gz - cz
	var x0: float = cx * STEP - SIZE * 0.5
	var z0: float = cz * STEP - SIZE * 0.5
	var b: float = height_at(x0 + STEP, z0)
	var c: float = height_at(x0, z0 + STEP)
	# Each square is cut from its top right to its bottom left corner.
	if u + v <= 1.0:
		var a: float = height_at(x0, z0)
		return a + (b - a) * u + (c - a) * v
	var d: float = height_at(x0 + STEP, z0 + STEP)
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


## How thickly trees grow at a place, from 0.1 (open ground) to 1.0 (deep
## forest). The second region is wooded nearly everywhere.
func wooded(x: float, z: float) -> float:
	var thick: float = 0.5 + woods.get_noise_2d(x, z) * 1.1
	if region_at(x, z) == 2:
		thick += 0.25
	return clampf(thick, 0.1, 1.0)


## Which piece of the map a place is in, counted from the north-west corner.
func piece_at(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x + SIZE * 0.5) / PIECE), floori((z + SIZE * 0.5) / PIECE))


## A piece's number, or -1 if it is off the map.
func piece_number(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= PIECES or cell.y >= PIECES:
		return -1
	return cell.y * PIECES + cell.x


## Where along the line from `from` to `to` the ground is first met, or `to`
## if nothing is in the way.
func first_ground(from: Vector3, to: Vector3) -> Vector3:
	var steps: int = maxi(int(from.distance_to(to) / 1.5), 1)
	for n in range(1, steps + 1):
		var p: Vector3 = from.lerp(to, float(n) / steps)
		if height_at(p.x, p.z) > p.y:
			return p
	return to


## Make what can be seen. A server with nobody at it never calls this.
func build() -> void:
	soil = Mat.shader("res://shaders/terrain.gdshader")
	soil.set_shader_parameter("normal_a", Mat.normal_texture(1))
	soil.set_shader_parameter("normal_b", Mat.normal_texture(2))
	var cells: int = int(PIECE / STEP)
	for zi in cells:
		for xi in cells:
			var i: int = zi * (cells + 1) + xi
			piece_indices.append_array([i, i + 1, i + cells + 1, i + 1, i + cells + 2, i + cells + 1])
	_build_far()
	_build_water()
	tuft = _tuft_mesh()
	grass_mat = Mat.shader("res://shaders/grass.gdshader")


## The whole island as one coarse sheet, for looking at from far away. It
## lies a little under the real ground, so wherever the real ground has been
## made it is hidden.
func _build_far() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = int(SIZE / FAR_STEP)
	var half: float = SIZE * 0.5
	var near: float = FAR_STEP * 0.5
	for zi in count + 1:
		for xi in count + 1:
			var x: float = -half + xi * FAR_STEP
			var z: float = -half + zi * FAR_STEP
			var low: float = INF
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					low = minf(low, height_at(x + dx * near, z + dz * near))
			st.set_color(Color(region_value(x, z) / 6.0, 0.0, 0.0))
			st.add_vertex(Vector3(x, low - FAR_SINK, z))
	for zi in count:
		for xi in count:
			var i: int = zi * (count + 1) + xi
			st.add_index(i)
			st.add_index(i + 1)
			st.add_index(i + count + 1)
			st.add_index(i + 1)
			st.add_index(i + count + 2)
			st.add_index(i + count + 1)
	st.generate_normals()
	var sheet := MeshInstance3D.new()
	sheet.mesh = st.commit()
	sheet.material_override = soil
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)


## One piece of the ground that is walked on: what is drawn and what is solid.
func _build_piece(cell: Vector2i) -> void:
	var count: int = int(PIECE / STEP)
	var side: int = count + 1
	var x0: float = cell.x * PIECE - SIZE * 0.5
	var z0: float = cell.y * PIECE - SIZE * 0.5
	# Heights one point beyond every edge too, so that the slope at the edge
	# matches the next piece and no seam shows.
	var wide: int = side + 2
	var heights := PackedFloat32Array()
	heights.resize(wide * wide)
	for zi in wide:
		for xi in wide:
			heights[zi * wide + xi] = height_at(x0 + (xi - 1) * STEP, z0 + (zi - 1) * STEP)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	points.resize(side * side)
	normals.resize(side * side)
	colors.resize(side * side)
	for zi in side:
		for xi in side:
			var at: int = (zi + 1) * wide + xi + 1
			var x: float = x0 + xi * STEP
			var z: float = z0 + zi * STEP
			var i: int = zi * side + xi
			points[i] = Vector3(x, heights[at], z)
			normals[i] = Vector3(heights[at - 1] - heights[at + 1], 2.0 * STEP, heights[at - wide] - heights[at + wide]).normalized()
			# The shader colours the ground by region, carried in red.
			colors[i] = Color(region_value(x, z) / 6.0, 0.0, 0.0)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = piece_indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.material_override = soil
	add_child(drawn)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	add_child(shape)
	ground[cell] = [drawn, shape]


## Make sure there is ground to stand on at a place, now. Called before the
## player moves, so that arriving somewhere new in one go never means falling
## through a piece that has not been made yet.
func stand_on(at: Vector3) -> void:
	if soil == null:
		return
	var here: Vector2i = piece_at(at.x, at.z)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var cell: Vector2i = here + Vector2i(dx, dz)
			if not ground.has(cell) and piece_number(cell) >= 0:
				_build_piece(cell)


func _build_water() -> void:
	var mat: ShaderMaterial = Mat.shader("res://shaders/water.gdshader")
	mat.set_shader_parameter("normal_a", Mat.normal_texture(1))
	mat.set_shader_parameter("normal_b", Mat.normal_texture(2))
	var plane := PlaneMesh.new()
	plane.size = Vector2(SIZE * 5.0, SIZE * 5.0)
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.material_override = mat
	water.position.y = water_level
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


## Ground and grass are made as the player comes near and dropped when they
## have gone: one piece of ground and two chunks of grass each frame.
func _process(delta: float) -> void:
	if soil == null or follow == null:
		return
	var middle: Vector2i = piece_at(follow.global_position.x, follow.global_position.z)
	var next := Vector2i.ZERO
	var next_d: int = 1 << 30
	for dz in range(-GROUND_REACH, GROUND_REACH + 1):
		for dx in range(-GROUND_REACH, GROUND_REACH + 1):
			var d: int = dx * dx + dz * dz
			var cell: Vector2i = middle + Vector2i(dx, dz)
			if d < next_d and not ground.has(cell) and piece_number(cell) >= 0:
				next_d = d
				next = cell
	if next_d != 1 << 30:
		_build_piece(next)

	tidy_timer -= delta
	var tidy: bool = tidy_timer <= 0.0
	if tidy:
		tidy_timer = 2.0
		for cell in ground.keys():
			if absi(cell.x - middle.x) > GROUND_REACH + 2 or absi(cell.y - middle.y) > GROUND_REACH + 2:
				for part in ground[cell]:
					part.queue_free()
				ground.erase(cell)

	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or DisplayServer.get_name() == "headless":
		return
	var here := Vector2i(floori(camera.global_position.x / GRASS_CELL), floori(camera.global_position.z / GRASS_CELL))
	var reach: int = ceili((GRASS_VIEW_DISTANCE + 12.0) / GRASS_CELL)

	# Make the two nearest missing chunks each frame.
	for n in 2:
		var best := Vector2i.ZERO
		var best_d: int = 1 << 30
		for dz in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var d: int = dx * dx + dz * dz
				if d < best_d and not grass_cells.has(here + Vector2i(dx, dz)):
					best_d = d
					best = here + Vector2i(dx, dz)
		if best_d == 1 << 30:
			break
		grass_cells[best] = _build_grass_cell(best)

	if tidy:
		for cell in grass_cells.keys():
			if absi(cell.x - here.x) > reach + 2 or absi(cell.y - here.y) > reach + 2:
				if grass_cells[cell] != null:
					grass_cells[cell].queue_free()
				grass_cells.erase(cell)


## One chunk of grass, or null if nothing grows there. Each chunk has its own
## random numbers, so it looks the same every time it is made.
func _build_grass_cell(cell: Vector2i) -> MultiMeshInstance3D:
	var origin := Vector3((cell.x + 0.5) * GRASS_CELL, 0.0, (cell.y + 0.5) * GRASS_CELL)
	if absf(origin.x) > SIZE * 0.5 or absf(origin.z) > SIZE * 0.5:
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = (cell.x * 73856093) ^ (cell.y * 19349663) ^ 99
	var xforms: Array[Transform3D] = []
	var colors := PackedColorArray()
	for i in GRASS_PER_CELL:
		var x: float = origin.x + rng.randf_range(-0.5, 0.5) * GRASS_CELL
		var z: float = origin.z + rng.randf_range(-0.5, 0.5) * GRASS_CELL
		var h: float = height_at(x, z)
		if h < 1.2 or h > 11.0:
			continue
		# Thin out towards the beach, the rocky hilltops, and the frozen north.
		var region: int = region_at(x, z)
		var density: float = smoothstep(1.2, 2.2, h) * (1.0 - smoothstep(8.5, 11.0, h))
		if region == REGIONS:
			density *= 0.35
		if rng.randf() > density:
			continue
		var s: float = rng.randf_range(0.7, 1.5)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		var tint: Color = GRASS_FRESH[region].lerp(GRASS_DRY[region], rng.randf() * rng.randf())
		if bare.is_valid() and bare.call(x, z):
			continue
		xforms.append(Transform3D(basis, Vector3(x - origin.x, h, z - origin.z)))
		# The alpha carries the region, for the colour the tips glow.
		tint.a = region_value(x, z) / 6.0
		colors.append(tint)
	if xforms.is_empty():
		return null

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tuft
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var chunk := MultiMeshInstance3D.new()
	chunk.multimesh = mm
	chunk.material_override = grass_mat
	chunk.position = origin
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.visibility_range_end = GRASS_VIEW_DISTANCE
	chunk.visibility_range_end_margin = 8.0
	add_child(chunk)
	_build_glow_plants(cell, origin, chunk)
	return chunk


## The glowing plants of one chunk of grass: each region's own kind, in
## drifts and rings, with a rare great one among them. They hang on the
## chunk, so they come and go with it. They have their own random numbers
## and are only looked at: nothing is gathered from them.
func _build_glow_plants(cell: Vector2i, origin: Vector3, chunk: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (cell.x * 83492791) ^ (cell.y * 2971215073) ^ 4177
	var region: int = region_at(origin.x, origin.z)
	var xforms: Array[Transform3D] = []
	var colors := PackedColorArray()
	for i in GLOW_PLANTS_PER_CELL:
		var x: float = origin.x + rng.randf_range(-0.5, 0.5) * GRASS_CELL
		var z: float = origin.z + rng.randf_range(-0.5, 0.5) * GRASS_CELL
		var roll: float = rng.randf()
		var s: float = rng.randf_range(0.55, 1.3) * (2.3 if rng.randf() < 0.07 else 1.0)
		var turn: float = rng.randf() * TAU
		var shade: float = rng.randf()
		var beat: float = rng.randf()
		var h: float = height_at(x, z)
		if h < 0.9 or h > 13.0:
			continue
		# They gather where the veins of light run in the ground, and
		# thickly under trees.
		var thick: float = 0.25 + 0.5 * wooded(x, z) + (0.25 if region == 2 else 0.0)
		thick *= 0.55 + 0.9 * smoothstep(-0.1, 0.35, detail.get_noise_2d(x * 0.7 + 90.0, z * 0.7))
		if roll > thick:
			continue
		if bare.is_valid() and bare.call(x, z):
			continue
		xforms.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(s, s, s)), Vector3(x - origin.x, h, z - origin.z)))
		# Mostly the region's colour; some lean towards a neighbour of it.
		var hue: Color = Mat.REGION_GLOW[region_at(x, z)]
		hue = Color.from_hsv(fposmod(hue.h + (shade - 0.5) * 0.14, 1.0), hue.s * lerpf(0.75, 1.0, shade), 1.0)
		hue.a = beat
		colors.append(hue)
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Mat.glow_plant(region)
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = mm
	plants.material_override = Mat.glow_plant_material(region >= 4)
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plants.visibility_range_end = GRASS_VIEW_DISTANCE
	plants.visibility_range_end_margin = 8.0
	chunk.add_child(plants)


## One tuft: a handful of narrow blades that curve outwards as they rise,
## each a little different in shade, as real grass is, with a few dead ones
## among them.
func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for b in 20:
		var a: float = rng.randf() * TAU
		var out := Vector3(cos(a), 0.0, sin(a))
		var base: Vector3 = out * rng.randf_range(0.0, 0.34)
		var yaw: float = rng.randf() * TAU
		var side: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw)) * rng.randf_range(0.007, 0.014)
		var lean: Vector3 = out * rng.randf_range(0.05, 0.32)
		var height: float = rng.randf_range(0.16, 0.6)
		# Bent over further near the tip than at the root.
		var mid: Vector3 = base + lean * 0.25 + Vector3.UP * height * 0.62
		var top: Vector3 = base + lean + Vector3.UP * height * (1.0 - lean.length() * 0.5)
		var p0: Vector3 = base - side
		var p1: Vector3 = base + side
		var p2: Vector3 = mid - side * 0.75
		var p3: Vector3 = mid + side * 0.75
		# Which shade this blade is: most are green, some dry, a few dead.
		var shade: float = rng.randf()
		_blade_vertex(st, p0, 1.0, shade)
		_blade_vertex(st, p1, 1.0, shade)
		_blade_vertex(st, p2, 0.45, shade)
		_blade_vertex(st, p1, 1.0, shade)
		_blade_vertex(st, p3, 0.45, shade)
		_blade_vertex(st, p2, 0.45, shade)
		_blade_vertex(st, p2, 0.45, shade)
		_blade_vertex(st, p3, 0.45, shade)
		_blade_vertex(st, top, 0.0, shade)
	return st.commit()


func _blade_vertex(st: SurfaceTool, p: Vector3, v: float, shade: float = 0.5) -> void:
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(shade, v))
	st.add_vertex(p)
