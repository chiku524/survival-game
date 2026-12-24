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

const Settings := preload("res://src/settings.gd")
const Mat := preload("res://src/materials.gd")
const Realms := preload("res://src/realms.gd")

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
## The island's five regions, then the three moons (see realms.gd).
const REGION_NAME := ["", "Meadowlands", "Deepwood", "Red Hills", "Ironmoor", "Starfall Peaks", "Ember Moon", "Glimmer Moon", "Rime Moon"]
const GRASS_CELL := 32.0
const GRASS_PER_CELL := 3000
const GRASS_VIEW_DISTANCE := 95.0
## How many places in each chunk of grass are tried for a glowing plant.
const GLOW_PLANTS_PER_CELL := 150
## Grass colours by region: lush, dark, rust, moor, and frost; then the
## moons' own.
const GRASS_FRESH := [Color.WHITE, Color(0.31, 0.41, 0.18), Color(0.2, 0.31, 0.14), Color(0.5, 0.42, 0.23), Color(0.33, 0.37, 0.27), Color(0.56, 0.53, 0.4), Realms.GRASS_FRESH[1], Realms.GRASS_FRESH[2], Realms.GRASS_FRESH[3]]
const GRASS_DRY := [Color.WHITE, Color(0.55, 0.52, 0.3), Color(0.36, 0.38, 0.2), Color(0.6, 0.45, 0.26), Color(0.5, 0.46, 0.34), Color(0.7, 0.66, 0.52), Realms.GRASS_DRY[1], Realms.GRASS_DRY[2], Realms.GRASS_DRY[3]]
## Pieces of the map from this number on are the moons', PIECES_ON_MOON to
## each, after the island's.
const MOON_FIRST_PIECE := PIECES * PIECES
const PIECES_ON_MOON := Realms.PIECES * Realms.PIECES
## Then the mini planets', PIECES_ON_PLANET to each, after the moons'.
const PLANET_FIRST_PIECE := MOON_FIRST_PIECE + Realms.COUNT * PIECES_ON_MOON
const PIECES_ON_PLANET := Realms.PLANET_PIECES * Realms.PLANET_PIECES

var water_level := 0.0
var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var wobble := FastNoiseLite.new()
var woods := FastNoiseLite.new()
## Whose surroundings to keep built: this game's own player.
var follow: Node3D
## Pieces of ground made so far, by where they are: the mesh and its shape.
var ground := {}
var ground_order: Array[Vector2i] = []
var grass_order: Array[Vector2i] = []
var soil: ShaderMaterial
var piece_indices := PackedInt32Array()
## Grass chunks made so far, by grid cell. Empty cells are kept as null.
var grass_cells := {}
## Asked of each blade: true where no grass is to grow, as in a town.
var bare := Callable()
var paving_near := Callable()
var tuft: ArrayMesh
var mid_tuft: ArrayMesh
var far_tuft: ArrayMesh
# Resume each nearest-first sweep instead of rescanning its finished prefix.
# Tidy only evicts cells outside the sweep. Moving the centre resets the cursor.
var ground_cursor := 0
var standing_cell := Vector2i.MAX
## Shared with the world's resource and character builders. The closest
## ground and resource tile always progress, even on slow frames.
var stream_deadline := 0
const STREAM_US := 3000
const RECOVERY_US := 1200
var recovery_frames := 0
var draw_pressure := 0.0
var ground_centre := Vector2i.ZERO
var grass_cursor := 0
var grass_centre := Vector2i.ZERO
var blossom: ArrayMesh
var grass_mat: ShaderMaterial
var tidy_timer := 0.0
var grass_lod_timer := 0.0
## The north-west piece of each moon, by realm.
var moon_corner: Array[Vector2i] = [Vector2i.ZERO]
## Mini planets whose far sheet and sea have been made, by realm. Each is
## made the first time this game's player is on it, not before.
var planets_built := {}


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
	for r in range(1, Realms.COUNT + 1):
		var c: Vector2 = Realms.CENTER[r]
		moon_corner.append(Vector2i(floori((c.x - Realms.RADIUS + SIZE * 0.5) / PIECE), floori((c.y - Realms.RADIUS + SIZE * 0.5) / PIECE)))


## Radius the player and creatures are kept inside.
func play_radius() -> float:
	return SIZE * 0.5 - 6.0


## Which realm a place is in: 0 for the island, 1 to 3 for a moon, or a
## mini planet's (see realms.gd).
func realm_at(x: float, z: float) -> int:
	return Realms.realm_at(x, z)


