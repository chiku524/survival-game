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
var figure: Node3D


func setup(look: int, person: String, what: String, yaw: float, says: Array) -> void:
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
	figure = FigureScript.new()
	add_child(figure)
	figure.setup(absi(look) % 100000 + 2000, "", true)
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
	figure.speak_for(line)
	return line


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var want: float = home_yaw
	if camera != null:
		var to: Vector3 = camera.global_position - global_position
		if Vector2(to.x, to.z).length() < NOTICE:
			want = atan2(-to.x, -to.z)
		# Let a blink finish if the visitor steps out of range.
		if to.length_squared() < NOTICE * NOTICE or figure.blink_in < 0.21 or figure.speech_left > 0.0 or figure.jaw > 0.001:
			figure.walk(0.0, delta)
	rotation.y = lerp_angle(rotation.y, want, minf(4.0 * delta, 1.0))
