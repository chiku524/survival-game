extends Node
## Start menu and network session: play solo, host a game, or join one.

const WorldScript := preload("res://src/world.gd")
const Sounds := preload("res://src/sounds.gd")
const Settings := preload("res://src/settings.gd")
const SettingsUi := preload("res://src/settings_ui.gd")
const Ui := preload("res://src/ui.gd")
const CrowdScript := preload("res://src/crowd.gd")
const AccountsTest := preload("res://src/accounts_test.gd")
const ListingScript := preload("res://src/listing.gd")
const MusicScript := preload("res://src/music.gd")
const AccountsScript := preload("res://src/accounts.gd")
const UpdaterScript := preload("res://src/updater.gd")

const PORT := 24565
# Only self-tests override this. Keep test hosts private to the local machine.
var test_port := 0
## Hosts call out on this port every couple of seconds so that games on the
## same network can list them.
const BEACON_PORT := 24566
const BEACON_SECONDS := 2.0

var menu: Control
var name_edit: LineEdit
var password_edit: LineEdit
var confirm_edit: LineEdit
## The start screen first asks for an account, then offers the games.
var sign_box: VBoxContainer
var play_box: VBoxContainer
var signed_label: Label
var sign_button: Button
var sign_tabs: Array[Button] = []
## Which the player is doing: "create" an account or "login".
var sign_mode := "create"
## What they did, once they have: "create", "login", or "" for not yet.
var account_mode := ""
var ip_edit: LineEdit
var new_box: CheckBox
var status: Label
var buttons: Array[Button] = []
var world: Node3D
## How many players this game will take when it hosts; 0 until it hosts, when
## it becomes one of the two below unless `--max-players=N` said otherwise.
var max_players := 0
## A server with nobody playing on it (`server.cmd`). A hundred stand-in
## players held for an hour at under 40% of one core and 5 KB a second each.
const SERVER_PLAYERS := 100
## A game hosted from the menu, whose PC also draws the world for its host.
const HOSTED_PLAYERS := 32
## The most players a server will take, whatever it is asked for.
const MOST_PLAYERS := 500
var settings: Control
var games_box: VBoxContainer
var welcome: Label
## Games heard on the network: address to {name, players, max, heard}.
var found := {}
var listener: PacketPeerUDP
var beacon: PacketPeerUDP
var beacon_timer := 0.0
var list_timer := 0.0
var hosting := false
var joining := ""
## Lines typed into a stand-alone server's window.
var console: Thread
var typed: Array = []
var typed_lock := Mutex.new()
var lan_test := -1.0
## Ends the game if it is still running this long after it was closed.
const CLOSE_GRACE_MSEC := 20000
var closing := false
var close_guard: Thread

## Where the list of worlds is kept, like "http://203.0.113.7:24567", or ""
## for none. `--list=ADDRESS` says otherwise. None is open to the internet yet:
## the main world's tunnel carries the game (UDP) and not the list (TCP).
const LIST_ADDRESS := ""
## Games that cannot play together have different numbers here.
const NET_VERSION := WorldScript.NET_VERSION
const TELL_SECONDS := 60.0
const ASK_SECONDS := 20.0
var list_address := LIST_ADDRESS
## A server tells the list only if asked to: with `--list`, `--world-name`,
## or `--public`. Any other server, a test's above all, stays off it.
var list_chosen := false
## The world kept always running for everyone, as "HOST" or "HOST:PORT", or ""
## for none. It is shown first on the start menu. `--main=ADDRESS` says
## otherwise.
const MAIN_ADDRESS := "cheerleader-expedited.tun.ply.gg:11805"
var main_address := MAIN_ADDRESS
## A server started with `--stop-file=PATH` saves and stops when that file
## appears, for a server with no window to type `stop` into.
var stop_file := ""
var stop_timer := 0.0
var world_name := ""
## A game hosted from the menu is put on the list only if asked.
var public_host := false
var teller: HTTPRequest
var tell_timer := 2.0
var told := 0
var asker: HTTPRequest
var ask_timer := 0.0
## Worlds on the list, as it last came.
var listed: Array = []
var listed_problem := ""
var worlds_test := -1.0


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if not connected and Settings.pad == device:
		Settings.pad = -1


var launch_fps := 0
const Landscape := preload("res://src/terrain.gd")
var horizon := Thread.new()
var generator: Landscape
var far_surfaces: Array = []
var star_texture: ImageTexture


