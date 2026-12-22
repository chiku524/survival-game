extends Node
## The civilization panel and the map. Both only show what the server last
## sent and ask it for changes.

const Items := preload("res://src/items.gd")
const Realms := preload("res://src/realms.gd")
const Civs := preload("res://src/civs.gd")
const TownScript := preload("res://src/town.gd")
const Ui := preload("res://src/ui.gd")
const Balance := preload("res://src/balance.gd")
const Banner := preload("res://src/banner.gd")

const MAP_PIXELS := 620.0

var hud
var player
var panel: Control
var map_panel: Control
var map_view: MapView
## The name the next marker put on the map is given.
var mark_box: LineEdit

## The server's latest word on this player's own civilization.
var state := {"id": 0, "invites": [], "free": [], "asks": []}
var heading: Label
var info: Label
var standing: Label
var people_heading: Label
var guests_heading: Label
var gifts_side: Control
var name_box: LineEdit
var leader_tools: Control
## The banner as it is now, shown to everyone in the civilization, and the
## words beside it.
var banner_view: TextureRect
var banner_words: Label
var banner_box: Control
var banner_picks: Control
## The island's history and the table of its civilizations.
var annals_panel: Control
var table: VBoxContainer
var story: VBoxContainer
var leave: Button
var people: VBoxContainer
var guests: VBoxContainer
var gifts: VBoxContainer
var others: VBoxContainer


