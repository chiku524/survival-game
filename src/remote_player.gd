extends Node3D
## Another player in a multiplayer game, shown from the positions they send.

const Items := preload("res://src/items.gd")
const Catalog := preload("res://src/gear_catalog.gd")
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
var display_name := ""
const Ascension := preload("res://src/ascension.gd")
## What was last said aloud, shown over the name, and for how much longer.
var words: Label3D
var words_left := 0.0
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
## The lower halves of the legs and arms, which bend at the knee and elbow.
var knees: Array[Node3D] = []
var elbows: Array[Node3D] = []
var phase := 0.0
var head: Node3D
var head_mesh: MeshInstance3D
var hair_style := 0
var last_heading := 0.0
var heading_known := false
var turn_weight := 0.0
var trail := Vector2.ZERO
var glance := Vector2.ZERO
var breath := 0.0
var eyes: Array[MeshInstance3D] = []
var features: MeshInstance3D
var speech_left := 0.0
var syllable := 0.0
var focus := 0.0
var jaw := 0.0
var blink_in := 2.0
var blink_period := 4.0
var cloak: MeshInstance3D
var original_dye: Color
var motion := ""
var equipment_pose := ""
var gather_pose := ""
var landing := 0.0
var slope := 0.0
var cycle := 0.0
var stride_weight := 0.0
var swim_weight := 0.0
var climb_weight := 0.0
## Something solid to aim at; its "peer" meta says whose body it is.
var body: StaticBody3D
## True for the body of the player at this PC, seen in third person: it has
## no name over it and nothing solid, and the player moves it.
var own := false
## The right hand, and whatever is in it.
var hand: Node3D
var offhand: Node3D
var tool: Node3D
## What is in the hand now, and the light of it if it is a torch.
var shown := ""
var outfit := {}
var armor_parts: Array[MeshInstance3D] = []
var glow: OmniLight3D
## How many times this body has been seen to strike.
var swings := 0
var roll_body: Node3D
var roll_left := 0.0
var swing_time := 0.0
## Seconds the guard is still shown raised; kept up by being told again.
var guard_time := 0.0
## Seconds left of drawing back to strike.
var wind_time := 0.0
var charging := false
## How far forward the arm that holds something is carried.
var carry := 0.5
## When the server last said where this player is.
var seen_ms := 0
## A body on a server with nobody watching: nothing to see or hear.
var quiet := false
## Reused by the host's proximity grid each physics step.
var nearby_entry := [0, Vector3.ZERO, 0.0, false]
# Server-only derived values, discarded when this avatar leaves.
var region_sample := Vector3.INF
var region_number := 0
var insulation_inventory: Dictionary
var insulation_armor: Variant
var insulation := 1.0
var pose_elapsed := 0.0
var compact_id := 0
## How much larger than life heads are drawn, about where they meet the neck.
const HEAD_SCALE := 1.12
const HEAD_PIVOT := 1.64


func warmth_multiplier(c: Dictionary) -> float:
	const Gear := preload("res://src/equipment.gd")
	# Missing armor is automatic selection. An empty string means unequipped.
	var selected: Variant = c.get("equipment", {}).get("armor")
	if selected != insulation_armor or c.inventory != insulation_inventory:
		insulation_inventory = c.inventory.duplicate()
		insulation_armor = selected
		var best := Gear.warmth(c.inventory, Gear.worn(c, "armor"))
		insulation = Items.ITEMS.get(best, {}).get("insulation", 1.0)
	return insulation


func setup(id: int, player_name: String, mine: bool = false, bare: bool = false, compact: bool = false) -> void:
	own = mine
	nearby_entry[0] = id
	quiet = bare
	if bare:
		hand = Node3D.new()
		add_child(hand)
	else:
		if compact:
			compact_id = id
		# Build off tree so only finished meshes reach the renderer.
		roll_body = Node3D.new()
		_dress(id)
		add_child(roll_body)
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


# Draw the iris, pupil and reflections on the same curved surface so the
# highlights stay inside the eye as the head turns. One draw per eye.
const EYE_SHADER := """
shader_type spatial;
uniform vec3 dye : source_color;
global uniform float night;
instance uniform vec2 gaze = vec2(0.0);
varying vec2 eye_uv;
void vertex() {
	eye_uv = VERTEX.xy * 2.0;
}
void fragment() {
	vec2 p = eye_uv - gaze;
	float r = length(p * vec2(1.62, 1.05));
	float aa = clamp(fwidth(r), 0.018, 0.45);
	float aperture = mix(0.31, 0.46, night) + 0.018 * cos(TIME * 1.8);
	float pupil = 1.0 - smoothstep(aperture - aa, aperture + aa, r);
	vec3 iris = dye * mix(1.6, 0.24, smoothstep(-0.64, 0.42, p.y));
	iris += (0.14 + dye) * (1.0 - smoothstep(0.07, 0.19, abs(r - 0.68))) * smoothstep(0.0, 0.52, -p.y);
	// Illuminate the lower iris and fade the radial fibres at distance.
	float angle = atan(p.y, p.x + 0.00001);
	float fibres = sin(angle * 21.0 + r * 4.0) * sin(angle * 9.0 - r * 2.0);
	iris *= 1.0 + 0.18 * fibres * (1.0 - smoothstep(0.05, 0.16, aa));
	iris += dye * 0.51 * (1.0 - smoothstep(0.0, 0.095, abs(r - 0.48))) * smoothstep(0.0, 0.5, -p.y);
	vec3 ink = vec3(0.014, 0.008, 0.041);
	iris = mix(iris, ink, max(pupil, smoothstep(0.77 - aa, 0.87 + aa, r)));
	vec3 white = mix(vec3(0.99, 0.95, 0.91), vec3(0.51, 0.5, 0.71), smoothstep(0.1, 0.6, p.y));
	vec3 col = mix(iris, white, smoothstep(0.94 - aa, 0.94 + aa, r));
	float gleam = 1.0 - smoothstep(0.13, 0.16 + aa, length(p - vec2(-0.19, 0.34)));
	gleam += 1.0 - smoothstep(0.05, 0.08 + aa, length(p - vec2(0.28, -0.38)));
	// A soft window reflection slides over the cornea as the gaze moves.
	vec2 reflected = eye_uv - 0.35 * gaze;
	float arc = abs(reflected.y - 0.22 + 0.54 * reflected.x * reflected.x);
	col += vec3(0.21, 0.31, 0.40) * (1.0 - smoothstep(0.02, 0.09 + aa, arc))
		* (1.0 - smoothstep(0.38, 0.59, abs(reflected.x))) * (1.0 - aa * 2.0);
	float recess = smoothstep(0.42, 1.0, length(eye_uv));
	col *= mix(vec3(1.0), vec3(0.78, 0.65, 0.71), recess * 0.72);
	col *= 1.0 - smoothstep(0.22, 0.82, eye_uv.y) * 0.35;
	ALBEDO = col * 0.7;
	EMISSION = col * 0.26 + vec3(gleam * 1.35);
	SPECULAR = 0.0;
}
"""


static func _eye_material(id: int) -> ShaderMaterial:
	var dyes := [Color("d88028"), Color("3675df"), Color("239972"), Color("975ad8"), Color("dcaa2c")]
	var index := posmod(id, dyes.size())
	var key := "iris_%d" % index
	if not Mat._cache.has(key):
		if not Mat._cache.has("eye_shader"):
			var shader := Shader.new()
			shader.code = EYE_SHADER
			Mat._cache["eye_shader"] = shader
		var mat := ShaderMaterial.new()
		mat.shader = Mat._cache["eye_shader"]
		mat.set_shader_parameter("dye", dyes[index])
		Mat._cache[key] = mat
	return Mat._cache[key]


# The three shared meshes carry the material codes in vertex alpha.
# Supply raw sRGB components, matching the detailed rig's vertex colors.
func _palette(mesh: MeshInstance3D, fabric: Color, accent: Color) -> void:
	mesh.set_instance_shader_parameter("far_fabric", Vector4(fabric.r, fabric.g, fabric.b, 1.0))
	mesh.set_instance_shader_parameter("far_accent", Vector3(accent.r, accent.g, accent.b))


## Five meshes keep the same dyes, stride, equipment and guard at a distance.
func _silhouette(cloth: Color, pants: Color, skin: Color, hair: Color, boot: Color) -> void:
	var look := Mat.person()
	var torso := Mat.add_mesh(roll_body, Mat.loft("silhouette_body", [
		[Vector3.UP * 0.78, 0.17, 0.12, cloth], [Vector3.UP * 1.03, 0.14, 0.10, cloth],
		[Vector3.UP * 1.36, 0.21, 0.13, cloth], [Vector3.UP * 1.47, 0.16, 0.11, cloth],
		[Vector3.UP * 1.52, 0.07, 0.07, skin], [Vector3.UP * 1.57, 0.10, 0.11, skin],
		[Vector3.UP * 1.72, 0.14, 0.14, skin], [Vector3.UP * 1.74, 0.15, 0.15, hair],
		[Vector3.UP * 1.83, 0.13, 0.13, hair], [Vector3.UP * 1.88, 0.04, 0.04, hair],
	], 8, false), look, Vector3.ZERO)
	_palette(torso, cloth, skin)
	torso.set_instance_shader_parameter("far_hair", Vector3(hair.r, hair.g, hair.b))
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.09 * side, 0.86, 0)
		roll_body.add_child(leg)
		legs.append(leg)
		var shin := Mat.add_mesh(leg, Mat.loft("silhouette_leg", [
			[Vector3(0, -0.85, -0.05), 0.063, 0.12, boot], [Vector3.DOWN * 0.74, 0.056, 0.065, boot],
			[Vector3.DOWN * 0.55, 0.063, 0.07, boot], [Vector3.DOWN * 0.5, 0.067, 0.075, pants],
			[Vector3.ZERO, 0.084, 0.09, pants],
		], 6, false), look, Vector3.ZERO)
		_palette(shin, pants, boot)
		var arm := Node3D.new()
		arm.position = Vector3(0.207 * side, 1.41, 0)
		roll_body.add_child(arm)
		arms.append(arm)
		var sleeve := Mat.add_mesh(arm, Mat.loft("silhouette_arm", [
			[Vector3.DOWN * 0.69, 0.04, 0.05, skin], [Vector3.DOWN * 0.55, 0.045, 0.05, skin],
			[Vector3.DOWN * 0.51, 0.06, 0.06, cloth], [Vector3.ZERO, 0.073, 0.08, cloth],
			[Vector3.UP * 0.055, 0.047, 0.05, cloth],
		], 6, false), look, Vector3.ZERO)
		_palette(sleeve, cloth, skin)
	hand = Node3D.new()
	hand.position = Vector3.DOWN * 0.61
	arms[1].add_child(hand)