func _ready() -> void:
	launch_fps = Engine.max_fps
	if DisplayServer.get_name() != "headless":
		Engine.max_fps = Settings.frame_cap(launch_fps, 60, false)
		Input.joy_connection_changed.connect(_on_joy_connection_changed)
	(multiplayer as SceneMultiplayer).peer_packet.connect(_answer_count)
	multiplayer.peer_disconnected.connect(func(id: int): queried.erase(id))
	# An installed game first makes sure it is the newest; if it is not, the
	# newest takes its place and starts, and this one ends here.
	if UpdaterScript.wanted():
		var updater = UpdaterScript.new()
		updater.name = "Updater"
		add_child(updater)
		set_process(false)
		if await updater.run():
			return
		updater.queue_free()
		set_process(true)
	# Tests always run with the usual settings, whatever this PC has saved.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--test-") or arg.begins_with("--screenshot=") or arg.begins_with("--shot-menu="):
			Settings.frozen = true
	Settings.load_file()
	if Settings.frozen and "--test-reduced-gpu" in OS.get_cmdline_user_args():
		Settings.reduce_gpu_load = true
	if Settings.frozen and "--test-uncapped" in OS.get_cmdline_user_args():
		Settings.fps_limit = 0
	Settings.apply()
	var args := OS.get_cmdline_user_args()
	var service := "--server" in args or "--list-server" in args or Array(args).any(func(arg): return arg.begins_with("--crowd="))
	Sounds.silent = service and not Array(args).any(func(arg): return arg.begins_with("--dump-sounds="))
	# Workers only produce CPU-side data. Join before reading the sound
	# cache, uploading textures, processing input or taking a startup exit.
	var audio := Thread.new()
	var sky := Thread.new()
	var started := Time.get_ticks_msec()
	if not Sounds.silent and audio.start(Sounds.build) != OK:
		Sounds.build()
	if not service and DisplayServer.get_name() != "headless":
		generator = Landscape.new()
		if horizon.start(generator.prepare_horizon) != OK:
			generator.free()
			generator = null
		if sky.start(WorldScript.star_image) != OK:
			star_texture = ImageTexture.create_from_image(WorldScript.star_image())
		if RenderingServer.get_rendering_device() != null and "--disable-render-loop" not in OS.get_cmdline_args() and not (Settings.frozen and "--test-skip-warmup" in args):
			_warm_materials()
	_build_menu()
	_listen()
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_lost)

	if audio.is_started():
		audio.wait_to_finish()
	if sky.is_started():
		star_texture = ImageTexture.create_from_image(sky.wait_to_finish())
	if not Sounds.silent:
		print("Startup assets: %d sounds in %d ms" % [Sounds.cache.size(), Time.get_ticks_msec() - started])

	# Command-line shortcuts: --solo, --host, --join=ADDRESS, --name=NAME,
	# --server (host with nobody playing), --mute, and --dump-sounds=FOLDER
	# to save every sound as a WAV file. --crowd=N with --join=ADDRESS joins
	# as N stand-in players instead of one real one.
	var mode := ""
	var crowd := 0
	var crowd_seconds := 0.0
	var crowd_together := false
	var crowd_password := ""
	var accounts_test := 0
	var test_save := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--mute":
			AudioServer.set_bus_mute(0, true)
		elif arg.begins_with("--dump-music="):
			# Every region's pieces, by day and by night, as WAV files to listen to.
			for region in range(1, 6):
				for night in [false, true]:
					MusicScript.piece(region, night).save_to_wav(arg.trim_prefix("--dump-music=").path_join("region%d-%s.wav" % [region, "night" if night else "day"]))
			get_tree().quit()
			return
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
		elif arg.begins_with("--max-players="):
			max_players = clampi(int(arg.trim_prefix("--max-players=")), 2, MOST_PLAYERS)
		elif arg.begins_with("--crowd="):
			crowd = clampi(int(arg.trim_prefix("--crowd=")), 1, MOST_PLAYERS)
		elif arg.begins_with("--crowd-seconds="):
			crowd_seconds = float(arg.trim_prefix("--crowd-seconds="))
		elif arg == "--crowd-together":
			crowd_together = true
		elif arg.begins_with("--password="):
			crowd_password = arg.trim_prefix("--password=")
			password_edit.text = crowd_password
		elif arg == "--test-accounts":
			accounts_test = 1
		elif arg == "--test-accounts-again":
			accounts_test = 2
		elif arg == "--test-admin":
			accounts_test = 3
		elif arg.begins_with("--save="):
			test_save = arg.trim_prefix("--save=")
		elif arg == "--test-lan":
			lan_test = 5.0
		elif arg == "--test-signin":
			mode = "--test-signin"
		elif arg.begins_with("--list="):
			list_address = arg.trim_prefix("--list=").strip_edges().trim_suffix("/")
			list_chosen = true
		elif arg.begins_with("--main="):
			main_address = arg.trim_prefix("--main=").strip_edges()
		elif arg.begins_with("--test-port="):
			test_port = arg.trim_prefix("--test-port=").to_int()
			if test_port < 1024 or test_port > 65535 or test_port == PORT:
				push_error("Choose an unused test port above 1023, outside the live game port")
				get_tree().quit(1)
				return
		elif arg.begins_with("--stop-file="):
			stop_file = arg.trim_prefix("--stop-file=").strip_edges()
		elif arg.begins_with("--world-name="):
			world_name = arg.trim_prefix("--world-name=").strip_edges()
			list_chosen = true
		elif arg == "--public":
			public_host = true
			list_chosen = true
		elif arg == "--test-worlds":
			worlds_test = 9.0
		elif arg == "--list-server" or arg.begins_with("--list-port="):
			mode = "--list-server" if arg == "--list-server" else mode
		elif arg.begins_with("--screenshot=") and mode == "":
			mode = "--solo"
		elif arg.begins_with("--shot-menu="):
			_shoot_menu(arg.trim_prefix("--shot-menu="))
	if accounts_test > 0:
		menu.visible = false
		var tester = AccountsTest.new()
		tester.name = "Crowd"
		tester.port = test_port if test_port else PORT
		tester.again = accounts_test == 2
		tester.admin = accounts_test == 3
		tester.save = test_save
		add_child(tester)
		return
	if crowd > 0:
		menu.visible = false
		Engine.max_fps = 60
		var stand_ins = CrowdScript.new()
		stand_ins.name = "Crowd"
		stand_ins.address = ip_edit.text.strip_edges() if ip_edit.text.strip_edges() != "" else "127.0.0.1"
		stand_ins.port = test_port if test_port else PORT
		stand_ins.count = crowd
		stand_ins.seconds = crowd_seconds
		stand_ins.together = crowd_together
		stand_ins.assigned = "--crowd-assigned" in OS.get_cmdline_user_args()
		stand_ins.password = crowd_password
		add_child(stand_ins)
		return
	# Direct solo/host startup has no connection wait or menu frame.
	# Give the isolated prepass one draw before building the world.
	if mode in ["--solo", "--host"] and has_node("MaterialWarmup"):
		_set_buttons_enabled(false)
		await RenderingServer.frame_post_draw
		_set_buttons_enabled(true)
	match mode:
		"--list-server":
			menu.visible = false
			Engine.max_fps = 30
			var keeper = ListingScript.new()
			keeper.name = "Listing"
			if test_port:
				keeper.bind_address = "127.0.0.1"
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--list-port="):
					keeper.port = clampi(int(arg.trim_prefix("--list-port=")), 1024, 65535)
				elif arg.begins_with("--main-address="):
					keeper.main_address = arg.trim_prefix("--main-address=").strip_edges()
				elif arg == "--trust-proxy":
					keeper.trust_proxy = true
			add_child(keeper)
			list_address = ""
		"--test-signin":
			_test_signin()
		"--solo":
			_start_solo()
		"--host":
			_start_host()
		"--server":
			_start_host(true)
		"--join":
			_start_join()


