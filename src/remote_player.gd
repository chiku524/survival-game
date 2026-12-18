extends Node3D
## Another player in a multiplayer game, shown from the positions they send.

const Mat := preload("res://src/materials.gd")
const Sounds := preload("res://src/sounds.gd")
const Held := preload("res://src/held.gd")
const Balance := preload("res://src/balance.gd")

const RaftScript := preload("res://src/raft.gd")

var target_pos := Vector3.ZERO
## The land, so that somebody standing on deep water is seen to be on a
## raft, and the raft itself.
var terrain
var raft: Node3D
var afloat := false
var target_yaw := 0.0
var has_target := false
## Ground speed in metres per second, so deer can tell sneaking from running.
var speed := 0.0
var label: Label3D
## What was last said aloud, shown over the name, and for how much longer.
var words: Label3D
var words_left := 0.0
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
## The lower halves of the legs and arms, which bend at the knee and elbow.
var knees: Array[Node3D] = []
var elbows: Array[Node3D] = []
var phase := 0.0
## Something solid to aim at; its "peer" meta says whose body it is.
var body: StaticBody3D
## True for the body of the player at this PC, seen in third person: it has
## no name over it and nothing solid, and the player moves it.
var own := false
## The right hand, and whatever is in it.
var hand: Node3D
var tool: Node3D
## What is in the hand now, and the light of it if it is a torch.
var shown := ""
var glow: OmniLight3D
## How many times this body has been seen to strike.
var swings := 0
var swing_time := 0.0
## Seconds the guard is still shown raised; kept up by being told again.
var guard_time := 0.0
## Seconds left of drawing back to strike.
var wind_time := 0.0
## How far forward the arm that holds something is carried.
var carry := 0.5
## When the server last said where this player is.
var seen_ms := 0
## A body on a server with nobody watching: nothing to see or hear.
var quiet := false


func setup(id: int, player_name: String, mine: bool = false, bare: bool = false) -> void:
	own = mine
	quiet = bare
	if bare:
		hand = Node3D.new()
		add_child(hand)
	else:
		_dress(id)
	if own:
		# One's own body has no name over it, but what one says shows.
		_make_words()
		return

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
	if bare:
		return

	label = Label3D.new()
	label.position.y = 2.15
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.004
	label.font_size = 56
	label.outline_size = 14
	add_child(label)
	set_player_name(player_name)
	_make_words()


func _make_words() -> void:
	words = Label3D.new()
	words.position.y = 2.5
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.pixel_size = 0.004
	words.font_size = 46
	words.outline_size = 18
	# A warm yellow with a heavy dark edge, to be read against a bright sky.
	words.modulate = Color(1.0, 0.86, 0.45)
	words.outline_modulate = Color(0.05, 0.04, 0.02)
	words.visible = false
	add_child(words)


