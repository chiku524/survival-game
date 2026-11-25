extends Node
## The civilization panel and the map. Both only show what the server last
## sent and ask it for changes.

const Items := preload("res://src/items.gd")
const Civs := preload("res://src/civs.gd")
const TownScript := preload("res://src/town.gd")

const MAP_PIXELS := 620.0

var hud
var player
var panel: Control
var map_panel: Control
var map_view: MapView

## The server's latest word on this player's own civilization.
var state := {"id": 0, "invites": [], "free": [], "asks": []}
var heading: Label
var info: Label
var name_box: LineEdit
var leader_tools: Control
var leave: Button
var people: VBoxContainer
var guests: VBoxContainer
var gifts: VBoxContainer
var others: VBoxContainer


func build() -> void:
	var box: VBoxContainer = hud.market._panel("Civilization")
	panel = box.get_meta("root")
	heading = box.get_child(0)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)

	var left: VBoxContainer = hud._column(columns, "Standing")
	left.custom_minimum_size = Vector2(330.0, 0.0)
	info = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(330.0, 0.0)
	left.add_child(info)
	leader_tools = VBoxContainer.new()
	left.add_child(leader_tools)
	var row := HBoxContainer.new()
	leader_tools.add_child(row)
	name_box = LineEdit.new()
	name_box.max_length = 24
	name_box.placeholder_text = "A new name"
	name_box.custom_minimum_size = Vector2(220.0, 0.0)
	row.add_child(name_box)
	hud.market._button(row, "Rename", func(): player.world.request("civ_name", name_box.text))
	row = HBoxContainer.new()
	leader_tools.add_child(row)
	for i in Civs.COLORS.size():
		var swatch: Button = hud.market._button(row, "", func(): player.world.request("civ_color", i))
		swatch.custom_minimum_size = Vector2(34.0, 34.0)
		var style := StyleBoxFlat.new()
		style.bg_color = Civs.COLORS[i]
		style.set_corner_radius_all(4)
		for part in ["normal", "hover", "pressed"]:
			swatch.add_theme_stylebox_override(part, style)
	leave = hud.market._button(left, "Leave this civilization", func(): player.world.request("civ_leave"))

	var middle: VBoxContainer = hud._column(columns, "Members")
	people = hud.market._list(middle, Vector2(400.0, 260.0))
	var label := Label.new()
	label.text = "Players you can invite"
	label.modulate = Color(1.0, 0.85, 0.5)
	middle.add_child(label)
	guests = hud.market._list(middle, Vector2(400.0, 150.0))

	var right: VBoxContainer = hud._column(columns, "Give to the treasury")
	gifts = hud.market._list(right, Vector2(360.0, 210.0))
	label = Label.new()
	label.text = "Other civilizations"
	label.modulate = Color(1.0, 0.85, 0.5)
	right.add_child(label)
	others = hud.market._list(right, Vector2(360.0, 200.0))

	var hint := Label.new()
	hint.text = "C or Esc closes this. N shows the map. Coins you give pay the upkeep; goods are used up. Both raise the level. War costs 100 coins and begins a day after it is declared."
	hint.modulate = Color(1.0, 1.0, 1.0, 0.65)
	box.add_child(hint)

	box = hud.market._panel("Map")
	map_panel = box.get_meta("root")
	map_view = MapView.new()
	map_view.ui = self
	map_view.custom_minimum_size = Vector2(MAP_PIXELS, MAP_PIXELS)
	box.add_child(map_view)
	hint = Label.new()
	hint.text = "North is up. Gold squares are market towns; rings are claimed land. N or Esc closes this."
	hint.modulate = Color(1.0, 1.0, 1.0, 0.65)
	box.add_child(hint)


func close() -> void:
	panel.visible = false
	map_panel.visible = false


func toggle_map() -> void:
	if map_panel.visible:
		hud.toggle_menu()
	else:
		hud.open_panel(map_panel)


## The server has sent this player's standing; `open` also shows the panel.
func show_state(new_state: Dictionary, open: bool) -> void:
	state = new_state
	if open and not panel.visible:
		hud.open_panel(panel)
	refresh()


