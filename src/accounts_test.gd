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


func _exit_tree() -> void:
	# This terrain is sampled for heights and never added to the scene tree.
	land.free()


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

	# Somebody stopped from talking, and a word between two players.
	var hushed: String = await _order(ann, "silence bea of the hill for shouting")
	forgiven.noted = ""
	ann.said = []
	forgiven.srv_do.rpc_id(1, "say", [2, "Can anyone hear"])
	await get_tree().create_timer(0.5).timeout
	var refused: String = forgiven.noted
	forgiven.srv_do.rpc_id(1, "tell", "Ann hello")
	await get_tree().create_timer(0.5).timeout
	var heard_hushed: Array = ann.said.duplicate()
	var who: String = await _order(ann, "silenced")
	var freed: String = await _order(ann, "unsilence Bea of the Hill")
	forgiven.srv_do.rpc_id(1, "say", [2, "Free again"])
	await get_tree().create_timer(0.5).timeout
	var heard_free: Array = ann.said.duplicate()
	ann.srv_do.rpc_id(1, "tell", "bea of the hill a word")
	await get_tree().create_timer(0.5).timeout
	print("TEST silence: '%s'; told '%s'; heard %s; list '%s'; '%s'; then heard %s" % [hushed.left(40), refused, heard_hushed, who, freed, heard_free])
	print("TEST tell: she heard %s and Ann saw %s" % [forgiven.said, ann.said])

	# A word struck out, by whoever runs the world.
	var struck: String = await _order(ann, "filter Plum")
	var too_short: String = await _order(ann, "filter x")
	ann.said = []
	forgiven.srv_do.rpc_id(1, "say", [2, "Plum pudding, plums, PLUM!"])
	await get_tree().create_timer(0.5).timeout
	var starred: Array = ann.said.duplicate()
	var listed: String = await _order(ann, "filter")
	await _order(ann, "unfilter plum")
	forgiven.srv_do.rpc_id(1, "say", [2, "A plum"])
	await get_tree().create_timer(0.5).timeout
	print("TEST filter: '%s'; one letter '%s'; heard %s; list '%s'; taken off, heard %s" % [struck.left(22), too_short, starred, listed.left(48), ann.said])
	# Somebody who comes in is given what was lately said to the world.
	var dee = await _join("Dee", "dee-pass-1")
	await get_tree().create_timer(0.5).timeout
	var caught_up: Array = dee.said.duplicate()
	# And somebody who has gone can still be muted by name.
	_leave(dee)
	await get_tree().create_timer(1.0).timeout
	ann.noted = ""
	ann.srv_do.rpc_id(1, "mute", "dee")
	await get_tree().create_timer(0.5).timeout
	var muted_away: String = ann.noted
	dee = await _join("Dee", "dee-pass-1")
	ann.said = []
	dee.srv_do.rpc_id(1, "say", [2, "Can Ann hear Dee"])
	await get_tree().create_timer(0.5).timeout
	print("TEST caught up: a newcomer was given %s; muted while away '%s'; back, Ann heard %s and Bea heard %s" % [caught_up, muted_away.left(30), ann.said, forgiven.said])
	print("TEST coins: '%s'" % await _order(ann, "coins"))
	# A party has a leader, who alone can put somebody out.
	var steps: Array = [[ann, "party_ask", "Bea of the Hill"], [forgiven, "party_join", null], [ann, "party_ask", "Dee"], [dee, "party_join", null], [dee, "party_out", "Bea of the Hill"]]
	for step in steps:
		step[0].srv_do.rpc_id(1, step[1], step[2])
		await get_tree().create_timer(0.4).timeout
	var not_leader: String = dee.noted
	ann.srv_do.rpc_id(1, "party_leave", null)
	await get_tree().create_timer(0.4).timeout
	var next_leads: String = forgiven.noted
	forgiven.srv_do.rpc_id(1, "party_out", "dee")
	await get_tree().create_timer(0.4).timeout
	print("TEST leader: a member '%s'; the leader gone '%s'; put out '%s' and '%s'" % [not_leader, next_leads, dee.noted, forgiven.noted])
	# What somebody said to the world can be reported.
	forgiven.srv_do.rpc_id(1, "say", [2, "Ann is a turnip"])
	await get_tree().create_timer(0.4).timeout
	var told_off: Array = []
	for wanted in ["bea of the hill", "bea of the hill", "ann", "nobody at all"]:
		ann.noted = ""
		ann.srv_do.rpc_id(1, "report_sign", wanted)
		await get_tree().create_timer(0.4).timeout
		told_off.append(ann.noted.left(46))
	print("TEST talk reported: %s; listed '%s'" % [told_off, (await _order(ann, "reports")).right(60)])
	# Friends are told when one goes and comes back.
	forgiven.srv_do.rpc_id(1, "friend_ask", "Dee")
	await get_tree().create_timer(0.4).timeout
	dee.srv_do.rpc_id(1, "friend_ask", "Bea of the Hill")
	await get_tree().create_timer(0.4).timeout
	var befriended: String = forgiven.noted
	ann.noted = ""
	_leave(dee)
	await get_tree().create_timer(1.0).timeout
	var went: String = forgiven.noted
	dee = await _join("Dee", "dee-pass-1")
	await get_tree().create_timer(0.5).timeout
	print("TEST passing: '%s'; gone '%s'; back '%s'; Ann, no friend, was told '%s'" % [befriended, went, forgiven.noted, ann.noted])
	_leave(dee)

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
	# The server takes requests only once it knows where a player stands, which
	# can be a moment after they are let in: ask until the wood is there.
	for attempt in 20:
		first.srv_do.rpc_id(1, "test_set", {"Wood": 7})
		await get_tree().create_timer(0.5).timeout
		if first.carried.get("Wood", 0) == 7:
			break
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
	# Robin changes the password: the old one must be known, and afterwards
	# only the new one joins. Then it is put back for the rest of the test.
	var refused: String = await _repass(back, "not-the-old", "second-pass")
	var changed: String = await _repass(back, "first-pass", "second-pass")
	_leave(back)
	await get_tree().create_timer(1.0).timeout
	var stale = await _join("Robin", "first-pass")
	back = await _join("Robin", "second-pass")
	var restored: String = await _repass(back, "second-pass", "first-pass")
	print("TEST changed: wrong old '%s'; right old '%s'; then the old one '%s' and the new one in=%s; put back '%s'" % [refused.left(36), changed.left(24), stale.away.left(14), back.inside, restored.left(24)])
	# A game that connects and says nothing is dropped.
	print("TEST silent: %s" % [await _silent()])
	# Eight wrong passwords shut the name for a while, even to the right one.
	_leave(back)
	await get_tree().create_timer(1.0).timeout
	for n in 8:
		await _join("Robin", "guess-%d" % n)
	var shut = await _join("Robin", "first-pass")
	print("TEST guessing: after_eight='%s'" % shut.away.left(24))
	get_tree().quit()


