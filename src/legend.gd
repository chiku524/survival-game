extends "res://src/creature.gd"

enum { BLOOM, STORM, FIRE, TIDE, DRAGON, STONE, FOX }
const NAMES := ["Sylvaris", "Vaelthra", "Cindermaw", "Thalorion", "Aetherwing", "Gravemoss", "Nymbra"]
const FORMS := [Kind.ELK, Kind.DRAKE, Kind.BOAR, Kind.DRAKE, Kind.DRAKE, Kind.BEAR, Kind.WOLF]
const COLORS := ["ff99c5", "76dfff", "ff572b", "32f6d9", "d9aeff", "aaff64", "82ffec"]
const ARTS := ["Briar bloom", "Forked lightning", "Lava wake", "Riptide", "Moonfall volley", "Rockslide"]
const LIFE := [1600, 1950, 2150, 2300, 2850, 2500, 130]
const SCALE := [1.75, 2.3, 2.15, 3.3, 2.6, 2.4, 0.77]
var treasure := Vector3.ZERO
var plates: Node3D
var segments := []
var trail_wait := 0.0
var orbit := 0.0
var descent := 0.0
var banner: Label3D


func _ready() -> void:
	super()
	var capsule := shape.shape as CapsuleShape3D
	capsule.height = BODY_HEIGHT[kind] * SCALE[legend]
	capsule.radius = BODY_RADIUS[kind] * SCALE[legend]
	shape.position.y = capsule.height * 0.5
	if legend == STORM and not puppet and world.weather != world.W_STORM:
		gait = Gait.GONE
		respawn_timer = 0.0
		_show_state()


func creature_name() -> String:
	return NAMES[legend]


func max_health() -> float:
	return LIFE[legend]


func _size() -> Vector3:
	return Vector3.ONE * SCALE[legend]


func diet() -> Array:
	return ["Glowcap"] if legend == FOX else []


func drops() -> Dictionary:
	return {"Glowcap": 1} if legend == FOX else {"Coins": 60 + 10 * legend}


func den_time() -> bool:
	return false


# Both the visible armor and mitigation are derived from the replicated HP.
# The two shell breaks therefore survive a reload without a separate counter.
func stage() -> int:
	return 1 if health > max_health() * 0.66 else (2 if health > max_health() * 0.33 else 3)


func armored_hit(amount: float, force: float, key: String) -> float:
	if force < 60.0 and fracture <= 0:
		amount *= [1.0, 0.55, 0.78, 1.0][stage()]
	harm[key] = float(harm.get(key, 0.0)) + minf(amount, health)
	return amount


func take_damage(amount: float) -> bool:
	var before := stage()
	var killed := super(amount)
	if guardian():
		if killed:
			respawn_timer = Balance.GREAT_RESPAWN
		elif stage() != before:
			timer = 0.6
			stagger_left = 0.5
			for id in world.peer_key:
				if world._peer_within(id, global_position, 45):
					world._notice(id, "%s • armor shattered • phase %d" % [creature_name(), stage()])
	return killed


func _simulate(delta: float) -> void:
	if legend == STORM:
		if world.weather != world.W_STORM and (is_alive() or gait == Gait.GONE):
			respawn_timer = maxf(0.0, respawn_timer - delta)
			if gait != Gait.GONE:
				gait = Gait.GONE
				_show_state()
			return
		if gait == Gait.GONE and respawn_timer <= delta:
			descent = 8.0
	if legend == FOX and is_tame():
		super(delta)
		return
	super(delta)
	if not is_alive():
		return
	if legend == STORM:
		descent = move_toward(descent, 0.0, delta * 3.0)
		global_position.y += descent + 0.38
	elif legend == TIDE:
		global_position.y = maxf(global_position.y, terrain.water_level - 1.3)
	elif legend == DRAGON:
		global_position.y += 0.5 + 0.32 * sin(orbit * 2.0)


