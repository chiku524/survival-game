extends CanvasLayer
## On-screen display: needs bars, clock, inventory, crosshair, prompts, and
## the crafting and building menu.

const Gear := preload("res://src/equipment.gd")
const Items := preload("res://src/items.gd")
const StructureScript := preload("res://src/structure.gd")
const Skills := preload("res://src/skills.gd")
const Balance := preload("res://src/balance.gd")
const MarketScript := preload("res://src/market_ui.gd")
const SocialUi := preload("res://src/social_ui.gd")
const CivUi := preload("res://src/civ_ui.gd")
const Settings := preload("res://src/settings.gd")
const SettingsUi := preload("res://src/settings_ui.gd")
const TutorialScript := preload("res://src/tutorial.gd")
const Ui := preload("res://src/ui.gd")
const SlotScript := preload("res://src/item_slot.gd")

## The kinds of thing to make, for the row of choices over the list.
const KINDS := ["All", "Tools", "Weapons", "Wear", "Supplies", "Materials"]

## The player wants to leave this world; true if the game should end too.
signal leave(quit_game: bool)

var player
var paths := preload("res://src/paths_ui.gd").new()
var bars := {}
var clock_label: Label
var place_label: Label
## Under it: who is in the party, and how far off and which way each is.
var party_label: Label
var party_next := 0.0
## And under that the hunts in hand, as the server last told them.
var hunt_label: Label
var weight_label: Label
var guide: Control
var needle: Control
var guide_name: Label
var guide_range: Label
var direction := Vector2.UP
var reticle: Control
var rescues := {}
var last_impact := {}
var last_impact_ms := 0
var hit_time := 0.0
var art_cooling := false
var hit_count := 0
var cooling := false
var threats := {}
const MOONFALL_RANGE := 100.0
var meal_label: Label
var prompt_label: Label
var message_label: Label
var tip: Label
var pause_panel: Control
## The Esc menu's side about the player: coins, BOING wallets, what they carry.
var you_coins: Label
var you_wallets: VBoxContainer
var you_wallet_lines: Array = []
var you_grid: GridContainer
var you_slots: Array = []
var you_none: Label
var you_weight: Label
var help_panel: Control
var flash: ColorRect
var menu: Control
var menu_open := false
var craft_buttons: Array[Button] = []
var build_buttons: Array[Button] = []
var xp_label: Label
var skill_labels := {}
var skill_bars := {}
var skill_rows := {}
## Which kind of thing the list of recipes is showing.
var craft_kind := "All"
var craft_ready: CheckBox
var use_chests: CheckBox
var home_box: VBoxContainer
var sort_quantity := false
var craft_none: Label
var craft_search: LineEdit
var pack_search: LineEdit
var pack_sort: OptionButton
var recipe_terms := PackedStringArray()
var journal := preload("res://src/journal.gd").new()
var quantity: OptionButton
var recipe_sort: OptionButton
var queue_button: Button
var queue_line: Label
var favorite_button: Button
var protect_button: Button
var fitting: SubViewportContainer
var mannequin
var worn_grid: GridContainer
var try_button: Button
var craft_scroll: ScrollContainer
var menu_hint: Label
## The chest being looked into, or -1.
var chest_id := -1
## The box for writing on a sign, and the sign being written on.
var sign_panel: Control
var sign_box: LineEdit
## A town's notice board: its jobs, as the server last told them.
var board_panel: Control
var board_title: Label
var board_list: VBoxContainer
var board_hint: Label
var chest_rent: HBoxContainer
var chest_rent_text: Label
var chest_rent_button: Button
## The bank's lines about BOING wallets: each says something and may have a
## button. `chest_wallet_lines` is what the server sent.
var chest_wallet: VBoxContainer
var chest_wallet_lines: Array = []
## How many coins to take out or bring in, under the bank's line about coins.
var chest_coins: SpinBox
var board_state := {}
## Talking: the lines heard lately, the box for typing one, and who hears it.
var chat_log: VBoxContainer
var chat_back: PanelContainer
var chat_row: HBoxContainer
var chat_edit: LineEdit
var chat_button: Button
var chat_channel := 0
## Every line heard, oldest first: [channel, speaker, words].
var chat_lines: Array = []
## The line over the pieces to build, which also says how much room is left
## in the wilds once the server has answered.
var search_build: LineEdit
var build_hint: Label
## When each of those was heard, in seconds, and how many lines back from
## the latest the box is showing (Page Up and Page Down while typing).
var chat_born: Array = []
var chat_back_by := 0
const CHAT_NAMES := ["Near", "Civ", "World", "Server", "Party", "Tell", "Allies"]
var sign_id := -1
## What is read at a place to find.
var note_panel: Control
var note_title: Label
var note_text: Label
var chest_items := {}
var chest_panel: Control
var chest_columns: Array[VBoxContainer] = []
var chest_title: Label
## The exchange and player-trade panels.
var market
var social
var civ
var settings
var help: Label
var fish_panel: Control
var fish_row: HBoxContainer
var fish_bar: ProgressBar
var fish_labels: Array[Label] = []
var fish_shown: Array = []
var fish_styles: Array[StyleBoxFlat] = []


func _ready() -> void:
	flash = ColorRect.new()
	flash.color = Color(0.8, 0.05, 0.05, 0.0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)

	var root := MarginContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Ui.theme()
	for side in ["left", "top", "right", "bottom"]:
		root.add_theme_constant_override("margin_" + side, 20)
	add_child(root)

	# Top left: the day, the hour, and where you are.
	var where := _card(root, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_BEGIN)
	clock_label = Label.new()
	clock_label.add_theme_font_size_override("font_size", 20)
	clock_label.add_theme_color_override("font_color", Ui.ACCENT)
	where.add_child(clock_label)
	place_label = Ui.hint(where, "")
	place_label.add_theme_color_override("font_color", Ui.TEXT)
	party_label = Ui.hint(where, "")
	party_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	party_label.visible = false
	hunt_label = Ui.hint(where, "")
	hunt_label.visible = false

	# Top right: what is carried, and how heavy it is.
	var pack := _card(root, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN)
	pack.custom_minimum_size = Vector2(119.0, 0.0)
	Ui.heading(pack, "Carrying")
	weight_label = Ui.hint(pack, "")

	_build_guide(root)
	var crosshair := Control.new()
	reticle = crosshair
	crosshair.custom_minimum_size = Vector2(24,24)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crosshair.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	root.add_child(crosshair)
	crosshair.draw.connect(func():
		var mid := crosshair.size * 0.5
		for i in 4:
			var ray := Vector2.RIGHT.rotated(i * PI * 0.5)
			crosshair.draw_line(mid + ray * 4, mid + ray * 10, Color(Ui.INK, 0.8), 4, true)
			crosshair.draw_line(mid + ray * 4, mid + ray * 10, Color.WHITE, 1.7, true)
		crosshair.draw_circle(mid, 1.65, Ui.ACCENT)
		_draw_threats(mid)
		if player.dodge_cooldown > 0:
			var fraction: float = player.dodge_cooldown * 1000.0 / Balance.DODGE_RECOVERY_MS
			crosshair.draw_arc(mid, 19, -PI / 2, -PI / 2 + TAU * fraction, 36, Ui.GOOD, 2.5, true)
		var art_left: int = player.art_ready_ms - Time.get_ticks_msec()
		if art_left > 0:
			var fill: float = clampf(float(art_left) / player.Techniques.COOLDOWN, 0.0, 1.0)
			crosshair.draw_arc(mid, 15, -PI/2, -PI/2 + TAU * fill, 32, Color("a9acff"), 2.5, true)
		if hit_time > 0.0:
			var power := hit_time / 0.42
			var ink := Color(Ui.ACCENT if hit_count == 3 else Ui.TEXT, minf(1.0, power * 2))
			for i in 4:
				var ray := Vector2.RIGHT.rotated(PI * 0.25 + i * PI * 0.5)
				var start := mid + ray * (22.0 - 11.0 * power)
				crosshair.draw_line(start, start + ray * (5 + hit_count * 3), ink, 2.5, true)
			for i in hit_count:
				crosshair.draw_circle(mid + Vector2((i - 1) * 9, 30), 3.0, ink))
	# A gap over each of these puts it a little below the crosshair, or a
	# little above the foot of the screen.
	prompt_label = _pill(root, Control.SIZE_SHRINK_CENTER, 170.0, true, 17)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label = _pill(root, Control.SIZE_SHRINK_END, 120.0, false, 18)
	xp_label = _pill(root, Control.SIZE_SHRINK_BEGIN, 76.0, true, 16)
	xp_label.add_theme_color_override("font_color", Ui.ACCENT)
	var spacer: Control = xp_label.get_meta("pill").get_parent().get_child(0)
	spacer.hide()
	guide.visibility_changed.connect(func(): spacer.visible = guide.visible)

	tip = _label(root, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_END, 14)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.85))

	var stats := _card(root, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END)
	stats.add_theme_constant_override("separation", 7)
	_bar(stats, "Health", Color("ff727e"))
	_bar(stats, "Hunger", Color("ffc267"))
	_bar(stats, "Thirst", Color("62cbff"))
	_bar(stats, "Stamina", Color("63e2bd"))
	_bar(stats, "Warmth", Color("ff9062"))
	meal_label = Ui.hint(stats, "")
	meal_label.add_theme_color_override("font_color", Ui.GOOD)
	meal_label.visible = false

	_build_chat(root)
	_build_quick(root)
	_build_fishing()
	_build_pause()
	_build_menu()
	paths.setup(self)
	_build_pack()
	_build_sign()
	_build_note()
	_build_board()
	_build_chest()
	market = MarketScript.new()
	market.hud = self
	market.player = player
	add_child(market)
	market.build()
	social = SocialUi.new()
	social.hud = self
	social.player = player
	add_child(social)
	social.build()
	civ = CivUi.new()
	civ.hud = self
	civ.player = player
	add_child(civ)
	civ.build()
	journal.setup(self,pack)
	var tutorial = TutorialScript.new()
	tutorial.player = player
	add_child(tutorial)
	settings = SettingsUi.new()
	add_child(settings)
	settings.closed.connect(func():
		journal.style()
		write_help()
		if menu_open:
			toggle_menu())


# Triggered by the same animation locally and on remote clients.
func warn_strike(animal) -> void:
	threats[animal] = animal.windup()


func _update_threats(delta: float) -> void:
	if threats.is_empty():
		return
	for animal in threats.keys():
		if not is_instance_valid(animal) or animal.gait != animal.Gait.REAR or animal.is_tame():
			threats.erase(animal)
			continue
		threats[animal] -= delta
		# Bound stale warnings if a movement update was lost.
		if threats[animal] < -0.15:
			threats.erase(animal)
	reticle.queue_redraw()


