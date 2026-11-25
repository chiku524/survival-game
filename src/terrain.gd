extends StaticBody3D
## Procedural island: a noise heightmap that sinks below the water near the
## edges, covered in grass and surrounded by sea. The same seed always gives
## the same island, which is what keeps multiplayer worlds identical.
##
## The island is split into five regions. Players start on the south shore
## in the first; each one further north is higher, wilder, and richer.

const Mat := preload("res://src/materials.gd")

const SIZE := 640.0
const RES := 320
const REGIONS := 5
const REGION_NAME := ["", "Meadowlands", "Deepwood", "Red Hills", "Ironmoor", "Starfall Peaks"]
const GRASS_CELL := 32.0
const GRASS_PER_CELL := 3000
const GRASS_VIEW_DISTANCE := 95.0
## Grass colours by region: lush, dark, rust, moor, and frost.
const GRASS_FRESH := [Color.WHITE, Color(0.3, 0.45, 0.16), Color(0.18, 0.34, 0.13), Color(0.5, 0.41, 0.2), Color(0.3, 0.37, 0.28), Color(0.66, 0.7, 0.62)]
const GRASS_DRY := [Color.WHITE, Color(0.52, 0.5, 0.25), Color(0.32, 0.4, 0.17), Color(0.58, 0.36, 0.17), Color(0.44, 0.43, 0.32), Color(0.8, 0.8, 0.72)]

var water_level := 0.0
var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var wobble := FastNoiseLite.new()
## Grass chunks made so far, by grid cell. Empty cells are kept as null.
var grass_cells := {}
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


## Radius the player and creatures are kept inside.
func play_radius() -> float:
	return SIZE * 0.5 - 6.0


## Where new players arrive: inland from the south shore.
func start_point() -> Vector2:
	return Vector2(0.0, SIZE * 0.25)


## How far through the regions a place is, from 1.0 (the start) up to just
## under 6.0. The whole part is the region; the borders wander a little.
func region_value(x: float, z: float) -> float:
	var far: float = Vector2(x, z).distance_to(start_point()) / (SIZE * 0.6)
	far += wobble.get_noise_2d(x, z) * 0.06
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
	var edge: float = clampf((d - 0.62) / 0.38, 0.0, 1.0)
	return h - edge * edge * 16.0


func build() -> void:
	_build_ground()
	_build_water()
	tuft = _tuft_mesh()
	grass_mat = Mat.shader("res://shaders/grass.gdshader")


func _build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step: float = SIZE / RES
	var half: float = SIZE * 0.5
	for zi in RES + 1:
		for xi in RES + 1:
			var x: float = -half + xi * step
			var z: float = -half + zi * step
			# The shader colours the ground by region, carried in red.
			st.set_color(Color(region_value(x, z) / 6.0, 0.0, 0.0))
			st.add_vertex(Vector3(x, height_at(x, z), z))
	for zi in RES:
		for xi in RES:
			var i: int = zi * (RES + 1) + xi
			st.add_index(i)
			st.add_index(i + 1)
			st.add_index(i + RES + 1)
			st.add_index(i + 1)
			st.add_index(i + RES + 2)
			st.add_index(i + RES + 1)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()

	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	var soil: ShaderMaterial = Mat.shader("res://shaders/terrain.gdshader")
	soil.set_shader_parameter("normal_a", Mat.normal_texture(1))
	soil.set_shader_parameter("normal_b", Mat.normal_texture(2))
	ground.material_override = soil
	add_child(ground)

	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	add_child(shape)


func _build_water() -> void:
	var mat: ShaderMaterial = Mat.shader("res://shaders/water.gdshader")
	mat.set_shader_parameter("normal_a", Mat.normal_texture(1))
	mat.set_shader_parameter("normal_b", Mat.normal_texture(2))
	var plane := PlaneMesh.new()
	plane.size = Vector2(SIZE * 12.0, SIZE * 12.0)
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.material_override = mat
	water.position.y = water_level
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


## Grass is drawn as instanced tufts in square chunks. The island is too big
## to cover at once, so chunks are made as the camera comes near and dropped
## when it has gone.
func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or tuft == null or DisplayServer.get_name() == "headless":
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

	tidy_timer -= delta
	if tidy_timer <= 0.0:
		tidy_timer = 2.0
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
		xforms.append(Transform3D(basis, Vector3(x - origin.x, h, z - origin.z)))
		colors.append(GRASS_FRESH[region].lerp(GRASS_DRY[region], rng.randf() * rng.randf()))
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
	return chunk


## One tuft: a handful of tapered blades leaning outwards.
func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for b in 15:
		var a: float = rng.randf() * TAU
		var out := Vector3(cos(a), 0.0, sin(a))
		var base: Vector3 = out * rng.randf_range(0.0, 0.34)
		var yaw: float = rng.randf() * TAU
		var side: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw)) * rng.randf_range(0.011, 0.02)
		var lean: Vector3 = out * rng.randf_range(0.04, 0.3)
		var height: float = rng.randf_range(0.18, 0.62)
		var mid: Vector3 = base + lean * 0.3 + Vector3.UP * height * 0.6
		var top: Vector3 = base + lean + Vector3.UP * height
		var p0: Vector3 = base - side
		var p1: Vector3 = base + side
		var p2: Vector3 = mid - side * 0.7
		var p3: Vector3 = mid + side * 0.7
		_blade_vertex(st, p0, 1.0)
		_blade_vertex(st, p1, 1.0)
		_blade_vertex(st, p2, 0.45)
		_blade_vertex(st, p1, 1.0)
		_blade_vertex(st, p3, 0.45)
		_blade_vertex(st, p2, 0.45)
		_blade_vertex(st, p2, 0.45)
		_blade_vertex(st, p3, 0.45)
		_blade_vertex(st, top, 0.0)
	return st.commit()


func _blade_vertex(st: SurfaceTool, p: Vector3, v: float) -> void:
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(0.5, v))
	st.add_vertex(p)
