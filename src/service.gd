extends StaticBody3D
## Something to use in a market town: the exchange stall, the bank, or the
## notice board.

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
	return {"exchange": "[E] Trade at the exchange", "bank": "[E] Open your bank box", "board": "[E] Read the notice board"}[kind]


func _box(size: Vector3, pos: Vector3, material: Material, solid: bool = true) -> void:
	Mat.add_mesh(self, Mat.box(size), material, pos)
	if solid:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position = pos
		add_child(shape)
