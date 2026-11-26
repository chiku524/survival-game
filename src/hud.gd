extends CanvasLayer
## On-screen display: needs bars, clock, inventory, crosshair, prompts, and
## the crafting and building menu.

const Items := preload("res://src/items.gd")
const StructureScript := preload("res://src/structure.gd")
const Skills := preload("res://src/skills.gd")
const MarketScript := preload("res://src/market_ui.gd")
const CivUi := preload("res://src/civ_ui.gd")
const Settings := preload("res://src/settings.gd")
const SettingsUi := preload("res://src/settings_ui.gd")
const TutorialScript := preload("res://src/tutorial.gd")

var player
var bars := {}
var clock_label: Label
var inv_label: Label
var prompt_label: Label
var message_label: Label
var flash: ColorRect
var menu: Control
var menu_open := false
var craft_buttons: Array[Button] = []
var build_buttons: Array[Button] = []
var xp_label: Label
var skill_labels := {}
var skill_bars := {}
## The chest being looked into, or -1.
var chest_id := -1
var chest_items := {}
var chest_panel: Control
var chest_columns: Array[VBoxContainer] = []
var chest_title: Label
## The exchange and player-trade panels.
var market
var civ
var settings
var help: Label
var fish_panel: Control
var fish_row: HBoxContainer
var fish_bar: ProgressBar
var fish_labels: Array[Label] = []
var fish_shown: Array = []
var fish_styles: Array[StyleBoxFlat] = []


func _ready() -> void:
	flash = ColorRect.new()
	flash.color = Color(0.8, 0.05, 0.05, 0.0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)

	var root := MarginContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		root.add_theme_constant_override("margin_" + side, 24)
	add_child(root)

	clock_label = _label(root, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_BEGIN, 22)
	inv_label = _label(root, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN, 18)
	inv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var crosshair := _label(root, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_CENTER, 22)
	crosshair.text = "+"
	prompt_label = _label(root, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_CENTER, 20)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	message_label = _label(root, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END, 20)
	xp_label = _label(root, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN, 18)
	xp_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))

	help = _label(root, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_END, 15)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	write_help()

	var stats := VBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stats.size_flags_vertical = Control.SIZE_SHRINK_END
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stats)
	_bar(stats, "Health", Color(0.86, 0.25, 0.27))
	_bar(stats, "Hunger", Color(0.92, 0.62, 0.2))
	_bar(stats, "Thirst", Color(0.25, 0.6, 0.92))
	_bar(stats, "Stamina", Color(0.45, 0.8, 0.35))
	_bar(stats, "Warmth", Color(0.96, 0.47, 0.2))

	_build_fishing()
	_build_menu()
	_build_chest()
	market = MarketScript.new()
	market.hud = self
	market.player = player
	add_child(market)
	market.build()
	civ = CivUi.new()
	civ.hud = self
	civ.player = player
	add_child(civ)
	civ.build()
	var guide = TutorialScript.new()
	guide.player = player
	add_child(guide)
	settings = SettingsUi.new()
	add_child(settings)
	settings.closed.connect(func():
		write_help()
		if menu_open:
			toggle_menu())


func _process(_delta: float) -> void:
	bars["Health"].value = player.health
	bars["Hunger"].value = player.hunger
	bars["Thirst"].value = player.thirst
	bars["Stamina"].value = player.stamina
	bars["Warmth"].value = player.warmth
	_update_fishing()
	flash.color.a = player.hurt_flash * 0.35

	# Blank lines push the prompt just below the crosshair.
	prompt_label.text = "" if menu_open else "\n\n\n\n" + Settings.show(player.prompt)
	message_label.text = player.message + "\n\n\n"

	# The skill being trained, for a few seconds after each gain.
	xp_label.visible = player.xp_time > 0.0 and not menu_open
	if xp_label.visible:
		var xp: int = player.skills.get(player.xp_skill, 0)
		var lvl: int = Skills.level(xp)
		xp_label.modulate.a = minf(player.xp_time, 1.0)
		if lvl >= Skills.MAX_LEVEL:
			xp_label.text = "%s %d   +%d xp" % [player.xp_skill, lvl, player.xp_gain]
		else:
			xp_label.text = "%s %d   +%d xp   %d to level %d" % [player.xp_skill, lvl, player.xp_gain, Skills.xp_for(lvl + 1) - xp, lvl + 1]

	var lines := PackedStringArray(["Inventory"])
	for item in player.inventory:
		if int(player.inventory[item]) > 0:
			# Worn tools show how much life they have left.
			var worn: String = "  (%d%%)" % ceili(player.condition(item) * 100.0) if player.condition(item) < 1.0 else ""
			lines.append("%s  x%d%s" % [item, player.inventory[item], worn])
	if lines.size() == 1:
		lines.append("(empty)")
	lines.append("Weight  %d / %d%s" % [roundi(player.carried_weight), int(Items.carry_limit(player.inventory)), "  TOO HEAVY" if player.overloaded() else ""])
	inv_label.text = "\n".join(lines)