func _draw_threats(mid: Vector2) -> void:
	if player.down_left > 0:
		reticle.draw_string(ThemeDB.fallback_font, mid + Vector2(-220, -52), "Downed   /   Party rescue   %d s" % ceili(player.down_left), HORIZONTAL_ALIGNMENT_CENTER, 440, 22, Color("ffcd82"))
		return
	if menu_open or player.health <= 0:
		return
	for id in rescues:
		var ally = player.world.remote_players.get(id)
		if ally == null or player.camera.is_position_behind(ally.global_position):
			continue
		var pos: Vector2 = player.camera.unproject_position(ally.global_position + Vector3.UP * 1.5) - reticle.global_position
		var distance: float = player.global_position.distance_to(ally.global_position)
		reticle.draw_rect(Rect2(pos - Vector2(100, 19), Vector2(200, 28)), Color(Ui.INK, 0.92))
		var prompt := "[%s] Revive" % Settings.key_name("bandage") if distance <= 3 else "Rescue  %.0f m" % distance
		reticle.draw_string(ThemeDB.fallback_font, pos - Vector2(100, 0), "%s   /   %d s" % [prompt, ceili(rescues[id])], HORIZONTAL_ALIGNMENT_CENTER, 200, 16, Ui.ACCENT)
	if player.focus_target != null:
		reticle.draw_arc(mid, 21, 0, TAU, 32, Color("7dffef"), 2, true)
		var enemy = player.focus_target
		var title: String = "%s   /   %d HP" % [enemy.creature_name(), ceili(enemy.health)]
		var recent: bool = last_impact.get("target") == enemy.index and Time.get_ticks_msec() - last_impact_ms < 2500
		if recent:
			title += "   /   Break" if last_impact.broken else "   /   %d%% posture" % last_impact.posture
		reticle.draw_rect(Rect2(mid + Vector2(-196, -149), Vector2(392, 31)), Color(Ui.INK, 0.9))
		reticle.draw_string(ThemeDB.fallback_font, mid + Vector2(-196, -129), title, HORIZONTAL_ALIGNMENT_CENTER, 392, 15, Color.WHITE)
		var ratio := clampf(enemy.health / enemy.max_health(), 0.0, 1.0)
		reticle.draw_rect(Rect2(mid + Vector2(-196, -121), Vector2(392 * ratio, 3)), Color("7dffef"))
	if player.charge_start >= 0:
		var fraction := clampf((Time.get_ticks_msec() - player.charge_start) / float(player.Techniques.CHARGE_MS), 0.0, 1.0)
		reticle.draw_arc(mid, 28, -PI/2, -PI/2 + TAU*fraction, 40, Color("ffbd57") if fraction >= 1.0 else Ui.ACCENT, 4, true)
	for animal in threats:
		if not is_instance_valid(animal):
			continue
		var offset: Vector3 = animal.global_position - player.global_position
		var sweep: float = Balance.GREAT_SWEEP if animal.kind in animal.GREAT else Balance.CREATURE_STRIKE_SLACK
		if offset.length() > animal.reach() + sweep + 1.0:
			continue
		var angle: float = Vector2(offset.x, offset.z).angle() + player.rotation.y
		var left := maxf(threats[animal], 0.0)
		var radius: float = 35.0 + 19.0 * left / animal.windup()
		var tint := Color("ff6351") if left * 1000 <= Balance.DODGE_MS else Ui.ACCENT
		if left * 1000 <= player.Techniques.PARRY_MS:
			tint = Color("82ffec")
			reticle.draw_arc(mid, radius + 5, angle - 0.35, angle + 0.35, 16, tint, 2, true)
		if not player.camera.is_position_behind(animal.global_position):
			var mark: Vector2 = player.camera.unproject_position(animal.shape.global_position) - reticle.global_position + Vector2(0, -58)
			var word := "PARRY" if left * 1000 <= player.Techniques.PARRY_MS else ("DODGE" if left * 1000 <= Balance.DODGE_MS else "WINDUP")
			reticle.draw_rect(Rect2(mark - Vector2(55, 18), Vector2(110, 26)), Color(Ui.INK, 0.9))
			reticle.draw_string(ThemeDB.fallback_font, mark - Vector2(55, 0), "%s  %.1f" % [word, left], HORIZONTAL_ALIGNMENT_CENTER, 110, 14, tint)
			reticle.draw_line(mark + Vector2(-55, 7), mark + Vector2(110 * left / animal.windup() - 55, 7), tint, 3)
		reticle.draw_arc(mid, radius, angle - 0.4, angle + 0.4, 20, Ui.INK, 7, true)
		reticle.draw_arc(mid, radius, angle - 0.4, angle + 0.4, 20, tint, 4, true)
		var ray := Vector2.RIGHT.rotated(angle)
		var tip_at := mid + ray * (radius + 10)
		for side in [-1, 1]:
			reticle.draw_line(tip_at, tip_at - ray * 6 + ray.orthogonal() * side * 5, tint, 2.5, true)


func show_impact(data: Dictionary) -> void:
	last_impact = data
	last_impact_ms = Time.get_ticks_msec()
	if data.progress > 0:
		player.mastery[data.weapon] = data.progress
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.pixel_size = 0.00085
	label.font_size = 34 if data.crit or data.broken else 24
	label.outline_size = 7
	var tint := Color.WHITE
	match data.tag:
		"Fire": tint = Color("ff8f62")
		"Lightning", "Shock": tint = Color("83dfff")
		"Bleed", "Slipcut": tint = Color("ff727f")
		"Undertow", "Harvest Moon": tint = Color("98efbb")
	label.modulate = Color("ffbf53") if data.crit else (Color("76ffe1") if data.broken else tint)
	if data.weapon in ["Longbow", "Arcane Staff"] or data.tag == "Undertow":
		_trace_strike(data.at, label.modulate)
	label.text = "%s%d  %s" % ["CRIT " if data.crit else "", data.amount, data.tag]
	if data.broken:
		label.text += "\nPOSTURE BREAK"
	elif data.tag != "Bleed":
		label.text += "\n%s%d%% posture" % ["M%d   " % data.mastery if data.mastery > 0 else "", data.posture]
	player.world.add_child(label)
	label.global_position = data.at + Vector3.UP * 0.45
	var rise := label.create_tween().set_parallel()
	rise.tween_property(label, "position:y", label.position.y + 1.1, 0.82).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rise.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.42)
	rise.tween_property(label, "outline_modulate:a", 0.0, 0.4).set_delay(0.42)
	rise.chain().tween_callback(label.queue_free)


# A short tracer shows the actual server-confirmed endpoint, including a
# lightning jump. It shares a mesh and never participates in collision.
func _trace_strike(at: Vector3, color: Color) -> void:
	var start: Vector3 = player.hand.global_position if not Settings.third else player.figure.hand.global_position
	var distance := at.distance_to(start)
	if distance < 0.1:
		return
	var mat := preload("res://src/materials.gd")
	var trace := mat.add_mesh(player.world, mat.box(Vector3.ONE), mat.glowing(color, 1.6), Vector3.ZERO)
	trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trace.global_position = start.lerp(at, 0.5)
	trace.look_at(at, Vector3.RIGHT if absf(start.direction_to(at).y) > 0.98 else Vector3.UP)
	trace.scale = Vector3(0.025, 0.025, distance)
	var fade := trace.create_tween()
	fade.tween_property(trace, "scale", Vector3(0.001, 0.001, distance), 0.16)
	fade.tween_callback(trace.queue_free)


func confirm_hit(count: int) -> void:
	hit_count = count
	hit_time = 0.42
	reticle.queue_redraw()


func _build_guide(root: Control) -> void:
	var box := _card(root, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN)
	guide = box.get_parent()
	guide.hide()
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	needle = Control.new()
	needle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	needle.custom_minimum_size = Vector2(42, 42)
	row.add_child(needle)
	needle.draw.connect(func():
		var mid := needle.size * 0.5
		var side := direction.orthogonal()
		needle.draw_arc(mid, 18, 0, TAU, 40, Ui.EDGE, 1.5, true)
		needle.draw_circle(mid + Vector2.UP * 18, 2.3, Ui.ACCENT)
		needle.draw_colored_polygon(PackedVector2Array([mid + direction * 14, mid - direction * 9 + side * 8, mid - direction * 5, mid - direction * 9 - side * 8]), Ui.GOOD))
	var labels := VBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(labels)
	guide_name = Ui.hint(labels, "")
	guide_name.add_theme_color_override("font_color", Ui.ACCENT)
	guide_name.add_theme_font_size_override("font_size", 17)
	guide_range = Ui.hint(labels, "")


func _update_guide() -> void:
	var view = civ.map_view
	var at: Vector3 = player.global_position
	if menu_open:
		guide.hide()
		return
	var chamber = player.world.vault_at(at)
	needle.visible = chamber == null
	if chamber != null:
		guide.show()
		guide_name.text = chamber.room_name()
		guide_range.text = chamber.objective()
		return
	var here := Vector2(at.x, at.z)
	var island = player.world.events
	if view.tracking_day >= 0:
		if view.tracking_day != island.stamp or island.claimed >= island.stamp or view.destination_name.is_empty():
			view.destination_name = ""
			view.tracking_day = -1
		else:
			view.destination = Vector2(island.point.x, island.point.z)
	var automatic: bool = view.destination_name.is_empty()
	var point: Vector2 = view.destination
	var title: String = view.destination_name
	var shared: Dictionary = player.world.commons.marker
	if automatic and not shared.is_empty():
		point = Vector2(shared.point.x,shared.point.z)
		title = shared.name + " • " + shared.progress
	elif automatic:
		var site = player.world.moonfall_site()
		if site == null or player.world.moonfall_claimed >= player.world.day or at.distance_squared_to(site.position) > MOONFALL_RANGE * MOONFALL_RANGE:
			guide.hide()
			return
		var chest: Vector3 = site.cache.global_position
		point = Vector2(chest.x, chest.z)
		title = "Moonfall"
		if here.distance_to(point) <= 10.0:
			title = "Claim the shard" if site.searched else "Search the strongbox"
	guide.visible = player.terrain.realm_at(at.x, at.z) == 0
	if not guide.visible:
		return
	var metres := here.distance_to(point)
	if not automatic and view.tracking_day < 0 and metres <= 6.0:
		player.show_message("Reached %s" % view.destination_name)
		view.destination_name = ""
		guide.hide()
		return
	var target := Vector3(point.x, at.y, point.y)
	guide_name.text = title
	guide_range.text = "%d m  ·  %s" % [roundi(metres), player.world.compass(at, target)]
	var next: Vector2 = (point - here).normalized().rotated(player.rotation.y)
	if next.is_zero_approx():
		next = Vector2.UP
	if not next.is_equal_approx(direction):
		direction = next
		needle.queue_redraw()


