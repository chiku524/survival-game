extends StaticBody3D
## What someone was carrying when they died, left where they fell. Anyone can
## pick it up, and it rots away after a few minutes. The server knows what is
## inside; other games only show the sack.

const Mat := preload("res://src/materials.gd")

var id := -1
## Whose it was, for the prompt.
var label := ""
## Server only.
var items := {}
## Server only: the wear of anything worn inside (see wear.gd), such as a
## thrown spear's.
var wear := {}
var time_left := 0.0


func setup(bag: int, text: String) -> void:
	id = bag
	label = text
	var cloth: StandardMaterial3D = Mat.make(Color(0.55, 0.42, 0.26), 0.95)
	Mat.add_mesh(self, Mat.sphere(), cloth, Vector3(0.0, 0.26, 0.0), Vector3(0.62, 0.5, 0.56))
	Mat.add_mesh(self, Mat.sphere(), cloth, Vector3(0.0, 0.56, 0.0), Vector3(0.2, 0.2, 0.2))
	Mat.add_mesh(self, Mat.sphere(), Mat.make(Color(0.3, 0.22, 0.14), 0.9), Vector3(0.0, 0.47, 0.0), Vector3(0.25, 0.08, 0.25))
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	shape.shape = ball
	shape.position.y = 0.3
	add_child(shape)


func bag_id() -> int:
	return id


func prompt_text() -> String:
	return "[E] Pick up %s" % label