## `--test-signin` goes through the start screen as a player would: makes an
## account and plays alone, then comes back and logs in, wrong and right.
func _test_signin() -> void:
	var wait := func(seconds: float) -> void:
		await get_tree().create_timer(seconds).timeout
	# Until a world says it has let the player in, or turned them away.
	var enter := func() -> String:
		var began: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - began < 120000:
			await wait.call(0.5)
			if world == null:
				return "away: " + status.text
			if world.is_inside_tree() and world.peer_key.has(1):
				return "in"
		return "nothing"
	# `--shots=FOLDER` keeps pictures of each screen, to look at.
	var shots := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	var shoot := func(file: String) -> void:
		if shots != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shots.path_join(file))
	await wait.call(1.0)
	await shoot.call("start-create.png")
	var at_start: String = "sign=%s play=%s tab=%s" % [sign_box.visible, play_box.visible, sign_mode]
	_choose_sign("create")
	name_edit.text = "Tester"
	password_edit.text = "secret1"
	confirm_edit.text = "secret2"
	_sign_in()
	var mismatch: String = status.text
	name_edit.text = "x"
	confirm_edit.text = "secret1"
	_sign_in()
	var short_name: String = status.text
	name_edit.text = " Tester "
	_sign_in()
	await shoot.call("start-signed-in.png")
	print("TEST signin form: at start %s; mismatch '%s'; short name '%s'; then sign=%s play=%s '%s'" % [at_start, mismatch, short_name, sign_box.visible, play_box.visible, signed_label.text])
	new_box.button_pressed = true
	_start_solo()
	var made: String = await enter.call()
	var account: Dictionary = world.accounts.find("Tester") if world != null else {}
	var key: String = world.peer_key.get(1, "") if world != null else ""
	await wait.call(1.0)
	world.hud.open_panel(world.hud.pause_panel)
	await wait.call(4.0)
	await shoot.call("esc-menu.png")
	var esc: String = "open=%s coins '%s' wallets shown=%s" % [world.hud.pause_panel.visible, world.hud.you_coins.text, world.hud.you_wallets.visible]
	world.change_password("wrong00", "secret3")
	var repass: String = world.player.message
	world.change_password("secret1", "secret3")
	repass += "' then '" + world.player.message
	world.hud.leave.emit(false)
	await wait.call(1.0)
	print("TEST signin made: %s; account %s key '%s'; now '%s' mode %s; esc menu %s; new password '%s'" % [made, not account.is_empty(), key, signed_label.text, account_mode, esc, repass])
	var tries: Array = []
	for attempt in [["login", "Tester", "wrong12"], ["create", "Tester", "secret1"], ["login", "Nobody", "secret1"], ["login", "tester", "secret1"], ["login", "tester", "secret3"]]:
		_sign_out()
		_choose_sign(attempt[0])
		name_edit.text = attempt[1]
		password_edit.text = attempt[2]
		confirm_edit.text = attempt[2]
		_sign_in()
		_start_solo()
		var said: String = await enter.call()
		if said == "in":
			said += " as '%s'" % world.characters[world.peer_key[1]]["name"]
			world.hud.leave.emit(false)
			await wait.call(1.0)
		tries.append("%s %s: %s" % [attempt[0], attempt[1], said])
	print("TEST signin again: " + "; ".join(PackedStringArray(tries)))
	get_tree().quit()


## `--shot-menu=PATH` saves the start, world selection and settings screens.
func _shoot_menu(path: String) -> void:
	found["192.168.1.20"] = {"name": "Robin", "players": 3, "max": 8, "heard": Time.get_ticks_msec() + 60000}
	Settings.recent = ["203.0.113.7"]
	await get_tree().create_timer(2.5).timeout
	get_viewport().get_texture().get_image().save_png(path)
	# Preview the list with sample rows without signing into any world.
	sign_box.hide()
	play_box.show()
	welcome.text = "Choose a world"
	signed_label.text = "Logged in as Rowan"
	_fill_games()
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "-worlds.png"))
	_show_signed()
	settings.open()
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "-settings.png"))
	get_tree().quit()


func _finish_horizon() -> void:
	if horizon.is_started():
		far_surfaces = horizon.wait_to_finish()
		generator.free()
		generator = null


func _exit_tree() -> void:
	_finish_horizon()


## Closing the window ends the game, whatever it was doing: the world saves
## itself (world.gd) and the game ends. In case anything still holds it open,
## such as a stuck graphics driver, the game is ended anyway a little later, so
## it never lingers with no window.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_guard_close()


## Quit the game from a button.
func _quit_game() -> void:
	_guard_close()
	get_tree().quit()


func _guard_close() -> void:
	if closing:
		return
	closing = true
	close_guard = Thread.new()
	close_guard.start(func():
		OS.delay_msec(CLOSE_GRACE_MSEC)
		print("The game did not end by itself after closing; ending it now.")
		OS.kill(OS.get_process_id()))


func _process(delta: float) -> void:
	_pad_pointer(delta)
	# A host calls out; a game at the menu listens.
	if hosting and world != null and not test_port:
		beacon_timer -= delta
		if beacon_timer <= 0.0:
			beacon_timer = BEACON_SECONDS
			var playing: int = world.remote_players.size() + (0 if world.dedicated else 1)
			var words := {"game": "survival-game", "name": world.local_name if not world.dedicated else "Server", "players": playing, "max": max_players}
			beacon.put_packet(JSON.stringify(words).to_utf8_buffer())
	if listener != null and listener.is_bound():
		while listener.get_available_packet_count() > 0:
			var heard = JSON.parse_string(listener.get_packet().get_string_from_utf8())
			if typeof(heard) == TYPE_DICTIONARY and heard.get("game", "") == "survival-game":
				heard["heard"] = Time.get_ticks_msec()
				found[listener.get_packet_ip()] = heard
	if menu.visible:
		if Engine.max_fps != Settings.frame_cap(launch_fps, 60, false) and DisplayServer.get_name() != "headless":
			Engine.max_fps = Settings.frame_cap(launch_fps, 60, false)
		list_timer -= delta
		if list_timer <= 0.0:
			list_timer = 1.0
			_fill_games()
	_tell_list(delta)
	_ask_list(delta)
	if worlds_test >= 0.0:
		worlds_test -= delta
		if worlds_test < 0.0:
			worlds_test = -1.0
			_test_worlds()
	if lan_test >= 0.0:
		lan_test -= delta
		if lan_test < 0.0:
			var seen: Array = []
			for address in found:
				seen.append("%s (%d of %d)" % [found[address]["name"], found[address]["players"], found[address]["max"]])
			print("TEST lan: listening=%s games=%s rows=%d" % [listener != null and listener.is_bound(), seen, games_box.get_child_count()])
			get_tree().quit()

	if stop_file != "" and hosting and world != null:
		stop_timer -= delta
		if stop_timer <= 0.0:
			stop_timer = 2.0
			if FileAccess.file_exists(stop_file):
				DirAccess.remove_absolute(stop_file)
				print("Asked to stop by %s" % stop_file)
				typed_lock.lock()
				typed.append("stop")
				typed_lock.unlock()

	typed_lock.lock()
	var lines: Array = typed.duplicate()
	typed.clear()
	typed_lock.unlock()
	for line in lines:
		_command(line)