func _process(delta: float) -> void:
	paths.tick()
	if not rescues.is_empty():
		for id in rescues.keys():
			rescues[id] -= delta
			if rescues[id] <= 0:
				rescues.erase(id)
		reticle.queue_redraw()
	journal.update(delta)
	_update_threats(delta)
	if hit_time > 0.0 or player.dodge_cooldown > 0.0 or cooling or art_cooling or player.art_ready_ms > Time.get_ticks_msec():
		art_cooling = player.art_ready_ms > Time.get_ticks_msec()
		hit_time = maxf(0.0, hit_time - delta)
		cooling = player.dodge_cooldown > 0.0
		reticle.queue_redraw()
	_update_guide()
	bars["Health"].value = player.health
	bars["Hunger"].value = player.hunger
	bars["Thirst"].value = player.thirst
	bars["Stamina"].value = player.stamina
	bars["Warmth"].value = player.warmth
	_update_fishing()
	flash.color.a = player.hurt_flash * (0.0 if Settings.display["Reduced flashes"] else 0.35)

	prompt_label.text = Settings.show(player.prompt)
	prompt_label.get_meta("pill").visible = not menu_open and player.prompt != ""
	# What was said fades after a while, and comes back while typing.
	var now: float = Time.get_ticks_msec() / 1000.0
	if now >= party_next:
		party_next = now + 0.5
		party_label.text = party_lines()
		party_label.visible = party_label.text != ""
	var newest: float = 0.0
	if chat_back_by != 0 and not chat_row.visible:
		chat_back_by = 0
		_chat_fill()
	for line in chat_log.get_children():
		line.modulate.a = 1.0 if chat_row.visible else clampf(Balance.CHAT_SHOWN_SECONDS - (now - float(line.get_meta("born"))), 0.0, 1.0)
		line.visible = line.modulate.a > 0.0
		newest = maxf(newest, line.modulate.a)
	chat_back.visible = newest > 0.0 and (chat_row.visible or (not menu_open and Settings.display["Chat history"]))
	chat_back.modulate.a = newest
	message_label.text = player.message
	message_label.get_meta("pill").visible = player.message != ""

	# The skill being trained, for a few seconds after each gain.
	var xp_pill: Control = xp_label.get_meta("pill")
	xp_pill.visible = Settings.display["XP notices"] and player.xp_time > 0.0 and not menu_open
	if xp_pill.visible:
		var xp: int = player.skills.get(player.xp_skill, 0)
		var lvl: int = Skills.level(xp)
		xp_pill.modulate.a = minf(player.xp_time, 1.0)
		if lvl >= Skills.MAX_LEVEL:
			xp_label.text = "%s %d   +%d xp" % [player.xp_skill, lvl, player.xp_gain]
		else:
			xp_label.text = "%s %d   +%d xp   %d to level %d" % [player.xp_skill, lvl, player.xp_gain, Skills.xp_for(lvl + 1) - xp, lvl + 1]

	for i in quick_slots.size():
		var item: String = Settings.quick[i]
		quick_slots[i].put(item, player.count(item), player.condition(item), item != "" and item == player.hand_item)
	quick_row.visible = not menu_open and Settings.display["Quick slots"]
	meal_label.visible = player.meal != ""
	if meal_label.visible:
		meal_label.text = "Meal: %s  %d:%02d" % [Items.meal_words(player.meal), int(player.meal_left) / 60, int(player.meal_left) % 60]
	weight_label.text = "Weight  %d" % roundi(player.carried_weight)
	if pack_panel.visible:
		pack_weight.text = weight_label.text


## The party, a line each, from what the map is told of where they are.
## Nothing for somebody in no party.
func party_lines() -> String:
	var world = player.world
	var here: Vector3 = player.global_position
	var lines: PackedStringArray = []
	for id in world.friends:
		if int(world.friend_kinds.get(id, 0)) & 4:
			var at: Vector2 = world.friends[id]
			var far: float = Vector2(at.x - here.x, at.y - here.z).length()
			var spot: String = "beside you" if far < 30.0 else "%d m %s" % [roundi(far), world.compass(here, Vector3(at.x, 0.0, at.y))]
			lines.append("%s  %s" % [world.player_names.get(id, "Somebody"), spot])
	if lines.is_empty():
		return ""
	return "Party\n" + "\n".join(lines)


## The server says what hunts are in hand: a line each, or none.
func set_hunts(lines: Array) -> void:
	hunt_label.text = "Hunts\n" + "\n".join(PackedStringArray(lines))
	hunt_label.visible = not lines.is_empty()


func set_clock(day: int, time_of_day: float, status: String, season: String = "") -> void:
	var hours: int = int(time_of_day)
	var minutes: int = int(fmod(time_of_day, 1.0) * 60.0)
	clock_label.text = "Day %d%s   %02d:%02d" % [day, ", " + season if season != "" else "", hours, minutes]
	place_label.text = status
	place_label.visible = status != ""


## The keys, with whatever the player has chosen: a short line in the corner
## and the whole list on the Controls screen.
func write_help() -> void:
	var k := func(action: String) -> String: return Settings.key_name(action)
	tip.text = "[%s] Craft & build     [%s] Inventory     [Esc] Menu" % [k.call("menu"), k.call("inventory")]
	help.text = "%s %s %s %s move   %s sprint   %s sneak   %s jump\n" % [k.call("forward"), k.call("left"), k.call("back"), k.call("right"), k.call("sprint"), k.call("sneak"), k.call("jump")]
	help.text += "Click: attack / gather   Right click: block   %s: shoot, or throw a spear\n" % k.call("shoot")
	help.text += "%s: use / feed / fish / drink   %s: take apart\n" % [k.call("use"), k.call("take_apart")]
	help.text += "%s: craft, build, skills, settings   %s: eat   %s: bandage   %s: trade\n" % [k.call("menu"), k.call("eat"), k.call("bandage"), k.call("trade")]
	help.text += "%s: civilization   %s: history   %s: map   %s: view   %s: sound on/off   %s: talk\n" % [k.call("civ"), k.call("history"), k.call("map"), k.call("view"), k.call("mute"), k.call("chat")]
	help.text += "%s: what you carry   %s: friends and party   1 to 8: hold, eat, or use what is on that key\n" % [k.call("inventory"), k.call("friends")]
	help.text += "Mouse wheel: change what you hold, or the piece being built\n"
	help.text += "%s: training target in town    Jump + attack: plunge    %s: revive nearby ally    Move + %s: roll\n" % [k.call("practice"), k.call("bandage"), k.call("dodge")]
	help.text += "Middle mouse or %s: charge    %s: lock target    %s: weapon art    Right click before impact: parry\n" % [k.call("charge"), k.call("focus"), k.call("shoot")]
	help.text += "Esc: this menu, or close whatever is open"
	if menu_hint != null:
		menu_hint.text = "%s beside another player: trade      %s: your civilization      %s: map      Better trees and ore lie further from the middle of the island." % [k.call("trade"), k.call("civ"), k.call("map")]


## The menu Esc opens, and the list of keys behind its Controls button.
func _build_pause() -> void:
	var window := Ui.window(self, "Menu", toggle_menu, "Resume")
	pause_panel = window.get_meta("root")
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 30)
	window.add_child(sides)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(300.0, 0.0)
	box.add_theme_constant_override("separation", 10)
	sides.add_child(box)
	_build_you(sides)
	var resume := Ui.primary(_wide(box, "Back to the game", toggle_menu))
	resume.custom_minimum_size = Vector2(0.0, 44.0)
	_wide(box, "Field journal & display", journal.open)
	_wide(box, "Controls", func(): open_panel(help_panel))
	_wide(box, "Settings", func():
		open_panel(settings)
		settings.open())
	box.add_child(Ui.rule())
	_wide(box, "Leave for the start menu", func(): leave.emit(false))
	_wide(box, "Quit the game", func(): leave.emit(true))
	Ui.hint(box, "The world goes on while this is open, and is saved when you leave.", 300.0)

	box = Ui.window(self, "Controls", func(): open_panel(pause_panel), "Back")
	help_panel = box.get_meta("root")
	help = Label.new()
	help.add_theme_constant_override("line_spacing", 9)
	box.add_child(help)
	box.add_child(Ui.rule())
	Ui.hint(box, "Every key can be changed in Settings.")
	write_help()


## The Esc menu's other side: the player's coins, wallets and pack.
func _build_you(parent: Control) -> void:
	var col := Ui.column(parent, "Your coins", 8.0 * 48.0 + 7.0 * 5.0)
	you_coins = Label.new()
	you_coins.add_theme_font_size_override("font_size", 20)
	you_coins.add_theme_color_override("font_color", Color.WHITE)
	col.add_child(you_coins)
	you_wallets = VBoxContainer.new()
	you_wallets.add_theme_constant_override("separation", 6)
	col.add_child(you_wallets)
	Ui.heading(you_wallets, "BOING wallets")
	col.add_child(Ui.rule())
	Ui.heading(col, "What you carry")
	you_grid = GridContainer.new()
	you_grid.columns = 8
	you_grid.add_theme_constant_override("h_separation", 5)
	you_grid.add_theme_constant_override("v_separation", 5)
	col.add_child(you_grid)
	you_none = Ui.hint(col, "You carry nothing yet.")
	you_weight = Ui.hint(col, "")
	_wide(col, "Open what you carry", toggle_pack)


## The Esc menu is opening: fill in the player's side, and ask the server
## for the wallets' latest.
func _fill_you() -> void:
	you_coins.text = "%d coins" % player.count("Coins")
	var items: Array = Items.sorted(player.inventory).filter(func(item): return item != "Coins")
	# Two rows of the most carried; the whole pack is a button away.
	var shown: Array = items.slice(0, 16)
	while you_slots.size() < shown.size():
		var slot = SlotScript.new(48.0)
		slot.chosen.connect(func(_button: int):
			toggle_pack()
			pack_pick(slot.item))
		you_grid.add_child(slot)
		you_slots.append(slot)
	for i in you_slots.size():
		you_slots[i].visible = i < shown.size()
		if i < shown.size():
			you_slots[i].put(shown[i], player.count(shown[i]), player.condition(shown[i]), false)
	you_none.visible = items.is_empty()
	you_weight.text = ("And %d more kinds of thing.   " % (items.size() - shown.size()) if items.size() > shown.size() else "") + weight_label.text
	_fill_you_wallets()
	player.world.request("wallets_ask")


## The server says what the player's wallets hold: a line each, or none if
## the world has no BOING.
func set_wallets(lines: Array) -> void:
	you_wallet_lines = lines
	_fill_you_wallets()


func _fill_you_wallets() -> void:
	you_wallets.visible = not you_wallet_lines.is_empty()
	for old in you_wallets.get_children().slice(1):
		old.queue_free()
	for line in you_wallet_lines:
		Ui.hint(you_wallets, str(line), 8.0 * 48.0 + 7.0 * 5.0).add_theme_color_override("font_color", Color.WHITE)
	if not you_wallet_lines.is_empty():
		Ui.hint(you_wallets, "Export the game wallet's key, or link a wallet of your own, at the bank in any town.", 8.0 * 48.0 + 7.0 * 5.0)


## The Esc menu's wallet lines, as words: for the tests.
func you_words() -> String:
	return " / ".join(PackedStringArray(you_wallet_lines.map(func(line): return str(line))))


func _wide(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 40.0)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


# --- Fishing ----------------------------------------------------------------

## The row of keys to press while a fish is on the line.
func _build_fishing() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.visible = false
	add_child(center)
	fish_panel = center

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	# Pushes the keys below the crosshair.
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, 300.0)
	box.add_child(gap)
	var title := _label(box, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_CENTER, 22)
	title.text = "A fish is on the line! Press the keys in order"
	fish_row = HBoxContainer.new()
	fish_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fish_row.add_theme_constant_override("separation", 8)
	fish_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(fish_row)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.75, 0.95)
	fill.set_corner_radius_all(5)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	back.set_corner_radius_all(5)
	fish_bar = ProgressBar.new()
	fish_bar.custom_minimum_size = Vector2(360.0, 14.0)
	fish_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fish_bar.show_percentage = false
	fish_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fish_bar.add_theme_stylebox_override("fill", fill)
	fish_bar.add_theme_stylebox_override("background", back)
	box.add_child(fish_bar)

	# Done, current, and still to come.
	for color in [Color(0.2, 0.6, 0.3, 0.95), Color(1.0, 0.82, 0.25, 0.98), Color(0.05, 0.08, 0.1, 0.8)]:
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(8)
		fish_styles.append(style)


