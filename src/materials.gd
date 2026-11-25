extends RefCounted
## Shared materials, textures, and procedural meshes.
## Everything is cached so identical objects can be drawn in batches.

static var _cache := {}


static func noise_texture() -> NoiseTexture2D:
	if not _cache.has("noise"):
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.012
		n.fractal_octaves = 4
		var tex := NoiseTexture2D.new()
		tex.width = 512
		tex.height = 512
		tex.seamless = true
		tex.generate_mipmaps = true
		tex.noise = n
		_cache["noise"] = tex
	return _cache["noise"]


static func normal_texture(seed_value: int) -> NoiseTexture2D:
	var key := "normal_%d" % seed_value
	if not _cache.has(key):
		var n := FastNoiseLite.new()
		n.seed = seed_value
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.02
		n.fractal_octaves = 3
		var tex := NoiseTexture2D.new()
		tex.width = 512
		tex.height = 512
		tex.seamless = true
		tex.generate_mipmaps = true
		tex.as_normal_map = true
		tex.bump_strength = 5.0
		tex.noise = n
		_cache[key] = tex
	return _cache[key]


static func make(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var key := "mat_%s_%.2f" % [color.to_html(), roughness]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		_cache[key] = m
	return _cache[key]


static func bark() -> StandardMaterial3D:
	if not _cache.has("bark"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.66, 0.47, 0.32)
		m.albedo_texture = noise_texture()
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(1.6, 0.35, 1.6)
		m.roughness = 1.0
		_cache["bark"] = m
	return _cache["bark"]


## Sawn timber for buildings and tool handles.
static func planks() -> StandardMaterial3D:
	return _grained("planks", Color(0.72, 0.57, 0.42), Vector3(0.5, 3.0, 0.5))


## Bundled straw for roofs.
static func thatch() -> StandardMaterial3D:
	return _grained("thatch", Color(0.86, 0.72, 0.4), Vector3(4.0, 0.6, 4.0))


static func _grained(key: String, color: Color, uv_scale: Vector3) -> StandardMaterial3D:
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.albedo_texture = noise_texture()
		m.uv1_triplanar = true
		m.uv1_scale = uv_scale
		m.roughness = 1.0
		_cache[key] = m
	return _cache[key]


## Bright, self-lit material for flames.
static func glowing(color: Color, energy: float) -> StandardMaterial3D:
	var key := "glow_%s_%.1f" % [color.to_html(), energy]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		_cache[key] = m
	return _cache[key]


static func box(size: Vector3) -> BoxMesh:
	var key := "box_%s" % size
	if not _cache.has(key):
		var m := BoxMesh.new()
		m.size = size
		_cache[key] = m
	return _cache[key]


## A shader material with the shared noise texture already bound.
static func shader(path: String) -> ShaderMaterial:
	if not _cache.has(path):
		var m := ShaderMaterial.new()
		m.shader = load(path)
		m.set_shader_parameter("noise_tex", noise_texture())
		_cache[path] = m
	return _cache[path]


static func add_mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


## Sphere of diameter 1; scale it to make ellipsoids.
static func sphere() -> SphereMesh:
	if not _cache.has("sphere"):
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = 20
		m.rings = 10
		_cache["sphere"] = m
	return _cache["sphere"]


## Capsule of radius 0.5 and height 2.
static func capsule() -> CapsuleMesh:
	if not _cache.has("capsule"):
		var m := CapsuleMesh.new()
		m.radius = 0.5
		m.height = 2.0
		m.radial_segments = 16
		_cache["capsule"] = m
	return _cache["capsule"]


## Tapered cylinder, height 1, used for limbs and necks.
static func limb() -> CylinderMesh:
	if not _cache.has("limb"):
		var m := CylinderMesh.new()
		m.top_radius = 0.5
		m.bottom_radius = 0.32
		m.height = 1.0
		m.radial_segments = 10
		_cache["limb"] = m
	return _cache["limb"]


static func trunk() -> CylinderMesh:
	if not _cache.has("trunk"):
		var m := CylinderMesh.new()
		m.top_radius = 0.13
		m.bottom_radius = 0.3
		m.height = 3.2
		m.radial_segments = 10
		_cache["trunk"] = m
	return _cache["trunk"]


static func cone() -> CylinderMesh:
	if not _cache.has("cone"):
		var m := CylinderMesh.new()
		m.top_radius = 0.0
		m.bottom_radius = 1.0
		m.height = 1.4
		m.radial_segments = 12
		_cache["cone"] = m
	return _cache["cone"]


## Lumpy leaf mass of roughly radius 1. Three variants.
static func clump(variant: int) -> ArrayMesh:
	return _lumpy_sphere(10 + variant % 3, 1.0, 0.3, 18, false)


## Faceted boulder of roughly radius 0.8. Three variants.
static func rock(variant: int) -> ArrayMesh:
	return _lumpy_sphere(50 + variant % 3, 0.8, 0.38, 9, true)


static func _lumpy_sphere(seed_value: int, radius: float, lumpiness: float, segments: int, faceted: bool) -> ArrayMesh:
	var key := "lumpy_%d" % seed_value
	if _cache.has(key):
		return _cache[key]

	var base := SphereMesh.new()
	base.radius = radius
	base.height = radius * 2.0
	base.radial_segments = segments
	base.rings = maxi(segments / 2, 4)
	var arrays: Array = base.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.9 / radius
	for i in verts.size():
		var v: Vector3 = verts[i]
		verts[i] = v * (1.0 + noise.get_noise_3dv(v) * lumpiness)
	arrays[Mesh.ARRAY_VERTEX] = verts

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if faceted:
		var st := SurfaceTool.new()
		st.create_from(mesh, 0)
		st.deindex()
		st.generate_normals()
		mesh = st.commit()
	_cache[key] = mesh
	return mesh
