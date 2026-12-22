extends RefCounted
## Shared materials, textures, and procedural meshes.
## Everything is cached so identical objects can be drawn in batches.

static var _cache := {}


## A bowed market canopy with scalloped hems. The exchange and the
## decorative stalls share the same frame dimensions and fabric.
static func market_canopy(parent: Node3D, origin: Vector3, dye: Color) -> void:
	var key := "canopy_" + dye.to_html()
	if not _cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 9:
			var x := -1.5 + i / 3.0
			var across := Vector3.RIGHT / 3.0
			var stripe := dye if i % 2 == 0 else Color("ffedbf")
			st.set_color(stripe)
			for j in 8:
				var u := j / 4.0 - 1.0
				var v := u + 0.25
				var a := Vector3(x, 2.55 + 0.33 * (1.0 - u * u), u * 0.87)
				var b := Vector3(x, 2.55 + 0.33 * (1.0 - v * v), v * 0.87)
				for p in [a, a + across, b, b, a + across, b + across]:
					st.add_vertex(p)
			for side in [-1, 1]:
				var corner := Vector3(x, 2.55, 0.87 * side)
				for j in 4:
					var u := j / 4.0
					var v := u + 0.25
					var a := corner + across * u
					var b := corner + across * v
					var c := a + Vector3.DOWN * (0.12 + 0.13 * sin(u * PI))
					var d := b + Vector3.DOWN * (0.12 + 0.13 * sin(v * PI))
					for p in [a, b, c, c, b, d]:
						st.add_vertex(p)
		st.generate_normals()
		st.index()
		_cache[key] = st.commit()
	if not _cache.has("market_cloth"):
		var cloth := StandardMaterial3D.new()
		cloth.vertex_color_use_as_albedo = true
		cloth.vertex_color_is_srgb = true
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cache["market_cloth"] = toon(cloth)
	add_mesh(parent, _cache[key], _cache["market_cloth"], origin)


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
		toon(m)
		_cache[key] = m
	return _cache[key]


## Lights a plain material in the game's anime manner (see toon.gdshaderinc):
## light and shade in two clean tones, and a crisp highlight.
static func toon(m: BaseMaterial3D) -> BaseMaterial3D:
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.5
	return m


