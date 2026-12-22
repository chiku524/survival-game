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
	Ui.small(box,"Commons  •  Dungeons, mail, trade and standings",ask.bind(["tab",0]))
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



var commons_panel: Control
var viewing_party := false


func refresh_party() -> void:
	if viewing_party and is_instance_valid(commons_panel) and commons_panel.visible:
		ask(["tab",0])

var page: VBoxContainer
var paper: LineEdit
var address: LineEdit


func close_commons() -> void:
	if commons_panel != null:
		commons_panel.hide()


func ask(args: Array) -> void:
	player.world.request("commons",args)


func _write() -> void:
	ask(["send",address.text,paper.text])


func _route(index: int) -> void:
	var town = player.world.towns[index]
	var view = hud.civ.map_view
	view.tracking_day = -1
	view.destination = Vector2(town.position.x,town.position.z)
	view.destination_name = "Delivery • " + town.town_name
	hud.toggle_menu()


func display(data: Dictionary) -> void:
	viewing_party = data.tab == 0
	var desk = player.world.commons
	if commons_panel == null:
		var box := Ui.window(hud,"Commons",hud.toggle_menu)
		commons_panel = box.get_meta("root")
		var tabs := HBoxContainer.new()
		box.add_child(tabs)
		for i in desk.TABS.size():
			Ui.small(tabs,desk.TABS[i],ask.bind(["tab",i])).custom_minimum_size.x = 136
		Ui.small(tabs,"Friends",player.world.request.bind("social_open"))
		page = Ui.list(box,Vector2(750,385))
	var receiver := address.text if is_instance_valid(address) else ""
	var draft := paper.text if is_instance_valid(paper) else ""
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	page.get_parent().scroll_vertical = 0
	if data.note != "":
		Ui.heading(page,data.note)
	match data.tab:
		0:
			Ui.heading(page,"%d online  •  Public dungeon parties" % data.online)
			if data.party:
				Ui.hint(page,"Your party has %d members. Use N for the shared goal. Personal waypoints take priority." % data.party,700)
				if data.lead:
					for i in player.world.vaults.size():
						Ui.small(page,"Clear " + player.world.vaults[i].title,ask.bind(["vault",i]))
					Ui.small(page,"Rally the party here",ask.bind(["rally"]))
					Ui.small(page,"Clear shared goal",ask.bind(["clear"]))
			else:
				Ui.hint(page,"Choose a vault to pair with another explorer on this server. Travel to the marked entrance, search the strongbox and clear the guardian. Each explorer keeps their own puzzle and loot.",700)
				for i in player.world.vaults.size():
					var line := Ui.row(page,player.world.vaults[i].title)
					if data.waiting == i:
						Ui.small(line,"Cancel search",ask.bind(["cancel"]))
					else:
						Ui.small(line,"Find partner",ask.bind(["match",i]))
			Ui.hint(page,"Officers can stake a Guild Hall Site on claimed land. Bring materials and press E to contribute. The completed hall stores goods for all members.",700)
		1:
			var form := HBoxContainer.new()
			page.add_child(form)
			address = LineEdit.new()
			address.placeholder_text = "Player or friend"
			address.max_length = 40
			address.custom_minimum_size.x = 178
			address.text = receiver
			form.add_child(address)
			paper = LineEdit.new()
			paper.max_length = 160
			paper.placeholder_text = "Write a letter"
			paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			paper.text = "" if data.note == "Letter posted" else draft
			form.add_child(paper)
			Ui.small(form,"Post",_write)
			Ui.heading(page,"Incoming letters • %d / 20" % data.inbox.size())
			Ui.hint(page,"Send to someone online or a friend who is away. Letters stay in this world.",700)
			for entry in data.inbox:
				Ui.small(Ui.row(page,entry[1],"Day %d" % entry[3]),"Discard",ask.bind(["discard",entry[0]]))
				Ui.hint(page,entry[2],685)
		2:
			if data.has("cargo"):
				var target: int = data.cargo.end
				var line := Ui.row(page,"Parcel to " + desk.market_name(target),"%d Coins" % data.cargo.pay)
				if data.place == target:
					Ui.small(line,"Deliver",ask.bind(["deliver"]))
				else:
					Ui.small(line,"Guide me",_route.bind(target))
			elif data.has("offer"):
				var job: Dictionary = data.offer
				var line := Ui.row(page,"Take 3 %s to %s" % [job.item,desk.market_name(job.end)],"%d Coins" % job.pay)
				Ui.small(line,"Seal parcel",ask.bind(["accept",data.place,job.end,job.item,data.day]))
			if data.place < 0:
				Ui.hint(page,"Visit a town centre or the travelling caravan to buy and sell. Pick up one delivery a day at a town.",700)
			else:
				Ui.heading(page,data.market + "  •  Prices in Coins")
				for g in data.quotes.size():
					var row: Array = data.quotes[g]
					var line := Ui.row(page,row[0],"%d here • %d carried" % [row[1],player.count(row[0])])
					Ui.small(line,"Buy • %d" % row[2],ask.bind(["buy",data.place,g,row[2],data.day])).disabled = row[1] == 0
					Ui.small(line,"Sell • %d" % row[3],ask.bind(["sell",data.place,g,row[3],data.day])).disabled = row[1] >= 32 or player.count(row[0]) == 0
			Ui.small(page,"Refresh trade",ask.bind(["tab",2]))
		3:
			Ui.heading(page,"%s • Your renown %d" % [data.season,data.points])
			Ui.hint(page,"World top ten • contribute to public works, defeat great and mythical bosses or complete deliveries. Renown resets each season.",700)
			for row in data.rows:
				Ui.row(page,"%s   •   %d" % [row[0],row[1]],"Building %d   Hunting %d   Deliveries %d" % [row[2],row[3],row[4]])
	hud.open_panel(commons_panel)
