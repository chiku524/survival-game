extends StaticBody3D
## Procedural island: a noise heightmap that sinks below the water near the
## edges, covered in grass and surrounded by sea. The same seed always gives
## the same island, which is what keeps multiplayer worlds identical.

const Mat := preload("res://src/materials.gd")

const SIZE := 260.0
const RES := 200
const GRASS_CELL := 32.0
const GRASS_PER_CELL := 3000
const GRASS_VIEW_DISTANCE := 95.0

var water_level := 0.0
var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()


func _init() -> void:
	noise.seed = 1337
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.011
	noise.fractal_octaves = 4
	detail.seed = 7331
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	detail.frequency = 0.06
	detail.fractal_octaves = 2


## Radius the player and creatures are kept inside.
func play_radius() -> float:
	return SIZE * 0.5 - 6.0


func height_at(x: float, z: float) -> float:
	var h: float = noise.get_noise_2d(x, z) * 10.0 + 3.0
	h += detail.get_noise_2d(x, z) * 0.9
	var d: float = Vector2(x, z).length() / (SIZE * 0.5)
	var edge: float = clampf((d - 0.62) / 0.38, 0.0, 1.0)
	return h - edge * edge * 16.0


func build() -> void:
	_build_ground()
	_build_water()
	_build_grass()


func _build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step: float = SIZE / RES
	var half: float = SIZE * 0.5
	for zi in RES + 1:
		for xi in RES + 1:
			var x: float = -half + xi * step
			var z: float = -half + zi * step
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
	ground.material_override = Mat.shader("res://shaders/terrain.gdshader")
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


## Grass is drawn as instanced tufts, split into square chunks so distant
## chunks can be skipped.
func _build_grass() -> void:
	var tuft: ArrayMesh = _tuft_mesh()
	var mat: ShaderMaterial = Mat.shader("res://shaders/grass.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var half: float = SIZE * 0.5
	var cells: int = int(ceil(SIZE / GRASS_CELL))
	var fresh := Color(0.3, 0.54, 0.18)
	var dry := Color(0.5, 0.56, 0.24)

	for cz in cells:
		for cx in cells:
			var origin := Vector3(-half + (cx + 0.5) * GRASS_CELL, 0.0, -half + (cz + 0.5) * GRASS_CELL)
			var xforms: Array[Transform3D] = []
			var colors := PackedColorArray()
			for i in GRASS_PER_CELL:
				var x: float = origin.x + rng.randf_range(-0.5, 0.5) * GRASS_CELL
				var z: float = origin.z + rng.randf_range(-0.5, 0.5) * GRASS_CELL
				var h: float = height_at(x, z)
				if h < 1.2 or h > 8.0:
					continue
				# Thin out towards the beach and the rocky hilltops.
				var density: float = smoothstep(1.2, 2.2, h) * (1.0 - smoothstep(6.5, 8.0, h))
				if rng.randf() > density:
					continue
				var s: float = rng.randf_range(0.7, 1.5)
				var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
				xforms.append(Transform3D(basis, Vector3(x - origin.x, h, z - origin.z)))
				colors.append(fresh.lerp(dry, rng.randf() * rng.randf()))
			if xforms.is_empty():
				continue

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
			chunk.material_override = mat
			chunk.position = origin
			chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chunk.visibility_range_end = GRASS_VIEW_DISTANCE
			chunk.visibility_range_end_margin = 8.0
			add_child(chunk)


## One tuft: a handful of tapered blades leaning outwards.
func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for b in 7:
		var a: float = rng.randf() * TAU
		var out := Vector3(cos(a), 0.0, sin(a))
		var base: Vector3 = out * rng.randf_range(0.0, 0.26)
		var yaw: float = rng.randf() * TAU
		var side: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw)) * 0.035
		var lean: Vector3 = out * rng.randf_range(0.05, 0.22)
		var height: float = rng.randf_range(0.3, 0.65)
		var mid: Vector3 = base + lean * 0.4 + Vector3.UP * height * 0.55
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
