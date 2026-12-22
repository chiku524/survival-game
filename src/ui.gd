extends RefCounted
## The one look shared by every menu: its colors, the theme that gives
## buttons, boxes, sliders, and lists their shape, and the few pieces every
## window is built from.

const INK := Color("0a142b")
const PANEL := Color("11203af8")
const RAISED := Color("213958")
const RAISED_HOVER := Color("315777")
const RAISED_DOWN := Color("142942")
const SUNK := Color("081429e8")
const LINE := Color("365273")
## The edge of something to click, a little brighter than a plain line.
const EDGE := Color("5881a0")
const ACCENT := Color("ffd58c")
const ACCENT_HOVER := Color("ffe7b8")
const TEXT := Color("f3f5ff")
const DIM := Color("b3cbe0")
const GOOD := Color("70e5c9")
const WARN := Color("ffb763")
const BAD := Color("ff7e84")

static var made: Theme


## A flat rounded box, with an edge if a color for one is given.
static func box(color: Color, radius: int, pad_x: float, pad_y: float, edge: Color = Color(0, 0, 0, 0), edge_width: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	if edge_width > 0:
		style.set_border_width_all(edge_width)
		style.border_color = edge
	return style


## The theme, made once and set on the game's window so every control has it.
static func theme() -> Theme:
	if made != null:
		return made
	var t := Theme.new()
	t.default_font_size = 16

	t.set_color("font_color", "Label", TEXT)

	t.set_stylebox("normal", "Button", box(RAISED, 7, 14.0, 7.0, EDGE, 1))
	t.set_stylebox("hover", "Button", box(RAISED_HOVER, 7, 14.0, 7.0, ACCENT.darkened(0.35), 1))
	t.set_stylebox("pressed", "Button", box(RAISED_DOWN, 7, 14.0, 7.0, ACCENT, 1))
	t.set_stylebox("disabled", "Button", box(Color(RAISED, 0.45), 7, 14.0, 7.0, Color(LINE, 0.5), 1))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 7, 14.0, 7.0, ACCENT, 1))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", ACCENT_HOVER)
	t.set_stylebox("hover_pressed", "Button", box(RAISED_HOVER, 7, 14.0, 7.0, ACCENT, 1))
	t.set_color("font_hover_pressed_color", "Button", ACCENT_HOVER)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color(DIM, 0.6))

	var bare := box(Color(0, 0, 0, 0), 6, 6.0, 5.0)
	for part in ["normal", "pressed", "disabled", "hover_pressed", "focus"]:
		t.set_stylebox(part, "CheckBox", bare)
	t.set_stylebox("hover", "CheckBox", box(Color(RAISED, 0.7), 6, 6.0, 5.0))
	t.set_color("font_color", "CheckBox", TEXT)
	t.set_color("font_pressed_color", "CheckBox", TEXT)
	t.set_color("font_hover_color", "CheckBox", Color.WHITE)
	t.set_color("font_hover_pressed_color", "CheckBox", Color.WHITE)
	t.set_constant("h_separation", "CheckBox", 8)
	for part in ["unchecked", "unchecked_disabled"]:
		t.set_icon(part, "CheckBox", tick_box(false))
	for part in ["checked", "checked_disabled"]:
		t.set_icon(part, "CheckBox", tick_box(true))

	t.set_stylebox("normal", "LineEdit", box(SUNK, 7, 12.0, 8.0, EDGE, 1))
	t.set_stylebox("focus", "LineEdit", box(SUNK, 7, 12.0, 8.0, ACCENT, 1))
	t.set_stylebox("read_only", "LineEdit", box(Color(SUNK, 0.4), 7, 12.0, 8.0, Color(LINE, 0.5), 1))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", Color(DIM, 0.75))
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_color("selection_color", "LineEdit", Color(ACCENT, 0.35))

	t.set_stylebox("background", "ProgressBar", box(LINE, 4, 0.0, 0.0))
	t.set_stylebox("fill", "ProgressBar", box(ACCENT, 4, 0.0, 0.0))

	t.set_stylebox("slider", "HSlider", box(LINE, 3, 0.0, 3.0))
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT.darkened(0.2), 3, 0.0, 3.0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT, 3, 0.0, 3.0))

	# Thin scroll bars that brighten under the pointer.
	for bar in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", bar, box(Color(SUNK, 0.6), 3, 3.0, 3.0))
		t.set_stylebox("grabber", bar, box(LINE.lightened(0.12), 3, 3.0, 3.0))
		t.set_stylebox("grabber_highlight", bar, box(ACCENT.darkened(0.25), 3, 3.0, 3.0))
		t.set_stylebox("grabber_pressed", bar, box(ACCENT, 3, 3.0, 3.0))

	t.set_stylebox("panel", "TooltipPanel", box(INK, 6, 10.0, 7.0, LINE, 1))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", 14)
	made = t
	return t


