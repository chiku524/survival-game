extends SceneTree
## Draws people side by side on one picture, for comparing how they look
## before and after a change to their bodies or clothes.
##
##     godot --path . -s tools/people_sheet.gd -- out.png [walk] [close] [rear] [bench] [expressions] [roll] [ids=1,2,3]
##
## With expressions, show rest, speech, guard and blink in successive columns.
## Each person stands in the same light on plain grass, seen from the front
## quarter. With "walk" they are caught mid-stride; with "close", only the
## head and shoulders are framed. "ids=" picks whose clothes and looks are
## drawn (the same number always looks the same).

const FigureScript := preload("res://src/remote_player.gd")
const Mat := preload("res://src/materials.gd")
const COLUMNS := 4
var tile := Vector2i(400, 520)
var ids: Array[int] = [2, 2003, 2011, 2026, 2034, 2047, 2051, 2068]
var out_path := "people.png"
var walking := false
var expressions := false
var rolling := false
var close := false
var holding := false
var rear := false
var bench := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	walking = "walk" in args
	expressions = "expressions" in args
	rolling = "roll" in args
	close = "close" in args
	holding = "hold" in args
	rear = "rear" in args
	bench = "bench" in args
	for arg in args:
		if arg.begins_with("ids="):
			ids.clear()
			for n in arg.trim_prefix("ids=").split(","):
				ids.append(int(n))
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

	# Compare the same eight figures with shadows and ink on. Measure
	# submissions after warmup, independently of world streaming or AI.
	if bench:
		root.size = Vector2i(1280, 720)
		camera.position = Vector3(0, 1.35, -6.6)
		camera.look_at(Vector3(0, 1, 0))
		var actors := []
		for i in 8:
			var actor := FigureScript.new()
			root3d.add_child(actor)
			actor.setup(ids[i % ids.size()], "", true)
			actor.position.x = (i - 3.5) * 0.87
			actors.append(actor)
		var counts: Array[int] = []
		for frame in 90:
			for actor in actors:
				actor.walk(3.0, 1.0 / 60.0)
			await RenderingServer.frame_post_draw
			if frame >= 30:
				counts.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		counts.sort()
		print("Eight figures, median draw calls over 60 frames: ", counts[30])
		root.get_texture().get_image().save_png(out_path)
		quit()
		return

	var columns: int = mini(COLUMNS, ids.size())
	var sheet := Image.create(tile.x * columns, tile.y * ceili(ids.size() / float(columns)), false, Image.FORMAT_RGB8)
	for at in ids.size():
		var person = FigureScript.new()
		root3d.add_child(person)
		person.setup(ids[at], "", true)
		if holding:
			person.hold(["Stone Axe", "Iron Sword", "Torch", "Bow", "Copper Pickaxe", "Iron Spear", "Iron Axe", "Copper Rod"][at % 8])
		if walking:
			person.speed = 3.0
			person.phase = 1.0
		if expressions:
			match at % 4:
				1: person.speak_for("Welcome to Hollowmere")
				2: person.guard_time = 1.0
				3: person.blink_in = 0.62
		for i in 30:
			if walking:
				person.walk(3.0, 1.0 / 60.0)
			else:
				person.walk(0.0, 1.0 / 60.0)
		if rolling:
			person.set_process(false)
			person.dodge()
			for step in [4, 10, 15, 22][at % 4]:
				person._process(1.0 / 60.0)
				person.walk(4.6, 1.0 / 60.0)
		var look_at := Vector3(0.0, 1.68, 0.0) if close else Vector3(0.0, 0.95, 0.0)
		camera.position = look_at + Vector3(-0.55, 0.12, 1.0 if rear else -1.0).normalized() * (0.75 if close else 3.3)
		camera.look_at(look_at, Vector3.UP)
		for i in 4:
			await process_frame
		var shot: Image = root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, tile), Vector2i((at % columns) * tile.x, (at / columns) * tile.y))
		root3d.remove_child(person)
		person.free()
	sheet.save_png(out_path)
	print("saved ", out_path)
	quit()
