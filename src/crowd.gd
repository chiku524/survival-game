extends Node
## A crowd of stand-in players, all run from this one program, to find out
## how many players a server can hold. Started with `--crowd=N --join=ADDRESS`.
##
## Each stand-in has its own connection to the server and its own corner of
## the scene tree, so the server cannot tell it from a game on another PC.

const StandIn := preload("res://src/stand_in.gd")
const TerrainScript := preload("res://src/terrain.gd")

## How many join each second, so they do not all arrive in one instant.
const JOINS_PER_SECOND := 20.0
const REPORT_SECONDS := 5.0

var address := "127.0.0.1"
var port := 0
var count := 0
## Start everyone in the first town, the hardest case for the server.
var together := false
## Exercise normal server-assigned spawns without --crowd-start.
var assigned := false
## Leave after this long, or stay for good at 0.
var seconds := 0.0
## What every stand-in answers a world that keeps accounts with.
var password := ""

var land
var bots: Array = []
var make_wait := 0.0
var report_wait := REPORT_SECONDS
var clock := 0.0
var heard_before := 0
var load_duel := false


func _ready() -> void:
	# Heights only; the island itself is never built.
	load_duel = address == "127.0.0.1" and count == 99 and "--test-load-duel" in OS.get_cmdline_user_args() and Array(OS.get_cmdline_user_args()).any(func(arg): return arg.begins_with("--test-port="))
	if load_duel:
		_run_duel()
	land = TerrainScript.new()
	add_child(land)
	print("CROWD: %d stand-ins joining %s" % [count, address])


func _process(delta: float) -> void:
	clock += delta
	make_wait -= delta
	while bots.size() < count and make_wait <= 0.0:
		make_wait += 1.0 / JOINS_PER_SECOND
		_make()

	report_wait -= delta
	if report_wait <= 0.0:
		report_wait = REPORT_SECONDS
		_report()
	if seconds > 0.0 and clock >= seconds:
		_report()
		print("CROWD: done")
		get_tree().quit()


func _make() -> void:
	var holder := Node.new()
	holder.name = "S%d" % (bots.size() + 1)
	add_child(holder)
	var main := Node.new()
	main.name = "Main"
	holder.add_child(main)

	# A connection of its own. To the server this stand-in's world is at
	# Main/World, the same place a real game keeps it.
	var api := SceneMultiplayer.new()
	get_tree().set_multiplayer(api, holder.get_path())
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		push_warning("A stand-in could not start a connection")
	api.multiplayer_peer = peer

	var bot = StandIn.new()
	bot.name = "World"
	bot.number = bots.size() + 1
	bot.duelist = load_duel and bot.number <= 2
	bot.land = land
	bot.together = together
	bot.assigned = assigned
	bot.password = password
	main.add_child(bot)
	api.connected_to_server.connect(bot.begin)
	api.server_disconnected.connect(func(): bot.joined = false)
	api.connection_failed.connect(func(): bot.joined = false)
	bots.append(bot)


func _run_duel() -> void:
	while bots.size() < count or not bots[0].duel_ready or not bots[1].duel_ready:
		await get_tree().create_timer(0.2).timeout
	var a = bots[0]
	var b = bots[1]
	var target: int = b.multiplayer.get_unique_id()
	await get_tree().create_timer(1.0).timeout
	var initial: float = b.duel_health
	a.srv_do.rpc_id(1, "hold", "Copper Sword")
	# Same-frame duplicate must be rejected by the swing cooldown.
	a.srv_do.rpc_id(1, "hit", target)
	a.srv_do.rpc_id(1, "hit", target)
	await get_tree().create_timer(1.3).timeout
	var direct: float = initial - b.duel_health
	var clean: bool = b.duel_hits.size() == 1 and b.duel_hits[0][0] == "Stand-in 1 hits you" and not b.duel_hits[0][1] and b.duel_hits[0][2] and direct > 20.0
	b.srv_do.rpc_id(1, "block", true)
	await get_tree().create_timer(0.6).timeout
	var before: float = b.duel_health
	a.srv_do.rpc_id(1, "hit", target)
	await get_tree().create_timer(1.2).timeout
	var guard: float = before - b.duel_health
	var blocked: bool = b.duel_hits.size() == 2 and b.duel_hits[1][0] == "Stand-in 1 hits you" and b.duel_hits[1][1] and not b.duel_hits[1][2] and guard > 0 and guard < direct
	b.srv_do.rpc_id(1, "block", false)
	b.goal.x += 5.0
	await get_tree().create_timer(2.5).timeout
	var distance: float = a.here.distance_to(b.here)
	a.srv_do.rpc_id(1, "hit", target)
	await get_tree().create_timer(0.9).timeout
	var missed: bool = distance > 6.5 and b.duel_hits.size() == 2 and b.duel_corrections == 0 and a.duel_corrections == 0
	before = b.duel_health
	a.srv_do.rpc_id(1, "shoot", (b.here + Vector3.UP - (a.here + Vector3.UP * 1.55)).normalized())
	await get_tree().create_timer(1.4).timeout
	var arrow: float = before - b.duel_health
	var ranged: bool = b.duel_hits.size() == 3 and b.duel_hits[2][0] == "Stand-in 1's arrow hits you" and arrow > 10 and a.carried.get("Arrow", 0) == 2
	print("DUEL direct=%.1f guard=%.1f distance=%.1f arrow=%.1f hits=%s" % [direct, guard, distance, arrow, b.duel_hits])
	print("DUEL cooldown=%s block=%s moving_miss=%s ranged=%s" % [clean, blocked, missed, ranged])
	a.duelist = false
	b.duelist = false


func _report() -> void:
	var joined := 0
	var heard := 0
	var minimum := 0
	for bot in bots:
		if bot.joined:
			minimum = bot.needs_received if joined == 0 else mini(minimum, bot.needs_received)
			joined += 1
		heard += bot.heard
	var each: float = float(heard - heard_before) / REPORT_SECONDS / maxf(joined, 1.0)
	heard_before = heard
	print("CROWD: joined=%d of %d  each hears of %.0f others a second  at %d frames a second  needs_min=%d" % [joined, count, each, Engine.get_frames_per_second(), minimum])
