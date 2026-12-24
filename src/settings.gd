extends RefCounted
## This PC's settings: mouse, sound, view, keys, and the servers joined
## lately. Kept in user://settings.cfg and shared by every script.

const PATH := "user://settings.cfg"
## Everything that can be rebound, in the order shown, with its usual key.
const ACTIONS := [
	["forward", "Move forward", KEY_W], ["back", "Move back", KEY_S], ["left", "Move left", KEY_A], ["right", "Move right", KEY_D],
	["jump", "Jump", KEY_SPACE], ["sprint", "Sprint", KEY_SHIFT], ["sneak", "Sneak", KEY_CTRL],
	["use", "Use, gather, feed, fish, drink", KEY_E], ["eat", "Eat", KEY_F], ["bandage", "Use a bandage", KEY_H],
	["shoot", "Loose an arrow or throw a spear", KEY_Q], ["take_apart", "Take apart or break down", KEY_X], ["turn", "Turn the piece being built", KEY_R], ["mend", "Mend a building, or rebuild it in stone", KEY_B],
	["trade", "Trade with a player", KEY_T], ["menu", "Craft, build, skills", KEY_TAB], ["inventory", "What you carry", KEY_I], ["civ", "Civilization", KEY_C],
	["map", "Map", KEY_N], ["mute", "Sound on or off", KEY_M], ["view", "First or third person", KEY_V], ["chat", "Talk", KEY_ENTER],
	["friends", "Friends and party", KEY_O], ["history", "History and standing", KEY_Y],
	["dodge", "Dodge a wild attack", KEY_Z],
	["journal", "Field journal", KEY_K],
	["charge", "Hold for heavy attack", KEY_J], ["focus", "Lock wild target", KEY_L],
	["paths", "Specializations", KEY_U], ["signature", "Path ability", KEY_P], ["practice", "Town training target", KEY_G],
]
## The letters written in prompts, and the action each stands for.
const PROMPT_KEYS := {"E": "use", "X": "take_apart", "T": "trade", "R": "turn", "B": "mend", "Q": "shoot", "F": "eat", "H": "bandage", "C": "civ", "N": "map"}

const DISPLAY := {"Minimap":true,"Quick slots":true,"Chat history":true,"XP notices":true,"Large prompts":false,"High contrast":false,"Reduced flashes":false,"Invert look":false,"Gamepad":true}
static var display := DISPLAY.duplicate()
static var favorites: Array = []
static var protected_items: Array = []
static var badges: Array = []
static var pad := -1
static var sensitivity := 1.0
static var volume := 1.0
## How loud the music is, apart from everything else. 0 is none.
static var music := 0.6
static var fov := 75.0
static var fullscreen := false
static var reduce_gpu_load := false
const PRESETS := ["Low", "Medium", "High", "Ultra", "Cinematic"]
const EFFECTS := {
	"msaa": "Multisample anti-aliasing", "shadows": "Soft shadows",
	"ao": "Contact shading (SSAO)", "indirect": "Indirect light (SSIL)",
	"mist": "Volumetric fog", "particles": "Fireflies and petals",
	"trails": "Footprints and splashes"
}
const FIRST_LEVEL := {"msaa": 2, "shadows": 2, "ao": 1, "indirect": 2, "mist": 2, "particles": 1, "trails": 1}
static var quality := 2
static var overrides := {}
static var graphics_revision := 0


static func choose_quality(level: int) -> void:
	quality = clampi(level, 0, PRESETS.size() - 1)
	overrides.clear()
	graphics_revision += 1


static func effect(key: String) -> bool:
	if reduce_gpu_load:
		return false
	return overrides.get(key, quality >= FIRST_LEVEL[key])


static func samples(original: Viewport.MSAA) -> Viewport.MSAA:
	if not effect("msaa"):
		return Viewport.MSAA_DISABLED
	if quality == 4:
		return Viewport.MSAA_8X
	if quality == 3:
		return Viewport.MSAA_4X
	return original


