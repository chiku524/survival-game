extends Node
## `--test-accounts`: joins a server that keeps accounts as several players
## in turn, each a stand-in with a connection of its own, and prints what
## came of it. `--test-accounts-again` is run after the server has been
## stopped and started, to see that it still knows the name.

const StandIn := preload("res://src/stand_in.gd")
const TerrainScript := preload("res://src/terrain.gd")

var port := 0
var again := false
## `--test-admin`: try what whoever runs a world can type.
var admin := false
## Where the server keeps its world, to read its log.
var save := ""
var land
var made := 0


func _ready() -> void:
	land = TerrainScript.new()
	_run()


## Have the server do what would be typed into its window, and wait a moment.
func _order(by: Node, line: String) -> String:
	by.noted = ""
	by.srv_do.rpc_id(1, "test_command", line)
	await get_tree().create_timer(0.6).timeout
	return by.noted


func _run_admin() -> void:
	var ann = await _join("Ann", "ann-pass-1")
	var bea = await _join("Bea of the Hill", "bea-pass-1")
	await _order(ann, "say The server stops soon")
	var kicked: String = await _order(ann, "kick bea of the hill for a test")
	await get_tree().create_timer(1.0).timeout
	var back = await _join("Bea of the Hill", "bea-pass-1")
	print("TEST kick: told='%s' answer='%s' reason='%s' back=%s" % [bea.told, kicked.left(27), bea.away, back.inside])

	await _order(ann, "ban Bea of the Hill breaking in")
	await get_tree().create_timer(1.5).timeout
	var barred = await _join("Bea of the Hill", "bea-pass-1")
	# A new name from the same address is kept out as well.
	var other = await _join("Cay", "cay-pass-1")
	var list: String = await _order(ann, "bans")
	await _order(ann, "unban Bea of the Hill")
	var forgiven = await _join("Bea of the Hill", "bea-pass-1")
	print("TEST ban: put_out='%s' barred='%s' other_name='%s' list='%s' forgiven=%s" % [back.away, barred.away, other.away.left(14), list, forgiven.inside])

	_leave(forgiven)
	await get_tree().create_timer(1.0).timeout
	var short: String = await _order(ann, "password Bea of the Hill abc")
	var given: String = await _order(ann, "password Bea of the Hill a-new-pass")
	var old = await _join("Bea of the Hill", "bea-pass-1")
	var new = await _join("Bea of the Hill", "a-new-pass")
	var log: String = FileAccess.get_file_as_string(save + ".log")
	print("TEST password: short='%s' given='%s' old='%s' new=%s" % [short.left(16), given.left(34), old.away.left(14), new.inside])
	print("TEST log: lines=%d joined=%s kicked=%s banned=%s unbanned=%s said=%s wrong_password=%s new_password=%s" % [log.split("\n", false).size(), log.contains("Ann joined from 127.0.0.1"), log.contains("Kicked Bea of the Hill: for a test"), log.contains("Banned Bea of the Hill: breaking in"), log.contains("Unbanned Bea of the Hill"), log.contains("Said to everyone: The server stops soon"), log.contains("Wrong password for Bea of the Hill from 127.0.0.1"), log.contains("Gave Bea of the Hill a new password")])
	get_tree().quit()


func _run() -> void:
	if admin:
		_run_admin()
		return
	if again:
		var back = await _join("ROBIN", "first-pass")
		_leave(back)
		await get_tree().create_timer(1.0).timeout
		var thief = await _join("Robin", "not-the-pass")
		print("TEST accounts again: back=%s wood=%d thief='%s'" % [back.inside, back.carried.get("Wood", 0), thief.away.left(14)])
		get_tree().quit()
		return
	# A new name, with a password, is let in and is given something to carry.
	var first = await _join("Robin", "first-pass")
	first.srv_do.rpc_id(1, "test_set", {"Wood": 7})
	await get_tree().create_timer(0.5).timeout
	# While Robin is in, nobody else can be Robin, even with the password.
	var twin = await _join("Robin", "first-pass")
	_leave(first)
	await get_tree().create_timer(1.0).timeout
	var wrong = await _join("Robin", "second-guess")
	# Small and capital letters are one name.
	var back = await _join("robin", "first-pass")
	var short = await _join("Ro", "first-pass")
	var silent = await _join("Wren", "")
	print("TEST accounts: new=%s twin='%s' wrong='%s' back=%s wood=%d short='%s' no_password='%s'" % [first.inside, twin.away.left(24), wrong.away.left(14), back.inside, back.carried.get("Wood", 0), short.away.left(12), silent.away.left(25)])
	# Eight wrong passwords shut the name for a while, even to the right one.
	_leave(back)
	await get_tree().create_timer(1.0).timeout
	for n in 8:
		await _join("Robin", "guess-%d" % n)
	var shut = await _join("Robin", "first-pass")
	print("TEST guessing: after_eight='%s'" % shut.away.left(24))
	get_tree().quit()


## Join as one more player and wait to be let in or turned away.
func _join(player_name: String, password: String) -> Node:
	made += 1
	var holder := Node.new()
	holder.name = "S%d" % made
	add_child(holder)
	var main := Node.new()
	main.name = "Main"
	holder.add_child(main)
	var api := SceneMultiplayer.new()
	get_tree().set_multiplayer(api, holder.get_path())
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", port)
	api.multiplayer_peer = peer
	var bot = StandIn.new()
	bot.name = "World"
	bot.number = made
	bot.land = land
	bot.together = true
	bot.called = player_name
	bot.password = password
	main.add_child(bot)
	api.connected_to_server.connect(bot.begin)
	for wait in 100:
		if bot.inside or bot.away != "":
			break
		await get_tree().create_timer(0.1).timeout
	return bot


func _leave(bot: Node) -> void:
	bot.joined = false
	bot.multiplayer.multiplayer_peer.close()