func set_clock(day: int, time_of_day: float, status: String) -> void:
	var hours: int = int(time_of_day)
	var minutes: int = int(fmod(time_of_day, 1.0) * 60.0)
	clock_label.text = "Day %d   %02d:%02d" % [day, hours, minutes]
	if status != "":
		clock_label.text += "\n" + status


## The line of keys in the corner, with whatever the player has chosen.
func write_help() -> void:
	var k := func(action: String) -> String: return Settings.key_name(action)
	help.text = "%s %s %s %s move   %s sprint   %s sneak   %s jump\n" % [k.call("forward"), k.call("left"), k.call("back"), k.call("right"), k.call("sprint"), k.call("sneak"), k.call("jump")]
	help.text += "Click: attack / gather   Right click: block   %s: shoot\n" % k.call("shoot")
	help.text += "%s: use / feed / fish / drink   %s: take apart\n" % [k.call("use"), k.call("take_apart")]
	help.text += "%s: craft, build, skills, settings   %s: eat   %s: bandage   %s: trade\n" % [k.call("menu"), k.call("eat"), k.call("bandage"), k.call("trade")]
	help.text += "%s: civilization   %s: map   %s: view   %s: sound on/off\n" % [k.call("civ"), k.call("map"), k.call("view"), k.call("mute")]
	help.text += "Esc: release mouse, then Q: quit to menu"


# --- Fishing ----------------------------------------------------------------

## The row of keys to press while a fish is on the line.
func _build_fishing() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.visible = false
	add_child(center)
	fish_panel = center

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	# Pushes the keys below the crosshair.
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, 300.0)
	box.add_child(gap)
	var title := _label(box, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_CENTER, 22)
	title.text = "A fish is on the line! Press the keys in order"
	fish_row = HBoxContainer.new()
	fish_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fish_row.add_theme_constant_override("separation", 8)
	fish_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(fish_row)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.75, 0.95)
	fill.set_corner_radius_all(5)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	back.set_corner_radius_all(5)
	fish_bar = ProgressBar.new()
	fish_bar.custom_minimum_size = Vector2(360.0, 14.0)
	fish_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fish_bar.show_percentage = false
	fish_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fish_bar.add_theme_stylebox_override("fill", fill)
	fish_bar.add_theme_stylebox_override("background", back)
	box.add_child(fish_bar)

	# Done, current, and still to come.
	for color in [Color(0.2, 0.6, 0.3, 0.95), Color(1.0, 0.82, 0.25, 0.98), Color(0.05, 0.08, 0.1, 0.8)]:
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(8)
		fish_styles.append(style)


func _update_fishing() -> void:
	var biting: bool = player.fishing == player.Fishing.BITE and not menu_open
	fish_panel.visible = biting
	if not biting:
		return
	if fish_shown != player.fish_keys:
		fish_shown = player.fish_keys.duplicate()
		for old in fish_labels:
			old.queue_free()
		fish_labels.clear()
		for key in fish_shown:
			var l := Label.new()
			l.text = key
			l.custom_minimum_size = Vector2(58.0, 58.0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 32)
			fish_row.add_child(l)
			fish_labels.append(l)
	for i in fish_labels.size():
		var state: int = 0 if i < player.fish_index else (1 if i == player.fish_index else 2)
		fish_labels[i].add_theme_stylebox_override("normal", fish_styles[state])
		fish_labels[i].add_theme_color_override("font_color", Color.BLACK if state == 1 else Color.WHITE)
	fish_bar.value = player.fish_progress * 100.0