## Ink lines round everything this camera sees (see outline.gdshader).
static func ink_lines(camera: Camera3D) -> MeshInstance3D:
	if not _cache.has("ink"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/outline.gdshader")
		# Drawn before water, smoke and other see-through things, so they
		# lie over the lines rather than under them.
		m.render_priority = -100
		_cache["ink"] = m
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.material_override = _cache["ink"]
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.extra_cull_margin = 16384.0
	quad.position = Vector3(0.0, 0.0, -1.0)
	quad.name = "InkLines"
	camera.add_child(quad)
	return quad


static func bark() -> StandardMaterial3D:
	if not _cache.has("bark"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.5, 0.39, 0.3)
		m.albedo_texture = noise_texture()
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(2.2, 0.3, 2.2)
		m.roughness = 1.0
		# Furrows running up the trunk.
		m.normal_enabled = true
		m.normal_texture = normal_texture(3)
		m.normal_scale = 0.6
		toon(m)
		_cache["bark"] = m
	return _cache["bark"]


## The bark of a living tree, with veins of light in it (see bark.gdshader).
static func living_bark() -> ShaderMaterial:
	if not _cache.has("living_bark"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/bark.gdshader")
		m.set_shader_parameter("noise_tex", noise_texture())
		m.set_shader_parameter("normal_tex", normal_texture(3))
		_cache["living_bark"] = m
	return _cache["living_bark"]


## The colour each region glows, by region (index 0 is unused): gold,
## sea-green, ember, violet, and ice-blue; then the three moons' (see
## realms.gd). myth.gdshaderinc has the same.
const REGION_GLOW := [Color.WHITE, Color(1.0, 0.78, 0.3), Color(0.15, 1.0, 0.8), Color(1.0, 0.36, 0.08), Color(0.62, 0.36, 1.0), Color(0.5, 0.82, 1.0), Color(1.0, 0.3, 0.1), Color(1.0, 0.36, 0.85), Color(0.4, 1.0, 0.6)]
## What each region's ordinary leaves lean towards: lush green, deep
## sea-green, autumn red, dusk purple, and frosted silver; on the moons,
## charred red, violet, and frosted teal.
const REGION_LEAF := [Color.WHITE, Color(0.2, 0.5, 0.18), Color(0.05, 0.42, 0.36), Color(0.62, 0.2, 0.1), Color(0.4, 0.24, 0.58), Color(0.55, 0.72, 0.82), Color(0.42, 0.1, 0.06), Color(0.42, 0.14, 0.52), Color(0.5, 0.78, 0.76)]


## Sawn boards for walls and floors.
static func planks() -> ShaderMaterial:
	return built(0, Color(0.5, 0.38, 0.27))


## Bundled straw for roofs.
static func thatch() -> ShaderMaterial:
	return built(2, Color(0.56, 0.48, 0.32))


## Dressed stone laid in courses.
static func masonry(color: Color = Color(0.5, 0.49, 0.47)) -> ShaderMaterial:
	return built(1, color)


## Split slates laid in overlapping courses, for stone buildings' roofs.
static func slates(color: Color = Color(0.3, 0.32, 0.35)) -> ShaderMaterial:
	return built(4, color)


## A single length of wood: posts, beams, and handles.
static func timber(color: Color = Color(0.46, 0.35, 0.25)) -> ShaderMaterial:
	return built(3, color)


static func built(kind: int, color: Color) -> ShaderMaterial:
	var key := "built_%d_%s" % [kind, color.to_html()]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/built.gdshader")
		m.set_shader_parameter("noise_tex", noise_texture())
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("tint", color)
		_cache[key] = m
	return _cache[key]


## Takes its colour from what is painted on the mesh: skin and cloth.
static func painted() -> StandardMaterial3D:
	if not _cache.has("painted"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.8
		toon(m)
		_cache["painted"] = m
	return _cache["painted"]


## Skin, cloth, leather, and hair on people, told apart by the alpha of the
## colour painted on the mesh: see `PERSON_*`.
static func person() -> ShaderMaterial:
	if not _cache.has("person"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/person.gdshader")
		m.set_shader_parameter("noise_tex", noise_texture())
		_cache["person"] = m
	return _cache["person"]


## The alpha that marks each stuff for the person material.
const PERSON_HAIR := 0.0
const PERSON_SKIN := 1.0 / 3.0
const PERSON_LEATHER := 2.0 / 3.0
const PERSON_CLOTH := 1.0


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


## A weathered boulder of roughly radius 0.8. Three variants.
static func rock(variant: int, slab: bool = false) -> ArrayMesh:
	var key := ("slab_%d" if slab else "boulder_%d") % (variant % 3)
	if _cache.has(key):
		return _cache[key]
	var base := SphereMesh.new()
	base.radius = 1.0
	base.height = 2.0
	base.radial_segments = 28
	base.rings = 16
	var arrays: Array = base.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var noise := FastNoiseLite.new()
	noise.seed = 50 + variant % 3
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.75
	noise.fractal_octaves = 3
	# Where the surface lies in a given direction: lumpy, with a flat base.
	var surface := func(d: Vector3) -> Vector3:
		if slab:
			# Round the edges of the cavern's box colliders and weather the faces.
			var length := pow(pow(d.x, 6) + pow(d.y, 6) + pow(d.z, 6), 1.0 / 6.0)
			return d * (0.52 + noise.get_noise_3dv(d * 1.65) * 0.078) / length
		var p: Vector3 = d * 0.8 * (1.0 + noise.get_noise_3dv(d) * 0.42)
		p.y = maxf(p.y, -0.34)
		return p
	for i in verts.size():
		var d: Vector3 = verts[i].normalized()
		var side: Vector3 = d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
		var over: Vector3 = d.cross(side)
		var here: Vector3 = surface.call(d)
		var n: Vector3 = (surface.call((d + side * 0.04).normalized()) - here).cross(surface.call((d + over * 0.04).normalized()) - here).normalized()
		verts[i] = here
		normals[i] = n if n.dot(d) > 0.0 else -n
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_cache[key] = mesh
	return mesh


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


## A smooth skin stretched over a row of oval rings, for bodies, limbs,
## trunks, and branches. Each ring is [centre, half-width, half-height,
## colour on top, colour underneath]; the last may be left out.
static func loft(key: String, rings: Array, sides: int = 14, smooth_path: bool = true) -> ArrayMesh:
	if _cache.has(key):
		return _cache[key]
	var skin := LoftBatch.new()
	skin.add(rings, sides, smooth_path)
	var mesh := skin.commit()
	_cache[key] = mesh
	return mesh


## Combine parts in CPU memory. Each rigid joint needs only one mesh upload.
class LoftBatch:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func add(rings: Array, sides: int = 14, smooth_path: bool = true) -> void:
		var base := verts.size()
		if smooth_path:
			rings = _smooth_rings(rings)
		var count: int = rings.size()
		var up := Vector3.UP
		var first := Vector3.ZERO
		var last := Vector3.ZERO
		for i in count:
			var centre: Vector3 = rings[i][0]
			var along: Vector3 = (rings[mini(i + 1, count - 1)][0] - rings[maxi(i - 1, 0)][0]).normalized()
			if i == 0:
				# A skin that starts out climbing has its top at the back.
				up = Vector3.UP if absf(along.y) < 0.9 else Vector3.BACK * signf(along.y)
				first = along
			# Carry the ring's "up" along the path so the skin never twists.
			up = (up - along * up.dot(along)).normalized()
			var right: Vector3 = along.cross(up)
			last = along
			var top: Color = rings[i][3]
			var under: Color = rings[i][4] if rings[i].size() > 4 else top
			for j in sides:
				var a: float = TAU * j / sides
				colors.append(top.lerp(under, clampf((0.15 - cos(a)) / 0.8, 0.0, 1.0)))
				verts.append(centre + right * sin(a) * rings[i][1] + up * cos(a) * rings[i][2])
		# Each normal comes from the skin's own slope around and along.
		for i in count:
			for j in sides:
				var around: Vector3 = verts[base + i * sides + (j + 1) % sides] - verts[base + i * sides + (j + sides - 1) % sides]
				var along: Vector3 = verts[base + mini(i + 1, count - 1) * sides + j] - verts[base + maxi(i - 1, 0) * sides + j]
				var n: Vector3 = around.cross(along).normalized()
				if n.dot(verts[base + i * sides + j] - rings[i][0]) < 0.0:
					n = -n
				normals.append(n)
		# Rounded ends.
		var head: Array = rings[0]
		var tail: Array = rings[count - 1]
		verts.append(head[0] - first * minf(head[1], head[2]) * 0.45)
		normals.append(-first)
		colors.append(head[3])
		verts.append(tail[0] + last * minf(tail[1], tail[2]) * 0.45)
		normals.append(last)
		colors.append(tail[3])
		for i in count - 1:
			for j in sides:
				var a: int = base + i * sides + j
				var b: int = base + i * sides + (j + 1) % sides
				indices.append_array([a, a + sides, b, b, a + sides, b + sides])
		for j in sides:
			indices.append_array([base + count * sides, base + j, base + (j + 1) % sides])
			indices.append_array([base + count * sides + 1, base + (count - 1) * sides + (j + 1) % sides, base + (count - 1) * sides + j])

	func commit() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

	## Put two more rings between each pair, on a curve through them all, so a
	## skin described by a few rings comes out rounded rather than angular.
	static func _smooth_rings(rings: Array) -> Array:
		var out: Array = []
		var n: int = rings.size()
		for i in n - 1:
			var a: Array = rings[maxi(i - 1, 0)]
			var b: Array = rings[i]
			var c: Array = rings[i + 1]
			var d: Array = rings[mini(i + 2, n - 1)]
			for step in 3:
				var w: float = step / 3.0
				var top: Color = (b[3] as Color).lerp(c[3], smoothstep(0.0, 1.0, w))
				var b_under: Color = b[4] if b.size() > 4 else b[3]
				var c_under: Color = c[4] if c.size() > 4 else c[3]
				out.append([
					(b[0] as Vector3).cubic_interpolate(c[0], a[0], d[0], w),
					maxf(cubic_interpolate(b[1], c[1], a[1], d[1], w), 0.001),
					maxf(cubic_interpolate(b[2], c[2], a[2], d[2], w), 0.001),
					top, b_under.lerp(c_under, smoothstep(0.0, 1.0, w))])
		out.append(rings[n - 1])
		return out


## A sprig of broad leaves, drawn in greys for the leaf shader to colour.
static func leaf_texture() -> ImageTexture:
	if _cache.has("leaf"):
		return _cache["leaf"]
	var size := 256
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.6, 0.6, 0.6, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for n in 22:
		var a: float = rng.randf() * TAU
		var centre: Vector2 = Vector2(size, size) * 0.5 + Vector2(cos(a), sin(a)) * rng.randf_range(0.0, 0.2) * size
		var turn: float = a + rng.randf_range(-0.7, 0.7)
		var dir := Vector2(cos(turn), sin(turn))
		var length: float = rng.randf_range(0.13, 0.19) * size
		var width: float = length * rng.randf_range(0.4, 0.52)
		var shade: float = rng.randf_range(0.62, 1.0)
		for y in range(int(centre.y - length), int(centre.y + length) + 1):
			for x in range(int(centre.x - length), int(centre.x + length) + 1):
				var p: Vector2 = Vector2(x, y) - centre
				var u: float = p.dot(dir) / length
				if absf(u) >= 1.0:
					continue
				# Broad near the stem, drawn out to a point at the tip.
				var half: float = pow(1.0 - u * u, 0.8) * (1.0 - 0.35 * u)
				var v: float = absf(p.dot(dir.orthogonal()) / width)
				if v < half:
					var grey: float = shade * (0.78 + 0.22 * (1.0 - v / half)) + (0.14 if v < 0.07 else 0.0)
					image.set_pixel(x, y, Color(grey, grey, grey, 1.0))
	image.generate_mipmaps()
	_cache["leaf"] = ImageTexture.create_from_image(image)
	return _cache["leaf"]


## A bough of needles: a stem, side twigs, and needles along them all.
static func needle_texture() -> ImageTexture:
	if _cache.has("needle"):
		return _cache["needle"]
	var image := Image.create(256, 128, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.5, 0.5, 0.5, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var twigs: Array = [[Vector2(2.0, 64.0), Vector2(250.0, 64.0)]]
	for n in 9:
		var from := Vector2(24.0 + n * 23.0, 64.0)
		var side: float = 1.0 if n % 2 == 0 else -1.0
		var reach: float = lerpf(58.0, 22.0, n / 9.0) * rng.randf_range(0.8, 1.0)
		twigs.append([from, from + Vector2(0.75, 0.66 * side) * reach])
	for twig in twigs:
		var from: Vector2 = twig[0]
		var to: Vector2 = twig[1]
		var along: Vector2 = (to - from).normalized()
		var span: float = from.distance_to(to)
		for n in int(span * 0.75):
			var at: Vector2 = from.lerp(to, rng.randf())
			var side: float = 1.0 if rng.randf() < 0.5 else -1.0
			var out: Vector2 = along.rotated(side * rng.randf_range(0.55, 1.0))
			_stroke(image, at, at + out * rng.randf_range(8.0, 15.0), rng.randf_range(0.55, 1.0), 1)
		_stroke(image, from, to, 0.5, 2)
	image.generate_mipmaps()
	_cache["needle"] = ImageTexture.create_from_image(image)
	return _cache["needle"]


static func _stroke(image: Image, from: Vector2, to: Vector2, grey: float, thick: int) -> void:
	var steps: int = int(from.distance_to(to)) + 1
	for s in steps + 1:
		var p: Vector2 = from.lerp(to, float(s) / steps)
		for dy in range(-thick + 1, thick + 1):
			for dx in range(-thick + 1, thick + 1):
				var x: int = int(p.x) + dx
				var y: int = int(p.y) + dy
				if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
					image.set_pixel(x, y, Color(grey, grey, grey, 1.0))


## The leaf shader, with broad leaves or needles.
static func foliage(needles: bool = false) -> ShaderMaterial:
	var key := "foliage_%s" % needles
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/foliage.gdshader")
		m.set_shader_parameter("noise_tex", noise_texture())
		m.set_shader_parameter("leaf_tex", needle_texture() if needles else leaf_texture())
		_cache[key] = m
	return _cache[key]


## One flat card of leaves. Its normals lean away from `round`, so that a
## crown of many cards is lit like one rounded mass.
static func _card(st: SurfaceTool, centre: Vector3, x_axis: Vector3, y_axis: Vector3, round: Vector3, shade: float) -> void:
	var corners: Array = [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]
	for corner in corners:
		var p: Vector3 = centre + x_axis * corner[0] + y_axis * corner[1]
		st.set_color(Color(shade, 0.0, 0.0))
		st.set_normal(((p - round).normalized() + Vector3.UP * 0.35).normalized())
		st.set_uv(Vector2(corner[0] * 0.5 + 0.5, 0.5 - corner[1] * 0.5))
		st.add_vertex(p)


## Fill a rounded space with leaf cards facing mostly outwards.
static func _leaf_mass(st: SurfaceTool, rng: RandomNumberGenerator, centre: Vector3, radii: Vector3, count: int, size: float, round: Vector3) -> void:
	for n in count:
		var d := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.8, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var depth: float = rng.randf_range(0.5, 1.0)
		var at: Vector3 = centre + d * radii * depth
		var face: Vector3 = (d + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.7))).normalized()
		var x_axis: Vector3 = face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized().rotated(face, rng.randf() * TAU)
		var half: float = size * rng.randf_range(0.8, 1.2)
		_card(st, at, x_axis * half, face.cross(x_axis) * half, round, lerpf(0.42, 1.0, (depth - 0.5) * 2.0) * lerpf(0.7, 1.0, d.y * 0.5 + 0.5))


## Small lamps hung through a rounded space of leaves: cards the leaf
## shader draws as beads of light. Green 1 marks a lamp; blue sets its beat.
static func _lamps(st: SurfaceTool, rng: RandomNumberGenerator, centre: Vector3, radii: Vector3, count: int, size: float) -> void:
	var corners: Array = [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]
	for n in count:
		var d := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 0.5), rng.randf_range(-1.0, 1.0)).normalized()
		var at: Vector3 = centre + d * radii * rng.randf_range(0.75, 1.08)
		var half: float = size * rng.randf_range(0.7, 1.3)
		var beat: float = rng.randf()
		# Two cards crossed, so the bead is round from every side.
		for turn in 3:
			var x_axis: Vector3 = [Vector3.RIGHT, Vector3.BACK, Vector3.RIGHT][turn] * half
			var y_axis: Vector3 = [Vector3.UP, Vector3.UP, Vector3.BACK][turn] * half
			for corner in corners:
				st.set_color(Color(1.0, 1.0, beat))
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(corner[0] * 0.5 + 0.5, 0.5 - corner[1] * 0.5))
				st.add_vertex(at + x_axis * corner[0] + y_axis * corner[1])