## A place moved in, if need be, to within the land of the realm it is in.
func keep_inside(at: Vector3) -> Vector3:
	var r: int = realm_at(at.x, at.z)
	var middle: Vector2 = Realms.center(r)
	var limit: float = play_radius() if r == 0 else Realms.radius(r) - 6.0
	var flat: Vector2 = Vector2(at.x, at.z) - middle
	if flat.length() <= limit:
		return at
	flat = flat.limit_length(limit) + middle
	return Vector3(flat.x, at.y, flat.y)

## Where new players arrive: the middle of the south.
func start_point() -> Vector2:
	return Vector2(0.0, SIZE * 0.25)


## How far through the regions a place is, from 1.0 (the start) up to just
## under 6.0. The whole part is the region; the borders wander a little.
func region_value(x: float, z: float) -> float:
	var r: int = realm_at(x, z)
	if r > 0:
		return Realms.region_of(r) + 0.5
	return _island_region(x, z)


func _island_region(x: float, z: float) -> float:
	var far: float = Vector2(x, z).distance_to(start_point()) / (SIZE * 0.6)
	far += wobble.get_noise_2d(x, z) * 0.03
	return 1.0 + clampf(far, 0.0, 0.999) * REGIONS


## The region a place is in, from 1 to 5.
func region_at(x: float, z: float) -> int:
	return int(region_value(x, z))


## What a place is called: its region's name, or a mini planet's own.
func place_name(x: float, z: float) -> String:
	var r: int = realm_at(x, z)
	if Realms.is_planet(r):
		return Realms.name_of(r)
	return REGION_NAME[maxi(region_at(x, z), 1)]


func height_at(x: float, z: float) -> float:
	var r: int = realm_at(x, z)
	if Realms.is_planet(r):
		var c: Vector2 = Realms.center(r)
		return _moon_height(Realms.look(r), x - c.x, z - c.y, Realms.PLANET_RADIUS, Realms.planet_of(r))
	if r > 0:
		return _moon_height(r, x - Realms.CENTER[r].x, z - Realms.CENTER[r].y)
	# The land gets hillier region by region.
	var rise: float = _island_region(x, z) - 1.0
	var h: float = noise.get_noise_2d(x, z) * (10.0 + 1.5 * rise) + 3.0 + 0.5 * rise
	h += detail.get_noise_2d(x, z) * 0.9
	var d: float = Vector2(x, z).length() / (SIZE * 0.5)
	var edge: float = clampf((d - 0.8) / 0.2, 0.0, 1.0)
	return h - edge * edge * 22.0


## The lie of a moon's land, from its own middle. Each is drawn from the
## same noise as the island, far from where the island draws it. A mini
## planet is shaped as the moon it looks like, smaller (`reach` across),
## and drawn from a place in the noise of its own (`planet`, its number).
func _moon_height(r: int, lx: float, lz: float, reach: float = Realms.RADIUS, planet: int = 0) -> float:
	var d: float = Vector2(lx, lz).length() / reach
	var edge: float = clampf((d - 0.72) / 0.28, 0.0, 1.0)
	# Features sized for a moon are shrunk to fit a planet.
	var small: float = reach / Realms.RADIUS
	var sx: float = lx + r * 3001.0 + planet * 1543.0
	var sz: float = lz - r * 1777.0 + planet * 911.0
	var n: float = noise.get_noise_2d(sx, sz)
	var fine: float = detail.get_noise_2d(sx, sz)
	var h := 0.0
	match r:
		1:
			# Sharp ridges of ash, and a great burnt cone with a crater.
			var ridge: float = 1.0 - absf(noise.get_noise_2d(sx * 1.7 + 50.0, sz * 1.7))
			h = 2.4 + n * 5.0 + ridge * ridge * ridge * 9.0 + fine * 1.3
			var cone: float = maxf(1.0 - Vector2(lx + 70.0 * small, lz + 50.0 * small).length() / (140.0 * small), 0.0)
			h += cone * cone * 30.0 * sqrt(small) - smoothstep(0.86, 1.0, cone) * 12.0 * sqrt(small)
		2:
			# Low and soft, with still pools in the hollows.
			h = 2.3 + n * 5.5 + fine * 0.7
			h -= smoothstep(0.25, 0.55, wobble.get_noise_2d(sx * 3.0, sz * 3.0)) * 4.0
		3:
			# Long rolling drifts and high ridges of ice.
			var swell: float = absf(wobble.get_noise_2d(sx * 2.0, sz * 2.0))
			h = 3.6 + n * 9.0 + swell * 7.0 + fine * 0.9
	return h - edge * edge * 26.0