# --- Crafting and building menu ---------------------------------------------

func toggle_menu() -> void:
	if menu_open:
		close_menu()
		if player.capture_mouse:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		chest_panel.visible = false
		menu_open = true
		menu.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		refresh_menu()


## The wheel scrolls the open menu's list wherever the pointer is: the list
## under it if there is one, otherwise whichever list is showing.
func _input(event: InputEvent) -> void:
	if not menu_open or not menu.visible or not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index != MOUSE_BUTTON_WHEEL_UP and event.button_index != MOUSE_BUTTON_WHEEL_DOWN:
		return
	var pick: ScrollContainer = null
	for list in menu.find_children("*", "ScrollContainer", true, false):
		if list.is_visible_in_tree() and (pick == null or list.get_global_rect().has_point(event.position)):
			pick = list
	if pick != null:
		pick.scroll_vertical += 70 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -70
	get_viewport().set_input_as_handled()


func close_menu() -> void:
	menu_open = false
	menu.visible = false
	chest_panel.visible = false
	chest_id = -1
	market.close()
	civ.close()
	if settings.visible:
		settings.visible = false
		Settings.save_file()


## Show one of the other panels in place of whatever is open.
func open_panel(panel: Control) -> void:
	close_menu()
	menu_open = true
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## The server has sent what is in a chest: show it beside what you carry.
func show_chest(id: int, items: Dictionary, title: String = "Chest") -> void:
	if id != chest_id and menu_open:
		close_menu()
	chest_title.text = title
	chest_id = id
	chest_items = items
	menu_open = true
	chest_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill_chest()


func _fill_chest() -> void:
	var sides := [player.inventory, chest_items]
	for side in 2:
		var column: VBoxContainer = chest_columns[side]
		for old in column.get_children():
			old.queue_free()
		var any := false
		for item in sides[side]:
			var amount: int = sides[side][item]
			if amount <= 0:
				continue
			any = true
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			column.add_child(row)
			var label := Label.new()
			label.text = "%s  x%d" % [item, amount]
			label.custom_minimum_size = Vector2(230.0, 0.0)
			row.add_child(label)
			for all in [false, true]:
				var move: int = amount if all else 1
				var b := Button.new()
				b.text = "All" if all else "1"
				b.custom_minimum_size = Vector2(54.0, 34.0)
				b.focus_mode = Control.FOCUS_NONE
				b.pressed.connect(_on_chest_move.bind(side, item, move))
				row.add_child(b)
		if not any:
			var empty := Label.new()
			empty.text = "(nothing)"
			empty.modulate = Color(1.0, 1.0, 1.0, 0.6)
			column.add_child(empty)


func _on_chest_move(side: int, item: String, amount: int) -> void:
	player.world.request("chest_put" if side == 0 else "chest_take", [chest_id, item, amount])


func _build_chest() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.visible = false
	add_child(center)
	chest_panel = center

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.11, 0.11, 0.93)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Chest"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	chest_title = title
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 30)
	box.add_child(columns)
	for heading in ["You carry  (click to put in)", "Stored  (click to take out)"]:
		var side := _column(columns, heading)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(370.0, 420.0)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		side.add_child(scroll)
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 4)
		scroll.add_child(list)
		chest_columns.append(list)
	var hint := Label.new()
	hint.text = "Tab or Esc closes this. What is stored stays there when you die."
	hint.modulate = Color(1.0, 1.0, 1.0, 0.65)
	box.add_child(hint)


