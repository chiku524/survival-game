extends Node3D
## Somewhere to find: an old camp, a ruin, a wreck, or a hollow under great
## stones. The world sets them out the same way in every game. Each has a
## strongbox that a player can search once.

const Mat := preload("res://src/materials.gd")

const KINDS := ["camp", "ruin", "wreck", "hollow"]
const WORDS := {"camp": "an old camp", "ruin": "a ruin", "wreck": "a wreck", "hollow": "a hollow under great stones"}
## One name for each kind in each region (index 0 is unused).
const NAMES := {
	"camp": ["", "Tinker's Rest", "Charcoal Camp", "Redbank Camp", "Moorwatch", "Last Fire"],
	"ruin": ["", "Oldwall", "The Mossed Hall", "Kiln Ruin", "Greystead", "The Star Chapel"],
	"wreck": ["", "The Heron", "The Marsh Lady", "Rustkeel", "The Grey Gull", "The Far Venture"],
	"hollow": ["", "Fox Hollow", "Rootcellar", "Ember Hollow", "The Iron Door", "Frosthold"],
}
## Nothing can be built this close to one.
const KEEP_CLEAR := 14.0
## How close a player comes before being told its name.
const NEAR := 32.0


## The strongbox: what a player aims at and searches.
class Cache extends StaticBody3D:
	var place

	func place_cache() -> int:
		return place.index

	func prompt_text() -> String:
		return "" if place.searched else "[E] Search the strongbox"


var index := 0
var kind := ""
var title := ""
var tier := 1
var cache: Cache
## Whether the player at this game has already searched it.
var searched := false
var terrain
var solid: StaticBody3D


func setup(number: int, what: String, region: int, land) -> void:
	index = number
	kind = what
	tier = region
	title = NAMES[kind][region]
	terrain = land
	solid = StaticBody3D.new()
	add_child(solid)
	var box_at := Vector3.ZERO
	match kind:
		"camp":
			box_at = _camp()
		"ruin":
			box_at = _ruin()
		"wreck":
			box_at = _wreck()
		"hollow":
			box_at = _hollow()
	_strongbox(box_at)


## How far the ground at an offset from the middle is above the middle.
func _ground(x: float, z: float) -> float:
	var turned: Vector3 = Vector3(x, 0.0, z).rotated(Vector3.UP, rotation.y)
	return terrain.height_at(position.x + turned.x, position.z + turned.z) - position.y


## A box standing on the ground at an offset, sunk a little so that no gap
## shows on a slope.
func _box(size: Vector3, at: Vector3, material: Material, turn: Vector3 = Vector3.ZERO, hard: bool = true) -> void:
	var pos := Vector3(at.x, _ground(at.x, at.z) + at.y, at.z)
	Mat.add_mesh(self, Mat.box(size), material, pos, Vector3.ONE, turn)
	if hard:
		var shape := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = size
		shape.shape = form
		shape.position = pos
		shape.rotation = turn
		solid.add_child(shape)


func _strongbox(at: Vector3) -> void:
	cache = Cache.new()
	cache.place = self
	add_child(cache)
	cache.position = Vector3(at.x, _ground(at.x, at.z), at.z)
	var wood: Material = Mat.planks()
	var iron: Material = Mat.make(Color(0.22, 0.22, 0.25), 0.45)
	Mat.add_mesh(cache, Mat.box(Vector3(0.9, 0.5, 0.55)), wood, Vector3(0.0, 0.25, 0.0))
	Mat.add_mesh(cache, Mat.box(Vector3(0.94, 0.14, 0.59)), wood, Vector3(0.0, 0.57, 0.0))
	for x in [-0.3, 0.3]:
		Mat.add_mesh(cache, Mat.box(Vector3(0.08, 0.66, 0.6)), iron, Vector3(x, 0.33, 0.0))
	Mat.add_mesh(cache, Mat.box(Vector3(0.14, 0.16, 0.04)), Mat.make(Color(0.85, 0.65, 0.15), 0.4), Vector3(0.0, 0.42, 0.29))
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(0.94, 0.66, 0.6)
	shape.shape = form
	shape.position.y = 0.33
	cache.add_child(shape)