## The body itself: torso, head, arms, and legs.
func _dress(id: int) -> void:
	# Each player gets their own clothes, hair, and skin, in the plain dyes
	# and undyed wool, linen, and leather that people wear out here.
	var pick := RandomNumberGenerator.new()
	pick.seed = hash("person %d" % id)
	var dyes: Array = [Color(0.62, 0.57, 0.46), Color(0.46, 0.4, 0.31), Color(0.35, 0.4, 0.28), Color(0.3, 0.34, 0.4), Color(0.5, 0.25, 0.2), Color(0.55, 0.47, 0.3), Color(0.36, 0.31, 0.36), Color(0.72, 0.68, 0.58), Color(0.3, 0.36, 0.33), Color(0.58, 0.4, 0.24)]
	var shirt: Color = _vary(dyes[(id + pick.randi_range(0, 3)) % dyes.size()], pick, 0.035)
	var trousers: Color = _vary([Color(0.24, 0.22, 0.2), Color(0.33, 0.27, 0.2), Color(0.3, 0.3, 0.27), Color(0.2, 0.22, 0.26), Color(0.4, 0.35, 0.27)][pick.randi_range(0, 4)], pick, 0.04)
	var tone: float = pick.randf()
	var skin: Color = Color(0.93, 0.76, 0.64).lerp(Color(0.72, 0.52, 0.38), clampf(tone * 1.6, 0.0, 1.0)).lerp(Color(0.38, 0.25, 0.17), clampf(tone * 1.6 - 0.6, 0.0, 1.0))
	var hair: Color = [Color(0.08, 0.06, 0.05), Color(0.2, 0.13, 0.08), Color(0.36, 0.23, 0.12), Color(0.55, 0.4, 0.22), Color(0.6, 0.3, 0.14), Color(0.55, 0.53, 0.5)][pick.randi_range(0, 5)]
	if tone > 0.7 and pick.randf() < 0.8:
		hair = Color(0.07, 0.05, 0.04)
	var leather: Color = _vary(Color(0.32, 0.22, 0.14), pick, 0.05)
	var boot: Color = _vary(Color(0.2, 0.15, 0.11), pick, 0.03)
	var long_sleeves: bool = pick.randf() < 0.6
	var jerkin: bool = pick.randf() < 0.4
	var style: int = pick.randi_range(0, 2)
	# A few shave their heads.
	if pick.randf() < 0.12:
		style = 3
	var beard: bool = pick.randf() < 0.35
	var lip: Color = skin.lerp(Color(0.5, 0.27, 0.25), 0.3)

	shirt = _stuff(shirt, Mat.PERSON_CLOTH)
	trousers = _stuff(trousers, Mat.PERSON_CLOTH)
	leather = _stuff(leather, Mat.PERSON_LEATHER)
	boot = _stuff(boot, Mat.PERSON_LEATHER)
	skin = _stuff(skin, Mat.PERSON_SKIN)
	lip = _stuff(lip, Mat.PERSON_SKIN)
	hair = _stuff(hair, Mat.PERSON_HAIR)
	var look: Material = Mat.person()
	var key := "person_%d" % id

	# Hips and seat, under the shirt.
	Mat.add_mesh(self, Mat.loft(key + "_hips", [
		[Vector3(0.0, 0.8, 0.0), 0.15, 0.1, trousers],
		[Vector3(0.0, 0.88, 0.005), 0.156, 0.104, trousers],
		[Vector3(0.0, 0.98, 0.0), 0.145, 0.095, trousers],
	]), look, Vector3.ZERO)
	# The shirt hangs to below the belt and is drawn in at the waist; the
	# chest is deeper than the back, and the shoulders fall away to the arms.
	Mat.add_mesh(self, Mat.loft(key + "_torso", [
		[Vector3(0.0, 0.8, 0.002), 0.176, 0.12, shirt],
		[Vector3(0.0, 0.9, 0.0), 0.166, 0.11, shirt],
		[Vector3(0.0, 1.02, 0.0), 0.152, 0.098, shirt],
		[Vector3(0.0, 1.16, -0.004), 0.166, 0.108, shirt],
		[Vector3(0.0, 1.29, -0.01), 0.182, 0.118, shirt],
		[Vector3(0.0, 1.38, -0.004), 0.196, 0.11, shirt],
		[Vector3(0.0, 1.44, 0.004), 0.17, 0.096, shirt],
		[Vector3(0.0, 1.49, 0.008), 0.13, 0.084, shirt],
		[Vector3(0.0, 1.535, 0.01), 0.082, 0.072, shirt],
		[Vector3(0.0, 1.565, 0.012), 0.069, 0.067, shirt],
	]), look, Vector3.ZERO)
	if jerkin:
		# A sleeveless leather jerkin over the shirt.
		Mat.add_mesh(self, Mat.loft(key + "_jerkin", [
			[Vector3(0.0, 0.86, 0.002), 0.176, 0.12, leather],
			[Vector3(0.0, 1.02, 0.0), 0.158, 0.104, leather],
			[Vector3(0.0, 1.16, -0.004), 0.172, 0.114, leather],
			[Vector3(0.0, 1.29, -0.01), 0.188, 0.124, leather],
			[Vector3(0.0, 1.38, -0.004), 0.198, 0.116, leather],
			[Vector3(0.0, 1.44, 0.004), 0.168, 0.098, leather],
			[Vector3(0.0, 1.48, 0.008), 0.09, 0.075, leather],
		]), look, Vector3.ZERO)
	# A belt of leather with a buckle.
	Mat.add_mesh(self, Mat.loft(key + "_belt", [
		[Vector3(0.0, 0.925, 0.0), 0.171, 0.115, leather],
		[Vector3(0.0, 0.95, 0.0), 0.172, 0.116, leather],
		[Vector3(0.0, 0.975, 0.0), 0.169, 0.113, leather],
	]), look, Vector3.ZERO)
	Mat.add_mesh(self, Mat.box(Vector3(0.05, 0.04, 0.012)), Mat.make(Color(0.55, 0.5, 0.4), 0.35), Vector3(0.0, 0.95, -0.117))
	# The neck, and the head: a jaw and chin, cheeks, a brow, and the round
	# of the skull behind.
	Mat.add_mesh(self, Mat.loft(key + "_neck", [
		[Vector3(0.0, 1.5, 0.012), 0.062, 0.064, skin],
		[Vector3(0.0, 1.6, 0.014), 0.055, 0.058, skin],
		[Vector3(0.0, 1.67, 0.02), 0.056, 0.06, skin],
	], 10), look, Vector3.ZERO)
	Mat.add_mesh(self, Mat.loft(key + "_head", [
		[Vector3(0.0, 1.625, -0.05), 0.032, 0.022, skin],
		[Vector3(0.0, 1.645, -0.034), 0.062, 0.06, skin],
		[Vector3(0.0, 1.68, -0.014), 0.075, 0.088, skin],
		[Vector3(0.0, 1.72, -0.005), 0.077, 0.1, skin],
		[Vector3(0.0, 1.765, 0.0), 0.079, 0.102, skin],
		[Vector3(0.0, 1.81, 0.004), 0.072, 0.096, skin],
		[Vector3(0.0, 1.85, 0.006), 0.05, 0.07, skin],
		[Vector3(0.0, 1.872, 0.006), 0.02, 0.03, skin],
	], 16), look, Vector3.ZERO)
	# Hair: a cap over the crown and down the back of the head, longer for
	# some; a shaved head has none.
	if style != 3:
		var fringe: float = 1.775 if style == 1 else 1.79
		Mat.add_mesh(self, Mat.loft(key + "_hair", [
			[Vector3(0.0, fringe - 0.035, 0.03), 0.085, 0.09, hair],
			[Vector3(0.0, fringe, 0.015), 0.088, 0.109, hair],
			[Vector3(0.0, 1.835, 0.01), 0.082, 0.106, hair],
			[Vector3(0.0, 1.872, 0.008), 0.062, 0.08, hair],
			[Vector3(0.0, 1.9, 0.008), 0.022, 0.03, hair],
		], 16), look, Vector3.ZERO)
		Mat.add_mesh(self, Mat.loft(key + "_nape", [
			[Vector3(0.0, 1.82, 0.03), 0.085, 0.086, hair],
			[Vector3(0.0, 1.74, 0.036), 0.084, 0.08, hair],
			[Vector3(0.0, 1.685, 0.045), 0.066, 0.062, hair],
		], 14), look, Vector3.ZERO)
	if style == 2:
		# Hair worn long, down to the shoulders.
		Mat.add_mesh(self, Mat.loft(key + "_locks", [
			[Vector3(0.0, 1.82, 0.04), 0.085, 0.075, hair],
			[Vector3(0.0, 1.7, 0.05), 0.086, 0.066, hair],
			[Vector3(0.0, 1.58, 0.062), 0.085, 0.05, hair],
			[Vector3(0.0, 1.52, 0.072), 0.07, 0.03, hair],
		], 14), look, Vector3.ZERO)
	if beard:
		Mat.add_mesh(self, Mat.loft(key + "_beard", [
			[Vector3(0.0, 1.612, -0.056), 0.036, 0.03, hair],
			[Vector3(0.0, 1.64, -0.036), 0.069, 0.066, hair],
			[Vector3(0.0, 1.675, -0.015), 0.08, 0.092, hair],
			[Vector3(0.0, 1.692, -0.01), 0.08, 0.096, hair],
		], 16), look, Vector3.ZERO)
	# A nose, ears, brows, eyes, and a mouth.
	Mat.add_mesh(self, Mat.loft(key + "_nose", [
		[Vector3(0.0, 1.738, -0.097), 0.01, 0.009, skin],
		[Vector3(0.0, 1.706, -0.112), 0.013, 0.013, skin],
		[Vector3(0.0, 1.692, -0.11), 0.017, 0.012, skin],
	], 8), look, Vector3.ZERO)
	var lips: float = -0.104 if beard else -0.099
	Mat.add_mesh(self, Mat.loft(key + "_mouth", [
		[Vector3(-0.021, 1.664, lips + 0.007), 0.004, 0.004, lip],
		[Vector3(0.0, 1.662, lips), 0.006, 0.006, lip],
		[Vector3(0.021, 1.664, lips + 0.007), 0.004, 0.004, lip],
	], 6), look, Vector3.ZERO)
	# Eyes drawn large and bright, as in an anime: a tall iris in a clear
	# colour, and a spark of light in each.
	var white: StandardMaterial3D = Mat.make(Color(0.86, 0.84, 0.8), 0.3)
	var iris: StandardMaterial3D = Mat.make([Color(0.42, 0.22, 0.08), Color(0.18, 0.42, 0.78), Color(0.2, 0.52, 0.26)][id % 3], 0.15)
	var spark: StandardMaterial3D = Mat.glowing(Color(1.0, 1.0, 1.0), 0.6)
	for side in [-1.0, 1.0]:
		Mat.add_mesh(self, _ear(key, skin), look, Vector3(0.077 * side, 1.727, 0.012), Vector3(side, 1.0, 1.0))
		Mat.add_mesh(self, Mat.sphere(), white, Vector3(0.031 * side, 1.734, -0.094), Vector3(0.021, 0.017, 0.012))
		Mat.add_mesh(self, Mat.sphere(), iris, Vector3(0.031 * side, 1.733, -0.1), Vector3(0.012, 0.016, 0.008))
		Mat.add_mesh(self, Mat.sphere(), spark, Vector3(0.031 * side + 0.004, 1.738, -0.104), Vector3(0.0045, 0.0045, 0.003))
		Mat.add_mesh(self, Mat.loft(key + "_brow", [
			[Vector3(0.01, 1.757, -0.1), 0.006, 0.005, hair],
			[Vector3(0.032, 1.761, -0.099), 0.007, 0.006, hair],
			[Vector3(0.054, 1.755, -0.088), 0.005, 0.004, hair],
		], 6), look, Vector3.ZERO, Vector3(side, 1.0, 1.0))

		# Arms: an upper arm from the shoulder, and a forearm and hand that
		# bend at the elbow.
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.178 * side, 1.4, 0.006)
		shoulder.rotation.z = 0.07 * side
		add_child(shoulder)
		Mat.add_mesh(shoulder, Mat.loft(key + "_upper_arm", [
			[Vector3(0.0, 0.0, 0.0), 0.05, 0.058, shirt],
			[Vector3(0.0, -0.07, 0.0), 0.054, 0.058, shirt],
			[Vector3(0.0, -0.2, 0.0), 0.047, 0.05, shirt],
			[Vector3(0.0, -0.3, 0.0), 0.042, 0.045, shirt],
		], 10), look, Vector3.ZERO)
		var elbow := Node3D.new()
		elbow.position = Vector3(0.0, -0.3, 0.0)
		shoulder.add_child(elbow)
		var cuff: Color = shirt if long_sleeves else skin
		Mat.add_mesh(elbow, Mat.loft(key + "_forearm", [
			[Vector3(0.0, 0.02, 0.0), 0.043, 0.046, shirt],
			[Vector3(0.0, -0.05, -0.004), 0.044, 0.047, cuff if not long_sleeves else shirt],
			[Vector3(0.0, -0.16, 0.0), 0.036, 0.036, cuff],
			[Vector3(0.0, -0.235, 0.0), 0.029, 0.026, skin],
		], 10), look, Vector3.ZERO)
		if not long_sleeves:
			# Sleeves rolled to the elbow.
			Mat.add_mesh(elbow, Mat.loft(key + "_roll", [
				[Vector3(0.0, 0.01, 0.0), 0.049, 0.052, shirt],
				[Vector3(0.0, -0.035, 0.0), 0.05, 0.053, shirt],
			], 10), look, Vector3.ZERO)
		# A hand: palm and fingers together, held with the thumb forward.
		Mat.add_mesh(elbow, Mat.loft(key + "_hand", [
			[Vector3(0.0, -0.235, 0.0), 0.02, 0.027, skin],
			[Vector3(0.0, -0.28, -0.004), 0.019, 0.04, skin],
			[Vector3(0.0, -0.32, -0.002), 0.016, 0.037, skin],
			[Vector3(0.002 * side, -0.355, 0.004), 0.011, 0.028, skin],
		], 9), look, Vector3.ZERO)
		Mat.add_mesh(elbow, Mat.loft(key + "_thumb", [
			[Vector3(0.004 * side, -0.255, -0.022), 0.011, 0.011, skin],
			[Vector3(0.002 * side, -0.29, -0.04), 0.009, 0.009, skin],
			[Vector3(0.0, -0.31, -0.044), 0.007, 0.007, skin],
		], 7), look, Vector3.ZERO)
		arms.append(shoulder)
		elbows.append(elbow)

		# Legs: thigh from the hip, and shin and boot that bend at the knee.
		var hip := Node3D.new()
		hip.position = Vector3(0.088 * side, 0.92, 0.0)
		add_child(hip)
		Mat.add_mesh(hip, Mat.loft(key + "_thigh", [
			[Vector3(0.0, 0.04, 0.0), 0.084, 0.092, trousers],
			[Vector3(0.0, -0.18, -0.006), 0.074, 0.08, trousers],
			[Vector3(0.0, -0.36, 0.0), 0.058, 0.062, trousers],
			[Vector3(0.0, -0.44, 0.0), 0.054, 0.058, trousers],
		], 10), look, Vector3.ZERO)
		var knee := Node3D.new()
		knee.position = Vector3(0.0, -0.43, 0.0)
		hip.add_child(knee)
		Mat.add_mesh(knee, Mat.loft(key + "_shin", [
			[Vector3(0.0, 0.02, -0.004), 0.054, 0.058, trousers],
			[Vector3(0.0, -0.12, 0.01), 0.052, 0.062, trousers],
			[Vector3(0.0, -0.26, 0.0), 0.042, 0.045, trousers],
		], 10), look, Vector3.ZERO)
		# A boot: a turned-down cuff, the ankle, and a foot with a heel and toe.
		Mat.add_mesh(knee, Mat.loft(key + "_boot", [
			[Vector3(0.0, -0.2, 0.004), 0.056, 0.06, boot],
			[Vector3(0.0, -0.245, 0.004), 0.054, 0.058, boot],
			[Vector3(0.0, -0.33, 0.0), 0.046, 0.05, boot],
			[Vector3(0.0, -0.42, -0.004), 0.045, 0.054, boot],
		], 10), look, Vector3.ZERO)
		Mat.add_mesh(knee, Mat.loft(key + "_foot", [
			[Vector3(0.0, -0.445, 0.04), 0.04, 0.035, boot],
			[Vector3(0.0, -0.455, -0.02), 0.046, 0.04, boot],
			[Vector3(0.0, -0.47, -0.09), 0.047, 0.028, boot],
			[Vector3(0.0, -0.475, -0.135), 0.034, 0.02, boot],
		], 10), look, Vector3.ZERO)
		legs.append(hip)
		knees.append(knee)
	hand = Node3D.new()
	hand.position = Vector3(0.0, -0.3, -0.02)
	elbows[1].add_child(hand)


