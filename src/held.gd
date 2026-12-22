extends RefCounted
## The shape of anything that can be held in the hand: tools, weapons, the
## bow, the fishing rod, and the torch. Each is built with its grip at the
## origin and its length running up, so whoever holds it only has to turn it.
##
## Hafts are shaped wood that swells towards the head; axe heads are wedges
## that thin to an edge; picks curve to points; blades are lens-shaped in
## section and taper to a point; stone heads are lashed on with cord.

const Mat := preload("res://src/materials.gd")
const Items := preload("res://src/items.gd")

## What tool heads and blades are made of, by tier: stone, copper, iron,
## cobalt, and star metal.
const HEAD_COLOR := [Color.WHITE, Color(0.46, 0.45, 0.43), Color(0.74, 0.47, 0.33), Color(0.58, 0.58, 0.6), Color(0.36, 0.45, 0.68), Color(0.86, 0.87, 0.95)]
const HEAD_ROUGH := [0.9, 0.9, 0.42, 0.46, 0.34, 0.22]


## The stuff of a head or blade: worked stone, or metal that shines.
static func head_material(tier: int) -> StandardMaterial3D:
	var m: StandardMaterial3D = Mat.make(HEAD_COLOR[tier], HEAD_ROUGH[tier]).duplicate()
	if tier > 1:
		m.metallic = 1.0
		m.metallic_specular = 0.6
	else:
		# Knapped stone: chipped and uneven.
		m.normal_enabled = true
		m.normal_texture = Mat.normal_texture(11)
		m.normal_scale = 0.8
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(6.0, 6.0, 6.0)
	return m