## The height of the ground as it is drawn: straight between its points,
## STEP apart, as the triangles of a piece lie. Things laid flat on the ground,
## like paving, follow this so that they neither float nor sink.
func ground_at(x: float, z: float, cells: Variant = null) -> float:
	var gx: float = (x + SIZE * 0.5) / STEP
	var gz: float = (z + SIZE * 0.5) / STEP
	var cx: float = floorf(gx)
	var cz: float = floorf(gz)
	var u: float = gx - cx
	var v: float = gz - cz
	var x0: float = cx * STEP - SIZE * 0.5
	var z0: float = cz * STEP - SIZE * 0.5
	# Thousands of paving vertices share each square. Keep only the
	# unrounded corner heights, for the lifetime of this town's build.
	var corners: Array = []
	if cells != null:
		var key := Vector2i(int(cx), int(cz))
		if not cells.has(key):
			cells[key] = [height_at(x0, z0), height_at(x0 + STEP, z0), height_at(x0, z0 + STEP), height_at(x0 + STEP, z0 + STEP)]
		corners = cells[key]
	var b: float = corners[1] if cells != null else height_at(x0 + STEP, z0)
	var c: float = corners[2] if cells != null else height_at(x0, z0 + STEP)
	# Each square is cut from its top right to its bottom left corner.
	if u + v <= 1.0:
		var a: float = corners[0] if cells != null else height_at(x0, z0)
		return a + (b - a) * u + (c - a) * v
	var d: float = corners[3] if cells != null else height_at(x0 + STEP, z0 + STEP)
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


## How thickly trees grow at a place, from 0.1 (open ground) to 1.0 (deep
## forest). The second region is wooded nearly everywhere.
func wooded(x: float, z: float) -> float:
	var thick: float = 0.5 + woods.get_noise_2d(x, z) * 1.1
	var region: int = region_at(x, z)
	if region == 2 or region == 7:
		thick += 0.25
	elif region == 6:
		# Little but burnt stumps grows on the Ember Moon.
		thick -= 0.3
	return clampf(thick, 0.1, 1.0)


## Which piece of the map a place is in, counted from the north-west corner.
func piece_at(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x + SIZE * 0.5) / PIECE), floori((z + SIZE * 0.5) / PIECE))


## A piece's number, or -1 if it is off the map. The island's come first,
## then each moon's.
func piece_number(cell: Vector2i) -> int:
	if cell.x >= 0 and cell.y >= 0 and cell.x < PIECES and cell.y < PIECES:
		return cell.y * PIECES + cell.x
	for r in range(1, Realms.COUNT + 1):
		var at: Vector2i = cell - moon_corner[r]
		if at.x >= 0 and at.y >= 0 and at.x < Realms.PIECES and at.y < Realms.PIECES:
			return MOON_FIRST_PIECE + (r - 1) * PIECES_ON_MOON + at.y * Realms.PIECES + at.x
	var n: int = Realms.planet_at(cell.x * PIECE - SIZE * 0.5 + PIECE * 0.5, cell.y * PIECE - SIZE * 0.5 + PIECE * 0.5)
	if n > 0:
		var on: Vector2i = cell - planet_corner(n)
		if on.x >= 0 and on.y >= 0 and on.x < Realms.PLANET_PIECES and on.y < Realms.PLANET_PIECES:
			return PLANET_FIRST_PIECE + (n - 1) * PIECES_ON_PLANET + on.y * Realms.PLANET_PIECES + on.x
	return -1


## The north-west piece of mini planet `n`.
func planet_corner(n: int) -> Vector2i:
	var c: Vector2 = Realms.center(Realms.realm_of_planet(n))
	return Vector2i(floori((c.x - Realms.PLANET_RADIUS + SIZE * 0.5) / PIECE), floori((c.y - Realms.PLANET_RADIUS + SIZE * 0.5) / PIECE))


