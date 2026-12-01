extends Node
## The exchange panel and the player-to-player trade panel. Both only show
## what the server last sent and ask it for changes.

const Items := preload("res://src/items.gd")
const Ui := preload("res://src/ui.gd")
const Balance := preload("res://src/balance.gd")
const PriceChart := preload("res://src/price_chart.gd")

var hud
var player
var exchange: Control
## Letters typed here narrow the list of goods.
var find: LineEdit
var trade: Control

## Exchange: the server's latest word, and the item being looked at.
var state := {}
var picked := "Wood"
var goods: VBoxContainer
var purse: Label
var detail_name: Label
var detail: Label
## What the picked thing sold for day by day, as the server last told it, and
## which thing that was.
var history: Array = []
var history_of := ""
var past: Label
var chart: Control
var amount_box: SpinBox
var price_box: SpinBox
var mine: VBoxContainer
var waiting: Label
var collect: Button

var trade_state := {}
var trade_columns: Array[VBoxContainer] = []
var their_heading: Label
var trade_status: Label
var confirm: Button


func build() -> void:
	var box: VBoxContainer = Ui.window(hud, "Exchange", hud.toggle_menu)
	exchange = box.get_meta("root")
	# What is in the purse sits beside the title, where it is always seen.
	var header: HBoxContainer = box.get_meta("header")
	purse = Label.new()
	purse.add_theme_color_override("font_color", Ui.ACCENT)
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(purse)
	header.move_child(purse, header.get_child_count() - 2)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)

	var left: VBoxContainer = Ui.column(columns, "1. Pick the goods")
	find = LineEdit.new()
	find.placeholder_text = "Find goods by name"
	find.max_length = 24
	find.clear_button_enabled = true
	find.text_changed.connect(func(_text: String): refresh())
	left.add_child(find)
	goods = Ui.list(left, Vector2(330.0, 426.0))

	var middle: VBoxContainer = Ui.column(columns, "2. Buy or sell", 330.0)
	detail_name = Label.new()
	detail_name.add_theme_font_size_override("font_size", 22)
	detail_name.add_theme_color_override("font_color", Color.WHITE)
	middle.add_child(detail_name)
	detail = Label.new()
	detail.add_theme_constant_override("line_spacing", 5)
	middle.add_child(detail)
	chart = PriceChart.new()
	chart.custom_minimum_size = Vector2(330.0, 92.0)
	chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(chart)
	past = Ui.hint(middle, "", 330.0)
	middle.add_child(Ui.rule())
	amount_box = _number(middle, "How many", 1, 9999)
	price_box = _number(middle, "Coins each", 1, 100000)
	_wide(middle, "Sell to the town now", _on_town_sell)
	_wide(middle, "Offer to sell at this price", _on_offer.bind("sell"))
	_wide(middle, "Offer to buy at this price", _on_offer.bind("buy"))
	Ui.hint(middle, "An offer is filled at once if someone has a matching one, and otherwise waits, even while you are away. Sellers pay a 5% fee. Tools, weapons, and armor can be offered only unused, and the town does not buy them.", 330.0)

	var right: VBoxContainer = Ui.column(columns, "3. Your offers")
	mine = Ui.list(right, Vector2(330.0, 330.0))
	Ui.heading(right, "Waiting for you")
	waiting = Label.new()
	waiting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	waiting.custom_minimum_size = Vector2(330.0, 0.0)
	right.add_child(waiting)
	collect = Ui.primary(_wide(right, "Collect", func(): player.world.request("collect")))

	box = Ui.window(hud, "Trade", hud.toggle_menu, "Cancel the trade")
	trade = box.get_meta("root")
	columns = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)
	trade_columns.append(Ui.list(Ui.column(columns, "You carry"), Vector2(310.0, 380.0)))
	trade_columns.append(Ui.list(Ui.column(columns, "You offer"), Vector2(310.0, 380.0)))
	var theirs: VBoxContainer = Ui.column(columns, "They offer")
	their_heading = theirs.get_child(0)
	trade_columns.append(Ui.list(theirs, Vector2(310.0, 380.0)))
	box.add_child(Ui.rule())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	trade_status = Label.new()
	trade_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(trade_status)
	confirm = Button.new()
	confirm.text = "Confirm the trade"
	confirm.focus_mode = Control.FOCUS_NONE
	confirm.custom_minimum_size = Vector2(190.0, 40.0)
	confirm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	confirm.pressed.connect(func(): player.world.request("trade_ok"))
	Ui.primary(confirm)
	row.add_child(confirm)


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
	# A sale may have just been made: ask again what it has sold for.
	player.world.request("exchange_look", picked)


## The server's answer to which days the picked thing sold on, and for what.
func show_prices(item: String, rows: Array) -> void:
	history_of = item
	history = rows
	if exchange.visible:
		_fill_past()


func _fill_past() -> void:
	var rows: Array = history if history_of == picked else []
	chart.show_rows(rows, Balance.PRICE_DAYS)
	if rows.is_empty():
		past.text = "Not sold between players in the last %d days." % Balance.PRICE_DAYS
		return
	var low: int = rows[0][1]
	var high: int = rows[0][2]
	var sold := 0
	for row in rows:
		low = mini(low, row[1])
		high = maxi(high, row[2])
		sold += int(row[4])
	var last: Array = rows[-1]
	var when: String = "Today" if last[0] == 0 else ("Yesterday" if last[0] == 1 else "%d days ago" % last[0])
	past.text = "In %d days: %d sold, for %s each.\n%s: %d sold, for %s." % [Balance.PRICE_DAYS, sold, _between(low, high), when, last[4], "%d each" % last[1] if last[1] == last[2] else "%s, %d on average" % [_between(last[1], last[2]), last[3]]]