static func make(want: String) -> Node3D:
	var tier: int = Items.ITEMS[want]["tier"]
	var head_mat: Material = _head(tier)
	if Items.ITEMS[want].has("art"):
		var gear := _discipline(Items.discipline(want), head_mat)
		var info: Dictionary = Items.ITEMS[want]
		if info.get("socket", 0) or info.has("class"):
			var tint := Color("7fecff") if info.get("socket") == 2 else Color("ff9242")
			Mat.add_mesh(gear, Mat.sphere(), Mat.glowing(tint, 2.2), Vector3(0,0.13,-0.046), Vector3(0.065,0.09,0.055))
		return gear
	var tool := Node3D.new()
	var wood: Material = Mat.timber()
	if want == "Flintwake Sword":
		head_mat = Mat.make(Color("465068"), 0.34)
		var spark := Mat.glowing(Color("ff934a"), 1.2)
		for i in 4:
			var y := 0.25 + i * 0.115
			Mat.add_mesh(tool, Mat.loft("flint_tooth_%d" % i, [
				[Vector3(0, y, -0.021), 0.011, 0.013, Color.WHITE],
				[Vector3(0, y + 0.055, -0.039), 0.007, 0.022, Color.WHITE],
				[Vector3(0, y + 0.12, -0.064), 0.001, 0.001, Color.WHITE],
			], 5), head_mat, Vector3.ZERO)
			Mat.add_mesh(tool, Mat.box(Vector3(0.032,0.011,0.059)), spark, Vector3(0,y + 0.036,0), Vector3(0.48,0,0))
	elif want == "Aurorite Sword":
		head_mat = Mat.make(Color("39af95"), 0.18)
		var aurora := Mat.glowing(Color("96ffdf"), 1.5)
		for side in [-1, 1]:
			Mat.add_mesh(tool, Mat.loft("aurora_fin_%d" % side, [
				[Vector3(0,0.14,0.06 * side),0.012,0.018,Color.WHITE],
				[Vector3(0,0.215,0.085 * side),0.008,0.029,Color.WHITE],
				[Vector3(0,0.37,0.109 * side),0.001,0.002,Color.WHITE],
			], 5), head_mat, Vector3.ZERO)
		Mat.add_mesh(tool, Mat.box(Vector3(0.02,0.56,0.009)), aurora, Vector3(0,0.45,0))
		Mat.add_mesh(tool, Mat.box(Vector3(0.044,0.051,0.051)), aurora, Vector3(0,0.16,0), Vector3(PI/4,0,0))
	elif want in ["Tidecall Spear", "Fang Spear"]:
		var tide := want == "Tidecall Spear"
		head_mat = Mat.make(Color("37acb2") if tide else Color("f8dfbb"), 0.3)
		var foam := Mat.glowing(Color("a5faff") if tide else Color("6bcaff"), 1.35)
		for side in [-1, 1]:
			Mat.add_mesh(tool, Mat.loft("barb_%s_%d" % [want, side], [
				[Vector3(0,0.97,0),0.017,0.02,Color.WHITE],
				[Vector3(0,1.00 if tide else 0.94,0.059 * side),0.012,0.018,Color.WHITE],
				[Vector3(0,1.07 if tide else 0.88,0.072 * side),0.009,0.012,Color.WHITE],
				[Vector3(0,1.17 if tide else 0.8,0.052 * side),0.001,0.002,Color.WHITE],
			], 7), head_mat, Vector3.ZERO)
		Mat.add_mesh(tool, Mat.sphere(), foam, Vector3(0,0.98,0), Vector3(0.053,0.091,0.053))
		_wrap(tool, 0.79, 0.91, 0.023)
	elif want == "Choir Sword":
		head_mat = Mat.make(Color("70bbdd"), 0.2)
		var song := Mat.glowing(Color("76efff"), 1.7)
		for side in [-1, 1]:
			Mat.add_mesh(tool, Mat.box(Vector3(0.009, 0.48, 0.006)), song, Vector3(side * 0.006, 0.44, 0))
			Mat.add_mesh(tool, Mat.sphere(), song, Vector3(0, 0.164, side * 0.105), Vector3.ONE * 0.027)
	elif want == "Cinder Spear":
		head_mat = Mat.make(Color("dc6537"), 0.26)
		var ember := Mat.glowing(Color("ff903d"), 2)
		for n in 3:
			Mat.add_mesh(tool, Mat.limb(), ember, Vector3(0, 0.76 + n * 0.06, 0), Vector3(0.046, 0.016, 0.046))
		for side in [-1, 1]:
			Mat.add_mesh(tool, Mat.cone(), head_mat, Vector3(0, 1.01, side * 0.042), Vector3(0.035, 0.14, 0.035), Vector3(side * 0.45, 0, 0))
	var white := Color.WHITE
	if Items.ITEMS[want].has("rod"):
		# A long whippy rod, thick at the butt and fine at the tip.
		Mat.add_mesh(tool, Mat.loft("held_rod", [
			[Vector3(0.0, -0.05, 0.0), 0.02, 0.02, white],
			[Vector3(0.0, 0.4, 0.0), 0.016, 0.016, white],
			[Vector3(0.0, 1.2, 0.0), 0.009, 0.009, white],
			[Vector3(0.0, 1.7, 0.0), 0.004, 0.004, white],
		], 7), wood, Vector3.ZERO)
		_wrap(tool, 0.0, 0.2, 0.023)
		if tier > 1:
			# A metal reel by the grip and a metal tip.
			Mat.add_mesh(tool, Mat.limb(), head_mat, Vector3(0.035, 0.3, 0.0), Vector3(0.06, 0.03, 0.06), Vector3(0.0, 0.0, PI * 0.5))
			Mat.add_mesh(tool, Mat.limb(), head_mat, Vector3(0.0, 1.64, 0.0), Vector3(0.012, 0.12, 0.012))
		var tip := Node3D.new()
		tip.name = "Tip"
		tip.position.y = 1.7
		tool.add_child(tip)
	elif want == "Bow":
		# Its belly curves away from the archer, with the string behind, and
		# a wrapped grip in the middle.
		var stave: Array = []
		for i in 17:
			var along: float = i / 8.0 - 1.0
			# Recurved a little at the tips.
			var bow_out: float = 0.29 * along * along - 0.09 * pow(absf(along), 6.0)
			stave.append([Vector3(0.0, along * 0.55, bow_out), 0.01 + 0.008 * (1.0 - absf(along)), 0.013 + 0.012 * (1.0 - absf(along)), white])
		Mat.add_mesh(tool, Mat.loft("held_bow", stave, 8), wood, Vector3.ZERO)
		Mat.add_mesh(tool, Mat.box(Vector3(0.003, 1.08, 0.003)), Mat.make(Color(0.82, 0.78, 0.68), 0.9), Vector3(0.0, 0.0, 0.2))
		_wrap(tool, -0.07, 0.07, 0.026).name = "Grip"
		# Gilded collars taper into the wood above and below the binding.
		var collar := Mat.loft("bow_collar", [
			[Vector3(0, 0.064, 0.004), 0.027, 0.028, white],
			[Vector3(0, 0.078, 0.006), 0.03, 0.031, white],
			[Vector3(0, 0.096, 0.009), 0.021, 0.026, white],
			[Vector3(0, 0.165, 0.026), 0.013, 0.019, white],
		], 8)
		for angle in [0.0, PI]:
			Mat.add_mesh(tool, collar, Mat.make(Color("efb85e"), 0.35), Vector3.ZERO, Vector3.ONE, Vector3(0, 0, angle))
	elif want == "Torch":
		Mat.add_mesh(tool, Mat.loft("held_torch", [
			[Vector3(0.0, -0.1, 0.0), 0.018, 0.018, white],
			[Vector3(0.0, 0.25, 0.0), 0.021, 0.021, white],
			[Vector3(0.0, 0.42, 0.0), 0.026, 0.026, white],
		], 8), wood, Vector3.ZERO)
		# Rags soaked in pitch, bound round the head.
		Mat.add_mesh(tool, Mat.loft("held_torch_rag", [
			[Vector3(0.0, 0.34, 0.0), 0.03, 0.03, white],
			[Vector3(0.0, 0.39, 0.0), 0.048, 0.044, white],
			[Vector3(0.0, 0.45, 0.0), 0.052, 0.05, white],
			[Vector3(0.0, 0.5, 0.0), 0.04, 0.04, white],
		], 9), _pitch(), Vector3.ZERO)
		# Flame: a ragged outer tongue and a brighter heart.
		Mat.add_mesh(tool, Mat.loft("held_flame", [
			[Vector3(0.0, 0.47, 0.0), 0.05, 0.05, white],
			[Vector3(0.004, 0.55, 0.0), 0.058, 0.052, white],
			[Vector3(-0.004, 0.64, 0.004), 0.036, 0.034, white],
			[Vector3(0.008, 0.74, -0.004), 0.012, 0.012, white],
		], 9), Mat.glowing(Color(1.0, 0.5, 0.14), 3.0), Vector3.ZERO)
		Mat.add_mesh(tool, Mat.loft("held_flame_heart", [
			[Vector3(0.0, 0.48, 0.0), 0.036, 0.036, white],
			[Vector3(0.0, 0.54, 0.0), 0.038, 0.036, white],
			[Vector3(0.0, 0.62, 0.0), 0.016, 0.016, white],
		], 8), Mat.glowing(Color(1.0, 0.82, 0.45), 4.5), Vector3.ZERO)
	elif want.ends_with("Spear"):
		Mat.add_mesh(tool, Mat.loft("held_spear", [
			[Vector3(0.0, -0.55, 0.0), 0.016, 0.016, white],
			[Vector3(0.0, 0.2, 0.0), 0.019, 0.019, white],
			[Vector3(0.0, 0.96, 0.0), 0.017, 0.017, white],
		], 8), wood, Vector3.ZERO)
		# A leaf-shaped head on a socket, flat across and thick down the middle.
		Mat.add_mesh(tool, Mat.loft("held_spear_head_%d" % mini(tier, 2), [
			[Vector3(0.0, 0.92, 0.0), 0.019, 0.019, white],
			[Vector3(0.0, 0.99, 0.0), 0.014, 0.014, white],
			[Vector3(0.0, 1.05, 0.0), 0.008, 0.032 if tier > 1 else 0.028, white],
			[Vector3(0.0, 1.13, 0.0), 0.005, 0.022, white],
			[Vector3(0.0, 1.21, 0.0), 0.001, 0.003, white],
		], 8), head_mat, Vector3.ZERO)
		if want in ["Tidecall Spear", "Cinder Spear", "Fang Spear"]:
			var band := Mat.make(Color("eab765"), 0.28)
			_wrap(tool, -0.18, 0.17, 0.022)
			for end in [-0.19, 0.18, 0.73]:
				Mat.add_mesh(tool, Mat.limb(), band, Vector3(0, end, 0), Vector3(0.056, 0.034, 0.056))
			Mat.add_mesh(tool, Mat.loft("spear_heel", [
				[Vector3.DOWN * 0.62, 0.001, 0.001, white],
				[Vector3.DOWN * 0.53, 0.034, 0.034, white],
				[Vector3.DOWN * 0.47, 0.018, 0.018, white],
			], 6, false), head_mat, Vector3.ZERO)
		if tier == 1:
			_wrap(tool, 0.9, 0.98, 0.022)
	elif want.ends_with("Sword"):
		# Leather-bound grip, a brass pommel, a crescent guard, and a blade with
		# a ridge down its middle that narrows to a point.
		Mat.add_mesh(tool, Mat.loft("held_sword_grip", [
			[Vector3(0.0, -0.08, 0.0), 0.017, 0.015, white],
			[Vector3(0.0, 0.02, 0.0), 0.019, 0.017, white],
			[Vector3(0.0, 0.12, 0.0), 0.016, 0.014, white],
		], 8), _leather(), Vector3.ZERO)
		var brass := Mat.make(Color("f5ae4c"), 0.31)
		Mat.add_mesh(tool, Mat.sphere(), brass, Vector3(0.0, -0.1, 0.0), Vector3(0.048, 0.045, 0.04))
		Mat.add_mesh(tool, Mat.loft("held_sword_guard", [
			[Vector3(0.0, 0.197, -0.136), 0.003, 0.003, white],
			[Vector3(0.0, 0.148, -0.086), 0.014, 0.014, white],
			[Vector3(0.0, 0.127, 0.0), 0.021, 0.021, white],
			[Vector3(0.0, 0.148, 0.086), 0.014, 0.014, white],
			[Vector3(0.0, 0.197, 0.136), 0.003, 0.003, white],
		], 7), brass, Vector3.ZERO)
		Mat.add_mesh(tool, Mat.loft("held_sword_blade", [
			[Vector3(0.0, 0.14, 0.0), 0.009, 0.036, white],
			[Vector3(0.0, 0.212, 0.0), 0.009, 0.047, white],
			[Vector3(0.0, 0.27, 0.0), 0.008, 0.032, white],
			[Vector3(0.0, 0.4, 0.0), 0.0065, 0.027, white],
			[Vector3(0.0, 0.7, 0.0), 0.005, 0.022, white],
			[Vector3(0.0, 0.83, 0.0), 0.003, 0.011, white],
			[Vector3(0.0, 0.88, 0.0), 0.0006, 0.001, white],
		], 6), head_mat, Vector3.ZERO)
	else:
		# A haft that swells under the head and at the butt.
		Mat.add_mesh(tool, Mat.loft("held_haft", [
			[Vector3(0.0, -0.11, 0.0), 0.024, 0.022, white],
			[Vector3(0.0, -0.06, 0.0), 0.02, 0.018, white],
			[Vector3(0.0, 0.25, 0.004), 0.018, 0.017, white],
			[Vector3(0.0, 0.45, 0.0), 0.023, 0.021, white],
			[Vector3(0.0, 0.53, 0.0), 0.022, 0.02, white],
		], 8), wood, Vector3.ZERO)
		if want.ends_with(" Axe"):
			# A wedge, thick at the eye and thin at the flared edge.
			var thick: float = 0.034 if tier == 1 else 0.024
			Mat.add_mesh(tool, Mat.loft("held_axe_head_%d" % mini(tier, 2), [
				[Vector3(0.0, 0.47, 0.035), thick * 0.9, 0.032, white],
				[Vector3(0.0, 0.47, -0.01), thick, 0.036, white],
				[Vector3(0.0, 0.468, -0.09), thick * 0.45, 0.05, white],
				[Vector3(0.0, 0.465, -0.15), thick * 0.14, 0.078, white],
				[Vector3(0.0, 0.465, -0.168), 0.002, 0.08, white],
			], 8), head_mat, Vector3.ZERO)
		else:
			# A pick: a curved bar drawn to a point at each end.
			var bar: Array = []
			for i in 7:
				var along: float = i / 3.0 - 1.0
				var thin: float = 1.0 - absf(along) * 0.82
				bar.append([Vector3(0.0, 0.49 - 0.075 * along * along, along * 0.24), 0.018 * thin + 0.002, 0.024 * thin + 0.002, white])
			Mat.add_mesh(tool, Mat.loft("held_pick_head", bar, 8), head_mat, Vector3.ZERO)
		if tier == 1:
			# Stone is lashed on with cord.
			_wrap(tool, 0.41, 0.53, 0.03)
		_wrap(tool, -0.08, 0.06, 0.024)
	return tool


