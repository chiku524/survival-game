extends SceneTree
## Draws every kind of animal side by side on one picture, for comparing how
## they look before and after a change to their bodies or coats.
##
##     godot --path . -s tools/creature_sheet.gd -- out.png [walk] [run] [close] [side] [big] [only=5,10]
##
## Use "visitors" for the two airborne landmark species.
## Each animal stands in the same light on plain grass, seen from the front
## quarter at a distance that fits its size. With "walk" or "run" they are
## caught mid-stride instead of standing; with "close", seen from nearer;
## with "side", seen square on from the side. "big" draws each one twice
## the size, and "only=" draws just the kinds numbered, in that order.

const CreatureScript := preload("res://src/creature.gd")
const Mat := preload("res://src/materials.gd")
const COLUMNS := 4
var tile := Vector2i(480, 360)
var only: Array[int] = []
var visitors := false
var side := false
var run := false

var out_path := "creatures.png"
var walking := false
var close := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	visitors = "visitors" in args
	walking = "walk" in args
	close = "close" in args
	side = "side" in args
	run = "run" in args
	if "big" in args:
		tile *= 2
	for arg in args:
		if arg.begins_with("only="):
			for n in arg.trim_prefix("only=").split(","):
				only.append(int(n))
	_run.call_deferred()


func _run() -> void:
	var root3d := Node3D.new()
	root.add_child(root3d)
	root.size = tile
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.36, 0.55, 0.82)
	sky_mat.sky_horizon_color = Color(0.72, 0.8, 0.88)
	sky_mat.ground_horizon_color = Color(0.5, 0.55, 0.45)
	sky_mat.ground_bottom_color = Color(0.25, 0.3, 0.2)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	root3d.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	root3d.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400.0, 400.0)
	ground.mesh = plane
	ground.material_override = Mat.make(Color(0.22, 0.3, 0.14), 0.95)
	root3d.add_child(ground)
	var camera := Camera3D.new()
	camera.fov = 40.0
	root3d.add_child(camera)
	camera.make_current()
	Mat.ink_lines(camera)

	if visitors:
		only.assign([0, 1])
	if only.is_empty():
		for kind in CreatureScript.NAME.size():
			only.append(kind)
	var columns: int = mini(COLUMNS, only.size())
	var sheet := Image.create(tile.x * columns, tile.y * ceili(only.size() / float(columns)), false, Image.FORMAT_RGB8)
	for at in only.size():
		var kind: int = only[at]
		var c := CharacterBody3D.new()
		if visitors:
			var flyers := preload("res://src/sky_life.gd")
			root3d.add_child(c)
			c.position.y = 1.6
			Mat.add_mesh(c, flyers.mesh(kind == 1), flyers.material(kind == 1), Vector3.ZERO)
		else:
			c.set_script(CreatureScript)
			c.kind = kind
			# Even numbers are stags among the deer.
			c.index = 0
			c.posed = true
			c.owner_id = 1
			c.position = Vector3.ZERO
			root3d.add_child(c)
			c.gait = CreatureScript.Gait.RUN if run else (CreatureScript.Gait.WALK if walking else CreatureScript.Gait.IDLE)
			c._dress()
			c.label.visible = false
		# Framed by what was drawn, seen from the front quarter.
		var box := _bounds(c)
		var size: float = maxf(box.size.length(), 0.6)
		var look_at := box.get_center()
		camera.position = look_at + (Vector3(-1.0, 0.12, -0.02) if side else Vector3(-0.8, 0.28, -0.55)).normalized() * size * (0.95 if close else 1.45)
		if visitors:
			camera.position = look_at + Vector3(-0.31, 0.97, -0.72).normalized() * size * 1.09
		camera.look_at(look_at, Vector3.UP)
		# Counted in physics steps, so every run catches the same moment.
		for i in 40:
			await physics_frame
		await process_frame
		await process_frame
		var shot: Image = root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, tile), Vector2i((at % columns) * tile.x, (at / columns) * tile.y))
		root3d.remove_child(c)
		c.free()
	sheet.save_png(out_path)
	print("saved ", out_path)
	quit()


func _bounds(node: Node) -> AABB:
	var box := AABB()
	var first := true
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = child
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
