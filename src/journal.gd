extends RefCounted
## A local field book. Routes, inventory and party progress come from the game.
const Ui := preload("res://src/ui.gd")
const Settings := preload("res://src/settings.gd")
const Items := preload("res://src/items.gd")
const Beast := preload("res://src/creature.gd")
const Legend := preload("res://src/legend.gd")
const Chart := preload("res://src/chart.gd")
const Skills := preload("res://src/skills.gd")
const Paths := preload("res://src/ascension.gd")
const PAGES := ["Quests","Waypoints","Bestiary","Resources","Achievements","Display"]
const BADGES := {
	"Trailblazer":"Chart 30 map cells",
	"Homeward":"Set a bed as your spawn",
	"Cartographer":"Finish a regional expedition",
	"Outfitted":"Wear three pieces of equipment",
	"Specialist":"Reach level 10 in a skill",
	"Pathfinder":"Save three personal markers",
	"Weapon Adept":"Reach mastery 5 with a weapon",
	"Ascendant":"Reach rank 6 in one path",
	"Sixfold":"Reach rank 6 in every path"
}
var hud
var player
var world
var panel: Control
var rows: VBoxContainer
var search: LineEdit
var tabs: HBoxContainer
var page := 0
var radar: Control
var timer := 0.0
var check := 0.0
var entries := []


func setup(owner_hud, parent: Control) -> void:
	hud = owner_hud
	player = hud.player
	world = player.world
	radar = Control.new()
	radar.custom_minimum_size = Vector2(144,144)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar.draw.connect(_draw_radar)
	parent.add_child(radar)
	style()


func style() -> void:
	var strong: bool = Settings.display["High contrast"]
	for label in [hud.prompt_label,hud.message_label,hud.guide_name,hud.guide_range]:
		label.add_theme_font_size_override("font_size",23 if Settings.display["Large prompts"] else 17)
		label.add_theme_constant_override("outline_size",7 if strong else 0)
		label.add_theme_color_override("font_outline_color",Color.BLACK)
		if strong:
			label.add_theme_color_override("font_color",Color.WHITE)
		else:
			label.remove_theme_color_override("font_color")


func update(delta: float) -> void:
	timer -= delta
	if timer > 0:
		return
	timer = 0.15
	radar.visible = Settings.display.Minimap and not hud.menu_open and world.vault_at(player.global_position) == null
	if radar.visible:
		radar.queue_redraw()
	check -= 0.15
	if check <= 0:
		check = 4.0
		earn()


func earn() -> void:
	if Settings.badges.size() == BADGES.size():
		return
	var gear := 0
	for slot in Paths.Gear.Catalog.SLOTS:
		if player.outfit.has(slot):
			gear += 1
	var progress := {"skills": player.skills, "mastery": player.mastery}
	var mastered := 0
	for path in Paths.NAMES.size():
		if Paths.rank(progress, path) == Paths.STEPS.size():
			mastered += 1
	var tests := [Chart.count(world.chart) >= 30,world.wake_bed,5 in world.atlas.progress.values(),gear >= 3,
		player.skills.keys().any(func(skill): return Skills.level_of(player.skills,skill) >= 10),world.marks.size() >= 3,
		player.mastery.values().any(func(hits): return Paths.Techniques.rank(hits) >= 5),
		mastered > 0, mastered == Paths.NAMES.size()]
	var fresh := PackedStringArray()
	for i in tests.size():
		var name: String = BADGES.keys()[i]
		if tests[i] and name not in Settings.badges:
			Settings.badges.append(name)
			fresh.append(name)
	if not fresh.is_empty():
		Settings.save_file()
		if not Settings.frozen:
			player.show_message("Achievement • " + ", ".join(fresh),4.0)


func _pin(at: Vector2, color: Color, target := false) -> void:
	var here: Vector3 = player.global_position
	var delta := (at-Vector2(here.x,here.z))*0.45
	if target or delta.length() < 61:
		var pos := Vector2(72,72) + delta.limit_length(61)
		if target:
			radar.draw_arc(pos,6,0,TAU,12,color,2,true)
		else:
			radar.draw_rect(Rect2(pos-Vector2(2,2),Vector2(5,5)),color)


