extends StaticBody3D
## Something to use in a market town: the exchange stall, the bank, the notice
## board, the smithy, or the carter's wagon.

const Mat := preload("res://src/materials.gd")

var kind := ""


# Paint the seal and writing directly on each notice in local metres.
static func _notice_paper() -> ShaderMaterial:
	if not Mat._cache.has("notice_paper"):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
varying vec2 p;
void vertex() { p = VERTEX.xy; }
void fragment() {
	float aa = clamp(fwidth(p.y), 0.001, 0.035);
	float seal = 1.0 - smoothstep(0.04 - aa, 0.04 + aa, length(p - vec2(0.0, 0.17)));
	float row = clamp(round((0.05 - p.y) / 0.074), 0.0, 2.0);
	float stroke = max(abs(p.x) - 0.145 + row * 0.023, abs(p.y - 0.05 + row * 0.074) - 0.011);
	vec3 paper = mix(vec3(0.79, 0.71, 0.49), vec3(0.46, 0.033, 0.04), seal);
	ALBEDO = mix(vec3(0.23, 0.09, 0.04), paper, smoothstep(-aa, aa, stroke));
	ROUGHNESS = 0.95;
}
"""
		var material := ShaderMaterial.new()
		material.shader = shader
		Mat._cache["notice_paper"] = material
	return Mat._cache["notice_paper"]


func setup(k: String) -> void:
	kind = k
	var wood: Material = Mat.planks()
	if kind == "exchange":
		# A market stall: a counter under a striped awning, with crates.
		_box(Vector3(2.6, 0.9, 1.0), Vector3(0.0, 0.45, 0.0), wood)
		for x in [-1.25, 1.25]:
			for z in [-0.6, 0.6]:
				_box(Vector3(0.12, 2.5, 0.12), Vector3(x, 1.25, z), Mat.timber(), false)
		_box(Vector3(3.0, 0.08, 1.7), Vector3(0.0, 2.55, 0.0), Mat.make(Color(0.58, 0.22, 0.18), 0.95), false)
		_box(Vector3(0.6, 0.08, 1.72), Vector3(0.0, 2.56, 0.0), Mat.make(Color(0.92, 0.9, 0.82), 0.9), false)
		_box(Vector3(0.5, 0.5, 0.5), Vector3(1.9, 0.25, 0.3), wood)
		_box(Vector3(0.4, 0.3, 0.4), Vector3(-0.6, 1.05, 0.0), Mat.make(Color(0.85, 0.65, 0.15), 0.4), false)
	elif kind == "board":
		# Two posts, a board between them under a little roof, and notices.
		for x in [-1.0, 1.0]:
			_box(Vector3(0.16, 2.5, 0.16), Vector3(x, 1.25, 0.0), Mat.timber())
		_box(Vector3(2.0, 1.2, 0.1), Vector3(0.0, 1.55, 0.0), wood)
		_box(Vector3(2.5, 0.1, 0.6), Vector3(0.0, 2.5, 0.0), Mat.timber(), false)
		var canopy := PrismMesh.new()
		canopy.size = Vector3(0.87, 0.34, 2.75)
		Mat.add_mesh(self, canopy, Mat.slates(Color("217188")), Vector3(0, 2.72, 0), Vector3.ONE, Vector3(0, PI / 2, 0))
		for x in [-1.0, 1.0]:
			_box(Vector3(0.19, 0.11, 0.19), Vector3(x, 2.31, 0), Mat.make(Color("ffc56c"), 0.36), false)
		var paper := _notice_paper()
		for note in [Vector3(-0.6, 1.7, 0.0), Vector3(0.05, 1.55, 0.0), Vector3(0.62, 1.72, 0.0)]:
			for face in [-1.0, 1.0]:
				_box(Vector3(0.42, 0.52, 0.02), note + Vector3(0.0, 0.0, 0.06 * face), paper, false)
	elif kind == "smith":
		# A forge with coals in it, an anvil on a stump, and a roof on posts.
		var rock: Material = Mat.masonry(Color(0.4, 0.38, 0.37))
		var iron: Material = Mat.make(Color(0.2, 0.2, 0.23), 0.4)
		_box(Vector3(1.6, 1.1, 1.2), Vector3(-0.7, 0.55, -0.4), rock)
		_box(Vector3(1.1, 0.1, 0.8), Vector3(-0.7, 1.13, -0.4), Mat.glowing(Color(1.0, 0.4, 0.1), 2.2), false)
		_box(Vector3(0.5, 2.6, 0.5), Vector3(-1.2, 2.2, -0.75), rock, false)
		_box(Vector3(0.5, 0.55, 0.5), Vector3(0.8, 0.275, 0.2), Mat.timber())
		_box(Vector3(0.3, 0.14, 0.22), Vector3(0.8, 0.62, 0.2), iron, false)
		_box(Vector3(0.72, 0.16, 0.28), Vector3(0.8, 0.77, 0.2), iron, false)
		_box(Vector3(0.6, 0.5, 0.6), Vector3(-0.2, 0.25, 0.75), wood)
		for x in [-1.55, 1.55]:
			for z in [-1.1, 1.1]:
				_box(Vector3(0.14, 2.6, 0.14), Vector3(x, 1.3, z), Mat.timber(), false)
		_box(Vector3(3.4, 0.12, 2.5), Vector3(0.0, 2.66, 0.0), Mat.thatch(), false)
		# A wall across the back, with tools hung on it.
		_box(Vector3(3.24, 2.6, 0.2), Vector3(0.0, 1.3, -1.1), wood)
		for hung in [[0.3, 1.7, 0.5], [0.75, 1.6, 0.7], [1.15, 1.75, 0.4]]:
			_box(Vector3(0.07, hung[2], 0.05), Vector3(hung[0], hung[1], -0.97), iron, false)
	elif kind == "carter":
		# A two-wheeled cart with its shafts down, a load on it, and a
		# signpost beside it.
		var dark: Material = Mat.timber(Color(0.3, 0.22, 0.16))
		_box(Vector3(2.4, 0.14, 1.2), Vector3(0.0, 0.8, 0.0), wood)
		for z in [-0.6, 0.6]:
			_box(Vector3(2.4, 0.42, 0.08), Vector3(0.0, 1.08, z), wood)
			for turn in [0.0, PI * 0.25]:
				Mat.add_mesh(self, Mat.box(Vector3(0.86, 0.86, 0.08)), dark, Vector3(-0.1, 0.5, z * 1.25), Vector3.ONE, Vector3(0.0, 0.0, turn))
			Mat.add_mesh(self, Mat.box(Vector3(1.9, 0.08, 0.08)), dark, Vector3(2.0, 0.46, z * 0.7), Vector3.ONE, Vector3(0.0, 0.0, -0.36))
		_box(Vector3(0.08, 0.42, 1.2), Vector3(-1.2, 1.08, 0.0), wood)
		_box(Vector3(2.2, 1.25, 1.0), Vector3(0.0, 0.625, 0.0), null)
		var sack: Material = Mat.make(Color(0.62, 0.54, 0.38), 0.95)
		_box(Vector3(0.55, 0.4, 0.5), Vector3(-0.7, 1.07, 0.1), sack, false)
		_box(Vector3(0.5, 0.34, 0.5), Vector3(-0.1, 1.04, -0.15), sack, false)
		_box(Vector3(0.14, 2.5, 0.14), Vector3(-2.0, 1.25, 0.5), Mat.timber())
		for arm in [[2.25, 0.5, 0.0], [1.95, -0.5, 0.0], [1.65, 0.0, 0.5]]:
			var long: bool = arm[2] == 0.0
			_box(Vector3(0.9 if long else 0.05, 0.2, 0.05 if long else 0.9), Vector3(-2.0 + arm[1], arm[0], 0.5 + arm[2]), wood, false)
	else:
		# A stone strongroom on a plinth, with dressed corners, a pitched
		# slate roof gable-end to the square, steps up to an iron door, and
		# the bank's gilded sign over it.
		var stone: Material = Mat.masonry(Color("d6b992"))
		var dressed: Material = Mat.masonry(Color(0.66, 0.63, 0.58))
		var slate: Material = Mat.slates(Color("22628c"))
		var iron: Material = Mat.make(Color(0.2, 0.2, 0.23), 0.4)
		var gold: StandardMaterial3D = Mat.make(Color(0.78, 0.6, 0.26), 0.3).duplicate()
		gold.metallic = 0.46
		_box(Vector3(3.82, 0.07, 3.42), Vector3(0, 2.78, 0), gold, false)
		_box(Vector3(0.12, 0.12, 3.82), Vector3(0, 3.91, 0), gold, false)
		Mat.add_mesh(self, Mat.box(Vector3(0.36, 0.36, 0.11)), gold, Vector3(0, 3.12, 1.78), Vector3.ONE, Vector3(0, 0, PI / 4))
		_box(Vector3(3.9, 0.3, 3.5), Vector3(0.0, 0.15, 0.0), dressed, false)
		_box(Vector3(3.4, 2.6, 3.0), Vector3(0.0, 1.3, 0.0), stone)
		# Quoins up each corner, and pilasters either side of the door.
		for x in [-1.66, 1.66]:
			for z in [-1.46, 1.46]:
				_box(Vector3(0.26, 2.6, 0.26), Vector3(x, 1.3, z), dressed, false)
		for x in [-0.78, 0.78]:
			_box(Vector3(0.26, 2.3, 0.14), Vector3(x, 1.45, 1.55), dressed, false)
		# A cornice round the top of the walls.
		_box(Vector3(3.7, 0.18, 3.3), Vector3(0.0, 2.68, 0.0), dressed, false)
		# The roof: a ridge from the square to the back, its gable over the door.
		var roof := PrismMesh.new()
		roof.size = Vector3(4.0, 1.15, 3.6)
		Mat.add_mesh(self, roof, slate, Vector3(0.0, 3.34, 0.0))
		var gable := PrismMesh.new()
		gable.size = Vector3(3.4, 0.9, 0.12)
		Mat.add_mesh(self, gable, dressed, Vector3(0.0, 3.22, 1.66))
		# Two steps up to the door, and the door with iron studs on it.
		_box(Vector3(1.8, 0.15, 0.45), Vector3(0.0, 0.075, 1.95), dressed, false)
		_box(Vector3(1.5, 0.3, 0.3), Vector3(0.0, 0.15, 1.75), dressed, false)
		_box(Vector3(1.1, 1.9, 0.1), Vector3(0.0, 1.25, 1.52), iron, false)
		for y in [0.75, 1.25, 1.75]:
			for x in [-0.32, 0.32]:
				_box(Vector3(0.07, 0.07, 0.04), Vector3(x, y, 1.59), Mat.make(Color(0.35, 0.33, 0.3), 0.3), false)
		_box(Vector3(1.3, 0.34, 0.08), Vector3(0.0, 2.38, 1.56), gold, false)
		# Barred windows high on each side.
		for x in [-1.71, 1.71]:
			_box(Vector3(0.06, 0.5, 0.7), Vector3(x, 1.9, 0.0), Mat.make(Color(0.08, 0.08, 0.1), 0.9), false)
			for z in [-0.2, 0.0, 0.2]:
				_box(Vector3(0.05, 0.5, 0.04), Vector3(x * 1.01, 1.9, z), iron, false)


func town_service() -> String:
	return kind


func prompt_text() -> String:
	return {"exchange": "[E] Trade at the exchange", "bank": "[E] Open your bank box", "board": "[E] Read the notice board", "smith": "[E] Have the smith mend your things", "carter": "[E] Ride to another town"}[kind]


## A box to see, to walk into, or both. With no material it is only solid.
func _box(size: Vector3, pos: Vector3, material: Material, solid: bool = true) -> void:
	if material != null:
		Mat.add_mesh(self, Mat.box(size), material, pos)
	if solid:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position = pos
		add_child(shape)
