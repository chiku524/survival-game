extends StaticBody3D
## Something a player has built: a house piece, a campfire, or a bed.
## House pieces snap to a 3 m grid so floors, walls, and roofs line up.

const Mat := preload("res://src/materials.gd")
const Sounds := preload("res://src/sounds.gd")

const GRID := 3.0
const WALL_HEIGHT := 2.8
## How far walls and posts reach below floor level, to cover sloping ground.
const SKIRT := 1.5

const ORDER := ["floor", "wall", "doorway", "roof", "campfire", "bed"]
const PIECES := {
	"floor": {"name": "Floor", "cost": {"Wood": 4}, "grid": true, "info": "A level wooden floor on posts"},
	"wall": {"name": "Wall", "cost": {"Wood": 4}, "grid": true, "info": "Snaps to the nearest edge of a floor square"},
	"doorway": {"name": "Doorway", "cost": {"Wood": 3}, "grid": true, "info": "A wall with an opening to walk through"},
	"roof": {"name": "Roof", "cost": {"Wood": 3, "Fiber": 2}, "grid": true, "info": "Sits on top of the walls; R turns the ridge"},
	"campfire": {"name": "Campfire", "cost": {"Wood": 5, "Stone": 3}, "grid": false, "info": "Cooks meat, lights the night, keeps predators away"},
	"bed": {"name": "Bed", "cost": {"Wood": 6, "Fiber": 4, "Hide": 2}, "grid": false, "info": "You wake up here instead of where you started"},
}

var id := -1
var kind := ""
var owner_id := 0
## Server: the lasting key of the player who built this.
var owner_key := ""
## Set for the see-through placement preview, which is not solid.
var ghost: Material = null
var flame: Node3D
var light: OmniLight3D
var flicker := 0.0


func setup(k: String, ghost_material: Material = null) -> void:
	kind = k
	ghost = ghost_material
	if ghost != null:
		collision_layer = 0
		collision_mask = 0
	var wood: Material = _m(Mat.planks())
	var beam: Material = _m(Mat.make(Color(0.42, 0.29, 0.19), 0.95))
	var wall_h: float = WALL_HEIGHT + SKIRT
	var wall_y: float = (WALL_HEIGHT - SKIRT) * 0.5

	match kind:
		"floor":
			_box(Vector3(GRID, 0.25, GRID), Vector3(0.0, -0.125, 0.0), wood)
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					_box(Vector3(0.24, 3.0, 0.24), Vector3(x * 1.36, -1.6, z * 1.36), beam, false)
		"wall":
			_box(Vector3(GRID, wall_h, 0.2), Vector3(0.0, wall_y, 0.0), wood)
			_box(Vector3(GRID + 0.1, 0.18, 0.3), Vector3(0.0, WALL_HEIGHT - 0.09, 0.0), beam, false)
		"doorway":
			for side in [-1.0, 1.0]:
				_box(Vector3(0.9, wall_h, 0.2), Vector3(side * 1.05, wall_y, 0.0), wood)
			_box(Vector3(1.2, 0.7, 0.2), Vector3(0.0, WALL_HEIGHT - 0.35, 0.0), wood)
			_box(Vector3(1.2, SKIRT, 0.2), Vector3(0.0, -SKIRT * 0.5, 0.0), wood)
			_box(Vector3(GRID + 0.1, 0.18, 0.3), Vector3(0.0, WALL_HEIGHT - 0.09, 0.0), beam, false)
		"roof":
			# The ridge runs along Z; the overhang is on the two sloping sides.
			var prism := PrismMesh.new()
			prism.size = Vector3(GRID + 0.5, 1.3, GRID)
			var at := Vector3(0.0, WALL_HEIGHT + 0.65, 0.0)
			Mat.add_mesh(self, prism, _m(Mat.thatch()), at)
			if ghost == null:
				var shape := CollisionShape3D.new()
				shape.shape = prism.create_convex_shape()
				shape.position = at
				add_child(shape)
				# Keeps the rain out.
				var cover := GPUParticlesCollisionBox3D.new()
				cover.size = prism.size
				cover.position = at
				add_child(cover)
		"campfire":
			_build_campfire()
		"bed":
			_box(Vector3(1.0, 0.35, 2.0), Vector3(0.0, 0.175, 0.0), wood)
			_box(Vector3(0.9, 0.14, 1.9), Vector3(0.0, 0.42, 0.0), _m(Mat.make(Color(0.82, 0.76, 0.64), 0.95)), false)
			_box(Vector3(0.92, 0.06, 1.0), Vector3(0.0, 0.5, 0.4), _m(Mat.make(Color(0.5, 0.35, 0.24), 0.95)), false)
			Mat.add_mesh(self, Mat.sphere(), _m(Mat.make(Color(0.95, 0.93, 0.88), 0.9)), Vector3(0.0, 0.53, -0.7), Vector3(0.6, 0.16, 0.35))



