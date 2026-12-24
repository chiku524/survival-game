extends Node3D
## A raft: logs lashed side by side with two cross pieces. It is carried as
## an item and is under whoever carries it wherever the water is deep.

const Mat := preload("res://src/materials.gd")
const Balance := preload("res://src/balance.gd")

## How far under the surface the bottom must be to float one, and how much
## less will do once afloat, so that it does not flicker at the edge.
const LAUNCH_DEPTH := 1.0
const GROUND_DEPTH := 0.7
## How high above the water the feet of whoever rides it are.
const DECK := 0.12

var clock := 0.0


func _ready() -> void:
	top_level = true
	var log_mat: Material = Mat.timber(Color(0.5, 0.38, 0.26))
	var dark: Material = Mat.timber(Color(0.36, 0.27, 0.19))
	for i in 6:
		var long: float = 2.5 if i % 2 == 0 else 2.3
		Mat.add_mesh(self, Mat.box(Vector3(0.3, 0.26, long)), log_mat if i % 2 == 0 else dark, Vector3(-0.8 + i * 0.32, -0.08, 0.05 if i % 3 == 0 else 0.0))
	for z in [-0.8, 0.8]:
		Mat.add_mesh(self, Mat.box(Vector3(2.0, 0.1, 0.16)), dark, Vector3(0.0, 0.08, z))
	visible = false


## Whether somebody carrying a raft at this spot and height would be afloat
## on it. `was` is whether they were a moment ago.
static func floats(terrain, at: Vector3, was: bool) -> bool:
	# Most riders are on land. Reject by altitude before sampling terrain noise.
	if at.y >= terrain.water_level + 0.6:
		return false
	var bottom: float = terrain.water_level - terrain.height_at(at.x, at.z)
	return bottom > (GROUND_DEPTH if was else LAUNCH_DEPTH)


## Lie on the water under a rider, turning more slowly than they do.
func ride(on: bool, at: Vector3, yaw: float, water: float, delta: float) -> void:
	if on and not visible:
		rotation.y = yaw
	visible = on
	if not on:
		return
	clock += delta
	global_position = Vector3(at.x, water + sin(clock * 1.7) * 0.03, at.z)
	rotation = Vector3(sin(clock * 1.1) * 0.025, lerp_angle(rotation.y, yaw, minf(3.0 * delta, 1.0)), cos(clock * 1.4) * 0.03)
