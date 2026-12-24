extends RefCounted

const Paths := preload("res://src/ascension.gd")
const Ui := preload("res://src/ui.gd")
const Settings := preload("res://src/settings.gd")
var hud
var panel: Control
var columns: HBoxContainer
var data := {}
var received := 0
var cast: Button
var retrain: Array[Button] = []


func setup(owner) -> void:
	hud = owner
	var box := Ui.window(hud, "Age of Ascension   /   Specializations", hud.toggle_menu, "Done")
	panel = box.get_meta("root")
	columns = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	box.add_child(columns)


func open() -> void:
	hud.open_panel(panel)
	_send("read", 0)


func _send(op: String, value: Variant) -> void:
	hud.player.world.request("ascend", [op, value])


func receive(state: Dictionary) -> void:
	data = state
	received = Time.get_ticks_msec()
	hud.player.mastery = data.mastery
	if data.has("hold"):
		hud.player.hold(data.hold)
	if panel.visible:
		_build()


func tick() -> void:
	if panel == null or not panel.visible or cast == null:
		return
	var elapsed := (Time.get_ticks_msec() - received) * 0.001
	var active := ceili(data.duration - elapsed)
	var wait := ceili(data.remaining - elapsed)
	cast.disabled = wait > 0
	cast.text = "Activate   [%s]" % Settings.key_name("signature")
	if wait > 0:
		cast.text = "Active   %d s" % active if active > 0 else "Ready in   %d s" % wait
	for button in retrain:
		button.disabled = active > 0


func _choice(parent: Control, op: String, values: Array, current: int) -> void:
	var menu := OptionButton.new()
	for value in values:
		menu.add_item(value if value != "" else "Equipped armor")
	menu.select(maxi(0, current))
	menu.item_selected.connect(func(index: int): _send(op, values[index] if op == "skin" else index))
	parent.add_child(menu)


func _build() -> void:
	cast = null
	retrain.clear()
	for child in columns.get_children():
		columns.remove_child(child)
		child.queue_free()
	var path: int = data.get("path", -1)
	var left := Ui.column(columns, "Paths", 268)
	var earned := 0
	for i in Paths.NAMES.size():
		var level := Paths.rank(data, i)
		var label := "%s    %d / 6" % [Paths.NAMES[i], level]
		var b := Ui.small(left, label, _send.bind("path", i))
		if i == path:
			Ui.primary(b)
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.focus_mode = Control.FOCUS_NONE
		else:
			retrain.append(b)
		b.tooltip_text = "Train " + " and ".join(Paths.SKILLS[i])
		if level == 6:
			earned += 1
	Ui.heading(left, "Weapon mastery")
	var ledger := Ui.list(left, Vector2(268, 128))
	if data.mastery.is_empty():
		Ui.hint(ledger, "Hit wild creatures to train.", 240)
	var styles: Array = data.mastery.keys()
	styles.sort()
	for style in styles:
		var hits: int = data.mastery[style]
		var rank := Paths.Techniques.rank(hits)
		var line := Ui.hint(ledger, "%s   %d   +%d%%" % [style, rank, rank * 3])
		line.tooltip_text = "%d hits" % hits if rank == 10 else "%d / %d hits" % [hits, 5 * (rank + 1) * (rank + 1)]
	Ui.hint(left, "Titles earned    %d / 6" % earned)
	Ui.hint(left, "See achievements in your journal.", 268)
	var middle := Ui.column(columns, Paths.NAMES[path] if path >= 0 else "Choose your path", 366)
	if path < 0:
		Ui.hint(middle, "Select a path to unlock its ability. Every path grows as you play. Changing paths keeps all progress.", 366)
	else:
		_tree(middle, path)
	var right := Ui.column(columns, "Appearance", 266)
	Ui.hint(right, "Hair style and color")
	_choice(right, "hair", Paths.HAIR, data.get("hair", 0))
	_choice(right, "pigment", Paths.COLORS, data.get("pigment", 0))
	Ui.hint(right, "Armor appearance only")
	var skins := Paths.skins(hud.player.inventory)
	_choice(right, "skin", skins, skins.find(data.get("skin", "")))
	var honor: int = data.get("title", -1)
	if honor >= 0:
		Ui.small(right, "Hide " + Paths.TITLES[honor], _send.bind("title", -1))
	Ui.heading(right, "Equipment sets")
	Ui.hint(right, "Save your hand, gear and dye. Carry all pieces to equip a set.", 266)
	for i in 3:
		var row := HBoxContainer.new()
		right.add_child(row)
		var kit: Dictionary = data.get("kits", {}).get(i, {})
		Ui.small(row, "Save %d" % (i + 1), _send.bind("save", i))
		var wear := Ui.small(row, "Equip %d" % (i + 1), _send.bind("wear", i))
		wear.disabled = kit.is_empty()
		if not kit.is_empty():
			var pieces: Array = kit.gear.values() + [kit.hand]
			while pieces.has(""):
				pieces.erase("")
			wear.tooltip_text = ", ".join(pieces) if pieces else "Empty slots"
	tick()


func _tree(box: Control, path: int) -> void:
	var rank := Paths.rank(data, path)
	var xp := Paths.points(data, path)
	var progress := "%d / %d" % [xp, Paths.STEPS[rank]] if rank < 6 else "Mastered"
	Ui.hint(box, "%s    ·    %s" % [" + ".join(Paths.SKILLS[path]), progress])
	if Paths.STYLES[path]:
		Ui.hint(box, "+10 per hit   ·   " + ", ".join(Paths.STYLES[path]), 366)
	Ui.heading(box, Paths.ARTS[path])
	Ui.hint(box, Paths.BENEFITS[path], 366)
	cast = Ui.small(box, "", _send.bind("cast", 0))
	cast.tooltip_text = "Lasts 12 seconds with a shared 60 second cooldown before upgrades."
	for tier in 2:
		Ui.heading(box, "Rank 2   /   Passive" if tier == 0 else "Rank 4   /   Ability")
		var options: Array = Paths.PASSIVES[path] if tier == 0 else ["Quick return  ·  45 s cooldown", "Endurance  ·  18 s duration"]
		for i in 2:
			var button := Ui.small(box, options[i], _send.bind("branch", tier * 2 + i))
			if data.get("branches", {}).get(path * 2 + tier, -1) == i:
				Ui.primary(button)
			elif rank >= 2 + tier * 2:
				retrain.append(button)
			else:
				button.disabled = true
	var title := Ui.small(box, "Rank 6   /   " + Paths.TITLES[path], _send.bind("title", path))
	title.disabled = rank < 6 or data.get("title", -1) == path
	retrain.append(Ui.small(box, "Leave path", _send.bind("path", -1)))