static func toggle_effect(key: String) -> void:
	var on := not effect(key)
	if on == (quality >= FIRST_LEVEL[key]):
		overrides.erase(key)
	else:
		overrides[key] = on
	graphics_revision += 1



const FPS_LIMITS := [60, 90, 120, 144, 165, 240, 0]
const DEFAULT_FPS := 120
static var fps_limit := DEFAULT_FPS
static var tutorial := true
## Seen from behind the shoulder instead of through the eyes.
static var third := false
static var keys := {}
static var recent: Array = []
## The name last signed in with on the start screen.
static var last_name := ""
## What is on the number keys, 1 to 8: the name of a thing, or "".
static var quick: Array = ["", "", "", "", "", "", "", ""]
## Set when tests run, so a tester's own settings change nothing.
static var frozen := false


## Respect a lower engine launch limit even when the menu says Unlimited.
static func frame_cap(launch: int, limit: int, reduced: bool) -> int:
	var cap := limit if limit in FPS_LIMITS else DEFAULT_FPS
	if reduced:
		cap = 60
	return launch if launch > 0 and (cap == 0 or launch < cap) else cap


static func defaults() -> void:
	display = DISPLAY.duplicate()
	sensitivity = 1.0
	volume = 1.0
	music = 0.6
	fov = 75.0
	fullscreen = false
	reduce_gpu_load = false
	choose_quality(2)
	fps_limit = DEFAULT_FPS
	keys = {}
	for action in ACTIONS:
		keys[action[0]] = action[2]


static func load_file() -> void:
	defaults()
	if frozen:
		return
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	sensitivity = clampf(config.get_value("play", "sensitivity", 1.0), 0.2, 3.0)
	volume = clampf(config.get_value("play", "volume", 1.0), 0.0, 1.0)
	music = clampf(config.get_value("play", "music", 0.6), 0.0, 1.0)
	fov = clampf(config.get_value("play", "fov", 75.0), 60.0, 100.0)
	reduce_gpu_load = config.get_value("play", "reduce_gpu_load", false)
	var level = config.get_value("graphics", "quality", 2)
	choose_quality(level if level is int and level >= 0 and level < PRESETS.size() else 2)
	for key in EFFECTS:
		var value = config.get_value("graphics", key, null)
		if value is bool:
			overrides[key] = value
	var cap = config.get_value("play", "fps_limit", DEFAULT_FPS)
	fps_limit = cap if cap is int and cap in FPS_LIMITS else DEFAULT_FPS
	fullscreen = config.get_value("play", "fullscreen", false)
	tutorial = config.get_value("play", "tutorial", true)
	third = config.get_value("play", "third", false)
	recent = config.get_value("play", "recent", [])
	last_name = str(config.get_value("play", "last_name", ""))
	for setting in DISPLAY:
		display[setting] = bool(config.get_value("display",setting,DISPLAY[setting]))
	favorites = config.get_value("pack","favorites",[])
	protected_items = config.get_value("pack","locks",[])
	badges = config.get_value("journal","badges",[])
	var saved = config.get_value("play", "quick", [])
	if typeof(saved) == TYPE_ARRAY:
		for i in mini(saved.size(), quick.size()):
			quick[i] = saved[i] if typeof(saved[i]) == TYPE_STRING else ""
	for action in ACTIONS:
		keys[action[0]] = int(config.get_value("keys", action[0], action[2]))
	# An older save may already use one of the new default keys.
	for action in ["dodge", "charge", "focus", "journal", "paths", "signature", "practice"]:
		if not config.has_section_key("keys", action) and action_for(keys[action]) != action:
			keys[action] = 0


