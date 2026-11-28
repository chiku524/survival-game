extends Node
## The window for friends and the party. It shows what the server last sent
## and asks it for changes, by name.

const Ui := preload("res://src/ui.gd")
const Balance := preload("res://src/balance.gd")

var hud
var player
var panel: Control
var state := {}
var friend_list: VBoxContainer
var party_list: VBoxContainer
var name_box: LineEdit
var party_note: Label
var leave_button: Button
var again := 0.0


func build() -> void:
	var box: VBoxContainer = Ui.window(hud, "Friends and party", hud.toggle_menu)
	panel = box.get_meta("root")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)

	var left: VBoxContainer = Ui.column(columns, "Friends")
	friend_list = Ui.list(left, Vector2(470.0, 330.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	left.add_child(row)
	name_box = LineEdit.new()
	name_box.placeholder_text = "The name of a player who is here"
	name_box.max_length = 40
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.text_submitted.connect(func(_text): _ask("friend_ask"))
	row.add_child(name_box)
	Ui.small(row, "Befriend", _ask.bind("friend_ask")).custom_minimum_size = Vector2(90.0, 36.0)
	Ui.small(row, "Invite", _ask.bind("party_ask")).custom_minimum_size = Vector2(70.0, 36.0)
	Ui.hint(left, "Friends see each other on the map wherever they are, so both must agree. A friend is kept until one of you removes the other.", 470.0)

	var right: VBoxContainer = Ui.column(columns, "Party")
	party_list = Ui.list(right, Vector2(380.0, 210.0))
	leave_button = Button.new()
	leave_button.text = "Leave the party"
	leave_button.focus_mode = Control.FOCUS_NONE
	leave_button.custom_minimum_size = Vector2(0.0, 38.0)
	leave_button.pressed.connect(func(): player.world.request("party_leave"))
	right.add_child(leave_button)
	party_note = Ui.hint(right, "", 380.0)


func _ask(action: String) -> void:
	if name_box.text.strip_edges() != "":
		player.world.request(action, name_box.text)
		name_box.text = ""


## The server's word. It opens the window only if asked to.
func show_state(new_state: Dictionary, open: bool) -> void:
	state = new_state
	if open and not panel.visible:
		hud.open_panel(panel)
	if panel.visible:
		refresh()


## While it is open, ask now and then where everyone is.
func _process(delta: float) -> void:
	if panel == null or not panel.visible:
		return
	again += delta
	if again >= 2.0:
		again = 0.0
		player.world.request("social_look")


func refresh() -> void:
	for old in friend_list.get_children() + party_list.get_children():
		old.queue_free()
	var world = player.world
	for who in state.get("asks", []):
		var row := Ui.row(friend_list, who, "asks to be your friend")
		Ui.small(row, "Agree", func(): world.request("friend_ask", who))
		Ui.small(row, "No", func(): world.request("friend_drop", who))
	for friend in state.get("friends", []):
		var who: String = friend[0]
		var row := Ui.row(friend_list, who, friend[2] if friend[1] else "away")
		if not friend[1]:
			row.get_child(1).get_child(0).add_theme_color_override("font_color", Ui.DIM)
		elif friend[3]:
			Ui.hint(row, "in your party  ")
		elif not friend[4] and state.get("room", false):
			Ui.small(row, "Invite", func(): world.request("party_ask", who))
		Ui.small(row, "Remove", func(): world.request("friend_drop", who))
	if state.get("asks", []).is_empty() and state.get("friends", []).is_empty():
		Ui.hint(friend_list, "  You have no friends here yet. Write a name below.")

	var asked: String = state.get("invite", "")
	if asked != "":
		var row := Ui.row(party_list, asked, "asks you to join their party")
		Ui.small(row, "Join", func(): world.request("party_join"))
		Ui.small(row, "No", func(): world.request("party_no"))
	var party: Array = state.get("party", [])
	for mate in party:
		var row := Ui.row(party_list, mate[0], mate[2] if mate[1] else "away")
		if not mate[1]:
			row.get_child(1).get_child(0).add_theme_color_override("font_color", Ui.DIM)
	if party.is_empty() and asked == "":
		Ui.hint(party_list, "  You are in no party.")
	leave_button.visible = not party.is_empty()
	party_note.text = "Up to %d can be in a party. Those of it within %d m of each other share: each has %d%% of the experience another earns, at no cost to whoever earned it, in every skill but %s. A kill by one counts towards the hunts the others have taken at a notice board. /p speaks to the party. Anyone here can be invited, friend or not. A party lasts until its members leave it or the server is stopped." % [Balance.PARTY_MOST, roundi(Balance.PARTY_REACH), roundi(Balance.PARTY_SHARE * 100.0), "Crafting, Cooking, and Building"]
