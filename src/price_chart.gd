extends Control
## What something sold for at the exchange, day by day: a bar from the
## lowest price of the day to the highest, a mark at the average, and a line
## through the averages. Days with no sale are left empty.

const Ui := preload("res://src/ui.gd")

## How many days across.
var span := 14
## Each is [days ago, lowest, highest, average, how many sold].
var rows: Array = []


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