## A server tells the list of worlds that it is up, about once a minute.
func _tell_list(delta: float) -> void:
	if not hosting or world == null or list_address == "" or not list_chosen or not (world.dedicated or public_host):
		return
	tell_timer -= delta
	if tell_timer > 0.0:
		return
	tell_timer = TELL_SECONDS
	if teller == null:
		teller = HTTPRequest.new()
		teller.timeout = 10.0
		add_child(teller)
		teller.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray):
			var now: int = 1 if result == HTTPRequest.RESULT_SUCCESS and code == 200 else -1
			if now != told:
				told = now
				print("This world is on the list at %s" % list_address if now == 1 else "Could not put this world on the list at %s. It will keep trying." % list_address))
	if teller.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var title: String = world_name if world_name != "" else ("A world" if world.dedicated else "%s's world" % world.local_name)
	var words := {
		"game": "survival-game", "name": title, "version": NET_VERSION, "max": max_players,
		"players": world.peer_key.size(), "accounts": world.accounts_on, "real": world.real_days, "hours": world.war_hours,
	}
	teller.request(list_address + "/worlds", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(words))


## A game at the menu asks the list which worlds there are.
func _ask_list(delta: float) -> void:
	if list_address == "" or not menu.visible or hosting:
		return
	ask_timer -= delta
	if ask_timer > 0.0:
		return
	ask_timer = ASK_SECONDS
	if asker == null:
		asker = HTTPRequest.new()
		asker.timeout = 10.0
		add_child(asker)
		asker.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
			var said = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
			if typeof(said) != TYPE_DICTIONARY or typeof(said.get("worlds")) != TYPE_ARRAY:
				listed_problem = "The list of worlds could not be reached."
				return
			listed_problem = ""
			listed = said["worlds"].filter(func(w): return typeof(w) == TYPE_DICTIONARY and typeof(w.get("address")) == TYPE_STRING))
	if asker.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		asker.request(list_address + "/worlds")


## `--test-worlds`: say what the menu lists, then try the list's manners.
func _test_worlds() -> void:
	# The server tells the list only once its world is made, which on a busy
	# machine can be after this game's first ask: ask again, for a while.
	for i in 30:
		if not listed.is_empty():
			break
		ask_timer = 0.0
		await get_tree().create_timer(1.0).timeout
	var seen: Array = []
	for w in listed:
		seen.append("%s (%d of %d) at %s main=%s accounts=%s hours=%s" % [w.get("name"), w.get("players"), w.get("max"), w.get("address"), w.get("main"), w.get("accounts"), w.get("hours")])
	_fill_games()
	await get_tree().process_frame
	await get_tree().process_frame
	print("TEST worlds: listed=%s rows=%d problem='%s'" % [seen, games_box.get_child_count(), listed_problem])
	var codes: Array = []
	for trial in [["/nowhere", HTTPClient.METHOD_GET, ""], ["/worlds", HTTPClient.METHOD_POST, "not json"], ["/worlds", HTTPClient.METHOD_POST, "x".repeat(6000)], ["/worlds", HTTPClient.METHOD_POST, JSON.stringify({"game": "survival-game", "name": "<b>Second</b>"})], ["/worlds", HTTPClient.METHOD_POST, JSON.stringify({"game": "survival-game", "name": "Third"})]]:
		var http := HTTPRequest.new()
		add_child(http)
		http.request(list_address + trial[0], [], trial[1], trial[2])
		var answer: Array = await http.request_completed
		codes.append(answer[1])
		http.queue_free()
	print("TEST list manners: unknown=%d junk=%d long=%d twice=%d" % [codes[0], codes[1], codes[2], codes[4]])
	# Who a message is taken as coming from, behind a proxy and not.
	var keeper = ListingScript.new()
	keeper.main_address = "main.test:24565"
	var cf: PackedStringArray = ["POST /worlds HTTP/1.1", "CF-Connecting-IP: 203.0.113.9", "X-Forwarded-For: 198.51.100.1, 172.17.0.1"]
	var xff: PackedStringArray = ["POST /worlds HTTP/1.1", "X-Forwarded-For: 198.51.100.1, 198.51.100.2"]
	var plain: PackedStringArray = ["POST /worlds HTTP/1.1"]
	var untrusted: Array = [keeper.caller_address("127.0.0.1", cf), keeper.caller_address("198.51.100.7", plain), keeper.caller_address("::1", plain)]
	keeper.trust_proxy = true
	var trusted: Array = [keeper.caller_address("172.17.0.2", cf), keeper.caller_address("127.0.0.1", xff), keeper.caller_address("198.51.100.7", cf), keeper.caller_address("::ffff:127.0.0.1", plain)]
	keeper.free()
	print("TEST list proxy: untrusted=%s trusted=%s" % [untrusted, trusted])
	get_tree().quit()


## Start hearing hosts on the network. Only one game on a PC can listen at a
## time; a second one simply shows no list.
func _listen() -> void:
	listener = PacketPeerUDP.new()
	if listener.bind(BEACON_PORT) != OK:
		listener = null