func _between(low: int, high: int) -> String:
	return str(low) if low == high else "%d to %d" % [low, high]


## Redraw whichever panel is showing, after the server or inventory changes.
func refresh() -> void:
	if trade.visible:
		_fill_trade()
	if not exchange.visible:
		return
	for old in goods.get_children() + mine.get_children():
		old.queue_free()
	purse.text = "%d coins" % player.count("Coins")
	var book: Dictionary = state.get("book", {})
	# What you carry comes first, then what somebody is offering or asking
	# for, then the rest, each in alphabetical order.
	var wanted: String = find.text.strip_edges().to_lower()
	var shown: Array = [[], [], []]
	for item in Items.ITEMS:
		if not Items.on_exchange(item) or (wanted != "" and not item.to_lower().contains(wanted)):
			continue
		var offers: Dictionary = book.get(item, {})
		shown[0 if player.count(item) > 0 else (1 if offers.has("sell") or offers.has("buy") else 2)].append(item)
	for group in shown:
		group.sort()
	if shown[0].is_empty() and shown[1].is_empty() and shown[2].is_empty():
		Ui.hint(goods, "  Nothing by that name can be traded here.")
	for item in shown[0] + shown[1] + shown[2]:
		var b := Ui.card(goods, 0, 36.0)
		b.toggle_mode = true
		b.button_pressed = item == picked
		var last: int = book.get(item, {}).get("last", 0)
		var have: int = player.count(item)
		var trend: int = book.get(item, {}).get("trend", 0)
		var note: String = ("you have %d" % have if have > 0 else "") + ("" if last == 0 else "%slast %d%s" % ["   " if have > 0 else "", last, [", falling", "", ", rising"][trend + 1]])
		Ui.write_card(b, item, note, Ui.DIM, [], true)
		b.tooltip_text = ""
		b.pressed.connect(_on_pick.bind(item))

	var entry: Dictionary = book.get(picked, {})
	detail_name.text = picked
	var lines := PackedStringArray(["You have %d" % player.count(picked), "The town pays %d each" % Items.value_of(picked) if Items.tradeable(picked) else "The town does not buy these"])
	lines.append("Last sold for %s" % (str(entry["last"]) if entry.get("last", 0) > 0 else "-"))
	lines.append("Cheapest seller: %s" % ("%d each, %d on offer" % entry["sell"] if entry.has("sell") else "nobody"))
	lines.append("Best buyer: %s" % ("%d each, wants %d" % entry["buy"] if entry.has("buy") else "nobody"))
	detail.text = "\n".join(lines)
	_fill_past()

	var offers: Array = state.get("mine", [])
	for offer in offers:
		var row := Ui.row(mine, "%s %d %s" % ["Selling" if offer[1] == "sell" else "Buying", offer[3], offer[2]], "at %d coins each" % offer[4])
		Ui.small(row, "Cancel", func(): player.world.request("offer_cancel", offer[0]))
	if offers.is_empty():
		Ui.hint(mine, "  You have no offers waiting.")
	var parts := PackedStringArray()
	var box: Dictionary = state.get("collect", {})
	for item in box:
		if int(box[item]) > 0:
			parts.append("%d %s" % [box[item], item])
	waiting.text = ", ".join(parts) if not parts.is_empty() else "Nothing yet."
	waiting.add_theme_color_override("font_color", Ui.TEXT if not parts.is_empty() else Ui.DIM)
	collect.disabled = parts.is_empty()


func _on_pick(item: String) -> void:
	picked = item
	# Start from the going rate, or what the town would pay.
	var entry: Dictionary = state.get("book", {}).get(item, {})
	price_box.value = entry["sell"][0] if entry.has("sell") else maxi(entry.get("last", 0), Items.value_of(item))
	refresh()
	player.world.request("exchange_look", item)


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
	var them: String = trade_state.get("with", "They")
	their_heading.text = ("%s offers" % them).to_upper()
	var lists := [{}, offered, trade_state.get("theirs", {})]
	for item in player.inventory:
		lists[0][item] = player.count(item) - int(offered.get(item, 0))
	var nothing := ["  You carry nothing to offer.", "  Nothing yet. Offer something from the left.", "  Nothing yet."]
	for side in 3:
		for old in trade_columns[side].get_children():
			old.queue_free()
		var any := false
		for item in lists[side]:
			var amount: int = lists[side][item]
			if amount <= 0:
				continue
			any = true
			var row := Ui.row(trade_columns[side], "%s   x%d" % [item, amount])
			if side == 2:
				continue
			var way: int = 1 if side == 0 else -1
			Ui.small(row, "Offer" if side == 0 else "Back", func(): player.world.request("trade_add", [item, way]))
			Ui.small(row, "All", func(): player.world.request("trade_add", [item, way * amount]))
		if not any:
			Ui.hint(trade_columns[side], nothing[side])
	var me: bool = trade_state.get("ok_mine", false)
	var other: bool = trade_state.get("ok_theirs", false)
	trade_status.text = "You have %s.   %s has %s.\nChanging an offer clears both." % ["confirmed" if me else "not confirmed", them, "confirmed" if other else "not confirmed"]
	confirm.disabled = me
	confirm.text = "Waiting for %s" % them if me else "Confirm the trade"


# --- Helpers ----------------------------------------------------------------

## A button as wide as the column it is in.
func _wide(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 38.0)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _number(parent: Control, text: String, low: int, high: int) -> SpinBox:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.value = low
	spin.custom_minimum_size = Vector2(150.0, 0.0)
	row.add_child(spin)
	return spin