## A fire long gone cold, a lean-to with half its roof, and a bedroll.
func _camp() -> Vector3:
	var stone: Material = Mat.masonry(Color(0.42, 0.41, 0.4))
	var charred: Material = Mat.make(Color(0.08, 0.07, 0.07), 0.95)
	var wood: Material = Mat.timber(Color(0.36, 0.3, 0.25))
	for i in 8:
		var a: float = i * TAU / 8.0
		_box(Vector3(0.34, 0.24, 0.28), Vector3(cos(a) * 0.75, 0.08, sin(a) * 0.75), stone, Vector3(0.0, a, 0.0), false)
	_box(Vector3(0.9, 0.14, 0.14), Vector3(0.0, 0.1, 0.0), charred, Vector3(0.0, 0.5, 0.1), false)
	_box(Vector3(0.8, 0.13, 0.13), Vector3(0.05, 0.12, 0.0), charred, Vector3(0.0, 2.0, -0.1), false)
	_box(Vector3(1.1, 0.03, 1.1), Vector3(0.0, 0.02, 0.0), charred, Vector3.ZERO, false)
	# The lean-to: two forked poles, a ridge, and what is left of the roof.
	for x in [-1.5, 1.5]:
		_box(Vector3(0.12, 1.9, 0.12), Vector3(x, 0.95, -2.6), wood)
	_box(Vector3(3.3, 0.1, 0.1), Vector3(0.0, 1.9, -2.6), wood, Vector3.ZERO, false)
	_box(Vector3(1.9, 0.06, 2.4), Vector3(-0.6, 1.0, -3.55), Mat.thatch(), Vector3(-0.86, 0.0, 0.0), false)
	_box(Vector3(0.9, 0.05, 1.3), Vector3(1.0, 1.4, -3.1), Mat.thatch(), Vector3(-0.86, 0.0, 0.12), false)
	_box(Vector3(0.7, 0.12, 1.8), Vector3(-0.7, 0.07, -3.4), Mat.make(Color(0.45, 0.33, 0.24), 0.95), Vector3(0.0, 0.1, 0.0), false)
	# A stump to sit on and a pole with nothing on it.
	_box(Vector3(0.5, 0.45, 0.5), Vector3(1.6, 0.2, 0.6), wood, Vector3(0.0, 0.4, 0.0))
	_box(Vector3(0.08, 2.4, 0.08), Vector3(-2.4, 1.2, 0.8), wood, Vector3(0.0, 0.0, 0.06), false)
	return Vector3(0.9, 0.0, -3.3)


## The corner of a stone hall: walls broken down to different heights, a
## doorway, and a pillar lying where it fell.
func _ruin() -> Vector3:
	var stone: Material = Mat.masonry(Color(0.47, 0.47, 0.44))
	var dark: Material = Mat.masonry(Color(0.36, 0.38, 0.34))
	# Back wall in four runs, each lower than the last.
	var heights: Array = [3.4, 2.6, 2.9, 1.3]
	for i in 4:
		_box(Vector3(1.8, heights[i] + 0.6, 0.6), Vector3(-2.7 + i * 1.8, heights[i] * 0.5 - 0.3, -3.0), stone if i % 2 == 0 else dark)
	# Side walls, one with a doorway.
	_box(Vector3(0.6, 3.2, 2.2), Vector3(-3.3, 1.3, -1.9), dark)
	_box(Vector3(0.6, 1.6, 1.6), Vector3(-3.3, 0.5, 0.2), stone)
	_box(Vector3(0.6, 2.9, 1.3), Vector3(3.3, 1.15, -2.3), stone)
	_box(Vector3(0.6, 2.9, 1.0), Vector3(3.3, 1.15, 0.2), dark)
	_box(Vector3(0.7, 0.5, 2.6), Vector3(3.3, 2.75, -1.0), stone)
	_box(Vector3(0.6, 0.9, 1.4), Vector3(3.3, 0.15, 1.9), stone)
	# The floor, part of it still flagged.
	_box(Vector3(4.6, 0.12, 3.4), Vector3(-0.6, 0.0, -1.2), Mat.masonry(Color(0.4, 0.4, 0.38)), Vector3.ZERO, false)
	# A fallen pillar and its stump, and blocks lying about.
	_box(Vector3(0.7, 0.9, 0.7), Vector3(-1.2, 0.3, 2.4), stone)
	_box(Vector3(0.62, 3.0, 0.62), Vector3(0.9, 0.25, 3.0), stone, Vector3(0.0, 0.3, PI * 0.5))
	_box(Vector3(0.8, 0.5, 0.6), Vector3(2.0, 0.15, 1.0), dark, Vector3(0.0, 0.7, 0.1))
	_box(Vector3(0.6, 0.4, 0.5), Vector3(-2.2, 0.12, 1.3), stone, Vector3(0.1, 0.3, 0.0))
	_box(Vector3(0.5, 0.4, 0.7), Vector3(0.3, 0.1, -0.2), dark, Vector3(0.0, 1.1, 0.12), false)
	return Vector3(-2.3, 0.0, -2.2)


