extends Control
## What something sold for at the exchange, day by day: a bar from the
## lowest price of the day to the highest, a mark at the average, and a line
## through the averages. Days with no sale are left empty.

const Ui := preload("res://src/ui.gd")

## How many days across.
var span := 14
## Each is [days ago, lowest, highest, average, how many sold].
var rows: Array = []
## Which day the pointer is over, as days ago, or -1 for none.
var pointed := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(func():
		pointed = -1
		queue_redraw())


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		point_at(event.position.x)


## Note the day under a place across the chart.
func point_at(x: float) -> void:
	var left := 34.0
	var slot: float = (size.x - left) / span
	var now: int = span - 1 - int(floor((x - left) / slot)) if x >= left and x < size.x else -1
	if now != pointed:
		pointed = now
		queue_redraw()


## What a day's sales were, in words, or "" for no day.
func words_for(days_ago: int) -> String:
	if days_ago < 0:
		return ""
	var when: String = "Today" if days_ago == 0 else ("Yesterday" if days_ago == 1 else "%d days ago" % days_ago)
	for row in rows:
		if int(row[0]) == days_ago:
			if int(row[1]) == int(row[2]):
				return "%s: %d sold at %d" % [when, int(row[4]), int(row[1])]
			return "%s: %d sold, from %d to %d, about %d" % [when, int(row[4]), int(row[1]), int(row[2]), roundi(row[3])]
	return "%s: no sales" % when


func show_rows(new_rows: Array, days: int) -> void:
	rows = new_rows
	span = maxi(days, 2)
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var left := 34.0
	var top := 6.0
	var bottom: float = size.y - 20.0
	var slot: float = (size.x - left) / span
	draw_rect(Rect2(left, top - 4.0, size.x - left, bottom - top + 8.0), Ui.SUNK)
	draw_string(font, Vector2(left, size.y - 4.0), "%d days ago" % (span - 1), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Ui.DIM)
	draw_string(font, Vector2(left, size.y - 4.0), "today", HORIZONTAL_ALIGNMENT_RIGHT, size.x - left, 12, Ui.DIM)
	if rows.is_empty():
		draw_string(font, Vector2(left, (top + bottom) * 0.5 + 5.0), "no sales", HORIZONTAL_ALIGNMENT_CENTER, size.x - left, 13, Ui.DIM)
		return
	# The day under the pointer is lit, and its figures are written in
	# place of the words under the chart.
	if pointed >= 0 and pointed < span:
		draw_rect(Rect2(left + (span - 1 - pointed) * slot, top - 4.0, slot, bottom - top + 8.0), Color(Ui.TEXT, 0.08))
		draw_rect(Rect2(left, bottom + 5.0, size.x - left, 16.0), Ui.PANEL)
		draw_string(font, Vector2(left, size.y - 4.0), words_for(pointed), HORIZONTAL_ALIGNMENT_CENTER, size.x - left, 12, Ui.TEXT)
	var low: int = rows[0][1]
	var high: int = rows[0][2]
	for row in rows:
		low = mini(low, row[1])
		high = maxi(high, row[2])
	draw_string(font, Vector2(0.0, top + 9.0), str(high), HORIZONTAL_ALIGNMENT_RIGHT, left - 6.0, 12, Ui.DIM)
	if high > low:
		draw_string(font, Vector2(0.0, bottom + 2.0), str(low), HORIZONTAL_ALIGNMENT_RIGHT, left - 6.0, 12, Ui.DIM)
	var line := PackedVector2Array()
	for row in rows:
		var x: float = left + (span - 1 - int(row[0]) + 0.5) * slot
		var y_low: float = _height(row[1], low, high, top, bottom)
		var y_high: float = _height(row[2], low, high, top, bottom)
		var wide: float = minf(slot * 0.5, 10.0)
		draw_rect(Rect2(x - wide * 0.5, y_high - 1.5, wide, y_low - y_high + 3.0), Color(Ui.ACCENT, 0.4))
		line.append(Vector2(x, _height(row[3], low, high, top, bottom)))
	if line.size() > 1:
		draw_polyline(line, Ui.ACCENT, 1.5, true)
	for point in line:
		draw_circle(point, 3.0, Color.WHITE)


func _height(price: float, low: int, high: int, top: float, bottom: float) -> float:
	if high == low:
		return (top + bottom) * 0.5
	return lerpf(bottom, top, (price - low) / float(high - low))