## Merge flared roots into each cached trunk. Leave the generator for
## branch shapes untouched so existing trees retain their silhouettes.
static func _roots(wood: SurfaceTool, key: String, variant: int, reach: float) -> void:
	for i in 4:
		var angle := i * PI * 0.5 + variant * 0.81 + sin(i * 2.5) * 0.18
		var axis := Vector3(cos(angle), 0, sin(angle))
		var tip := axis * reach * (0.89 + 0.12 * sin(angle * 3.0))
		var bend := Vector3(-axis.z, 0, axis.x) * 0.08
		wood.append_from(loft(key + "_root%d" % i, [
			[axis * 0.12 + Vector3.UP * 0.61, 0.09, 0.095, Color.WHITE],
			[axis * 0.26 + Vector3.UP * 0.21, 0.134, 0.16, Color.WHITE],
			[tip * 0.72 + bend + Vector3.UP * 0.025, 0.083, 0.091, Color.WHITE],
			[tip + Vector3.DOWN * 0.16, 0.025, 0.021, Color.WHITE],
		], 5, false), 0, Transform3D.IDENTITY)


## A broadleaf tree: [trunk and branches, crown of leaves]. Four variants.
static func tree(variant: int) -> Array:
	var key := "tree_%d" % (variant % 4)
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + variant % 4
	var height: float = rng.randf_range(3.7, 4.75)
	var bend := Vector3(rng.randf_range(-0.57, 0.57), 0.0, rng.randf_range(-0.57, 0.57))
	var white := Color.WHITE
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.append_from(loft(key + "_trunk", [
		[Vector3(0.0, -0.4, 0.0), 0.46, 0.46, white],
		[Vector3(0.0, 0.08, 0.0), 0.3, 0.3, white],
		[Vector3(0.0, 0.6, 0.0) + bend * 0.15, 0.22, 0.22, white],
		[Vector3(0.0, 1.6, 0.0) + bend * 0.6, 0.19, 0.19, white],
		[Vector3(0.0, 2.6, 0.0) + bend, 0.16, 0.16, white],
		[Vector3(0.0, height - 0.3, 0.0) + bend * 0.8, 0.1, 0.1, white],
		[Vector3(0.0, height + 0.5, 0.0) + bend * 0.7, 0.03, 0.03, white],
	], 10), 0, Transform3D.IDENTITY)
	_roots(wood, key, variant % 4, 0.92)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var round: Vector3 = Vector3(0.0, height - 0.6, 0.0) + bend * 0.8
	_leaf_mass(leaves, rng, Vector3(0.0, height, 0.0) + bend * 0.8, Vector3(1.68, 1.24, 1.68), 152, 0.52, round)
	var boughs: int = rng.randi_range(4, 5)
	for i in boughs:
		var a: float = TAU * i / boughs + rng.randf_range(-0.4, 0.4)
		var size: float = rng.randf_range(0.8, 1.15)
		var at: Vector3 = Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(1.0, 1.5) + Vector3(0.0, height - rng.randf_range(0.3, 1.0), 0.0) + bend * 0.8
		var fork: Vector3 = Vector3(0.0, height - rng.randf_range(1.5, 2.1), 0.0) + bend * 0.9
		wood.append_from(loft("%s_bough_%d" % [key, i], [
			[fork, 0.1, 0.1, white],
			[fork.lerp(at, 0.5) + Vector3(0.0, 0.12, 0.0), 0.07, 0.07, white],
			[at, 0.03, 0.03, white],
		], 7), 0, Transform3D.IDENTITY)
		_leaf_mass(leaves, rng, at, Vector3(size * 1.16, size * 0.84, size * 1.16), int(72.0 * size * size), 0.49, round)
	var lamp_rng := RandomNumberGenerator.new()
	lamp_rng.seed = 150 + variant % 4
	_lamps(leaves, lamp_rng, Vector3(0.0, height - 0.2, 0.0) + bend * 0.8, Vector3(2.2, 1.5, 2.2), 26, 0.055)
	_cache[key] = [wood.commit(), leaves.commit()]
	return _cache[key]


