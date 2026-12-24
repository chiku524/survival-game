extends Control
## The settings screen: mouse, sound, view, and keys. Used from the start
## menu and from inside the game.

const Settings := preload("res://src/settings.gd")
const Ui := preload("res://src/ui.gd")

signal closed

var key_buttons := {}
## The action waiting for a key press, or "".
var waiting := ""
var sliders := {}
var readouts := {}
var full_box: CheckBox
var gpu_box: CheckBox
var preset: OptionButton
var effects: MenuButton
var frame_limit: OptionButton
var guide_box: CheckBox
var note: Label
## What is behind the window; the start menu makes it solid.
var backdrop: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var box := Ui.window(self, "Settings", close, "Done")
	var root: Control = box.get_meta("root")
	root.visible = true
	backdrop = root.get_child(0)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 34)
	box.add_child(columns)
	var left := Ui.column(columns, "Play", 320.0)
	left.add_theme_constant_override("separation", 10)
	_slider(left, "sensitivity", "Mouse speed", 0.2, 3.0, 0.05)
	_slider(left, "volume", "Sound level", 0.0, 1.0, 0.05)
	_slider(left, "music", "Music", 0.0, 1.0, 0.05)
	_slider(left, "fov", "Field of view", 60.0, 100.0, 1.0)
	full_box = CheckBox.new()
	full_box.text = "Full screen"
	full_box.focus_mode = Control.FOCUS_NONE
	full_box.toggled.connect(func(on: bool): Settings.fullscreen = on; _changed())
	left.add_child(full_box)
	gpu_box = CheckBox.new()
	gpu_box.text = "Reduce GPU load (60 FPS cap)"
	gpu_box.tooltip_text = "Render the 3D world at up to 80% resolution with simpler lighting and shadows. Menus stay sharp."
	gpu_box.focus_mode = Control.FOCUS_NONE
	gpu_box.toggled.connect(func(on: bool):
		Settings.reduce_gpu_load = on
		_refresh_graphics())
	left.add_child(gpu_box)
	var quality_row := HBoxContainer.new()
	left.add_child(quality_row)
	var label_graphics := Label.new()
	label_graphics.text = "Graphics"
	quality_row.add_child(label_graphics)
	preset = OptionButton.new()
	preset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preset.tooltip_text = "Choosing a preset resets individual effects. High uses the original resolution. Ultra and Cinematic increase shadows and anti-aliasing."
	for title in Settings.PRESETS:
		preset.add_item(title)
	preset.item_selected.connect(func(index: int):
		Settings.choose_quality(index)
		_refresh_graphics())
	quality_row.add_child(preset)
	effects = MenuButton.new()
	effects.tooltip_text = "Choose individual effects. An asterisk marks a customized preset."
	var popup := effects.get_popup()
	popup.hide_on_checkable_item_selection = false
	for key in Settings.EFFECTS:
		popup.add_check_item(Settings.EFFECTS[key])
	popup.index_pressed.connect(func(index: int):
		Settings.toggle_effect(Settings.EFFECTS.keys()[index])
		_refresh_graphics())
	quality_row.add_child(effects)
	var pacing := HBoxContainer.new()
	left.add_child(pacing)
	var caption := Label.new()
	caption.text = "Gameplay FPS limit"
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pacing.add_child(caption)
	frame_limit = OptionButton.new()
	frame_limit.focus_mode = Control.FOCUS_NONE
	frame_limit.tooltip_text = "120 FPS temporarily drops to 90 during heavy rendering or 60 after a severe stall. Reduce GPU load caps all settings at 60 FPS."
	for fps in Settings.FPS_LIMITS:
		frame_limit.add_item(str(fps) if fps else "Unlimited", fps)
	frame_limit.item_selected.connect(func(index: int): Settings.fps_limit = frame_limit.get_item_id(index))
	pacing.add_child(frame_limit)
	guide_box = CheckBox.new()
	guide_box.text = "Show the first steps guide"
	guide_box.focus_mode = Control.FOCUS_NONE
	guide_box.toggled.connect(func(on: bool): Settings.tutorial = on; _changed())
	left.add_child(guide_box)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(gap)
	var reset := Ui.quiet(Button.new())
	reset.text = "Put everything back as it was at first"
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(func(): Settings.defaults(); _changed(); refresh())
	left.add_child(reset)

	var right := Ui.column(columns, "Keys")
	note = Ui.hint(right, "")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	right.add_child(grid)
	for action in Settings.ACTIONS:
		var label := Label.new()
		label.text = action[1]
		label.custom_minimum_size = Vector2(170.0, 0.0)
		grid.add_child(label)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(120.0, 32.0)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(_on_pick.bind(action[0]))
		grid.add_child(b)
		key_buttons[action[0]] = b