## A small boat cast up and broken open: keel, ribs, some planking, a mast.
func _wreck() -> Vector3:
	var wood: Material = Mat.timber(Color(0.33, 0.29, 0.26))
	var plank: Material = Mat.planks()
	var lean := 0.22
	_box(Vector3(0.34, 0.36, 8.4), Vector3(0.0, 0.2, 0.0), wood, Vector3(0.0, 0.0, lean), false)
	for i in 7:
		var z: float = -3.3 + i * 1.1
		var wide: float = 1.5 - absf(z) * 0.22
		# The ribs on one side stand; on the other most have gone.
		_box(Vector3(0.14, 1.7, 0.14), Vector3(-wide * 0.6, 0.8, z), wood, Vector3(0.0, 0.0, 0.5 + lean), false)
		if i % 3 != 1:
			_box(Vector3(0.14, 1.3, 0.14), Vector3(wide * 0.6, 0.45, z), wood, Vector3(0.0, 0.0, -0.75 + lean), false)
	# Planking still on the standing side.
	_box(Vector3(0.08, 0.5, 6.4), Vector3(-0.75, 0.55, 0.0), plank, Vector3(0.0, 0.0, 0.5 + lean))
	_box(Vector3(0.08, 0.45, 5.0), Vector3(-1.05, 1.0, -0.3), plank, Vector3(0.0, 0.0, 0.5 + lean), false)
	# Stem and stern posts, and the mast lying across.
	_box(Vector3(0.24, 1.9, 0.24), Vector3(0.0, 0.9, -4.1), wood, Vector3(-0.35, 0.0, lean))
	_box(Vector3(0.24, 1.3, 0.24), Vector3(0.0, 0.6, 4.1), wood, Vector3(0.3, 0.0, lean))
	_box(Vector3(0.2, 6.0, 0.2), Vector3(1.6, 0.5, 0.6), wood, Vector3(1.45, 0.5, 0.0))
	_box(Vector3(0.7, 0.5, 0.7), Vector3(2.6, 0.2, -2.2), plank, Vector3(0.0, 0.5, 0.0))
	return Vector3(0.75, 0.0, 1.6)


## Three great stones leaning together under a capstone, open to one side.
func _hollow() -> Vector3:
	var rock: Material = Mat.make(Color(0.36, 0.36, 0.37), 0.97)
	var pale: Material = Mat.make(Color(0.45, 0.44, 0.41), 0.97)
	_box(Vector3(1.3, 3.8, 3.6), Vector3(-2.3, 1.2, -0.6), rock, Vector3(0.0, 0.22, -0.14))
	_box(Vector3(1.4, 3.6, 3.4), Vector3(2.3, 1.1, -0.5), pale, Vector3(0.0, -0.1, 0.12))
	_box(Vector3(4.4, 3.5, 1.3), Vector3(0.0, 1.1, -2.6), rock, Vector3(0.1, 0.0, 0.0))
	_box(Vector3(6.4, 1.1, 5.2), Vector3(0.0, 3.3, -0.7), pale, Vector3(0.07, 0.2, -0.06))
	# Smaller stones fallen round the mouth.
	_box(Vector3(1.1, 0.8, 0.9), Vector3(-2.7, 0.2, 2.2), pale, Vector3(0.0, 0.5, 0.15))
	_box(Vector3(0.8, 0.6, 1.0), Vector3(3.0, 0.15, 2.0), rock, Vector3(0.1, 1.0, 0.0))
	_box(Vector3(3.2, 0.1, 3.0), Vector3(0.0, 0.0, -0.6), Mat.make(Color(0.2, 0.18, 0.16), 0.95), Vector3.ZERO, false)
	return Vector3(0.0, 0.0, -1.4)