## A pine: [trunk, boughs of needles]. Three variants.
static func pine(variant: int) -> Array:
	var key := "pine_%d" % (variant % 3)
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 200 + variant % 3
	var height: float = rng.randf_range(6.2, 7.4)
	var white := Color.WHITE
	var trunk: ArrayMesh = loft(key + "_trunk", [
		[Vector3(0.0, -0.4, 0.0), 0.44, 0.44, white],
		[Vector3(0.0, 0.1, 0.0), 0.28, 0.28, white],
		[Vector3(0.0, 1.6, 0.0), 0.2, 0.2, white],
		[Vector3(0.0, height * 0.6, 0.0), 0.1, 0.1, white],
		[Vector3(0.0, height, 0.0), 0.015, 0.015, white],
	], 9)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y: float = 1.3
	var spin: float = 0.0
	while y < height - 0.2:
		var t: float = (y - 1.3) / (height - 1.5)
		var boughs: int = 11 if t < 0.55 else 8
		spin += 0.5
		for k in boughs:
			var a: float = TAU * k / boughs + spin + rng.randf_range(-0.25, 0.25)
			var reach: float = lerpf(2.0, 0.35, pow(t, 0.85)) * rng.randf_range(0.8, 1.1)
			# Low boughs hang; the top ones reach up.
			var droop: float = lerpf(0.5, -0.45, t) + rng.randf_range(-0.12, 0.12)
			var dir: Vector3 = Vector3(cos(a) * cos(droop), -sin(droop), sin(a) * cos(droop))
			var side: Vector3 = dir.cross(Vector3.UP).normalized().rotated(dir, rng.randf_range(-0.5, 0.5))
			var at: Vector3 = Vector3(0.0, y + rng.randf_range(-0.1, 0.1), 0.0) + dir * reach * 0.5
			_card(st, at, dir * reach * 0.5, side * reach * 0.38, Vector3(0.0, y - 1.2, 0.0), lerpf(0.6, 1.0, t) * rng.randf_range(0.8, 1.0))
			# A shorter bough beneath, filling in towards the trunk, in shade.
			if k % 2 == 0:
				var under: Vector3 = Vector3(0.0, y - 0.12, 0.0) + dir.rotated(Vector3.UP, 0.4) * reach * 0.3
				_card(st, under, dir.rotated(Vector3.UP, 0.4) * reach * 0.3, side * reach * 0.26, Vector3(0.0, y - 1.2, 0.0), lerpf(0.45, 0.7, t))
		y += lerpf(0.32, 0.23, t)
	var lamp_rng := RandomNumberGenerator.new()
	lamp_rng.seed = 250 + variant % 3
	for n in 22:
		var t: float = lamp_rng.randf()
		var a: float = lamp_rng.randf() * TAU
		var out: float = lerpf(1.9, 0.4, pow(t, 0.85)) * 0.92
		_lamps(st, lamp_rng, Vector3(cos(a) * out, lerpf(1.2, height - 0.4, t) - out * 0.3, sin(a) * out), Vector3.ZERO, 1, 0.05)
	for k in 3:
		var a: float = k * TAU / 6.0
		_card(st, Vector3(0.0, height - 0.15, 0.0), Vector3.UP * 0.5, Vector3(cos(a), 0.0, sin(a)) * 0.24, Vector3(0.0, height - 1.5, 0.0), 1.0)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.append_from(trunk, 0, Transform3D.IDENTITY)
	_roots(wood, key, variant % 3, 0.74)
	_cache[key] = [wood.commit(), st.commit()]
	return _cache[key]