## A colour a little lighter or darker, warmer or cooler, than `base`.
static func _vary(base: Color, pick: RandomNumberGenerator, amount: float) -> Color:
	return Color(clampf(base.r + pick.randf_range(-amount, amount), 0.0, 1.0), clampf(base.g + pick.randf_range(-amount, amount), 0.0, 1.0), clampf(base.b + pick.randf_range(-amount, amount), 0.0, 1.0))


## `color` marked as being made of `stuff`, for the person material.
static func _stuff(color: Color, stuff: float) -> Color:
	return Color(color.r, color.g, color.b, stuff)


## An ear: a curled rim standing out from the side of the head.
static func _ear(key: String, skin: Color) -> ArrayMesh:
	return Mat.loft(key + "_ear", [
		[Vector3(0.0, 0.03, 0.006), 0.008, 0.012, skin],
		[Vector3(0.008, 0.012, 0.012), 0.012, 0.02, skin],
		[Vector3(0.01, -0.012, 0.01), 0.011, 0.018, skin],
		[Vector3(0.002, -0.03, 0.0), 0.007, 0.01, skin],
	], 8)


func set_player_name(player_name: String) -> void:
	if label != null:
		label.text = player_name


## Put something in the right hand, or "" for nothing.
func hold(item: String) -> void:
	shown = item
	if tool != null:
		tool.queue_free()
		tool = null
	if glow != null:
		glow.queue_free()
		glow = null
	if item == "" or quiet:
		return
	if item == "Torch" and not own:
		# The player's own torch is lit by the player; this is someone else's.
		glow = OmniLight3D.new()
		glow.position = Vector3(0.5, 2.0, -0.8)
		glow.light_color = Color(1.0, 0.72, 0.42)
		glow.light_energy = 4.5
		glow.omni_range = 20.0
		glow.omni_attenuation = 1.3
		add_child(glow)
	tool = Held.make(item)
	carry = 1.25 if item == "Torch" else (0.9 if item == "Bow" else 0.5)
	hand.add_child(tool)
	# Things are made standing upright; lean them the way they are carried.
	if item == "Bow":
		tool.rotation.x = -0.9
	elif item == "Torch":
		tool.rotation.x = -1.25
	elif item.ends_with(" Rod"):
		tool.rotation.x = -1.6
	elif item.ends_with("Spear"):
		tool.rotation.x = -1.95
	else:
		tool.rotation.x = -1.5