func _draw_radar() -> void:
	var mid := Vector2(72,72)
	radar.draw_circle(mid,68,Color("102232"))
	for radius in [33,67]:
		radar.draw_arc(mid,radius,0,TAU,64,Color("42697a"),1.5,true)
	radar.draw_string(ThemeDB.fallback_font,Vector2(67,19),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
	for town in world.towns:
		_pin(Vector2(town.position.x,town.position.z),Color.GOLD)
	for mark in world.marks:
		_pin(Vector2(mark[1],mark[2]),Color.PINK)
	for id in world.friends:
		if int(world.friend_kinds.get(id,0)) & 4:
			_pin(world.friends[id],Color.CYAN)
	var goal: Dictionary = world.commons.marker
	if not goal.is_empty():
		_pin(Vector2(goal.point.x,goal.point.z),Color.CYAN,true)
	var view = hud.civ.map_view
	if view.destination_name != "":
		_pin(view.destination,Ui.GOOD,true)
	var facing := Vector2.UP.rotated(-player.rotation.y)
	var side := facing.orthogonal()*5
	radar.draw_colored_polygon(PackedVector2Array([mid+facing*10,mid-facing*6+side,mid-facing*6-side]),Color.WHITE)


func close() -> void:
	if panel != null:
		panel.hide()


func open() -> void:
	if panel == null:
		var box := Ui.window(hud,"Field journal",hud.toggle_menu)
		panel = box.get_meta("root")
		tabs = HBoxContainer.new()
		box.add_child(tabs)
		var group := ButtonGroup.new()
		for i in PAGES.size():
			var chip := Ui.chip(tabs,PAGES[i],group)
			chip.button_pressed = i == page
			chip.pressed.connect(show_page.bind(i))
		search = hud._search_box(box,"Search names, materials or uses")
		search.text_changed.connect(func(_word): render(0))
		rows = Ui.list(box,Vector2(755,374))
	show_page(page)
	hud.open_panel(panel)


func add(title: String, note: String, point: Variant = null) -> void:
	entries.append([title,note,point])


func show_page(index: int) -> void:
	page = index
	tabs.get_child(index).button_pressed = true
	search.clear()
	search.visible = page != 5
	entries.clear()
	match page:
		0:
			if hud.hunt_label.visible:
				add("Notice board",hud.hunt_label.text)
			var goal: Dictionary = world.commons.marker
			if not goal.is_empty():
				add(goal.name,"Party • " + goal.progress,goal.point)
			var event = world.events
			if event.active():
				add(event.NAMES[event.kind],event.HINTS[event.kind],event.point)
			for path in world.atlas.routes:
				var step: int = world.atlas.progress.get(path.tier,0)
				add(world.atlas.map_name(path),"%d / 5 regional objectives" % step,path.points[world.atlas.target(path)])
			add("Town work","Visit a notice board for hunts. Open Commons → Trade for courier work.")
		1:
			add("Personal markers","Name a marker on the map and click to place it. Right-click removes it. Track a saved marker here.")
			for mark in world.marks:
				add(mark[0],"Personal marker",Vector3(mark[1],0,mark[2]))
			if world.wake_bed:
				add("Home","Your bed",world.wake)
			for town in world.towns:
				add(town.town_name,"Market town",town.position)
		2:
			for i in Beast.NAME.size():
				var kind := "Great beast" if i in Beast.GREAT else ("Prey" if i in Beast.PREY else "Wildlife")
				add(Beast.NAME[i],"%s • %d base health • %d bite • Drops %s" % [kind,Beast.MAX_HEALTH[i],Beast.BITE[i],Items.cost_text(Beast.DROPS[i])])
			for i in Legend.NAMES.size():
				var note := "Mythical • %d health" % Legend.LIFE[i]
				if i < Legend.ARTS.size():
					note += " • " + Legend.ARTS[i] + " • " + Items.Catalog.SPOILS[i]
				add(Legend.NAMES[i],note)
		3:
			var names := Items.BASE_ITEMS.keys()
			names.sort()
			for item in names:
				var note := "%d carried • %.2f weight each" % [player.count(item),Items.weight_of(item)]
				for tier in range(1,6):
					if item in [Items.WOOD[tier],Items.ORE[tier],Items.FISH[tier]]:
						note += " • Region tier %d" % tier
				for i in Beast.DROPS.size():
					if Beast.DROPS[i].has(item):
						note += " • " + Beast.NAME[i]
						break
				add(item,note+"  "+Items.uses(item))
		4:
			earn()
			for name in BADGES:
				add(name,("Earned  •  " if name in Settings.badges else "Locked  •  ") + BADGES[name])
	render(0)


func render(start: int) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	rows.get_parent().scroll_vertical = 0
	if page == 5:
		Ui.heading(rows,"HUD and accessibility")
		for setting in Settings.DISPLAY:
			var tick := CheckBox.new()
			tick.text = setting
			tick.button_pressed = Settings.display[setting]
			tick.toggled.connect(func(on):
				Settings.display[setting] = on
				Settings.save_file()
				style())
			rows.add_child(tick)
		Ui.hint(rows,"Gamepad • Left stick moves or points in menus. Right stick looks or scrolls. A jumps or clicks, B dodges or closes, X interacts, Y opens the pack. Bumpers block and attack. D-pad opens map, journal, crafting and party. Start pauses.",700)
		return
	var query := search.text.strip_edges()
	var matches := entries.filter(func(e): return query == "" or (e[0]+" "+e[1]).findn(query) >= 0)
	if matches.is_empty():
		Ui.hint(rows,"No matching entries.")
	if matches.size() > 12:
		var nav := Ui.row(rows,"%d–%d of %d" % [start+1,mini(matches.size(),start+12),matches.size()])
		Ui.small(nav,"Previous",render.bind(start-12)).disabled = start == 0
		Ui.small(nav,"Next",render.bind(start+12)).disabled = start+12 >= matches.size()
	for e in matches.slice(start,start+12):
		var line := Ui.row(rows,e[0])
		if e[2] != null:
			Ui.small(line,"Track",track.bind(e[0],e[2]))
		Ui.hint(rows,e[1],695)
		rows.add_child(Ui.rule())


func track(title: String, point: Vector3) -> void:
	var view = hud.civ.map_view
	view.destination = Vector2(point.x,point.z)
	view.destination_name = title
	view.tracking_day = -1
	hud.toggle_menu()
