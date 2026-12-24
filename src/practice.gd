extends RefCounted
## Local, non-colliding archery and melee dummy. No creature, rewards,
## equipment wear, or attack requests are created by practice hits.
const Items := preload("res://src/items.gd")
const Skills := preload("res://src/skills.gd")
const Battle := preload("res://src/battle.gd")
const Techniques := preload("res://src/techniques.gd")
const Balance := preload("res://src/balance.gd")
const Settings := preload("res://src/settings.gd")
var target: Node3D
var board: Label3D
var first := 0
var last := 0
var total := 0.0
var best := 0.0
var count := 0
var chain := 0
var weapon := ""


func clear() -> void:
	if is_instance_valid(target):
		target.queue_free()
	target = null
	board = null
	count = 0
	chain = 0
	total = 0.0
	best = 0.0
	weapon = ""


func _round(at: Vector3, radius: float, height: float, tint: String, angle := 0.0) -> void:
	var part := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 32
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mesh.material = mat
	part.mesh = mesh
	part.position = at
	part.rotation.x = angle
	target.add_child(part)


func toggle(p) -> void:
	if target != null:
		clear()
		return
	if p.world.town_at(p.global_position) == "":
		p.show_message("Enter a town to set up a training target")
		return
	var at: Vector3 = p.global_position - p.global_basis.z * 2.6
	at.y = p.terrain.height_at(at.x, at.z)
	# The roof and posts of the well are decorative, outside wall collision.
	var town_center := Vector3.ZERO
	var location: String = p.world.town_at(at)
	for town in p.world.towns:
		if town.town_name == location:
			town_center = town.position
			break
	var well := town_center + Vector3(1, 0, -5.5)
	well.y = at.y
	if location == "" or Geometry3D.get_closest_point_to_segment(well, p.global_position, at).distance_to(well) < 1.75 or absf(at.y - p.global_position.y) > 1.0 or p.world._wall_between(p.global_position, at):
		p.show_message("Face open ground in town")
		return
	target = Node3D.new()
	p.world.add_child(target)
	target.global_position = at
	target.rotation.y = p.rotation.y
	_round(Vector3(0, 0.05, 0), 0.53, 0.15, "483242")
	_round(Vector3(0, 0.75, 0), 0.09, 1.5, "805043")
	_round(Vector3(0, 1.33, 0), 0.67, 0.16, "593a35", PI / 2)
	var colors := ["eab875", "253e5e", "f5d599", "b43645", "ffca58"]
	for i in colors.size():
		_round(Vector3(0, 1.33, 0.09 + 0.012 * i), 0.62 - i * 0.125, 0.02, colors[i], PI / 2)
	var plaque := MeshInstance3D.new()
	var panel := BoxMesh.new()
	panel.size = Vector3(2.14, 0.38, 0.05)
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color("202139")
	panel.material = ink
	plaque.mesh = panel
	plaque.position.y = 2.28
	target.add_child(plaque)
	board = Label3D.new()
	board.position.z = 0.04
	board.position.y = 2.28
	board.font_size = 36
	board.outline_size = 10
	board.pixel_size = 0.00235
	board.modulate = Color("ffe0a5")
	board.text = "TRAINING GROUNDS  /  Light attacks\nClick to strike    [%s] Pack up" % Settings.key_name("practice")
	target.add_child(board)


func update(p) -> void:
	if p.global_position.distance_squared_to(target.global_position) > 2500.0 or p.world.town_at(p.global_position) == "":
		clear()


func record(p, item: String, now: int) -> float:
	var style := Items.discipline(item)
	var info: Dictionary = Items.ITEMS[item]
	chain = chain + 1 if weapon == item and now - last <= Balance.CHAIN_MS and chain < 3 else 1
	if count == 0:
		first = now
	weapon = item
	last = now
	var damage: float = info.damage * (1.0 + Skills.level_of(p.skills, "Combat") * 0.01)
	damage *= 1.0 + 0.03 * Techniques.rank(p.mastery.get(style, 0))
	if info.get("socket") == 1:
		damage *= 1.1
	var power := 1.0
	if chain == 3:
		power += Battle.finisher(style, false)[1] if info.has("art") else Balance.FINISHER - 1.0
	if style == "Arcane Staff":
		power += 0.35 if p.world.rain_amount > 0.3 or Items.original(item) == "Raincaller" else 0.15
	damage *= power
	total += damage
	count += 1
	best = maxf(best, damage)
	return damage


func hit(p) -> bool:
	var item := Items.striking(p.inventory, p.held)
	var style := Items.discipline(item)
	var reach: float = 48.0 if style == "Longbow" else (26.0 if style == "Arcane Staff" else p._weapon_reach() + 0.8)
	var eye: Vector3 = p._eye()
	var ray: Vector3 = -p.camera.global_basis.z
	var front: Vector3 = target.global_basis.z
	var center: Vector3 = target.global_position + Vector3.UP * 1.33 + front * 0.14
	var point = Plane(front, center).intersects_ray(eye, ray)
	if point == null or point.distance_to(center) > 0.67:
		return false
	if not p._can_technique():
		return true
	if item == "":
		p.show_message("Hold a melee weapon, longbow or staff")
		return true
	if eye.distance_to(point) > reach or not p._aim(eye.distance_to(point)).is_empty():
		p.show_message("Move closer with a clear line of sight")
		return true
	var damage := record(p, item, Time.get_ticks_msec())
	var delay := Items.swing_seconds(Items.ITEMS[item])
	p.swing_timer = delay
	p._show_swing()
	var dps := total / ((last - first) * 0.001 + delay)
	board.text = "%s   /   Hits %d   /   %.1f DPS\nLast %.1f    Best %.1f    Total %.1f" % [style.trim_prefix("Copper ").trim_prefix("Stone "), count, dps, damage, best, total]
	return true