## Show the games heard lately and the addresses joined before.
func _fill_games() -> void:
	for old in games_box.get_children():
		old.queue_free()
	var now: int = Time.get_ticks_msec()
	for address in found.keys():
		if now - found[address]["heard"] > 6000:
			found.erase(address)
	var shown := {}
	if main_address != "":
		# The main world is listed under its own name; if the list has not
		# heard of it, it is still shown, since it is meant to be always up.
		var main: Dictionary = {}
		for w in listed:
			if w.get("main", false) == true or w["address"] == main_address:
				main = w
		var under := "Leave the address blank and press Check online"
		var same := true
		if not main.is_empty():
			under = "%d of %d players   %s" % [int(main.get("players", 0)), int(main.get("max", 0)), "needs a password" if main.get("accounts", false) else "no password"]
			same = int(main.get("version", 0)) == NET_VERSION
			shown[main["address"]] = true
		if not last_count.is_empty() and now - last_count.time < 30000:
			under = last_count.detail + "  •  checked %ds ago" % ((now-last_count.time)/1000)
			same = last_count.version == NET_VERSION
		shown[main_address] = true
		_join_button(str(main.get("name", "The main world")).left(40), under, "Main server" if same else "Needs another version of the game", Ui.GOOD if same else Ui.DIM, main_address)
	for w in listed:
		var address: String = w["address"]
		if shown.has(address):
			continue
		shown[address] = true
		var under: String = "%d of %d players   %s" % [int(w.get("players", 0)), int(w.get("max", 0)), "needs a password" if w.get("accounts", false) else "no password"]
		var hours = w.get("hours", [])
		if w.get("real", false) and typeof(hours) == TYPE_ARRAY and hours.size() == 2:
			under += "   war hours %d:%02d to %d:%02d" % [int(hours[0]), int(fmod(hours[0], 1.0) * 60.0), int(hours[1]), int(fmod(hours[1], 1.0) * 60.0)]
		var same: bool = int(w.get("version", 0)) == NET_VERSION
		_join_button(str(w.get("name", "A world")).left(40), under, "On the internet" if same else "Needs another version of the game", Ui.GOOD if same else Ui.DIM, address)
	for address in found:
		if shown.has(address):
			continue
		var g: Dictionary = found[address]
		shown[address] = true
		_join_button("%s's game" % g["name"], "%d of %d players   %s" % [g["players"], g["max"], address], "On your network", Ui.GOOD, address)
	for address in Settings.recent:
		if not shown.has(address):
			_join_button(address, "", "Joined before", Ui.DIM, address)
	if listed_problem != "":
		Ui.hint(games_box, listed_problem)
	if shown.is_empty() and Settings.recent.is_empty():
		Ui.hint(games_box, "No games found on your network yet." if listener != null else "Another game on this PC is already listening for games.")


func _join_button(title: String, under: String, tag: String, tag_color: Color, address: String) -> void:
	var b := Ui.card(games_box, 1 if under != "" else 0, 54.0 if under != "" else 38.0)
	Ui.write_card(b, title, tag, tag_color, [under] if under != "" else [], true)
	b.tooltip_text = "Join %s" % address
	b.disabled = buttons[0].disabled
	b.pressed.connect(func():
		ip_edit.text = address
		_start_join())


## A line typed into a stand-alone server's window.
func _command(line: String) -> void:
	if world == null:
		return
	if line.to_lower() in ["stop", "quit", "exit"]:
		world.admin.note("The server was stopped")
		world.save_world()
		print("Saved. Stopping.")
		if console != null:
			console.wait_to_finish()
		get_tree().quit()
		return
	print(world.admin.command(line))


func _read_console() -> void:
	while true:
		var line: String = OS.read_string_from_stdin().strip_edges()
		# Nothing at all means there is no window to type into.
		if line == "":
			return
		typed_lock.lock()
		typed.append(line)
		typed_lock.unlock()
		if line.to_lower() in ["stop", "quit", "exit"]:
			return


func _start_solo() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_enter_world("", true)


## Host a game. A `dedicated` host is a server with nobody playing on it.
func _start_host(dedicated: bool = false) -> void:
	if max_players == 0:
		max_players = SERVER_PLAYERS if dedicated else HOSTED_PLAYERS
	var peer := ENetMultiplayerPeer.new()
	var port := test_port if test_port else PORT
	if test_port:
		peer.set_bind_ip("127.0.0.1")
	if peer.create_server(port, max_players if dedicated else max_players - 1) != OK:
		status.text = "Could not host. Is another game already hosting on this PC?"
		if dedicated or test_port:
			print(status.text)
			get_tree().quit(1)
		return
	# Every game talks to the server alone, so none is told of the others'
	# comings and goings: with a crowd that is a message to each about each.
	multiplayer.server_relay = false
	multiplayer.multiplayer_peer = peer
	# Let games on the network hear this one. The listening socket is given
	# up so that a second game on this PC can use it.
	if listener != null:
		listener.close()
		listener = null
	beacon = PacketPeerUDP.new()
	beacon.set_broadcast_enabled(true)
	beacon.set_dest_address("255.255.255.255", BEACON_PORT)
	beacon_timer = 0.0
	hosting = true
	_enter_world("%s:%d" % ["127.0.0.1" if test_port else _lan_address(), port], true, dedicated)
	# The scheduled runner uses a stop file. Its stdin can stay open forever,
	# so joining a blocking console reader would hang after saving.
	if dedicated and stop_file == "":
		print("Type help and press Enter to see what can be typed here; stop saves and ends the server.")
		console = Thread.new()
		console.start(_read_console)


func _start_join() -> void:
	var address: String = ip_edit.text.strip_edges()
	if password_edit.text != "" and password_edit.text.length() < 6:
		status.text = "A password needs at least six letters."
		return
	if address == "":
		address = "127.0.0.1"
	# "HOST:PORT" joins a world on another port than the usual one.
	var host: String = address
	var port: int = test_port if test_port else PORT
	if address.count(":") == 1:
		host = address.get_slice(":", 0)
		port = address.get_slice(":", 1).to_int()
	var peer := ENetMultiplayerPeer.new()
	if host == "" or port < 1 or port > 65535 or peer.create_client(host, port) != OK:
		status.text = "That address does not look right."
		return
	multiplayer.multiplayer_peer = peer
	joining = address
	status.text = "Connecting to %s..." % address
	_set_buttons_enabled(false)


func _on_connected() -> void:
	if test_port:
		print("TEST connected at %d ms. Loading world." % Time.get_ticks_msec())
	# Finish the handshake before synchronous island generation blocks
	# the next network poll. Otherwise the host can expire an unacked join.
	var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if transport != null:
		var limit := ceili(WorldScript.Balance.JOIN_SECONDS * 1000.0)
		transport.get_peer(1).set_timeout(0, limit, limit)
		transport.host.flush()
	# The world must exist before the server's first messages are read.
	Settings.remember(joining)
	_enter_world("", false)
	if test_port:
		print("TEST client world built at %d ms" % Time.get_ticks_msec())


