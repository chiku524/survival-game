extends PanelContainer
## The first steps guide: one thing to do at a time, ticked off as the
## player does it. Steps already done are passed over, so a returning
## player sees only what they have not tried.

const Settings := preload("res://src/settings.gd")
const Items := preload("res://src/items.gd")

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
var step := 0
var last_hunger := 100.0
var ate := false
var farewell := 0.0


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.11, 0.11, 0.8)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", style)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	position.x = 24.0
	label = Label.new()
	label.custom_minimum_size = Vector2(330.0, 0.0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)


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
		label.text = "First steps  (%d of %d)\n%s" % [step + 1, STEPS.size(), _keys(STEPS[step][0])]
		return
	label.text = _keys(LAST)
	farewell += delta
	if farewell > 20.0:
		Settings.tutorial = false
		Settings.save_file()


## Write the player's own keys into a line of the guide.
func _keys(text: String) -> String:
	text = text.replace("[Tab]", "[%s]" % Settings.key_name("menu"))
	return Settings.show(text)