func build() -> void:
	var box: VBoxContainer = Ui.window(hud, "Civilization", hud.toggle_menu)
	panel = box.get_meta("root")
	heading = box.get_meta("title")
	# Your rank sits beside the name.
	var header: HBoxContainer = box.get_meta("header")
	standing = Label.new()
	standing.add_theme_color_override("font_color", Ui.ACCENT)
	standing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(standing)
	header.move_child(standing, 1)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)

	var left: VBoxContainer = Ui.column(columns, "Standing", 330.0)
	info = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(330.0, 0.0)
	info.add_theme_constant_override("line_spacing", 5)
	left.add_child(info)
	leader_tools = VBoxContainer.new()
	leader_tools.add_theme_constant_override("separation", 8)
	left.add_child(leader_tools)
	leader_tools.add_child(Ui.rule())
	Ui.heading(leader_tools, "Name and color")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	leader_tools.add_child(row)
	name_box = LineEdit.new()
	name_box.max_length = 24
	name_box.placeholder_text = "A new name"
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_box)
	Ui.small(row, "Rename", func(): player.world.request("civ_name", name_box.text)).custom_minimum_size = Vector2(80.0, 36.0)
	row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	leader_tools.add_child(row)
	for i in Civs.COLORS.size():
		var swatch: Button = Ui.small(row, "", func(): player.world.request("civ_color", i))
		swatch.custom_minimum_size = Vector2(32.0, 32.0)
		swatch.add_theme_stylebox_override("normal", Ui.box(Civs.COLORS[i], 16, 0.0, 0.0))
		swatch.add_theme_stylebox_override("hover", Ui.box(Civs.COLORS[i].lightened(0.2), 16, 0.0, 0.0, Color.WHITE, 2))
		swatch.add_theme_stylebox_override("pressed", Ui.box(Civs.COLORS[i], 16, 0.0, 0.0, Color.WHITE, 2))
	# The banner is for every member to see; only the leader changes it.
	banner_box = VBoxContainer.new()
	banner_box.add_theme_constant_override("separation", 8)
	left.add_child(banner_box)
	Ui.heading(banner_box, "Banner")
	row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	banner_box.add_child(row)
	banner_view = TextureRect.new()
	banner_view.custom_minimum_size = Vector2(90.0, 57.0)
	banner_view.stretch_mode = TextureRect.STRETCH_SCALE
	banner_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(banner_view)
	var turns := VBoxContainer.new()
	turns.add_theme_constant_override("separation", 4)
	row.add_child(turns)
	var picks := HBoxContainer.new()
	picks.add_theme_constant_override("separation", 6)
	turns.add_child(picks)
	banner_picks = picks
	# Each button moves one part of the design on to its next choice.
	Ui.small(picks, "Pattern", func(): _next_banner(0, Banner.PATTERNS.size()))
	Ui.small(picks, "Color", func(): _next_banner(1, Civs.COLORS.size()))
	Ui.small(picks, "Emblem", func(): _next_banner(2, Banner.EMBLEMS.size()))
	banner_words = Ui.hint(turns, "")
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(gap)
	leave = Ui.quiet(Button.new())
	leave.text = "Leave this civilization"
	leave.add_theme_color_override("font_color", Ui.BAD)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	leave.pressed.connect(func(): player.world.request("civ_leave"))
	left.add_child(leave)

	var middle: VBoxContainer = Ui.column(columns, "Members")
	people_heading = middle.get_child(0)
	people = Ui.list(middle, Vector2(400.0, 250.0))
	guests_heading = Ui.heading(middle, "Players you can invite")
	guests = Ui.list(middle, Vector2(400.0, 150.0))

	var right: VBoxContainer = Ui.column(columns, "Give to the treasury")
	gifts_side = right
	gifts = Ui.list(right, Vector2(370.0, 200.0))
	Ui.heading(right, "Other civilizations")
	others = Ui.list(right, Vector2(370.0, 200.0))

	box.add_child(Ui.rule())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	box.add_child(foot)
	Ui.small(foot, "History and standing", toggle_annals).custom_minimum_size = Vector2(190.0, 34.0)
	Ui.hint(foot, "Coins you give pay the upkeep; goods are used up. Both raise the level. War costs 100 coins and begins a day after it is declared.")

	box = Ui.window(hud, "The island so far", hud.toggle_menu)
	annals_panel = box.get_meta("root")
	columns = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)
	table = Ui.list(Ui.column(columns, "Civilizations, greatest first"), Vector2(470.0, 430.0))
	story = Ui.list(Ui.column(columns, "What has happened, latest first"), Vector2(560.0, 430.0))

	box = Ui.window(hud, "Map", hud.toggle_menu)
	map_panel = box.get_meta("root")
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Ui.box(Ui.SUNK, 9, 5.0, 5.0, Ui.LINE, 1))
	box.add_child(frame)
	map_view = MapView.new()
	map_view.ui = self
	map_view.custom_minimum_size = Vector2(MAP_PIXELS, MAP_PIXELS)
	map_view.clip_contents = true
	frame.add_child(map_view)
	var key := HBoxContainer.new()
	key.add_theme_constant_override("separation", 18)
	box.add_child(key)
	for entry in [[Color.WHITE, "You"], [Color(1.0, 0.85, 0.3), "Market town"], [Ui.DIM, "Rings: claimed land"], [MapView.BED, "Your bed"], [MapView.BAG, "Your bag"], [MapView.MARK, "Your markers"]]:
		var mark := Label.new()
		mark.text = entry[1]
		mark.add_theme_font_size_override("font_size", 14)
		mark.add_theme_color_override("font_color", entry[0])
		key.add_child(mark)
	Ui.hint(key, "North is up.")
	var marking := HBoxContainer.new()
	marking.add_theme_constant_override("separation", 8)
	box.add_child(marking)
	mark_box = LineEdit.new()
	mark_box.max_length = Balance.MARK_LETTERS
	mark_box.placeholder_text = "Name a marker"
	mark_box.custom_minimum_size = Vector2(200.0, 36.0)
	marking.add_child(mark_box)
	Ui.small(marking, "Mark where I stand", func():
		var at: Vector3 = player.global_position
		_mark(at.x, at.z)).custom_minimum_size = Vector2(170.0, 36.0)
	Ui.hint(marking, "Click to mark  ·  Right-click to remove\nShift-click to navigate  ·  Shift-right-click to clear")


## Ask for a marker of your own at a spot, named from the box.
func _mark(x: float, z: float) -> void:
	player.world.request("mark", [mark_box.text, x, z])
	mark_box.text = ""
	mark_box.release_focus()


func close() -> void:
	panel.visible = false
	map_panel.visible = false
	annals_panel.visible = false


func toggle_map() -> void:
	if map_panel.visible:
		hud.toggle_menu()
	else:
		hud.open_panel(map_panel)


func toggle_annals() -> void:
	if annals_panel.visible:
		hud.toggle_menu()
	else:
		hud.open_panel(annals_panel)
		refresh()