func _on_connection_failed() -> void:
	if test_port:
		print("TEST connection failed at %d ms" % Time.get_ticks_msec())
		get_tree().quit(1)
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	status.text = "Could not connect. Check the address and that the host is running."
	_set_buttons_enabled(true)


func _on_server_lost() -> void:
	if test_port:
		print("TEST peer disconnected at %d ms" % Time.get_ticks_msec())
	_leave_world("The host ended the game.")


func _enter_world(host_address: String, hosting: bool, dedicated: bool = false) -> void:
	menu.visible = false
	Engine.max_fps = launch_fps
	# The self-tests are kept apart, in a script that adds them to the world.
	var wanted: bool = false
	for arg in OS.get_cmdline_user_args():
		wanted = wanted or arg.begins_with("--test-") or arg.begins_with("--screenshot=")
	world = load("res://src/world_tests.gd").new() if wanted else WorldScript.new()
	world.name = "World"
	var typed_name: String = name_edit.text.strip_edges()
	world.local_name = typed_name if typed_name != "" else "Player"
	world.host_address = host_address
	world.dedicated = dedicated
	_finish_horizon()
	world.far_surfaces = far_surfaces
	world.star_texture = star_texture
	world.password = password_edit.text
	world.account_mode = account_mode
	world.admitted.connect(_on_admitted)
	world.turned_away.connect(_on_turned_away)
	world.new_world = hosting and new_box.button_pressed
	new_box.button_pressed = false
	add_child(world)
	world.hud.leave.connect(func(quit_game: bool):
		_leave_world("")
		if quit_game:
			_quit_game())


## The server would not let this game in, and has said why.
func _on_turned_away(reason: String) -> void:
	_leave_world(reason)
	# A test has nobody to read the reason on the menu.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--test-") and arg != "--test-signin":
			get_tree().quit()


func _leave_world(reason: String) -> void:
	if world != null:
		world.queue_free()
		world = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	hosting = false
	if listener == null:
		_listen()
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


## One isolated offscreen draw exercises the actual mesh formats, vertex
## colors and shaders before a crowd arrives. Never render to the live camera.
func _warm_materials() -> void:
	const Mat := preload("res://src/materials.gd")
	var view := SubViewport.new()
	view.name = "MaterialWarmup"
	view.size = Vector2i(96, 64)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_DISABLED if Settings.reduce_gpu_load else get_viewport().msaa_3d
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2, 7)
	# Match the world features that select depth, normal and lighting variants.
	var environment := Environment.new()
	environment.fog_enabled = true
	environment.ssao_enabled = not Settings.reduce_gpu_load
	environment.ssil_enabled = not Settings.reduce_gpu_load
	environment.volumetric_fog_enabled = not Settings.reduce_gpu_load
	environment.glow_enabled = true
	camera.environment = environment
	view.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	sun.light_angular_distance = 0.0 if Settings.reduce_gpu_load else 0.62
	sun.directional_shadow_blend_splits = not Settings.reduce_gpu_load
	if Settings.reduce_gpu_load:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	view.add_child(sun)
	var scene := Node3D.new()
	view.add_child(scene)
	# Match terrain's indexed position/normal/color layout without constructing a tile.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in [Vector3(-2, 0, 0), Vector3(2, 0, 0), Vector3(0, 0, 2)]:
		surface.set_normal(Vector3.UP)
		surface.set_color(Color(0.1, 0, 0))
		surface.add_vertex(point)
	surface.index()
	Mat.add_mesh(scene, surface.commit(), Mat.shader("res://shaders/terrain.gdshader"), Vector3.ZERO)
	var tree := Mat.tree(0)
	Mat.add_mesh(scene, tree[0], Mat.living_bark(), Vector3(-2, 0, 0))
	Mat.add_mesh(scene, tree[1], Mat.foliage(), Vector3(-2, 0, 0))
	Mat.add_mesh(scene, Mat.box(Vector3.ONE), Mat.planks(), Vector3(2, 0.5, 0))
	# A colored MultiMesh uses a different pipeline from ordinary meshes.
	var grass := MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.use_colors = true
	grass.mesh = Landscape._tuft_mesh()
	grass.instance_count = 1
	grass.set_instance_transform(0, Transform3D.IDENTITY)
	grass.set_instance_color(0, Color.WHITE)
	var patch := MultiMeshInstance3D.new()
	patch.multimesh = grass
	patch.material_override = Mat.shader("res://shaders/grass.gdshader")
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.position = Vector3(1, 1, 0)
	scene.add_child(patch)
	Mat.add_mesh(scene, Mat.rock(0), Mat.shader("res://shaders/rock.gdshader"), Vector3(-1, 1, 0))
	Mat.add_mesh(scene, PlaneMesh.new(), Mat.shader("res://shaders/water.gdshader"), Vector3(0, 0, 1))
	var traveller := preload("res://src/remote_player.gd").new()
	traveller.setup(17, "", true, false, true)
	scene.add_child(traveller)
	var detailed := preload("res://src/remote_player.gd").new()
	detailed.setup(18, "", true)
	detailed.position.x = 1.5
	scene.add_child(detailed)
	await RenderingServer.frame_post_draw
	view.queue_free()
	if Settings.frozen:
		print("TEST material warmup: drawn at %d ms" % Time.get_ticks_msec())


