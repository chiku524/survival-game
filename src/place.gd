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
## What there is to read at each.
const LORE := {
	"camp": ["",
		"Cut into the ridge pole: 'Mended nine pots at the market and was paid for four. Going north, where they have more pots than sense.'",
		"A tally of sacks is scratched on a slate, every line struck through. Under the last: 'The wood here burns too wet. Try the red banks.'",
		"A scrap of hide, written on in soot: 'Good clay, good iron, bad neighbours. We leave what we cannot carry.'",
		"Notches run down the lean-to pole, one for each night's watch. They stop at forty-one.",
		"Burned into the stump: 'If you have come this far, what is in the box is yours. We went on up.'"],
	"ruin": ["",
		"A stone by the door is cut with a name worn too smooth to read, and under it, plainly: 'built this with my own hands.'",
		"Carved over the hearth: 'Guests eat first.' The moss has left those words alone.",
		"A fired tile set in the wall reads: 'Third kiln. The first two fell down. This one will not.'",
		"On the door post is a row of marks for children's heights, with names. The tallest mark has no name by it.",
		"Letters ring the fallen pillar: 'It fell from the sky and we were not afraid. We built where it lay.'"],
	"wreck": ["",
		"The name board is still nailed to the stern. Below it someone has added, with a knife: 'She never did like this shore.'",
		"A bottle wedged under the keel holds a list: eel pots, lamp oil, a fiddle string. Nothing is crossed off.",
		"The stern post is burned with a maker's mark and the words 'Carries ore. Does not carry fools.'",
		"Chalked inside the planking, almost gone: 'Fog four days. Heard the rocks before we saw them.'",
		"A brass plate on the stem reads 'The Far Venture, to go as far as there is.' She went this far."],
	"hollow": ["",
		"Small bones and a child's wooden horse lie at the back. Somebody played here, and a fox lived here after.",
		"Scratched under the capstone: 'Turnips left. Onions right. Do not let Odo keep the count.'",
		"The stone at the back is black with old smoke. A hand print in red clay is pressed beside it, and a smaller one below.",
		"Two rusted hinges are set in the rock with no door between them. Cut above: 'Kept shut in winter.'",
		"A line is cut along the wall at shoulder height, marked 'snow, the bad year.' A second line is above your head."],
}
## What the stone and wood of each region are tinted with: plain, mossed,
## red, cold grey, and pale.
const TINT := [Color.WHITE, Color.WHITE, Color(0.82, 0.95, 0.78), Color(1.12, 0.86, 0.76), Color(0.8, 0.84, 0.95), Color(1.08, 1.1, 1.2)]
## What lies on top of the stones in some regions: moss, and snow.
const CAPS := {2: Color(0.27, 0.42, 0.2), 5: Color(0.93, 0.95, 0.98)}
## Nothing grows this close to the middle of one.
const BARE := 8.0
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
		if place.moonfall and place.searched:
			return "[E] Claim Moonfall treasure"
		return "[E] Read what is written here" if place.searched else "[E] Search the strongbox"


var index := 0
var kind := ""
var title := ""
var tier := 1
var cache: Cache
## Whether the player at this game has already searched it.
var searched := false
var moonfall := false
var crystals: Node3D
## Whether that player has heard of it or seen it, so that it is on their map.
var known := false
## Its own run of chances, so that no two of a kind are quite alike and
## every game still builds the same.
var vary := RandomNumberGenerator.new()
var terrain
var solid: StaticBody3D


func setup(number: int, what: String, region: int, land) -> void:
	index = number
	kind = what
	tier = region
	title = NAMES[kind][region]
	terrain = land
	vary.seed = 5501 + number * 131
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


## Faceted stones at the entrance and a floating shard above the chest.
## This is decoration only. It never changes the terrain or collision.
func set_moonfall(active: bool) -> void:
	moonfall = active
	if not active:
		if crystals != null:
			crystals.hide()
		return
	if crystals != null:
		crystals.show()
		return
	crystals = Node3D.new()
	add_child(crystals)
	var gem := CylinderMesh.new()
	gem.radial_segments = 5
	gem.rings = 0
	gem.top_radius = 0.0
	gem.bottom_radius = 0.18
	gem.height = 1.0
	var mint := Mat.glowing(Color("42e6ce"), 0.86)
	var blue := Mat.glowing(Color("547adf"), 0.52)
	for side in [-1, 1]:
		for i in 5:
			var x: float = side * (1.67 + i * 0.24)
			var z := 1.52 + 0.22 * sin(i * 2.0)
			var height := 0.65 + 0.85 * pow(sin(i * 1.16), 2.0)
			var root := Vector3(x, _ground(x, z) + height * 0.42, z)
			Mat.add_mesh(crystals, gem, mint if i % 2 == 0 else blue, root, Vector3(1, height, 1), Vector3(0.17, i, side * (2 - i) * 0.24))
	var shard := Node3D.new()
	crystals.add_child(shard)
	shard.position = cache.position + Vector3.UP * 1.23
	for sign_y in [-1, 1]:
		Mat.add_mesh(shard, gem, mint if sign_y > 0 else blue, Vector3.UP * sign_y * 0.14, Vector3(0.85, 0.28, 0.85), Vector3(0, 0, PI if sign_y < 0 else 0.0))
	var light := OmniLight3D.new()
	light.light_color = Color("65f6eb")
	light.omni_range = 4.5
	light.light_energy = 1.6
	shard.add_child(light)
	var drift := shard.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	drift.tween_property(shard, "position:y", shard.position.y + 0.18, 1.3)
	drift.tween_property(shard, "position:y", shard.position.y, 1.3)