func open() -> void:
	visible = true
	refresh()


func close() -> void:
	waiting = ""
	visible = false
	Settings.save_file()
	closed.emit()


func _refresh_graphics() -> void:
	preset.select(Settings.quality)
	preset.disabled = Settings.reduce_gpu_load
	effects.disabled = Settings.reduce_gpu_load
	frame_limit.disabled = Settings.reduce_gpu_load
	effects.text = "Effects" if Settings.overrides.is_empty() else "Effects *"
	var index := 0
	for key in Settings.EFFECTS:
		effects.get_popup().set_item_checked(index, Settings.effect(key))
		index += 1


func refresh() -> void:
	for id in sliders:
		sliders[id].set_value_no_signal(Settings.value(id))
		_read(id)
	full_box.set_pressed_no_signal(Settings.fullscreen)
	gpu_box.set_pressed_no_signal(Settings.reduce_gpu_load)
	frame_limit.select(Settings.FPS_LIMITS.find(Settings.fps_limit))
	_refresh_graphics()
	guide_box.set_pressed_no_signal(Settings.tutorial)
	for action in key_buttons:
		var b: Button = key_buttons[action]
		b.text = "Press a key..." if action == waiting else Settings.key_name(action)
		# The key being changed stands out from the rest.
		if action == waiting:
			b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT, 0.18), 7, 14.0, 7.0, Ui.ACCENT, 1))
			b.add_theme_color_override("font_color", Ui.ACCENT_HOVER)
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_color_override("font_color")
	if waiting != "":
		note.text = "Press the key you want. Esc keeps the old one."
		note.add_theme_color_override("font_color", Ui.ACCENT)
	else:
		note.text = "Click a key to change it. The keys asked for while landing a fish stay as they are."
		note.add_theme_color_override("font_color", Ui.DIM)


## Write what a slider is set to beside its name.
func _read(id: String) -> void:
	var v: float = sliders[id].value
	match id:
		"volume", "music":
			readouts[id].text = "%d%%" % roundi(v * 100.0) if v > 0.0 or id == "volume" else "Off"
		"fov":
			readouts[id].text = "%d degrees" % roundi(v)
		_:
			readouts[id].text = "x %.2f" % v


func _changed() -> void:
	Settings.apply()


func _on_pick(action: String) -> void:
	waiting = action
	refresh()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if waiting != "":
		if event.physical_keycode != KEY_ESCAPE:
			Settings.bind(waiting, event.physical_keycode)
		waiting = ""
		refresh()
	elif event.physical_keycode == KEY_ESCAPE:
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func _slider(parent: Control, id: String, text: String, low: float, high: float, step: float) -> void:
	var top := HBoxContainer.new()
	parent.add_child(top)
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(label)
	var readout := Label.new()
	readout.add_theme_color_override("font_color", Ui.ACCENT)
	top.add_child(readout)
	readouts[id] = readout
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(320.0, 22.0)
	slider.value_changed.connect(func(v: float): Settings.put(id, v); _changed(); _read(id))
	parent.add_child(slider)
	sliders[id] = slider