func _update_fishing() -> void:
	var biting: bool = player.fishing == player.Fishing.BITE and not menu_open
	fish_panel.visible = biting
	if not biting:
		return
	if fish_shown != player.fish_keys:
		fish_shown = player.fish_keys.duplicate()
		for old in fish_labels:
			old.queue_free()
		fish_labels.clear()
		for key in fish_shown:
			var l := Label.new()
			l.text = key
			l.custom_minimum_size = Vector2(58.0, 58.0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 32)
			fish_row.add_child(l)
			fish_labels.append(l)
	for i in fish_labels.size():
		var state: int = 0 if i < player.fish_index else (1 if i == player.fish_index else 2)
		fish_labels[i].add_theme_stylebox_override("normal", fish_styles[state])
		fish_labels[i].add_theme_color_override("font_color", Color.BLACK if state == 1 else Color.WHITE)
	fish_bar.value = player.fish_progress * 100.0


# --- Crafting and building menu ---------------------------------------------

func toggle_menu() -> void:
	if menu_open:
		close_menu()
		if player.capture_mouse:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		chest_panel.visible = false
		menu_open = true
		craft_search.text = ""
		search_build.clear()
		for button in build_buttons:
			button.visible = true
		menu.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		refresh_menu()
		player.world.request("wild_room_ask")


## The server says how many pieces this player has standing in the wilds,
## and how many they may have.
func set_room(standing: int, most: int) -> void:
	build_hint.text = "Click the ground to place. Wilds: %d of %d built" % [standing, most]
	build_hint.add_theme_color_override("font_color", Ui.WARN if most - standing <= 5 else Ui.DIM)


## The wheel scrolls the open menu's list wherever the pointer is: the list
## under it if there is one, otherwise whichever list is showing.
func _input(event: InputEvent) -> void:
	if not menu_open or not menu.visible or not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index != MOUSE_BUTTON_WHEEL_UP and event.button_index != MOUSE_BUTTON_WHEEL_DOWN:
		return
	# The first list is the one to scroll when the pointer is on none.
	var pick: ScrollContainer = null
	for list in menu.find_children("*", "ScrollContainer", true, false):
		if not list.is_visible_in_tree():
			continue
		var under: bool = list.get_global_rect().has_point(event.position)
		if pick == null or under:
			pick = list
		if under:
			break
	if pick != null:
		pick.scroll_vertical += 70 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -70
	get_viewport().set_input_as_handled()


func close_menu() -> void:
	if paths.panel != null:
		paths.panel.hide()
	journal.close()
	if gear_confirm:
		gear_confirm.hide()
		gear_menu.get_popup().hide()
	menu_open = false
	menu.visible = false
	pause_panel.visible = false
	help_panel.visible = false
	chest_panel.visible = false
	if home_box != null:
		home_box.get_meta("root").hide()
	pack_panel.visible = false
	sign_panel.visible = false
	note_panel.visible = false
	board_panel.visible = false
	if chat_row.visible:
		chat_row.visible = false
		chat_edit.release_focus()
	chest_id = -1
	market.close()
	social.panel.visible = false
	social.close_commons()
	civ.close()
	if settings.visible:
		settings.visible = false
		Settings.save_file()


## Show one of the other panels in place of whatever is open.
func open_panel(panel: Control) -> void:
	close_menu()
	menu_open = true
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if panel == pause_panel:
		_fill_you()


## The server has sent what is in a chest: show it beside what you carry.
## `more` is what the bank has to say about renting a second box.
func show_chest(id: int, items: Dictionary, title: String = "Chest", more: Dictionary = {}) -> void:
	# News for a window that is open; one that has been shut stays shut.
	if more.get("refresh", false) and (not chest_panel.visible or id != chest_id):
		return
	if id != chest_id and menu_open:
		close_menu()
	chest_title.text = title
	chest_rent.visible = not more.is_empty()
	if not more.is_empty():
		chest_rent_text.text = more["text"]
		chest_rent_button.text = more["button"]
	chest_wallet_lines = more.get("wallets", [])
	_fill_wallets()
	chest_id = id
	chest_items = items
	menu_open = true
	chest_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill_chest()


func homestead_menu(data: Array) -> void:
	var id: int = data[0]
	var site = player.world.structures.get(id)
	if site == null or player.global_position.distance_to(site.position) > 6:
		return
	if home_box != null:
		home_box.get_meta("root").hide()
		home_box.get_meta("root").queue_free()
	home_box = Ui.window(self, StructureScript.PIECES[site.kind].name, toggle_menu)
	Ui.hint(home_box,data[1],430.0)
	for action in data[2]:
		Ui.small(home_box,data[2][action],player.world.request.bind("homestead",[id,action]))
	open_panel(home_box.get_meta("root"))


func _fill_chest() -> void:
	var sides := [player.inventory, chest_items]
	for side in 2:
		var column: VBoxContainer = chest_columns[side]
		for old in column.get_children():
			old.queue_free()
		var any := false
		var names: Array = sides[side].keys()
		names.sort()
		if sort_quantity:
			var counts: Dictionary = sides[side]
			names.sort_custom(func(a,b): return counts[a] > counts[b] if counts[a] != counts[b] else a < b)
		for item in names:
			var amount: int = sides[side][item]
			if amount <= 0:
				continue
			any = true
			var line := Ui.row(column, "%s   x%d" % [item, amount])
			Ui.small(line, "Store" if side == 0 else "Take", _on_chest_move.bind(side, item, 1))
			Ui.small(line, "All", _on_chest_move.bind(side, item, amount))
		if not any:
			Ui.hint(column, "  Nothing here." if side == 1 else "  You carry nothing.")


func _on_chest_move(side: int, item: String, amount: int) -> void:
	player.world.request("chest_put" if side == 0 else "chest_take", [chest_id, item, amount])


func _build_chest() -> void:
	var box := Ui.window(self, "Chest", toggle_menu)
	chest_panel = box.get_meta("root")
	chest_title = box.get_meta("title")
	var sort := CheckBox.new()
	sort.text = "Largest stacks first"
	sort.toggled.connect(func(on: bool):
		sort_quantity = on
		_fill_chest())
	box.add_child(sort)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)
	for heading in ["You carry", "Stored here"]:
		chest_columns.append(Ui.list(Ui.column(columns, heading), Vector2(390.0, 420.0)))
	Ui.hint(box, "Store or take one at a time, or all at once. What is stored stays here when you die.")
	chest_rent = HBoxContainer.new()
	chest_rent.add_theme_constant_override("separation", 14)
	chest_rent.visible = false
	box.add_child(chest_rent)
	chest_rent_text = Label.new()
	chest_rent_text.custom_minimum_size = Vector2(620.0, 0.0)
	chest_rent_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chest_rent_text.add_theme_color_override("font_color", Ui.ACCENT)
	chest_rent.add_child(chest_rent_text)
	chest_rent_button = Ui.small(chest_rent, "Rent", func(): player.world.request("bank_rent", -1))
	chest_rent_button.custom_minimum_size = Vector2(170.0, 36.0)
	chest_wallet = VBoxContainer.new()
	chest_wallet.add_theme_constant_override("separation", 8)
	chest_wallet.visible = false
	box.add_child(chest_wallet)


func _fill_wallets() -> void:
	for old in chest_wallet.get_children():
		old.queue_free()
	chest_wallet.visible = not chest_wallet_lines.is_empty()
	for line in chest_wallet_lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		chest_wallet.add_child(row)
		var words := Label.new()
		words.custom_minimum_size = Vector2(620.0, 0.0)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var link_to: String = line.get("url", "")
		words.text = str(line.get("text", "")) + ("\n" + link_to if link_to != "" else "")
		row.add_child(words)
		if str(line.get("button", "")) != "":
			var button: Button = Ui.small(row, str(line["button"]), _on_wallet_button.bind(line))
			button.custom_minimum_size = Vector2(170.0, 36.0)
		if line.get("coins", false):
			_coins_row(str(line.get("address", "")))