func _build_menu() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.theme = Ui.theme()
	layer.add_child(menu)

	var coast := preload("res://src/title_coast.gd").new()
	menu.add_child(coast)
	var logo := VBoxContainer.new()
	logo.set_anchors_preset(Control.PRESET_TOP_LEFT)
	logo.anchor_right = 0.62
	logo.anchor_top = 0.088
	logo.anchor_bottom = 0.088
	logo.add_theme_constant_override("separation", 0)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(logo)
	var display := SystemFont.new()
	display.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "DejaVu Serif", "Times New Roman"])
	var wordmark := Label.new()
	wordmark.text = "Hollowmere"
	wordmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wordmark.add_theme_font_override("font", display)
	wordmark.add_theme_font_size_override("font_size", 102)
	wordmark.add_theme_color_override("font_color", Color("fff4dc"))
	wordmark.add_theme_color_override("font_shadow_color", Color("0b18378a"))
	wordmark.add_theme_constant_override("shadow_offset_y", 5)
	logo.add_child(wordmark)
	var line := Label.new()
	line.text = "   E M B E R S    &    M O O N S   "
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", 23)
	line.add_theme_color_override("font_color", Ui.ACCENT)
	logo.add_child(line)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.anchor_left = 0.56
	menu.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.panel_style(34.0))
	center.add_child(card)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(460.0, 0.0)
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)

	var title := Label.new()
	welcome = title
	title.text = "Welcome to Hollowmere"
	title.add_theme_font_override("font", display)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("fff4dc"))
	box.add_child(title)
	box.add_child(Ui.rule())
	box.add_child(_spacer(2.0))

	var card_box := box
	_build_sign_in(box)
	play_box = VBoxContainer.new()
	play_box.add_theme_constant_override("separation", 10)
	box.add_child(play_box)
	box = play_box
	var who := HBoxContainer.new()
	box.add_child(who)
	signed_label = Label.new()
	signed_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	signed_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	signed_label.add_theme_color_override("font_color", Color.WHITE)
	who.add_child(signed_label)
	var out := Ui.quiet(Button.new())
	out.text = "Sign out"
	out.pressed.connect(_sign_out)
	who.add_child(out)
	box.add_child(_spacer(2.0))

	Ui.heading(box, "Start a game")
	var play := HBoxContainer.new()
	play.add_theme_constant_override("separation", 10)
	box.add_child(play)
	var solo := Ui.primary(_button("Play alone", _start_solo))
	solo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.add_child(solo)
	var host := _button("Host for friends", _start_host)
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.add_child(host)
	new_box = CheckBox.new()
	new_box.text = "Start a new world (erases the saved one)"
	new_box.add_theme_font_size_override("font_size", 14)
	box.add_child(new_box)
	box.add_child(_spacer(4.0))

	Ui.heading(box, "Join a friend's game")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "Their address, e.g. 192.168.1.20"
	ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ip_edit)
	var count_button := _button("Check online", _check_address)
	count_button.tooltip_text = "Check the entered address, or leave it blank for the main server"
	row.add_child(count_button)
	var join := _button("Join", _start_join)
	join.custom_minimum_size = Vector2(90.0, 0.0)
	row.add_child(join)
	games_box = VBoxContainer.new()
	games_box.add_theme_constant_override("separation", 6)
	var worlds := ScrollContainer.new()
	worlds.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	worlds.follow_focus = true
	worlds.custom_minimum_size.y = 62.0
	box.add_child(worlds)
	games_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	worlds.add_child(games_box)
	games_box.minimum_size_changed.connect(func():
		worlds.custom_minimum_size.y = clampf(games_box.get_combined_minimum_size().y, 62.0, 188.0))

	box = card_box
	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", Ui.ACCENT)
	box.add_child(status)

	box.add_child(Ui.rule())
	settings = SettingsUi.new()
	layer.add_child(settings)
	settings.backdrop.color = Ui.INK
	var foot := HBoxContainer.new()
	box.add_child(foot)
	var gear := Ui.quiet(Button.new())
	gear.text = "Settings"
	gear.pressed.connect(settings.open)
	foot.add_child(gear)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	var leave := Ui.quiet(Button.new())
	leave.text = "Quit"
	leave.pressed.connect(_quit_game)
	foot.add_child(leave)
	_show_signed()


## The first thing the start screen asks: make an account, or log in.
func _build_sign_in(parent: VBoxContainer) -> void:
	sign_box = VBoxContainer.new()
	sign_box.add_theme_constant_override("separation", 10)
	parent.add_child(sign_box)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	sign_box.add_child(tabs)
	for pair in [["create", "Create account"], ["login", "Log in"]]:
		var tab := Button.new()
		tab.text = pair[1]
		tab.toggle_mode = true
		tab.custom_minimum_size = Vector2(0.0, 38.0)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_choose_sign.bind(pair[0]))
		tabs.add_child(tab)
		sign_tabs.append(tab)

	Ui.heading(sign_box, "Your name")
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "What others will see you as"
	name_edit.max_length = 20
	name_edit.text = Settings.last_name
	name_edit.text_submitted.connect(func(_t): password_edit.grab_focus())
	sign_box.add_child(name_edit)
	Ui.heading(sign_box, "Password")
	password_edit = LineEdit.new()
	password_edit.placeholder_text = "Six letters or more"
	password_edit.secret = true
	password_edit.max_length = 64
	password_edit.text_submitted.connect(func(_t):
		if confirm_edit.visible:
			confirm_edit.grab_focus()
		else:
			_sign_in())
	sign_box.add_child(password_edit)
	confirm_edit = LineEdit.new()
	confirm_edit.placeholder_text = "The same password again"
	confirm_edit.secret = true
	confirm_edit.max_length = 64
	confirm_edit.text_submitted.connect(func(_t): _sign_in())
	sign_box.add_child(confirm_edit)
	sign_button = Ui.primary(_button("Create account", _sign_in))
	sign_box.add_child(sign_button)
	var about := Ui.hint(sign_box, "Each world keeps its own accounts. Your account is made in the first world you play, with a BOING wallet if that world has BOING. After that, log in there with the same name and password. The password never leaves this PC and cannot be got back.", 460.0)
	about.add_theme_font_size_override("font_size", 13)
	_choose_sign("login" if Settings.last_name != "" else "create")
	_show_signed()


func _choose_sign(mode: String) -> void:
	sign_mode = mode
	for i in sign_tabs.size():
		sign_tabs[i].button_pressed = (i == 0) == (mode == "create")
	confirm_edit.visible = mode == "create"
	sign_button.text = "Create account" if mode == "create" else "Log in"
	if status != null:
		status.text = ""


## The name and password are checked as far as they can be here. Whether the
## name is free, or the password right, only a world can say: it says so
## when the player goes in, and the start screen comes back if not.
func _sign_in() -> void:
	var who: String = name_edit.text.strip_edges()
	var problem: String = AccountsScript.name_problem(who)
	if problem == "" and password_edit.text.length() < 6:
		problem = "A password needs at least six letters."
	elif problem == "" and sign_mode == "create" and confirm_edit.text != password_edit.text:
		problem = "The two passwords are not the same."
	status.text = problem
	if problem != "":
		return
	name_edit.text = who
	account_mode = sign_mode
	confirm_edit.text = ""
	Settings.last_name = who
	Settings.save_file()
	_show_signed()


