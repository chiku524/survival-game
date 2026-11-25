extends CharacterBody3D
## An animal. Deer graze and run away; boars and wolves hunt players.
## Any of them can be tamed by feeding, after which it follows its owner and
## (for boars and wolves) fights wild predators that come close.
## The server runs the behaviour; other players' games only display it.

const Mat := preload("res://src/materials.gd")
const Sounds := preload("res://src/sounds.gd")

enum Kind { DEER, BOAR, WOLF }
enum Gait { IDLE, WALK, RUN, DEAD }

const NAME := ["Deer", "Boar", "Wolf"]
## Animals of the outer regions are bigger, tougher, and bite harder.
const TIER_PREFIX := ["", "", "Hardy", "Fierce", "Dire", "Elder"]
const MAX_HEALTH := [30.0, 50.0, 60.0]
const WALK_SPEED := [1.6, 1.3, 2.0]
const RUN_SPEED := [6.5, 5.4, 7.2]
## How close a player must be for a deer to bolt, or a predator to attack.
const SIGHT := [7.0, 9.0, 15.0]
const BITE := [0.0, 9.0, 13.0]
const DROPS := [{"Raw Meat": 2, "Hide": 1}, {"Raw Meat": 3, "Hide": 1}, {"Raw Meat": 1, "Hide": 2}]
const BODY_HEIGHT := [1.2, 0.9, 0.9]
## What each animal will eat from a player's hand, and how many times it must
## be fed before it is tame.
const FOOD := [["Berries"], ["Berries"], ["Raw Meat", "Raw Fish", "Cooked Meat"]]
const FEEDS_TO_TAME := [3, 4, 3]
## Seconds an animal spends eating; it neither bites nor bolts meanwhile.
const CHEW_SECONDS := 3.0
## Deer only bolt from players moving faster than this, so sneaking works.
const QUIET_SPEED := 2.5
const ATTACK_RANGE := 1.7
const ATTACK_INTERVAL := 1.3
const RESPAWN_SECONDS := 150.0
## Predators leave players alone this close to a campfire.
const FIRE_FEAR := 6.5

var world
var terrain
var kind: int = Kind.DEER
## The region this animal belongs to, 1 to 5. Set before it enters the world.
var tier := 1
## Position in the world's creature list; identical on every connected game.
var index := -1
## True on a client: position comes from the server.
var puppet := false
var target_pos := Vector3.ZERO
var target_yaw := 0.0

var health := 30.0
var gait: int = Gait.IDLE
var rng := RandomNumberGenerator.new()
var dir := Vector3.FORWARD
var timer := 0.0
var bite_timer := 0.0
var respawn_timer := 0.0
## Seconds left of being on edge after getting hurt.
var alert := 0.0
## Network id of the player who tamed this animal, or 0 if it is wild.
## -1 means the owner is not in the game right now.
var owner_id := 0
## Server: the owner's lasting key, so the animal is still theirs next time.
var owner_key := ""
## A tame animal told to wait where it is.
var staying := false
var feeds := 0
var chew_timer := 0.0
var label: Label3D
var collapse: Tween
var model: Node3D
var shape: CollisionShape3D
var legs: Array[Node3D] = []
var phase := 0.0
var last_gait: int = Gait.IDLE
## Seconds until this animal next makes a noise of its own accord.
var voice_timer := 0.0
var growl_wait := 0.0


func _ready() -> void:
	rng.randomize()
	voice_timer = rng.randf_range(5.0, 70.0)
	health = max_health()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = BODY_HEIGHT[kind]
	shape = CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)
	model = Node3D.new()
	add_child(model)
	match kind:
		Kind.DEER:
			_build_deer()
		Kind.BOAR:
			_build_boar()
		Kind.WOLF:
			_build_wolf()
	model.scale = _size()
	target_pos = global_position

	label = Label3D.new()
	label.position.y = BODY_HEIGHT[kind] + 0.9
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.004
	label.font_size = 44
	label.outline_size = 12
	label.modulate = Color(0.75, 1.0, 0.75)
	label.visible = false
	add_child(label)


func creature_name() -> String:
	return NAME[kind] if tier == 1 else "%s %s" % [TIER_PREFIX[tier], NAME[kind].to_lower()]


func max_health() -> float:
	return MAX_HEALTH[kind] * (1.0 + 0.7 * (tier - 1))


func bite() -> float:
	return BITE[kind] * (1.0 + 0.5 * (tier - 1))