static func _head(tier: int) -> StandardMaterial3D:
	var key := "held_head_%d" % tier
	if not Mat._cache.has(key):
		Mat._cache[key] = head_material(tier)
	return Mat._cache[key]


## A band of cord or leather wound round a haft from `from` to `to`.
static func _wrap(tool: Node3D, from: float, to: float, radius: float, z: float = 0.0) -> MeshInstance3D:
	return Mat.add_mesh(tool, Mat.loft("held_wrap_%.3f_%.3f_%.3f_%.3f" % [from, to, radius, z], [
		[Vector3(0.0, from, z), radius * 0.92, radius * 0.92, Color.WHITE],
		[Vector3(0.0, (from + to) * 0.5, z), radius, radius, Color.WHITE],
		[Vector3(0.0, to, z), radius * 0.92, radius * 0.92, Color.WHITE],
	], 8), _cord(), Vector3.ZERO)


static func _cord() -> StandardMaterial3D:
	if not Mat._cache.has("held_cord"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.5, 0.42, 0.3)
		m.roughness = 1.0
		# Turns of cord, as ridges round the haft.
		m.normal_enabled = true
		m.normal_texture = Mat.normal_texture(13)
		m.normal_scale = 1.5
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(2.0, 60.0, 2.0)
		Mat._cache["held_cord"] = m
	return Mat._cache["held_cord"]


