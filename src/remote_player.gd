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
		# One's own body has no name over it, but what one says shows.
		_make_words()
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
	# Each player gets their own shirt, hair, and skin.
	var hue: float = fmod(float(id % 997) * 0.137, 1.0)
	var shirt: Color = Color.from_hsv(hue, 0.45, 0.6)
	var trousers := Color(0.22, 0.21, 0.2).lerp(Color(0.36, 0.29, 0.2), fmod(id * 0.31, 1.0))
	var skin: Color = Color(0.9, 0.72, 0.58).lerp(Color(0.42, 0.27, 0.18), fmod(id * 0.23, 1.0))
	var hair: Color = Color(0.1, 0.08, 0.06).lerp(Color(0.62, 0.45, 0.22), fmod(id * 0.41, 1.0))
	var boot := Color(0.13, 0.1, 0.08)
	var cloth: Material = Mat.painted()

	Mat.add_mesh(self, Mat.loft("person_%d_torso" % id, [
		[Vector3(0.0, 0.86, 0.0), 0.17, 0.115, trousers],
		[Vector3(0.0, 1.0, 0.0), 0.16, 0.105, shirt],
		[Vector3(0.0, 1.28, 0.0), 0.19, 0.12, shirt],
		[Vector3(0.0, 1.43, 0.0), 0.205, 0.11, shirt],
		[Vector3(0.0, 1.5, 0.0), 0.085, 0.075, shirt],
		[Vector3(0.0, 1.56, 0.0), 0.055, 0.055, skin],
	]), cloth, Vector3.ZERO)
	# The back of the head is hair and the front is face.
	Mat.add_mesh(self, Mat.loft("person_%d_head" % id, [
		[Vector3(0.0, 1.53, 0.0), 0.05, 0.055, skin, skin],
		[Vector3(0.0, 1.61, -0.01), 0.095, 0.105, hair, skin],
		[Vector3(0.0, 1.71, -0.01), 0.11, 0.12, hair, skin],
		[Vector3(0.0, 1.8, 0.0), 0.1, 0.115, hair, hair],
		[Vector3(0.0, 1.86, 0.0), 0.05, 0.06, hair, hair],
	]), cloth, Vector3.ZERO)
	var dark: StandardMaterial3D = Mat.make(Color(0.08, 0.06, 0.05), 0.2)
	for side in [-1.0, 1.0]:
		Mat.add_mesh(self, Mat.sphere(), dark, Vector3(0.04 * side, 1.71, -0.108), Vector3.ONE * 0.026)
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.225 * side, 1.37, 0.0)
		add_child(shoulder)
		Mat.add_mesh(shoulder, Mat.loft("person_%d_arm" % id, [
			[Vector3(0.0, 0.0, 0.0), 0.055, 0.06, shirt],
			[Vector3(0.0, -0.27, 0.0), 0.047, 0.047, shirt],
			[Vector3(0.0, -0.3, 0.0), 0.04, 0.04, skin],
			[Vector3(0.0, -0.54, -0.03), 0.034, 0.034, skin],
			[Vector3(0.0, -0.63, -0.04), 0.04, 0.03, skin],
		], 9), cloth, Vector3.ZERO)
		arms.append(shoulder)
		var hip := Node3D.new()
		hip.position = Vector3(0.09 * side, 0.9, 0.0)
		add_child(hip)
		Mat.add_mesh(hip, Mat.loft("person_%d_leg" % id, [
			[Vector3(0.0, 0.03, 0.0), 0.085, 0.09, trousers],
			[Vector3(0.0, -0.42, 0.0), 0.062, 0.065, trousers],
			[Vector3(0.0, -0.74, 0.01), 0.05, 0.052, trousers],
			[Vector3(0.0, -0.8, 0.0), 0.055, 0.07, boot],
			[Vector3(0.0, -0.87, -0.05), 0.055, 0.1, boot],
		], 9), cloth, Vector3.ZERO)
		legs.append(hip)
	hand = Node3D.new()
	hand.position = Vector3(0.0, -0.6, -0.04)
	arms[1].add_child(hand)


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
	swing_time = maxf(swing_time - delta, 0.0)
	wind_time = maxf(wind_time - delta, 0.0)
	guard_time = maxf(guard_time - delta, 0.0)