## Have a player who is in change their password, and say what they are told.
func _repass(bot: Node, old: String, new: String) -> String:
	bot.noted = ""
	bot.repass_words = [old, new]
	bot.srv_repass_ask.rpc_id(1)
	for wait in 100:
		if bot.noted != "":
			break
		await get_tree().create_timer(0.1).timeout
	return bot.noted


## Connect and never say who we are: [connected at first, still connected
## after the server's wait is over].
func _silent() -> Array:
	# Keep the RPC receiver used by every client, but never call begin().
	# A silent connection can still hear broadcasts before admission.
	var bot := _connection("", "")
	var peer := bot.multiplayer.multiplayer_peer
	for wait in 30:
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			break
		await get_tree().create_timer(0.1).timeout
	var was: bool = peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
	await get_tree().create_timer(8.0).timeout
	return [was, peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED]


func _connection(player_name: String, password: String) -> Node:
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
	return bot


## Join as one more player and wait to be let in or turned away.
func _join(player_name: String, password: String) -> Node:
	var bot = _connection(player_name, password)
	bot.multiplayer.connected_to_server.connect(bot.begin)
	for wait in 100:
		if bot.inside or bot.away != "":
			break
		await get_tree().create_timer(0.1).timeout
	return bot


func _leave(bot: Node) -> void:
	bot.joined = false
	bot.multiplayer.multiplayer_peer.close()