## Under the bank's line about coins on BOING: how many, Take out, Bring in,
## and Copy address (the game wallet's, to send tokens to it from elsewhere).
func _coins_row(address: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	chest_wallet.add_child(row)
	chest_coins = SpinBox.new()
	chest_coins.min_value = 1
	chest_coins.max_value = 1000000
	chest_coins.step = 1
	chest_coins.value = clampi(int(player.inventory.get("Coins", 0)), 1, 100)
	chest_coins.suffix = "coins"
	chest_coins.custom_minimum_size = Vector2(190.0, 36.0)
	row.add_child(chest_coins)
	for pair in [["Take out", "boing_withdraw"], ["Bring in", "boing_deposit"]]:
		var b: Button = Ui.small(row, pair[0], func(): player.world.request(pair[1], int(chest_coins.value)))
		b.custom_minimum_size = Vector2(150.0, 36.0)
	if address != "":
		var copy: Button = Ui.small(row, "Copy address", func():
			DisplayServer.clipboard_set(address)
			player.show_message("Your game wallet's address is copied"))
		copy.custom_minimum_size = Vector2(170.0, 36.0)


## What the bank says about wallets, as one piece of text, buttons in [ ].
func wallet_words() -> String:
	var said: Array = []
	for line in chest_wallet_lines:
		var link_to: String = line.get("url", "")
		said.append(str(line.get("text", "")) + (" " + link_to if link_to != "" else "") + (" [%s]" % line["button"] if str(line.get("button", "")) != "" else "") + (" [coins] [Take out] [Bring in] [Copy address]" if line.get("coins", false) else ""))
	return " / ".join(said)


## A wallet button: link, unlink, export, or open a link the bank gave. The
## link is also put on the clipboard, for a browser on another machine.
func _on_wallet_button(line: Dictionary) -> void:
	var link_to: String = line.get("url", "")
	if link_to != "":
		DisplayServer.clipboard_set(link_to)
		# The server says what to open, so only ever a web page.
		if link_to.begins_with("https://") or link_to.begins_with("http://"):
			OS.shell_open(link_to)
			player.show_message("The link is open in your browser, and copied")
		else:
			player.show_message("The link is copied")
	elif line.get("action", "") != "":
		player.world.request(line["action"], line.get("arg", -1))


## Grey out what the player cannot make right now, and say why.
func refresh_menu() -> void:
	if chest_panel.visible:
		_fill_chest()
	if pack_panel.visible:
		_fill_pack()
	market.refresh()
	civ.refresh()
	if not menu.visible:
		return
	var stations := {}
	for i in craft_buttons.size():
		var recipe: Dictionary = Items.RECIPES[i]
		var item := Gear.crafted(recipe.item, player.skills)
		var problem: String = player.world.craft_problem(recipe, player.inventory, player.skills, player.global_position, stations)
		var usable: bool = problem == ""
		var tag := "Can make"
		var color: Color = Ui.GOOD
		var cost := _cost_progress(recipe["cost"])
		if problem == "Owned":
			tag = "Owned"
			color = Ui.DIM
			# Something owned and worn can be mended for half the materials.
			if player.condition(item) < 1.0:
				var mend: String = player.world.repair_problem(Gear.product_recipe(recipe, player.skills), player.inventory, player.wear, player.global_position, stations)
				usable = mend == ""
				tag = "Owned, %d%% left" % ceili(player.condition(item) * 100.0)
				color = Ui.WARN
				cost = "Repair: %s%s" % [_cost_progress(Items.repair_cost(recipe)), "" if mend == "" else "  -  " + mend]
		elif problem == "Not enough materials":
			tag = "Need materials"
			color = Ui.DIM
			if use_chests.button_pressed and not craft_ready.button_pressed:
				tag = "Check chests"
				color = Ui.ACCENT
				usable = true
		elif problem != "":
			tag = problem
			color = Ui.WARN
		Ui.write_card(craft_buttons[i], item, tag, color, [cost, recipe["info"]], usable)
	_filter_recipes(false)
	for i in build_buttons.size():
		var piece: Dictionary = StructureScript.PIECES[StructureScript.ORDER[i]]
		var can: bool = Items.can_afford(player.inventory, piece["cost"])
		var need: int = StructureScript.level_for(StructureScript.ORDER[i])
		if Skills.level_of(player.skills, "Building") < need:
			Ui.write_card(build_buttons[i], piece["name"], "Building level %d" % need, Ui.WARN, [Items.cost_text(piece["cost"]), piece["info"]], false)
			continue
		Ui.write_card(build_buttons[i], piece["name"], "Can build" if can else "Need materials", Ui.GOOD if can else Ui.DIM, [Items.cost_text(piece["cost"]), piece["info"]], can)
	for skill in Skills.NAMES:
		var xp: int = player.skills.get(skill, 0)
		skill_labels[skill].text = "%d" % Skills.level(xp)
		skill_bars[skill].value = Skills.progress(xp) * 100.0
		skill_rows[skill].tooltip_text = "%d xp. %s" % [xp, Skills.INFO[skill]]


## Show what is in the pack alongside what the recipe actually consumes.
func _cost_progress(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for item in cost:
		parts.append("%d/%d %s" % [player.count(item), cost[item], item])
	return ", ".join(parts)


static func _search_box(parent: Control, hint: String) -> LineEdit:
	var search := LineEdit.new()
	search.placeholder_text = hint
	search.clear_button_enabled = true
	search.text_submitted.connect(func(_text: String): search.release_focus())
	parent.add_child(search)
	return search


## Filtering reuses the visible menu's affordability and repair checks.
func _filter_recipes(reset_scroll: bool = true) -> void:
	var terms := craft_search.text.to_lower().split(" ", false)
	var any := false
	for i in craft_buttons.size():
		var button := craft_buttons[i]
		var category := craft_kind == "All" or kind_of(Items.RECIPES[i]["item"]) == craft_kind
		var show_it := category and (not craft_ready.button_pressed or not button.disabled)
		for term in terms:
			if not recipe_terms[i].contains(term):
				show_it = false
				break
		button.visible = show_it
		any = any or show_it
	craft_none.visible = not any
	var order := range(craft_buttons.size())
	var mode := recipe_sort.selected
	if mode:
		order.sort_custom(func(a,b):
			var x: Dictionary = Items.RECIPES[a]
			var y: Dictionary = Items.RECIPES[b]
			if mode == 2 and x.tier != y.tier:
				return x.tier < y.tier
			if mode == 3:
				var first := Gear.crafted(x.item,player.skills) in Settings.favorites
				if first != (Gear.crafted(y.item,player.skills) in Settings.favorites):
					return first
			return x.item < y.item)
	for i in order.size():
		var card: Button = craft_buttons[order[i]]
		if card.get_index() != i:
			card.get_parent().move_child(card,i)
	if reset_scroll:
		craft_scroll.scroll_vertical = 0


## Which of the KINDS something made belongs to.
static func kind_of(item: String) -> String:
	if item.ends_with("Spear") or item.ends_with("Sword") or item in ["Bow", "Arrow"]:
		return "Weapons"
	if item.ends_with("Armor") or item in ["Wooden Shield", "Fur Coat", "Leather Pack"]:
		return "Wear"
	if item.ends_with("Axe") or item.ends_with("Pickaxe") or item.ends_with(" Rod") or item in ["Knife", "Torch", "Battering Ram"]:
		return "Tools"
	if item.ends_with("Bar") or item == "Leather":
		return "Materials"
	return "Supplies"


func _build_menu() -> void:
	var box := Ui.window(self, "Make and build", toggle_menu)
	menu = box.get_meta("root")
	var header: HBoxContainer = box.get_meta("header")
	var gear := Ui.quiet(Button.new())
	gear.text = "Settings"
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.pressed.connect(func():
		open_panel(settings)
		settings.open())
	header.add_child(gear)
	header.move_child(gear, header.get_child_count() - 2)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)

	# The list of recipes is long, so it is sorted into kinds and scrolls.
	var craft_side := Ui.column(columns, "Craft", 450.0)
	var kinds := HBoxContainer.new()
	kinds.add_theme_constant_override("separation", 6)
	craft_side.add_child(kinds)
	var group := ButtonGroup.new()
	for kind in KINDS:
		var c := Ui.chip(kinds, kind, group)
		c.button_pressed = kind == craft_kind
		c.pressed.connect(func():
			craft_kind = kind
			_filter_recipes())
	craft_ready = CheckBox.new()
	craft_ready.text = "Ready only"
	craft_ready.focus_mode = Control.FOCUS_NONE
	craft_ready.add_theme_font_size_override("font_size", 14)
	craft_ready.toggled.connect(func(_on: bool): refresh_menu())
	var controls := HBoxContainer.new()
	craft_side.add_child(controls)
	controls.add_child(craft_ready)
	use_chests = CheckBox.new()
	use_chests.text = "Use my chests within 7 m"
	use_chests.add_theme_font_size_override("font_size", 14)
	use_chests.tooltip_text = "Use carried materials first. The server checks your accessible personal chests on click."
	use_chests.toggled.connect(func(_on: bool): refresh_menu())
	controls.add_child(use_chests)
	craft_search = _search_box(craft_side, "Find a recipe, ingredient or station")
	craft_search.tooltip_text = "Try iron sword, flint or campfire. Materials show carried / required."
	var order := HBoxContainer.new()
	craft_side.add_child(order)
	recipe_sort = OptionButton.new()
	for title in ["Recipe order","Name","Tier","Favorites first"]:
		recipe_sort.add_item(title)
	order.add_child(recipe_sort)
	recipe_sort.item_selected.connect(func(_id: int): _filter_recipes())
	quantity = OptionButton.new()
	quantity.add_item("Make now")
	for n in range(1,11):
		quantity.add_item("Queue × %d" % n)
	order.add_child(quantity)
	quantity.tooltip_text = "Choose a batch size, then click recipes. Equipment and repairs are immediate."
	queue_button = Ui.small(order,"Queue empty",func(): player.world.request("cancel_batches"))
	show_queue("")
	var craft := Ui.list(craft_side, Vector2(450.0, 344.0))
	craft_scroll = craft.get_parent()
	for i in Items.RECIPES.size():
		var recipe: Dictionary = Items.RECIPES[i]
		var station: String = recipe["station"]
		var label: String = StructureScript.PIECES[station]["name"] if station != "" else "by hand"
		var boost: String = recipe["boost"][0] if recipe.has("boost") else ""
		recipe_terms.append((" ".join(recipe["cost"].keys()) + " " + recipe["item"] + " " + label + " " + boost).to_lower())
		var b := Ui.card(craft, 2, 74.0)
		b.pressed.connect(_on_craft.bind(i))
		craft_buttons.append(b)
	craft_none = Ui.hint(craft, "  No matches. Try another search or filter.")
	craft_search.text_changed.connect(func(_text: String): _filter_recipes())

	var build_side := Ui.column(columns, "Build", 390.0)
	build_hint = Ui.hint(build_side, "Pick a piece, then click the ground to place it.")
	search_build = _search_box(build_side, "Find a building, station or material")
	var build := Ui.list(build_side, Vector2(390.0, 435.0))
	search_build.text_changed.connect(func(query: String):
		for i in build_buttons.size():
			var piece: Dictionary = StructureScript.PIECES[StructureScript.ORDER[i]]
			var terms: String = piece.name + " " + piece.info + " " + Items.cost_text(piece.cost)
			build_buttons[i].visible = terms.to_lower().contains(query.strip_edges().to_lower())
		build.get_parent().scroll_vertical = 0)
	for kind in StructureScript.ORDER:
		var b := Ui.card(build, 2, 74.0)
		b.pressed.connect(_on_build.bind(kind))
		build_buttons.append(b)

	var learned := Ui.column(columns, "Skills", 220.0)
	Ui.small(learned, "Specializations...", paths.open).tooltip_text = "Point at a skill for what it does."
	for skill in Skills.NAMES:
		var line := VBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_STOP
		line.add_theme_constant_override("separation", 3)
		learned.add_child(line)
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(top)
		var skill_name := Label.new()
		skill_name.text = skill
		skill_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(skill_name)
		skill_labels[skill] = Label.new()
		skill_labels[skill].add_theme_color_override("font_color", Ui.ACCENT)
		top.add_child(skill_labels[skill])
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(220.0, 6.0)
		bar.show_percentage = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(bar)
		skill_bars[skill] = bar
		skill_rows[skill] = line

	box.add_child(Ui.rule())
	menu_hint = Ui.hint(box, "")
	queue_line = Ui.hint(box,"")
	queue_line.hide()
	write_help()


# --- What you carry ---------------------------------------------------------

## The squares for what is in use, by the field of an item that puts it there.
const WORN := [["Hand", "hand"], ["Armor", "armor"], ["Warmth", "insulation"], ["Shield", "block"], ["Knife", "skinning"], ["Helm", "helmet"], ["Gloves", "gloves"], ["Boots", "boots"], ["Charm", "accessory"]]

var quick_row: HBoxContainer
var quick_slots: Array = []
var pack_panel: Control
var pack_grid: GridContainer
var pack_slots: Array = []
var pack_worn := {}
var pack_keys: Array = []
var pack_none: Label
var pack_weight: Label
## The thing chosen on the screen, or "".
var pack_item := ""
var pack_name: Label
var pack_about: Label
var pack_use: Button
var gear_menu: MenuButton
var gear_confirm: ConfirmationDialog
var gear_pending := []


## The row of number keys at the foot of the screen.
func _build_quick(root: Control) -> void:
	quick_row = HBoxContainer.new()
	quick_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quick_row.size_flags_vertical = Control.SIZE_SHRINK_END
	quick_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quick_row.add_theme_constant_override("separation", 6)
	root.add_child(quick_row)
	for i in Settings.quick.size():
		var slot = SlotScript.new(50.0, false)
		slot.key = str(i + 1)
		quick_row.add_child(slot)
		quick_slots.append(slot)


## What has been said, over the bars at the foot of the screen, and under it
## the box for saying something, which shows only while typing.
func _build_chat(root: Control) -> void:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stack.size_flags_vertical = Control.SIZE_SHRINK_END
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 6)
	root.add_child(stack)
	chat_back = PanelContainer.new()
	chat_back.add_theme_stylebox_override("panel", Ui.box(Color(Ui.INK, 0.5), 8, 10.0, 7.0))
	chat_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chat_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(chat_back)
	chat_log = VBoxContainer.new()
	chat_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_log.add_theme_constant_override("separation", 2)
	chat_back.add_child(chat_log)
	chat_row = HBoxContainer.new()
	chat_row.add_theme_constant_override("separation", 6)
	chat_row.visible = false
	stack.add_child(chat_row)
	chat_button = Ui.small(chat_row, "Near", _next_channel)
	chat_button.custom_minimum_size = Vector2(96.0, 38.0)
	chat_button.tooltip_text = "Who hears you. Click to change, or begin a line with /n, /c, /a, /w, or /p"
	chat_button.focus_mode = Control.FOCUS_NONE
	chat_edit = LineEdit.new()
	chat_edit.max_length = Balance.CHAT_LETTERS
	chat_edit.custom_minimum_size = Vector2(420.0, 38.0)
	chat_edit.placeholder_text = "Say something.  Page Up reads back.  /mute NAME stops you hearing somebody"
	chat_edit.text_submitted.connect(_chat_entered)
	chat_edit.gui_input.connect(_chat_key)
	chat_row.add_child(chat_edit)
	# Room for the bars underneath.
	var space := Control.new()
	space.custom_minimum_size = Vector2(0.0, 196.0)
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(space)