## Where a piece is, from its number: the other way from piece_number.
func piece_cell(piece: int) -> Vector2i:
	if piece < MOON_FIRST_PIECE:
		return Vector2i(piece % PIECES, piece / PIECES)
	if piece >= PLANET_FIRST_PIECE:
		var p: int = piece - PLANET_FIRST_PIECE
		var on: int = p % PIECES_ON_PLANET
		return planet_corner(p / PIECES_ON_PLANET + 1) + Vector2i(on % Realms.PLANET_PIECES, on / Realms.PLANET_PIECES)
	var n: int = piece - MOON_FIRST_PIECE
	var at: int = n % PIECES_ON_MOON
	return moon_corner[n / PIECES_ON_MOON + 1] + Vector2i(at % Realms.PIECES, at / Realms.PIECES)


## How many pieces there are in all, the moons' and planets' included.
func all_pieces() -> int:
	return PLANET_FIRST_PIECE + Realms.PLANETS * PIECES_ON_PLANET


## The north-west corner of a piece.
func piece_origin(piece: int) -> Vector2:
	var cell: Vector2i = piece_cell(piece)
	return Vector2(cell.x * PIECE - SIZE * 0.5, cell.y * PIECE - SIZE * 0.5)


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
## Run on a detached terrain with private noise generators. Leave all
## GPU uploads and scene changes to the main thread.
func prepare_horizon() -> Array:
	var surfaces := [_far_surface(Vector2.ZERO, SIZE * 0.5, FAR_STEP)]
	for r in range(1, Realms.COUNT + 1):
		surfaces.append(_far_surface(Realms.CENTER[r], Realms.RADIUS, FAR_STEP * 0.6))
	return surfaces


func build(surfaces: Array = []) -> void:
	ground_order = _nearest_first(GROUND_REACH)
	grass_order = _nearest_first(ceili((GRASS_VIEW_DISTANCE + 12.0) / GRASS_CELL))
	soil = Mat.shader("res://shaders/terrain.gdshader")
	soil.set_shader_parameter("normal_a", Mat.normal_texture(1))
	soil.set_shader_parameter("normal_b", Mat.normal_texture(2))
	var cells: int = int(PIECE / STEP)
	for zi in cells:
		for xi in cells:
			var i: int = zi * (cells + 1) + xi
			piece_indices.append_array([i, i + 1, i + cells + 1, i + 1, i + cells + 2, i + cells + 1])
	if surfaces.is_empty():
		surfaces = prepare_horizon()
	for r in surfaces.size():
		_add_sheet(surfaces[r])
		_build_water(r)
	tuft = _tuft_mesh()
	mid_tuft = _tuft_mesh(false, true)
	far_tuft = _tuft_mesh(true)
	blossom = _blossom_mesh()
	grass_mat = Mat.shader("res://shaders/grass.gdshader")


## The whole island (or a moon) as one coarse sheet, for looking at from
## far away. It lies a little under the real ground, so wherever the real
## ground has been made it is hidden.
func _build_far(middle: Vector2, half: float, step: float) -> void:
	_add_sheet(_far_surface(middle, half, step))


func _far_surface(middle: Vector2, half: float, step: float) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = int(half * 2.0 / step)
	var near: float = step * 0.5
	# Adjacent 3x3 footprints share a border. Reuse the last row and
	# column, retaining the exact minimum without a full height map.
	var edge := PackedFloat64Array()
	edge.resize(2 * count + 3)
	edge.fill(INF)
	for zi in count + 1:
		var z: float = middle.y - half + zi * step
		var previous := INF
		for xi in count + 1:
			var x: float = middle.x - half + xi * step
			var low: float = previous
			for dx in range(-1 if xi == 0 else 0, 2):
				var at: int = xi * 2 + dx + 1
				var sample_x: float = x + dx * near
				var top: float = height_at(sample_x, z - near) if zi == 0 else edge[at]
				edge[at] = height_at(sample_x, z + near)
				previous = minf(top, minf(height_at(sample_x, z), edge[at]))
				low = minf(low, previous)
			st.set_color(Color(region_value(x, z) / 10.0, 0.0, 0.0))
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
	return st.commit_to_arrays()


func _add_sheet(surface: Array) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	var sheet := MeshInstance3D.new()
	sheet.mesh = mesh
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
			colors[i] = Color(region_value(x, z) / 10.0, 0.0, 0.0)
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
	# The CPU already has the exact triangles. Asking the renderer for
	# them again can block streaming until D3D12 finishes an upload.
	var faces := PackedVector3Array()
	faces.resize(piece_indices.size())
	for i in piece_indices.size():
		faces[i] = points[piece_indices[i]]
	var collision := ConcavePolygonShape3D.new()
	collision.set_faces(faces)
	shape.shape = collision
	add_child(shape)
	ground[cell] = [drawn, shape]