## The leaves of a low bush. Three variants.
static func shrub(variant: int) -> ArrayMesh:
	var key := "shrub_%d" % (variant % 3)
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + variant % 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var round := Vector3(0.0, 0.05, 0.0)
	_leaf_mass(st, rng, Vector3(0.0, 0.45, 0.0), Vector3(0.75, 0.6, 0.75), 80, 0.24, round)
	_leaf_mass(st, rng, Vector3(0.4, 0.35, 0.2), Vector3(0.5, 0.42, 0.5), 40, 0.22, round)
	_leaf_mass(st, rng, Vector3(-0.35, 0.32, -0.25), Vector3(0.5, 0.4, 0.5), 40, 0.22, round)
	var lamp_rng := RandomNumberGenerator.new()
	lamp_rng.seed = 350 + variant % 3
	_lamps(st, lamp_rng, Vector3(0.0, 0.5, 0.0), Vector3(0.8, 0.5, 0.8), 7, 0.03)
	_cache[key] = st.commit()
	return _cache[key]


## A shape turned round an upright axis, added to `st`: `profile` is a row
## of [height, radius, glow], from the foot up. `basis` and `origin` place
## it. The glow goes into the UV for glowplant.gdshader.
static func _lathe(st: SurfaceTool, origin: Vector3, basis: Basis, profile: Array, sides: int) -> void:
	for i in profile.size() - 1:
		var a: Array = profile[i]
		var b: Array = profile[i + 1]
		for j in sides:
			var t0: float = TAU * j / sides
			var t1: float = TAU * (j + 1) / sides
			var d0 := Vector3(cos(t0), 0.0, sin(t0))
			var d1 := Vector3(cos(t1), 0.0, sin(t1))
			# The surface leans by how fast the radius changes with height.
			var slope: float = (a[1] - b[1]) / maxf(absf(b[0] - a[0]), 0.001)
			var corners: Array = [[d0, a], [d1, a], [d1, b], [d0, a], [d1, b], [d0, b]]
			for corner in corners:
				var d: Vector3 = corner[0]
				var ring: Array = corner[1]
				st.set_normal((basis * (d + Vector3.UP * slope)).normalized())
				st.set_uv(Vector2(ring[2], ring[0]))
				st.add_vertex(origin + basis * (d * ring[1] + Vector3.UP * ring[0]))


