extends Node3D
## A market town: a ring of lanterns around an exchange stall and a bank.
## Inside the ring nothing can be hurt, built, or taken apart.

const Mat := preload("res://src/materials.gd")

const RADIUS := 20.0

var town_name := ""
var exchange: StaticBody3D
var bank: StaticBody3D


func setup(title: String, terrain) -> void:
	town_name = title
	var wood: Material = Mat.timber()
	var lamp: Material = Mat.glowing(Color(1.0, 0.8, 0.45), 2.5)
	for i in 14:
		var a: float = i * TAU / 14.0
		var at := Vector3(cos(a) * RADIUS, 0.0, sin(a) * RADIUS)
		at.y = terrain.height_at(position.x + at.x, position.z + at.z) - position.y
		Mat.add_mesh(self, Mat.box(Vector3(0.16, 2.6, 0.16)), wood, at + Vector3(0.0, 1.3, 0.0))
		Mat.add_mesh(self, Mat.sphere(), lamp, at + Vector3(0.0, 2.75, 0.0), Vector3.ONE * 0.3)

	# A tall banner in the middle, to be seen from far off.
	Mat.add_mesh(self, Mat.box(Vector3(0.22, 9.0, 0.22)), wood, Vector3(0.0, 4.5, 0.0))
	Mat.add_mesh(self, Mat.box(Vector3(1.8, 1.1, 0.06)), Mat.make(Color(0.85, 0.65, 0.15), 0.8), Vector3(1.0, 8.2, 0.0))
	var board := Label3D.new()
	board.text = title
	board.position.y = 9.8
	board.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	board.pixel_size = 0.012
	board.font_size = 64
	board.outline_size = 16
	add_child(board)
	var glow := OmniLight3D.new()
	glow.position.y = 3.0
	glow.light_color = Color(1.0, 0.8, 0.5)
	glow.omni_range = RADIUS
	glow.light_energy = 0.8
	add_child(glow)

	exchange = _service("exchange", Vector3(-5.0, 0.0, 0.0), terrain)
	bank = _service("bank", Vector3(6.0, 0.0, 0.0), terrain)


func _service(kind: String, offset: Vector3, terrain) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_script(preload("res://src/service.gd"))
	add_child(body)
	offset.y = terrain.height_at(position.x + offset.x, position.z + offset.z) - position.y
	body.position = offset
	body.setup(kind)
	return body