## The civilizations in order of what has been put into them, and the
## latest of the island's history.
func _show_annals() -> void:
	for list in [table, story]:
		for old in list.get_children():
			old.queue_free()
	var civs: Array = player.world.civ_public["civs"].duplicate()
	civs.sort_custom(func(a, b): return a.get("points", 0) > b.get("points", 0))
	var today: int = player.world.cal_day()
	for i in civs.size():
		var civ: Dictionary = civs[i]
		var won: int = civ.get("won", 0)
		var line := Ui.row(table, "%d.  %s" % [i + 1, civ["name"]], "level %d,  %d %s,  %d holding%s,  %d days old%s" % [civ["level"], civ["members"], "member" if civ["members"] == 1 else "members", civ["claims"].size(), "" if civ["claims"].size() == 1 else "s", today - int(civ.get("founded", today)), "" if won == 0 else ",  %d war%s won" % [won, "" if won == 1 else "s"]])
		var flag := TextureRect.new()
		flag.custom_minimum_size = Vector2(45.0, 28.0)
		flag.stretch_mode = TextureRect.STRETCH_SCALE
		var design: Array = Banner.clean(civ.get("banner", []))
		flag.texture = Banner.texture(civ["color"], design if not design.is_empty() else [0, 0, 0])
		line.add_child(flag)
	if civs.is_empty():
		Ui.hint(table, "  There are no civilizations yet.")
	# Those that are no more, the latest to fall first.
	var gone: Array = state.get("fallen", [])
	if not gone.is_empty():
		Ui.hint(table, "  Fallen")
	for i in range(gone.size() - 1, -1, -1):
		var past: Array = gone[i]
		var stood: int = maxi(int(past[5]) - int(past[4]), 0)
		var wars: int = int(past[6])
		var line := Ui.row(table, past[0], "reached level %d,  stood %d day%s,  ended on day %d%s" % [past[3], stood, "" if stood == 1 else "s", int(past[5]) + 1, "" if wars == 0 else ",  %d war%s won" % [wars, "" if wars == 1 else "s"]])
		line.modulate = Color(1.0, 1.0, 1.0, 0.6)
		var flag := TextureRect.new()
		flag.custom_minimum_size = Vector2(45.0, 28.0)
		flag.stretch_mode = TextureRect.STRETCH_SCALE
		var design: Array = Banner.clean(past[2])
		flag.texture = Banner.texture(int(past[1]), design if not design.is_empty() else [0, 0, 0])
		line.add_child(flag)
	var told: Array = state.get("annals", [])
	for i in range(told.size() - 1, -1, -1):
		Ui.row(story, told[i][1], "Day %d" % (int(told[i][0]) + 1))
	if told.is_empty():
		Ui.hint(story, "  Nothing has happened yet.")


## The server has sent this player's standing; `open` also shows the panel.
func show_state(new_state: Dictionary, open: bool) -> void:
	state = new_state
	if open and not panel.visible:
		hud.open_panel(panel)
	refresh()


## The banner of this player's civilization as the server last gave it.
func my_banner() -> Array:
	var design: Array = Banner.clean(player.world.civ_entry(state["id"]).get("banner", []))
	return design if not design.is_empty() else [0, 0, 0]


func _next_banner(part: int, choices: int) -> void:
	var design: Array = my_banner()
	# Shift goes back. A design another civilization flies on this colour is
	# passed over, since the server would refuse it.
	var step: int = -1 if Input.is_key_pressed(KEY_SHIFT) else 1
	var mine: Dictionary = player.world.civ_entry(state["id"])
	for tries in choices:
		design[part] = posmod(design[part] + step, choices)
		var free := true
		for other in player.world.civ_public["civs"]:
			if design != [0, 0, 0] and other["id"] != mine.get("id", 0) and other["color"] == mine.get("color", -1) and Banner.clean(other.get("banner", [])) == design:
				free = false
		if free:
			break
	player.world.request("civ_banner", design)


