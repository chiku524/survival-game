extends CenterContainer
## The settings screen: mouse, sound, view, and keys. Used from the start
## menu and from inside the game.

const Settings := preload("res://src/settings.gd")

signal closed

var key_buttons := {}
## The action waiting for a key press, or "".
var waiting := ""
var sliders := {}
var full_box: CheckBox
var guide_box: CheckBox


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.11, 0.11, 0.97)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 30)
	box.add_child(columns)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.custom_minimum_size = Vector2(330.0, 0.0)
	columns.add_child(left)
	_slider(left, "sensitivity", "Mouse speed", 0.2, 3.0, 0.05)
	_slider(left, "volume", "Sound level", 0.0, 1.0, 0.05)
	_slider(left, "fov", "Field of view", 60.0, 100.0, 1.0)
	full_box = CheckBox.new()
	full_box.text = "Full screen"
	full_box.focus_mode = Control.FOCUS_NONE
	full_box.toggled.connect(func(on: bool): Settings.fullscreen = on; _changed())
	left.add_child(full_box)
	guide_box = CheckBox.new()
	guide_box.text = "Show the first steps guide"
	guide_box.focus_mode = Control.FOCUS_NONE
	guide_box.toggled.connect(func(on: bool): Settings.tutorial = on; _changed())
	left.add_child(guide_box)
	var note := Label.new()
	note.text = "Click a key on the right, then press\nthe key you want. Esc cancels.\nThe keys asked for while landing a\nfish cannot be changed."
	note.modulate = Color(1.0, 1.0, 1.0, 0.6)
	left.add_child(note)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	columns.add_child(grid)
	for action in Settings.ACTIONS:
		var label := Label.new()
		label.text = action[1]
		grid.add_child(label)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(110.0, 32.0)
		b.pressed.connect(_on_pick.bind(action[0]))
		grid.add_child(b)
		key_buttons[action[0]] = b

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_button(row, "Back", close)
	_button(row, "Everything as it was at first", func(): Settings.defaults(); _changed(); refresh())


func open() -> void:
	visible = true
	refresh()


func close() -> void:
	waiting = ""
	visible = false
	Settings.save_file()
	closed.emit()


func refresh() -> void:
	for id in sliders:
		sliders[id].set_value_no_signal(Settings.value(id))
	full_box.set_pressed_no_signal(Settings.fullscreen)
	guide_box.set_pressed_no_signal(Settings.tutorial)
	for action in key_buttons:
		key_buttons[action].text = "Press a key..." if action == waiting else Settings.key_name(action)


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
	var label := Label.new()
	label.text = text
	parent.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(300.0, 20.0)
	slider.value_changed.connect(func(v: float): Settings.put(id, v); _changed())
	parent.add_child(slider)
	sliders[id] = slider


func _button(parent: Control, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 36.0)
	b.pressed.connect(action)
	parent.add_child(b)