## Where the end of the fishing rod is, for the line.
func tip() -> Vector3:
	if tool != null and tool.has_node("Tip"):
		return tool.get_node("Tip").global_position
	return hand.global_position


## Strike with the right arm.
## This player's guard is up.
func guard() -> void:
	guard_time = 1.2


func swing() -> void:
	swing_time = 0.3
	wind_time = 0.0
	swings += 1


## Draw the arm back for a blow that is about to come.
func wind(seconds: float) -> void:
	wind_time = seconds + 0.1


## Move the limbs of the player's own body, which is carried by the player.
func walk(ground_speed: float, delta: float) -> void:
	speed = ground_speed
	_stride(delta)


func set_target(pos: Vector3, yaw: float) -> void:
	target_pos = pos
	target_yaw = yaw
	if not has_target:
		has_target = true
		visible = true
		global_position = pos
		rotation.y = yaw


## Out of view: the server no longer says where this player is.
func lose() -> void:
	has_target = false
	visible = false
	# Out of the way, so that nothing can be aimed at where they were.
	global_position.y = -500.0


## Show what this player has just said aloud, over the name, for a while.
func say(text: String) -> void:
	if words == null:
		return
	if label == null:
		words.text = text if text.length() <= Balance.SPOKEN_LETTERS else text.left(Balance.SPOKEN_LETTERS - 1) + "…"
		words.position.y = 2.3
		words.visible = true
		words_left = Balance.SPOKEN_SECONDS
		return
	words.text = text if text.length() <= Balance.SPOKEN_LETTERS else text.left(Balance.SPOKEN_LETTERS - 1) + "…"
	# Clear of the name, which is two lines for somebody in a civilization.
	words.position.y = label.position.y + 0.3 + 0.16 * (label.text.count("
") + 1)
	words.visible = true
	words_left = Balance.SPOKEN_SECONDS


func _process(delta: float) -> void:
	if words_left > 0.0:
		words_left -= delta
		words.modulate.a = clampf(words_left, 0.0, 1.0)
		if words_left <= 0.0:
			words.visible = false
	if not has_target:
		return
	var before: Vector3 = global_position
	global_position = global_position.lerp(target_pos, minf(12.0 * delta, 1.0))
	rotation.y = lerp_angle(rotation.y, target_yaw, 12.0 * delta)
	# Nobody stands on deep water without a raft under them: a swimmer is
	# up to the neck.
	if terrain != null and terrain.has_method("height_at"):
		afloat = target_pos.y > terrain.water_level - 0.3 and RaftScript.floats(terrain, target_pos, afloat)
		if afloat and raft == null:
			raft = RaftScript.new()
			add_child(raft)
		if raft != null:
			raft.ride(afloat, global_position, rotation.y, terrain.water_level, delta)

	var step := Vector2(global_position.x - before.x, global_position.z - before.z)
	speed = lerpf(speed, step.length() / maxf(delta, 0.0001), minf(8.0 * delta, 1.0))
	_stride(delta)


func _stride(delta: float) -> void:
	var stride: float = 0.0
	if speed > 0.4:
		var before_phase: float = phase
		phase += delta * (5.0 + speed)
		# A footfall each time a leg swings through.
		if not own and not quiet and floori(phase / PI) != floori(before_phase / PI):
			Sounds.play_at(self, global_position, "step", -12.0 if speed > 2.5 else -24.0, 1.0, 25.0, 0.12)
		stride = 0.6
	for i in legs.size():
		legs[i].rotation.x = lerp_angle(legs[i].rotation.x, sin(phase + i * PI) * stride, 12.0 * delta)
		# Each arm swings against the leg on its own side.
		var arm: float = -sin(phase + i * PI) * stride * 0.7
		if i == 1 and tool != null:
			# The hand that holds something is carried a little forward.
			arm = carry + arm * 0.3
		if i == 1 and swing_time > 0.0:
			arm = 1.9 if swing_time > 0.17 else 0.2
		elif i == 1 and wind_time > 0.0:
			# Up and back, over the shoulder.
			arm = 2.9
		if i == 0 and guard_time > 0.0:
			# The other arm is held up across the body.
			arm = 1.4
		arms[i].rotation.x = lerp_angle(arms[i].rotation.x, arm, (26.0 if swing_time > 0.0 or wind_time > 0.0 else 12.0) * delta)
		if i < knees.size():
			# The knee folds as the leg swings through, and the foot comes
			# down on a straighter leg; the elbow is never quite straight,
			# and bends more as the arm swings forward or holds something.
			var swing_through: float = maxf(cos(phase + i * PI), 0.0) if stride > 0.0 else 0.0
			knees[i].rotation.x = lerp_angle(knees[i].rotation.x, -(0.08 + swing_through * stride * 1.4), 12.0 * delta)
			var bend: float = 0.12 + maxf(arm, 0.0) * 0.35
			if i == 1 and tool != null:
				bend = 0.3
			if i == 1 and (swing_time > 0.0 or wind_time > 0.0):
				bend = 0.15 if swing_time > 0.17 else 0.5
			elbows[i].rotation.x = lerp_angle(elbows[i].rotation.x, bend, (26.0 if swing_time > 0.0 or wind_time > 0.0 else 12.0) * delta)
	swing_time = maxf(swing_time - delta, 0.0)
	wind_time = maxf(wind_time - delta, 0.0)
	guard_time = maxf(guard_time - delta, 0.0)
