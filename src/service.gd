extends StaticBody3D
## Something to use in a market town: the exchange stall, the bank, the notice
## board, the smithy, or the carter's wagon.

const Mat := preload("res://src/materials.gd")

var kind := ""


func setup(k: String) -> void:
	kind = k
	var wood: Material = Mat.planks()
	if kind == "exchange":
		# A market stall: a counter under a striped awning, with crates.
		_box(Vector3(2.6, 0.9, 1.0), Vector3(0.0, 0.45, 0.0), wood)
		for x in [-1.25, 1.25]:
			for z in [-0.6, 0.6]:
				_box(Vector3(0.12, 2.5, 0.12), Vector3(x, 1.25, z), Mat.timber(), false)
		_box(Vector3(3.0, 0.08, 1.7), Vector3(0.0, 2.55, 0.0), Mat.make(Color(0.75, 0.2, 0.18), 0.9), false)
		_box(Vector3(0.6, 0.08, 1.72), Vector3(0.0, 2.56, 0.0), Mat.make(Color(0.92, 0.9, 0.82), 0.9), false)
		_box(Vector3(0.5, 0.5, 0.5), Vector3(1.9, 0.25, 0.3), wood)
		_box(Vector3(0.4, 0.3, 0.4), Vector3(-0.6, 1.05, 0.0), Mat.make(Color(0.85, 0.65, 0.15), 0.4), false)
	elif kind == "board":
		# Two posts, a board between them under a little roof, and notices.
		for x in [-1.0, 1.0]:
			_box(Vector3(0.16, 2.5, 0.16), Vector3(x, 1.25, 0.0), Mat.timber())
		_box(Vector3(2.0, 1.2, 0.1), Vector3(0.0, 1.55, 0.0), wood)
		_box(Vector3(2.5, 0.1, 0.6), Vector3(0.0, 2.5, 0.0), Mat.timber(), false)
		var paper: Material = Mat.make(Color(0.9, 0.86, 0.72), 0.95)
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
		# A squat stone strongroom with an iron door.
		var stone: Material = Mat.masonry()
		_box(Vector3(3.4, 2.6, 3.0), Vector3(0.0, 1.3, 0.0), stone)
		_box(Vector3(3.8, 0.3, 3.4), Vector3(0.0, 2.75, 0.0), Mat.masonry(Color(0.36, 0.35, 0.35)), false)
		_box(Vector3(1.1, 1.9, 0.1), Vector3(0.0, 0.95, 1.52), Mat.make(Color(0.2, 0.2, 0.23), 0.4), false)
		_box(Vector3(0.9, 0.35, 0.08), Vector3(0.0, 2.2, 1.53), Mat.make(Color(0.85, 0.65, 0.15), 0.4), false)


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