## Begin typing something to say.
func open_chat() -> void:
	close_menu()
	menu_open = true
	if chat_channel == 1 and player.world.my_civ() == 0:
		chat_channel = 0
	_show_channel()
	chat_row.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	chat_edit.text = ""
	chat_edit.grab_focus()
	if chat_edit.has_method("edit"):
		chat_edit.call("edit")


func _chat_entered(text: String) -> void:
	chat_send(text)
	if chat_row.visible:
		toggle_menu()


## Escape puts the box away without saying anything.
func _chat_key(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		chat_edit.accept_event()
		toggle_menu()
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		chat_edit.accept_event()
		chat_page(1 if event.physical_keycode == KEY_PAGEUP else -1)


## Read back what was said: a page towards older lines, or towards newer.
func chat_page(pages: int) -> void:
	var step: int = Balance.CHAT_SHOWN - 1
	chat_back_by = clampi(chat_back_by + pages * step, 0, maxi(chat_lines.size() - Balance.CHAT_SHOWN, 0))
	_chat_fill()


## The button goes round the channels: near, the civilization and its
## allies for somebody in one, the world, and the party.
func _next_channel() -> void:
	var order: Array = [0, 1, 6, 2, 4] if player.world.my_civ() != 0 else [0, 2, 4]
	chat_channel = order[(order.find(chat_channel) + 1) % order.size()]
	_show_channel()
	chat_edit.grab_focus()


func _show_channel() -> void:
	chat_button.text = CHAT_NAMES[chat_channel]
	chat_button.add_theme_color_override("font_color", _chat_color(chat_channel))


func _chat_color(channel: int) -> Color:
	return [Color.WHITE, Ui.GOOD, Ui.ACCENT, Ui.BAD, Color(0.62, 0.8, 1.0), Color(1.0, 0.72, 0.9), Color(0.55, 0.9, 0.85)][clampi(channel, 0, 6)]


## Say a line, or do what a line beginning with a stroke asks.
func chat_send(text: String) -> void:
	text = text.strip_edges()
	if text == "":
		return
	if text.begins_with("/"):
		var word: String = text.get_slice(" ", 0).to_lower()
		var rest: String = text.substr(word.length()).strip_edges()
		match word:
			"/n", "/near":
				chat_channel = 0
			"/c", "/civ":
				chat_channel = 1
			"/w", "/world":
				chat_channel = 2
			"/p":
				chat_channel = 4
			"/a", "/allies":
				chat_channel = 6
			"/friend":
				player.world.request("friend_ask", rest)
				return
			"/unfriend":
				player.world.request("friend_drop", rest)
				return
			"/party":
				player.world.request("party_ask", rest)
				return
			"/join":
				player.world.request("party_join")
				return
			"/leave":
				player.world.request("party_leave")
				return
			"/putout":
				player.world.request("party_out", rest)
				return
			"/mute":
				player.world.request("mute" if rest != "" else "muted", rest)
				return
			"/unmute":
				player.world.request("unmute", rest)
				return
			"/muted":
				player.world.request("muted", "")
				return
			"/tell", "/t":
				player.world.request("tell", rest)
				return
			"/hunts", "/hunt":
				player.world.request("hunts")
				return
			"/room":
				player.world.request("wild_room")
				return
			"/report":
				player.world.request("report_sign", rest)
				return
			"/admin":
				# Whoever hosts a game for friends has what a server's window has.
				if not player.world.is_host:
					player.show_message("Only whoever hosts this world can do that", 5.0)
				elif rest.to_lower() in ["stop", "quit", "exit", ""]:
					player.show_message("/admin players, coins, say WORDS, kick NAME [WHY], ban NAME [WHY], unban NAME, bans, silence NAME, unsilence NAME, silenced, filter [WORD], unfilter WORD, signs, reports, wipe NUMBER-OR-NAME, save. To stop hosting, leave from the menu", 12.0)
				else:
					player.show_message(player.world.admin.command(rest), 12.0)
				return
			"/password":
				# Worked out here and never sent: see change_password.
				var words: PackedStringArray = rest.split(" ", false)
				if words.size() != 2:
					player.show_message("Type /password OLD NEW, with no spaces inside either", 6.0)
				else:
					player.world.change_password(words[0], words[1])
				return
			_:
				player.show_message("/n near, /c civilization, /a allies, /w world, /p party, /tell NAME WORDS, /friend NAME, /unfriend NAME, /party NAME, /join, /leave, /putout NAME, /mute NAME, /unmute NAME, /muted, /room (left to build in the wilds), /hunts (taken from the boards), /report (the sign beside you), /password OLD NEW, /admin (the host only)", 9.0)
				return
		_show_channel()
		text = rest
		if text == "":
			return
	player.world.request("say", [chat_channel, text])


## Something was said that this player hears.
func chat_add(channel: int, speaker: String, text: String) -> void:
	channel = clampi(channel, 0, 6)
	chat_lines.append([channel, speaker, text])
	chat_born.append(Time.get_ticks_msec() / 1000.0)
	if chat_lines.size() > Balance.CHAT_KEPT:
		chat_lines.pop_front()
		chat_born.pop_front()
	elif chat_back_by > 0:
		# Somebody reading back keeps their place.
		chat_back_by += 1
	_chat_fill()


## Show the eight lines the box is at: the latest, or further back.
func _chat_fill() -> void:
	for old in chat_log.get_children():
		chat_log.remove_child(old)
		old.queue_free()
	var last: int = chat_lines.size() - chat_back_by
	for i in range(maxi(last - Balance.CHAT_SHOWN, 0), last):
		var said: Array = chat_lines[i]
		var line := Label.new()
		line.text = "[%s] %s" % [CHAT_NAMES[said[0]], said[2]] if said[1] == "" else "[%s] %s: %s" % [CHAT_NAMES[said[0]], said[1], said[2]]
		line.custom_minimum_size = Vector2(520.0, 0.0)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_font_size_override("font_size", 15)
		line.add_theme_color_override("font_color", _chat_color(said[0]))
		line.set_meta("born", chat_born[i])
		chat_log.add_child(line)
	if chat_back_by > 0:
		var where := Label.new()
		where.text = "%d newer below. Page Down" % chat_back_by
		where.mouse_filter = Control.MOUSE_FILTER_IGNORE
		where.add_theme_font_size_override("font_size", 13)
		where.add_theme_color_override("font_color", Ui.DIM)
		where.set_meta("born", Time.get_ticks_msec() / 1000.0)
		chat_log.add_child(where)


## A list of things a town offers, each with a price in coins and a button:
## the notice board's work, the smith's mending, the carter's rides.
func _build_board() -> void:
	var box := Ui.window(self, "Notice board", toggle_menu)
	board_panel = box.get_meta("root")
	board_title = box.get_meta("title")
	board_list = VBoxContainer.new()
	board_list.add_theme_constant_override("separation", 10)
	board_list.custom_minimum_size = Vector2(640.0, 0.0)
	box.add_child(board_list)
	board_hint = Ui.hint(box, "", 640.0)


## The server says what is on the board the player is reading, or what the
## smith or the carter asks. `state` has a title, rows, a hint, the request a
## row's button sends, and what to say when there are no rows.
func show_board(state: Dictionary) -> void:
	board_state = state
	if not board_panel.visible:
		open_panel(board_panel)
	board_title.text = state["title"]
	board_hint.text = state["hint"]
	var action: String = state["action"]
	for old in board_list.get_children():
		board_list.remove_child(old)
		old.queue_free()
	if state["rows"].is_empty():
		var none := Label.new()
		none.text = state.get("empty", "")
		none.add_theme_color_override("font_color", Ui.DIM)
		board_list.add_child(none)
	for entry in state["rows"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		board_list.add_child(row)
		var what := Label.new()
		what.text = entry[1]
		what.custom_minimum_size = Vector2(250.0, 0.0)
		what.add_theme_color_override("font_color", Ui.DIM if entry[3] == "" and entry[4] in ["Paid", "You have not been there"] else Color.WHITE)
		row.add_child(what)
		var pay := Label.new()
		# A price in coins, or in words (a star skiff's fuel, a fitting's cost).
		pay.text = "%d coins" % entry[2] if typeof(entry[2]) == TYPE_INT else str(entry[2])
		pay.custom_minimum_size = Vector2(100.0, 0.0)
		pay.add_theme_color_override("font_color", Ui.ACCENT)
		row.add_child(pay)
		var note := Label.new()
		note.text = entry[4]
		note.custom_minimum_size = Vector2(170.0, 0.0)
		note.add_theme_color_override("font_color", Ui.DIM)
		row.add_child(note)
		if entry[3] != "":
			var key: String = entry[0]
			Ui.small(row, entry[3], func(): player.world.request(action, key)).custom_minimum_size = Vector2(110.0, 36.0)


## The box for writing on a sign.
func _build_sign() -> void:
	var box := Ui.window(self, "Write on the sign", toggle_menu)
	sign_panel = box.get_meta("root")
	Ui.hint(box, "Up to %d letters. Leave it empty to wipe the sign." % Balance.SIGN_LETTERS)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	sign_box = LineEdit.new()
	sign_box.max_length = Balance.SIGN_LETTERS
	sign_box.custom_minimum_size = Vector2(360.0, 40.0)
	sign_box.text_submitted.connect(func(_text): _write_sign())
	row.add_child(sign_box)
	Ui.small(row, "Write", _write_sign).custom_minimum_size = Vector2(90.0, 40.0)


## What is written at a place to find, and what its strongbox had to say.
func _build_note() -> void:
	var box := Ui.window(self, "", toggle_menu)
	note_panel = box.get_meta("root")
	note_title = box.get_meta("title")
	note_text = Ui.hint(box, "", 480.0)
	note_text.add_theme_font_size_override("font_size", 17)
	note_text.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))


func open_note(title: String, text: String) -> void:
	open_panel(note_panel)
	note_title.text = title
	note_text.text = text


func open_sign(id: int, text: String) -> void:
	open_panel(sign_panel)
	sign_id = id
	sign_box.text = text
	sign_box.grab_focus()
	sign_box.caret_column = text.length()