static func save_file() -> void:
	if frozen:
		return
	var config := ConfigFile.new()
	config.set_value("play", "sensitivity", sensitivity)
	config.set_value("play", "volume", volume)
	config.set_value("play", "music", music)
	config.set_value("play", "fov", fov)
	config.set_value("play", "reduce_gpu_load", reduce_gpu_load)
	config.set_value("graphics", "quality", quality)
	for key in overrides:
		config.set_value("graphics", key, overrides[key])
	config.set_value("play", "fps_limit", fps_limit)
	config.set_value("play", "fullscreen", fullscreen)
	config.set_value("play", "tutorial", tutorial)
	config.set_value("play", "third", third)
	config.set_value("play", "recent", recent)
	config.set_value("play", "last_name", last_name)
	config.set_value("play", "quick", quick)
	for action in keys:
		config.set_value("keys", action, keys[action])
	for setting in DISPLAY:
		config.set_value("display",setting,display[setting])
	config.set_value("pack","favorites",favorites)
	config.set_value("pack","locks",protected_items)
	config.set_value("journal","badges",badges)
	config.save(PATH)


## Put the sound level and window mode into effect.
static func apply() -> void:
	if frozen:
		return
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	var want: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want and not (not fullscreen and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
		DisplayServer.window_set_mode(want)


## The settings that sliders change, by name.
static func value(id: String) -> float:
	return {"sensitivity": sensitivity, "volume": volume, "music": music, "fov": fov}[id]


static func put(id: String, v: float) -> void:
	match id:
		"sensitivity":
			sensitivity = v
		"volume":
			volume = v
		"music":
			music = v
		"fov":
			fov = v


static func key(action: String) -> int:
	return keys.get(action, KEY_NONE)


static func down(action: String) -> bool:
	if pad >= 0 and display.Gamepad and not frozen:
		if action == "jump" and Input.is_joy_button_pressed(pad,JOY_BUTTON_A):
			return true
		if action == "sprint" and Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_STICK):
			return true
	return Input.is_physical_key_pressed(key(action))


## The action a key is bound to, or "".
static func action_for(code: int) -> String:
	for action in keys:
		if keys[action] == code:
			return action
	return ""


static func key_name(action: String) -> String:
	return OS.get_keycode_string(key(action))


## Give a key to an action. Whatever had that key takes the old one, so no
## two actions ever share.
static func bind(action: String, code: int) -> void:
	var other: String = action_for(code)
	if other != "" and other != action:
		keys[other] = keys[action]
	keys[action] = code


static func rebound() -> bool:
	for action in ACTIONS:
		if keys.get(action[0], action[2]) != action[2]:
			return true
	return false


## Prompts are written with the usual keys, like "[E] Open chest". Show the
## keys this player has chosen instead.
static func show(text: String) -> String:
	if not rebound() or text == "":
		return text
	for letter in PROMPT_KEYS:
		text = text.replace("[%s]" % letter, "{%s}" % PROMPT_KEYS[letter])
	for letter in PROMPT_KEYS:
		text = text.replace("{%s}" % PROMPT_KEYS[letter], "[%s]" % key_name(PROMPT_KEYS[letter]))
	return text


## Remember a server that was joined, newest first.
static func remember(address: String) -> void:
	recent.erase(address)
	recent.push_front(address)
	recent = recent.slice(0, 5)
	save_file()


static func stick(device: int, x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(device,x),Input.get_joy_axis(device,y))
	return v.normalized() * clampf((v.length()-0.21)/0.79,0.0,1.0)


static func pad_key(button: int) -> int:
	match button:
		JOY_BUTTON_START: return KEY_ESCAPE
		JOY_BUTTON_X: return key("use")
		JOY_BUTTON_Y: return key("inventory")
		JOY_BUTTON_B: return key("dodge")
		JOY_BUTTON_RIGHT_STICK: return key("focus")
		JOY_BUTTON_DPAD_UP: return key("map")
		JOY_BUTTON_DPAD_RIGHT: return key("journal")
		JOY_BUTTON_DPAD_LEFT: return key("friends")
		JOY_BUTTON_DPAD_DOWN: return key("menu")
	return 0