func refresh() -> void:
	if annals_panel.visible:
		_show_annals()
	if not panel.visible:
		return
	for list in [people, guests, gifts, others]:
		for old in list.get_children():
			old.queue_free()
	var world = player.world
	var mine: Dictionary = world.civ_entry(state["id"])
	var member: bool = not mine.is_empty()
	var rank: int = state.get("rank", -1) if member else -1
	leader_tools.visible = rank == 2
	banner_box.visible = member
	banner_picks.visible = rank == 2
	if member:
		banner_view.texture = Banner.texture(mine["color"], my_banner())
		banner_words.text = Banner.words(my_banner()) + ("\nHold Shift to step back" if rank == 2 else "")
	leave.visible = member
	people_heading.text = "MEMBERS" if member else "INVITATIONS"
	guests_heading.get_parent().get_child(guests_heading.get_index() + 1).visible = rank >= 1
	guests_heading.visible = rank >= 1

	if not member:
		heading.text = "Civilization"
		standing.text = ""
		info.text = "You belong to no civilization.\n\nTo found one, build a Town Hall (Tab, then Build) on open ground well away from a market town and from anyone else's land.\n\nOr ask the leader or an officer of one to invite you."
		for invite in state["invites"]:
			var row := Ui.row(people, invite[1], "invites you to join (%s left)" % ("%d days" % ceili(invite[2] / 24.0) if invite[2] > 24 else "%d hours" % invite[2]))
			Ui.small(row, "Join", func(): world.request("civ_join", invite[0]))
		if state["invites"].is_empty():
			Ui.hint(people, "  Nobody has invited you yet.")
		Ui.hint(gifts, "  You have no treasury to give to.")
	else:
		heading.text = mine["name"]
		standing.text = "%s  -  level %d" % [Civs.RANKS[rank], state["level"]]
		var lines := PackedStringArray()
		if state["next"] > 0:
			lines.append("%d of %d points to level %d" % [state["points"], state["next"], state["level"] + 1])
		else:
			lines.append("At the highest level")
		lines.append("Members: %d of %d" % [state["members"].size(), state["limit"]])
		var won: int = state["outposts"] - state.get("built", state["outposts"])
		lines.append("Outposts: %d of %d%s" % [state["outposts"] - won, state["level"], "" if won == 0 else ", and %d taken in war" % won])
		lines.append("Land reaches %d m from the town hall" % int(Civs.hall_radius(state["level"])))
		lines.append("Treasury: %d coins" % state["coins"])
		lines.append("Upkeep: %d coins, due in %d days" % [state["upkeep"], state["due"]])
		lines.append("War hours: %s%s" % [world.war_hours_text(), " by the server's clock, which says %s" % world.clock_text(world.cal_hour()) if world.real_days else ""])
		if mine["lapsed"]:
			lines.append("UPKEEP IS UNPAID. The land is not protected.")
		elif state["unpaid"] > 0:
			lines.append("The last upkeep was missed.")
		info.text = "\n".join(lines)

		for m in state["members"]:
			var row := Ui.row(people, "%s%s" % [m[1], "  (you)" if m[4] else ""], "%s%s" % [Civs.RANKS[m[2]], "" if m[3] else ", away"])
			if m[4]:
				continue
			if rank == 2:
				if m[2] == 0:
					Ui.small(row, "Make officer", func(): world.request("civ_rank", [m[0], 1]))
				else:
					Ui.small(row, "Make member", func(): world.request("civ_rank", [m[0], 0]))
					Ui.small(row, "Make leader", func(): world.request("civ_rank", [m[0], 2]))
			if rank >= 1 and m[2] < rank:
				Ui.small(row, "Remove", func(): world.request("civ_kick", m[0])).add_theme_color_override("font_color", Ui.BAD)
		if rank >= 1:
			for free in state["free"]:
				var row := Ui.row(guests, free[1])
				Ui.small(row, "Invite", func(): world.request("civ_invite", free[0]))
			if state["free"].is_empty():
				Ui.hint(guests, "  Nobody here is without a civilization.")

		if rank >= 1:
			var draw: int = state.get("draw", 0)
			var row := Ui.row(gifts, "Take coins out", "you may take %d" % draw if draw > 0 else ("its next upkeep is kept back" if rank == 2 else "nothing more today"))
			for amount in [10, 50]:
				if draw >= amount:
					Ui.small(row, str(amount), func(): world.request("civ_take", amount))
			if draw > 0:
				Ui.small(row, "All", func(): world.request("civ_take", draw))
		# The latest takings, for those who were away when they happened.
		var taken: Array = state.get("ledger", [])
		for i in range(taken.size() - 1, maxi(taken.size() - 4, -1), -1):
			Ui.hint(gifts, "  Day %d: %s took %d coins" % [int(taken[i][0]) + 1, taken[i][1], taken[i][2]])
		var any := false
		for item in player.inventory:
			var have: int = player.count(item)
			if have <= 0 or (item != "Coins" and not Items.tradeable(item)):
				continue
			any = true
			var row := Ui.row(gifts, "%s   x%d" % [item, have])
			for amount in [1, 10]:
				Ui.small(row, str(amount), func(): world.request("civ_give", [item, amount]))
			Ui.small(row, "All", func(): world.request("civ_give", [item, have]))
		if not any:
			Ui.hint(gifts, "  You carry nothing to give.")

	var asked := {}
	for ask in state["asks"]:
		asked[ask[0]] = ask[1]
	var shown := 0
	for civ in world.civ_public["civs"]:
		if civ["id"] == state["id"]:
			continue
		shown += 1
		var now: String = world.civ_public["rel"].get(Civs.pair(civ["id"], state["id"]), "neutral") if member else "neutral"
		var note: String = world.relation_text(civ["id"], state["id"]) if member else "neutral"
		if asked.has(civ["id"]):
			note += ", offers %s" % ("an alliance" if asked[civ["id"]] == "ally" else "peace")
		var row := Ui.row(others, civ["name"], "level %d, %s" % [civ["level"], note])
		if rank < 2:
			continue
		if now == "neutral":
			Ui.small(row, "Ally", func(): world.request("civ_rel", [civ["id"], "ally"]))
		if now != "war":
			Ui.small(row, "War", func(): world.request("civ_rel", [civ["id"], "war"])).add_theme_color_override("font_color", Ui.BAD)
		if now != "neutral":
			Ui.small(row, "Peace" if now == "war" else "End", func(): world.request("civ_rel", [civ["id"], "neutral"]))
		if now == "war":
			Ui.small(row, "Yield", func(): world.request("civ_rel", [civ["id"], "surrender"]))
	if shown == 0:
		Ui.hint(others, "  There are no others yet.")