## A colour as it is in this region.
func _c(color: Color) -> Color:
	return color * TINT[tier]


## How far the ground at an offset from the middle is above the middle.
func _ground(x: float, z: float) -> float:
	var turned: Vector3 = Vector3(x, 0.0, z).rotated(Vector3.UP, rotation.y)
	return terrain.height_at(position.x + turned.x, position.z + turned.z) - position.y


## A box standing on the ground at an offset, sunk a little so that no gap
## shows on a slope.
func _box(size: Vector3, at: Vector3, material: Material, turn: Vector3 = Vector3.ZERO, hard: bool = true) -> void:
	var pos := Vector3(at.x, _ground(at.x, at.z) + at.y, at.z)
	if kind == "hollow" and hard:
		var stone := Mat.add_mesh(self, Mat.rock(solid.get_child_count(), true), Mat.shader("res://shaders/rock.gdshader"), pos, size, turn)
		stone.set_instance_shader_parameter("tint", material.albedo_color)
		stone.set_instance_shader_parameter("glow", Color("57bfde"))
	else:
		Mat.add_mesh(self, Mat.box(size), material, pos, Vector3.ONE, turn)
	# Moss or snow lies on whatever stands fairly upright and is big enough.
	if kind != "hollow" and CAPS.has(tier) and hard and size.y > 0.35 and absf(turn.x) < 0.2 and absf(turn.z) < 0.2:
		Mat.add_mesh(self, Mat.box(Vector3(size.x + 0.05, 0.07, size.z + 0.05)), Mat.make(CAPS[tier], 0.95), pos + Vector3(0.0, size.y * 0.5 + 0.03, 0.0).rotated(Vector3.RIGHT, turn.x).rotated(Vector3.BACK, turn.z), Vector3.ONE, turn)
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
	var stone: Material = Mat.masonry(_c(Color(0.42, 0.41, 0.4)))
	var charred: Material = Mat.make(_c(Color(0.08, 0.07, 0.07)), 0.95)
	var wood: Material = Mat.timber(_c(Color(0.36, 0.3, 0.25)))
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
	if vary.randf() < 0.6:
		_box(Vector3(0.9, 0.05, 1.3), Vector3(1.0, 1.4, -3.1), Mat.thatch(), Vector3(-0.86, 0.0, 0.12), false)
	_box(Vector3(0.7, 0.12, 1.8), Vector3(-0.7, 0.07, -3.4), Mat.make(_c(Color(0.45, 0.33, 0.24)), 0.95), Vector3(0.0, 0.1, 0.0), false)
	# A stump to sit on and a pole with nothing on it.
	_box(Vector3(0.5, 0.45, 0.5), Vector3(1.6, 0.2, 0.6), wood, Vector3(0.0, 0.4, 0.0))
	_box(Vector3(0.08, 2.4, 0.08), Vector3(-2.4, 1.2, 0.8), wood, Vector3(0.0, 0.0, vary.randf_range(-0.2, 0.2)), false)
	# Some left a pile of cut wood, some a second stump.
	if vary.randf() < 0.5:
		for i in 3:
			_box(Vector3(1.2, 0.16, 0.16), Vector3(2.6, 0.08 + (0.15 if i == 2 else 0.0), 2.0 + (0.09 if i == 2 else i * 0.18)), wood, Vector3(0.0, 0.3, 0.0), false)
	else:
		_box(Vector3(0.45, 0.4, 0.45), Vector3(-1.5, 0.18, 1.5), wood, Vector3(0.0, 1.0, 0.0))
	return Vector3(0.9, 0.0, -3.3)