## Grey out what the player cannot make right now, and say why.
func refresh_menu() -> void:
	if chest_panel.visible:
		_fill_chest()
	market.refresh()
	civ.refresh()
	for i in craft_buttons.size():
		var recipe: Dictionary = Items.RECIPES[i]
		var problem: String = player.world.craft_problem(recipe, player.inventory, player.skills, player.global_position)
		var title: String = recipe["item"] + ("  (owned)" if problem == "Owned" else "")
		var note: String = recipe["info"] if problem in ["", "Owned", "Not enough materials"] else problem
		craft_buttons[i].text = "%s\n%s  -  %s" % [title, Items.cost_text(recipe["cost"]), note]
		craft_buttons[i].disabled = problem != ""
		# Something owned and worn can be mended for half the materials.
		if problem == "Owned" and player.condition(recipe["item"]) < 1.0:
			var mend: String = player.world.repair_problem(recipe, player.inventory, player.wear, player.global_position)
			craft_buttons[i].text = "%s  (owned, %d%% left)\nRepair: %s%s" % [recipe["item"], ceili(player.condition(recipe["item"]) * 100.0), Items.cost_text(Items.repair_cost(recipe)), "" if mend == "" else "  -  " + mend]
			craft_buttons[i].disabled = mend != ""
	for i in build_buttons.size():
		var piece: Dictionary = StructureScript.PIECES[StructureScript.ORDER[i]]
		build_buttons[i].disabled = not Items.can_afford(player.inventory, piece["cost"])
	for skill in Skills.NAMES:
		var xp: int = player.skills.get(skill, 0)
		skill_labels[skill].text = "%s   %d" % [skill, Skills.level(xp)]
		skill_bars[skill].value = Skills.progress(xp) * 100.0
		skill_bars[skill].tooltip_text = "%d xp. %s" % [xp, Skills.INFO[skill]]


func _build_menu() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.visible = false
	add_child(center)
	menu = center

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.11, 0.11, 0.93)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Craft, build, and skills"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	box.add_child(columns)

	# The list of recipes is long, so it scrolls.
	var craft_side := _column(columns, "Craft")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(400.0, 500.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	craft_side.add_child(scroll)
	var craft := VBoxContainer.new()
	craft.add_theme_constant_override("separation", 6)
	scroll.add_child(craft)
	for i in Items.RECIPES.size():
		var b := _menu_button(craft)
		b.pressed.connect(_on_craft.bind(i))
		craft_buttons.append(b)

	var build := _column(columns, "Build")
	for kind in StructureScript.ORDER:
		var piece: Dictionary = StructureScript.PIECES[kind]
		var b := _menu_button(build)
		b.text = "%s\n%s  -  %s" % [piece["name"], Items.cost_text(piece["cost"]), piece["info"]]
		b.pressed.connect(_on_build.bind(kind))
		build_buttons.append(b)

	var learned := _column(columns, "Skills")
	for skill in Skills.NAMES:
		skill_labels[skill] = Label.new()
		learned.add_child(skill_labels[skill])
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(200.0, 10.0)
		bar.show_percentage = false
		learned.add_child(bar)
		skill_bars[skill] = bar

	var hint := Label.new()
	hint.text = "Tab or Esc closes this. Press T beside another player to trade, C for your civilization, N for the map. Better trees and ore lie further from the middle of the island. Point at a skill's bar for what it does."
	hint.modulate = Color(1.0, 1.0, 1.0, 0.65)
	box.add_child(hint)
	var gear := Button.new()
	gear.text = "Settings: mouse, sound, view, and keys"
	gear.focus_mode = Control.FOCUS_NONE
	gear.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	gear.pressed.connect(func():
		open_panel(settings)
		settings.open())
	box.add_child(gear)


func _column(parent: Control, heading: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	parent.add_child(col)
	var label := Label.new()
	label.text = heading
	label.add_theme_font_size_override("font_size", 20)
	label.modulate = Color(1.0, 0.85, 0.5)
	col.add_child(label)
	return col


func _menu_button(parent: Control) -> Button:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(380.0, 54.0)
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	return b


func _on_craft(index: int) -> void:
	player.craft(index)
	refresh_menu()


func _on_build(kind: String) -> void:
	close_menu()
	if player.capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.start_building(kind)


func _label(parent: Control, h_flag: int, v_flag: int, font_size: int) -> Label:
	var label := Label.new()
	label.size_flags_horizontal = h_flag
	label.size_flags_vertical = v_flag
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("outline_size", 6)
	parent.add_child(label)
	return label


func _bar(parent: Control, title: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var label := _label(row, Control.SIZE_FILL, Control.SIZE_SHRINK_CENTER, 16)
	label.text = title
	label.custom_minimum_size = Vector2(76.0, 0.0)

	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(5)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	back.set_corner_radius_all(5)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(230.0, 18.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	row.add_child(bar)
	bars[title] = bar