## Replace only the visual rig. Keep collision, labels, interpolation and held gear.
func detail() -> void:
	if compact_id != 0:
		_swap_rig(compact_id, false)


func simplify() -> void:
	if not quiet and not own and compact_id == 0:
		_swap_rig(nearby_entry[0], true)


func _swap_rig(id: int, compact: bool) -> void:
	compact_id = id if compact else 0
	var old := roll_body
	knees.clear()
	elbows.clear()
	eyes.clear()
	head = null
	head_mesh = null
	heading_known = false
	turn_weight = 0.0
	trail = Vector2.ZERO
	glance = Vector2.ZERO
	cloak = null
	features = null
	arms.clear()
	legs.clear()
	roll_body = Node3D.new()
	_dress(id)
	add_child(roll_body)
	roll_body.transform = old.transform
	if tool != null:
		tool.reparent(hand, false)
	if offhand != null:
		offhand.reparent(arms[0] if compact else elbows[0], false)
		offhand.position = hand.position
	armor_parts.clear()
	old.free()
	_build_outfit()


func dress_gear(look: Dictionary) -> void:
	if quiet or look == outfit:
		return
	var rebuild: bool = outfit.get("hair", 0) != look.get("hair", 0) or outfit.get("pigment", 0) != look.get("pigment", 0)
	outfit = look
	if label != null:
		set_player_name(display_name)
	if rebuild and compact_id == 0:
		_swap_rig(nearby_entry[0], false)
		return
	for part in armor_parts:
		part.queue_free()
	armor_parts.clear()
	_build_outfit()


# One cached vertex-coloured shell per moving joint. Distant silhouettes
# wear just the cuirass until detail() replaces the rig.
func _plate(parent: Node3D, key: String, rings: Array) -> void:
	armor_parts.append(Mat.add_mesh(parent, Mat.loft("kit_" + key, rings, 12), Mat.person(), Vector3.ZERO))


func _build_outfit() -> void:
	if cloak != null:
		var shade: int = outfit.get("dye", 0)
		cloak.set_instance_shader_parameter("cloth_dye", Color(Catalog.DYES[shade]) if shade > 0 else original_dye)
	if outfit.is_empty():
		return
	var dye: int = outfit.get("dye", 0)
	var trim := Color(Catalog.DYES[dye])
	for slot in Catalog.SLOTS:
		if not outfit.has(slot) or (compact_id != 0 and slot != "armor"):
			continue
		var item: String = outfit.get("skin", outfit[slot]) if slot == "armor" else outfit[slot]
		var info: Dictionary = Items.ITEMS[item]
		var metal: Color = [Color.WHITE, Color("955e42"), Color("ce7951"), Color("9faacc"), Color("535db2"), Color("b898df")][info.tier]
		var edge := Color("ffcf79") if info.get("grade", 0) == 2 else trim.lightened(0.2)
		var key := item + str(dye)
		match slot:
			"armor":
				_plate(roll_body, key, [
					[Vector3(0,0.98,0),0.16,0.13,edge], [Vector3(0,1.01,0),0.16,0.13,trim],
					[Vector3(0,1.18,0),0.169,0.13,metal.darkened(0.35)],
					[Vector3(0,1.34,-0.01),0.19,0.15,metal], [Vector3(0,1.42,0),0.193,0.137,metal],
					[Vector3(0,1.46,0),0.17,0.121,edge], [Vector3(0,1.51,0),0.09,0.08,trim]])
			"helmet":
				_plate(head, key, [
					[Vector3(0,0.155,0),0.151,0.153,edge], [Vector3(0,0.18,0),0.158,0.16,trim],
					[Vector3(0,0.21,0),0.154,0.155,metal], [Vector3(0,0.286,0),0.108,0.116,metal],
					[Vector3(0,0.312,0),0.022,0.027,edge]])
			"boots", "gloves":
				var boot: bool = slot == "boots"
				var width := 0.065 if boot else 0.047
				for joint in (knees if boot else elbows):
					_plate(joint, key, [
						[Vector3.DOWN*0.12,width,width,trim], [Vector3.DOWN*0.14,width*1.07,width*1.08,edge],
						[Vector3.DOWN*0.21,width,width*1.12,metal], [Vector3.DOWN*0.27,width*0.94,width,metal.darkened(0.25)],
						[Vector3.DOWN*0.29,width,width,edge]])
			"accessory":
				_plate(roll_body, key, [
					[Vector3(0,1.29,-0.165),0.005,0.005,edge], [Vector3(0,1.35,-0.172),0.039,0.022,metal],
					[Vector3(0,1.391,-0.166),0.01,0.01,edge]])