## The corner of a stone hall: walls broken down to different heights, a
## doorway, and a pillar lying where it fell.
func _ruin() -> Vector3:
	var stone: Material = Mat.masonry(_c(Color(0.47, 0.47, 0.44)))
	var dark: Material = Mat.masonry(_c(Color(0.36, 0.38, 0.34)))
	# Back wall in four runs, each lower than the last.
	var heights: Array = [3.4, 2.6, 2.9, 1.3]
	var first: int = vary.randi_range(0, 3)
	for i in 4:
		var tall: float = heights[(i + first) % 4] * vary.randf_range(0.75, 1.15)
		_box(Vector3(1.8, tall + 0.6, 0.6), Vector3(-2.7 + i * 1.8, tall * 0.5 - 0.3, -3.0), stone if i % 2 == 0 else dark)
	# Side walls, one with a doorway.
	_box(Vector3(0.6, 3.2, 2.2), Vector3(-3.3, 1.3, -1.9), dark)
	_box(Vector3(0.6, 1.6, 1.6), Vector3(-3.3, 0.5, 0.2), stone)
	_box(Vector3(0.6, 2.9, 1.3), Vector3(3.3, 1.15, -2.3), stone)
	_box(Vector3(0.6, 2.9, 1.0), Vector3(3.3, 1.15, 0.2), dark)
	_box(Vector3(0.7, 0.5, 2.6), Vector3(3.3, 2.75, -1.0), stone)
	_box(Vector3(0.6, 0.9, 1.4), Vector3(3.3, 0.15, 1.9), stone)
	# The floor, part of it still flagged.
	_box(Vector3(4.6, 0.12, 3.4), Vector3(-0.6, 0.0, -1.2), Mat.masonry(_c(Color(0.4, 0.4, 0.38))), Vector3.ZERO, false)
	# A fallen pillar and its stump, and blocks lying about.
	_box(Vector3(0.7, 0.9, 0.7), Vector3(-1.2, 0.3, 2.4), stone)
	_box(Vector3(0.62, 3.0, 0.62), Vector3(0.9, 0.25, 3.0), stone, Vector3(0.0, 0.3, PI * 0.5))
	_box(Vector3(0.8, 0.5, 0.6), Vector3(2.0, 0.15, 1.0), dark, Vector3(0.0, 0.7, 0.1))
	_box(Vector3(0.6, 0.4, 0.5), Vector3(-2.2, 0.12, 1.3), stone, Vector3(0.1, 0.3, 0.0))
	_box(Vector3(0.5, 0.4, 0.7), Vector3(0.3, 0.1, -0.2), dark, Vector3(0.0, 1.1, 0.12), false)
	return Vector3(-2.3, 0.0, -2.2)


## A small boat cast up and broken open: keel, ribs, some planking, a mast.
func _wreck() -> Vector3:
	var wood: Material = Mat.timber(_c(Color(0.33, 0.29, 0.26)))
	var plank: Material = Mat.planks()
	var lean: float = vary.randf_range(0.12, 0.32)
	var gone: int = vary.randi_range(0, 2)
	_box(Vector3(0.34, 0.36, 8.4), Vector3(0.0, 0.2, 0.0), wood, Vector3(0.0, 0.0, lean), false)
	for i in 7:
		var z: float = -3.3 + i * 1.1
		var wide: float = 1.5 - absf(z) * 0.22
		# The ribs on one side stand; on the other most have gone.
		_box(Vector3(0.14, 1.7, 0.14), Vector3(-wide * 0.6, 0.8, z), wood, Vector3(0.0, 0.0, 0.5 + lean), false)
		if i % 3 != gone:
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
	var rock: Material = Mat.make(_c(Color(0.36, 0.36, 0.37)), 0.97)
	var pale: Material = Mat.make(_c(Color(0.45, 0.44, 0.41)), 0.97)
	_box(Vector3(1.3, 3.8, 3.6), Vector3(-2.3, 1.2, -0.6), rock, Vector3(0.0, 0.22, -0.14))
	_box(Vector3(1.4, 3.6, 3.4), Vector3(2.3, 1.1, -0.5), pale, Vector3(0.0, -0.1, 0.12))
	_box(Vector3(4.4, 3.5, 1.3), Vector3(0.0, 1.1, -2.6), rock, Vector3(0.1, 0.0, 0.0))
	_box(Vector3(6.4, 1.1, 5.2), Vector3(0.0, 3.3, -0.7), pale, Vector3(0.07, 0.2, -0.06))
	# Smaller stones fallen round the mouth.
	for i in vary.randi_range(2, 4):
		var wide: float = vary.randf_range(0.7, 1.3)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_box(Vector3(wide, wide * 0.7, wide * 0.9), Vector3(side * vary.randf_range(2.6, 3.6), wide * 0.2, vary.randf_range(1.6, 3.4)), pale if i % 2 == 0 else rock, Vector3(0.0, vary.randf() * 3.0, 0.12))
	_box(Vector3(3.2, 0.1, 3.0), Vector3(0.0, 0.0, -0.6), Mat.make(_c(Color(0.2, 0.18, 0.16)), 0.95), Vector3.ZERO, false)
	return Vector3(0.0, 0.0, -1.4)
