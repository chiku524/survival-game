extends PanelContainer
## The first steps guide: one thing to do at a time, ticked off as the
## player does it. Steps already done are passed over, so a returning
## player sees only what they have not tried.

const Settings := preload("res://src/settings.gd")
const Items := preload("res://src/items.gd")
const Ui := preload("res://src/ui.gd")

## What to show, and how to tell it is done.
const STEPS := [
	["Gather wood: walk up to a tree and click it, a few times.", "wood"],
	["Pick a bush for berries and fiber.", "fiber"],
	["Click a rock for stone.", "stone"],
	["Press [Tab] and craft a Stone Axe. It doubles the wood you get.", "axe"],
	["Craft a Spear too. The wilds are not safe.", "spear"],
	["Leave town and build a campfire: [Tab], Build, then click the ground.", "fire"],
	["Eat something: press [F]. Berries will do; cooked meat is better.", "eat"],
	["Sell a few goods at the exchange stall in town for coins: [E] at the stall.", "coins"],
]
const LAST := "That is the basics. [Tab] shows your skills, [N] the map, and [C] your civilization.\nBetter wood and ore lie further north. This guide can be turned back on in Settings."

var player
var label: Label
var title: Label
var bar: ProgressBar
var step := 0
var last_hunger := 100.0
var ate := false
var farewell := 0.0


func _ready() -> void:
	var style := Ui.box(Color(Ui.PANEL, 0.86), 10, 16.0, 13.0, Ui.LINE, 1)
	add_theme_stylebox_override("panel", style)
	theme = Ui.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	position.x = 24.0
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 7)
	add_child(box)
	title = Ui.heading(box, "First steps")
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(330.0, 4.0)
	bar.show_percentage = false
	bar.max_value = STEPS.size()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bar)
	label = Label.new()
	label.custom_minimum_size = Vector2(330.0, 0.0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)


func _done(what: String) -> bool:
	match what:
		"wood":
			return player.count("Wood") >= 3 or Items.best_tool(player.inventory, "axe") != ""
		"fiber":
			return player.count("Fiber") >= 2 or Items.best_tool(player.inventory, "axe") != ""
		"stone":
			return player.count("Stone") >= 2 or Items.best_tool(player.inventory, "axe") != ""
		"axe":
			return Items.best_tool(player.inventory, "axe") != ""
		"spear":
			return Items.best_tool(player.inventory, "spear") != ""
		"fire":
			return player.world.near_fire(player.global_position, 10.0)
		"eat":
			return ate
		"coins":
			return player.count("Coins") > 0
	return true


func _process(delta: float) -> void:
	# Eating is the one step that leaves nothing behind to check for.
	if player.hunger > last_hunger + 4.0:
		ate = true
	last_hunger = player.hunger

	visible = Settings.tutorial and not player.hud.menu_open and (not player.world.testing or player.world.show_guide) and not player.world.dedicated
	if not visible:
		return
	while step < STEPS.size() and _done(STEPS[step][1]):
		step += 1
		ate = false
	if step < STEPS.size():
		title.text = "FIRST STEPS   %d OF %d" % [step + 1, STEPS.size()]
		bar.value = step
		label.text = _keys(STEPS[step][0])
		return
	title.text = "FIRST STEPS   DONE"
	bar.value = STEPS.size()
	label.text = _keys(LAST)
	farewell += delta
	if farewell > 20.0:
		Settings.tutorial = false
		Settings.save_file()


## Write the player's own keys into a line of the guide.
func _keys(text: String) -> String:
	text = text.replace("[Tab]", "[%s]" % Settings.key_name("menu"))
	return Settings.show(text)