func _ready() -> void:
	# Only a burning campfire needs updating every frame.
	set_process(flame != null)


func structure_kind() -> String:
	return kind


func prompt_text() -> String:
	match kind:
		"campfire":
			return "[E] Cook meat"
		"bed":
			return "[E] Wake up here from now on"
	return ""


func _process(delta: float) -> void:
	flicker += delta
	var f: float = 0.5 + 0.5 * sin(flicker * 13.0) * sin(flicker * 7.3)
	flame.scale = Vector3(1.0, 0.85 + f * 0.3, 1.0)
	light.light_energy = 2.2 + f * 0.9


func _m(material: Material) -> Material:
	return ghost if ghost != null else material


func _box(size: Vector3, pos: Vector3, material: Material, solid: bool = true) -> void:
	Mat.add_mesh(self, Mat.box(size), material, pos)
	if solid and ghost == null:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position = pos
		add_child(shape)


func _build_campfire() -> void:
	var stone: Material = _m(Mat.make(Color(0.46, 0.45, 0.43), 0.95))
	var log_mat: Material = _m(Mat.bark())
	for i in 7:
		var a: float = i * TAU / 7.0
		Mat.add_mesh(self, Mat.rock(i), stone, Vector3(cos(a) * 0.55, 0.08, sin(a) * 0.55), Vector3.ONE * 0.22)
	for i in 3:
		Mat.add_mesh(self, Mat.limb(), log_mat, Vector3(0.0, 0.2, 0.0), Vector3(0.13, 0.85, 0.13), Vector3(1.2, i * TAU / 3.0, 0.0))
	if ghost != null:
		return

	flame = Node3D.new()
	flame.position.y = 0.2
	add_child(flame)
	Mat.add_mesh(flame, Mat.sphere(), Mat.glowing(Color(1.0, 0.45, 0.1), 2.5), Vector3(0.0, 0.22, 0.0), Vector3(0.34, 0.55, 0.34))
	Mat.add_mesh(flame, Mat.sphere(), Mat.glowing(Color(1.0, 0.85, 0.35), 3.5), Vector3(0.0, 0.18, 0.0), Vector3(0.18, 0.36, 0.18))

	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	quad.material = Mat.shader("res://shaders/smoke.gdshader")
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(0.3, 0.3, 0.3, 0.0), Color(0.42, 0.42, 0.42, 0.3), Color(0.6, 0.6, 0.6, 0.0)])
	var smoke := CPUParticles3D.new()
	smoke.mesh = quad
	smoke.amount = 14
	smoke.lifetime = 3.6
	smoke.position.y = 0.8
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.initial_velocity_min = 0.7
	smoke.initial_velocity_max = 1.1
	smoke.gravity = Vector3(0.25, 0.1, 0.0)
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.5
	smoke.color_ramp = fade
	add_child(smoke)

	Sounds.loop_at(self, "fire", -5.0, 28.0).position.y = 0.4

	light = OmniLight3D.new()
	light.position.y = 0.9
	light.light_color = Color(1.0, 0.62, 0.3)
	light.omni_range = 12.0
	add_child(light)

	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = 0.4
	shape.shape = cyl
	shape.position.y = 0.2
	add_child(shape)