func _think(delta: float) -> void:
	if legend == FOX and is_tame():
		super(delta)
		return
	orbit += delta
	timer -= delta
	var near: Dictionary = world.nearest_player(global_position)
	var close: bool = near.id != 0 and global_position.distance_to(near.pos) < 28 and world.town_at(near.pos) == ""
	# Sylvaris guards the grove rather than chasing distant travellers.
	if legend == BLOOM and close and health >= max_health():
		close = global_position.distance_to(near.pos) < 10.0
	if legend == FOX:
		chew_timer = maxf(0.0, chew_timer - delta)
		var following: bool = close and global_position.distance_to(near.pos) < 11
		move_toward_point(treasure if following else lair, 0.0 if chew_timer > 0 or (close and not following) else 2.4, delta)
		if following and global_position.distance_to(treasure) < 4 and tell(near.id, "treasure", 20):
			world._notice(near.id, "Nymbra noses the hidden strongbox. Search it with E.")
		return
	trail_wait -= delta
	if not close or global_position.distance_to(lair) > 42 or descent > 0:
		var radius := 11.0 if legend == STONE else 3.5
		move_toward_point(lair + Vector3.RIGHT.rotated(Vector3.UP, orbit * 0.25) * radius, 1.6, delta)
		return
	var target: Vector3 = near.pos
	var distance := global_position.distance_to(target)
	if timer <= 0.0:
		cast(target)
		timer = 4.7 - 0.74 * stage()
	if legend == FIRE and trail_wait <= 0.0 and distance > 3:
		world.myths.cast(world, self, global_position, 2.0, 1.35, 15.0)
		trail_wait = 0.8
	var speed := 1.6 + stage() * 0.72
	if legend in [STORM, DRAGON, TIDE]:
		target += Vector3.RIGHT.rotated(Vector3.UP, orbit * 0.65) * 3.5
	move_toward_point(target, speed, delta)


func move_toward_point(goal: Vector3, speed: float, delta: float) -> void:
	var diff := goal - global_position
	diff.y = 0
	dir = diff.normalized()
	var ahead := global_position + dir * 1.6
	var height: float = terrain.height_at(ahead.x, ahead.z)
	if diff.length() < 1.8 or (legend == TIDE and height > 0.15) or (legend not in [TIDE, STORM, DRAGON] and height < 0.25):
		speed = 0
	velocity = dir * speed
	gait = Gait.IDLE if speed == 0 else (Gait.WALK if speed < 2 else Gait.RUN)
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(delta * 5, 1.0))


func cast(target: Vector3) -> void:
	var rank := stage()
	var axis := target - global_position
	axis.y = 0
	axis = axis.normalized() if axis.length_squared() > 0.01 else Vector3.FORWARD
	var side := axis.cross(Vector3.UP)
	var power := 14.0 + 4.0 * rank
	for i in rank:
		var at := target
		var radius := 2.6
		var delay := 1.25 + 0.36 * i
		match legend:
			BLOOM: at += side * (0 if i == 0 else 4 if i == 1 else -4)
			STORM:
				at += axis * i * 3.0
				delay -= 0.35
			FIRE:
				at = target.lerp(global_position, i * 0.33)
				radius = 3.2
			TIDE:
				at += side * (i - rank / 2) * 4.0
				radius = 3.8
			DRAGON:
				if i > 0:
					at += axis.rotated(Vector3.UP, i * TAU / 3) * 4.0
			STONE:
				at -= axis * 3.5 * i
				radius = 4.1
				delay += 0.4
		world.myths.cast(world, self, at, radius, delay, power)


func _build_kind() -> void:
	glow_color = Color(COLORS[legend])
	glow_power = 1.8
	glow_bands = -9.0 if legend in [BLOOM, FOX] else 19.0
	coat_dye = Color(["73ae75bc", "00000000", "77352cbc", "00000000", "00000000", "7b8869c8", "9277ffdb"][legend])
	super()


