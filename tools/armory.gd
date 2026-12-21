extends SceneTree
## Run with -s tools/armory.gd -- output.png to inspect the actual held models
## and check every inventory picture and crafting reference.
const Held := preload("res://src/held.gd")
const Items := preload("res://src/items.gd")
const Icon := preload("res://src/item_icon.gd")
const Balance := preload("res://src/balance.gd")
const SAMPLES := ["Mushrooms", "Fireroot", "Frostbloom", "Emberglass", "Glowcap", "Rimeberry",
	"Lumen Crystal", "Aurorite", "Starheart", "Bramble Jam", "Delver Chowder", "Moonlace Tea"]


func _initialize() -> void:
	_render.call_deferred()


func _render() -> void:
	var errors := PackedStringArray()
	for item in Items.ITEMS:
		if Icon.look(item)[0] == "dot" or (Items.ITEMS[item].has("meal") and Items.meal_words(Items.ITEMS[item]["meal"]) == ""):
			errors.append(item)
	for recipe in Items.RECIPES:
		for item in recipe["cost"].keys() + [recipe["item"]]:
			if not Items.ITEMS.has(item):
				errors.append(item)
	print("Checked %d items and %d recipes. Missing: %s" % [Items.ITEMS.size(), Items.RECIPES.size(), errors])
	if not errors.is_empty():
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Supply a PNG output path and optionally a catalog JSON path.")
		quit(1)
		return
	if args.size() > 1:
		var file := FileAccess.open(args[1], FileAccess.WRITE)
		if file == null:
			quit(1)
			return
		var rows := []
		for name in Items.ITEMS:
			var row: Dictionary = Items.ITEMS[name].duplicate()
			row["name"] = name
			row["weight"] = Items.weight_of(name)
			row["value"] = Items.value_of(name)
			row["durability"] = Items.max_uses(name)
			row["art"] = Items.art_words(name) if name in Balance.ARTS else ""
			row["recipes"] = []
			row["products"] = []
			for recipe in Items.RECIPES:
				if recipe["item"] == name:
					row["recipes"].append(recipe)
				if recipe["cost"].has(name) or (recipe.has("boost") and recipe["boost"][0] == name):
					row["products"].append(recipe["item"])
			rows.append(row)
		file.store_string(JSON.stringify(rows))
		file.close()
	root.size = Vector2i(1440, 840)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.36
	camera.position.z = 5
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("102338")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("e2efff")
	camera.environment.ambient_light_energy = 0.78
	root.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -28, 0)
	sun.light_energy = 1.45
	root.add_child(sun)
	var index := 0
	for item in Balance.ARTS:
		var weapon := Held.make(item)
		var spear: bool = item.ends_with("Spear")
		var scale := 1.0 if spear else 1.7
		weapon.rotation.y = 1.22
		weapon.scale = Vector3.ONE * scale
		weapon.position = Vector3((index - 2.5) * 0.96, 0.56 - (0.33 if spear else 0.39 * scale), 0)
		root.add_child(weapon)
		index += 1
	var overlay := Control.new()
	root.add_child(overlay)
	overlay.draw.connect(_draw.bind(overlay))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path: String = args[0]
	quit(root.get_texture().get_image().save_png(path))


func _draw(c: Control) -> void:
	var font := ThemeDB.fallback_font
	var gold := Color("f6cf8c")
	var ink := Color("e0f3ff")
	c.draw_string(font, Vector2(30,43), "H O L L O W M E R E     /     H U N T I N G   A R T S", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, gold)
	var i := 0
	for item in Balance.ARTS:
		var x := i * 240
		c.draw_line(Vector2(x,70),Vector2(x,610),Color("284055"),1)
		Icon.draw(c, item, Rect2(x + 16,74,55,55))
		c.draw_string(font, Vector2(x,547), item, HORIZONTAL_ALIGNMENT_CENTER, 240, 23, ink)
		c.draw_string(font, Vector2(x,581), Balance.ARTS[item][0], HORIZONTAL_ALIGNMENT_CENTER, 240, 19, gold)
		i += 1
	c.draw_rect(Rect2(0,630,1440,210),Color("192f44"))
	c.draw_string(font, Vector2(30,671), "F I E L D   F I N D S     /     C A M P F I R E   K I T C H E N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, gold)
	for j in SAMPLES.size():
		Icon.draw(c, SAMPLES[j], Rect2(j * 120 + 15, 690, 90, 90))
		c.draw_string(font, Vector2(j * 120,804), SAMPLES[j], HORIZONTAL_ALIGNMENT_CENTER, 120, 14, ink)