func refresh() -> void:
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
	leave.visible = member

	if not member:
		heading.text = "Civilization"
		info.text = "You belong to no civilization.\n\nTo found one, build a Town Hall (Tab, then Build) on open ground well away from a market town and from anyone else's land. Or ask the leader or an officer of one to invite you."
		for invite in state["invites"]:
			var row := HBoxContainer.new()
			people.add_child(row)
			_text(row, "%s invites you" % invite[1], 250.0)
			hud.market._button(row, "Join", func(): world.request("civ_join", invite[0]))
	else:
		heading.text = mine["name"]
		var lines := PackedStringArray()
		lines.append("You are its %s." % Civs.RANKS[rank].to_lower())
		if state["next"] > 0:
			lines.append("Level %d   (%d of %d points to level %d)" % [state["level"], state["points"], state["next"], state["level"] + 1])
		else:
			lines.append("Level %d, the highest" % state["level"])
		lines.append("Members: %d of %d" % [state["members"].size(), state["limit"]])
		lines.append("Outposts: %d of %d" % [state["outposts"], state["level"]])
		lines.append("Land reaches %d m from the town hall" % int(Civs.hall_radius(state["level"])))
		lines.append("Treasury: %d coins" % state["coins"])
		lines.append("Upkeep: %d coins, due in %d days" % [state["upkeep"], state["due"]])
		if mine["lapsed"]:
			lines.append("UPKEEP IS UNPAID. The land is not protected.")
		elif state["unpaid"] > 0:
			lines.append("The last upkeep was missed.")
		info.text = "\n".join(lines)

		for m in state["members"]:
			var row := HBoxContainer.new()
			people.add_child(row)
			_text(row, "%s%s\n%s%s" % [m[1], "  (you)" if m[4] else "", Civs.RANKS[m[2]], "" if m[3] else ", away"], 190.0)
			if m[4]:
				continue
			if rank == 2:
				if m[2] == 0:
					hud.market._button(row, "Officer", func(): world.request("civ_rank", [m[0], 1]))
				else:
					hud.market._button(row, "Member", func(): world.request("civ_rank", [m[0], 0]))
					hud.market._button(row, "Leader", func(): world.request("civ_rank", [m[0], 2]))
			if rank >= 1 and m[2] < rank:
				hud.market._button(row, "Remove", func(): world.request("civ_kick", m[0]))
		if rank >= 1:
			for free in state["free"]:
				var row := HBoxContainer.new()
				guests.add_child(row)
				_text(row, free[1], 250.0)
				hud.market._button(row, "Invite", func(): world.request("civ_invite", free[0]))

		for item in player.inventory:
			var have: int = player.count(item)
			if have <= 0 or (item != "Coins" and not Items.tradeable(item)):
				continue
			var row := HBoxContainer.new()
			gifts.add_child(row)
			_text(row, "%s  x%d" % [item, have], 170.0)
			for amount in [1, 10]:
				hud.market._button(row, str(amount), func(): world.request("civ_give", [item, amount]))
			hud.market._button(row, "All", func(): world.request("civ_give", [item, have]))

	var asked := {}
	for ask in state["asks"]:
		asked[ask[0]] = ask[1]
	for civ in world.civ_public["civs"]:
		if civ["id"] == state["id"]:
			continue
		var now: String = world.civ_public["rel"].get(Civs.pair(civ["id"], state["id"]), "neutral") if member else "neutral"
		var row := HBoxContainer.new()
		others.add_child(row)
		var note: String = world.relation_text(civ["id"], state["id"]) if member else "neutral"
		if asked.has(civ["id"]):
			note += ", offers %s" % ("an alliance" if asked[civ["id"]] == "ally" else "peace")
		_text(row, "%s\nlevel %d, %s" % [civ["name"], civ["level"], note], 190.0)
		if rank < 2:
			continue
		if now == "neutral":
			hud.market._button(row, "Ally", func(): world.request("civ_rel", [civ["id"], "ally"]))
		if now != "war":
			hud.market._button(row, "War", func(): world.request("civ_rel", [civ["id"], "war"]))
		if now != "neutral":
			hud.market._button(row, "Peace" if now == "war" else "End", func(): world.request("civ_rel", [civ["id"], "neutral"]))
		if now == "war":
			hud.market._button(row, "Yield", func(): world.request("civ_rel", [civ["id"], "surrender"]))


func _text(parent: Control, text: String, width: float) -> void:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(width, 0.0)
	parent.add_child(label)


## The island from above, with towns, claimed land, and where you are.
class MapView extends Control:
	const Civs := preload("res://src/civs.gd")
	const TownScript := preload("res://src/town.gd")
	const CELLS := 248

	var ui
	var picture: ImageTexture

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	## Where a place in the world is on the map.
	func spot(x: float, z: float) -> Vector2:
		var terrain = ui.player.terrain
		return Vector2(x / terrain.SIZE + 0.5, z / terrain.SIZE + 0.5) * size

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
		var scale_m: float = size.x / ui.player.terrain.SIZE
		draw_texture_rect(picture, Rect2(Vector2.ZERO, size), false)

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

		for town in world.towns:
			var at: Vector2 = spot(town.position.x, town.position.z)
			draw_arc(at, TownScript.RADIUS * scale_m, 0.0, TAU, 32, Color(1.0, 0.85, 0.3), 1.5)
			draw_rect(Rect2(at - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(1.0, 0.85, 0.3))
			draw_string_outline(font, at + Vector2(8.0, 5.0), town.town_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color.BLACK)
			draw_string(font, at + Vector2(8.0, 5.0), town.town_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.92, 0.6))

		# Only your own people are shown, so the map cannot be used to hunt.
		for id in world.remote_players:
			if mine != 0 and world.civ_public["who"].get(id, 0) == mine:
				var p: Vector3 = world.remote_players[id].global_position
				draw_circle(spot(p.x, p.z), 4.0, Color.WHITE)
				draw_string_outline(font, spot(p.x, p.z) + Vector2(7.0, 4.0), world.player_names.get(id, ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
				draw_string(font, spot(p.x, p.z) + Vector2(7.0, 4.0), world.player_names.get(id, ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

		# You: an arrow pointing the way you face.
		var me: Vector3 = ui.player.global_position
		var here: Vector2 = spot(me.x, me.z)
		var yaw: float = ui.player.rotation.y
		var ahead := Vector2(-sin(yaw), -cos(yaw))
		var side := Vector2(ahead.y, -ahead.x)
		draw_colored_polygon(PackedVector2Array([here + ahead * 11.0, here - ahead * 6.0 + side * 6.0, here - ahead * 6.0 - side * 6.0]), Color.WHITE)
		draw_polyline(PackedVector2Array([here + ahead * 11.0, here - ahead * 6.0 + side * 6.0, here - ahead * 6.0 - side * 6.0, here + ahead * 11.0]), Color.BLACK, 1.5)
