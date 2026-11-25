extends Node3D
## Another player in a multiplayer game, shown from the positions they send.

const Mat := preload("res://src/materials.gd")
const Sounds := preload("res://src/sounds.gd")

var target_pos := Vector3.ZERO
var target_yaw := 0.0
var has_target := false
## Ground speed in metres per second, so deer can tell sneaking from running.
var speed := 0.0
var label: Label3D
var legs: Array[Node3D] = []
var phase := 0.0
## Something solid to aim at; its "peer" meta says whose body it is.
var body: StaticBody3D


func setup(id: int, player_name: String) -> void:
	# Each player gets their own shirt colour.
	var hue: float = fmod(float(id % 997) * 0.137, 1.0)
	var shirt: StandardMaterial3D = Mat.make(Color.from_hsv(hue, 0.55, 0.75), 0.9)
	var trousers: StandardMaterial3D = Mat.make(Color(0.2, 0.22, 0.3), 0.9)
	var skin: StandardMaterial3D = Mat.make(Color(0.87, 0.68, 0.54), 0.7)
	var dark: StandardMaterial3D = Mat.make(Color(0.12, 0.09, 0.08), 0.5)

	Mat.add_mesh(self, Mat.capsule(), shirt, Vector3(0.0, 1.17, 0.0), Vector3(0.5, 0.34, 0.32))
	Mat.add_mesh(self, Mat.sphere(), skin, Vector3(0.0, 1.7, 0.0), Vector3.ONE * 0.34)
	for side in [-1.0, 1.0]:
		Mat.add_mesh(self, Mat.capsule(), shirt, Vector3(0.33 * side, 1.15, 0.0), Vector3(0.14, 0.32, 0.14))
		Mat.add_mesh(self, Mat.sphere(), dark, Vector3(0.07 * side, 1.74, -0.15), Vector3.ONE * 0.05)
		var hip := Node3D.new()
		hip.position = Vector3(0.12 * side, 0.86, 0.0)
		add_child(hip)
		Mat.add_mesh(hip, Mat.capsule(), trousers, Vector3(0.0, -0.43, 0.0), Vector3(0.2, 0.43, 0.2))
		legs.append(hip)

	body = StaticBody3D.new()
	body.set_meta("peer", id)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	body.add_child(shape)
	add_child(body)

	label = Label3D.new()
	label.position.y = 2.15
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.004
	label.font_size = 56
	label.outline_size = 14
	add_child(label)
	set_player_name(player_name)


func set_player_name(player_name: String) -> void:
	label.text = player_name


func set_target(pos: Vector3, yaw: float) -> void:
	target_pos = pos
	target_yaw = yaw
	if not has_target:
		has_target = true
		global_position = pos
		rotation.y = yaw


func _process(delta: float) -> void:
	if not has_target:
		return
	var before: Vector3 = global_position
	global_position = global_position.lerp(target_pos, minf(12.0 * delta, 1.0))
	rotation.y = lerp_angle(rotation.y, target_yaw, 12.0 * delta)

	var step := Vector2(global_position.x - before.x, global_position.z - before.z)
	speed = lerpf(speed, step.length() / maxf(delta, 0.0001), minf(8.0 * delta, 1.0))
	var stride: float = 0.0
	if speed > 0.4:
		var before_phase: float = phase
		phase += delta * (5.0 + speed)
		# A footfall each time a leg swings through.
		if floori(phase / PI) != floori(before_phase / PI):
			Sounds.play_at(self, global_position, "step", -12.0 if speed > 2.5 else -24.0, 1.0, 25.0, 0.12)
		stride = 0.6
	for i in legs.size():
		legs[i].rotation.x = lerp_angle(legs[i].rotation.x, sin(phase + i * PI) * stride, 12.0 * delta)
