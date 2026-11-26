extends Node
## `--test-accounts`: joins a server that keeps accounts as several players
## in turn, each a stand-in with a connection of its own, and prints what
## came of it. `--test-accounts-again` is run after the server has been
## stopped and started, to see that it still knows the name.

const StandIn := preload("res://src/stand_in.gd")
const TerrainScript := preload("res://src/terrain.gd")

var port := 0
var again := false
var land
var made := 0


func _ready() -> void:
	land = TerrainScript.new()
	_run()


func _run() -> void:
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
