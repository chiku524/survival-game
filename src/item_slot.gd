extends Control
## One square of the inventory: a picture of a thing, how many there are,
## how worn it is, and the key it is on if it has one.

const Icons := preload("res://src/item_icon.gd")
const Gear := preload("res://src/equipment.gd")
const Ui := preload("res://src/ui.gd")

## Clicked: `button` is MOUSE_BUTTON_LEFT or MOUSE_BUTTON_RIGHT.
signal chosen(button: int)

var item := ""
var amount := 0
## Life left, 1 for new or for things that do not wear.
var left := 1.0
## The key this square is on, written in its corner.
var key := ""
## Written across an empty square to say what belongs there.
var caption := ""
## Picked out: the thing chosen in the list, or the thing in the hand.
var marked := false
var over := false


func _init(side: float = 64.0, clicks: bool = true) -> void:
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_STOP if clicks else Control.MOUSE_FILTER_IGNORE
	if clicks:
		mouse_entered.connect(func():
			over = true
			queue_redraw())
		mouse_exited.connect(func():
			over = false
			queue_redraw())


## Show a thing here; "" empties the square.
func put(new_item: String, new_amount: int = 0, new_left: float = 1.0, new_marked: bool = false) -> void:
	if new_item == item and new_amount == amount and is_equal_approx(new_left, left) and new_marked == marked:
		return
	item = new_item
	amount = new_amount
	left = new_left
	marked = new_marked
	tooltip_text = item + (" · " + Gear.Catalog.RARITIES[Gear.rarity(item)] if item != "" else "")
	# The whole square fades when what was on it has run out.
	self_modulate.a = 0.4 if item != "" and amount <= 0 else 1.0
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		chosen.emit(event.button_index)
		accept_event()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var edge: Color = Ui.ACCENT if marked else (Ui.EDGE if over else Color(Ui.EDGE, 0.86))
	draw_style_box(Ui.box(Ui.RAISED_HOVER if over and item != "" else Color(Ui.INK, 0.82), 6, 0.0, 0.0, edge, 2 if marked else 1), box)
	if marked:
		draw_line(Vector2(9, size.y - 3), Vector2(size.x - 9, size.y - 3), Ui.ACCENT, 2.0)
	elif item == "" and caption == "" and key != "":
		var c := size * 0.5
		draw_polyline(PackedVector2Array([c + Vector2.UP*6,c + Vector2.RIGHT*4,c + Vector2.DOWN*6,c + Vector2.LEFT*4,c + Vector2.UP*6]), Color(Ui.EDGE,0.56),1.3,true)
	var font: Font = get_theme_default_font()
	var small: int = maxi(int(size.x * 0.2), 11)
	if item == "":
		if caption != "":
			draw_string(font, Vector2(0.0, size.y * 0.5 + small * 0.35), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, small, Color(Ui.DIM, 0.75))
	else:
		if Gear.rarity(item) > 0:
			var inks := [Color("bc93ff"), Color("76fff2"), Color("ffdd91")] if Gear.rarity(item) == 6 else [Gear.tint(item)]
			var step := (size.x - 16.0) / inks.size()
			for i in inks.size():
				draw_line(Vector2(8 + i * step, 3), Vector2(8 + (i + 1) * step, 3), inks[i], 2)
		# Something that has run out stays on its key, faintly, until replaced.
		var gone: bool = amount <= 0
		var inset: float = size.x * 0.12
		Icons.draw(self, item, Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0))
		if amount > 1:
			var text: String = str(amount) if amount < 10000 else "%dk" % (amount / 1000)
			draw_string_outline(font, Vector2(0.0, size.y - 5.0), text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 5.0, small, 4, Color(0.0, 0.0, 0.0, 0.9))
			draw_string(font, Vector2(0.0, size.y - 5.0), text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 5.0, small, Color.WHITE)
		if left < 1.0 and not gone:
			var bar := Rect2(5.0, size.y - 7.0, size.x - 10.0, 3.0)
			if amount > 1:
				bar.position.y = 4.0
			draw_rect(bar, Color(0.0, 0.0, 0.0, 0.7))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(left, 0.0, 1.0), bar.size.y)), Ui.GOOD if left > 0.5 else (Ui.WARN if left > 0.2 else Ui.BAD))
	if key != "":
		draw_string_outline(font, Vector2(5.0, small + 2.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1.0, small, 4, Color(0.0, 0.0, 0.0, 0.9))
		draw_string(font, Vector2(5.0, small + 2.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1.0, small, Ui.ACCENT if marked else Ui.DIM)