func _dress(id: int) -> void:
	# Each player gets their own clothes, hair, and skin, with dyes inspired
	# by the island's flowers, sea glass and mineral pigments.
	var pick := RandomNumberGenerator.new()
	pick.seed = hash("person %d" % id)
	var dyes: Array = [
		Color("206a86"), Color("643d72"), Color("287763"), Color("364c83"), Color("ad4050"),
		Color("cd803d"), Color("785598"), Color("eedec1"), Color("207e88"), Color("9f5244")
	]
	var shirt: Color = _vary(dyes[(id + pick.randi_range(0, 3)) % dyes.size()], pick, 0.035)
	var trousers: Color = _vary([Color(0.24, 0.22, 0.2), Color(0.33, 0.27, 0.2), Color(0.3, 0.3, 0.27), Color(0.2, 0.22, 0.26), Color(0.4, 0.35, 0.27)][pick.randi_range(0, 4)], pick, 0.04)
	var tone: float = pick.randf()
	var skin: Color = Color(0.93, 0.76, 0.64).lerp(Color(0.72, 0.52, 0.38), clampf(tone * 1.6, 0.0, 1.0)).lerp(Color(0.38, 0.25, 0.17), clampf(tone * 1.6 - 0.6, 0.0, 1.0))
	var hair: Color = [Color("262036"), Color("563341"), Color("996347"), Color("e6b467"), Color("c95839"), Color("c6d6eb")][pick.randi_range(0, 5)]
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
	if style != 3 and posmod(id, 5) == 1:
		style = 4
	if style != 3 and posmod(id, 7) == 2:
		style = 5
	# Preserve the shaved, knotted and high-tail silhouettes. Use the
	# character seed without consuming extra outfit random numbers.
	if style < 3:
		match posmod(id, 6):
			0: style = 6
			3: style = 7
	var beard: bool = pick.randf() < 0.2 and style != 5
	if outfit.get("hair", 0) > 0:
		style = outfit.hair - 1
	if outfit.get("pigment", 0) > 0:
		hair = Color(Ascension.PIGMENTS[outfit.pigment - 1])
	hair_style = style
	var lip: Color = skin.lerp(Color(0.31, 0.08, 0.13), 0.68)

	shirt = _stuff(shirt, Mat.PERSON_CLOTH)
	trousers = _stuff(trousers, Mat.PERSON_CLOTH)
	leather = _stuff(leather, Mat.PERSON_LEATHER)
	boot = _stuff(boot, Mat.PERSON_LEATHER)
	skin = _stuff(skin, Mat.PERSON_SKIN)
	lip = _stuff(lip, Mat.PERSON_SKIN)
	hair = _stuff(hair, Mat.PERSON_HAIR)
	var look: Material = Mat.person()
	var key := "person_%d" % id
	blink_period = 3.1 + posmod(id, 13) * 0.13
	blink_in = 1.0 + posmod(id, 19) * 0.14

	if compact_id != 0:
		_silhouette(shirt, trousers, skin, hair, boot)
		return

	var skin_roll_body := Mat.LoftBatch.new()
	var skin_head := Mat.LoftBatch.new()
	# Hips and seat, under the shirt.
	skin_roll_body.add([
		[Vector3(0.0, 0.8, 0.0), 0.135, 0.1, trousers],
		[Vector3(0.0, 0.88, 0.005), 0.1404, 0.104, trousers],
		[Vector3(0.0, 0.98, 0.0), 0.1305, 0.095, trousers],
	])
	# The shirt hangs to below the belt and is drawn in at the waist; the
	# chest is deeper than the back, and the shoulders fall away to the arms.
	skin_roll_body.add([
		[Vector3(0.0, 0.8, 0.002), 0.1584, 0.12, shirt],
		[Vector3(0.0, 0.9, 0.0), 0.1494, 0.11, shirt],
		[Vector3(0.0, 1.02, 0.0), 0.1368, 0.098, shirt],
		[Vector3(0.0, 1.16, -0.004), 0.1494, 0.108, shirt],
		[Vector3(0.0, 1.29, -0.01), 0.1638, 0.118, shirt],
		[Vector3(0.0, 1.38, -0.004), 0.1764, 0.11, shirt],
		[Vector3(0.0, 1.44, 0.004), 0.153, 0.096, shirt],
		[Vector3(0.0, 1.49, 0.008), 0.117, 0.084, shirt],
		[Vector3(0.0, 1.535, 0.01), 0.0738, 0.072, shirt],
		[Vector3(0.0, 1.565, 0.012), 0.0621, 0.067, shirt],
	])
	if jerkin:
		# A sleeveless leather jerkin over the shirt.
		skin_roll_body.add([
			[Vector3(0.0, 0.86, 0.002), 0.1584, 0.12, leather],
			[Vector3(0.0, 1.02, 0.0), 0.1422, 0.104, leather],
			[Vector3(0.0, 1.16, -0.004), 0.1548, 0.114, leather],
			[Vector3(0.0, 1.29, -0.01), 0.1692, 0.124, leather],
			[Vector3(0.0, 1.38, -0.004), 0.1782, 0.116, leather],
			[Vector3(0.0, 1.44, 0.004), 0.1512, 0.098, leather],
			[Vector3(0.0, 1.48, 0.008), 0.081, 0.075, leather],
		])
	# A folded travelling mantle with a woven border. All the coloured
	# bands share a single mesh and follow the torso during animation.
	var braid := _stuff(Color("ffcb71"), Mat.PERSON_CLOTH)
	var lining := _stuff(Color("fff1cb"), Mat.PERSON_CLOTH)
	var mantle := _stuff(shirt.darkened(0.36), Mat.PERSON_CLOTH)
	# Two flared coat panels leave a gap for a full stride. The raised
	# seam, the lining and the hip pouch join the torso in one draw.
	Mat.add_mesh(roll_body, _coat_panels(shirt, mantle, braid, id), look, Vector3.ZERO)
	skin_roll_body.add([
		[Vector3(-0.129, 0.791, -0.094), 0.047, 0.029, boot],
		[Vector3(-0.13, 0.806, -0.095), 0.06, 0.036, leather],
		[Vector3(-0.13, 0.871, -0.095), 0.058, 0.034, leather],
		[Vector3(-0.13, 0.878, -0.095), 0.06, 0.041, braid],
		[Vector3(-0.13, 0.89, -0.095), 0.061, 0.041, boot],
		[Vector3(-0.13, 0.933, -0.095), 0.054, 0.032, leather],
	], 10)
	skin_roll_body.add([
		[Vector3(0, 1.354, 0), 0.196, 0.132, mantle],
		[Vector3(0, 1.365, 0), 0.201, 0.135, braid],
		[Vector3(0, 1.377, 0), 0.204, 0.135, braid],
		[Vector3(0, 1.389, 0), 0.206, 0.134, mantle],
		[Vector3(0, 1.43, 0), 0.208, 0.128, mantle],
		[Vector3(0, 1.49, 0), 0.155, 0.106, shirt],
		[Vector3(0, 1.504, 0), 0.126, 0.103, mantle],
		[Vector3(0, 1.508, 0), 0.117, 0.097, mantle],
		[Vector3(0, 1.51, 0), 0.115, 0.098, braid],
		[Vector3(0, 1.514, 0), 0.119, 0.101, braid],
		[Vector3(0, 1.516, 0), 0.119, 0.101, lining],
		[Vector3(0, 1.524, 0), 0.122, 0.104, lining],
		[Vector3(0, 1.527, 0), 0.12, 0.10, mantle],
		[Vector3(0, 1.538, 0), 0.116, 0.099, mantle],
		[Vector3(0, 1.542, 0), 0.113, 0.094, braid],
		[Vector3(0, 1.545, 0), 0.112, 0.094, braid],
		[Vector3(0, 1.548, 0), 0.107, 0.091, shirt],
		[Vector3(0, 1.558, 0), 0.101, 0.088, shirt],
		[Vector3(0, 1.57, 0), 0.092, 0.084, mantle],
		[Vector3(0, 1.58, 0), 0.065, 0.064, braid],
	])
	# Scalloped double piping follows the curve of the mantle out to
	# each shoulder. The inset folds sit just below the collar.
	for side in [-1.0, 1.0]:
		for row in 2:
			var cord: Array = []
			for j in 11:
				var u := j * 0.1
				var angle := u * 1.18
				var y := 1.435 + 0.018 * row - 0.041 * sin(PI * u)
				var stitch := 0.0035 if row == 0 else 0.0023
				cord.append([Vector3(side * (0.207 - 0.013 * pow(u, 6.0)) * sin(angle), y, -0.136 * cos(angle)), stitch, stitch, braid if row == 0 else lining])
			skin_roll_body.add(cord, 5, false)
		# A folded lapel from the standing collar to the central clasp.
		skin_roll_body.add([
			[Vector3(side * 0.078, 1.526, -0.078), 0.008, 0.006, mantle],
			[Vector3(side * 0.064, 1.498, -0.099), 0.021, 0.008, shirt],
			[Vector3(side * 0.035, 1.466, -0.124), 0.017, 0.009, shirt],
			[Vector3(side * 0.01, 1.44, -0.136), 0.008, 0.005, braid],
		], 7)
	# Gold seams from the brooch to the belt.
	for side in [-1, 1]:
		skin_roll_body.add([
			[Vector3(0.025 * side, 0.97, -0.109), 0.008, 0.005, braid],
			[Vector3(0.055 * side, 1.08, -0.106), 0.005, 0.006, braid],
			[Vector3(0.067 * side, 1.23, -0.116), 0.006, 0.006, braid],
			[Vector3(0.032 * side, 1.31, -0.13), 0.006, 0.006, braid],
			[Vector3(0, 1.36, -0.133), 0.005, 0.005, braid],
		], 6)
	_add_cloak(shirt, id)
	var clasp := Vector3(0, 1.439, -0.13)
	var tilt := Vector3(-0.34, 0, PI / 4)
	Mat.add_mesh(roll_body, Mat.box(Vector3(0.072, 0.072, 0.014)), Mat.make(Color("ffc067"), 0.32), clasp, Vector3.ONE, tilt)
	Mat.add_mesh(roll_body, Mat.box(Vector3(0.046, 0.046, 0.016)), Mat.glowing(Color("36dcca"), 0.48), clasp + Vector3.FORWARD * 0.009, Vector3.ONE, tilt)
	# A belt of leather with a buckle.
	skin_roll_body.add([
		[Vector3(0.0, 0.925, 0.0), 0.1539, 0.115, leather],
		[Vector3(0.0, 0.95, 0.0), 0.1548, 0.116, leather],
		[Vector3(0.0, 0.975, 0.0), 0.1521, 0.113, leather],
	])
	Mat.add_mesh(roll_body, Mat.box(Vector3(0.05, 0.04, 0.012)), Mat.make(Color(0.96, 0.68, 0.29), 0.35), Vector3(0.0, 0.95, -0.117))
	# The neck, and the head, drawn as in a 3D anime: a slim neck, and a
	# large round head with a small pointed chin, so the face is mostly
	# eyes. Drawn at life size it runs from the chin at 1.62 m to the crown
	# at 1.92 m; it is then scaled up about the neck (HEAD_SCALE).
	skin_roll_body.add([
		[Vector3(0.0, 1.5, 0.012), 0.056, 0.058, skin],
		[Vector3(0.0, 1.6, 0.016), 0.043, 0.046, skin],
		[Vector3(0.0, 1.67, 0.022), 0.045, 0.048, skin],
	], 10)
	# The head is drawn larger than life, as an anime draws it, swelling
	# out from the top of the neck.
	head = Node3D.new()
	breath = posmod(id, 17) * TAU / 17.0
	head.position = Vector3(0.0, HEAD_PIVOT, 0.0)
	head.scale = Vector3.ONE * HEAD_SCALE
	roll_body.add_child(head)
	var at := Vector3(0.0, -HEAD_PIVOT, 0.0)
	skin_head.add([
		[Vector3(0.0, 1.616, -0.063), 0.014, 0.014, skin],
		[Vector3(0.0, 1.626, -0.058), 0.034, 0.034, skin],
		[Vector3(0.0, 1.644, -0.044), 0.055, 0.055, skin],
		[Vector3(0.0, 1.669, -0.029), 0.073, 0.077, skin],
		[Vector3(0.0, 1.693, -0.018), 0.084, 0.089, skin],
		[Vector3(0.0, 1.716, -0.01), 0.092, 0.098, skin],
		[Vector3(0.0, 1.76, 0.0), 0.094, 0.106, skin],
		[Vector3(0.0, 1.81, 0.006), 0.089, 0.105, skin],
		[Vector3(0.0, 1.86, 0.008), 0.074, 0.09, skin],
		[Vector3(0.0, 1.9, 0.008), 0.044, 0.054, skin],
		[Vector3(0.0, 1.918, 0.008), 0.012, 0.016, skin],
	], 24)
	# Hair in locks, as an anime draws it; a shaved head has none.
	if style != 3:
		_hair(skin_head, style, hair, pick)
	if beard:
		skin_head.add([
			[Vector3(0.0, 1.612, -0.066), 0.03, 0.026, hair],
			[Vector3(0.0, 1.64, -0.048), 0.064, 0.06, hair],
			[Vector3(0.0, 1.675, -0.024), 0.084, 0.089, hair],
			[Vector3(0.0, 1.692, -0.015), 0.089, 0.098, hair],
		], 16)
	# A small nose and mouth, low on the face.
	skin_head.add([
		[Vector3(0.0, 1.733, -0.103), 0.004, 0.003, skin],
		[Vector3(0.0, 1.714, -0.106), 0.005, 0.005, skin],
		[Vector3(0.0, 1.706, -0.109), 0.006, 0.006, skin],
		[Vector3(0.0, 1.701, -0.106), 0.007, 0.004, skin],
		[Vector3(0.0, 1.699, -0.104), 0.003, 0.002, skin],
	], 12)
	# Taper the wings of the nose into the cheeks.
	for side in [-1.0, 1.0]:
		skin_head.add([
			[Vector3(0.003*side,1.705,-0.109),0.002,0.003,skin],
			[Vector3(0.007*side,1.702,-0.107),0.003,0.004,skin],
			[Vector3(0.011*side,1.701,-0.104),0.001,0.001,skin],
		], 6)
	var lips: float = -0.109 if beard else -0.101
	var face := Mat.LoftBatch.new()
	face.add([
		[Vector3(-0.014, 1.672, lips + 0.003), 0.0007, 0.001, lip],
		[Vector3(-0.007, 1.669, lips + 0.001), 0.002, 0.003, lip],
		[Vector3(0.0, 1.668, lips), 0.002, 0.003, lip],
		[Vector3(0.007, 1.669, lips + 0.001), 0.002, 0.003, lip],
		[Vector3(0.014, 1.672, lips + 0.003), 0.0007, 0.001, lip],
	], 6)
	# Big eyes: a tall iris in a clear colour with a dark pupil, a heavy
	# line of lashes over it that flicks out at the corner, and sparks of
	# light, a big one high and a small one low.
	var eye := _eye_material(id)
	var lash: Color = _stuff(Color(hair.r, hair.g, hair.b).darkened(0.55), Mat.PERSON_HAIR)
	for side in [-1.0, 1.0]:
		var turn := Vector3(0.0, -0.42 * side, 0.0)
		_ear(skin_head, skin, side)
		eyes.append(Mat.add_mesh(head, Mat.sphere(), eye, at + Vector3(0.036 * side, 1.744, -0.099), Vector3(0.044, 0.034, 0.012), turn))
		face.add([
			[Vector3(0.012 * side, 1.756, -0.104), 0.003, 0.003, lash],
			[Vector3(0.034 * side, 1.762, -0.103), 0.0045, 0.004, lash],
			[Vector3(0.054 * side, 1.757, -0.094), 0.004, 0.0035, lash],
			[Vector3(0.061 * side, 1.753, -0.088), 0.0027, 0.0021, lash],
			[Vector3(0.067 * side, 1.755, -0.081), 0.0006, 0.0007, lash],
		], 6)
		# Tapered outer lid and lashes stay in the existing animated surface.
		var rim := lip.lerp(lash, 0.32)
		face.add([
			[Vector3(0.031 * side, 1.727, -0.102), 0.0003, 0.0004, rim],
			[Vector3(0.046 * side, 1.729, -0.096), 0.0009, 0.001, rim],
			[Vector3(0.055 * side, 1.736, -0.091), 0.001, 0.001, rim],
			[Vector3(0.058 * side, 1.743, -0.088), 0.0003, 0.0003, rim],
		], 5)
		face.add([
			[Vector3(0.052 * side, 1.757, -0.095), 0.0015, 0.0015, lash],
			[Vector3(0.059 * side, 1.758, -0.091), 0.001, 0.001, lash],
			[Vector3(0.063 * side, 1.762, -0.087), 0.0002, 0.0002, lash],
		], 5)
		face.add([
			[Vector3(0.016 * side, 1.781, -0.106), 0.0025, 0.0025, hair],
			[Vector3(0.036 * side, 1.787, -0.103), 0.004, 0.0035, hair],
			[Vector3(0.056 * side, 1.783, -0.093), 0.002, 0.0017, hair],
			[Vector3(0.062 * side, 1.779, -0.087), 0.0004, 0.0006, hair],
		], 6)

		# Arms: an upper arm from the shoulder, and a forearm and hand that
		# bend at the elbow.
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.178 * side, 1.4, 0.006)
		shoulder.rotation.z = 0.07 * side
		roll_body.add_child(shoulder)
		Mat.add_mesh(shoulder, Mat.loft(key + "_upper_arm", [
			[Vector3(0.0, 0.0, 0.0), 0.048, 0.055, mantle],
			[Vector3(0, -0.047, 0), 0.062, 0.065, mantle],
			[Vector3(0, -0.076, 0), 0.064, 0.068, braid],
			[Vector3(0, -0.087, 0), 0.063, 0.065, braid],
			[Vector3(0, -0.10, 0), 0.047, 0.053, shirt],
			[Vector3(0.0, -0.2, 0.0), 0.0414, 0.044, shirt],
			[Vector3(0.0, -0.3, 0.0), 0.037, 0.0396, shirt],
		], 10), look, Vector3.ZERO)
		var skin_elbow := Mat.LoftBatch.new()
		var elbow := Node3D.new()
		elbow.position = Vector3(0.0, -0.3, 0.0)
		shoulder.add_child(elbow)
		var cuff: Color = shirt if long_sleeves else skin
		skin_elbow.add([
			[Vector3(0.0, 0.02, 0.0), 0.0378, 0.0405, shirt],
			[Vector3(0.0, -0.05, -0.004), 0.0387, 0.0414, cuff if not long_sleeves else shirt],
			[Vector3(0, -0.095, 0), 0.035, 0.036, cuff],
			[Vector3(0, -0.11, 0), 0.04, 0.04, braid],
			[Vector3(0, -0.12, 0), 0.04, 0.04, leather],
			[Vector3(0.0, -0.16, 0.0), 0.035, 0.035, leather],
			[Vector3(0, -0.196, 0), 0.031, 0.03, leather],
			[Vector3(0, -0.203, 0), 0.032, 0.031, braid],
			[Vector3(0, -0.213, 0), 0.032, 0.031, braid],
			[Vector3(0, -0.222, 0), 0.029, 0.027, leather],
			[Vector3(0.0, -0.235, 0.0), 0.0255, 0.0229, skin],
		], 10)
		if not long_sleeves:
			# Sleeves rolled to the elbow.
			skin_elbow.add([
				[Vector3(0.0, 0.01, 0.0), 0.0431, 0.0458, shirt],
				[Vector3(0.0, -0.035, 0.0), 0.044, 0.0466, shirt],
			], 10)
		# A hand with the thumb forward.
		skin_elbow.add([
			[Vector3(0.0, -0.235, 0.0), 0.02, 0.027, skin],
			[Vector3(-0.002 * side, -0.26, -0.003), 0.021, 0.034, skin],
			[Vector3(-0.002 * side, -0.28, -0.004), 0.019, 0.04, skin],
			[Vector3(0.0, -0.303, -0.002), 0.016, 0.037, skin],
		], 9)
		# Stagger the fingertips and curl them slightly toward the palm.
		for finger in 4:
			var z := -0.028 + finger * 0.017
			# A warm pad across each knuckle, batched into the forearm.
			skin_elbow.add([
				[Vector3(0.008*side,-0.286,z),0.008,0.008,skin],
				[Vector3(0.011*side,-0.297,z),0.009,0.009,skin],
				[Vector3(0.006*side,-0.308,z),0.006,0.007,skin],
			], 6)
			var end: float = [-0.353, -0.361, -0.355, -0.342][finger]
			skin_elbow.add([
				[Vector3(0, -0.295, z), 0.013, 0.01, skin],
				[Vector3(0.002 * side, -0.318, z), 0.009, 0.008, skin],
				[Vector3(-0.002 * side, lerpf(-0.318, end, 0.36), z), 0.0095, 0.0085, skin],
				[Vector3(-0.009 * side, end + 0.008, z), 0.008, 0.008, skin],
				[Vector3(-0.014 * side, end, z), 0.005, 0.006, skin],
			], 6)
		skin_elbow.add([
			[Vector3(0, -0.226, 0), 0.031, 0.034, leather],
			[Vector3(0, -0.237, 0), 0.031, 0.034, braid],
			[Vector3(0, -0.245, 0), 0.028, 0.03, leather],
		], 9)
		skin_elbow.add([
			[Vector3(-0.005 * side, -0.253, -0.017), 0.011, 0.012, skin],
			[Vector3(-0.012 * side, -0.271, -0.026), 0.015, 0.016, skin],
			[Vector3(-0.017 * side, -0.29, -0.039), 0.01, 0.011, skin],
			[Vector3(-0.021 * side, -0.303, -0.04), 0.009, 0.009, skin],
			[Vector3(-0.022 * side, -0.31, -0.036), 0.005, 0.006, skin],
		], 7)
		arms.append(shoulder)
		Mat.add_mesh(elbow, skin_elbow.commit(), look, Vector3.ZERO)
		elbows.append(elbow)

		# Legs: thigh from the hip, and shin and boot that bend at the knee.
		var hip := Node3D.new()
		hip.position = Vector3(0.088 * side, 0.92, 0.0)
		roll_body.add_child(hip)
		Mat.add_mesh(hip, Mat.loft(key + "_thigh", [
			[Vector3(0.0, 0.04, 0.0), 0.0756, 0.0828, trousers],
			[Vector3(0.0, -0.18, -0.006), 0.069, 0.076, trousers],
			[Vector3(0, -0.295, -0.005), 0.062, 0.069, trousers],
			[Vector3(0.0, -0.36, 0.0), 0.0522, 0.0558, trousers],
			[Vector3(0.0, -0.44, 0.0), 0.052, 0.056, trousers],
		], 10), look, Vector3.ZERO)
		var skin_knee := Mat.LoftBatch.new()
		var knee := Node3D.new()
		knee.position = Vector3(0.0, -0.43, 0.0)
		hip.add_child(knee)
		skin_knee.add([
			[Vector3(0.0, 0.02, -0.004), 0.0497, 0.0534, trousers],
			[Vector3(0, -0.055, 0.004), 0.05, 0.053, trousers],
			[Vector3(0, -0.125, 0.012), 0.057, 0.061, trousers],
			[Vector3(0, -0.19, 0.009), 0.051, 0.054, trousers],
			[Vector3(0.0, -0.26, 0.0), 0.0386, 0.0414, trousers],
		], 10)
		# A boot: a turned-down cuff, the ankle, and a foot with a heel and toe.
		skin_knee.add([
			[Vector3(0.0, -0.2, 0.004), 0.058, 0.066, leather],
			[Vector3(0, -0.215, 0.004), 0.059, 0.066, braid],
			[Vector3(0, -0.225, 0.004), 0.059, 0.066, leather],
			[Vector3(0.0, -0.245, 0.004), 0.054, 0.058, boot],
			[Vector3(0.0, -0.33, 0.0), 0.043, 0.048, boot],
			[Vector3(0, -0.38, 0), 0.044, 0.051, leather],
			[Vector3(0.0, -0.42, -0.004), 0.045, 0.054, boot],
		], 10)
		skin_knee.add([
			[Vector3(0.0, -0.445, 0.04), 0.04, 0.035, boot],
			[Vector3(0.0, -0.455, -0.02), 0.046, 0.04, boot],
			[Vector3(0.0, -0.47, -0.09), 0.047, 0.028, boot],
			[Vector3(0.0, -0.475, -0.135), 0.034, 0.02, boot],
		], 10)
		# A raised heel and a slim welt under the toe.
		skin_knee.add([
			[Vector3(0, -0.477, 0.064), 0.035, 0.013, leather],
			[Vector3(0, -0.477, 0.022), 0.046, 0.014, leather],
			[Vector3(0, -0.471, -0.038), 0.045, 0.009, leather],
			[Vector3(0, -0.481, -0.1), 0.05, 0.011, leather],
			[Vector3(0, -0.48, -0.148), 0.028, 0.01, leather],
		], 10)
		skin_knee.add([
			[Vector3(0, -0.353, 0), 0.045, 0.051, leather],
			[Vector3(0, -0.366, 0), 0.049, 0.057, braid],
			[Vector3(0, -0.379, 0), 0.046, 0.054, leather],
		], 10)
		# Cross-lacing over the instep.
		for row in 3:
			var y := -0.385 - row * 0.017
			for dir in [-1,1]:
				skin_knee.add([
					[Vector3(-0.029*dir,y,-0.043),0.003,0.003,braid],
					[Vector3(0,y-0.008,-0.06),0.003,0.003,braid],
					[Vector3(0.029*dir,y-0.016,-0.043),0.003,0.003,braid],
				], 5)
		legs.append(hip)
		Mat.add_mesh(knee, skin_knee.commit(), look, Vector3.ZERO)
		knees.append(knee)
	# Both brows, lashes and the lip line share one deformable mesh per face.
	if not Mat._cache.has("expression_ink"):
		var ink := ShaderMaterial.new()
		ink.shader = Shader.new()
		ink.shader.code = EXPRESSION_SHADER
		Mat._cache["expression_ink"] = ink
	features = Mat.add_mesh(head, face.commit(), Mat._cache["expression_ink"], at)
	# The head already casts a shadow over these small surface details.
	features.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for iris in eyes:
		iris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand = Node3D.new()
	hand.position = Vector3(0.0, -0.3, -0.02)
	elbows[1].add_child(hand)
	Mat.add_mesh(roll_body, skin_roll_body.commit(), look, Vector3.ZERO)
	head_mesh = Mat.add_mesh(head, skin_head.commit(), look, at)