func _dress() -> void:
	if dressed:
		return
	super()
	var glow := Mat.glowing(Color(COLORS[legend]), 2.0)
	var stone := Mat.make(Color("37424c"))
	var leaf := Mat.make(Color("46894b"))
	if guardian():
		banner = Label3D.new()
		banner.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		banner.pixel_size = 0.006
		banner.position.y = shape.position.y * 2 + 1.2
		banner.visibility_range_end = 38
		add_child(banner)
		plates = Node3D.new()
		model.add_child(plates)
		for layer in 2:
			var shell := Node3D.new()
			plates.add_child(shell)
			for s in [-1, 1]:
				for j in 3:
					var pos := Vector3(s * BODY_RADIUS[kind] * 0.64, BODY_HEIGHT[kind] * (0.6 + layer * 0.15), -0.34 + j * 0.33)
					Mat.add_mesh(shell, Mat.rock(j), stone, pos, Vector3(0.3, 0.25, 0.4))
					_shard(shell, pos, 0.21, Vector3(0.4, 0, -s * 0.9), glow)
	match legend:
		BLOOM:
			for i in 14:
				var angle := i * TAU / 14
				var bud := Vector3(cos(angle) * 0.46, 0.7 + sin(angle) * 0.24, 0)
				for petal in 4:
					Mat.add_mesh(head, Mat.sphere(), glow, bud + Vector3.UP.rotated(Vector3.BACK, petal * PI / 2) * 0.044, Vector3.ONE * 0.074)
		FIRE:
			for i in 7:
				_shard(model, Vector3(0, 1, i * 0.18 - 0.6), 0.35, Vector3(0.5, 0, 0), glow)
		STORM, TIDE, DRAGON:
			tail.visible = false
			for mesh in model.find_children("*", "MeshInstance3D", true, false):
				if mesh.material_override == Mat.shader("res://shaders/scales.gdshader"):
					mesh.set_instance_shader_parameter("ember", Color(COLORS[legend]))
			if legend != DRAGON:
				for leg in legs:
					leg.visible = false
			for wing in sails:
				wing.visible = legend == DRAGON
				wing.scale *= 1.9
			for i in (12 if legend == STORM else 6):
				var size := 0.42 - i * 0.024
				var link := Mat.add_mesh(model, Mat.sphere(), glow if i % 3 == 1 else stone, Vector3(0, 0.5, 0.64 + i * 0.24), Vector3(size, size, 0.54))
				segments.append(link)
			for s in [-1, 1]:
				_shard(head, Vector3(s * 0.14, 0.16, 0), 0.54, Vector3(0.7, 0, -s * 0.6), glow)
				if legend == TIDE:
					Mat.add_mesh(model, Mat.sphere(), glow, Vector3(s * 0.51, 0.52, 0), Vector3(0.91, 0.075, 0.39), Vector3(0, s * -0.5, 0))
		STONE:
			for s in [-1, 1]:
				Mat.add_mesh(head, Mat.rock(1), stone, Vector3(0.26 * s, 0.13, -0.14), Vector3(0.37, 0.56, 0.46))
			for j in 3:
				var root := Vector3((j - 1) * 0.26, 1.53, 0.16 + 0.22 * sin(j * 4))
				var height := 0.46 + 0.33 * sin(j * 2.4)
				Mat.add_mesh(model, Mat.box(Vector3(0.07, height, 0.07)), stone, root + Vector3.UP * height * 0.5)
				for b in 3:
					var canopy := root + Vector3(0.13 * cos(b * 2.3), height + 0.08 * b, 0.12 * sin(b * 2.3))
					Mat.add_mesh(model, Mat.sphere(), leaf, canopy, Vector3(0.46, 0.24, 0.38))
			for i in 6:
				var base := Vector3(sin(i * 2.4) * 0.29, 1.32, cos(i * 2.4) * 0.48)
				Mat.add_mesh(model, Mat.rock(i % 3), stone, base, Vector3.ONE * 0.63)
				Mat.add_mesh(model, Mat.sphere(), leaf, base + Vector3.UP * 0.23, Vector3(0.5, 0.28, 0.46))
				_shard(model, base + Vector3.UP * 0.31, 0.25, Vector3.ZERO, glow)
		FOX:
			for s in [-1, 1]:
				_shard(head, Vector3(s * 0.14, 0.24, 0), 0.26, Vector3(0, 0, -s * 0.38), glow)
				Mat.add_mesh(model, Mat.sphere(), glow, Vector3(s * 0.16, 0.85, 0.84), Vector3(0.19, 0.24, 0.86), Vector3(-0.5, s * 0.4, 0))


func _animate(delta: float, voice_delta: float = delta) -> void:
	super(delta, voice_delta)
	if banner != null:
		banner.visible = is_alive()
		banner.text = "%s  •  %d/%d  •  %s" % [creature_name(), ceili(health), int(max_health()), ["", "Armored", "Cracked", "Exposed"][stage()]]
		for i in 2:
			plates.get_child(i).visible = i >= stage() - 1
	for i in segments.size():
		segments[i].position.x = sin(idle_time * 3.5 - i * 0.54) * (0.06 + i * 0.045)
		segments[i].position.y = 0.52 + cos(idle_time * 3 - i * 0.45) * 0.15