## The little square of a check box, empty or ticked.
static func tick_box(on: bool) -> ImageTexture:
	var n := 18
	var image := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var corner: bool = (x == 0 or x == n - 1) and (y == 0 or y == n - 1)
			var rim: bool = x < 2 or y < 2 or x >= n - 2 or y >= n - 2
			var color: Color = ACCENT if on else (EDGE.lightened(0.15) if rim else SUNK)
			image.set_pixel(x, y, Color(0, 0, 0, 0) if corner else color)
	if on:
		# The tick: a short stroke down, then a long one up.
		for stroke in [[Vector2(4.0, 9.0), Vector2(7.5, 12.5)], [Vector2(7.5, 12.5), Vector2(13.5, 5.0)]]:
			for step in 30:
				var at: Vector2 = stroke[0].lerp(stroke[1], step / 29.0)
				for dy in 2:
					for dx in 2:
						image.set_pixel(int(at.x) + dx, int(at.y) + dy, Color(0.12, 0.09, 0.04))
	return ImageTexture.create_from_image(image)


## The look of a window's own panel.
static func panel_style(pad: float = 26.0) -> StyleBoxFlat:
	var style := box(PANEL, 10, pad, pad - 4.0, EDGE, 1)
	style.border_width_top = 3
	style.corner_radius_top_right = 22
	style.corner_radius_bottom_left = 22
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 28
	style.shadow_offset = Vector2(0.0, 8.0)
	return style


## A window in the middle of the screen, with the game dimmed behind it, a
## title, and a way to close it. Returns the box to fill. Its metas are
## "root" (the control to show and hide), "title" (the title's label), and
## "header" (the row the title is in).
static func window(parent: Node, title: String, on_close: Callable = Callable(), close_text: String = "Close") -> VBoxContainer:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	# A theme does not pass down through a canvas layer, so each window has it.
	root.theme = theme()
	parent.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(INK, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", panel_style())
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	panel.add_child(content)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	content.add_child(header)
	var name_label := Label.new()
	name_label.text = title
	name_label.add_theme_font_size_override("font_size", 27)
	name_label.add_theme_color_override("font_color", Color.WHITE)
	header.add_child(name_label)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	if on_close.is_valid():
		var shut := quiet(Button.new())
		shut.text = close_text
		shut.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		shut.pressed.connect(on_close)
		header.add_child(shut)
	content.add_child(rule())

	content.set_meta("root", root)
	content.set_meta("title", name_label)
	content.set_meta("header", header)
	return content


## A hairline across a window.
static func rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = LINE
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## A small heading over a part of a window.
static func heading(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text.to_upper()
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", ACCENT)
	parent.add_child(label)
	return label


## A column with a heading over it.
static func column(parent: Control, text: String, width: float = 0.0) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size = Vector2(width, 0.0)
	parent.add_child(col)
	heading(col, text)
	return col


## Quieter words: notes, hints, and what is empty.
static func hint(parent: Control, text: String, width: float = 0.0) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", DIM)
	if width > 0.0:
		label.custom_minimum_size = Vector2(width, 0.0)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


## A list that scrolls, inside a sunken well. Returns the box to put rows in.
static func list(parent: Control, size: Vector2) -> VBoxContainer:
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", box(SUNK, 9, 6.0, 6.0, Color(LINE, 0.6), 1))
	parent.add_child(well)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	well.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 4)
	scroll.add_child(rows)
	return rows


## One line of a list: words on the left, and room for buttons on the right.
static func row(parent: Control, text: String, note: String = "") -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	parent.add_child(line)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	line.add_child(words)
	var label := Label.new()
	label.text = text
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_constant_override("line_spacing", 0)
	words.add_child(label)
	if note != "":
		var under := hint(words, note)
		under.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(2.0, 0.0)
	line.add_child(pad)
	line.move_child(pad, 0)
	return line


## A small button for a row of a list.
static func small(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size = Vector2(46.0, 32.0)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## The one button in a window that is the usual thing to press.
static func primary(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", box(ACCENT, 7, 16.0, 8.0))
	b.add_theme_stylebox_override("hover", box(ACCENT_HOVER, 7, 16.0, 8.0))
	b.add_theme_stylebox_override("pressed", box(ACCENT.darkened(0.15), 7, 16.0, 8.0))
	b.add_theme_stylebox_override("disabled", box(Color(ACCENT, 0.25), 7, 16.0, 8.0))
	for part in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(part, Color(0.12, 0.09, 0.04))
	b.add_theme_color_override("font_disabled_color", Color(0.12, 0.09, 0.04, 0.6))
	return b


## A button that stays out of the way until pointed at.
static func quiet(b: Button) -> Button:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), 7, 12.0, 6.0, LINE, 1))
	b.add_theme_color_override("font_color", DIM)
	return b