## Make sure there is ground to stand on at a place, now. Called before the
## player moves, so that arriving somewhere new in one go never means falling
## through a piece that has not been made yet.
func stand_on(at: Vector3) -> void:
	if soil == null:
		return
	var here: Vector2i = piece_at(at.x, at.z)
	# Tidy retains at least the inner 3x3 around the player.
	if here == standing_cell:
		return
	standing_cell = here
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var cell: Vector2i = here + Vector2i(dx, dz)
			if not ground.has(cell) and piece_number(cell) >= 0:
				_build_piece(cell)


## The sea round the island, or round a moon: each moon's is its own colour,
## and the Ember Moon's burns.
func _build_water(r: int) -> void:
	var mat: ShaderMaterial = Mat.shader("res://shaders/water.gdshader")
	if r > 0:
		# Mat.shader hands out one material per shader; a moon's sea needs
		# its own.
		mat = mat.duplicate()
	mat.set_shader_parameter("normal_a", Mat.normal_texture(1))
	mat.set_shader_parameter("normal_b", Mat.normal_texture(2))
	var shallow: Color = Realms.SEA_SHALLOW[Realms.look(r)]
	var deep: Color = Realms.SEA_DEEP[Realms.look(r)]
	mat.set_shader_parameter("shallow_color", Vector3(shallow.r, shallow.g, shallow.b))
	mat.set_shader_parameter("deep_color", Vector3(deep.r, deep.g, deep.b))
	mat.set_shader_parameter("fire", Realms.SEA_FIRE[Realms.look(r)])
	var plane := PlaneMesh.new()
	# The island's sea reaches out to where the moons' begin, and no further.
	plane.size = Vector2(SIZE * 3.6, SIZE * 3.6) if r == 0 else (Vector2(Realms.PLANET_SPACING, Realms.PLANET_SPACING) if Realms.is_planet(r) else Vector2(3000.0, 3000.0))
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.material_override = mat
	water.position = Vector3(Realms.center(r).x, water_level, Realms.center(r).y)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


## A mini planet's far sheet and sea, the first time they are wanted.
func _build_planet(r: int) -> void:
	if not Realms.is_planet(r) or planets_built.has(r) or soil == null:
		return
	planets_built[r] = true
	_build_far(Realms.center(r), Realms.PLANET_RADIUS, FAR_STEP * 0.4)
	_build_water(r)


## Start timing before the world builds resources. Terrain runs next
## and can postpone grass until the more important work is done.
func begin_stream_frame(delta: float) -> void:
	# Leave room for physics, uploading meshes and the actual draw. A
	# missed frame reduces secondary work for a few frames, never collision.
	var target := 1.0 / clampf(Engine.max_fps if Engine.max_fps > 0 else 120, 30, 120)
	if delta > target * 1.5:
		recovery_frames = 4
	elif recovery_frames > 0:
		recovery_frames -= 1
	stream_deadline = Time.get_ticks_usec() + (RECOVERY_US if recovery_frames > 0 else STREAM_US)


func stream_busy() -> bool:
	return stream_deadline > 0 and Time.get_ticks_usec() >= stream_deadline


func _process(delta: float) -> void:
	if soil == null or follow == null:
		return
	var middle: Vector2i = piece_at(follow.global_position.x, follow.global_position.z)
	_build_planet(realm_at(follow.global_position.x, follow.global_position.z))
	if middle != ground_centre:
		ground_centre = middle
		ground_cursor = 0
	if ground_cursor < ground_order.size():
		_fill_ground(middle)

	tidy_timer -= delta
	var tidy: bool = tidy_timer <= 0.0
	if tidy:
		tidy_timer = 2.0
		for cell in ground.keys():
			if absi(cell.x - middle.x) > GROUND_REACH + 2 or absi(cell.y - middle.y) > GROUND_REACH + 2:
				for part in ground[cell]:
					part.queue_free()
				ground.erase(cell)
				standing_cell = Vector2i.MAX
	_update_meadow(delta, tidy)


## Bucket once by squared distance, preserving row order for ties.
static func _nearest_first(reach: int) -> Array[Vector2i]:
	var rings := {}
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var offset := Vector2i(dx, dz)
			rings.get_or_add(offset.length_squared(), []).append(offset)
	var order: Array[Vector2i] = []
	for d in 2 * reach * reach + 1:
		if rings.has(d):
			order.append_array(rings[d])
	return order