static func _leather() -> StandardMaterial3D:
	if not Mat._cache.has("held_leather"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.22, 0.14, 0.09)
		m.roughness = 0.65
		m.normal_enabled = true
		m.normal_texture = Mat.normal_texture(13)
		m.normal_scale = 1.0
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(3.0, 40.0, 3.0)
		Mat._cache["held_leather"] = m
	return Mat._cache["held_leather"]


static func _pitch() -> StandardMaterial3D:
	if not Mat._cache.has("held_pitch"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.1, 0.08, 0.06)
		m.roughness = 0.75
		m.emission_enabled = true
		# The rag glows where it burns.
		m.emission = Color(0.5, 0.16, 0.03)
		m.emission_energy_multiplier = 0.3
		m.normal_enabled = true
		m.normal_texture = Mat.normal_texture(11)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(5.0, 5.0, 5.0)
		Mat._cache["held_pitch"] = m
	return Mat._cache["held_pitch"]


## Shared by first-person hands and the full traveller.
static func _discipline(item: String, steel: Material) -> Node3D:
	var root := make("Bow") if item == "Longbow" else Node3D.new()
	var gilt := Mat.make(Color("deae67"), 0.28)
	var light := Mat.glowing(Color("79f5e0"), 1.45)
	if item == "Longbow":
		root.scale.y = 1.38
		for side in [-1, 1]:
			Mat.add_mesh(root, Mat.sphere(), light, Vector3(0, side * 0.47, 0.17), Vector3(0.035, 0.055, 0.035))
		return root
	var length := 0.26 if item in ["Greatsword", "Dual Daggers", "Chainblade"] else 1.15
	Mat.add_mesh(root, Mat.limb(), Mat.timber(), Vector3.UP * (length * 0.5 - 0.14), Vector3(0.043, length + 0.12, 0.043))
	_wrap(root, -0.09, 0.09, 0.026)
	var h := length - 0.07
	Mat.add_mesh(root, Mat.limb(), gilt, Vector3.UP * h, Vector3(0.076, 0.09, 0.076))
	match item:
		"Warhammer":
			Mat.add_mesh(root, Mat.box(Vector3(0.25,0.26,0.48)), steel, Vector3.UP * h)
			for side in [-1, 1]:
				Mat.add_mesh(root, Mat.box(Vector3(0.27,0.29,0.05)), gilt, Vector3(0,h,side * 0.2))
			Mat.add_mesh(root, Mat.box(Vector3(0.26,0.12,0.12)), light, Vector3.UP * h, Vector3.ONE, Vector3(PI/4,0,0))
		"Arcane Staff":
			Mat.add_mesh(root, Mat.sphere(), light, Vector3.UP * (h + 0.2), Vector3(0.17,0.26,0.17))
			for side in [-1, 1]:
				Mat.add_mesh(root, Mat.cone(), gilt, Vector3(0,h+0.15,side*0.11), Vector3(0.09,0.4,0.09), Vector3(side*0.32,0,0))
		_:
			if item == "Chainblade":
				for i in 6:
					var link := Mat.add_mesh(root, Mat.box(Vector3(0.035,0.067,0.07)), gilt if i%2 else steel, Vector3.UP * (h + i*0.056))
					link.rotation.y = i * PI/2
				h += 0.32
			var size := 1.14 if item == "Greatsword" else (0.39 if item == "Dual Daggers" else 0.66)
			var bend := -0.18 if item in ["Glaive", "Chainblade"] else 0.0
			Mat.add_mesh(root, Mat.box(Vector3(0.045,0.04,0.29)), gilt, Vector3.UP*h)
			Mat.add_mesh(root, Mat.loft("discipline_" + item, [
				[Vector3.ZERO, 0.022, size*0.065, Color.WHITE],
				[Vector3(0,size*0.65,bend*0.2), 0.024, size*0.095, Color.WHITE],
				[Vector3(0,size,bend), 0.002, 0.002, Color.WHITE]], 6), steel, Vector3.UP*h)
			Mat.add_mesh(root, Mat.sphere(), light, Vector3.UP*h, Vector3(0.065,0.085,0.085))
	return root