func _sign_out() -> void:
	account_mode = ""
	password_edit.text = ""
	status.text = ""
	_choose_sign("login")
	_show_signed()


func _show_signed() -> void:
	sign_box.visible = account_mode == ""
	if play_box == null:
		return
	play_box.visible = account_mode != ""
	welcome.text = "Choose a world" if play_box.visible else "Welcome to Hollowmere"
	if account_mode == "create":
		signed_label.text = "New account: %s. It is made in the world you play now." % name_edit.text
	else:
		signed_label.text = "Logged in as %s" % name_edit.text


## A world let the player in: an account just made is one to log in to now.
func _on_admitted() -> void:
	if test_port and not hosting and "--active-test" in OS.get_cmdline_user_args():
		world.exercise_player()
	if not hosting and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		transport.get_peer(1).set_timeout(0, 0, 0)
	if test_port:
		print("TEST %s ready at %d ms" % ["host" if hosting else "client", Time.get_ticks_msec()])
	if account_mode == "create":
		account_mode = "login"
		sign_mode = "login"
		_show_signed()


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


# A menu check uses its own short-lived ENet connection to the normal game
# port. No login, scene RPCs, world download or HTTP tunnel is required.
const POPULATION := "HM/players/1"
var checking := false
var last_count := {}
var queried := {}


func _answer_count(id: int, request: PackedByteArray) -> void:
	if not hosting or world == null or request.size() != POPULATION.length() or request != POPULATION.to_ascii_buffer():
		return
	if queried.has(id) or world.peer_key.has(id):
		return
	queried[id] = true
	var reply := PackedByteArray()
	reply.resize(12)
	reply.encode_u32(0, NET_VERSION)
	reply.encode_u32(4, world.peer_key.size())
	reply.encode_u32(8, max_players)
	(multiplayer as SceneMultiplayer).send_bytes(reply,id)


func check_count(address: String) -> Dictionary:
	var host := address.get_slice(":",0)
	var port := address.get_slice(":",1).to_int() if address.count(":") == 1 else PORT
	if host.is_empty() or port < 1 or port > 65535:
		return {}
	var transport := ENetMultiplayerPeer.new()
	if transport.create_client(host,port) != OK:
		return {}
	# SceneMultiplayer would also resolve incoming world RPCs, even before
	# login. Read ENet directly and accept only the count reply from the host.
	# Godot 4 SceneMultiplayer.send_bytes prefixes NETWORK_COMMAND_RAW (3).
	# The pieces test exercises this framing against a real SceneMultiplayer.
	const RAW := 3
	var result := {}
	var deadline := Time.get_ticks_msec() + 4500
	var sent := false
	while result.is_empty() and Time.get_ticks_msec() < deadline:
		transport.poll()
		if transport.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
			break
		if not sent and transport.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			transport.set_target_peer(1)
			if transport.put_packet(PackedByteArray([RAW]) + POPULATION.to_ascii_buffer()) != OK:
				break
			sent = true
		while transport.get_available_packet_count() > 0:
			var sender := transport.get_packet_peer()
			var packet := transport.get_packet()
			if not sent or sender != 1 or packet.size() != 13 or packet[0] != RAW:
				continue
			var capacity := packet.decode_u32(9)
			var online := packet.decode_u32(5)
			if capacity > 0 and online <= capacity:
				result = {"version":packet.decode_u32(1),"players":online,"max":capacity}
				break
		await get_tree().process_frame
	transport.close()
	return result


func _check_address() -> void:
	if checking:
		return
	var address := ip_edit.text.strip_edges()
	if address == "":
		address = main_address
	checking = true
	status.text = "Checking " + address
	var result := await check_count(address)
	checking = false
	if not menu.visible or buttons[0].disabled:
		return
	if result.is_empty():
		status.text = "Count unavailable • the server may be busy or running an older build"
		return
	var detail := "%d of %d online" % [result.players,result.max]
	if address == main_address:
		last_count = {"detail":detail,"time":Time.get_ticks_msec(),"version":result.version}
		_fill_games()
	status.text = "%s • %s • %s" % [address,detail,"Compatible" if result.version == NET_VERSION else "Different game version"]


var scroll_wait := 0.0


func _pad_pointer(delta: float) -> void:
	if Settings.pad < 0 or Settings.frozen or not Settings.display.Gamepad or Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		return
	var move := Settings.stick(Settings.pad,JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
	var view := get_viewport()
	if move != Vector2.ZERO:
		var position := view.get_mouse_position() + move * 820 * delta
		view.warp_mouse(position.clamp(Vector2.ZERO,view.get_visible_rect().size-Vector2.ONE))
	scroll_wait -= delta
	var scroll := Input.get_joy_axis(Settings.pad,JOY_AXIS_RIGHT_Y)
	if absf(scroll) > 0.55 and scroll_wait <= 0:
		scroll_wait = 0.14
		_pad_click(MOUSE_BUTTON_WHEEL_UP if scroll < 0 else MOUSE_BUTTON_WHEEL_DOWN,true)


func _pad_click(button: MouseButton, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = get_viewport().get_mouse_position()
	mouse.global_position = mouse.position
	mouse.button_index = button
	mouse.pressed = pressed
	get_viewport().push_input(mouse,true)


func _input(event: InputEvent) -> void:
	if Settings.frozen or not Settings.display.Gamepad:
		return
	if event is InputEventJoypadMotion and absf(event.axis_value) > 0.25:
		Settings.pad = event.device
	if not event is InputEventJoypadButton:
		return
	Settings.pad = event.device
	var button: int = event.button_index
	var playing := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	get_viewport().set_input_as_handled()
	if not playing and button == JOY_BUTTON_A:
		_pad_click(MOUSE_BUTTON_LEFT,event.pressed)
	elif playing and button in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		_pad_click(MOUSE_BUTTON_RIGHT if button == JOY_BUTTON_LEFT_SHOULDER else MOUSE_BUTTON_LEFT,event.pressed)
	elif playing or button in [JOY_BUTTON_B,JOY_BUTTON_START]:
		var code := Settings.pad_key(button) if playing else KEY_ESCAPE
		if code != 0:
			var key := InputEventKey.new()
			key.physical_keycode = code
			key.keycode = code
			key.pressed = event.pressed
			get_viewport().push_input(key,true)