func _fill_ground(middle: Vector2i) -> void:
	while ground_cursor < ground_order.size():
		var cell := middle + ground_order[ground_cursor]
		if not ground.has(cell) and piece_number(cell) >= 0:
			# stand_on already supplies the immediate collision ring. Let
			# farther tiles take a different fallback frame from the grass.
			if stream_busy() and Engine.get_process_frames() % 3 != 2:
				return
			ground_cursor += 1
			_build_piece(cell)
			return
		ground_cursor += 1


func _update_meadow(delta: float, tidy: bool) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or DisplayServer.get_name() == "headless":
		return
	var here := Vector2i(floori(camera.global_position.x / GRASS_CELL), floori(camera.global_position.z / GRASS_CELL))
	var reach: int = ceili((GRASS_VIEW_DISTANCE + 12.0) / GRASS_CELL)

	# Make the two nearest missing chunks each frame.
	if grass_centre != here:
		grass_centre = here
		grass_cursor = 0
	if grass_cursor < grass_order.size():
		var built := 0
		# Yield to terrain and nearby resources when they took this
		# frame's budget, but guarantee progress every third frame.
		var limit := 1 if recovery_frames > 0 else 2
		if stream_busy():
			limit = 1 if Engine.get_process_frames() % 3 == 0 else 0
		while built < limit and grass_cursor < grass_order.size():
			var cell := here + grass_order[grass_cursor]
			grass_cursor += 1
			if grass_cells.has(cell):
				continue
			grass_cells[cell] = _build_grass_cell(cell)
			built += 1
			if stream_busy():
				break

	# Instances are distributed randomly within a cell. Draw a shorter
	# prefix in the distance, keeping the same seed as we approach.
	grass_lod_timer -= delta
	if grass_lod_timer <= 0.0:
		grass_lod_timer = 0.12
		for chunk in grass_cells.values():
			if chunk == null:
				continue
			var offset: Vector3 = chunk.position - camera.global_position
			var mm: MultiMesh = chunk.multimesh
			var distance := Vector2(offset.x, offset.z).length()
			_grass_detail(mm, distance)
	if tidy:
		for cell in grass_cells.keys():
			if absi(cell.x - here.x) > reach + 2 or absi(cell.y - here.y) > reach + 2:
				if grass_cells[cell] != null:
					grass_cells[cell].queue_free()
				grass_cells.erase(cell)


## Keep the same roots, height and colour as detail falls away. Overlap
## the ranges so small camera movements do not keep swapping the meshes.
func _grass_detail(mm: MultiMesh, distance: float) -> void:
	var next: Mesh = mm.mesh
	if distance > 62.0 or (next == far_tuft and distance >= 56.0):
		next = far_tuft
	elif distance > 39.0 or (next != tuft and distance >= 33.0):
		next = mid_tuft
	else:
		next = tuft
	if mm.mesh != next:
		mm.mesh = next
	var visible_count := _grass_count(mm.instance_count, distance)
	if Settings.reduce_gpu_load:
		# Keep the nearest blades. Trim only the distant random prefix.
		visible_count = ceili(visible_count * lerpf(1.0, 0.45, smoothstep(24.0, 64.0, distance)))
	elif draw_pressure > 0.0:
		visible_count = ceili(visible_count * lerpf(1.0, 0.6, draw_pressure * smoothstep(30.0, 74.0, distance)))
	if mm.visible_instance_count != visible_count:
		mm.visible_instance_count = visible_count


static func _grass_count(total: int, distance: float) -> int:
	return ceili(total * lerpf(1.0, 0.22, smoothstep(43.0, 88.0, distance)))