## The island from above, with towns, claimed land, and where you are.
class MapView extends Control:
	const Civs := preload("res://src/civs.gd")
	const TownScript := preload("res://src/town.gd")
	const Chart := preload("res://src/chart.gd")
	const CELLS := 248
	const ZOOM_MOST := 4.0
	const DRAG_FROM := 6.0
	const BED := Color(0.55, 0.85, 1.0)
	const BAG := Color(0.9, 0.62, 0.35)
	const MARK := Color(1.0, 0.5, 0.42)

	var ui
	var picture: ImageTexture
	## What has not been seen yet, drawn over the land, and which state of
	## the chart it was made from.
	var fog: ImageTexture
	var fog_of := -1
	## How far in the map is drawn (1 is all of it), and the part of it in
	## the middle of the view, each way from 0 to 1.
	var zoom := 1.0
	var centre := Vector2(0.5, 0.5)
	## How far the pointer has gone with the button held: past a few pixels
	## it is a drag and not a click.
	var dragged := 0.0
	var guiding := false
	# A destination is only a local point, independent of saved markers.
	var destination := Vector2.ZERO
	var destination_name := ""
	var tracking_day := -1

	func guide_to(point: Vector2) -> void:
		var world = ui.player.world
		destination = (part_at(point) - Vector2(0.5, 0.5)) * ui.player.terrain.SIZE
		destination_name = "Waypoint"
		tracking_day = -1
		var island = world.events
		var event_distance := spot(island.point.x, island.point.z).distance_to(point) if island.active() else INF
		# Only snap to things already shown on the map, even under fog.
		var candidates: Array = world.marks.duplicate()
		for path in world.atlas.routes:
			var objective: Vector3 = path.points[world.atlas.target(path)]
			candidates.append([world.atlas.map_name(path), objective.x, objective.z])
		for beast in world.myths.beasts:
			if beast.realm == 0:
				candidates.append([beast.creature_name(), beast.lair.x, beast.lair.z])
		if world.wake_bed:
			candidates.append(["Your bed", world.wake.x, world.wake.z])
		var own_bag: String = "%s's bag" % world.player_names.get(ui.player.multiplayer.get_unique_id(), "")
		for bag in world.bags.values():
			if bag.label == own_bag:
				candidates.append(["Your bag", bag.position.x, bag.position.z])
		for town in world.towns:
			candidates.append([town.town_name, town.position.x, town.position.z])
		for place in world.places:
			if place.known or place.searched:
				candidates.append([place.title, place.position.x, place.position.z])
		var best := 10.0
		for entry in candidates:
			var distance := spot(entry[1], entry[2]).distance_to(point)
			if distance < best:
				best = distance
				destination = Vector2(entry[1], entry[2])
				destination_name = entry[0]
		if event_distance < 12 and (event_distance < best or destination_name == "Waypoint"):
			tracking_day = island.stamp
			destination = Vector2(island.point.x, island.point.z)
			destination_name = island.NAMES[island.kind]
		ui.mark_box.release_focus()

	func bearing(from: Vector2, yaw: float) -> Vector2:
		return (destination - from).normalized().rotated(yaw)


	## The part of the map, each way from 0 to 1, under a point of the view.
	func part_at(point: Vector2) -> Vector2:
		return (point / size - Vector2(0.5, 0.5)) / zoom + centre

	## Draw nearer or further, keeping what is under `point` where it is.
	func zoom_at(point: Vector2, nearer: bool) -> void:
		var held: Vector2 = part_at(point)
		zoom = clampf(zoom * (2.0 if nearer else 0.5), 1.0, ZOOM_MOST)
		centre = held - (point / size - Vector2(0.5, 0.5)) / zoom
		_keep_in()

	## Slide the map by so much of the view, as when it is dragged.
	func slide(by: Vector2) -> void:
		centre -= by / size / zoom
		_keep_in()

	func _keep_in() -> void:
		var edge: float = 0.5 / zoom
		centre = centre.clamp(Vector2(edge, edge), Vector2(1.0 - edge, 1.0 - edge))

	## A click puts a marker there; a right-click on a marker takes it off;
	## the wheel draws the map nearer or further; and holding the button
	## down and moving slides a map that is drawn near.
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			dragged += event.relative.length()
			if dragged > DRAG_FROM:
				slide(event.relative)
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragged = 0.0
				guiding = event.shift_pressed
			elif dragged <= DRAG_FROM:
				if guiding:
					guide_to(event.position)
					return
				var at: Vector2 = (part_at(event.position) - Vector2(0.5, 0.5)) * ui.player.terrain.SIZE
				ui._mark(at.x, at.y)
			return
		if not (event is InputEventMouseButton and event.pressed):
			return
		var world = ui.player.world
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_at(event.position, event.button_index == MOUSE_BUTTON_WHEEL_UP)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.shift_pressed:
				destination_name = ""
				return
			for i in world.marks.size():
				if spot(world.marks[i][1], world.marks[i][2]).distance_to(event.position) < 12.0:
					world.request("unmark", i)
					return

	func _label(at: Vector2, text: String, ink: Color, letters: int = 12) -> void:
		var font: Font = ThemeDB.fallback_font
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 4, Color.BLACK)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, ink)

	## Dark over every square not yet seen, with soft edges.
	func _paint_fog() -> void:
		var world = ui.player.world
		var image := Image.create(Chart.CELLS, Chart.CELLS, false, Image.FORMAT_RGBA8)
		for cy in Chart.CELLS:
			for cx in Chart.CELLS:
				image.set_pixel(cx, cy, Color(0.07, 0.09, 0.1, 0.0 if Chart.seen(world.chart, cx, cy) else 0.93))
		image.resize(Chart.CELLS * 4, Chart.CELLS * 4, Image.INTERPOLATE_BILINEAR)
		fog = ImageTexture.create_from_image(image)
		fog_of = world.chart_version

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	## Where a place in the world is on the map.
	func spot(x: float, z: float) -> Vector2:
		var terrain = ui.player.terrain
		return ((Vector2(x / terrain.SIZE + 0.5, z / terrain.SIZE + 0.5) - centre) * zoom + Vector2(0.5, 0.5)) * size

	func _paint() -> void:
		var terrain = ui.player.terrain
		var image := Image.create(CELLS, CELLS, false, Image.FORMAT_RGB8)
		for py in CELLS:
			for px in CELLS:
				var x: float = ((px + 0.5) / CELLS - 0.5) * terrain.SIZE
				var z: float = ((py + 0.5) / CELLS - 0.5) * terrain.SIZE
				var h: float = terrain.height_at(x, z)
				var color := Color(0.16, 0.34, 0.5).lerp(Color(0.3, 0.55, 0.68), clampf(1.0 + (h - terrain.water_level) / 8.0, 0.0, 1.0))
				if h > terrain.water_level + 0.5:
					color = terrain.GRASS_FRESH[terrain.region_at(x, z)].darkened(0.25).lightened(clampf(h / 30.0, 0.0, 0.35))
				elif h > terrain.water_level:
					color = Color(0.8, 0.74, 0.55)
				image.set_pixel(px, py, color)
		picture = ImageTexture.create_from_image(image)

	func _draw() -> void:
		if picture == null:
			_paint()
		var world = ui.player.world
		var font: Font = ThemeDB.fallback_font
		var scale_m: float = size.x * zoom / ui.player.terrain.SIZE
		# Where the whole map lies, some of it outside the view when drawn near.
		var whole := Rect2((Vector2(0.5, 0.5) - centre * zoom) * size, size * zoom)
		draw_texture_rect(picture, whole, false)

		var mine: int = world.my_civ()
		for civ in world.civ_public["civs"]:
			var color: Color = Civs.COLORS[civ["color"]]
			for claim in civ["claims"]:
				var at: Vector2 = spot(claim[1], claim[2])
				if not civ["lapsed"]:
					draw_circle(at, claim[3] * scale_m, Color(color, 0.3))
				draw_arc(at, claim[3] * scale_m, 0.0, TAU, 48, color if not civ["lapsed"] else Color(0.6, 0.6, 0.6), 2.0)
				if claim[4]:
					draw_rect(Rect2(at - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), color)
					var tag: String = civ["name"]
					var now: String = world.civ_public["rel"].get(Civs.pair(civ["id"], mine), "") if mine != 0 else ""
					if civ["id"] == mine:
						tag += " (yours)"
					elif now != "":
						tag += " (%s)" % world.relation_text(civ["id"], mine).to_lower()
					draw_string_outline(font, at + Vector2(8.0, -6.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color.BLACK)
					draw_string(font, at + Vector2(8.0, -6.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

		# What you have not been near is unknown, and so is who has claimed
		# it. Towns are known to everybody.
		if fog == null or fog_of != world.chart_version:
			_paint_fog()
		draw_texture_rect(fog, whole, false)

		var goal: Dictionary = ui.player.world.commons.marker
		if not goal.is_empty():
			var rally := spot(goal.point.x,goal.point.z)
			draw_circle(rally,9.0,Color("123048"))
			draw_arc(rally,7.0,0,TAU,24,Color("52ffed"),2.0)
			_label(rally + Vector2(10,-9),goal.name + " • " + goal.progress,Color("52ffed"))
		if destination_name != "":
			var target := spot(destination.x, destination.y)
			var origin: Vector3 = ui.player.global_position
			if ui.player.terrain.realm_at(origin.x, origin.z) == 0:
				var start := spot(origin.x, origin.z)
				var metres := Vector2(origin.x, origin.z).distance_to(destination)
				if start.distance_to(target) > 12.0:
					draw_dashed_line(start, target, Color("071627"), 4.0, 7.0)
					draw_dashed_line(start, target, Ui.GOOD, 2.0, 7.0)
				_label(Vector2(12, 23), "%s   %d m" % [destination_name, roundi(metres)], Ui.GOOD, 16)
			draw_arc(target, 12.0, 0, TAU, 40, Color.BLACK, 5.0, true)
			draw_arc(target, 12.0, 0, TAU, 40, Ui.GOOD, 2.5, true)

		for town in world.towns:
			var at: Vector2 = spot(town.position.x, town.position.z)
			draw_arc(at, TownScript.RADIUS * scale_m, 0.0, TAU, 32, Color(1.0, 0.85, 0.3), 1.5)
			draw_rect(Rect2(at - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(1.0, 0.85, 0.3))
			draw_string_outline(font, at + Vector2(8.0, 5.0), town.town_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color.BLACK)
			draw_string(font, at + Vector2(8.0, 5.0), town.town_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.92, 0.6))

		# The places you have searched, filled in, and those you have only
		# seen or heard of, in outline.
		for place in world.places:
			if place.searched or place.known:
				var at: Vector2 = spot(place.position.x, place.position.z)
				var corners := PackedVector2Array([at + Vector2(0.0, -5.0), at + Vector2(5.0, 0.0), at + Vector2(0.0, 5.0), at + Vector2(-5.0, 0.0), at + Vector2(0.0, -5.0)])
				var ink: Color = Color(0.86, 0.83, 0.76) if place.searched else Color(1.0, 0.8, 0.45)
				if place.searched:
					draw_colored_polygon(corners, ink)
				else:
					draw_polyline(corners, Color.BLACK, 4.0)
					draw_polyline(corners, ink, 2.0)
				draw_string_outline(font, at + Vector2(8.0, 4.0), place.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.BLACK)
				draw_string(font, at + Vector2(8.0, 4.0), place.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)

		# Only your own people are shown, so the map cannot be used to hunt:
		# your civilization in white, friends in green, your party in gold.
		# The server sends nobody else.
		for id in world.friends:
			var p: Vector2 = world.friends[id]
			var kind: int = world.friend_kinds.get(id, 1)
			var ink: Color = Ui.ACCENT if kind & 4 else (Ui.GOOD if kind & 2 else Color.WHITE)
			draw_circle(spot(p.x, p.y), 5.0, Color.BLACK)
			draw_circle(spot(p.x, p.y), 4.0, ink)
			draw_string_outline(font, spot(p.x, p.y) + Vector2(7.0, 4.0), world.player_names.get(id, ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
			draw_string(font, spot(p.x, p.y) + Vector2(7.0, 4.0), world.player_names.get(id, ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)

		# What you dropped when you died, where you wake, and your own markers.
		var own_bag: String = "%s's bag" % world.player_names.get(ui.player.multiplayer.get_unique_id(), "")
		for bag in world.bags.values():
			if bag.label == own_bag:
				var at: Vector2 = spot(bag.position.x, bag.position.z)
				draw_rect(Rect2(at - Vector2(5.0, 4.0), Vector2(10.0, 9.0)), Color.BLACK)
				draw_rect(Rect2(at - Vector2(4.0, 3.0), Vector2(8.0, 7.0)), BAG)
				_label(at + Vector2(8.0, 4.0), "Your bag", BAG)
		if world.wake_bed:
			var at: Vector2 = spot(world.wake.x, world.wake.z)
			draw_rect(Rect2(at - Vector2(7.0, 3.0), Vector2(14.0, 7.0)), Color.BLACK)
			draw_rect(Rect2(at - Vector2(6.0, 2.0), Vector2(12.0, 5.0)), BED)
			draw_rect(Rect2(at - Vector2(6.0, 5.0), Vector2(3.0, 8.0)), BED)
			_label(at + Vector2(10.0, 4.0), "Your bed", BED)
		for mark in world.marks:
			var at: Vector2 = spot(mark[1], mark[2])
			draw_line(at, at + Vector2(0.0, -13.0), Color.BLACK, 4.0)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-1.0, -15.0), at + Vector2(11.0, -10.0), at + Vector2(-1.0, -5.0)]), Color.BLACK)
			draw_line(at, at + Vector2(0.0, -13.0), MARK, 2.0)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -13.5), at + Vector2(9.0, -10.0), at + Vector2(0.0, -6.5)]), MARK)
			_label(at + Vector2(8.0, 5.0), mark[0], MARK)

		for path in world.atlas.routes:
			var objective: Vector3 = path.points[world.atlas.target(path)]
			var pin := spot(objective.x, objective.z)
			var done: bool = world.atlas.progress.get(path.tier, 0) >= 5
			var ink := Ui.GOOD if done else Color("ffdd89")
			draw_rect(Rect2(pin - Vector2(5,5), Vector2(10,10)), Color.BLACK)
			draw_rect(Rect2(pin - Vector2(4,4), Vector2(8,8)), ink)
			if zoom >= 2 or pin.distance_to(get_local_mouse_position()) < 16:
				_label(pin + Vector2(7,16), world.atlas.map_name(path), ink)
		for beast in world.myths.beasts:
			if beast.realm != 0:
				continue
			var den := spot(beast.lair.x, beast.lair.z)
			var tint := Color(beast.COLORS[beast.legend])
			draw_circle(den, 5, Color.BLACK)
			draw_circle(den, 3.5, tint)
			_label(den + Vector2(6, -5), beast.creature_name(), tint)
		var island = world.events
		if island.active():
			var beacon := spot(island.point.x, island.point.z)
			draw_circle(beacon, 9, Color.BLACK)
			draw_arc(beacon, 8, 0, TAU, 28, Ui.ACCENT, 2.5, true)
			draw_circle(beacon, 3, Ui.ACCENT)
			_label(Vector2(12, size.y - 36), island.NAMES[island.kind] + "   ·   " + island.hint(), Ui.ACCENT, 15)
			if island.blood:
				_label(Vector2(12, size.y - 58), "Blood Moon   ·   Hunt aggressive creatures for Star Filament", Color("ff8581"), 15)

		# Give a regional clue without revealing an undiscovered hollow.
		var site = world.moonfall_site()
		if site != null and world.moonfall_claimed < world.day:
			var hint: String = "Moonfall   ·   Search the hollow in %s" % ui.player.terrain.REGION_NAME[site.tier]
			if site.known or site.searched:
				hint = "Moonfall   ·   %s" % site.title
				draw_arc(spot(site.position.x, site.position.z), 9.0, 0, TAU, 28, Ui.GOOD, 2.0, true)
			_label(Vector2(12, size.y - 14), hint, Ui.GOOD, 15)

		# You: an arrow pointing the way you face. On a moon the map is of
		# the island still, so it says where you are instead.
		var me: Vector3 = ui.player.global_position
		var realm: int = ui.player.terrain.realm_at(me.x, me.z)
		if realm > 0:
			_label(Vector2(16.0, 28.0), "You are on %s, far from the island. This map is of the island" % Realms.name_of(realm), Color.WHITE)
			return
		var here: Vector2 = spot(me.x, me.z)
		var yaw: float = ui.player.rotation.y
		var ahead := Vector2(-sin(yaw), -cos(yaw))
		var side := Vector2(ahead.y, -ahead.x)
		draw_colored_polygon(PackedVector2Array([here + ahead * 11.0, here - ahead * 6.0 + side * 6.0, here - ahead * 6.0 - side * 6.0]), Color.WHITE)
		draw_polyline(PackedVector2Array([here + ahead * 11.0, here - ahead * 6.0 + side * 6.0, here - ahead * 6.0 - side * 6.0, here + ahead * 11.0]), Color.BLACK, 1.5)
