extends StaticBody3D
## Somebody who lives in a market town. They stand where they are put, turn
## to look at whoever comes near, and have a few things to say.

const FigureScript := preload("res://src/remote_player.gd")

## How near somebody must come to be looked at.
const NOTICE := 7.0

var title := ""
var role := ""
var lines: Array = []
## Which line comes next.
var next_line := 0
var home_yaw := 0.0
var neighbour: Node3D
var responds := false
var last_exchange := -1
var figure: Node3D
var appearance := 0
static var last_build := -1
const MODEL_DISTANCE := 180.0


func setup(look: int, person: String, what: String, yaw: float, says: Array, bare: bool = false) -> void:
	title = person
	role = what
	lines = says
	home_yaw = yaw
	rotation.y = yaw
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	if bare:
		set_process(false)
		return
	appearance = absi(look) % 100000 + 2000


## Keep all dialogue and colliders from the start. Only build the detailed
## model and label when the town is in view, one villager per frame.
func _dress() -> void:
	figure = FigureScript.new()
	add_child(figure)
	figure.setup(appearance, "", true)
	var label := Label3D.new()
	label.text = "%s\n%s" % [title, role]
	label.position.y = 2.15
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.004
	label.font_size = 48
	label.outline_size = 10
	label.modulate = Color(0.95, 0.9, 0.75)
	add_child(label)


func folk_name() -> String:
	return title


func prompt_text() -> String:
	return "[E] Talk to %s" % title


## What they say this time. They go through what they know in turn.
func speak() -> String:
	var line: String = lines[next_line % lines.size()]
	next_line += 1
	if figure != null:
		figure.speak_for(line)
	return line


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if figure == null:
		if camera == null or camera.global_position.distance_squared_to(global_position) > MODEL_DISTANCE * MODEL_DISTANCE:
			return
		var frame := Engine.get_process_frames()
		if last_build == frame:
			return
		last_build = frame
		_dress()
	var want: float = home_yaw
	if camera != null:
		var to: Vector3 = camera.global_position - global_position
		if Vector2(to.x, to.z).length() < NOTICE:
			want = atan2(-to.x, -to.z)
		elif is_instance_valid(neighbour) and to.length_squared() < 26.0 * 26.0:
			var clock := Time.get_ticks_msec() * 0.001
			var moment := fmod(clock, 21.0)
			if moment < 5.6:
				var across := neighbour.global_position - global_position
				want = atan2(-across.x,-across.z)
				var turn := floori(clock / 21.0)
				if turn != last_exchange and absf(moment - (3.2 if responds else 1.0)) < 0.35:
					last_exchange = turn
					figure.speak_for("Good morning." if not responds else "Welcome back.")
		# Let a blink finish if the visitor steps out of range.
		if to.length_squared() < NOTICE * NOTICE or figure.blink_in < 0.21 or figure.speech_left > 0.0 or figure.jaw > 0.001:
			figure.walk(0.0, delta)
	rotation.y = lerp_angle(rotation.y, want, minf(4.0 * delta, 1.0))