# The split follows the front of the thighs. Give the outer folds
# alternate depths so that the cel lighting picks out the pleats.
static func _coat_panels(dye: Color, shade: Color, trim: Color, id: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [0.0, 0.16, 0.77, 0.86, 0.9, 0.94, 1.0]
	var colors := [shade, dye, dye, shade, trim, trim, shade]
	for side in [-1, 1]:
		var points := PackedVector3Array()
		for t in rows:
			for i in 13:
				var a := lerpf(0.32 + t * 0.26, PI - 0.01, i / 12.0)
				var fold: float = sin(a * 12.0) * t * 0.009
				var drop: float = 0.22 + 0.055 * posmod(id,3) - 0.071 * cos(a)
				var x: float = side * sin(a) * (0.153 + t * 0.064 + fold)
				var z: float = -cos(a) * (0.12 + t * 0.069 + fold)
				points.append(Vector3(x, 0.941 - drop * t, z))
		for j in rows.size() - 1:
			for i in 12:
				var k := 13 * j + i
				# The split lining is visible from both sides.
				for n in [0,1,13,1,14,13,0,13,1,1,13,14]:
					st.set_color(colors[j + (1 if n >= 13 else 0)])
					st.add_vertex(points[k + n])
	st.generate_normals()
	st.index()
	return st.commit()


const EXPRESSION_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
instance uniform vec4 expression = vec4(0.0);
varying float mouth_height;
void vertex() {
	float jaw = expression.x;
	float focus = expression.y;
	float lift = expression.z;
	mouth_height = -1.0;
	float lid_arc = clamp(abs(abs(VERTEX.x) - 0.036) / 0.026, 0.0, 1.0);
	float shut = 1.737 + 0.005 * lid_arc * lid_arc;
	if (VERTEX.y < 1.70) {
		float corner = smoothstep(0.0, 0.014, abs(VERTEX.x));
		float lip_axis = 1.668 + 0.004 * corner * corner;
		mouth_height = clamp(0.5 + (VERTEX.y - lip_axis) / 0.004, 0.0, 1.0);
		VERTEX.y += (VERTEX.y - lip_axis) * 2.6 * jaw * (1.0 - 0.66 * corner);
		VERTEX.y -= 0.004 * jaw + 0.006 * focus * corner;
		VERTEX.x *= 1.13 - jaw * 0.27;
	} else if (VERTEX.y < 1.748) {
		float lower = mix(VERTEX.y, 1.744, focus * 0.24);
		VERTEX.y = mix(lower, shut, expression.w);
	} else if (VERTEX.y < 1.77) {
		float upper = VERTEX.y - focus * 0.004;
		VERTEX.y = mix(upper, shut + (VERTEX.y - 1.759) * 0.53, expression.w);
	} else {
		float inner = 1.0 - smoothstep(0.016, 0.055, abs(VERTEX.x));
		VERTEX.y += lift * (0.005 + 0.003 * inner) + focus * (0.004 - 0.016 * inner);
	}
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 0.44;
	if (mouth_height >= 0.0) {
		vec3 inside = mix(vec3(0.32, 0.064, 0.071), vec3(0.052, 0.008, 0.018), smoothstep(0.11, 0.45, mouth_height));
		inside = mix(inside, vec3(0.73, 0.57, 0.47), smoothstep(0.72, 0.95, mouth_height));
		ALBEDO = mix(ALBEDO, inside, smoothstep(0.18, 0.83, expression.x));
	}
}
"""


func speak_for(text: String) -> void:
	speech_left = clampf(text.length() * 0.055, 0.65, 4.0)
	syllable = 0.0


func _expression(delta: float) -> void:
	var talking := speech_left > 0.0
	if talking:
		speech_left = maxf(0.0, speech_left - delta)
		syllable += delta
	var intent := swing_time > 0.0 or wind_time > 0.0 or guard_time > 0.0
	var settle := 1.0 - exp(-18.0 * delta)
	focus = lerpf(focus, 1.0 if intent else 0.0, settle)
	var opening := 0.5 + 0.44 * sin(syllable * 27.0) + 0.19 * sin(syllable * 13.0)
	jaw = lerpf(jaw, clampf(opening, 0.0, 1.0) if talking else 0.0, settle)
	var lift := smoothstep(0.0, 0.18, speech_left) * (0.65 + 0.35 * cos(syllable * 6.0))
	var closed := _blink(delta)
	features.set_instance_shader_parameter("expression", Vector4(jaw, focus, lift, closed))
	# Hold a point of interest between quick glances. Turn toward the
	# new heading with the eyes first, then the head. Look up for holds.
	var look := Vector2(0.11 * tanh(9.0 * sin(breath * 2.0)), 0.045 * cos(breath * 3.0))
	look *= 1.0 - smoothstep(0.0, 0.45, stride_weight)
	look.x -= turn_weight * 0.22
	look.y += climb_weight * 0.17 - swim_weight * 0.05
	glance = glance.lerp(look * (1.0 - focus), 1.0 - exp(-30.0 * delta))
	for eye in eyes:
		eye.set_instance_shader_parameter("gaze", glance)


func _blink(delta: float) -> float:
	blink_in -= delta
	if blink_in <= 0.0:
		blink_in = blink_period
	var closed := smoothstep(0.0, 0.105, blink_in) * (1.0 - smoothstep(0.13, 0.2, blink_in))
	for i in eyes.size():
		if closed == 0.0 and focus < 0.001 and eyes[i].visible and is_equal_approx(eyes[i].scale.y, 0.034):
			continue
		eyes[i].visible = closed < 0.97
		eyes[i].scale.y = 0.034 * (1.0 - closed * 0.98) * (1.0 - focus * 0.24)
		eyes[i].position.y = 1.744 - HEAD_PIVOT - closed * 0.005
	return closed


# Shoulder seam pinned, flutter increasing towards the embroidered hem.
const CLOAK_SHADER := """
shader_type spatial;
render_mode cull_disabled;
instance uniform vec4 cloth_dye : source_color = vec4(0.2, 0.4, 0.6, 1.0);
instance uniform float offset_phase = 0.0;
#define TOON_RIM 0.25
#include "res://shaders/toon.gdshaderinc"
void vertex() {
	float u = UV.x * 2.0 - 1.0;
	float t = UV.y;
	float wave = TIME * 2.5 + offset_phase - t * 3.5;
	float fold = u * 8.0 + 0.48 * t * sin(wave);
	VERTEX.x = u * (0.14 + 0.061 * t) + 0.025 * t * t * sin(wave);
	VERTEX.y = -t * (0.72 - 0.105 * abs(u) + 0.02 * cos(u * 9.42));
	VERTEX.z = t * (0.13 + 0.033 * cos(fold) + 0.044 * t * sin(wave));
	NORMAL = normalize(vec3(t * 1.22 * sin(fold), 0.19, 1.0));
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 0.54, UV.y - 0.45);
	float rim = min(min(UV.x, 1.0 - UV.x) * 0.54, 1.0 - UV.y);
	float aa = clamp(fwidth(rim), 0.001, 0.015);
	float trim = 1.0 - smoothstep(0.005, 0.005 + aa, abs(rim - 0.027));
	float moon = (1.0 - smoothstep(0.107, 0.113, length(p))) * smoothstep(0.086, 0.092, length(p - vec2(0.04, -0.026)));
	vec2 gem = abs(p - vec2(0.05, -0.018));
	float ember = 1.0 - smoothstep(0.021, 0.026, gem.x + gem.y * 0.58);
	// Fine chevrons and a three-star constellation below the crest.
	float span = abs(UV.x - 0.5);
	float chevron = abs(UV.y - 0.81 + span * 0.27);
	trim = max(trim, (1.0 - smoothstep(0.003, 0.004 + aa, chevron)) * step(0.027,rim));
	vec2 star = vec2(abs(span - 0.19), abs(UV.y - 0.647));
	ember = max(ember, 1.0 - smoothstep(0.018,0.023,star.x + star.y * 0.85));
	ember = max(ember, 1.0 - smoothstep(0.038,0.044,span + abs(UV.y - 0.696)));
	vec3 dye = mix(cloth_dye.rgb, vec3(0.026,0.043,0.14), smoothstep(0.36,0.93,UV.y)*0.78);
	ALBEDO = mix(dye, vec3(1.0, 0.59, 0.14), max(trim, moon));
	float pulse = 0.82 + 0.27 * sin(TIME * 2.3 + offset_phase + UV.y * 13.0);
	EMISSION = vec3(0.08, 0.88, 0.73) * ember * pulse;
	ROUGHNESS = 0.92;
}
"""


func _add_cloak(dye: Color, id: int) -> void:
	if not Mat._cache.has("cloak_panel"):
		var panel := PlaneMesh.new()
		panel.orientation = PlaneMesh.FACE_Z
		panel.subdivide_width = 19
		panel.subdivide_depth = 11
		var shader := Shader.new()
		shader.code = CLOAK_SHADER
		var fabric := ShaderMaterial.new()
		fabric.shader = shader
		Mat._cache["cloak_panel"] = panel
		Mat._cache["cloak_fabric"] = fabric
	cloak = Mat.add_mesh(roll_body, Mat._cache["cloak_panel"], Mat._cache["cloak_fabric"], Vector3(0, 1.408, 0.116))
	original_dye = Color(dye.r, dye.g, dye.b)
	cloak.set_instance_shader_parameter("cloth_dye", original_dye)
	cloak.set_instance_shader_parameter("offset_phase", float(posmod(id, 31)))


## A colour a little lighter or darker, warmer or cooler, than `base`.
static func _vary(base: Color, pick: RandomNumberGenerator, amount: float) -> Color:
	return Color(clampf(base.r + pick.randf_range(-amount, amount), 0.0, 1.0), clampf(base.g + pick.randf_range(-amount, amount), 0.0, 1.0), clampf(base.b + pick.randf_range(-amount, amount), 0.0, 1.0))


## `color` marked as being made of `stuff`, for the person material.
static func _stuff(color: Color, stuff: float) -> Color:
	return Color(color.r, color.g, color.b, stuff)


## Hair as an anime draws it: a cap over the skull, and locks that fall
## from it in tapering ribbons, each bent a little outward. A fringe hangs
## over the brow to just above the eyes, locks fall in front of the ears,
## and more fall behind. `style` 0 is short and spiked at the crown, 1 has
## a long sweeping fringe, 2 falls past the shoulders, 4 is tied high and 5 has two coiled knots. All of it is one
## mesh, so a head of hair costs one draw.
static func _hair(batch: Mat.LoftBatch, style: int, color: Color, pick: RandomNumberGenerator) -> void:
	# The cap: an egg over the top and back of the skull, clear of the face.
	var cap: Array = []
	for i in 8:
		var t: float = PI * i / 7.0
		var y: float = 1.835 - cos(t) * 0.097
		cap.append([Vector3(0.0, y, 0.026), maxf(sin(t) * 0.099, 0.004), maxf(sin(t) * 0.116, 0.004), color])
	cap.reverse()
	batch.add(cap, 16)
	var locks: Array = []
	var long_fringe: bool = style == 1 or style == 4
	# The fringe, across the brow.
	for i in 9:
		var a: float = lerpf(-1.0, 1.0, i / 8.0) + pick.randf_range(-0.05, 0.05)
		var drop: float = (0.06 if long_fringe else 0.0) * (1.0 - absf(a)) + pick.randf_range(0.0, 0.012)
		# A parted fringe leaves room for the animated eyes. Tuck the
		# longer central strand against the nose instead of across an iris.
		var sweep := (0.016 if long_fringe else 0.005) * (1.0 - absf(a))
		drop += 0.006 * sin(2.7 * i + style)
		var root := Vector3(sin(a) * 0.07, 1.885, 0.02 - cos(a) * 0.085)
		var tip := Vector3(sin(a) * 0.1 + sweep, 1.79 - drop, -cos(a) * 0.118 + 0.006)
		tip.y = maxf(tip.y, 1.751)
		if absf(tip.x) > 0.015:
			tip.y = maxf(tip.y, 1.769 + 0.004 * cos(i * 2.3))
		var direction := Vector3(sin(a), 0.0, -cos(a))
		locks.append([root, tip, direction, 0.024 + 0.003 * cos(i * 1.7), 0.007, false])
		if i in [1, 4, 7]:
			var flick := tip + Vector3(0.009, 0.012 if long_fringe else -0.009, -0.003)
			flick.y = maxf(flick.y, 1.771)
			locks.append([root + direction * 0.004, flick, direction, 0.009, 0.004, false])
	# In front of the ears, framing the face.
	for side in [-1.0, 1.0]:
		var low: float = 1.6 if style == 2 else 1.66
		locks.append([Vector3(0.088 * side, 1.86, -0.03), Vector3(0.103 * side, low, -0.052), Vector3(side, 0.0, -0.3), 0.024, 0.008, true])
		locks.append([Vector3(0.095 * side, 1.86, 0.02), Vector3(0.11 * side, low + 0.04, 0.012), Vector3(side, 0.0, 0.2), 0.03, 0.009, true])
	# Behind, down the back of the head.
	var end: float = 1.73 if style >= 4 else [1.7, 1.67, 1.42][style]
	for i in 7:
		var a: float = lerpf(1.75, 4.53, i / 6.0)
		var out := Vector3(sin(a), 0.0, -cos(a))
		var root := Vector3(sin(a) * 0.08, 1.88, 0.026 - cos(a) * 0.09)
		var tip := Vector3(sin(a) * 0.1, end + pick.randf_range(-0.02, 0.02), 0.03 - cos(a) * (0.13 if style == 2 else 0.12))
		locks.append([root, tip, out, 0.034 if style == 2 else 0.03, 0.01, false])
	if style >= 4:
		# Gather the lower hair up from the nape beneath the outer locks.
		# Offset the cap behind the ears to keep the cheeks clear.
		batch.add([
			[Vector3(0,1.857,0.054),0.079,0.077,color],
			[Vector3(0,1.79,0.048),0.102,0.089,color],
			[Vector3(0,1.73,0.052),0.095,0.072,color],
			[Vector3(0,1.68,0.052),0.077,0.056,color],
			[Vector3(0,1.646,0.046),0.044,0.03,color],
		], 14)
	if style == 6:
		# Three interwoven strands. The depth oscillation alternates which
		# strand crosses over the other. Taper to a bound brush of hair.
		for strand in 3:
			var plait: Array = []
			var dye := _stuff(color.lightened(0.045 * strand), Mat.PERSON_HAIR)
			for j in 31:
				var t := j / 30.0
				var angle := t * TAU * 2.5 + strand * TAU / 3.0
				var width := lerpf(0.021, 0.011, t)
				var centre := Vector3(0.069 * t + width * sin(angle), 1.81 - 0.431 * t, 0.133 + 0.065 * t + 0.024 * sin(PI * t) + width * 0.58 * sin(2.0 * angle))
				plait.append([centre, width * 0.85, width * 0.79, dye])
			batch.add(plait, 6, false)
		var band := _stuff(Color("f4bc68"), Mat.PERSON_HAIR) # Follow the plait during turns.
		batch.add([
			[Vector3(0.068,1.405,0.197),0.023,0.021,band],
			[Vector3(0.069,1.382,0.199),0.022,0.021,band],
			[Vector3(0.07,1.374,0.2),0.019,0.018,color],
			[Vector3(0.077,1.333,0.208),0.029,0.02,color],
			[Vector3(0.095,1.296,0.208),0.003,0.003,color],
		], 8)
	if style == 7:
		# A swept bob with graduated layers curving in below the jaw.
		for side in [-1.0, 1.0]:
			for j in 5:
				var z := -0.045 + 0.034 * j
				var low: float = 1.614 + j * 0.014 + 0.024 * side
				var tone := _stuff(color.lightened(0.025 * j), Mat.PERSON_HAIR)
				batch.add([
					[Vector3(side * 0.066, 1.89, 0.024 + z * 0.5), 0.018, 0.022, color],
					[Vector3(side * 0.111, 1.794, z), 0.014, 0.029, tone],
					[Vector3(side * 0.118, low + 0.042, z + 0.016), 0.012, 0.024, tone],
					[Vector3(side * 0.087, low, z + 0.002), 0.002, 0.004, tone],
				], 6)
	# Twin knots, bound with narrow bands and long ribbon tails.
	if style == 5:
		var ribbon := _stuff(Color("bb425f"), Mat.PERSON_CLOTH)
		var gilt := _stuff(Color("ffcc78"), Mat.PERSON_CLOTH)
		for side in [-1, 1]:
			var x: float = side * 0.095
			batch.add([
				[Vector3(x,1.84,0.035),0.029,0.028,ribbon],
				[Vector3(x,1.854,0.035),0.048,0.048,gilt],
				[Vector3(x,1.866,0.035),0.049,0.049,ribbon],
				[Vector3(x,1.888,0.035),0.055,0.054,color],
				[Vector3(x,1.922,0.035),0.047,0.044,color],
				[Vector3(x,1.941,0.035),0.019,0.018,color],
			], 12)
			batch.add([
				[Vector3(x,1.858,0.058),0.012,0.007,gilt],
				[Vector3(x*1.39,1.81,0.087),0.017,0.006,ribbon],
				[Vector3(x*1.32,1.70,0.087),0.013,0.005,ribbon],
				[Vector3(x*1.54,1.648,0.108),0.015,0.005,gilt],
				[Vector3(x*1.55,1.63,0.112),0.004,0.003,ribbon],
			], 6)
	# The high tail fans out from a brass clasp and curls back in at the tips.
	if style == 4:
		var band := _stuff(Color("eeb44c"), Mat.PERSON_CLOTH)
		batch.add([
			[Vector3(0, 1.866, 0.099), 0.047, 0.043, band],
			[Vector3(0, 1.89, 0.145), 0.041, 0.037, band],
		], 10)
		for i in 7:
			var spread := (i - 3) / 3.0
			var root := Vector3(spread * 0.016, 1.89, 0.144)
			var tip := Vector3(spread * 0.073, 1.54 + absf(spread) * 0.17, 0.21 + 0.025 * sin(i * 4.0))
			locks.append([root, tip, Vector3(spread, 1, 1), 0.034, 0.016, false])
	# Spikes standing up from the crown.
	if style == 0:
		for i in 4:
			var a: float = lerpf(-0.7, 0.7, i / 3.0)
			locks.append([Vector3(sin(a) * 0.05, 1.9, 0.03), Vector3(sin(a) * 0.09, 1.94, 0.1 + absf(a) * 0.02), Vector3(sin(a), 0.6, 0.5), 0.024, 0.009, false])
	for n in locks.size():
		var l: Array = locks[n]
		var root: Vector3 = l[0]
		var tip: Vector3 = l[1]
		var bend: Vector3 = (root + tip) * 0.5 + (l[2] as Vector3).normalized() * 0.018
		if n < 12:
			bend.x -= 0.012 * sin(0.48 * n + 0.75)
		if style == 4 and n >= locks.size() - 7:
			bend += Vector3(0, 0.27, 0.13)
		var rings: Array = []
		var widths: Array = [1.0, 1.0, 0.85, 0.55, 0.12]
		for k in 5:
			var t: float = k / 4.0
			var at: Vector3 = root.lerp(bend, t).lerp(bend.lerp(tip, t), t)
			var w: float = l[3] * widths[k]
			var d: float = maxf(l[4] * widths[k], 0.0025)
			# A lock beside the face lies flat against it, its width
			# running front to back.
			var dye := color.lightened(0.065 * t * t + 0.025 * sin(float(n)) + 0.025)
			dye.a = color.a
			rings.append([at, d if l[5] else w, w if l[5] else d, dye])
		batch.add(rings, 6)


static func _ear(batch: Mat.LoftBatch, skin: Color, side: float) -> void:
	# A recessed bowl with a warm inner rim and a tapered lobe.
	var inner := _stuff(skin.lerp(Color("9c4642"), 0.32), Mat.PERSON_SKIN)
	batch.add([
		[Vector3(0.101 * side, 1.766, 0.015), 0.003, 0.005, inner],
		[Vector3(0.107 * side, 1.754, 0.021), 0.004, 0.012, inner],
		[Vector3(0.106 * side, 1.74, 0.02), 0.004, 0.01, inner],
		[Vector3(0.102 * side, 1.731, 0.016), 0.002, 0.004, inner],
	], 7)
	batch.add([
		[Vector3(0.088 * side, 1.775, 0.02), 0.008, 0.012, skin],
		[Vector3(0.096 * side, 1.757, 0.026), 0.012, 0.02, skin],
		[Vector3(0.098 * side, 1.733, 0.024), 0.011, 0.018, skin],
		[Vector3(0.09 * side, 1.715, 0.014), 0.007, 0.01, skin],
	], 8)


func set_player_name(player_name: String) -> void:
	display_name = player_name
	if label != null:
		label.text = player_name + ("\n✦ " + outfit.honor if outfit.has("honor") else "")


## Put something in the right hand, or "" for nothing.
func hold(item: String) -> void:
	shown = item
	equipment_pose = Items.ITEMS.get(item, {}).get("tool", "")
	if offhand != null:
		offhand.queue_free()
		offhand = null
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
	var style := Items.discipline(item)
	if style == "Dual Daggers":
		offhand = Held.make(item)
		var wrist: Node3D = elbows[0] if not elbows.is_empty() else arms[0]
		wrist.add_child(offhand)
		offhand.position = hand.position
		offhand.rotation.x = -1.5
	carry = 1.25 if item == "Torch" else (0.9 if style in ["Bow", "Longbow"] else 0.5)
	if equipment_pose == "spear":
		carry = 1.02
	elif style == "Dual Daggers":
		carry = 0.21
	elif equipment_pose in ["axe", "pick"]:
		carry = 0.67
	hand.add_child(tool)
	# Things are made standing upright; lean them the way they are carried.
	if style in ["Bow", "Longbow"]:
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
	gather_pose = ""
	swing_time = 0.3
	wind_time = 0.0
	swings += 1


## Draw the arm back for a blow that is about to come.
func wind(seconds: float) -> void:
	wind_time = seconds + 0.1
	charging = seconds >= 0.8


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
	pose_elapsed = 0.0
	has_target = false
	visible = false
	# Out of the way, so that nothing can be aimed at where they were.
	global_position.y = -500.0


## Show what this player has just said aloud, over the name, for a while.
func say(text: String) -> void:
	speak_for(text)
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


func dodge() -> void:
	if roll_body != null:
		roll_left = Balance.DODGE_MS / 1000.0


func _process(delta: float) -> void:
	if roll_left > 0.0:
		roll_left = maxf(0.0, roll_left - delta)
		var t := 1.0 - roll_left * 1000.0 / Balance.DODGE_MS
		var curl := sin(PI * t)
		var spin := Basis(Vector3.RIGHT, -TAU * smoothstep(0.0, 1.0, t)) * Basis(Vector3.BACK, curl * 0.38)
		var pivot := Vector3.UP * 0.98
		roll_body.transform = Transform3D(spin, pivot - spin * pivot + Vector3.UP * (0.14 * curl - 0.3 * absf(sin(TAU * t))))
		if roll_left == 0.0:
			roll_body.transform = Transform3D.IDENTITY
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
	if not quiet and terrain != null and terrain.has_method("height_at"):
		afloat = target_pos.y > terrain.water_level - 0.3 and RaftScript.floats(terrain, target_pos, afloat)
		if afloat and raft == null:
			raft = RaftScript.new()
			add_child(raft)
		if raft != null:
			raft.ride(afloat, global_position, rotation.y, terrain.water_level, delta)

	if not quiet and terrain != null and "water_level" in terrain:
		var depth: float = terrain.water_level - global_position.y
		motion = "swim" if not afloat and depth > 1.4 and depth < 5.0 else ""
	var step := Vector2(global_position.x - before.x, global_position.z - before.z)
	speed = lerpf(speed, step.length() / maxf(delta, 0.0001), minf(8.0 * delta, 1.0))
	# Interpolation, hitboxes and actions stay live. Only the distant
	# walk cycle can wait, including after a detailed player moves away.
	if not quiet and swing_time <= 0.0 and wind_time <= 0.0 and guard_time <= 0.0 and roll_left <= 0.0 and speech_left <= 0.0:
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_squared_to(global_position) > 42.0 * 42.0:
			if pose_elapsed + delta < 1.0 / 24.0:
				pose_elapsed += delta
				return
	elif pose_elapsed > 0.0:
		# A new swing or gesture must start on this frame.
		pose_elapsed = 0.0
	_stride(delta + pose_elapsed)
	pose_elapsed = 0.0


func _stride(delta: float) -> void:
	if quiet:
		# A server keeps speed and action timers, without posing limbs.
		swing_time = maxf(swing_time - delta, 0.0)
		wind_time = maxf(wind_time - delta, 0.0)
		guard_time = maxf(guard_time - delta, 0.0)
		return
	var stride: float = 0.0
	if speed > 0.4:
		var before_phase: float = phase
		phase += delta * (5.0 + speed)
		# A footfall each time a leg swings through.
		if motion == "" and not own and not quiet and floori(phase / PI) != floori(before_phase / PI):
			Sounds.play_at(self, global_position, "step", -12.0 if speed > 2.5 else -24.0, 1.0, 25.0, 0.12)
		stride = lerpf(0.27, 0.68, smoothstep(0.4, 6.5, speed))
	var blend := 1.0 - exp(-10.0 * delta)
	stride_weight = lerpf(stride_weight, stride, blend)
	stride = stride_weight if stride_weight > 0.002 else 0.0
	swim_weight = lerpf(swim_weight, 1.0 if motion == "swim" else 0.0, blend)
	climb_weight = lerpf(climb_weight, 1.0 if motion == "climb" else 0.0, blend)
	cycle = fmod(cycle + delta * (3.2 + minf(speed, 5.0) * 0.55), TAU)
	landing = maxf(0.0, landing - delta * 3.5)
	var compress := sin(PI * landing)
	# Contact falls late in the stroke. The head follows the target and
	# the empty hand balances the swing without moving the weapon socket.
	var stroke_kind := equipment_pose if gather_pose == "" else gather_pose
	var contact := 0.0
	if swing_time > 0.0:
		contact = smoothstep(0.0, 0.10, swing_time) * (1.0 - smoothstep(0.10, 0.26, swing_time))
	var downward := stroke_kind == "pick" or stroke_kind == "pluck"
	# The neck absorbs each step. Bare server figures have no head mesh.
	if head == null:
		# A silhouette has no face to advance the speech clock.
		speech_left = maxf(0.0, speech_left - delta)
	else:
		# Local players inherit yaw from their parent. Ignore teleports and
		# the first pose after a distant silhouette becomes a detailed rig.
		var forward := global_basis.z if is_inside_tree() else basis.z
		var heading := atan2(forward.x, forward.z)
		var change := angle_difference(last_heading, heading)
		var turn := 0.0
		if heading_known and absf(change) < 1.2 and delta > 0.0:
			turn = clampf(change / (delta * 4.0), -1.0, 1.0)
		last_heading = heading
		heading_known = true
		turn_weight = lerpf(turn_weight, turn, 1.0 - exp(-17.0 * delta))
		_expression(delta)
		var drag := 1.0 - exp(-6.0 * delta)
		var drift := Vector2(-turn_weight * 0.046, stride * 0.055 + swim_weight * 0.036)
		if trail != Vector2.ZERO or drift.length_squared() > 0.00000001:
			trail = trail.lerp(drift, drag)
			if trail.length_squared() < 0.00000001 and drift.length_squared() < 0.00000001:
				trail = Vector2.ZERO
			head_mesh.set_instance_shader_parameter("hair_trail", trail)
		cloak.rotation.x = lerpf(cloak.rotation.x, -stride * 0.58 - swim_weight * 0.58, drag)
		head.rotation.y = lerpf(head.rotation.y, turn_weight * 0.24, blend)
		breath = fmod(breath + delta * 1.9, TAU)
		var settle := 1.0 - exp(-10.0 * delta)
		var lift := 0.004 * sin(breath) + stride * 0.015 * cos(phase * 2.0)
		head.position.y = lerpf(head.position.y, HEAD_PIVOT + lift - compress * 0.047, settle)
		head.rotation.z = lerpf(head.rotation.z, 0.012 * sin(breath) - stride * 0.046 * sin(phase), settle)
		var nod := smoothstep(0.0, 0.24, speech_left) * sin(syllable * 7.5) * 0.065
		nod -= contact * (0.26 if downward else 0.085)
		head.rotation.x = lerpf(head.rotation.x, -stride * 0.09 + 0.012 * cos(breath) + nod + climb_weight * 0.19 + swim_weight * 0.08 - 0.6 * sin(PI * roll_left * 1000.0 / Balance.DODGE_MS), settle)
		cloak.rotation.z = lerpf(cloak.rotation.z, 0.075 * stride * sin(phase - 0.7) - turn_weight * 0.27, drag)
	# Fade the land gait out of the kick and the high knee on a ladder.
	var gait := stride * (1.0 - maxf(swim_weight, climb_weight))
	var follow := 1.0 - exp(-12.0 * delta)
	var reach := 1.0 - exp(-26.0 * delta) if swing_time > 0.0 or wind_time > 0.0 else follow
	for i in legs.size():
		var tuck := sin(PI * roll_left * 1000.0 / Balance.DODGE_MS)
		legs[i].rotation.x = lerp_angle(legs[i].rotation.x, sin(phase + i * PI) * gait + tuck * 1.35, follow)
		# Each arm swings against the leg on its own side.
		var arm: float = -sin(phase + i * PI) * stride * 0.7
		var side := -1.0 if i == 0 else 1.0
		var gesture := smoothstep(0.0, 0.28, speech_left) * (1.0 - smoothstep(0.03, 0.28, stride)) if i == 0 else 0.0
		arm += tuck * 1.0 + gesture * (0.36 + 0.12 * sin(syllable * 5.0))
		arms[i].rotation.z = lerpf(arms[i].rotation.z, side * (0.07 + gesture * 0.19 + stride * 0.09), follow)
		if i == 1 and tool != null:
			# The hand that holds something is carried a little forward.
			arm = carry + arm * 0.3
		if i == 1 and swing_time > 0.0:
			var stroke := smoothstep(0.03, 0.25, swing_time)
			arm = lerpf(0.2, 1.9, stroke)
			if stroke_kind == "pluck":
				arm = 0.47 + 0.76 * sin(PI * swing_time / 0.3)
			elif stroke_kind == "pick":
				arm = lerpf(0.36, 2.75, stroke)
			elif stroke_kind == "axe":
				arm = 1.04 + 0.48 * stroke
				arms[i].rotation.y = lerpf(arms[i].rotation.y, lerpf(0.82, -0.88, stroke), reach)
		elif i == 1 and wind_time <= 0.0:
			arms[i].rotation.y = lerpf(arms[i].rotation.y, 0.0, follow)
		elif i == 1 and wind_time > 0.0:
			# Up and back, over the shoulder.
			arm = 2.9
		if i == 0 and offhand == null and guard_time <= 0.0:
			arm -= contact * (0.29 if downward else 0.44)
		if i == 0 and offhand != null:
			arm = 1.75 if swing_time > 0.0 and swing_time < 0.17 else 0.52
		if charging and wind_time > 0.0:
			# Brace the free arm and draw the weapon back across the shoulders.
			arm = 1.35 if i == 0 else 2.65
			arms[i].rotation.z = lerpf(arms[i].rotation.z, side * 0.55, reach)
		if i == 0 and guard_time > 0.0:
			# The other arm is held up across the body.
			arm = 1.4
		var beat := sin(cycle + i * PI)
		var sweep := cos(cycle + i * PI)
		# Ease into a brief planted hand at the top of each reach.
		var grip := smoothstep(-0.85, 0.65, beat)
		var free := swing_time <= 0 and wind_time <= 0 and guard_time <= 0
		if free:
			arm = lerpf(arm, 1.32 + beat * 0.92, swim_weight)
			arm = lerpf(arm, lerpf(1.56, 2.91, grip), climb_weight)
			arm += compress * 0.48
			arms[i].rotation.z += side * (swim_weight * (0.69 + 0.46 * sweep) + climb_weight * (0.24 - 0.16 * grip)) * follow
		arms[i].rotation.x = lerp_angle(arms[i].rotation.x, arm, reach)
		if i < knees.size():
			# The knee folds as the leg swings through, and the foot comes
			# down on a straighter leg; the elbow is never quite straight,
			# and bends more as the arm swings forward or holds something.
			var swing_through: float = maxf(cos(phase + i * PI), 0.0) if stride > 0.0 else 0.0
			var plant := clampf(slope * legs[i].position.x, -0.075, 0.075)
			legs[i].position.y = lerpf(legs[i].position.y, 0.92 + plant - 0.055 * compress, follow)
			legs[i].rotation.x += (0.38 * compress + (0.68 - beat * 0.55) * climb_weight - beat * 0.46 * swim_weight) * follow
			var fold := 0.08 + swing_through * gait * 1.4 + 1.8 * tuck
			fold += compress * 0.74 + climb_weight * (0.84 - beat * 0.66) + swim_weight * (0.46 + beat * 0.3)
			knees[i].rotation.x = lerp_angle(knees[i].rotation.x, -fold, follow)
			var bend: float = 0.12 + maxf(arm, 0.0) * 0.35 + gesture * 0.68 + stride * 0.38
			if i == 1 and tool != null:
				bend = 0.3
			if i == 1 and (swing_time > 0.0 or wind_time > 0.0):
				bend = 0.15 if swing_time > 0.17 else 0.5
			if free:
				bend = lerpf(bend, 0.57 + 0.4 * sweep, swim_weight)
				bend = lerpf(bend, 1.08 - 0.94 * grip, climb_weight)
			elbows[i].rotation.x = lerp_angle(elbows[i].rotation.x, bend, reach)
	swing_time = maxf(swing_time - delta, 0.0)
	wind_time = maxf(wind_time - delta, 0.0)
	guard_time = maxf(guard_time - delta, 0.0)