## What a kill yields: more from the bigger animals.
func drops() -> Dictionary:
	var out: Dictionary = DROPS[kind].duplicate()
	for item in out:
		out[item] += tier - 1
	return out


func _size() -> Vector3:
	return Vector3.ONE * (1.0 + 0.08 * (tier - 1))


func is_alive() -> bool:
	return gait != Gait.DEAD


func is_tame() -> bool:
	return owner_id != 0


func eats(item: String) -> bool:
	return item in FOOD[kind]


## Applied on every game when the server says who owns this animal.
func set_owner_state(new_owner: int, new_staying: bool, owner_name: String) -> void:
	owner_id = new_owner
	staying = new_staying
	label.visible = new_owner != 0
	label.text = "%s's %s%s" % [owner_name, NAME[kind].to_lower(), "  (staying)" if new_staying else ""]
	if new_owner == 0:
		feeds = 0
		owner_key = ""


## Server: put this animal back as it was when the world was saved.
func restore(pos: Vector3, new_health: float, dead: bool, respawn: float, key: String, stay: bool, fed: int, owner_name: String) -> void:
	global_position = pos
	target_pos = pos
	health = new_health
	respawn_timer = respawn
	feeds = fed
	if dead:
		gait = Gait.DEAD
		visible = false
		shape.disabled = true
	if key != "":
		set_owner_state(-1, stay, owner_name)
		owner_key = key


## Server: a player has offered food. Returns "" if eaten, or why not.
func feed() -> String:
	if chew_timer > 0.0:
		return "It is still eating"
	feeds += 1
	chew_timer = CHEW_SECONDS
	# A moment's grace after the meal before it thinks of biting again.
	bite_timer = CHEW_SECONDS + 1.0
	alert = 0.0
	_pop()
	return ""


## Server: apply a hit. Returns true if this killed the animal.
func take_damage(amount: float) -> bool:
	if gait == Gait.DEAD:
		return false
	health -= amount
	alert = 8.0
	_pop()
	_cry()
	if health <= 0.0:
		health = 0.0
		gait = Gait.DEAD
		respawn_timer = RESPAWN_SECONDS
		velocity = Vector3.ZERO
		_show(false)
		return true
	return false


## Client: take the latest state from the server.
func set_target(pos: Vector3, yaw: float, new_gait: int, new_health: float) -> void:
	if new_health < health - 0.01 and gait != Gait.DEAD:
		_cry()
		if new_gait != Gait.DEAD:
			_pop()
	health = new_health
	if (new_gait == Gait.DEAD) != (gait == Gait.DEAD):
		_show(new_gait != Gait.DEAD)
		global_position = pos
	target_pos = pos
	target_yaw = yaw
	gait = new_gait


func _physics_process(delta: float) -> void:
	if puppet:
		global_position = global_position.lerp(target_pos, minf(10.0 * delta, 1.0))
		rotation.y = lerp_angle(rotation.y, target_yaw, 10.0 * delta)
	else:
		_simulate(delta)
	_animate(delta)