## A button that stays down while it is the one chosen, for picking a kind.
static func chip(parent: Control, text: String, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), 14, 11.0, 4.0, LINE, 1))
	b.add_theme_stylebox_override("hover", box(RAISED, 14, 11.0, 4.0, LINE, 1))
	b.add_theme_stylebox_override("pressed", box(Color(ACCENT, 0.16), 14, 11.0, 4.0, ACCENT, 1))
	b.add_theme_color_override("font_color", DIM)
	parent.add_child(b)
	return b


## A card to click: a name with a short word of standing beside it, and one
## or two quieter lines under. Returns the button; its metas "name", "tag",
## and "lines" (an array of labels) are there to be written to.
static func card(parent: Control, lines: int, height: float) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	parent.add_child(b)
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 13)
	pad.add_theme_constant_override("margin_right", 13)
	pad.add_theme_constant_override("margin_top", 7)
	pad.add_theme_constant_override("margin_bottom", 7)
	b.add_child(pad)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 1)
	pad.add_child(stack)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(top)
	var name_label := Label.new()
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(name_label)
	var tag := Label.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_font_size_override("font_size", 13)
	top.add_child(tag)
	var under: Array = []
	for i in lines:
		var l := Label.new()
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", DIM if i > 0 else TEXT.darkened(0.12))
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		stack.add_child(l)
		under.append(l)
	b.set_meta("name", name_label)
	b.set_meta("tag", tag)
	b.set_meta("lines", under)
	return b


## Write a card: its name, its standing and that word's color, and its lines.
static func write_card(b: Button, title: String, tag: String, tag_color: Color, lines: Array, usable: bool) -> void:
	# Inventory and XP updates often arrive together. Avoid relaying out
	# every unchanged card and reapplying its theme on the second refresh.
	var content := [title, tag, tag_color, lines, usable]
	if b.has_meta("card_content") and b.get_meta("card_content") == content:
		return
	b.set_meta("card_content", content)
	b.get_meta("name").text = title
	b.get_meta("tag").text = tag
	b.get_meta("tag").add_theme_color_override("font_color", tag_color)
	var under: Array = b.get_meta("lines")
	for i in under.size():
		under[i].text = lines[i] if i < lines.size() else ""
	b.disabled = not usable
	b.get_meta("name").add_theme_color_override("font_color", Color.WHITE if usable else DIM)
	b.tooltip_text = "\n".join(PackedStringArray(lines))
