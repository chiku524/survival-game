extends RefCounted
const Mat := preload("res://src/materials.gd")
const COLORS := ["", "f1c96b", "65ffd2", "ff9055", "93c7ff", "d7a1ff"]
const ROCK := ["", "897464", "3a635e", "974539", "48566a", "59517c"]
const LEAF := ["", "97bc49", "249781", "d76e3e", "668798", "ab80c9"]


static func block(body, p: Vector3, size: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	collider.position = p
	body.add_child(collider)


# Alternate the return tunnels around the north pillars, opening both in
# the final temple. Use identical bounds for the stone and the physics.
static func pillars(tier: int) -> Array[AABB]:
	var walls: Array[AABB] = []
	for side in [-1, 1]:
		for end in [-1, 1]:
			var tunnel: bool = end == -1 and (tier == 5 or side == 1 - 2 * (tier % 2))
			var size := Vector3(6,6,6) if tunnel else Vector3(12,6,12)
			var center := Vector3(side * (3 + size.x/2), 3, end * (4 + size.z/2))
			walls.append(AABB(center - size/2, size))
	return walls


static func layout(atlas, path: Dictionary) -> void:
	for room in path.rooms.values():
		var body := StaticBody3D.new()
		body.position = room.position
		body.collision_layer = 5
		var x: float = room.extent.x
		var z: float = room.extent.y
		block(body, Vector3.DOWN * 0.5, Vector3(x * 2,1,z * 2))
		for side in [-1,1]:
			block(body, Vector3(side * x,3,0), Vector3(1,7,z * 2))
			block(body, Vector3(0,3,side * z), Vector3(x * 2,7,1))
		if room.area in ["cave","wreck"]:
			block(body, Vector3.UP * 6, Vector3(x * 2,1,z * 2))
		if room.area == "cave":
			for wall in pillars(path.tier):
				block(body, wall.get_center(), wall.size)
		if room.area == "wreck":
			block(body, Vector3(0,2.7,-9), Vector3(5,0.4,4))
		atlas.add_child(body)
		if not atlas.world.dedicated:
			atlas.backgrounds.append({"path":path, "at":room.position, "area":room.area, "radius":29 if room.area in ["cave","wreck"] else 155, "node":null})
	if atlas.world.dedicated:
		return
	for key in ["chart","falls","bell","dig"]:
		atlas.backgrounds.append({"path":path, "at":path.points[key], "area":key, "radius":120, "node":null})


static func box(parent, p: Vector3, size: Vector3, mat: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	return Mat.add_mesh(parent, Mat.box(Vector3.ONE), mat, p, size, turn)


static func flora(parent, p: Vector3, tier: int, leaf: Material, wood: Material) -> void:
	var h := 0.55 + tier * 0.25
	box(parent, p + Vector3.UP * h * 0.5, Vector3(0.1,h,0.1), wood)
	for j in 5:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 5)
		var span := 0.12 if tier in [1,4] else 0.45
		Mat.add_mesh(parent, Mat.sphere(), leaf, p + dir * 0.25 + Vector3.UP * (h + j * 0.07),
			Vector3(span, 0.85, span), Vector3(dir.z, 0, -dir.x) * (0.4 + tier * 0.12))


static func marker(parent, pos: Vector3, glow: Material, stone: Material, text: String) -> void:
	box(parent, pos + Vector3.UP * 0.38, Vector3(0.66,0.76,0.66), stone)
	var shard := box(parent, pos + Vector3.UP * 1.22, Vector3.ONE * 0.42, glow, Vector3(PI / 4,0,PI / 4))
	var spin := shard.create_tween().set_loops()
	spin.tween_property(shard, "rotation:y", TAU, 5.0)
	var label := Label3D.new()
	label.text = text
	label.position = pos + Vector3.UP * 2
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end = 13
	label.pixel_size = 0.005
	parent.add_child(label)


static func paint(atlas, entry: Dictionary) -> Node3D:
	var group := Node3D.new()
	group.position = entry.at
	var path: Dictionary = entry.path
	var tier: int = path.tier
	var stone := Mat.make(Color(ROCK[tier]))
	var glow := Mat.glowing(Color(COLORS[tier]), 1.8)
	var wood := Mat.make(Color("633e30"))
	var leaf := Mat.make(Color(LEAF[tier]))
	var metal := Mat.make(Color("d8ac61"))
	var water := Mat.make(Color("4fbbc9"))
	var area: String = entry.area
	if area in ["cave","wreck","peak","isle","nest"]:
		var room = path.rooms[area]
		var x: float = room.extent.x
		var z: float = room.extent.y
		box(group, Vector3.DOWN * 0.5, Vector3(2*x,1,2*z), stone)
		if area in ["cave","wreck"]:
			box(group, Vector3.UP * 6, Vector3(2*x,1,2*z), stone)
			for s in [-1,1]:
				box(group, Vector3(s*x,3,0), Vector3(1,7,2*z), stone)
				box(group, Vector3(0,3,s*z), Vector3(2*x,7,1), stone)
			for spot in [Vector3(0,4,-9),Vector3(0,4,0),Vector3(0,4,9),Vector3(-11,3,0),Vector3(11,3,0)]:
				var lamp := OmniLight3D.new()
				lamp.position = spot
				lamp.light_color = Color("53dbff") if area == "wreck" else Color(COLORS[tier])
				lamp.omni_range = 11
				lamp.light_energy = 3
				group.add_child(lamp)
		else:
			for i in 14:
				var p := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/14) * 5.5
				Mat.add_mesh(group, Mat.rock(i%3), stone, p + Vector3.DOWN * 1.4, Vector3(3,4,3))
				if i % 2 == 0:
					flora(group, p, tier, leaf, wood)
			Mat.add_mesh(group, Mat.rock(2), stone, Vector3.DOWN * 3, Vector3(10,9,10))
	match area:
		"chart":
			# Broken ribs of the region's houses, with five different rooflines.
			for house in 3:
				var home := Vector3(-6,0,0) if house == 0 else Vector3(6 * house - 8,0,6)
				var p: Vector3 = home + entry.at
				home.y = atlas.world.terrain.height_at(p.x,p.z) - entry.at.y
				for side in [-1,1]:
					for dz in [-1.5,1.5]:
						box(group, home + Vector3(side*1.8,1.3,dz), Vector3(0.28,3.9,0.28), wood if tier < 4 else stone)
					box(group, home + Vector3(side*1.8,0.6,0), Vector3(0.32,1.8,3.2), stone)
					if house != 2 or side == 1:
						box(group, home + Vector3(side,3.1,0), Vector3(2.7,0.22,4.2), leaf if tier < 3 else stone, Vector3(0,0,-side * [0.0,0.28,0.65,0.08,0.42,0.82][tier]))
				if tier == 5:
					box(group, home + Vector3.UP * 4.2, Vector3.ONE * 0.5, glow, Vector3(0.78,0,0.78))
				flora(group, home + Vector3.RIGHT * 2.5, tier, leaf, wood)
			var cliff: Vector3 = path.points.climb - entry.at
			for i in 12:
				Mat.add_mesh(group, Mat.rock(i % 3), stone, cliff + Vector3(0,i * 4.45,-3.4), Vector3(7,8,5.5))
			for s in [-1,1]:
				box(group, cliff + Vector3(0.45*s,27,-0.7), Vector3(0.09,54,0.09), wood)
			for i in 67:
				box(group, cliff + Vector3(0,0.8*i,-0.68), Vector3(1.1,0.08,0.16), metal)
		"falls":
			for i in 12:
				var a := PI * i / 11
				Mat.add_mesh(group, Mat.rock(i % 3), stone, Vector3(cos(a)*4,sin(a)*6,-2), Vector3(3.5,4,4))
			for i in 9:
				var x := (i-4) * 0.52
				box(group, Vector3(x,3.0,-1.4), Vector3(0.53,6.2,0.27), water)
				var foam := box(group, Vector3(x,6,-1.2), Vector3(0.14,0.8,0.08), glow)
				var flow := foam.create_tween().set_loops()
				flow.tween_property(foam,"position:y",0.1,0.7 + 0.055*i).from(5.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				Mat.add_mesh(group, Mat.sphere(), water, Vector3(x,0.12,-1.1), Vector3(1.8,0.5,1.6))
		"bell":
			for side in [-1,1]:
				box(group, Vector3(side,1.3,0), Vector3(0.15,3.4,0.15), wood)
			box(group, Vector3.UP * 2.75, Vector3(2.6,0.2,0.2), wood)
			Mat.add_mesh(group, Mat.sphere(), metal, Vector3.UP * 2.25, Vector3(1,0.88,1))
		"dig":
			for s in [-1,1]:
				box(group, Vector3(0,0.08,0), Vector3(2,0.14,0.23), wood, Vector3(0,s*0.7,0))
		"cave":
			for wall in pillars(tier):
				var center := wall.get_center()
				box(group, center, wall.size, stone)
				for i in int(wall.size.z / 2):
					Mat.add_mesh(group, Mat.rock(i%3), stone, Vector3(signf(center.x)*3,2.6,signf(center.z)*(5+i*1.8)), Vector3(1.7,6,2.7))
			for dx in [-9,9]:
				for i in 5:
					box(group, Vector3(dx + i-2,0.05,0), Vector3(0.15,0.1,7), water)
			for s in [-1,1]:
				for i in 4:
					box(group, Vector3(s*1.9,2.3,-7-i*2), Vector3(0.5,4.6,0.5), metal)
			atlas.streams[tier] = []
			for i in 3:
				var stream := Node3D.new()
				group.add_child(stream)
				atlas.streams[tier].append(stream)
				box(stream, Vector3((i-1)*1.3,1.27,-14.7), Vector3(0.34,2.56,0.16), water)
				box(stream, Vector3((i-1)*1.3,0.055,-10), Vector3(0.34,0.08,9.4), glow)
				box(group, Vector3((i-1)*1.3,3,-14.7),Vector3.ONE*0.7,glow if atlas.TARGET[tier] & (1<<i) else stone, Vector3(0,0,0.78))
			atlas.refresh_streams()
		"wreck":
			for s in [-1,1]:
				for i in 9:
					box(group, Vector3(3*s,1.7,7-i*1.9), Vector3(0.28,4.7,0.31), wood, Vector3(0,0,-s*0.42))
					flora(group, Vector3(4.7*s,0,7-i*1.9), tier, leaf, wood)
				box(group, Vector3(3.9*s,3,0), Vector3(0.32,0.8,18), wood)
			box(group, Vector3(0,2.7,-9), Vector3(5,0.4,4), wood)
			for i in 15:
				var bubble := Mat.add_mesh(group, Mat.sphere(), water, Vector3(0.8*sin(i),0,0.6*cos(i)), Vector3.ONE * 0.09)
				var rise := bubble.create_tween().set_loops()
				rise.tween_property(bubble, "position:y", 5.1, 2.0 + i * 0.23).from(0.2)
	for action in path.points:
		if path.zone.get(action, "") == area or action == area or (area == "chart" and action == "climb"):
			marker(group, path.points[action] - entry.at, glow, stone, atlas.VERBS[action])
	atlas.add_child(group)
	return group


static func vehicle(player, action: String) -> Node3D:
	var mount := Node3D.new()
	player.add_child(mount)
	if action == "climb":
		return mount
	var ray := action == "fly"
	var blue := Mat.make(Color("32708c"))
	var cloth := Mat.make(Color("f4ad5a"))
	var gem := Mat.glowing(Color("79ffed"), 1.6)
	mount.position.y = -0.18 if ray else 2.1
	if ray:
		Mat.add_mesh(mount, Mat.sphere(), blue, Vector3.ZERO, Vector3(1.6,0.56,3.2))
		for i in 7:
			Mat.add_mesh(mount, Mat.sphere(), gem if i == 6 else blue, Vector3(0,-0.1,1+i*0.3), Vector3(0.24-i*0.02,0.18,0.68))
	for side in [-1,1]:
		var wing := Node3D.new()
		wing.set_meta("wing", side)
		mount.add_child(wing)
		if ray:
			Mat.add_mesh(mount, Mat.sphere(), gem, Vector3(side*0.43,0.15,-1.1), Vector3.ONE*0.14)
		else:
			box(mount, Vector3(side*0.41,-0.38,0), Vector3(0.05,0.86,0.05),blue)
		for j in 7:
			var size := Vector3(0.54,0.22 if ray else 0.075,2.2-j*0.26)
			var p := Vector3(side*(0.25+j*0.4),0.1*sin(j*0.76),j*0.14)
			Mat.add_mesh(wing, Mat.sphere() if ray else Mat.box(Vector3.ONE), gem if j == 6 else (blue if ray or j%3 == 0 else cloth), p, size)
	return mount