func _simulate(delta: float) -> void:
	if gait == Gait.DEAD:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			global_position = world.creature_point(kind, true, tier)
			health = max_health()
			gait = Gait.IDLE
			timer = 0.0
			alert = 0.0
			_show(true)
		return
	bite_timer -= delta
	alert = maxf(alert - delta, 0.0)
	chew_timer = maxf(chew_timer - delta, 0.0)

	var near: Dictionary = world.nearest_player(global_position)
	var to_player: Vector3 = near["pos"] - global_position
	to_player.y = 0.0
	var dist: float = to_player.length() if near["id"] != 0 else INF

	var sight: float = SIGHT[kind]
	var fleeing := false
	var hunting := false
	var tame: bool = owner_id != 0
	if tame or chew_timer > 0.0:
		pass
	elif kind == Kind.DEER:
		var startled: bool = dist < sight and near["speed"] > QUIET_SPEED
		fleeing = dist > 0.01 and (startled or (alert > 0.0 and dist < 30.0))
	else:
		if kind == Kind.WOLF and world.is_night():
			sight *= 1.6
		if alert > 0.0:
			sight *= 2.0
		hunting = dist > 0.01 and dist < sight and not world.near_fire(near["pos"], FIRE_FEAR) and world.town_at(near["pos"]) == ""

	if tame:
		_tame_brain(delta)
	elif chew_timer > 0.0:
		gait = Gait.IDLE
	elif fleeing:
		dir = -to_player.normalized()
		gait = Gait.RUN
		timer = 1.5
	elif hunting:
		# One wolf starting a hunt brings the rest of the pack.
		if gait != Gait.RUN and kind == Kind.WOLF and alert <= 0.0:
			world.rouse_pack(self)
		dir = to_player.normalized()
		timer = 0.5
		if dist < ATTACK_RANGE:
			gait = Gait.IDLE
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
			if bite_timer <= 0.0:
				bite_timer = ATTACK_INTERVAL
				_lunge()
				world.damage_player(near["id"], bite(), creature_name(), global_position)
		else:
			gait = Gait.RUN
	else:
		timer -= delta
		if timer <= 0.0:
			gait = Gait.WALK if rng.randf() < 0.65 else Gait.IDLE
			var a: float = rng.randf() * TAU
			dir = Vector3(cos(a), 0.0, sin(a))
			timer = rng.randf_range(2.0, 5.0)

	if gait != Gait.IDLE:
		var speed: float = RUN_SPEED[kind] if gait == Gait.RUN else WALK_SPEED[kind]
		# Steer away from water, the edge of the island, and campfires.
		var ahead: Vector3 = global_position + dir * 2.5
		var blocked: bool = terrain.height_at(ahead.x, ahead.z) < 0.4
		if kind != Kind.DEER and world.near_fire(ahead, FIRE_FEAR - 1.5):
			blocked = true
		if owner_id == 0 and world.town_at(ahead, 4.0) != "":
			blocked = true
		if blocked and (hunting or tame):
			gait = Gait.IDLE
			speed = 0.0
		elif blocked:
			dir = dir.rotated(Vector3.UP, PI * 0.5) if fleeing else -dir
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 8.0 * delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	if not is_on_floor():
		velocity.y -= 18.0 * delta
	move_and_slide()


## Server: what a tame animal does. Guard first, then follow or wait.
func _tame_brain(delta: float) -> void:
	if kind != Kind.DEER:
		var foe = world.nearest_threat(global_position, 9.0)
		if foe != null:
			var to_foe: Vector3 = foe.global_position - global_position
			to_foe.y = 0.0
			dir = to_foe.normalized()
			if to_foe.length() < ATTACK_RANGE:
				gait = Gait.IDLE
				rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
				if bite_timer <= 0.0:
					bite_timer = ATTACK_INTERVAL
					_lunge()
					if foe.take_damage(bite() * 1.5):
						world.pet_kill(owner_id, foe)
			else:
				gait = Gait.RUN
			return

	var home = world.player_position(owner_id)
	if staying or home == null:
		gait = Gait.IDLE
		return
	var to_owner: Vector3 = home - global_position
	to_owner.y = 0.0
	var d: float = to_owner.length()
	if d > 45.0:
		# Hopelessly left behind: catch up in one go.
		global_position = home + Vector3(2.0, 0.6, 2.0)
		gait = Gait.IDLE
	elif d > 4.5:
		dir = to_owner.normalized()
		gait = Gait.RUN if d > 9.0 else Gait.WALK
	else:
		gait = Gait.IDLE


## The thud of a hit and the animal's cry.
func _cry() -> void:
	var at: Vector3 = global_position + Vector3(0.0, 0.7, 0.0)
	Sounds.play_at(self, at, "hit", -4.0)
	Sounds.play_at(self, at, ["bleat", "squeal", "yelp"][kind], -6.0)


## Growls when a predator starts a charge, and the odd grunt or howl.
func _voice(delta: float) -> void:
	growl_wait = maxf(growl_wait - delta, 0.0)
	var wild_hunter: bool = kind != Kind.DEER and owner_id == 0
	if gait != last_gait:
		if gait == Gait.RUN and wild_hunter and growl_wait <= 0.0:
			growl_wait = 4.0
			Sounds.play_at(self, global_position, "growl" if kind == Kind.WOLF else "grunt", -2.0, 1.0, 55.0)
		last_gait = gait
	if gait == Gait.DEAD or not wild_hunter:
		return
	voice_timer -= delta
	if voice_timer <= 0.0:
		if kind == Kind.BOAR:
			voice_timer = rng.randf_range(9.0, 26.0)
			Sounds.play_at(self, global_position, "grunt", -10.0, 1.0, 30.0)
		else:
			voice_timer = rng.randf_range(50.0, 150.0)
			if world.is_night():
				Sounds.play_at(self, global_position, "howl", -8.0, 1.0, 170.0, 0.12)