## One chunk of grass, or null if nothing grows there. Each chunk has its own
## random numbers, so it looks the same every time it is made.
func _build_grass_cell(cell: Vector2i) -> MultiMeshInstance3D:
	var origin := Vector3((cell.x + 0.5) * GRASS_CELL, 0.0, (cell.y + 0.5) * GRASS_CELL)
	var realm: int = realm_at(origin.x, origin.z)
	if realm == 0 and (absf(origin.x) > SIZE * 0.5 or absf(origin.z) > SIZE * 0.5):
		return null
	if realm > 0 and Vector2(origin.x, origin.z).distance_to(Realms.center(realm)) > Realms.radius(realm) + GRASS_CELL:
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = (cell.x * 73856093) ^ (cell.y * 19349663) ^ 99
	var xforms: Array[Transform3D] = []
	var colors := PackedColorArray()
	var check_paving: bool = bare.is_valid() and (not paving_near.is_valid() or paving_near.call(origin))
	var share: float = Realms.GRASS_SHARE[Realms.look(realm)]
	for i in GRASS_PER_CELL:
		var x: float = origin.x + rng.randf_range(-0.5, 0.5) * GRASS_CELL
		var z: float = origin.z + rng.randf_range(-0.5, 0.5) * GRASS_CELL
		var h: float = height_at(x, z)
		if h < 1.2 or h > 11.0:
			continue
		# Thin out towards the beach, the rocky hilltops, and the frozen north.
		var shade_region := region_value(x, z)
		var region := int(shade_region)
		var density: float = smoothstep(1.2, 2.2, h) * (1.0 - smoothstep(8.5, 11.0, h))
		if region == REGIONS:
			density *= 0.35
		density *= share
		if rng.randf() > density:
			continue
		var s: float = rng.randf_range(0.7, 1.5)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		var tint: Color = GRASS_FRESH[region].lerp(GRASS_DRY[region], rng.randf() * rng.randf())
		if check_paving and bare.call(x, z):
			continue
		xforms.append(Transform3D(basis, Vector3(x - origin.x, h, z - origin.z)))
		# The alpha carries the region, for the colour the tips glow.
		tint.a = shade_region / 10.0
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
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var relative := origin - camera.global_position
		_grass_detail(mm, Vector2(relative.x, relative.z).length())
	var chunk := MultiMeshInstance3D.new()
	chunk.multimesh = mm
	chunk.material_override = grass_mat
	chunk.position = origin
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.visibility_range_end = GRASS_VIEW_DISTANCE
	chunk.visibility_range_end_margin = 8.0
	add_child(chunk)
	_build_glow_plants(cell, origin, chunk, check_paving)
	if realm == 0:
		_bloom(chunk, xforms, colors)
	return chunk


# Reuse accepted grass positions so petals stay off roads and beaches.
# Sampling the existing list never advances the world's random sequence.
func _bloom(chunk: Node3D, positions: Array[Transform3D], colors: PackedColorArray) -> void:
	var dyes := [Color("fff4ce"), Color("ffa55b"), Color("a5a1ff"), Color("ff80a1")]
	var stems := MultiMesh.new()
	stems.transform_format = MultiMesh.TRANSFORM_3D
	stems.use_colors = true
	stems.mesh = blossom
	stems.instance_count = ceili(positions.size() / 5.0)
	var count := 0
	for i in range(0, positions.size(), 5):
		var p: Vector3 = chunk.position + positions[i].origin
		var drift: float = detail.get_noise_2d(p.x * 0.36, p.z * 0.36)
		if drift < -0.06 or colors[i].a > 0.45:
			continue
		var tint: Color = dyes[posmod(floori(drift * 5.0 + colors[i].a * 10.0), dyes.size())]
		tint.a = colors[i].a
		stems.set_instance_transform(count, positions[i])
		stems.set_instance_color(count, tint)
		count += 1
	if count == 0:
		return
	stems.visible_instance_count = count
	var patch := MultiMeshInstance3D.new()
	patch.multimesh = stems
	patch.material_override = grass_mat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 62.0
	chunk.add_child(patch)


# Negative blade indices distinguish the stem, petal and pollen in the
# grass shader. All three use its wind field and winter snow coverage.
func _blossom_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0, 0.51, 0)
	for i in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 5.0)
		var across := ray.cross(Vector3.UP) * 0.034
		var tip := centre + ray * (0.083 + 0.009 * sin(i * 4.0)) + Vector3.UP * (0.035 + 0.012 * cos(i * 3.0))
		var mid := centre + ray * 0.036 + Vector3.UP * 0.009
		# Fold the petal round a central ridge. Interpolate from a warm
		# throat to pale rims with the same wind weight as the pollen.
		var crest := mid + Vector3.UP * 0.013
		for point in [centre, mid - across, crest, crest, mid - across, tip,
				centre, crest, mid + across, crest, tip, mid + across]:
			_blade_vertex(st, point, 0.0, -1.65 if point == centre else (-2.4 if point == tip else -2.0))
		for point in [centre + Vector3.UP * 0.02, centre + ray * 0.024, centre + ray.rotated(Vector3.UP, TAU / 5.0) * 0.024]:
			_blade_vertex(st, point, 0.0, -3.0)
	# Paired tapered leaves follow the stalk at their attachment point.
	for i in 2:
		var start := Vector3.UP * (0.19 + i * 0.105)
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.6)
		var side := axis.cross(Vector3.UP) * 0.042
		var mid := start + axis * 0.074 + Vector3.UP * 0.067
		var tip := start + axis * 0.16 + Vector3.UP * 0.092
		for point in [start, mid - side, tip, start, tip, mid + side]:
			_blade_vertex(st, point, 1.0 - point.y / 0.51, -1.0)
	for dir in [Vector3.RIGHT, Vector3.FORWARD]:
		var edge: Vector3 = dir * 0.006
		for point in [-edge, edge, centre - edge, edge, centre + edge, centre - edge]:
			_blade_vertex(st, point, 1.0 - point.y / 0.51, -1.0)
	st.index()
	return st.commit()