func _write_sign() -> void:
	player.world.request("sign", [sign_id, sign_box.text])
	toggle_menu()


func toggle_pack() -> void:
	if pack_panel.visible:
		toggle_menu()
	else:
		pack_search.text = ""
		open_panel(pack_panel)
		_fill_pack()


func _build_pack() -> void:
	var box := Ui.window(self, "What you carry", toggle_menu)
	pack_panel = box.get_meta("root")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)

	var worn := Ui.column(columns, "In use", 187.0)
	worn_grid = GridContainer.new()
	worn_grid.columns = 3
	worn_grid.add_theme_constant_override("h_separation", 8)
	worn_grid.add_theme_constant_override("v_separation", 6)
	worn.add_child(worn_grid)
	for pair in WORN:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 1)
		worn_grid.add_child(cell)
		var slot = SlotScript.new(57.0)
		slot.caption = "none"
		slot.chosen.connect(func(_button: int):
			if slot.item != "":
				pack_pick(slot.item))
		cell.add_child(slot)
		Ui.hint(cell, pair[0]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pack_worn[pair[1]] = slot
	Ui.hint(worn, "Choose gear to equip it. Upgrade or salvage at a workbench.", 187.0)

	var carried := Ui.column(columns, "Carried")
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 12)
	carried.add_child(controls)
	pack_search = _search_box(controls, "Find an item")
	pack_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pack_sort = OptionButton.new()
	for title in ["Default", "Heaviest", "Most held", "Name", "Favorites", "Protected"]:
		pack_sort.add_item(title)
	pack_sort.tooltip_text = "Sort by gear type, total stack weight, quantity or name"
	controls.add_child(pack_sort)
	pack_weight = Ui.hint(controls, "")
	var rows := Ui.list(carried, Vector2(8.0 * 64.0 + 7.0 * 6.0 + 12.0, 286.0))
	pack_sort.item_selected.connect(func(_index: int):
		pack_sort.release_focus()
		_fill_pack()
		rows.get_parent().scroll_vertical = 0)
	pack_search.text_changed.connect(func(_text: String):
		_fill_pack()
		rows.get_parent().scroll_vertical = 0)
	pack_grid = GridContainer.new()
	pack_grid.columns = 8
	pack_grid.add_theme_constant_override("h_separation", 6)
	pack_grid.add_theme_constant_override("v_separation", 6)
	rows.add_child(pack_grid)
	pack_none = Ui.hint(rows, "  You carry nothing yet.")

	var about := Ui.column(columns, "Chosen", 250.0)
	pack_name = Label.new()
	pack_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pack_name.custom_minimum_size.x = 250
	pack_name.add_theme_font_size_override("font_size", 20)
	pack_name.add_theme_color_override("font_color", Color.WHITE)
	about.add_child(pack_name)
	var actions := HBoxContainer.new()
	about.add_child(actions)
	favorite_button = Ui.small(actions,"Favorite",_flag.bind(Settings.favorites))
	protect_button = Ui.small(actions,"Protect",_flag.bind(Settings.protected_items))
	protect_button.tooltip_text = "Blocks salvage, selling, offers, courier parcels and manual transfers. Does not block use, crafting or death."
	fitting = SubViewportContainer.new()
	fitting.custom_minimum_size = Vector2(187,290)
	fitting.stretch = true
	fitting.hide()
	worn.add_child(fitting)
	worn.move_child(fitting,worn_grid.get_index())
	try_button = Ui.small(worn,"Try on in 3D",toggle_fitting)
	var details := ScrollContainer.new()
	details.custom_minimum_size = Vector2(250, 135)
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	about.add_child(details)
	pack_about = Ui.hint(details, "", 230.0)
	pack_about.add_theme_constant_override("line_spacing", 5)
	pack_use = Ui.primary(Button.new())
	pack_use.focus_mode = Control.FOCUS_NONE
	pack_use.custom_minimum_size = Vector2(0.0, 40.0)
	pack_use.pressed.connect(func():
		player.use_item(pack_item)
		_fill_pack())
	about.add_child(pack_use)
	gear_menu = MenuButton.new()
	gear_menu.text = "Equipment & forge ▾"
	gear_menu.flat = false
	gear_menu.custom_minimum_size.y = 38
	gear_menu.get_popup().id_pressed.connect(_select_gear)
	about.add_child(gear_menu)
	gear_confirm = ConfirmationDialog.new()
	gear_confirm.title = "Confirm workbench action"
	gear_confirm.confirmed.connect(func(): player.world.request("gear", gear_pending))
	add_child(gear_confirm)

	box.add_child(Ui.rule())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	box.add_child(foot)
	var keys_title := Ui.heading(foot, "Number keys")
	keys_title.custom_minimum_size = Vector2(168.0, 0.0)
	for i in Settings.quick.size():
		var slot = SlotScript.new(64.0)
		slot.key = str(i + 1)
		slot.chosen.connect(_on_pack_key.bind(i))
		foot.add_child(slot)
		pack_keys.append(slot)
	Ui.hint(box, "Click a thing to choose it; right-click it to hold, eat, or use it. With a thing chosen, press 1 to 8 or click a key to put it there.\nRight-click a key to clear it. Tools you make or pick up go on the first free key by themselves.")


## Choose a thing on the screen, to read about it or put it on a key.
func pack_pick(item: String) -> void:
	pack_search.release_focus()
	pack_about.get_parent().scroll_vertical = 0
	pack_item = item
	_fill_pack()


## Put the chosen thing on a number key.
func pack_key(index: int) -> void:
	if pack_item == "":
		player.show_message("Choose something first, then press the key to put it on")
		return
	if Items.use_word(pack_item) == "":
		player.show_message("%s is only carried: it cannot go on a key" % pack_item)
		return
	# A thing is on one key at a time.
	for i in Settings.quick.size():
		if Settings.quick[i] == pack_item:
			Settings.quick[i] = ""
	Settings.quick[index] = pack_item
	Settings.save_file()
	_fill_pack()


func _on_pack_key(button: int, index: int) -> void:
	if button == MOUSE_BUTTON_RIGHT:
		Settings.quick[index] = ""
		Settings.save_file()
		_fill_pack()
	elif pack_item != "" and pack_item != Settings.quick[index]:
		pack_key(index)
	elif Settings.quick[index] != "" and player.count(Settings.quick[index]) > 0:
		pack_pick(Settings.quick[index])


## What each square for things in use is showing now.
func in_use() -> Dictionary:
	var inv: Dictionary = player.inventory
	return {
		"hand": player.hand_item, "armor": player.outfit.get("armor", ""),
		"insulation": Gear.warmth(inv, player.outfit.get("armor", "")),
		"helmet": player.outfit.get("helmet", ""), "gloves": player.outfit.get("gloves", ""),
		"boots": player.outfit.get("boots", ""), "accessory": player.outfit.get("accessory", ""),
		"block": Items.best_with(inv, "block"), "skinning": Items.best_with(inv, "skinning", false),
	}


func _fill_pack() -> void:
	var items: Array = Items.sorted(player.inventory)
	var query := pack_search.text.strip_edges()
	if query != "":
		for term in query.split(" ", false):
			items = items.filter(func(item): return item.findn(term) >= 0)
		if not items.has(pack_item):
			pack_item = ""
	if pack_sort.selected >= 4:
		var group: Array = Settings.favorites if pack_sort.selected == 4 else Settings.protected_items
		items = items.filter(func(item): return item in group)
		if pack_item not in items:
			pack_item = ""
	if pack_sort.selected == 3:
		items.sort()
	elif pack_sort.selected in [1, 2]:
		var score := {}
		for item in items:
			score[item] = player.count(item) * (Items.weight_of(item) if pack_sort.selected == 1 else 1.0)
		items.sort_custom(func(a, b): return a < b if score[a] == score[b] else score[a] > score[b])
	pack_none.text = "  No items match this filter." if query != "" or pack_sort.selected >= 4 else "  You carry nothing yet."
	if pack_item != "" and player.count(pack_item) == 0:
		pack_item = ""
	while pack_slots.size() < items.size():
		var slot = SlotScript.new(64.0)
		slot.chosen.connect(func(button: int):
			pack_pick(slot.item)
			if button == MOUSE_BUTTON_RIGHT:
				player.use_item(slot.item))
		pack_grid.add_child(slot)
		pack_slots.append(slot)
	for i in pack_slots.size():
		pack_slots[i].visible = i < items.size()
		if i < items.size():
			var slot = pack_slots[i]
			slot.key = ("★" if items[i] in Settings.favorites else "") + ("P" if items[i] in Settings.protected_items else "")
			slot.put(items[i], player.count(items[i]), player.condition(items[i]), items[i] == pack_item)
			slot.tooltip_text = items[i] + " • " + Gear.Catalog.RARITIES[Gear.rarity(items[i])] + "\n" + comparison(items[i])
			slot.queue_redraw()
	pack_none.visible = items.is_empty()
	var using: Dictionary = in_use()
	for field in pack_worn:
		var item: String = using[field]
		pack_worn[field].put(item, player.count(item), player.condition(item), item != "" and item == pack_item)
	for i in pack_keys.size():
		var item: String = Settings.quick[i]
		pack_keys[i].put(item, player.count(item), player.condition(item), item != "" and item == pack_item)
	pack_name.text = pack_item if pack_item != "" else "Nothing chosen"
	favorite_button.disabled = pack_item == ""
	protect_button.disabled = pack_item == ""
	favorite_button.text = "Unfavorite" if pack_item in Settings.favorites else "Favorite"
	protect_button.text = "Unlock" if pack_item in Settings.protected_items else "Protect"
	if fitting.visible:
		_show_gear()
	pack_about.text = comparison(pack_item) + describe(pack_item) if pack_item != "" else "Click a thing to see what it is and what it does."
	var word: String = Items.use_word(pack_item)
	pack_use.visible = word != ""
	pack_use.text = "Put away" if word == "Hold" and player.held == pack_item else word


	pack_name.add_theme_color_override("font_color", Gear.tint(pack_item))
	var options := Gear.actions(pack_item)
	gear_menu.visible = not options.is_empty()
	var popup := gear_menu.get_popup()
	if not popup.visible:
		popup.clear()
		for op in options:
			var label: String = options[op]
			if op == "equip":
				label = "Remove" if player.outfit.get(Gear.slot(pack_item)) == pack_item else "Equip"
			if op == "dye":
				label += " · " + Gear.Catalog.COLORS[(int(player.outfit.get("dye", 0)) + 1) % 4]
			popup.add_item(label)
			popup.set_item_metadata(popup.item_count - 1, [pack_item, op])


func _select_gear(id: int) -> void:
	var popup := gear_menu.get_popup()
	var choice: Array = popup.get_item_metadata(popup.get_item_index(id))
	var socket: int = Items.ITEMS[choice[0]].get("socket", 0)
	if choice[1] == "salvage" or (socket and choice[1] in ["flame", "tide"]):
		gear_pending = choice
		gear_confirm.dialog_text = ("Dismantle the most worn %s for %s?" % [choice[0], Items.cost_text(Gear.salvage(choice[0]))]
			if choice[1] == "salvage" else "Destroy the %s in your most worn %s and replace it?" % [Gear.Catalog.GEMS[socket - 1], choice[0]])
		gear_confirm.popup_centered()
	else:
		player.world.request("gear", choice)


