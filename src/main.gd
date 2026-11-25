extends Node
## Start menu and network session: play solo, host a game, or join one.

const WorldScript := preload("res://src/world.gd")
const Sounds := preload("res://src/sounds.gd")

const PORT := 24565
const MAX_PLAYERS := 8

var menu: Control
var name_edit: LineEdit
var ip_edit: LineEdit
var new_box: CheckBox
var status: Label
var buttons: Array[Button] = []
var world: Node3D


func _ready() -> void:
	_build_menu()
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_lost)

	# Make every sound now, so nothing stutters the first time it plays.
	var began: int = Time.get_ticks_msec()
	Sounds.build()
	print("Made %d sounds in %d ms" % [Sounds.cache.size(), Time.get_ticks_msec() - began])

	# Command-line shortcuts: --solo, --host, --join=ADDRESS, --name=NAME,
	# --server (host with nobody playing), --mute, and --dump-sounds=FOLDER
	# to save every sound as a WAV file.
	var mode := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--mute":
			AudioServer.set_bus_mute(0, true)
		elif arg.begins_with("--dump-sounds="):
			for sound in Sounds.cache:
				Sounds.cache[sound].save_to_wav(arg.trim_prefix("--dump-sounds=").path_join(sound + ".wav"))
			get_tree().quit()
			return
		if arg == "--solo" or arg == "--host" or arg == "--server":
			mode = arg
		elif arg.begins_with("--join="):
			mode = "--join"
			ip_edit.text = arg.trim_prefix("--join=")
		elif arg.begins_with("--name="):
			name_edit.text = arg.trim_prefix("--name=")
		elif arg.begins_with("--screenshot=") and mode == "":
			mode = "--solo"
	match mode:
		"--solo":
			_start_solo()
		"--host":
			_start_host()
		"--server":
			_start_host(true)
		"--join":
			_start_join()


func _unhandled_input(event: InputEvent) -> void:
	# With the mouse released (Esc), Q leaves the game.
	if world != null and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not world.hud.menu_open:
			_leave_world("")


func _start_solo() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_enter_world("", true)


## Host a game. A `dedicated` host is a server with nobody playing on it.
func _start_host(dedicated: bool = false) -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS - 1) != OK:
		status.text = "Could not host. Is another game already hosting on this PC?"
		if dedicated:
			print(status.text)
			get_tree().quit(1)
		return
	multiplayer.multiplayer_peer = peer
	_enter_world("%s:%d" % [_lan_address(), PORT], true, dedicated)


func _start_join() -> void:
	var address: String = ip_edit.text.strip_edges()
	if address == "":
		address = "127.0.0.1"
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		status.text = "That address does not look right."
		return
	multiplayer.multiplayer_peer = peer
	status.text = "Connecting to %s..." % address
	_set_buttons_enabled(false)


func _on_connected() -> void:
	# The world must exist before the server's first messages are read.
	_enter_world("", false)


func _on_connection_failed() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	status.text = "Could not connect. Check the address and that the host is running."
	_set_buttons_enabled(true)


func _on_server_lost() -> void:
	_leave_world("The host ended the game.")


func _enter_world(host_address: String, hosting: bool, dedicated: bool = false) -> void:
	menu.visible = false
	world = WorldScript.new()
	world.name = "World"
	var typed_name: String = name_edit.text.strip_edges()
	world.local_name = typed_name if typed_name != "" else "Player"
	world.host_address = host_address
	world.dedicated = dedicated
	world.new_world = hosting and new_box.button_pressed
	new_box.button_pressed = false
	add_child(world)


func _leave_world(reason: String) -> void:
	if world != null:
		world.queue_free()
		world = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.visible = true
	status.text = reason
	_set_buttons_enabled(true)


func _set_buttons_enabled(enabled: bool) -> void:
	for b in buttons:
		b.disabled = not enabled


## This PC's address on the home network, to show to friends who want to join.
func _lan_address() -> String:
	# Home routers almost always hand out 192.168.x.x; the other private
	# ranges are often virtual adapters, so they are only a fallback.
	var fallback := "127.0.0.1"
	for a in IP.get_local_addresses():
		if a.begins_with("192.168."):
			return a
		if a.begins_with("10."):
			fallback = a
		elif a.begins_with("172.") and fallback == "127.0.0.1":
			var second: int = int(a.split(".")[1])
			if second >= 16 and second <= 31:
				fallback = a
	return fallback


func _build_menu() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(menu)

	var back := ColorRect.new()
	back.color = Color(0.07, 0.13, 0.13)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(back)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(420.0, 0.0)
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var title := Label.new()
	title.text = "Survival Game"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	box.add_child(title)

	var blurb := Label.new()
	blurb.text = "Gather, explore, and survive. Alone or with friends."
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blurb.modulate = Color(1.0, 1.0, 1.0, 0.7)
	box.add_child(blurb)
	box.add_child(_spacer(12.0))

	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Your name"
	name_edit.max_length = 20
	box.add_child(name_edit)

	box.add_child(_button("Play solo", _start_solo))
	box.add_child(_button("Host a game", _start_host))
	new_box = CheckBox.new()
	new_box.text = "Start a new world (erases the saved one)"
	box.add_child(new_box)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "Host address, e.g. 192.168.1.20"
	ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ip_edit)
	row.add_child(_button("Join", _start_join))

	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.modulate = Color(1.0, 0.85, 0.5)
	box.add_child(status)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0.0, 44.0)
	b.pressed.connect(action)
	buttons.append(b)
	return b


func _spacer(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0.0, height)
	return c