func _animate(delta: float) -> void:
	_voice(delta)
	var stride: float = 0.0
	if gait == Gait.WALK:
		phase += delta * 6.5
		stride = 0.45
	elif gait == Gait.RUN:
		phase += delta * 16.0
		stride = 0.75
	for i in legs.size():
		# Diagonal pairs move together.
		var offset: float = 0.0 if i == 0 or i == 3 else PI
		legs[i].rotation.x = lerp_angle(legs[i].rotation.x, sin(phase + offset) * stride, 12.0 * delta)


func _show(alive: bool) -> void:
	shape.set_deferred("disabled", not alive)
	if collapse != null:
		collapse.kill()
	if alive:
		model.rotation.z = 0.0
		visible = true
	else:
		# Fall over, lie there a moment, then vanish.
		collapse = create_tween()
		collapse.tween_property(model, "rotation:z", PI * 0.5, 0.35)
		collapse.tween_interval(3.0)
		collapse.tween_callback(hide)


## A quick swell when hit.
func _pop() -> void:
	model.scale = _size() * 1.18
	create_tween().tween_property(model, "scale", _size(), 0.25)


func _lunge() -> void:
	var t := create_tween()
	t.tween_property(model, "position:z", -0.45, 0.08)
	t.tween_property(model, "position:z", 0.0, 0.22)


func _add_legs(material: Material, hoof: Material, hip_y: float, length: float, thickness: float, half_width: float, front_z: float, back_z: float) -> void:
	for offset in [Vector3(half_width, hip_y, front_z), Vector3(-half_width, hip_y, front_z), Vector3(half_width, hip_y, back_z), Vector3(-half_width, hip_y, back_z)]:
		var hip := Node3D.new()
		hip.position = offset
		model.add_child(hip)
		Mat.add_mesh(hip, Mat.limb(), material, Vector3(0.0, -length * 0.5, 0.0), Vector3(thickness, length, thickness))
		Mat.add_mesh(hip, Mat.sphere(), hoof, Vector3(0.0, -length - 0.02, -0.01), Vector3(thickness * 0.7, 0.09, thickness * 0.85))
		legs.append(hip)


func _build_deer() -> void:
	var coat: StandardMaterial3D = Mat.make(Color(0.6, 0.41, 0.25), 0.9)
	var pale: StandardMaterial3D = Mat.make(Color(0.84, 0.74, 0.6), 0.9)
	var dark: StandardMaterial3D = Mat.make(Color(0.12, 0.09, 0.08), 0.5)
	var white: StandardMaterial3D = Mat.make(Color(0.95, 0.93, 0.88), 0.9)
	var ball: Mesh = Mat.sphere()

	Mat.add_mesh(model, ball, coat, Vector3(0.0, 0.92, 0.05), Vector3(0.58, 0.6, 1.3))
	Mat.add_mesh(model, ball, pale, Vector3(0.0, 0.8, 0.05), Vector3(0.48, 0.42, 1.05))
	Mat.add_mesh(model, ball, coat, Vector3(0.0, 0.98, -0.42), Vector3(0.5, 0.58, 0.6))
	Mat.add_mesh(model, Mat.limb(), coat, Vector3(0.0, 1.27, -0.62), Vector3(0.2, 0.6, 0.2), Vector3(-0.55, 0.0, 0.0))
	Mat.add_mesh(model, ball, coat, Vector3(0.0, 1.55, -0.82), Vector3(0.26, 0.28, 0.4))
	Mat.add_mesh(model, ball, pale, Vector3(0.0, 1.5, -1.02), Vector3(0.17, 0.17, 0.24))
	Mat.add_mesh(model, ball, dark, Vector3(0.0, 1.51, -1.13), Vector3(0.08, 0.07, 0.06))
	Mat.add_mesh(model, ball, white, Vector3(0.0, 1.02, 0.68), Vector3(0.14, 0.18, 0.12))
	for side in [-1.0, 1.0]:
		Mat.add_mesh(model, ball, coat, Vector3(0.13 * side, 1.72, -0.7), Vector3(0.07, 0.2, 0.11), Vector3(0.0, 0.0, -0.35 * side))
		Mat.add_mesh(model, ball, dark, Vector3(0.115 * side, 1.59, -0.93), Vector3(0.05, 0.05, 0.05))
	_add_legs(coat, dark, 0.78, 0.72, 0.15, 0.17, -0.42, 0.45)


