extends RefCounted
## The shape of anything that can be held in the hand: tools, weapons, the
## bow, the fishing rod, and the torch. Each is built with its grip at the
## origin and its length running up, so whoever holds it only has to turn it.

const Mat := preload("res://src/materials.gd")
const Items := preload("res://src/items.gd")

## What tool heads and blades are made of, by tier.
const HEAD_COLOR := [Color.WHITE, Color(0.5, 0.5, 0.52), Color(0.82, 0.48, 0.24), Color(0.62, 0.63, 0.66), Color(0.2, 0.36, 0.85), Color(0.9, 0.88, 1.0)]


static func make(want: String) -> Node3D:
	var tool := Node3D.new()
	var wood: Material = Mat.timber()
	var tier: int = Items.ITEMS[want]["tier"]
	var head_mat: Material = Mat.make(HEAD_COLOR[tier], 0.8 if tier == 1 else 0.35)
	if Items.ITEMS[want].has("rod"):
		Mat.add_mesh(tool, Mat.limb(), wood, Vector3(0.0, 0.85, 0.0), Vector3(0.022, 1.7, 0.022))
		if tier > 1:
			# A metal reel by the grip and a metal tip.
			Mat.add_mesh(tool, Mat.limb(), head_mat, Vector3(0.03, 0.34, 0.0), Vector3(0.05, 0.09, 0.05))
			Mat.add_mesh(tool, Mat.limb(), head_mat, Vector3(0.0, 1.62, 0.0), Vector3(0.028, 0.16, 0.028))
		var tip := Node3D.new()
		tip.name = "Tip"
		tip.position.y = 1.7
		tool.add_child(tip)
	elif want == "Bow":
		# Its belly curves away from the archer, with the string behind.
		var stave: Array = []
		for i in 7:
			var along: float = i / 3.0 - 1.0
			stave.append([Vector3(0.0, along * 0.55, -0.17 * (1.0 - along * along)), 0.012 + 0.008 * (1.0 - absf(along)), 0.016 + 0.01 * (1.0 - absf(along)), Color.WHITE])
		Mat.add_mesh(tool, Mat.loft("held_bow", stave, 8), wood, Vector3.ZERO)
		Mat.add_mesh(tool, Mat.box(Vector3(0.004, 1.1, 0.004)), Mat.make(Color(0.85, 0.8, 0.7), 0.9), Vector3.ZERO)
	elif want == "Torch":
		Mat.add_mesh(tool, Mat.limb(), wood, Vector3(0.0, 0.14, 0.0), Vector3(0.04, 0.5, 0.04))
		Mat.add_mesh(tool, Mat.limb(), Mat.make(Color(0.12, 0.1, 0.08), 0.95), Vector3(0.0, 0.4, 0.0), Vector3(0.065, 0.12, 0.065))
		var flame := StandardMaterial3D.new()
		flame.albedo_color = Color(1.0, 0.62, 0.2)
		flame.emission_enabled = true
		flame.emission = Color(1.0, 0.55, 0.15)
		flame.emission_energy_multiplier = 4.0
		flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		Mat.add_mesh(tool, Mat.cone(), flame, Vector3(0.0, 0.53, 0.0), Vector3(0.07, 0.15, 0.07))
	elif want.ends_with("Spear"):
		Mat.add_mesh(tool, Mat.limb(), wood, Vector3(0.0, 0.2, 0.0), Vector3(0.035, 1.5, 0.035))
		Mat.add_mesh(tool, Mat.cone(), head_mat, Vector3(0.0, 1.05, 0.0), Vector3(0.032, 0.17, 0.032))
	elif want.ends_with("Sword"):
		Mat.add_mesh(tool, Mat.limb(), Mat.make(Color(0.25, 0.17, 0.11), 0.9), Vector3(0.0, 0.03, 0.0), Vector3(0.036, 0.2, 0.036))
		Mat.add_mesh(tool, Mat.box(Vector3(0.05, 0.03, 0.2)), head_mat, Vector3(0.0, 0.14, 0.0))
		Mat.add_mesh(tool, Mat.box(Vector3(0.014, 0.72, 0.058)), head_mat, Vector3(0.0, 0.51, 0.0))
	else:
		Mat.add_mesh(tool, Mat.limb(), wood, Vector3(0.0, 0.2, 0.0), Vector3(0.055, 0.62, 0.055))
		var head := Vector3(0.05, 0.17, 0.22) if want.ends_with(" Axe") else Vector3(0.05, 0.07, 0.46)
		var offset: float = -0.09 if want.ends_with(" Axe") else 0.0
		Mat.add_mesh(tool, Mat.box(head), head_mat, Vector3(0.0, 0.47, offset))
	return tool