## The glowing plants of one chunk of grass: each region's own kind, in
## drifts and rings, with a rare great one among them. They hang on the
## chunk, so they come and go with it. They have their own random numbers
## and are only looked at: nothing is gathered from them.
func _build_glow_plants(cell: Vector2i, origin: Vector3, chunk: Node3D, check_paving: bool) -> void:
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
		var thick: float = 0.25 + 0.5 * wooded(x, z) + (0.25 if region == 2 or region == 7 else 0.0) + (0.3 if region == 6 else 0.0)
		thick *= 0.55 + 0.9 * smoothstep(-0.1, 0.35, detail.get_noise_2d(x * 0.7 + 90.0, z * 0.7))
		if roll > thick:
			continue
		if check_paving and bare.call(x, z):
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
	# A moon's plants are shaped as one of the island's, in its own light.
	mm.mesh = Mat.glow_plant(region if region <= REGIONS else Realms.PLANT_SHAPE[Realms.realm_of_region(region)])
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = mm
	plants.material_override = Mat.glow_plant_material(region in [4, 5, 8])
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plants.visibility_range_end = GRASS_VIEW_DISTANCE
	plants.visibility_range_end_margin = 8.0
	chunk.add_child(plants)


## One tuft: a handful of narrow blades that curve outwards as they rise,
## each a little different in shade, as real grass is, with a few dead ones
## among them.
static func _tuft_mesh(distant: bool = false, medium: bool = false) -> ArrayMesh:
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
		# Broad low leaves and fine stalks share the same tuft and wind.
		var broad := b % 5 == 0
		if broad:
			side *= 2.8
		var lean: Vector3 = out * rng.randf_range(0.05, 0.32) * (1.3 if broad else 1.0)
		var height: float = rng.randf_range(0.16, 0.6) * (0.63 if broad else 1.0)
		# Bent over further near the tip than at the root.
		var mid: Vector3 = base + lean * 0.25 + Vector3.UP * height * 0.62
		var top: Vector3 = base + lean + Vector3.UP * height * (1.0 - lean.length() * 0.5)
		# Sink the cut edge slightly and narrow the foot of the broad leaves.
		var foot := base + Vector3.DOWN * 0.025
		var root_width := 0.32 if broad else 0.88
		var p0: Vector3 = foot - side * root_width
		var p1: Vector3 = foot + side * root_width
		var crown := side * (0.92 if broad else 0.65)
		var p2: Vector3 = mid - crown
		var p3: Vector3 = mid + crown
		# Which shade this blade is: most are green, some dry, a few dead.
		var shade: float = rng.randf()
		if distant or (medium and not broad):
			# The same roots, tips and colours, without the middle bend.
			_blade_vertex(st, base - side * 1.32, 1.0, shade)
			_blade_vertex(st, base + side * 1.32, 1.0, shade)
			_blade_vertex(st, top, 0.0, shade)
			continue
		_blade_vertex(st, p0, 1.0, shade)
		_blade_vertex(st, p1, 1.0, shade)
		_blade_vertex(st, p2, 0.45, shade)
		_blade_vertex(st, p1, 1.0, shade)
		_blade_vertex(st, p3, 0.45, shade)
		_blade_vertex(st, p2, 0.45, shade)
		_blade_vertex(st, p2, 0.45, shade)
		_blade_vertex(st, p3, 0.45, shade)
		_blade_vertex(st, top, 0.0, shade)
	# Adjacent triangles share their root and bend. Store five unique
	# vertices per blade instead of sending nine through the wind shader.
	st.index()
	return st.commit()


static func _blade_vertex(st: SurfaceTool, p: Vector3, v: float, shade: float = 0.5) -> void:
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(shade, v))
	st.add_vertex(p)