func _build_boar() -> void:
	var coat: StandardMaterial3D = Mat.make(Color(0.3, 0.21, 0.16), 0.95)
	var mane: StandardMaterial3D = Mat.make(Color(0.16, 0.11, 0.09), 1.0)
	var snout: StandardMaterial3D = Mat.make(Color(0.62, 0.45, 0.4), 0.8)
	var dark: StandardMaterial3D = Mat.make(Color(0.08, 0.06, 0.05), 0.5)
	var ivory: StandardMaterial3D = Mat.make(Color(0.95, 0.92, 0.82), 0.5)
	var ball: Mesh = Mat.sphere()

	Mat.add_mesh(model, ball, coat, Vector3(0.0, 0.64, 0.08), Vector3(0.66, 0.66, 1.2))
	Mat.add_mesh(model, ball, coat, Vector3(0.0, 0.7, -0.3), Vector3(0.62, 0.68, 0.7))
	Mat.add_mesh(model, ball, mane, Vector3(0.0, 0.96, -0.1), Vector3(0.16, 0.2, 0.95))
	Mat.add_mesh(model, ball, coat, Vector3(0.0, 0.62, -0.68), Vector3(0.44, 0.46, 0.5))
	Mat.add_mesh(model, ball, snout, Vector3(0.0, 0.54, -0.93), Vector3(0.2, 0.18, 0.2))
	Mat.add_mesh(model, ball, dark, Vector3(0.0, 0.54, -1.02), Vector3(0.13, 0.1, 0.05))
	Mat.add_mesh(model, Mat.limb(), mane, Vector3(0.0, 0.72, 0.68), Vector3(0.05, 0.22, 0.05), Vector3(2.2, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		Mat.add_mesh(model, ball, ivory, Vector3(0.12 * side, 0.52, -0.9), Vector3(0.045, 0.14, 0.045), Vector3(0.3, 0.0, -0.35 * side))
		Mat.add_mesh(model, ball, mane, Vector3(0.17 * side, 0.86, -0.6), Vector3(0.1, 0.16, 0.06), Vector3(0.0, 0.0, -0.5 * side))
		Mat.add_mesh(model, ball, dark, Vector3(0.15 * side, 0.7, -0.86), Vector3(0.05, 0.05, 0.05))
	_add_legs(coat, dark, 0.44, 0.4, 0.15, 0.2, -0.32, 0.42)


func _build_wolf() -> void:
	var coat: StandardMaterial3D = Mat.make(Color(0.4, 0.41, 0.44), 0.95)
	var pale: StandardMaterial3D = Mat.make(Color(0.74, 0.73, 0.7), 0.95)
	var dark: StandardMaterial3D = Mat.make(Color(0.08, 0.08, 0.09), 0.5)
	var eye: StandardMaterial3D = Mat.glowing(Color(1.0, 0.8, 0.25), 1.5)
	var ball: Mesh = Mat.sphere()

	Mat.add_mesh(model, ball, coat, Vector3(0.0, 0.68, 0.1), Vector3(0.42, 0.46, 1.2))
	Mat.add_mesh(model, ball, pale, Vector3(0.0, 0.6, 0.1), Vector3(0.34, 0.34, 1.0))
	Mat.add_mesh(model, ball, coat, Vector3(0.0, 0.74, -0.34), Vector3(0.46, 0.54, 0.6))
	Mat.add_mesh(model, Mat.limb(), coat, Vector3(0.0, 0.85, -0.55), Vector3(0.24, 0.36, 0.24), Vector3(-1.0, 0.0, 0.0))
	Mat.add_mesh(model, ball, coat, Vector3(0.0, 0.95, -0.74), Vector3(0.32, 0.3, 0.36))
	Mat.add_mesh(model, ball, pale, Vector3(0.0, 0.89, -0.96), Vector3(0.16, 0.14, 0.3))
	Mat.add_mesh(model, ball, dark, Vector3(0.0, 0.91, -1.1), Vector3(0.07, 0.06, 0.06))
	# Tail, hanging back and down.
	Mat.add_mesh(model, Mat.limb(), coat, Vector3(0.0, 0.6, 0.86), Vector3(0.14, 0.55, 0.14), Vector3(2.2, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		Mat.add_mesh(model, Mat.cone(), coat, Vector3(0.1 * side, 1.14, -0.7), Vector3(0.06, 0.13, 0.04))
		Mat.add_mesh(model, ball, eye, Vector3(0.09 * side, 1.0, -0.88), Vector3(0.045, 0.04, 0.04))
	_add_legs(coat, dark, 0.56, 0.52, 0.12, 0.14, -0.36, 0.5)