## A few lines about one thing carried.
func describe(item: String) -> String:
	var info: Dictionary = Items.ITEMS.get(item, {})
	var lines := PackedStringArray()
	var amount: int = player.count(item)
	if info.has("slot") or info.has("art") or Gear.rarity(item) > 0:
		lines.append(Gear.Catalog.RARITIES[Gear.rarity(item)])
	if info.has("set"):
		lines.append("Full set • " + ("10% less damage taken" if info.set == "Dawnwatch" else "10% more damage to wild creatures"))
	if info.get("slot") in ["helmet", "gloves", "boots"]:
		lines.append("Reduces damage by %d%%." % (info.tier + 1 + info.get("grade", 0)))
	if item in Gear.Catalog.GEMS:
		lines.append("At a workbench, choose a weapon with a socket to enchant it.")
	if item == "Star Filament":
		lines.append("Reforge a weapon or set piece with two Iron Bars at a workbench.")
	if info.get("slot") == "accessory":
		lines.append(info.detail)
	if info.has("art"):
		lines.append(["Empty socket", "Sun Ruby • +10% damage", "Tide Opal • +15 posture, +2 stamina"][info.get("socket", 0)])
		lines.append("%d base damage" % info.damage)
	lines.append("You carry %d, weighing %s." % [amount, String.num(Items.weight_of(item) * amount, 1)])
	if player.condition(item) < 1.0:
		lines.append("%d%% of its life is left." % ceili(player.condition(item) * 100.0))
	if info.has("art"):
		lines.append("%s • %s. %s" % [Settings.key_name("shoot"), info.art, info.detail])
	elif info.has("damage"):
		lines.append("A blow does %d, from %s m." % [info["damage"], String.num(info.get("reach", 3.5), 1)])
	if info.has("damage") or item == "Bow":
		var hits: int = player.mastery.get(Items.discipline(item), 0)
		var level: int = player.Techniques.rank(hits)
		lines.append("Mastery %d/10 • +%d%% damage%s" % [level, 3 * level, " • %d hits to next rank" % (5 * (level + 1) * (level + 1) - hits) if level < 10 else ""])
	if info.has("food"):
		lines.append("Eating one: +%d hunger%s." % [info["food"], ", +%d thirst" % info["water"] if info.has("water") else ""])
	if info.has("meal"):
		lines.append("For %d minutes after, %s." % [roundi(info["meal_seconds"] / 60.0), Items.meal_words(info["meal"])])
	if info.has("cooks_to"):
		lines.append("Needs cooking at a campfire.")
	if info.has("relic"):
		lines.append("While you carry it: %s" % info["relic"])
	if item in Items.FOUND_ONLY:
		lines.append("It cannot be made, only found.")
	if info.has("heals"):
		lines.append("Using one: +%d health." % info["heals"])
	if info.has("drink"):
		lines.append("Drinking: +%d thirst." % info["drink"])
	if info.has("armor"):
		lines.append("Wearing it, blows do %d%% of their harm." % roundi(info["armor"] * 100.0))
	if info.has("insulation"):
		lines.append("Wearing it, the cold bites %d%% as hard." % roundi(info["insulation"] * 100.0))
	if info.has("block"):
		lines.append("Raised, a blow it catches does %d%% of what a bare guard lets through." % roundi(info["block"] * 100.0))
	if info.has("skinning"):
		lines.append("+%d hides from each body skinned." % info["skinning"])
	for recipe in Items.RECIPES:
		if recipe["item"] == item and not info.has("art") and not info.has("set"):
			lines.append(recipe["info"])
			break
	if Balance.ARTS.has(item) and Items.recipe_of(item).is_empty():
		lines.append(Items.art_words(item))
	var uses := Items.uses(item)
	if uses != "":
		lines.append(uses)
	var on_key: int = Settings.quick.find(item)
	if on_key >= 0:
		lines.append("On key %d." % (on_key + 1))
	return "\n".join(lines)


func _column(parent: Control, heading: String) -> VBoxContainer:
	return Ui.column(parent, heading)


func show_queue(status: String) -> void:
	queue_button.disabled = status.is_empty()
	queue_button.text = "Queue empty" if status.is_empty() else "Cancel queue"
	queue_button.tooltip_text = status
	if queue_line != null:
		queue_line.text = "Crafting • " + status
		queue_line.visible = not status.is_empty()
		menu_hint.visible = status.is_empty()
	queue_button.visible = not status.is_empty()


func _on_craft(index: int) -> void:
	if quantity.selected > 0 and not Items.RECIPES[index].once:
		player.world.request("enqueue",[index,quantity.selected,use_chests.button_pressed])
		return
	var recipe: Dictionary = Items.RECIPES[index]
	if use_chests.button_pressed and player.world.craft_problem(recipe,player.inventory,player.skills,player.global_position) == "Not enough materials":
		player.world.request("supply_craft",index)
	else:
		player.craft(index)
	refresh_menu()


func _on_build(kind: String) -> void:
	close_menu()
	if player.capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.start_building(kind)


func _label(parent: Control, h_flag: int, v_flag: int, font_size: int) -> Label:
	var label := Label.new()
	label.size_flags_horizontal = h_flag
	label.size_flags_vertical = v_flag
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("outline_size", 6)
	parent.add_child(label)
	return label


## A quiet backing for a corner of the display. Returns the box to fill.
static func _glass() -> StyleBoxFlat:
	var frame := Ui.box(Color(Ui.INK, 0.81), 6, 16.0, 11.0, Color(Ui.EDGE, 0.76), 1)
	frame.corner_radius_top_right = 18
	frame.corner_radius_bottom_left = 18
	frame.shadow_color = Color(Ui.INK, 0.25)
	frame.shadow_size = 5
	return frame


func _card(parent: Control, h_flag: int, v_flag: int) -> VBoxContainer:
	var back := PanelContainer.new()
	back.add_theme_stylebox_override("panel", _glass())
	back.size_flags_horizontal = h_flag
	back.size_flags_vertical = v_flag
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(back)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	back.add_child(box)
	return box


## Words on a dark rounded backing in the middle of the screen, which shows
## only while there is something to say. `gap` is the space kept clear over
## it (or under it, for one at the foot of the screen). Returns the label;
## its "pill" meta is the backing to show and hide.
func _pill(parent: Control, v_flag: int, gap: float, below: bool, font_size: int) -> Label:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.size_flags_vertical = v_flag
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(stack)
	var space := Control.new()
	space.custom_minimum_size = Vector2(0.0, gap)
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := PanelContainer.new()
	back.add_theme_stylebox_override("panel", Ui.box(Color(Ui.INK, 0.84), 15, 18.0, 8.0, Color(Ui.ACCENT, 0.5), 1))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.visible = false
	if below:
		stack.add_child(space)
		stack.add_child(back)
	else:
		stack.add_child(back)
		stack.add_child(space)
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("line_spacing", 4)
	label.set_meta("pill", back)
	back.add_child(label)
	return label


# The same five silhouettes remain distinguishable without colour.
static func _symbol(icon: Control, title: String, color: Color) -> void:
	var points: Array
	match title:
		"Health":
			points = [Vector2(8,15),Vector2(1,8),Vector2(1,4),Vector2(4,2),Vector2(8,5),Vector2(12,2),Vector2(15,4),Vector2(15,8)]
		"Hunger":
			icon.draw_line(Vector2(3,14),Vector2(9,8),color,3,true)
			icon.draw_circle(Vector2(3,13),2,color)
			icon.draw_circle(Vector2(10,6),5,color)
			return
		"Thirst":
			points = [Vector2(8,0),Vector2(14,9),Vector2(13,13),Vector2(8,16),Vector2(3,13),Vector2(2,9)]
		"Stamina":
			points = [Vector2(10,0),Vector2(2,10),Vector2(7,10),Vector2(6,16),Vector2(14,6),Vector2(9,6)]
		_:
			points = [Vector2(6,0),Vector2(11,7),Vector2(13,4),Vector2(15,11),Vector2(11,15),Vector2(5,15),Vector2(1,10),Vector2(5,5),Vector2(6,9)]
	icon.draw_colored_polygon(PackedVector2Array(points),color)


func _bar(parent: Control, title: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(16,16)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(_symbol.bind(icon, title, color))
	row.add_child(icon)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Ui.TEXT.darkened(0.1))
	label.custom_minimum_size = Vector2(63.0, 0.0)
	row.add_child(label)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(162.0, 8.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("fill", Ui.box(color, 4, 0.0, 0.0))
	bar.add_theme_stylebox_override("background", Ui.box(Color(0.0, 0.0, 0.0, 0.55), 4, 0.0, 0.0))
	row.add_child(bar)
	bars[title] = bar


func _flag(group: Array) -> void:
	if pack_item == "":
		return
	if pack_item in group:
		group.erase(pack_item)
	else:
		group.append(pack_item)
	Settings.save_file()
	_fill_pack()


func comparison(item: String) -> String:
	var field := Gear.slot(item)
	if field != "":
		var look: Dictionary = player.outfit.duplicate()
		var old: String = look.get(field,"Empty")
		look[field] = item
		var delta := 100.0 * (Gear.reduction(player.outfit) - Gear.reduction(look))
		var group := Gear.matching(look)
		return "%s • %s → %s\nDefense %+.1f pts%s\n" % [field.capitalize(),old,item,delta," • " + group if group != "" else ""]
	var info: Dictionary = Items.ITEMS.get(item,{})
	if info.has("damage"):
		var current := Items.striking(player.inventory,player.held)
		if current == item:
			return "Current weapon\n"
		return "Against %s • %+.1f damage\n" % [current if current != "" else "fists",info.damage-player.attack_damage()]
	return ""


# Render a separate rig only when requested. Never change equipped inventory.
func toggle_fitting() -> void:
	fitting.visible = not fitting.visible
	worn_grid.visible = not fitting.visible
	try_button.text = "Show slots" if fitting.visible else "Try on in 3D"
	if fitting.visible:
		_show_gear()


func _show_gear() -> void:
	if mannequin == null:
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.msaa_3d = Viewport.MSAA_2X
		fitting.add_child(viewport)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.environment = Environment.new()
		camera.environment.background_mode = Environment.BG_COLOR
		camera.environment.background_color = Color("0c1c31")
		camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		camera.environment.ambient_light_color = Color("cddffe")
		camera.environment.ambient_light_energy = 0.56
		camera.size = 2.44
		camera.position = Vector3(0,0.99,4)
		viewport.add_child(camera)
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-32,25,0)
		light.light_energy = 1.35
		viewport.add_child(light)
		mannequin = preload("res://src/remote_player.gd").new()
		viewport.add_child(mannequin)
		mannequin.setup(multiplayer.get_unique_id(),"",true)
		mannequin.rotation.y = PI - 0.36
		mannequin.set_process(false)
	var look: Dictionary = player.outfit.duplicate()
	var field := Gear.slot(pack_item)
	if field != "":
		look[field] = pack_item
		if field == "armor":
			look.erase("skin")
	mannequin.dress_gear(look)
	var held: String = pack_item if Items.use_word(pack_item) == "Hold" else player.hand_item
	if held != mannequin.shown:
		mannequin.hold(held)
	mannequin.get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE
