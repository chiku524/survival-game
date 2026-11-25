extends Node
## The exchange panel and the player-to-player trade panel. Both only show
## what the server last sent and ask it for changes.

const Items := preload("res://src/items.gd")

var hud
var player
var exchange: Control
var trade: Control

## Exchange: the server's latest word, and the item being looked at.
var state := {}
var picked := "Wood"
var goods: VBoxContainer
var detail: Label
var amount_box: SpinBox
var price_box: SpinBox
var mine: VBoxContainer
var waiting: Label

var trade_state := {}
var trade_columns: Array[VBoxContainer] = []
var their_heading: Label
var trade_status: Label
var confirm: Button


func build() -> void:
	var box: VBoxContainer = _panel("Exchange")
	exchange = box.get_meta("root")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)

	goods = _list(hud._column(columns, "Goods"), Vector2(330.0, 470.0))

	var middle: VBoxContainer = hud._column(columns, "Buy or sell")
	middle.custom_minimum_size = Vector2(330.0, 0.0)
	detail = Label.new()
	middle.add_child(detail)
	amount_box = _number(middle, "How many", 1, 9999)
	price_box = _number(middle, "Coins each", 1, 100000)
	_button(middle, "Sell to the town now", _on_town_sell)
	_button(middle, "Offer to sell at this price", _on_offer.bind("sell"))
	_button(middle, "Offer to buy at this price", _on_offer.bind("buy"))
	var note := Label.new()
	note.text = "An offer is filled at once if someone\nhas a matching one, and otherwise waits,\neven while you are away. Sellers pay a\n5% fee. Tools cannot be sold here."
	note.modulate = Color(1.0, 1.0, 1.0, 0.6)
	middle.add_child(note)

	var right: VBoxContainer = hud._column(columns, "Your offers")
	mine = _list(right, Vector2(330.0, 300.0))
	waiting = Label.new()
	right.add_child(waiting)
	_button(right, "Collect", func(): player.world.request("collect"))

	box = _panel("Trade")
	trade = box.get_meta("root")
	columns = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)
	trade_columns.append(_list(hud._column(columns, "You carry  (click to offer)"), Vector2(300.0, 380.0)))
	trade_columns.append(_list(hud._column(columns, "You offer  (click to take back)"), Vector2(300.0, 380.0)))
	var theirs: VBoxContainer = hud._column(columns, "They offer")
	their_heading = theirs.get_child(0)
	trade_columns.append(_list(theirs, Vector2(300.0, 380.0)))
	trade_status = Label.new()
	box.add_child(trade_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	confirm = _button(row, "Confirm", func(): player.world.request("trade_ok"))
	_button(row, "Cancel", func(): hud.toggle_menu())


func is_open() -> bool:
	return exchange.visible or trade.visible


func close() -> void:
	if trade.visible:
		player.world.request("trade_cancel")
	exchange.visible = false
	trade.visible = false


# --- Exchange ---------------------------------------------------------------

func show_exchange(new_state: Dictionary) -> void:
	state = new_state
	if not exchange.visible:
		hud.open_panel(exchange)
	refresh()


## Redraw whichever panel is showing, after the server or inventory changes.
func refresh() -> void:
	if trade.visible:
		_fill_trade()
	if not exchange.visible:
		return
	for old in goods.get_children() + mine.get_children():
		old.queue_free()
	var book: Dictionary = state.get("book", {})
	for item in Items.ITEMS:
		if not Items.tradeable(item):
			continue
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.button_pressed = item == picked
		var last: int = book.get(item, {}).get("last", 0)
		b.text = "%s   you have %d%s" % [item, player.count(item), "" if last == 0 else "   last %d" % last]
		b.pressed.connect(_on_pick.bind(item))
		goods.add_child(b)

	var entry: Dictionary = book.get(picked, {})
	var lines := PackedStringArray([picked, "The town pays %d each" % Items.value_of(picked)])
	lines.append("Last sold for %s" % (str(entry["last"]) if entry.get("last", 0) > 0 else "-"))
	lines.append("Cheapest seller: %s" % ("%d each, %d on offer" % entry["sell"] if entry.has("sell") else "nobody"))
	lines.append("Best buyer: %s" % ("%d each, wants %d" % entry["buy"] if entry.has("buy") else "nobody"))
	lines.append("You have %d coins" % player.count("Coins"))
	detail.text = "\n".join(lines)

	for offer in state.get("mine", []):
		var row := HBoxContainer.new()
		mine.add_child(row)
		var label := Label.new()
		label.text = "%s %d %s at %d" % ["Selling" if offer[1] == "sell" else "Buying", offer[3], offer[2], offer[4]]
		label.custom_minimum_size = Vector2(240.0, 0.0)
		row.add_child(label)
		_button(row, "Cancel", func(): player.world.request("offer_cancel", offer[0]))
	var parts := PackedStringArray()
	var box: Dictionary = state.get("collect", {})
	for item in box:
		if int(box[item]) > 0:
			parts.append("%d %s" % [box[item], item])
	waiting.text = "Waiting for you: %s" % (", ".join(parts) if not parts.is_empty() else "nothing")


func _on_pick(item: String) -> void:
	picked = item
	# Start from the going rate, or what the town would pay.
	var entry: Dictionary = state.get("book", {}).get(item, {})
	price_box.value = entry["sell"][0] if entry.has("sell") else maxi(entry.get("last", 0), Items.value_of(item))
	refresh()


func _on_town_sell() -> void:
	player.world.request("town_sell", [picked, int(amount_box.value)])


func _on_offer(kind: String) -> void:
	player.world.request("offer", [kind, picked, int(amount_box.value), int(price_box.value)])


# --- Trading with another player --------------------------------------------

func show_trade(new_state: Dictionary) -> void:
	trade_state = new_state
	if not trade.visible:
		hud.open_panel(trade)
	_fill_trade()


func end_trade() -> void:
	if trade.visible:
		trade.visible = false
		hud.toggle_menu()


func _fill_trade() -> void:
	var offered: Dictionary = trade_state.get("mine", {})
	their_heading.text = "%s offers" % trade_state.get("with", "They")
	var lists := [{}, offered, trade_state.get("theirs", {})]
	for item in player.inventory:
		lists[0][item] = player.count(item) - int(offered.get(item, 0))
	for side in 3:
		for old in trade_columns[side].get_children():
			old.queue_free()
		for item in lists[side]:
			var amount: int = lists[side][item]
			if amount <= 0:
				continue
			var row := HBoxContainer.new()
			trade_columns[side].add_child(row)
			var label := Label.new()
			label.text = "%s  x%d" % [item, amount]
			label.custom_minimum_size = Vector2(190.0, 0.0)
			row.add_child(label)
			if side == 2:
				continue
			var way: int = 1 if side == 0 else -1
			_button(row, "1", func(): player.world.request("trade_add", [item, way]))
			_button(row, "All", func(): player.world.request("trade_add", [item, way * amount]))
	var me: bool = trade_state.get("ok_mine", false)
	var them: bool = trade_state.get("ok_theirs", false)
	trade_status.text = "You have %s.   %s has %s.   Changing an offer clears both." % ["confirmed" if me else "not confirmed", trade_state.get("with", "They"), "confirmed" if them else "not confirmed"]
	confirm.disabled = me


# --- Helpers ----------------------------------------------------------------

## A centred dark panel with a title. Returns the box to fill; its "root"
## meta is the control to show and hide.
func _panel(title: String) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.visible = false
	hud.add_child(center)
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
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 28)
	box.add_child(heading)
	box.set_meta("root", center)
	return box


func _list(parent: Control, size: Vector2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	return list


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(54.0, 34.0)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _number(parent: Control, text: String, low: int, high: int) -> SpinBox:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(120.0, 0.0)
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.value = low
	spin.custom_minimum_size = Vector2(150.0, 0.0)
	row.add_child(spin)
	return spin