## Folded leaves and petals. The ridge and edges share the same stalk
## anchor. Negative UV.y marks living foliage for the glow shader.
static func _blade(st: SurfaceTool, base: Vector3, axis: Vector3, width: float, rise: float, petal: bool) -> void:
	var side := Vector3.UP.cross(axis).normalized() * width
	var tip := base + axis + Vector3.UP * rise
	var mid := base + axis * 0.62 + Vector3.UP * rise * 0.4
	var ridge := mid + Vector3.UP * width * 0.47
	var normal := (Vector3.UP - axis.normalized() * rise / axis.length()).normalized()
	for point in [base, mid + side, ridge, ridge, mid + side, tip,
			base, ridge, mid - side, ridge, tip, mid - side]:
		var light := 0.05
		if petal:
			light = 0.45 if point == base else (1.0 if point == tip else 0.73)
		st.set_normal((normal + (point - ridge) * 3.0).normalized())
		st.set_uv(Vector2(light, -1.0 if point == ridge else -0.3))
		st.add_vertex(point)


## The glowing plant of each region, as one mesh: a clump of lantern
## flowers, mushrooms, ember blooms, or crystals. Kinds 4 and 5 are crystal.
static func glow_plant(region: int) -> ArrayMesh:
	var key := "glow_plant_%d" % region
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + region
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match region:
		1:
			# Each lantern has a luminous heart cupped by five translucent petals.
			for n in 4:
				var a: float = n * 1.7 + rng.randf()
				var h: float = rng.randf_range(0.28, 0.55)
				var at: Vector3 = Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.03, 0.14)
				var lean := Basis(Vector3(sin(a), 0.0, -cos(a)), rng.randf_range(0.08, 0.3))
				_lathe(st, at, lean, [[0.0, 0.012, 0.0], [h, 0.008, 0.1]], 5)
				var cup: Vector3 = at + lean * Vector3.UP * (h - 0.036)
				_lathe(st, cup, lean, [[0.0, 0.012, 0.3], [0.03, 0.032, 0.93], [0.066, 0.018, 1.0], [0.074, 0.0, 1.0]], 7)
				for j in 5:
					var ray := Vector3.RIGHT.rotated(Vector3.UP, a + j * TAU / 5.0)
					_blade(st, cup, ray * 0.068, 0.032, 0.065 + 0.012 * sin(j * 2.5), true)
				for j in 2:
					var start: Vector3 = at + lean * Vector3.UP * h * (0.31 + 0.24 * j)
					_blade(st, start, Vector3.RIGHT.rotated(Vector3.UP, a + j * 2.64) * 0.105, 0.027, 0.067, false)
		2:
			# Mushrooms: a tall one and its smaller neighbours.
			for n in 4:
				var a: float = n * 2.1 + rng.randf()
				var h: float = [0.55, 0.34, 0.22, 0.14][n]
				var r: float = h * rng.randf_range(0.32, 0.4)
				var at: Vector3 = Vector3(cos(a), 0.0, sin(a)) * (0.0 if n == 0 else rng.randf_range(0.14, 0.26))
				var lean := Basis(Vector3(sin(a), 0.0, -cos(a)), rng.randf_range(0.0, 0.2))
				_lathe(st, at, lean, [[0.0, r * 0.26, 0.05], [h * 0.9, r * 0.17, 0.35]], 7)
				_lathe(st, at + lean * Vector3(0.0, h * 0.86, 0.0), lean, [[0.02, r * 0.2, 0.9], [0.0, r, 0.75], [r * 0.22, r * 0.94, 1.0], [r * 0.52, r * 0.58, 1.0], [r * 0.66, 0.0, 0.9]], 10)
		3:
			# Ember blooms: a burst of long tongues, hot at the tips.
			for n in 9:
				var a: float = n * TAU / 9.0 + rng.randf_range(-0.2, 0.2)
				var lean := Basis(Vector3(sin(a), 0.0, -cos(a)), rng.randf_range(0.15, 0.75))
				var h: float = rng.randf_range(0.3, 0.6)
				_lathe(st, Vector3.ZERO, lean, [[0.0, 0.02, 0.05], [h * 0.45, 0.03, 0.35], [h * 0.8, 0.018, 0.9], [h, 0.0, 1.0]], 4)
		_:
			# Crystals: a cluster of six-sided shards. On the peaks they
			# are longer, thinner, and more of them, like frost.
			var icy: bool = region >= 5
			for n in (9 if icy else 6):
				var a: float = n * 2.4 + rng.randf()
				var lean := Basis(Vector3(sin(a), 0.0, -cos(a)), 0.0 if n == 0 else rng.randf_range(0.25, 1.05 if icy else 0.8))
				var h: float = (0.7 if n == 0 else rng.randf_range(0.22, 0.5)) * (1.15 if icy else 1.0)
				var r: float = h * (0.07 if icy else 0.13)
				_lathe(st, Vector3(0.0, -0.03, 0.0), lean, [[0.0, r * 0.8, 0.12], [h * 0.82, r, 0.7], [h, 0.0, 1.0]], 6)
	_cache[key] = st.commit()
	return _cache[key]


## What the glowing plants are drawn with: soft, or glassy for crystal.
static func glow_plant_material(glassy: bool) -> ShaderMaterial:
	var key := "glow_plant_mat_%s" % glassy
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/glowplant.gdshader")
		m.set_shader_parameter("noise_tex", noise_texture())
		m.set_shader_parameter("glassy", 1.0 if glassy else 0.0)
		_cache[key] = m
	return _cache[key]
