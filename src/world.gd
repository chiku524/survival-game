extends Node3D
## The game world: sky, island, resources, creatures, players, buildings, HUD.
##
## Multiplayer model: one game is the server (a player hosting, or a server
## running on its own). Every game builds the same island from the same seeds,
## so only changes are sent:
##   - each player sends their own position to everyone else
##   - everything else a player does is a request to the server, which decides
##     and tells whoever needs to know
##   - the server holds every character (what they carry, their health and
##     other needs, where they wake up), moves the creatures, and runs the clock
##   - the server saves the world and every character to a file
## Solo play uses the same code with nobody else connected.

const Balance := preload("res://src/balance.gd")
const Mat := preload("res://src/materials.gd")
const TerrainScript := preload("res://src/terrain.gd")
const PlayerScript := preload("res://src/player.gd")
const RemotePlayerScript := preload("res://src/remote_player.gd")
const ResourceScript := preload("res://src/resource_node.gd")
const FieldScript := preload("res://src/field.gd")
const AccountsScript := preload("res://src/accounts.gd")
const SavingScript := preload("res://src/saving.gd")
const AdminScript := preload("res://src/admin.gd")
const SocialScript := preload("res://src/social.gd")
const MarketScript := preload("res://src/market.gd")
const BoingScript := preload("res://src/boing.gd")
const Wear := preload("res://src/wear.gd")
const CreatureScript := preload("res://src/creature.gd")
const HudScript := preload("res://src/hud.gd")
const StructureScript := preload("res://src/structure.gd")
const Gear := preload("res://src/equipment.gd")
const Items := preload("res://src/items.gd")
const Skills := preload("res://src/skills.gd")
const BagScript := preload("res://src/bag.gd")
const TownScript := preload("res://src/town.gd")
const PlaceScript := preload("res://src/place.gd")
const Chart := preload("res://src/chart.gd")
const RaftScript := preload("res://src/raft.gd")
const CivScript := preload("res://src/civs.gd")
const BannerScript := preload("res://src/banner.gd")
const Jobs := preload("res://src/jobs.gd")
const CombatScript := preload("res://src/combat.gd")
const Settings := preload("res://src/settings.gd")
const AmbienceScript := preload("res://src/ambience.gd")
const MusicScript := preload("res://src/music.gd")
const Sounds := preload("res://src/sounds.gd")
const Realms := preload("res://src/realms.gd")
const VoyageScript := preload("res://src/voyage.gd")

## Real seconds for one full in-game day.
const DAY_LENGTH := Balance.DAY_LENGTH
## How many deer, boars, and wolves live on the island.
const CREATURE_COUNTS := Balance.CREATURE_COUNTS
const MAX_HARVEST_DISTANCE := 8.0
const MAX_ATTACK_DISTANCE := 7.5
const MAX_BUILD_DISTANCE := 11.0
const MAX_FEED_DISTANCE := 7.5
const CREATURE_SYNC_INTERVAL := 0.1
const CREATURES_PER_MESSAGE := 24
## Numbers sent for each animal: which one, where, which way, gait, health.
const CREATURE_FLOATS := 7
## A game is only told of the players and animals this near its own player.
const PLAYER_VIEW := 200.0
const CREATURE_VIEW := 130.0
const PLAYER_SYNC_INTERVAL := 0.066
## Beyond this they are too small to see moving, and are sent only one time
## in every FAR_EVERY.
const NEAR_VIEW := 70.0
const FAR_EVERY := 4
## More batches than two smooth out the cost of a crowded spawn. Leave
## enough room below 60 Hz for the send timers to absorb frame jitter.
const PLAYER_BATCHES := 3
const CREATURE_BATCHES := 4
const PLAYERS_PER_MESSAGE := 40
## Members of a civilization are told where the others are this often,
## however far apart, for the map.
const FRIEND_SYNC_INTERVAL := 2.0
## A player or animal not heard of for this long has gone out of view.
const STALE_MS := 1200
## Wild animals with no player within about this far stand still and wait.
const WAKE_INTERVAL := 0.25
const TIME_SYNC_INTERVAL := 5.0
const NEEDS_SYNC_INTERVAL := 0.2
## A dedicated world checks town discovery and sends needs for one
## group every two physics steps, while survival still ticks every step.
const NEEDS_GROUPS := 6
## The most a player out of breath can keep up: a little over what sprinting
## in the bursts their breath allows comes to.
const WINDED_SPEED := 6.2
## How much height, in metres, a player may gain faster than a slope could be
## walked, and how quickly that comes back. A jump is 0.84 m.
const CLIMB_MOST := 1.8
const CLIMB_RATE := 1.5
const DEFAULT_SAVE := "user://world.sav"
## How long a dead player's bag lies there before it rots away.
const BAG_SECONDS := Balance.BAG_SECONDS
## How much weight a chest holds, and a bank box.
const CHEST_LIMIT := Balance.CHEST_LIMIT
const BANK_LIMIT := Balance.BANK_LIMIT
## Market towns: a name, roughly where as a step from the starting point,
## and the region each must be in.
## New characters begin in one of the towns of the first region, in turn.
const TOWNS := [
	["Southport", Vector2(28.0, -6.0), 1], ["Redgate", Vector2(-160.0, -740.0), 3], ["Moorhold", Vector2(440.0, -980.0), 4],
	["Oakhollow", Vector2(-300.0, -330.0), 2], ["Westmere", Vector2(-190.0, 30.0), 1], ["Eastwick", Vector2(185.0, 55.0), 1],
	["Fernway", Vector2(380.0, -250.0), 2], ["Rustford", Vector2(520.0, -560.0), 3], ["Highwatch", Vector2(-100.0, -1400.0), 5],
]
## The share of a sale the exchange keeps.
const EXCHANGE_FEE := Balance.EXCHANGE_FEE
const MAX_OFFERS := Balance.MAX_OFFERS
## Trees and rocks are not drawn beyond this distance.
const RESOURCE_VIEW_DISTANCE := 250.0
## Trees, rocks, and bushes are made for the pieces of the map this many
## pieces around the player. The server tells a game what is left of those
## in a slightly wider ring, so a game is never ahead of what it has heard.
const GROW_REACH := 4
const WATCH_REACH := 5
const WATCH_INTERVAL := 0.5
## Players are sorted into squares this wide so that finding who is near a
## place does not mean asking everybody.
const NEAR_CELL := 64.0
## How far off a swing or an arrow is told to other games.
const EVENT_VIEW := 120.0
## Server: which siege engines are held and by whom, each way round; when
## each was last told of, complained about, and may next be worked; and the
## stones in the air.
var hauled := {}
var hauls := {}
var engine_told := {}
var engine_said := {}
var engine_next := {}
var boulders: Array = []
## How many players this game has seen fall.
var fallen := 0
## Server: where the last blow on each player came from, and when, so that
## one who is killed falls away from it.
var struck := {}
## Server: when each player was last told their rod holds them back.
var rod_told := {}
## How much colder the last two regions are than anywhere else.
const REGION_COLD := Balance.REGION_COLD

## Set by the menu before the world enters the scene.
var local_name := "Player"
var host_address := ""

var time_of_day := 8.0
var day := 1
var events := preload("res://src/island_events.gd").new()
var moonfall_claimed := -1
var moonfall_shown := -1
var moonfall_hollows: Array = []
var vaults: Array = []
const Expedition := preload("res://src/expedition.gd")
var atlas: Expedition
# New gear and dishes can appear in inventories and exchange offers.
const NET_VERSION := 52
const Ascension := preload("res://src/ascension.gd")
var peer_versions := {}
## The day the weathering on show was reckoned for.
var weather_day := -1
## How many pieces a player may build outside claimed land at Building level 1.
var wild_room: int = Balance.WILD_PIECES
var spawn := Vector3.ZERO
var terrain
var player
var hud
## Where everything that can be gathered stands; see field.gd.
var field
## What is left of each tree, rock, or bush that is not whole, by its id.
## The server knows them all; other games know those near their player.
var stocks := {}
## The trees, rocks, and bushes made in this game: each by its id, and the
## list for each piece of the map that has been made.
var nodes := {}
var grown := {}
var retiring_cells: Array = []
var grow_center := Vector2i.MAX
var grow_order := TerrainScript._nearest_first(GROW_REACH)
var grow_cursor := 0
var growing := {}
## Server: which pieces each game is told about, the games told about each
## piece, and the piece each player was in when that was last worked out.
var watching := {}
var watchers := {}
var watch_at := {}
var watch_timer := 0.0
## Server: players and animals sorted into squares, and where fires burn.
var near_cells := {}
var wildlife_candidates := {}
var grid_players: Array = []
var grid_cells: Array[Vector2i] = []
var grid_reuses := 0
var grid_frame := -1
var catching_up := false
# Dedicated servers only. Do not change the local player's input/physics
# clock or an explicit non-default tick rate.
var crowd_physics := false
var herd_cells := {}
var fires := {}
## The towns new characters begin in, as places in `towns`.
var starters: Array = []
var myths := preload("res://src/myth_hunt.gd").new()
var creatures: Array = []
## Includes pets waiting for offline owners. Updated on restore and ownership changes.
var tame_animals := {}
## Other players' avatars, by network id.
var remote_players := {}
## What each player has in their hand, by network id, for everyone to see.
var shown := {}
var outfits := {}
var player_names := {}
## Server only: seconds until each used-up resource comes back, by resource id.
var regrow := {}
## Everything players have built, by structure id.
var structures := {}
## Grid slots already built on, so pieces cannot be stacked in one place.
var occupied := {}
var next_structure_id := 1

var sun: DirectionalLight3D
var look_walk := false
## How thick the air is on a clear day.
const HAZE := 0.00165
const MIST := 0.0015
var moon: DirectionalLight3D
var env: Environment
var reduced_rendering := false
var applied_graphics := -1
var shadow_reach := 150.0
var original_fps := 0
var far_surfaces: Array = []
var star_texture: ImageTexture
var applied_limit := -1
var draw_begin_us := 0
var pressure_window_ms := 0
var draw_busy_us := 0
var slow_draws := 0
var severe_draws := 0
var recovery_until_ms := 0
var severe_until_ms := 0
var recovery_frames := 0
var original_msaa: Viewport.MSAA
var original_scale := 1.0
var sky_mat: ProceduralSkyMaterial
var cloud_mat: ShaderMaterial
var rng := RandomNumberGenerator.new()
## Server only: picks where animals come back, separate from the shared `rng`.
var live_rng := RandomNumberGenerator.new()
var creature_timer := 0.0
var player_timer := 0.0
var player_ticks := 0
var player_batch := 0
var creature_batch := 0
var wake_timer := 0.0
var creature_ticks := 0
var friend_timer := 0.0
## Where the others this player is shown on the map are: id to place. They
## are of the player's civilization (1), friends (2), or of the party (4):
## `friend_kinds` has those added up for each.
var friends := {}
var friend_kinds := {}
## Server: who was last sent somebody to show, so they can be told of nobody.
var friend_sent := {}
## Server: friends and parties.
var social
## The exchange, bank boxes, chests, and trades, on the server (market.gd).
var market
var commons := preload("res://src/commons.gd").new()
var homes := preload("res://src/settlement.gd").new()
## Star skiffs and the moons they fly to (voyage.gd).
var voyage
var clouds_node: MeshInstance3D
## The Rime Moon's lights in the sky, which show by night.
var aurora: Node3D
var aurora_mat: StandardMaterial3D
## BOING wallets linked at the bank (boing.gd).
var boing
var time_timer := 0.0
## Decided by the server; `rain_amount` eases towards it on every game.
var raining := false
var rain_amount := 0.0
var weather_timer := 0.0
var rain: GPUParticles3D
## Tests only: every chance of a rare find comes off.
var force_rare := false
## Where wolves and bears den, and the tracks that lead to them and to the
## herds: the same in every game, since they come from where animals begin.
var dens: Array = []
var tracks: Array = []
var print_textures := {}
## What the sky is doing, decided by the server: clear, rain, a storm, or
## fog. What falls is snow where snow lies (see `snow_line`).
const W_CLEAR := 0
const W_RAIN := 1
const W_STORM := 2
const W_FOG := 3
var weather := 0:
	set(value):
		weather = value
		raining = value == W_RAIN or value == W_STORM
var storm_amount := 0.0
var fog_amount := 0.0
var snow: GPUParticles3D
var rain_fall: ParticleProcessMaterial
## This game only: how far it is snowing, not raining, where the player is,
## and the snow line the ground is drawn with.
var snow_here := 0.0
var snow_shown := 5.0
var flash := 0.0
var thunder_timer := 8.0
var douse_timer := 0.0
## Set by `--season=` and by tests: the season whatever the day.
var season_fixed := -1
var ambience
## Now and then a piece of music (music.gd); none on a server.
var music

## Set by the menu: throw away the saved world and start again.
var new_world := false
## Set by the menu: a server with nobody playing on it.
var dedicated := false
var is_host := false
## True for command-line test runs, which do not save unless told where.
var testing := false
## Server: let clients run the command-line self-tests against this world.
var allow_tests := false
## Motes of light adrift round the player, and what they are drawn with.
var motes: GPUParticles3D
var leaf_fall: GPUParticles3D
var fall_season := -1
const NO_WALKER := Vector4(0,-1000,0,0)

func _field_contacts() -> void:
	var local := NO_WALKER
	var friend := NO_WALKER
	if player != null:
		var at: Vector3 = player.global_position
		local = Vector4(at.x, at.y, at.z, clampf(Vector2(player.velocity.x, player.velocity.z).length() / 3.0, 0.0, 1.0))
		var nearest := 22.0 * 22.0
		var walker := 0
		for id in remote_players:
			var other = remote_players[id]
			if not other.visible or not other.has_target:
				continue
			var there: Vector3 = other.global_position
			var d := at.distance_squared_to(there)
			if d < nearest:
				nearest = d
				walker = id
				friend = Vector4(there.x, there.y, there.z, clampf(other.speed / 3.0, 0.0, 1.0))
		if player.trails != null:
			player.trails.follow_neighbour(self, walker, Vector3(friend.x, friend.y, friend.z), walker != 0 and remote_players[walker].afloat)
	RenderingServer.global_shader_parameter_set("field_walker", local)
	RenderingServer.global_shader_parameter_set("field_friend", friend)


var mote_mat: StandardMaterial3D
## Command line: stand in this region for a screenshot.
var look_region := 0
## Where the world is saved; "" means it is not.
var save_path := ""
## Server: writes the world to disk a part at a time (see saving.gd).
var saving
## Server: kicks, bans, announcements, and the log (see admin.gd).
var admin
## Server: seconds this world has been running, over all its sessions.
var age := 0.0
var snares := {}
## The garden plots, by structure id.
var plots := {}
var crop_wait := 0.0
## A world that never stops keeps its wars, truces, and upkeep by the real
## clock, where the server is: a game day lasts eight minutes, and nobody
## should lose a town while asleep. Otherwise they go by the game's days.
var real_days := false
## Buildings can be broken between these hours of the day.
var war_hours: Array = Balance.WAR_HOURS
## Hours to add to this PC's clock to have the server's. On the server,
## what a test has moved the clock on by.
var clock_shift := 0.0
var zone_second := -1
var zone_seconds := 0.0
var regrow_wait := 1.0
## Server: names and passwords, when the world keeps them (see accounts.gd).
var accounts
var accounts_on := false
## Server: games that have asked to join and not yet shown who they are.
var pending := {}
## At most one admission per connected peer, in arrival order.
var joining_peers := {}
var deferred_save_time := 0.0
var received_spawn := false
var peak_join_us := 0
var peak_watch_us := 0
var peak_tick_us := 0
var tick_parts := PackedInt64Array([0, 0, 0, 0, 0, 0, 0])
var tick_mark_us := 0
var peak_tick_parts := ""
var peak_send_us := 0
var peak_physics_us := 0
var physics_in_frame := 0
var wildlife_us := 0
var physics_steps := 0
var longest_frame_us := 0
var longest_work := ""
var frame_tail_us := 0
var stats_end_us := 0
var first_step_us := 0
var process_begin_us := 0
var peak_save_us := 0
var peak_waiting := 0
var join_frame_us := 0
var last_frame_us := 0
var frame_samples := PackedInt64Array()
var stats_boot_us := 0
var join_frame_pending := false
## Server: the question put to each player who has asked to change their
## password, until they answer it.
var repass := {}
## This game: the old and new passwords typed, until the server asks.
var repass_words: Array = []
## Server: how long a game that has connected has to be let in.
var join_seconds: float = Balance.JOIN_SECONDS
## What this game answers with when a world asks whose name this is.
var password := ""
## What the player chose on the start screen: "create" for a new account,
## "login" for one they have, or "" when started some other way (from the
## command line), which makes one if the name is free and logs in if not.
var account_mode := ""
## The server would not let this game in.
signal turned_away(reason: String)
## The server has let this game in.
signal admitted
var needs_timer := 0.0
var needs_group := -1
## A private random id kept on this PC, so the server knows whose character
## is whose from one session to the next.
var my_key := ""
## Server: every character this world has known, by the player's key.
var characters := {}
## Server: the key each connected player joined with, by network id.
var peer_key := {}
## Server: when each player last spoke, to stop a flood. Network id to times.
var talked := {}
## Server: lines in the water, by network id.
var fishers := {}
## Bags dropped by dead players, by bag id.
var bags := {}
## Arrows and spears this game is showing in the air: id -> {node, vel, age}.
var flying := {}
var guard_wait := 0.0
## Server: the part of a second each lit torch has burned since it last lost one.
var torch_time := {}
var next_bag_id := 1
## The market towns, as nodes.
var towns: Array = []
## Places to find, the same in every game, and the name of the one the
## player at this game is standing at.
var places: Array = []
var place_near := ""
var place_timer := 0.0
var clock_wait := 0.0
var sky_wait := 0.0
## This game: the player's own markers on the map, each [name, x, z]; where
## they wake and whether that is a bed; and which of the island they have
## seen (see chart.gd), with a count that goes up whenever more is.
var marks: Array = []
var wake := Vector3.ZERO
var wake_bed := false
var chart: PackedByteArray = Chart.blank()
var chart_version := 0
## Server: offers waiting at the exchange, by offer id. Each is
## {id, key, kind ("sell" or "buy"), item, amount, price}.
var offers := {}
## Server: coins that have come into the world (above nothing) and gone out
## of it (below), by what for. Kept with the world; see `count_coins`.
var coin_flow := {}
## Server: the latest lines said to the world or within a civilization, for
## whoever joins next: [channel, who by key, their name, words, which
## civilization]. Not saved.
var said_lately: Array = []
var next_offer_id := 1
## Server: what each item last changed hands for.
var last_price := {}
## Server: what each thing sold for at the exchange, a day at a time. For an
## item, a list of [day, lowest, highest, coins in all, how many], oldest
## first, going back `Balance.PRICE_DAYS` days.
var price_log := {}
## Server: who has asked whom to trade, and trades under way, by network id.
var trade_asks := {}
## Server: what it last agreed about where each player is (see _judge_move).
var moves := {}
## Server: whether each step is checked. Tests move players about by hand, so
## a game taking test requests starts with this off.
var strict_moves := true
## Server: how many times a player has been put back, by the reason.
var refused := {"speed": 0, "ground": 0, "air": 0, "wall": 0}
## Server, `--crowd-start`: a new character begins wherever its game says.
## For trying a crowd, whose stand-ins start spread out.
var loose_start := false
## How many times the server has put this game's player back.
var corrections := 0
## Set by a test that wants the first steps guide on screen.
var show_guide := false
## Civilizations. The server runs them; `civ_public` is what every game is
## told: names, colours, levels, land, and which player belongs to which.
var civ
var civ_public := {"civs": [], "rel": {}, "who": {}, "wars": {}}
## Server: who may hurt whom, and how much.
var combat
var trades := {}
## `--stats`: a server says every few seconds how hard it is working.
var stats := false
var report_task := -1
var skipped_reports := 0
var stats_wait := 5.0
var stats_frames := 0
var stats_worst := 0.0


func _ready() -> void:
	# Stand-ins inherit the RPCs but skip this world setup. They never own
	# an expedition node and would leak one allocation per simulated player.
	atlas = Expedition.new()
	stats_boot_us = Time.get_ticks_usec()
	rng.seed = 42
	live_rng.randomize()
	var shot_path := ""
	var shot_delay := 2.0
	var test_harvest := false
	var test_survival := false
	var test_taming := false
	var test_fishing := false
	var test_cheat := false
	var test_skills := false
	var test_death := false
	var test_market := false
	var test_trade := false
	var test_civ := false
	var test_civs := false
	var test_war := false
	var test_bow := false
	var test_hold := false
	var test_skin := false
	var test_items := false
	var test_seen := false
	var test_far := false
	var test_pieces := false
	var test_moves := false
	var test_saving := 0
	# A server with nobody at it keeps accounts unless told not to.
	var accounts_arg := 0
	var clock_arg := 0
	var hours_arg := ""
	var test_realwar := false
	var test_weapons := false
	var test_blows := false
	var test_torch := false
	var test_night := false
	var test_animals := false
	var test_beasts := false
	var test_hunt := false
	var test_warpets := false
	var test_windup := false
	var test_pack := false
	var test_farm := false
	var test_meals := false
	var test_wilds := false
	var test_gather := false
	var test_chart := false
	var test_raft := false
	var test_weather := false
	var test_kinds := false
	var test_finds := false
	var test_talk := false
	var test_town := false
	var test_jobs := false
	var test_spend := false
	var test_ride := false
	var test_prices := false
	var test_party := false
	var test_works := false
	var test_siege := false
	var test_ranks := false
	var test_places := false
	var test_house := false
	var third_view := false
	var test_speed := false
	var test_settings := false
	var test_boing := false
	var test_skiff := false
	var test_planets := false
	var boing_url: String = OS.get_environment("BOING_SIDECAR_URL")
	var boing_token: String = OS.get_environment("BOING_SIDECAR_TOKEN")
	var save_arg := ""
	var profile := ""
	var time_arg := -1.0
	var weather_arg := 0
	weather_timer = live_rng.randf_range(150.0, 360.0)
	var look_at := -1
	var show_menu := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			shot_path = arg.trim_prefix("--screenshot=")
		elif arg.begins_with("--delay="):
			shot_delay = float(arg.trim_prefix("--delay="))
		elif arg.begins_with("--time="):
			time_arg = float(arg.trim_prefix("--time="))
			time_of_day = time_arg
		elif arg.begins_with("--save="):
			save_arg = arg.trim_prefix("--save=")
		elif arg.begins_with("--profile="):
			profile = arg.trim_prefix("--profile=")
		elif arg == "--new-world":
			new_world = true
		elif arg == "--test-cheat":
			test_cheat = true
		elif arg == "--test-skills":
			test_skills = true
		elif arg == "--test-death":
			test_death = true
		elif arg == "--test-market":
			test_market = true
		elif arg == "--test-trade":
			test_trade = true
		elif arg == "--test-civ":
			test_civ = true
		elif arg == "--test-civs":
			test_civs = true
		elif arg == "--test-war":
			test_war = true
		elif arg == "--test-bow":
			test_bow = true
		elif arg == "--test-hold":
			test_hold = true
		elif arg == "--test-seen":
			test_seen = true
		elif arg == "--test-far":
			test_far = true
		elif arg == "--test-pieces":
			test_pieces = true
		elif arg == "--test-moves":
			test_moves = true
		elif arg == "--crowd-start":
			loose_start = true
		elif arg == "--accounts":
			accounts_arg = 1
		elif arg == "--no-accounts":
			accounts_arg = -1
		elif arg == "--real-time":
			clock_arg = 1
		elif arg == "--game-time":
			clock_arg = -1
		elif arg.begins_with("--war-hours="):
			hours_arg = arg.trim_prefix("--war-hours=")
		elif arg == "--test-realwar":
			test_realwar = true
		elif arg == "--test-weapons":
			test_weapons = true
		elif arg == "--test-blows":
			test_blows = true
		elif arg == "--test-torch":
			test_torch = true
		elif arg == "--test-night":
			test_night = true
		elif arg == "--test-animals":
			test_animals = true
		elif arg == "--test-beasts":
			test_beasts = true
		elif arg == "--test-hunt":
			test_hunt = true
		elif arg == "--test-warpets":
			test_warpets = true
		elif arg == "--test-windup":
			test_windup = true
		elif arg == "--test-pack":
			test_pack = true
		elif arg == "--test-farm":
			test_farm = true
		elif arg == "--test-meals":
			test_meals = true
		elif arg == "--test-wilds":
			test_wilds = true
		elif arg == "--test-gather":
			test_gather = true
		elif arg == "--test-chart":
			test_chart = true
		elif arg == "--test-raft":
			test_raft = true
		elif arg == "--test-weather":
			test_weather = true
		elif arg == "--test-kinds":
			test_kinds = true
		elif arg == "--test-finds":
			test_finds = true
		elif arg == "--test-talk":
			test_talk = true
		elif arg == "--test-town":
			test_town = true
		elif arg == "--test-siege":
			test_siege = true
		elif arg == "--test-ranks":
			test_ranks = true
		elif arg == "--test-jobs":
			test_jobs = true
		elif arg == "--test-spend":
			test_spend = true
		elif arg == "--test-boing":
			test_boing = true
		elif arg == "--test-skiff":
			test_skiff = true
		elif arg == "--test-planets":
			test_planets = true
			test_planets_on = true
		elif arg.begins_with("--boing="):
			boing_url = arg.trim_prefix("--boing=")
		elif arg.begins_with("--boing-token="):
			boing_token = arg.trim_prefix("--boing-token=")
		elif arg == "--test-ride":
			test_ride = true
		elif arg == "--test-prices":
			test_prices = true
		elif arg == "--test-party":
			test_party = true
		elif arg == "--test-works":
			test_works = true
		elif arg == "--test-places":
			test_places = true
		elif arg == "--test-house":
			test_house = true
		elif arg.begins_with("--password="):
			password = arg.trim_prefix("--password=")
		elif arg.begins_with("--join-seconds="):
			join_seconds = clampf(float(arg.trim_prefix("--join-seconds=")), 2.0, 600.0)
		elif arg == "--test-saving":
			test_saving = 1
		elif arg == "--test-saving-again":
			test_saving = 2
		elif arg == "--test-oldsave":
			test_saving = 3
		elif arg == "--test-skin":
			test_skin = true
		elif arg == "--test-items":
			test_items = true
		elif arg == "--third":
			third_view = true
		elif arg == "--test-speed":
			test_speed = true
		elif arg == "--test-settings":
			test_settings = true
		elif arg.begins_with("--region="):
			look_region = int(arg.trim_prefix("--region="))
		elif arg == "--allow-test-requests":
			allow_tests = true
		elif arg == "--test-harvest":
			test_harvest = true
		elif arg == "--test-survival":
			test_survival = true
		elif arg.begins_with("--look="):
			look_at = ["deer", "boar", "wolf", "shadowcat", "hare", "bear", "ram", "elk", "snowcat", "tusk", "mother", "horn", "pale", "mossback", "lanternstag", "emberdrake"].find(arg.trim_prefix("--look="))
		elif arg == "--walking":
			look_walk = true
		elif arg == "--test-taming":
			test_taming = true
		elif arg == "--test-fishing":
			test_fishing = true
		elif arg in ["--rain", "--storm", "--fog"]:
			weather_arg = ["--rain", "--storm", "--fog"].find(arg) + 1
			weather = weather_arg
			weather_timer = 100000.0
		elif arg.begins_with("--season="):
			season_fixed = clampi(int(arg.trim_prefix("--season=")), 0, 3)
		elif arg == "--menu":
			show_menu = true
		elif arg == "--stats":
			stats = true

	if not dedicated:
		_build_sky()

	terrain = TerrainScript.new()
	add_child(terrain)
	# A server with nobody at it needs the shape of the land and no more.
	if not dedicated:
		terrain.build(far_surfaces)

	# Everything placed with `rng` must happen in the same order in every game.
	_build_towns()
	atlas.world = self
	add_child(atlas)
	_build_places()
	if multiplayer.is_server():
		_build_vaults()
	voyage = VoyageScript.new()
	voyage.world = self
	voyage.build_waystones()
	civ = CivScript.new()
	civ.world = self
	social = SocialScript.new()
	social.world = self
	market = MarketScript.new()
	market.world = self
	homes.world = self
	commons.world = self
	combat = CombatScript.new()
	combat.world = self
	accounts = AccountsScript.new()
	# A world hosted from the start screen keeps accounts too, the player's own
	# among them, so that every player has an account wherever they play.
	accounts_on = accounts_arg > 0 or ((dedicated or account_mode != "") and accounts_arg == 0)
	real_days = clock_arg > 0 or (dedicated and clock_arg == 0) or test_realwar
	if real_days:
		war_hours = Balance.WAR_REAL_HOURS
	if hours_arg != "":
		var ends: PackedStringArray = hours_arg.split("-")
		if ends.size() == 2 and ends[0].is_valid_float() and ends[1].is_valid_float() and float(ends[0]) >= 0.0 and float(ends[0]) < float(ends[1]) and float(ends[1]) <= 24.0:
			war_hours = [float(ends[0]), float(ends[1])]
		else:
			print("--war-hours wants two hours of the day, the first before the second, like 19-22. Keeping %s." % war_hours_text())
	saving = SavingScript.new()
	saving.world = self
	admin = AdminScript.new()
	admin.world = self
	# New players arrive inside the first town, where nothing can hurt them.
	spawn = towns[0].position + Vector3(0.0, 0.5, 9.0)
	field = FieldScript.new()
	field.terrain = terrain
	field.world = self

	player = PlayerScript.new()
	player.world = self
	player.terrain = terrain
	player.spawn_point = _spawn_for(multiplayer.get_unique_id())
	# A test never takes the mouse: it would catch whatever is being clicked.
	player.capture_mouse = shot_path == "" and not Settings.frozen
	player.third = third_view
	# The ground is a layer of its own (see terrain.gd).
	player.collision_mask = 3
	add_child(player)
	player.global_position = player.spawn_point
	terrain.follow = player

	for kind in CREATURE_COUNTS.size():
		for i in CREATURE_COUNTS[kind]:
			var creature = CreatureScript.new()
			creature.world = self
			creature.terrain = terrain
			creature.kind = kind
			creature.index = creatures.size()
			creature.puppet = not multiplayer.is_server()
			# Where it starts decides how tough it is, in every game alike.
			var home: Vector3 = creature_point(kind, false)
			var together: int = Balance.GROUP_SIZE[kind]
			var first = creatures[creatures.size() - (i % together)] if together > 1 and i % together != 0 else null
			if kind == CreatureScript.Kind.WOLF and first != null:
				# Wolves keep to packs of three.
				var leader: Vector3 = first.global_position
				var beside := Vector3(leader.x + rng.randf_range(-7.0, 7.0), 0.0, leader.z + rng.randf_range(-7.0, 7.0))
				beside.y = terrain.height_at(beside.x, beside.z)
				# With no dry ground beside the leader, it starts where the leader does.
				home = beside if beside.y > 1.0 else leader
			elif first != null:
				# Deer, rams, and elk keep to herds. Their places are drawn
				# apart from everything else's, so nothing else has moved.
				var own := RandomNumberGenerator.new()
				own.seed = 7100 + kind * 1000 + i
				home = first.lair
				for attempt in 6:
					var beside := Vector3(first.lair.x + own.randf_range(-8.0, 8.0), 0.0, first.lair.z + own.randf_range(-8.0, 8.0))
					beside.y = terrain.height_at(beside.x, beside.z)
					# On dry ground, and in the leader's own region.
					if beside.y > 1.0 and terrain.region_at(beside.x, beside.z) == first.tier:
						home = beside
						break
			creature.tier = terrain.region_at(home.x, home.z)
			# Stable per spawn, without drawing from the world generator.
			creature.emberhide = kind == CreatureScript.Kind.BEAR and creature.tier >= 2 and i % 4 == 2
			creature.lair = first.lair if first != null else home
			creature.group = first.group if first != null else []
			creature.group.append(creature)
			if together > 1:
				creature.juvenile = first != null and i % together == together - 1 and (i / together) % 3 == 1
				creature.rare_coat = (i * 7 + kind) % 37 == 21
			if kind in CreatureScript.GREAT:
				_build_lair(home)
			elif first == null and (kind == CreatureScript.Kind.WOLF or kind == CreatureScript.Kind.BEAR):
				_build_den(home, kind)
			if first == null and (together > 1 or kind == CreatureScript.Kind.BEAR):
				_lay_tracks(kind, home, creatures.size(), creature.emberhide)
			creature.position = to_local(home)
			add_child(creature)
			creatures.append(creature)
	_moon_creatures()
	myths.populate(self)

	hud = HudScript.new()
	hud.player = player
	player.hud = hud
	add_child(hud)
	if not dedicated:
		_build_rain()
		_build_snow()
		_update_sky()
		ambience = AmbienceScript.new()
		ambience.world = self
		add_child(ambience)

	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	testing = shot_path != "" or test_weapons or test_blows or test_torch or test_night or test_animals or test_beasts or test_hunt or test_warpets or test_windup or test_pack or test_farm or test_meals or test_wilds or test_gather or test_chart or test_raft or test_weather or test_kinds or test_finds or test_talk or test_town or test_jobs or test_spend or test_ride or test_prices or test_party or test_works or test_siege or test_ranks or test_places or test_house or test_harvest or test_survival or test_taming or test_fishing or test_cheat or test_skills or test_death or test_market or test_trade or test_civ or test_civs or test_war or test_realwar or test_bow or test_hold or test_skin or test_items or test_seen or test_far or test_pieces or test_moves or test_saving > 0 or test_settings or test_boing or test_skiff or test_planets
	allow_tests = allow_tests or testing
	# Music, for a player at the game; not for a server, nor while a test runs.
	if not dedicated and not testing:
		music = MusicScript.new()
		music.world = self
		add_child(music)
	strict_moves = not allow_tests
	is_host = multiplayer.is_server()
	boing = BoingScript.new()
	boing.world = self
	if is_host:
		if (test_boing or test_planets) and boing_url == "":
			# A stand-in for the sidecar, so the test needs no network.
			# Given --boing=, the test talks to a real one instead.
			boing.call_sidecar = _test_sidecar
			boing_url = "http://sidecar.test"
			boing_token = "test-token-0123456789"
		boing.setup(boing_url, boing_token)
	my_key = _load_key(profile)
	if is_host:
		if save_arg != "":
			save_path = save_arg
		elif not testing:
			save_path = DEFAULT_SAVE
		if save_path != "":
			admin.open_log(save_path + ".log")
			saving.open(save_path, new_world)
			var found: String = saving.load_world()
			if found != "":
				print(found)
			if saving.blocked:
				process_mode = Node.PROCESS_MODE_DISABLED
				if dedicated:
					get_tree().quit(1)
				else:
					turned_away.emit.call_deferred("Cannot safely load this save. Check the game log and backups.")
				return
		if time_arg >= 0.0:
			time_of_day = time_arg
		if weather_arg > 0:
			weather = weather_arg
			weather_timer = 100000.0
		settle_weather()
		if dedicated:
			# Nobody plays on this game; keep its player out of the world.
			Engine.max_fps = 60
			if stats:
				get_tree().physics_frame.connect(_mark_first_step)
				get_tree().process_frame.connect(_mark_process)
			hud.set_process(false)
			# Start before the first physics step with an empty player grid.
			# Otherwise every wild creature simulates while the world loads.
			_wake_creatures()
			player.set_physics_process(false)
			player.global_position = Vector3(0.0, 500.0, 0.0)
			if stats:
				print("BOOT ready_ms=%d world_ms=%d nodes=%d" % [Time.get_ticks_msec(), (Time.get_ticks_usec() - stats_boot_us) / 1000, get_tree().get_node_count()])
			print("Server ready on %s. The world is saved as it runs, a part at a time. %s" % [host_address, "It keeps accounts: every name needs a password." if accounts_on else "It keeps no accounts."])
		elif accounts_on and _local_account() == "":
			# Turned away: the start screen is shown again, with why.
			pass
		else:
			var mine: Dictionary = _enter(1, local_name if not accounts_on else accounts.find(local_name)["name"], _local_account_key if accounts_on else my_key)
			if accounts_on and _local_made:
				boing.make_wallet(_local_account_key)
			admitted.emit.call_deferred()
			player.global_position = mine["pos"] if mine["has_pos"] else mine["spawn"]
			player.set_inventory(mine["inventory"], {}, Wear.shown(mine["wear"]))
			_sync_outfit(1, mine)
			player.mastery = mine.get("mastery", {})
			atlas.progress = mine.get("atlas", {}).duplicate()
			events.claimed = mine.get("island_claim", -1)
			moonfall_claimed = mine.get("moonfall_day", -1)
			_set_found(mine["found"], mine["known"])
			_set_map(mine["marks"], mine["spawn"], mine["bed"])
			chart = mine["chart"].duplicate()
			_tell_lead()
			player.skills = mine["skills"]
		civ.push()
	else:
		_join_server(my_key)

	_start_tests({"settings": test_settings, "speed": test_speed, "bow": test_bow, "hold": test_hold, "skin": test_skin, "items": test_items, "war": test_war, "realwar": test_realwar, "weapons": test_weapons, "blows": test_blows, "torch": test_torch, "night": test_night, "animals": test_animals, "beasts": test_beasts, "hunt": test_hunt, "warpets": test_warpets, "windup": test_windup, "pack": test_pack, "farm": test_farm, "meals": test_meals, "wilds": test_wilds, "gather": test_gather, "chart": test_chart, "raft": test_raft, "weather": test_weather, "kinds": test_kinds, "finds": test_finds, "talk": test_talk, "town": test_town, "jobs": test_jobs, "spend": test_spend, "boing": test_boing, "skiff": test_skiff, "planets": test_planets, "ride": test_ride, "prices": test_prices, "party": test_party, "works": test_works, "siege": test_siege, "ranks": test_ranks, "places": test_places, "house": test_house, "seen": test_seen, "far": test_far, "pieces": test_pieces, "moves": test_moves, "saving": test_saving, "civ": test_civ, "civs": test_civs, "market": test_market, "trade": test_trade, "harvest": test_harvest, "survival": test_survival, "taming": test_taming, "fishing": test_fishing, "cheat": test_cheat, "skills": test_skills, "death": test_death}, shot_path, shot_delay, look_at, show_menu)


## Hours by this PC's clock, where it is.
func _real_hours() -> float:
	# Weather and upkeep share this offset. Look up the OS time zone
	# once per wall second, including after a clock or daylight change.
	var now := Time.get_unix_time_from_system()
	if int(now) != zone_second:
		zone_second = int(now)
		zone_seconds = Time.get_time_zone_from_system()["bias"] * 60.0
	return (now + zone_seconds) / 3600.0


## The time, in hours, on the calendar that wars and upkeep go by.
func cal_hours() -> float:
	return _real_hours() + clock_shift if real_days else day * 24.0 + time_of_day


func cal_day() -> int:
	return floori(cal_hours() / 24.0)


## The hour of the day on that calendar.
func cal_hour() -> float:
	return fposmod(cal_hours(), 24.0)


func clock_text(hour: float) -> String:
	return "%d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]


func war_hours_text() -> String:
	return "%s and %s" % [clock_text(war_hours[0]), clock_text(war_hours[1])]


static func _crowd_rate_active(players: int, active: bool) -> bool:
	# Separate thresholds prevent join/leave churn from switching clocks.
	return players >= (16 if active else 24)


func _update_server_rate() -> void:
	var active := _crowd_rate_active(peer_key.size(), crowd_physics)
	if active == crowd_physics or (not crowd_physics and Engine.physics_ticks_per_second != 60):
		return
	crowd_physics = active
	# Keep the 60 Hz ENet loop independent. Physics still advances in real
	# seconds and the six needs groups each receive an update every 0.2 s.
	Engine.physics_ticks_per_second = 30 if active else 60


func _process(delta: float) -> void:
	if dedicated:
		_update_server_rate()
	time_of_day += delta * 24.0 / DAY_LENGTH
	if time_of_day >= 24.0:
		time_of_day -= 24.0
		day += 1
	events.step(self, delta)
	rain_amount = move_toward(rain_amount, 1.0 if raining else 0.0, delta / 12.0)
	storm_amount = move_toward(storm_amount, 1.0 if weather == W_STORM else 0.0, delta / 10.0)
	fog_amount = move_toward(fog_amount, 1.0 if weather == W_FOG else 0.0, delta / 20.0)
	# A new day, or pieces newly here: show how weathered each one is.
	if not dedicated and weather_day != cal_day():
		weather_day = cal_day()
		for node in structures.values():
			node.show_wear(weather_day)
	# A server with nobody at it has no sky, rain, or display to keep up.
	if not dedicated:
		if Settings.reduce_gpu_load != reduced_rendering or applied_graphics != Settings.graphics_revision:
			_set_render_load(Settings.reduce_gpu_load)
		elif applied_limit != Settings.fps_limit:
			_apply_frame_limit()
		if recovery_until_ms > 0:
			recovery_frames += 1
		# Trim distant detail smoothly, without resizing render targets or
		# changing shader variants while the GPU is already saturated.
		var pressure := 1.0 if recovery_until_ms > 0 else 0.0
		if terrain.draw_pressure != pressure:
			terrain.draw_pressure = move_toward(terrain.draw_pressure, pressure, minf(delta, 0.05) * 1.5)
			if not reduced_rendering:
				sun.directional_shadow_max_distance = lerpf(shadow_reach, shadow_reach * 0.7, terrain.draw_pressure)
		var lit := flash > 0.0
		_show_weather(delta)
		# Keep particles and lightning tied to frames. The day advances
		# slowly enough to update sky radiance and sun shadows at 20 Hz.
		sky_wait -= delta
		if sky_wait <= 0.0 or lit or flash > 0.0:
			_update_sky()
			sky_wait = 0.1 if recovery_until_ms > 0 else 0.05
		if player != null:
			voyage.keep_stone(terrain.realm_at(player.global_position.x, player.global_position.z))
		if moonfall_shown != day:
			_refresh_moonfall()
		_near_places(delta)
		# Place names and clock text need no per-frame geometry queries.
		clock_wait -= delta
		if clock_wait <= 0.0:
			clock_wait = 0.1
			_refresh_clock()
		terrain.begin_stream_frame(delta)
		_grow_pieces(delta)

	if is_host:
		var tick_start := Time.get_ticks_usec() if stats else 0
		if stats:
			tick_mark_us = tick_start
			tick_parts.fill(0)
		_server_tick(delta)
		if stats:
			_tick_split(5)
		for vault in vaults:
			vault.tick(delta)
		if stats:
			var tick_us := Time.get_ticks_usec() - tick_start
			_tick_split(6)
			if tick_us > peak_tick_us:
				peak_tick_us = tick_us
				peak_tick_parts = _tick_summary(tick_us)
			_count_stats(delta, tick_us)
			stats_end_us = Time.get_ticks_usec()
	else:
		# Players the server has stopped mentioning have gone out of view.
		var now: int = Time.get_ticks_msec()
		# Keep separate entry and exit distances to avoid rebuilding rigs
		# repeatedly at the boundary. Change at most one rig per frame.
		var closest: Node3D
		var distant: Node3D
		var best := 30.0 * 30.0
		var farthest := 48.0 * 48.0
		var eye: Vector3 = player.global_position
		for id in remote_players:
			var avatar = remote_players[id]
			if avatar.has_target and now - avatar.seen_ms > STALE_MS:
				avatar.lose()
			if not avatar.has_target:
				if avatar.compact_id == 0:
					distant = avatar
				continue
			var distance := eye.distance_squared_to(avatar.target_pos)
			if avatar.compact_id != 0 and distance < best:
				best = distance
				closest = avatar
			elif avatar.compact_id == 0 and distance > farthest:
				farthest = distance
				distant = avatar
		# Keep nearby players responsive. After a hitch, give less urgent
		# swaps one slot between ground and meadow uploads.
		var rig_slot := Engine.get_process_frames() % 3 == 1
		if closest != null and best < 12.0 * 12.0:
			closest.detail()
		elif rig_slot or (terrain.recovery_frames == 0 and not terrain.stream_busy()):
			if closest != null:
				closest.detail()
			elif distant != null:
				distant.simplify()


func _refresh_clock() -> void:
	var land: Dictionary = claim_at(player.global_position)
	var place: String = terrain.place_name(player.global_position.x, player.global_position.z)
	if player.town != "":
		place = player.town + " (safe)"
	elif place_near != "":
		place = place_near
	elif not land.is_empty():
		place = "Land of %s" % land["name"]
	var below = vault_at(player.global_position)
	if below != null:
		place = below.title
	var where: String = "%s   facing %s" % [place, player.heading()]
	var status := status_line()
	var clue := myths.clue(self, player.global_position)
	if not clue.is_empty():
		where += "\n" + clue
	if events.active():
		status = ("Blood Moon  •  " if events.blood else "") + events.NAMES[events.kind] + "  [N]" + ("\n" + status if status != "" else "")
	hud.set_clock(day, time_of_day, (where + "\n" + status).strip_edges(), Balance.SEASONS[season()])


# Bound the unaccounted time on a dedicated server. The interval between
# deferred work and the first step includes frame pacing and OS scheduling.
func _mark_frame_tail() -> void:
	frame_tail_us = Time.get_ticks_usec()


func _mark_first_step() -> void:
	if first_step_us == 0:
		first_step_us = Time.get_ticks_usec()


func _mark_process() -> void:
	process_begin_us = Time.get_ticks_usec()


## Print how hard the server is working: how many frames it manages (fewer
## than sixty means it cannot keep up), the longest one, and how much is
## sent and received.
static func _write_report(message: String) -> void:
	print(message)


func _count_stats(delta: float, tick_us: int) -> void:
	# A wall-clock frame with admission work, separate from cold startup.
	var now := Time.get_ticks_usec()
	if last_frame_us == 0:
		print("BOOT first_frame_ms=%d first_delta_ms=%d" % [Time.get_ticks_msec(), int(delta * 1000.0)])
	else:
		var gap := now - last_frame_us
		frame_samples.append(gap)
		if gap > longest_frame_us:
			longest_frame_us = gap
			longest_work = "tick_us=%d physics_us=%d steps=%d remaining_us=%d" % [tick_us, physics_in_frame, physics_steps, gap - tick_us - physics_in_frame]
			if dedicated and last_frame_us <= frame_tail_us and frame_tail_us <= process_begin_us:
				# This separates time spent reporting the previous frame
				# (including console I/O) from nodes and deferred work.
				longest_work += " wildlife_us=%d " % wildlife_us + _tick_summary(tick_us)
				longest_work += " report_us=%d post_report_us=%d" % [stats_end_us - last_frame_us, frame_tail_us - stats_end_us]
				var step := first_step_us if first_step_us > 0 else process_begin_us
				longest_work += " tail_us=%d between_us=%d other_physics_us=%d before_tick_us=%d end_ms=%d" % [frame_tail_us - last_frame_us, step - frame_tail_us, process_begin_us - step - physics_in_frame, now - process_begin_us - tick_us, roundi(Time.get_unix_time_from_system() * 1000.0)]
	if dedicated:
		first_step_us = 0
		_mark_frame_tail.call_deferred()
	physics_in_frame = 0
	wildlife_us = 0
	physics_steps = 0
	if join_frame_pending and last_frame_us != 0:
		join_frame_us = maxi(join_frame_us, now - last_frame_us)
	last_frame_us = now
	join_frame_pending = false
	stats_frames += 1
	stats_worst = maxf(stats_worst, delta)
	stats_wait -= delta
	if stats_wait > 0.0:
		return
	var sent := 0.0
	var received := 0.0
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet != null and enet.host != null:
		sent = enet.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) / 1024.0 / 5.0
		received = enet.host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA) / 1024.0 / 5.0
	var up := 0
	for animal in creatures:
		if animal.awake:
			up += 1
	var report := PackedStringArray()
	report.append("STATS players=%d frames=%d a second, worst %d ms; animals awake %d of %d; sent %d KB a second, received %d; players put back %d; saved %d KB in %d parts" % [peer_key.size(), stats_frames / 5, int(stats_worst * 1000.0), up, creatures.size(), int(sent), int(received), refused["speed"] + refused["ground"] + refused["air"] + refused["wall"], saving.bytes_written / 1024, saving.parts_written])
	report.append("JOIN peak_queue=%d peak_work_us=%d peak_frame_us=%d corrections=%s" % [peak_waiting, peak_join_us, join_frame_us, refused])
	if not frame_samples.is_empty():
		frame_samples.sort()
		report.append("FRAMES p99_us=%d max_us=%d players=%d watch_us=%d tick_us=%d save_us=%d send_us=%d physics_us=%d" % [frame_samples[ceili(frame_samples.size() * 0.99) - 1], frame_samples[-1], peer_key.size(), peak_watch_us, peak_tick_us, peak_save_us, peak_send_us, peak_physics_us])
		report.append("LONGEST " + longest_work)
		report.append("TICK " + peak_tick_parts)
		if dedicated:
			var late := 0
			for us in frame_samples:
				if us > 50000:
					late += 1
			report.append("PACING frames=%d over_50ms=%d grid_reuses=%d physics_hz=%d" % [frame_samples.size(), late, grid_reuses, Engine.physics_ticks_per_second])
			grid_reuses = 0
		longest_frame_us = 0
		peak_send_us = 0
		peak_physics_us = 0
		peak_tick_us = 0
		peak_save_us = 0
		peak_watch_us = 0
		frame_samples.clear()
	# Freeze all counters here. A slow terminal or log flush must never
	# hold up ENet, physics or the next batch of snapshots.
	if skipped_reports:
		report.append("Skipped %d reports while output was blocked" % skipped_reports)
	var message := "\n".join(report)
	if dedicated:
		if report_task >= 0 and WorkerThreadPool.is_task_completed(report_task):
			WorkerThreadPool.wait_for_task_completion(report_task)
			report_task = -1
		if report_task < 0:
			skipped_reports = 0
			report_task = WorkerThreadPool.add_task(_write_report.bind(message))
		else:
			# Bound the queue if stdout remains blocked across reports.
			skipped_reports += 1
	else:
		print(message)
	join_frame_us = 0
	peak_waiting = 0
	peak_join_us = 0
	stats_wait = 5.0
	stats_frames = 0
	stats_worst = 0.0


func _physics_process(delta: float) -> void:
	atlas.tick(delta)
	var began := Time.get_ticks_usec() if stats else 0
	_fly_shots(delta)
	if is_host:
		combat.step(delta)
		myths.step(self, delta)
		_tell_guards(delta)
		var frame := Engine.get_process_frames()
		catching_up = dedicated and frame == grid_frame
		_sort_players()
		grid_frame = frame
		_tick_characters(delta)
		_tick_fishing(delta)
		_tick_engines()
		if stats:
			var spent := Time.get_ticks_usec() - began
			physics_in_frame += spent
			physics_steps += 1
			peak_physics_us = maxi(peak_physics_us, spent)


func _notification(what: int) -> void:
	# Closing the window, or Ctrl+C on a server.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_world()


func _exit_tree() -> void:
	if crowd_physics:
		Engine.physics_ticks_per_second = 60
		crowd_physics = false
	if RenderingServer.frame_pre_draw.is_connected(_draw_started):
		RenderingServer.frame_pre_draw.disconnect(_draw_started)
		RenderingServer.frame_post_draw.disconnect(_draw_finished)
	if report_task >= 0:
		WorkerThreadPool.wait_for_task_completion(report_task)
		report_task = -1
	if applied_limit >= 0:
		Engine.max_fps = original_fps
	if applied_graphics >= 0:
		get_viewport().msaa_3d = original_msaa
		get_viewport().scaling_3d_scale = original_scale
	save_world()


# --- Shared state and requests ----------------------------------------------

func status_line() -> String:
	var count: int = maxi(player_names.size(), 1)
	if host_address != "":
		return "Hosting on %s   Players: %d" % [host_address, count]
	if count > 1:
		return "Players: %d" % count
	return ""


func is_night() -> bool:
	return time_of_day < 5.5 or time_of_day > 19.5


## The closest player to a point, as {id, pos, speed}. The id is 0 if there
## is nobody in the world.
##
## Server only, and it looks no further than the squares around the place:
## anyone more than about sixty metres off is nobody, as far as an animal
## deciding what to do is concerned.
func nearest_player(from: Vector3) -> Dictionary:
	var closest: Array
	var best_dist: float = INF
	var home: Vector2i = _cell(from, NEAR_CELL)
	# Share the candidate list, never the winner. Keep the original
	# traversal order so equidistant players break ties as before.
	if not wildlife_candidates.has(home):
		var candidates := []
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var cell := home + Vector2i(dx, dz)
				if near_cells.has(cell):
					for entry in near_cells[cell]:
						if not entry[3]: # A vault has a roof.
							candidates.append(entry)
		wildlife_candidates[home] = candidates
	for entry in wildlife_candidates[home]:
		var d: float = from.distance_squared_to(entry[1])
		if d < best_dist:
			best_dist = d
			closest = entry
	if best_dist == INF:
		return {"id": 0, "pos": from, "speed": 0.0}
	return {"id": closest[0], "pos": closest[1], "speed": closest[2]}


## Server: sort everyone into squares, once each step, for the many things
## that ask who is near a place.
func _sort_players() -> void:
	# Reuse the cell lists only while membership, order and vault flags
	# match. Within-cell movement still updates every candidate in place.
	if dedicated and _same_grid():
		grid_reuses += 1
		return
	grid_players.clear()
	grid_cells.clear()
	wildlife_candidates.clear()
	near_cells.clear()
	if not dedicated:
		near_cells[_cell(player.global_position, NEAR_CELL)] = [[multiplayer.get_unique_id(), player.global_position, Vector2(player.velocity.x, player.velocity.z).length(), vault_at(player.global_position) != null]]
	for id in remote_players:
		var avatar = remote_players[id]
		if not avatar.has_target:
			continue
		var pos: Vector3 = avatar.global_position
		var cell: Vector2i = _cell(pos, NEAR_CELL)
		if not near_cells.has(cell):
			near_cells[cell] = []
		# The previous grid was discarded above. Reuse the four fields
		# instead of allocating another array per peer per physics step.
		var entry: Array = avatar.nearby_entry
		entry[1] = pos
		entry[2] = avatar.speed
		entry[3] = vault_at(pos) != null
		near_cells[cell].append(entry)
		if dedicated:
			grid_players.append(avatar)
			grid_cells.append(cell)


func _same_grid() -> bool:
	var index := 0
	for id in remote_players:
		var avatar = remote_players[id]
		if not avatar.has_target:
			continue
		if index >= grid_players.size() or grid_players[index] != avatar:
			return false
		var entry: Array = avatar.nearby_entry
		var pos: Vector3 = avatar.global_position
		if pos != entry[1] and _cell(pos, NEAR_CELL) != grid_cells[index]:
			return false
		# Room geometry is fixed between consecutive physics steps.
		if (not catching_up or pos != entry[1]) and entry[3] != (vault_at(pos) != null):
			return false
		# Both the grid and its cached candidate lists reference this entry.
		entry[1] = pos
		entry[2] = avatar.speed
		index += 1
	return index == grid_players.size()


## Server: the players within `reach` of a place, as network ids.
func _peers_near(at: Vector3, reach: float) -> Array:
	var out: Array = []
	# Query only squares touched by the bounding box. Keep the exact
	# spherical check and row order, including across negative coordinates.
	var low := _cell(at - Vector3(reach, 0, reach), NEAR_CELL)
	var high := _cell(at + Vector3(reach, 0, reach), NEAR_CELL)
	var radius_sq := reach * reach
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var cell := Vector2i(x, z)
			if not near_cells.has(cell):
				continue
			for entry in near_cells[cell]:
				if entry[1].distance_squared_to(at) <= radius_sq:
					out.append(entry[0])
	return out


## Where a player is, or null if they are not in the game.
func player_position(id: int) -> Variant:
	if _is_local(id):
		return player.global_position
	if remote_players.has(id) and remote_players[id].has_target:
		return remote_players[id].global_position
	return null


## True if this network id is the player sitting at this game.
func _is_local(id: int) -> bool:
	return not dedicated and id == multiplayer.get_unique_id()


## Candidates only. Callers check exact range and eligibility.
func nearby_herds(from: Vector3, radius: float) -> Array:
	var among: Array = creatures
	if radius <= CREATURE_VIEW and not herd_cells.is_empty():
		# Only the animals in the squares around the place need looking at.
		among = []
		var home: Vector2i = _cell(from, CREATURE_VIEW)
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				among.append_array(herd_cells.get(home + Vector2i(dx, dz), []))
	return among


## The closest wild boar or wolf within `radius`, for tame animals to fight.
func nearest_threat(from: Vector3, radius: float) -> Variant:
	var best = null
	var best_dist: float = radius
	for c in nearby_herds(from, radius):
		# A tame animal will not go near a great beast.
		if c.legend >= 0 or c.kind in CreatureScript.PREY or c.kind in CreatureScript.GREAT or c.is_tame() or not c.is_alive():
			continue
		var d: float = c.global_position.distance_to(from)
		if d < best_dist:
			best_dist = d
			best = c
	return best


## Server: the nearest player within `radius` of a place whom this tame
## animal's owner is at war with, or 0. Only while its owner is in the game;
## never in a market town, and never a newcomer who has fought nobody.
func nearest_enemy(animal, from: Vector3, radius: float) -> int:
	var owner = _char(animal.owner_id) if animal.owner_id > 0 else null
	if owner == null or owner["civ"] == 0:
		return 0
	var best := 0
	var best_dist: float = radius
	for id in _peers_near(from, radius):
		var t = _char(id)
		var at = player_position(id)
		if t == null or at == null or vault_at(at) != null or not civ.at_war(owner["civ"], t["civ"]) or town_at(at) != "":
			continue
		if cal_day() - int(t.get("born", 0)) < Balance.NEW_DAYS and not t.get("fought", false):
			continue
		if at.distance_to(from) < best_dist:
			best_dist = at.distance_to(from)
			best = id
	return best


## Server: true if this player may strike this tame animal: its owner is in
## the game and at war with them, and it is not in a market town.
func _pet_foe(peer: int, animal) -> bool:
	var c = _char(peer)
	var owner = _char(animal.owner_id) if animal.owner_id > 0 else null
	return c != null and owner != null and civ.at_war(c["civ"], owner["civ"]) and town_at(animal.global_position) == ""


## The same, as this game's player sees it, for what the screen offers.
func pet_is_foe(animal) -> bool:
	return animal.owner_id > 0 and my_civ() != 0 and relation_text(my_civ(), civ_public["who"].get(animal.owner_id, 0)) == "AT WAR"


## Server: a tame animal has killed something; its owner gets the spoils.
func pet_kill(owner_id: int, victim) -> void:
	if _char(owner_id) == null:
		return
	# The owner gets the meat; the hide is on the body for whoever skins it.
	var drops: Dictionary = victim.drops()
	drops.erase("Hide")
	_grant_all(owner_id, drops)
	# And it counts towards the owner's hunts, as their own kill would.
	_job_kill(owner_id, victim.kind)


## Server: true if this player has a burning torch in their hand.
func torch_lit(id: int) -> bool:
	if shown.get(id, "") != "Torch":
		return false
	var c = _char(id)
	return c != null and Items.has(c["inventory"], "Torch")


## The season: 0 spring, 1 summer, 2 autumn, 3 winter.
func season() -> int:
	if season_fixed >= 0:
		return season_fixed
	return posmod(floori(cal_day() / float(Balance.SEASON_DAYS)), 4)


## Snow falls and lies in every region from this one upward.
func snow_line() -> int:
	return Balance.SNOW_LINE[season()]


func snows_at(at: Vector3) -> bool:
	return snowy_region(terrain.region_at(at.x, at.z))


## Whether snow lies in a region now: on the island by the season, and on
## the moons as each always is.
func snowy_region(region: int) -> bool:
	if region >= Realms.FIRST_REGION:
		return Realms.SNOWY[Realms.realm_of_region(region)]
	return region >= snow_line()


## Whether rain or snow falls where this game's player is: never on the
## Ember Moon.
func wet_here(at: Vector3) -> float:
	return 1.0 if Realms.WET[Realms.look(terrain.realm_at(at.x, at.z))] else 0.0


## How far animals see, as a share of a clear day's.
func sight_scale() -> float:
	return lerpf(1.0, Balance.FOG_SIGHT, fog_amount)


## Everything that eases towards the weather is put where it is going: at
## the start, on joining, and in tests.
func settle_weather() -> void:
	rain_amount = 1.0 if raining else 0.0
	storm_amount = 1.0 if weather == W_STORM else 0.0
	fog_amount = 1.0 if weather == W_FOG else 0.0
	snow_shown = snow_line()
	if player != null and player.is_inside_tree():
		snow_here = 1.0 if snows_at(player.global_position) else 0.0


## This game: what is seen of the weather where the player is.
func _show_weather(delta: float) -> void:
	snow_here = move_toward(snow_here, 1.0 if snows_at(player.global_position) else 0.0, delta / 4.0)
	snow_shown = move_toward(snow_shown, float(snow_line()), delta * 0.4)
	var wet: float = 0.0 if vault_at(player.global_position) != null else wet_here(player.global_position)
	var falling_rain: float = rain_amount * (1.0 - snow_here) * wet
	var falling_snow: float = rain_amount * snow_here * wet
	rain.emitting = falling_rain > 0.03
	rain.amount_ratio = falling_rain
	rain.global_position = player.global_position + Vector3(0.0, 11.0, 0.0)
	# A storm drives the rain sideways.
	rain_fall.direction = Vector3(lerpf(0.08, 0.5, storm_amount), -1.0, 0.0)
	snow.emitting = falling_snow > 0.03
	snow.amount_ratio = falling_snow * lerpf(0.4, 1.0, storm_amount)
	snow.global_position = player.global_position + Vector3(0.0, 9.0, 0.0)
	snow.process_material.direction = Vector3(lerpf(0.15, 1.2, storm_amount), -1.0, 0.1)
	snow.process_material.initial_velocity_min = lerpf(2.2, 6.0, storm_amount)
	snow.process_material.initial_velocity_max = lerpf(3.2, 8.0, storm_amount)
	if terrain.soil != null:
		terrain.soil.set_shader_parameter("snow_line", snow_shown)
	if terrain.grass_mat != null:
		terrain.grass_mat.set_shader_parameter("frost", snow_here)
	# Lightning, in a storm of rain.
	flash = move_toward(flash, 0.0, delta * 3.5)
	if storm_amount > 0.6 and snow_here < 0.5 and wet > 0.0:
		thunder_timer -= delta
		if thunder_timer <= 0.0:
			thunder_timer = randf_range(6.0, 18.0)
			flash = 1.0
			Sounds.play(self, "thunder", randf_range(-12.0, -4.0), randf_range(0.8, 1.1))


## This game: a line when a storm or fog comes in.
func _announce_weather() -> void:
	if dedicated or testing:
		return
	if weather == W_STORM:
		player.show_message("A storm is breaking. A fire in the open will not last", 4.0)
	elif weather == W_FOG:
		player.show_message("Fog is settling over the island", 4.0)


## Server: true if something built stands over this spot.
func _roofed(at: Vector3) -> bool:
	var from: Vector3 = at + Vector3(0.0, 1.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, 8.0, 0.0))
	query.exclude = [player.get_rid()]
	var above: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return not above.is_empty() and above["collider"].has_method("structure_kind")


## Server: a storm tries each fire that has no roof over it.
func _douse() -> void:
	for id in fires.keys():
		if live_rng.randf() < Balance.STORM_DOUSE_CHANCE and not _roofed(fires[id]):
			cl_fire.rpc(id, false)


## Everyone: a campfire goes out, or is lit again.
@rpc("authority", "call_local", "reliable")
func cl_fire(id: int, lit: bool) -> void:
	if not structures.has(id) or structures[id].kind != "campfire":
		return
	structures[id].set_lit(lit)
	if lit:
		fires[id] = structures[id].position
	else:
		fires.erase(id)


## Server: the weather turns.
func _turn_weather() -> void:
	if raining or weather != W_CLEAR:
		weather = W_CLEAR
		weather_timer = live_rng.randf_range(220.0, 460.0)
	else:
		var roll: float = live_rng.randf()
		# Tests that run long enough to see the weather turn get plain rain.
		if testing or roll < 0.55:
			weather = W_RAIN
			weather_timer = live_rng.randf_range(70.0, 150.0)
		elif roll < 0.78:
			weather = W_STORM
			weather_timer = live_rng.randf_range(60.0, 110.0)
		else:
			weather = W_FOG
			weather_timer = live_rng.randf_range(100.0, 200.0)
	douse_timer = Balance.STORM_DOUSE
	time_timer = 0.0
	_announce_weather()


## True if a campfire is burning within `radius` of the point.
func near_fire(point: Vector3, radius: float) -> bool:
	if fires.is_empty() or radius <= 0.0:
		return false
	for id in fires:
		if point.distance_squared_to(fires[id]) < radius * radius:
			return true
	return false


func near_structure(kind: String, point: Vector3, radius: float) -> bool:
	# A great forge is a furnace and a workbench both.
	var forge: bool = kind in ["furnace", "workbench"]
	for node in structures.values():
		if (node.kind == kind or (forge and node.kind == "forge") or kind in homes.STATIONS.get(node.kind,[])) and node.position.distance_to(point) < radius:
			return true
	return false


## Server: the civilization whose great forge a point is at, or 0.
func forge_at(point: Vector3) -> int:
	for node in structures.values():
		if node.kind == "forge" and node.civ != 0 and node.position.distance_to(point) < Balance.FORGE_REACH:
			return node.civ
	return 0


## The name of the market town a point is in, or "". `extra` widens the ring.
func town_at(point: Vector3, extra: float = 0.0) -> String:
	var radius := TownScript.RADIUS + extra
	for town in towns:
		var offset: Vector3 = point - town.position
		if radius > 0.0 and offset.x * offset.x + offset.z * offset.z < radius * radius:
			return town.town_name
	return ""


## True if the point is beside the exchange stall or the bank of some town.
func _at_service(point: Vector3, kind: String) -> bool:
	for town in towns:
		if town.service(kind).global_position.distance_to(point) < 8.0:
			return true
	return false


## The town whose smithy, wagon, or other service a point is beside, or null.
func _town_with(point: Vector3, kind: String) -> Variant:
	for town in towns:
		if town.service(kind).global_position.distance_to(point) < 8.0:
			return town
	return null


## The civilization whose land a point is on, as its public entry, or {}.
## Land whose upkeep is unpaid protects nobody.
func claim_at(point: Vector3) -> Dictionary:
	for entry in civ_public["civs"]:
		if entry["lapsed"]:
			continue
		for claim in entry["claims"]:
			if Vector2(point.x - claim[1], point.z - claim[2]).length() < claim[3]:
				return entry
	return {}


func civ_entry(id: int) -> Dictionary:
	for entry in civ_public["civs"]:
		if entry["id"] == id:
			return entry
	return {}


## The civilization this game's player belongs to, or 0.
func my_civ() -> int:
	return civ_public["who"].get(multiplayer.get_unique_id(), 0)


## How two civilizations stand with each other, in words.
func relation_text(a: int, b: int) -> String:
	var k: String = CivScript.pair(a, b)
	match civ_public["rel"].get(k, ""):
		"ally":
			return "allied"
		"war":
			var hours: float = civ_public["wars"].get(k, 0.0) - cal_hours()
			return "AT WAR" if hours <= 0.0 else "war begins in %d h" % ceili(hours)
	return "neutral"


## Why something cannot be built at a place by a member of civilization
## `mine` (0 for none), or "". Used for the placement preview and by the
## server.
func site_problem(kind: String, pos: Vector3, mine: int) -> String:
	if kind in StructureScript.HOMES:
		# Check the small footprint on both the preview and the host. Resource
		# locations are seeded, including temporarily depleted trees and rocks.
		var radius := 3.2 if kind == "glasshouse" else 1.15
		var reach := radius + 1.2
		var lo: Vector2i = terrain.piece_at(pos.x-reach,pos.z-reach)
		var hi: Vector2i = terrain.piece_at(pos.x+reach,pos.z+reach)
		for x in range(lo.x,hi.x+1):
			for z in range(lo.y,hi.y+1):
				var index: int = terrain.piece_number(Vector2i(x,z))
				if index < 0:
					continue
				for plant in field.in_piece(index):
					if plant.kind == ResourceScript.Kind.BUSH:
						continue
					var offset: Vector3 = plant.pos-pos
					var rock: bool = plant.kind == ResourceScript.Kind.ROCK
					if absf(offset.y) < (1.5 if rock else 3.0) and Vector2(offset.x,offset.z).length() < radius + (1.2 if rock else 0.45):
						return "Leave room for the boulder" if rock else "Leave room for the tree"
	if town_at(pos, 3.0) != "":
		return "Nothing can be built in a town"
	for town in towns:
		if TownScript.way_in(Vector2(pos.x - town.position.x, pos.z - town.position.z)):
			return "The way in to %s is kept clear" % town.town_name
	var found = place_at(pos, PlaceScript.KEEP_CLEAR)
	if found != null:
		return "Nothing can be built at %s" % found.title
	var land: Dictionary = claim_at(pos)
	if not land.is_empty() and land["id"] != mine:
		return "This land belongs to %s" % land["name"]
	if kind in StructureScript.SITES and (mine == 0 or land.is_empty()):
		return "A civilization's works can only be raised on its own land"
	if kind != "townhall" and kind != "outpost":
		return ""
	var hall: bool = kind == "townhall"
	var reach: float = CivScript.MAX_HALL_RADIUS if hall else CivScript.OUTPOST_RADIUS
	if hall and mine != 0:
		return "You already belong to a civilization"
	if not hall and mine == 0:
		return "Found a civilization with a town hall first"
	if town_at(pos, reach + 10.0) != "":
		return "Too close to a market town"
	var beside := false
	var outposts := 0
	var level := 1
	for entry in civ_public["civs"]:
		for claim in entry["claims"]:
			var d: float = Vector2(pos.x - claim[1], pos.z - claim[2]).length()
			if entry["id"] == mine:
				level = entry["level"]
				beside = beside or d < claim[3] + reach + 8.0
				# One taken in a war is not one of those it may build.
				if not claim[4] and not (claim.size() > 5 and claim[5]):
					outposts += 1
			elif d < (CivScript.MAX_HALL_RADIUS if claim[4] else claim[3]) + reach + 10.0:
				return "Too close to the land of %s" % entry["name"]
	if not hall and not beside:
		return "An outpost must stand beside your own land"
	if not hall and outposts >= level:
		return "Your civilization needs a higher level for another outpost"
	return ""


## Server: send a player what they may know about their own civilization.
func send_civ(peer: int, state: Dictionary, open: bool) -> void:
	if _is_local(peer):
		hud.civ.show_state(state, open)
	else:
		cl_civ.rpc_id(peer, state, open)


## A player's name as shown over their head, with their civilization.
func _display_name(id: int) -> String:
	var entry: Dictionary = civ_entry(civ_public["who"].get(id, 0))
	var known: String = player_names.get(id, "Player")
	return known if entry.is_empty() else "%s\n%s" % [known, entry["name"]]


@rpc("authority", "call_local", "reliable")
func cl_civs(public: Dictionary) -> void:
	civ_public = public
	if public.has("clock") and not multiplayer.is_server():
		real_days = public["clock"][0]
		war_hours = public["clock"][2]
		clock_shift = public["clock"][1] - _real_hours() if real_days else 0.0
	for node in structures.values():
		node.set_banner(Color(0.6, 0.6, 0.6), "")
	for entry in public["civs"]:
		for claim in entry["claims"]:
			if structures.has(claim[0]):
				var design: Array = BannerScript.clean(entry.get("banner", []))
				structures[claim[0]].set_banner(CivScript.COLORS[entry["color"]], entry["name"] if claim[4] else "", null if dedicated or design.is_empty() else BannerScript.texture(entry["color"], design))
	for node in structures.values():
		_fly(node)
	for id in remote_players:
		remote_players[id].set_player_name(_display_name(id))
	hud.civ.refresh()


## Put its people's banner on the pennant of a gate, a great forge, or a
## siege engine; grey when it is nobody's.
func _fly(node) -> void:
	if node.banner == null or node.kind in ["townhall", "outpost"]:
		return
	var entry: Dictionary = civ_entry(node.civ) if node.civ != 0 else {}
	if entry.is_empty():
		node.set_banner(Color(0.6, 0.6, 0.6), "")
		return
	var design: Array = BannerScript.clean(entry.get("banner", []))
	node.set_banner(CivScript.COLORS[entry["color"]], "", null if dedicated or design.is_empty() else BannerScript.texture(entry["color"], design))


@rpc("authority", "call_remote", "reliable")
func cl_civ(state: Dictionary, open: bool) -> void:
	hud.civ.show_state(state, open)


## Set out the places to find: one of each kind in each region. The spots
## are picked with a generator of their own from a fixed start, so every
## game agrees and nothing else placed by chance is disturbed.
func _build_places() -> void:
	var pick := RandomNumberGenerator.new()
	pick.seed = 90417
	var start: Vector2 = terrain.start_point()
	var band: float = terrain.SIZE * 0.6 / terrain.REGIONS
	for region in range(1, terrain.REGIONS + 1):
		for kind in PlaceScript.KINDS:
			var best := Vector2.ZERO
			var best_score: float = INF
			for attempt in 400:
				var far: float = (region - 1 + pick.randf_range(0.1, 0.9)) * band
				var a: float = pick.randf() * TAU
				var at: Vector2 = start + Vector2(cos(a), sin(a)) * far
				var score: float = _place_score(kind, at, region)
				if score < best_score:
					best_score = score
					best = at
			var turn: float = pick.randf() * TAU
			if best_score >= 400.0:
				continue
			var place = PlaceScript.new()
			add_child(place)
			place.position = Vector3(best.x, terrain.height_at(best.x, best.y), best.y)
			place.rotation.y = turn
			place.setup(places.size(), kind, region, terrain)
			places.append(place)
			if not dedicated and kind in ["wreck", "hollow", "ruin"]:
				preload("res://src/sky_life.gd").flock(place)
			if kind == "hollow":
				moonfall_hollows.append(place)


func _build_vaults() -> void:
	for site in moonfall_hollows:
		if site.tier in [1, 3]:
			var vault = preload("res://src/vault.gd").new()
			add_child(vault)
			vault.setup(self, site, vaults.size())
			vaults.append(vault)
	atlas.setup(self)


## One hollow per game day. The order is identical on every peer.
func moonfall_site():
	if vaults.is_empty() or moonfall_hollows.is_empty():
		return null
	return moonfall_hollows[posmod(day - 1, moonfall_hollows.size())]


func vault_at(at: Vector3):
	for vault in vaults:
		if vault.contains(at):
			return vault
	return atlas.room_at(at)


func _refresh_moonfall() -> void:
	var active = moonfall_site()
	for hollow in moonfall_hollows:
		hollow.set_moonfall(hollow == active and moonfall_claimed < day)
	moonfall_shown = day


func _claim_moonfall(peer: int, c: Dictionary, pos: Vector3, title: Variant) -> void:
	var site = moonfall_site()
	if site == null or typeof(title) != TYPE_STRING or site.title != title:
		return
	if not title in c["found"] or pos.distance_to(site.cache.global_position) > 4.0:
		return
	if c.get("moonfall_day", -1) >= day:
		return
	# Record the claim and reward in the same character save part.
	c["moonfall_day"] = day
	var coins: int = 8 * site.tier
	count_coins("Moonfall", coins)
	_grant_all(peer, {"Coins": coins, "Glowcap": 1})
	saving.soon(saving.char_part(peer_key[peer]))
	field_event(peer, "moonfall", day)
	_notice(peer, "Moonfall at %s   +%d coins and a glowcap" % [title, coins])


## How poor a spot is for a place of this kind: under 400 will do, and less
## is better. A wreck wants a shore; the others want dry and fairly level
## ground.
func _place_score(kind: String, at: Vector2, region: int) -> float:
	if at.length() > terrain.SIZE * (0.48 if kind == "wreck" else 0.4) or terrain.region_at(at.x, at.y) != region or at.distance_to(terrain.start_point()) < 50.0:
		return 1000.0
	for town in towns:
		if Vector2(town.position.x, town.position.z).distance_to(at) < 70.0:
			return 1000.0
	for other in places:
		if Vector2(other.position.x, other.position.z).distance_to(at) < 110.0:
			return 1000.0
	var middle: float = terrain.height_at(at.x, at.y)
	var low: float = middle
	var high: float = middle
	var wet := false
	for n in 8:
		var b: float = n * TAU / 8.0
		var h: float = terrain.height_at(at.x + cos(b) * 4.5, at.y + sin(b) * 4.5)
		low = minf(low, h)
		high = maxf(high, h)
		wet = wet or terrain.height_at(at.x + cos(b) * 12.0, at.y + sin(b) * 12.0) < terrain.water_level - 0.2
	if kind == "wreck":
		if middle < terrain.water_level + 0.25 or middle > terrain.water_level + 1.3 or low < terrain.water_level + 0.05 or not wet:
			return 500.0
		return high - low
	if low < terrain.water_level + 1.8 or high > 22.0:
		return 1000.0
	return high - low


## The place at a spot, or null.
func place_at(point: Vector3, reach: float):
	for place in places:
		if Vector2(place.position.x - point.x, place.position.z - point.z).length() < reach:
			return place
	return null


## What is in a place's strongbox: coins, and goods of its region.
## The relic a place's strongbox holds for a character of this name, or "".
## It is settled by the two names alone, so it is the same every time and
## different for different people.
func relic_at(player_name: String, place) -> String:
	return Items.RELIC[place.tier] if (player_name + "/" + place.title).hash() % Balance.RELIC_ONE_IN == 0 else ""


## Server: one time in so many. In a test, never, unless the test says so.
func _rare(one_in: int) -> bool:
	if testing:
		return force_rare
	return live_rng.randi() % one_in == 0


## Server: true if that player carries one.
func carries(id: int, item: String) -> bool:
	var c = _char(id)
	return c != null and Items.has(c["inventory"], item)


## How far animals notice this player from, as a share of the usual.
func notice_scale(id: int) -> float:
	return Balance.CHARM_SIGHT if id != 0 and carries(id, "Quiet Charm") else 1.0


func place_loot(kind: String, tier: int) -> Dictionary:
	var loot := {"Coins": Balance.PLACE_COINS * tier}
	match kind:
		"camp":
			loot["Dried Meat"] = 2 + tier
			loot["Leather"] = 2 * tier
		"ruin":
			loot["Stone" if tier == 1 else Items.BAR[tier]] = 12 if tier == 1 else 3
		"wreck":
			loot[Items.WOOD[tier]] = 10
			loot["Fiber"] = 8
		"hollow":
			loot[Items.ORE[tier]] = 10 if tier == 1 else 6
			loot["Hide"] = 3
	return loot


## This game: say so when the player walks into a place, once each visit.
func _near_places(delta: float) -> void:
	place_timer -= delta
	if place_timer > 0.0:
		return
	place_timer = 0.5
	if vault_at(player.global_position) != null:
		place_near = ""
		return
	_near_tracks()
	# The map uncovers as the player goes.
	if Chart.uncover(chart, player.global_position, terrain.SIZE, Chart.SIGHT * (Balance.COMPASS_REACH if player.count("Old Compass") > 0 else 1.0)):
		chart_version += 1
	var place = place_at(player.global_position, PlaceScript.NEAR)
	var now: String = place.title if place != null else ""
	if now != "" and now != place_near:
		player.show_message("%s, %s" % [now, PlaceScript.WORDS[place.kind]], 4.0)
		# Having seen it, it goes on the map.
		if not place.known:
			place.known = true
			request("seen", now)
	place_near = now


## This game: which places the player here has searched, and which they
## have seen or heard of.
func _set_found(names: Array, known: Array) -> void:
	for place in places:
		place.searched = place.title in names
		place.known = place.title in known


@rpc("authority", "call_remote", "reliable")
func cl_found(names: Array, known: Array) -> void:
	_set_found(names, known)


## This game: the player's markers, and where they wake.
func _set_map(mine: Array, at: Vector3, bed: bool) -> void:
	marks = mine.duplicate(true)
	wake = at
	wake_bed = bed


@rpc("authority", "call_remote", "reliable")
func cl_map(mine: Array, at: Vector3, bed: bool) -> void:
	_set_map(mine, at, bed)


## Server: tell a player's game their markers and where they wake.
func _push_map(peer: int, c: Dictionary) -> void:
	if _is_local(peer):
		_set_map(c["marks"], c["spawn"], c["bed"])
	else:
		cl_map.rpc_id(peer, c["marks"], c["spawn"], c["bed"])


## Server: tell a player's game what they have searched and know of.
func _push_found(peer: int, c: Dictionary) -> void:
	if _is_local(peer):
		_set_found(c["found"], c["known"])
	else:
		cl_found.rpc_id(peer, c["found"], c["known"])


## The nearest place to a spot that a player has neither searched nor
## heard of, or null.
func place_lead(c: Dictionary, from: Vector3):
	var best = null
	for place in places:
		if place.title in c["found"] or place.title in c["known"]:
			continue
		if best == null or from.distance_squared_to(place.position) < from.distance_squared_to(best.position):
			best = place
	return best


## Which way one spot lies from another, in words. North is up the map.
static func compass(from: Vector3, to: Vector3) -> String:
	var words := ["north", "north-west", "west", "south-west", "south", "south-east", "east", "north-east"]
	return words[posmod(roundi(atan2(from.x - to.x, from.z - to.z) / (TAU / 8.0)), 8)]


## This game: a newcomer who has searched nowhere is told of the place they
## begin having heard of.
func _tell_lead() -> void:
	if testing:
		return
	for place in places:
		if place.searched:
			return
	for place in places:
		if place.known:
			player.show_message("They speak in town of %s, %s to the %s. It is marked on your map" % [place.title, PlaceScript.WORDS[place.kind], compass(player.global_position, place.position)], 9.0)
			return


## This game: show what is written at a place and, when its strongbox has
## just been searched, where the note inside it leads.
func show_note(title: String, lead: String) -> void:
	for place in places:
		if place.title != title:
			continue
		var text: String = PlaceScript.LORE[place.kind][place.tier]
		for other in places:
			if other.title == lead:
				text += "\n\nA note in the strongbox tells of %s, %s to the %s. It is marked on your map." % [lead, PlaceScript.WORDS[other.kind], compass(place.position, other.position)]
		hud.open_note(title, text)


@rpc("authority", "call_remote", "reliable")
func cl_note(title: String, lead: String) -> void:
	show_note(title, lead)


## Put each town on the nearest fairly level ground to where it is meant to
## be. Nothing random is used, so every game agrees.
func _build_towns() -> void:
	var start: Vector2 = terrain.start_point()
	for entry in TOWNS:
		var want: Vector2 = start + entry[1]
		var best: Vector2 = want
		var best_rough: float = INF
		for ring in 12:
			# All other penalties are non-negative. Ties keep the earlier
			# site, and every direction at radius zero is the same point.
			if ring * 0.5 >= best_rough:
				break
			for step in (1 if ring == 0 else 12):
				var a: float = step * TAU / 12.0
				var at: Vector2 = want + Vector2(cos(a), sin(a)) * ring * 5.0
				var low: float = INF
				var high: float = -INF
				for n in 9:
					var b: float = n * TAU / 8.0
					var reach: float = 0.0 if n == 8 else TownScript.RADIUS * 0.7
					var h: float = terrain.height_at(at.x + cos(b) * reach, at.y + sin(b) * reach)
					low = minf(low, h)
					high = maxf(high, h)
				# Dry, not too high, and as flat as can be found nearby.
				var rough: float = high - low + ring * 0.5 + (100.0 if low < 1.2 or high > 12.0 else 0.0)
				if terrain.region_at(at.x, at.y) != entry[2]:
					rough += 100.0
				if rough < best_rough:
					best_rough = rough
					best = at
		var town = TownScript.new()
		add_child(town)
		town.position = Vector3(best.x, terrain.height_at(best.x, best.y), best.y)
		town.setup(entry[0], terrain, dedicated, entry[2])
		if entry[2] == 1:
			starters.append(towns.size())
		towns.append(town)
	terrain.bare = trodden
	terrain.paving_near = _paving_near


## Skip individual paving tests when the entire cell misses every town.
func _paving_near(origin: Vector3) -> bool:
	var reach := 40.0 + TerrainScript.GRASS_CELL * 0.5
	for town in towns:
		var centre: Vector3 = town.position
		if absf(origin.x - centre.x) <= reach and absf(origin.z - centre.z) <= reach:
			return true
	return false


## True where a town has worn the grass away.
func trodden(x: float, z: float) -> bool:
	for town in towns:
		var from := Vector2(x - town.position.x, z - town.position.z)
		if absf(from.x) < 40.0 and absf(from.y) < 40.0 and TownScript.paved(from):
			return true
	return false


## The menu shares a short-lived result for each station in one refresh.
## Requests always supply just the authoritative position and recheck it.
func _station_near(kind: String, at: Vector3, stations: Variant) -> bool:
	if stations == null:
		return near_structure(kind, at, 6.0)
	if not stations.has(kind):
		stations[kind] = near_structure(kind, at, 6.0)
	return stations[kind]


## Why something owned cannot be mended right now, or "" if it can.
func repair_problem(recipe: Dictionary, inventory: Dictionary, wear: Dictionary, at: Vector3, stations: Variant = null) -> String:
	var item: String = recipe["item"]
	var most: int = Items.max_uses(item)
	if most == 0 or not Items.has(inventory, item) or int(wear.get(item, most)) >= most:
		return "Not worn"
	if recipe["station"] != "" and not _station_near(recipe["station"], at, stations):
		return "Needs a %s close by" % StructureScript.PIECES[recipe["station"]]["name"].to_lower()
	if not Items.can_afford(inventory, Items.repair_cost(recipe)):
		return "Not enough materials"
	return ""


## Server: a wolf has started hunting; put the wolves around it on edge so
## they join in.
func rouse_pack(wolf) -> void:
	for other in creatures:
		if other != wolf and other.kind == CreatureScript.Kind.WOLF and other.is_alive() and not other.is_tame():
			if other.global_position.distance_to(wolf.global_position) < 30.0:
				other.alert = 8.0


## Why this recipe cannot be made right now, or "" if it can. Used by the
## menu to grey things out and by the server to decide.
func craft_problem(recipe: Dictionary, inventory: Dictionary, skills: Dictionary, at: Vector3, stations: Variant = null) -> String:
	if recipe["once"] and Items.has(inventory, Gear.crafted(recipe["item"], skills)):
		return "Owned"
	# Anyone can smelt; it is making tools from the bars that takes skill.
	var need: int = Skills.CRAFT_LEVEL[recipe["tier"]] if recipe["once"] else 1
	if Skills.level_of(skills, "Crafting") < need:
		return "Needs Crafting level %d" % need
	if recipe["station"] != "" and not _station_near(recipe["station"], at, stations):
		return "Needs a %s close by" % StructureScript.PIECES[recipe["station"]]["name"].to_lower()
	if not Items.can_afford(inventory, recipe["cost"]):
		return "Not enough materials"
	return ""


func send_player_state(pos: Vector3, yaw: float) -> void:
	if not is_host and received_spawn:
		srv_move.rpc_id(1, pos, yaw)


func request_harvest(id: int) -> void:
	if is_host:
		_harvest(1, id)
	else:
		srv_harvest.rpc_id(1, id)


func request_attack(index: int) -> void:
	if is_host:
		_attack(1, index)
	else:
		srv_attack.rpc_id(1, index)


func request_place(kind: String, pos: Vector3, yaw: float) -> void:
	if multiplayer.is_server():
		_place(1, kind, pos, yaw)
	else:
		srv_place.rpc_id(1, kind, pos, yaw)


func request_feed(index: int) -> void:
	if is_host:
		_feed(1, index)
	else:
		srv_feed.rpc_id(1, index)


## Ask the server to do something for this player: "craft", "cook", "eat",
## "drink", "bandage", "bed", "cast", and so on. See `_do`.
func request(action: String, arg: Variant = null) -> void:
	# Local safety catch for voluntary sales, transfers and dismantling.
	if not Settings.protected_items.is_empty() and arg is Array and arg.size() >= 2:
		var item := ""
		match action:
			"town_sell":
				item = arg[0]
			"chest_put":
				item = arg[1]
			"offer":
				if arg[0] == "sell":
					item = arg[1]
			"trade_add":
				if arg[1] > 0:
					item = arg[0]
			"gear":
				if arg[1] == "salvage":
					item = arg[0]
			"commons":
				if arg[0] == "sell" and arg.size() == 5 and arg[2] is int and arg[2] >= 0 and arg[2] < commons.GOODS.size():
					item = commons.GOODS[arg[2]]
				elif arg[0] == "accept" and arg.size() == 5:
					item = arg[3]
		if item in Settings.protected_items:
			player.show_message("Unlock %s in your pack first" % item,3.0)
			return
	if is_host:
		_do(1, action, arg)
	else:
		srv_do.rpc_id(1, action, arg)


func request_command(index: int) -> void:
	if multiplayer.is_server():
		_command(1, index)
	else:
		srv_command.rpc_id(1, index)


func request_remove(id: int) -> void:
	if multiplayer.is_server():
		_remove(1, id)
	else:
		srv_remove.rpc_id(1, id)


## Server: an animal at `from` has bitten someone.
func damage_player(id: int, amount: float, source: String, from: Variant = null, attacker: int = -1) -> void:
	combat.wild_hit(id, amount, "A %s attacks you" % source.to_lower(), from, attacker)


## A ring of tall stones round the place a great beast keeps to, so that it
## can be found, and seen from a way off.
func _build_lair(at: Vector3) -> void:
	var stone: Material = Mat.shader("res://shaders/rock.gdshader")
	for i in 7:
		var angle: float = TAU * i / 7.0 + 0.3
		var tall: float = 3.6 + 1.5 * absf(sin(i * 2.1))
		var spot := Vector3(at.x + cos(angle) * 11.0, 0.0, at.z + sin(angle) * 11.0)
		spot.y = terrain.height_at(spot.x, spot.z) - 0.4
		var body := StaticBody3D.new()
		body.position = spot
		body.rotation = Vector3(0.07 * sin(i * 1.7), -angle, 0.09 * cos(i * 2.9))
		add_child(body)
		# A boulder drawn out tall and narrow. Its mesh runs from 0.34 below
		# its middle to about 0.8 above.
		var up: float = tall / 1.14
		var slab: MeshInstance3D = Mat.add_mesh(body, Mat.rock(i), stone, Vector3(0.0, 0.34 * up, 0.0), Vector3(0.62, up, 1.05), Vector3(0.0, i * 1.3, 0.0))
		var grey: float = 0.3 + 0.05 * (i % 3)
		slab.set_instance_shader_parameter("tint", Color(grey, grey, grey * 1.08))
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.8, tall, 1.2)
		shape.shape = box
		shape.position.y = tall * 0.5
		body.add_child(shape)


## A den: three boulders leaning together over a dark hollow, a little way
## behind where the pack or the bear lives. Wolves leave bones about.
func _build_den(at: Vector3, kind: int) -> void:
	var big: float = 1.5 if kind == CreatureScript.Kind.BEAR else 1.0
	var stone: Material = Mat.shader("res://shaders/rock.gdshader")
	var body := StaticBody3D.new()
	body.position = Vector3(at.x, terrain.height_at(at.x, at.z - 3.4 * big) - 0.3, at.z - 3.4 * big)
	add_child(body)
	dens.append({"at": at, "kind": kind, "node": body})
	for i in 3:
		var side: float = (i - 1) * 1.25 * big
		var scl: float = (1.7 if i == 1 else 1.25) * big
		var rock: MeshInstance3D = Mat.add_mesh(body, Mat.rock(i + kind), stone, Vector3(side, 0.34 * scl, 0.0 if i == 1 else 0.6 * big), Vector3(scl, scl * (1.15 if i == 1 else 0.9), scl), Vector3(0.0, i * 1.9 + kind, 0.0))
		rock.set_instance_shader_parameter("tint", Color(0.3, 0.29, 0.28))
		rock.visibility_range_end = 260.0
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.02, 0.02, 0.025)
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Mat.add_mesh(body, Mat.sphere(), dark, Vector3(0.0, 0.45 * big, 1.05 * big), Vector3(1.0, 0.8, 0.6) * big).visibility_range_end = 120.0
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.3 * big
	shape.shape = ball
	shape.position.y = 0.6 * big
	body.add_child(shape)
	if kind == CreatureScript.Kind.WOLF:
		var bone := StandardMaterial3D.new()
		bone.albedo_color = Color(0.86, 0.83, 0.74)
		for i in 5:
			var a: float = i * 2.4 + at.x
			var lies := Vector3(cos(a) * (1.5 + i * 0.5), 0.0, 3.4 + sin(a) * (1.2 + i * 0.3))
			lies.y = terrain.height_at(body.position.x + lies.x, body.position.z + lies.z) - body.position.y + 0.04
			Mat.add_mesh(body, Mat.box(Vector3(0.5, 0.06, 0.07)), bone, lies, Vector3.ONE, Vector3(0.0, a * 1.7, 0.0)).visibility_range_end = 60.0


## Tracks out from a herd's ground or a den: each lot points to the one
## nearer in, and the nearest points home.
func _lay_tracks(kind: int, home: Vector3, number: int, emberhide: bool = false) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 9100 + number
	var a: float = own.randf() * TAU
	var to: Vector3 = home
	for out in Balance.TRACK_STEPS:
		a += own.randf_range(-0.35, 0.35)
		var at := Vector3(home.x + cos(a) * out, 0.0, home.z + sin(a) * out)
		at.y = terrain.height_at(at.x, at.z)
		if at.y < terrain.water_level + 0.4:
			break
		# None are left in a market town.
		if town_at(at, 4.0) != "":
			continue
		tracks.append({"emberhide": emberhide, "at": at, "to": to, "home": home, "kind": kind, "node": null, "told": -100000})
		to = at


func track_text(track: Dictionary) -> String:
	var animal: String = "Emberhide bear" if track.get("emberhide", false) else CreatureScript.NAME[track["kind"]]
	return "%s tracks. They lead %s" % [animal, compass(track["at"], track["to"])]


## This game: draw the tracks near the player, and say what they are when
## the player walks over them.
func _near_tracks() -> void:
	var here: Vector3 = player.global_position
	var now: int = Time.get_ticks_msec()
	for track in tracks:
		var d: float = Vector2(track["at"].x - here.x, track["at"].z - here.z).length()
		if d < 90.0 and track["node"] == null:
			track["node"] = _draw_tracks(track)
		elif d > 130.0 and track["node"] != null:
			track["node"].queue_free()
			track["node"] = null
		if d < Balance.TRACK_NEAR and absf(track["at"].y - here.y) < 4.0 and now - track["told"] > 90000:
			track["told"] = now
			if not testing:
				player.show_message(track_text(track), 4.0)


func _draw_tracks(track: Dictionary) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = track["at"]
	var way: Vector3 = track["to"] - track["at"]
	way.y = 0.0
	way = way.normalized()
	var side: Vector3 = way.rotated(Vector3.UP, PI * 0.5)
	# The size of each kind's print, for those that leave tracks.
	var big: float = [0.24, 0.0, 0.22, 0.0, 0.0, 0.42, 0.24, 0.34, 0.0, 0.0, 0.0, 0.0, 0.0, 0.4, 0.27, 0.0][track["kind"]]
	for n in 9:
		var at: Vector3 = way * (n * big * 2.6 - big * 10.0) + side * big * (0.55 if n % 2 == 0 else -0.55)
		var print_ := Decal.new()
		print_.texture_albedo = _print_texture(track["kind"])
		if track.get("emberhide", false):
			print_.texture_emission = print_.texture_albedo
			print_.modulate = Color(1.0, 0.32, 0.08)
			print_.emission_energy = 12.0
		print_.size = Vector3(big, 1.6, big)
		at.y = terrain.height_at(track["at"].x + at.x, track["at"].z + at.z) - track["at"].y
		print_.position = at
		print_.rotation.y = atan2(-way.x, -way.z)
		print_.distance_fade_enabled = true
		print_.distance_fade_begin = 50.0
		print_.distance_fade_length = 30.0
		root.add_child(print_)
	return root


## A hoof, a paw, or a bear's foot, pressed dark into the ground. The toes
## are at the top, which a decal turns to the way the animal went.
func _print_texture(kind: int) -> ImageTexture:
	var which: int = 2 if kind == CreatureScript.Kind.BEAR else (1 if kind == CreatureScript.Kind.WOLF else 0)
	if print_textures.has(which):
		return print_textures[which]
	# Each mark: middle x, middle y, half width, half height, out of 1.
	var marks: Array = [
		[[0.36, 0.5, 0.13, 0.36], [0.64, 0.5, 0.13, 0.36]],
		[[0.5, 0.66, 0.24, 0.2], [0.2, 0.38, 0.09, 0.12], [0.4, 0.2, 0.09, 0.12], [0.6, 0.2, 0.09, 0.12], [0.8, 0.38, 0.09, 0.12]],
		[[0.5, 0.64, 0.3, 0.28], [0.16, 0.26, 0.07, 0.09], [0.33, 0.14, 0.07, 0.09], [0.5, 0.1, 0.07, 0.09], [0.67, 0.14, 0.07, 0.09], [0.84, 0.26, 0.07, 0.09]]][which]
	var image := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var u: float = (x + 0.5) / 48.0
			var v: float = (y + 0.5) / 48.0
			var deep := 0.0
			for mark in marks:
				var r: float = Vector2((u - mark[0]) / mark[2], (v - mark[1]) / mark[3]).length()
				deep = maxf(deep, 1.0 - smoothstep(0.7, 1.0, r))
			image.set_pixel(x, y, Color(0.07, 0.05, 0.04, deep * 0.85))
	print_textures[which] = ImageTexture.create_from_image(image)
	return print_textures[which]


## Where a new animal of this kind should appear. Predators start well away
## from where players begin. Animals coming back do so out of sight and in
## their own region (`region` 0 means anywhere).
func creature_point(kind: int, avoid_players: bool, region: int = 0) -> Vector3:
	var r: RandomNumberGenerator = live_rng if avoid_players else rng
	var point := Vector3.ZERO
	var homes: Array = Balance.CREATURE_REGIONS[kind]
	if region >= Realms.FIRST_REGION:
		# An animal of a moon comes back on its own moon.
		var there: Vector3 = Vector3.ZERO
		for attempt in 30:
			there = moon_point(Realms.realm_of_region(region), r)
			if not avoid_players:
				break
			var near: Dictionary = nearest_player(there)
			if near["id"] == 0 or near["pos"].distance_to(there) > 35.0:
				break
		return there
	for attempt in 60:
		match kind:
			CreatureScript.Kind.DEER:
				point = _random_land_point(1.0, 9.0, 12.0, r)
			CreatureScript.Kind.BOAR:
				point = _random_land_point(1.0, 9.0, 38.0, r)
			CreatureScript.Kind.WOLF, CreatureScript.Kind.CAT:
				point = _random_land_point(2.0, 16.0, 55.0, r)
			_:
				point = _random_land_point(1.0, 16.0, 38.0, r)
		# Some animals keep to their own regions.
		if not homes.is_empty() and not terrain.region_at(point.x, point.z) in homes:
			continue
		# A great beast's lair is well away from any market town.
		if kind in CreatureScript.GREAT and town_at(point, 150.0) != "":
			continue
		if not avoid_players:
			break
		var who: Dictionary = nearest_player(point)
		if (who["id"] == 0 or who["pos"].distance_to(point) > 35.0) and (region == 0 or terrain.region_at(point.x, point.z) == region):
			break
	return point


# --- Building ---------------------------------------------------------------

## Where a piece would go if the player aimed at `point`, and whether it fits.
## House pieces snap to the grid and to the height of the house they join.
func snap_piece(kind: String, point: Vector3, forward: Vector3, has_hit: bool, normal: Vector3, player_yaw: float, turns: int) -> Dictionary:
	var pos := point
	var yaw := 0.0
	var ok := true
	var why := ""
	if not StructureScript.PIECES[kind]["grid"]:
		yaw = player_yaw + turns * PI * 0.5
		ok = has_hit and normal.y > 0.7
		if not has_hit:
			pos.y = terrain.height_at(pos.x, pos.z)
		if kind in StructureScript.LINED:
			var joined: Array = line_snap(pos, yaw)
			pos = joined[0]
			yaw = joined[1]
			ok = ok or joined[2]
	else:
		var g: float = StructureScript.GRID
		var flat := Vector3(forward.x, 0.0, forward.z).normalized()
		var walling: bool = kind in StructureScript.WALLS or kind in StructureScript.DOORS
		# Nudge off the surface so a point on a boundary picks a clear side.
		var q := point
		# A floor aimed at the face of a wall goes on the near side of it,
		# which is how the floor above a room is laid from inside it.
		if has_hit:
			q += flat * (-0.1 if walling or absf(normal.y) < 0.5 else 0.3)
		var cx: float = roundf(q.x / g) * g
		var cz: float = roundf(q.z / g) * g
		pos = Vector3(cx, 0.0, cz)
		if walling:
			# Walls stand on whichever edge of the square is nearest the aim.
			var dx: float = q.x - cx
			var dz: float = q.z - cz
			if absf(dx) > absf(dz):
				pos.x += g * 0.5 * (1.0 if dx >= 0.0 else -1.0)
				yaw = PI * 0.5
			else:
				pos.z += g * 0.5 * (1.0 if dz >= 0.0 else -1.0)
		elif kind in ["roof","ridge"]:
			yaw = (turns % 2) * PI * 0.5
		elif kind == "stairs":
			yaw = turns * PI * 0.5
		# Aiming high, at the top of a wall or at the floor above, builds on
		# the storey above.
		var base: float = build_level(pos)
		var up: float = point.y - base if has_hit else 0.0
		var storey: int = 1 if up > {"floor": 2.0, "flagstone": 2.0, "roof": 3.6, "ridge": 3.6}.get(kind, 2.6) else 0
		# Standing upstairs and aiming out past the edge still builds up there.
		if not has_hit and player.global_position.y - base > 2.0:
			storey = 1
		pos.y = base + storey * StructureScript.STOREY
		ok = terrain.height_at(pos.x, pos.z) > terrain.water_level + 0.2 and not occupied.has(_slot_key(kind, pos))
		if ok:
			why = fit_problem(kind, pos, yaw)
			ok = why == ""
	if why == "":
		why = site_problem(kind, pos, my_civ())
	if Skills.level_of(player.skills, "Building") < StructureScript.level_for(kind):
		why = "You need Building level %d for this" % StructureScript.level_for(kind)
	if pos.distance_to(player.global_position) > MAX_BUILD_DISTANCE or why != "":
		ok = false
	return {"pos": pos, "yaw": yaw, "ok": ok, "why": why}


## What stops a house piece fitting where it would snap to, or "". A door
## needs a doorway; a floor above the ground needs a wall under one of its
## edges or a floor beside it, and not stairs coming up through it; a wall
## up there needs a floor beside it or a wall below.
func fit_problem(kind: String, pos: Vector3, yaw: float) -> String:
	var g: float = StructureScript.GRID
	var below: Vector3 = pos - Vector3(0.0, StructureScript.STOREY, 0.0)
	if kind in StructureScript.DOORS:
		var frame: int = occupied.get(_slot_key("wall", pos), -1)
		if not structures.has(frame) or not structures[frame].kind in StructureScript.DOORWAYS:
			return "A door hangs in a doorway"
		return ""
	var upper: bool = absf(pos.y - build_level(pos)) > 1.0
	if not upper:
		return ""
	if kind in ["floor","flagstone"]:
		if occupied.has(_slot_key("stairs", below)):
			return "The stairs come up here"
		for side in [Vector3(g * 0.5, 0.0, 0.0), Vector3(-g * 0.5, 0.0, 0.0), Vector3(0.0, 0.0, g * 0.5), Vector3(0.0, 0.0, -g * 0.5)]:
			if occupied.has(_slot_key("wall", below + side)) or occupied.has(_slot_key("floor", pos + side * 2.0)):
				return ""
		return "A floor up there needs a wall under it or a floor beside it"
	if kind in StructureScript.WALLS:
		var across: Vector3 = Vector3(g * 0.5, 0.0, 0.0) if absf(yaw) > 0.1 else Vector3(0.0, 0.0, g * 0.5)
		if occupied.has(_slot_key("wall", below)) or occupied.has(_slot_key("floor", pos + across)) or occupied.has(_slot_key("floor", pos - across)):
			return ""
		return "A wall up there needs a floor beside it or a wall below"
	return ""


## Floor height for a new house piece: level with the first floor of the
## nearest house, or just above the ground for the first piece.
func build_level(pos: Vector3) -> float:
	var best: float = 6.5
	var level: float = ceilf((terrain.height_at(pos.x, pos.z) + 0.1) / 0.25) * 0.25
	var found := false
	for node in structures.values():
		if not StructureScript.PIECES[node.kind]["grid"]:
			continue
		var d: float = Vector2(node.position.x - pos.x, node.position.z - pos.z).length()
		if d < best:
			best = d
			level = node.position.y
			found = true
	if found:
		# The nearest piece may be upstairs: the house's first floor is the
		# lowest piece near it that is a whole number of storeys below.
		for node in structures.values():
			if not StructureScript.PIECES[node.kind]["grid"] or Vector2(node.position.x - pos.x, node.position.z - pos.z).length() > best + 4.5:
				continue
			var down: float = (level - node.position.y) / StructureScript.STOREY
			if down > 0.5 and absf(down - roundf(down)) < 0.01:
				level = node.position.y
	return level


## Where a rampart or gate aimed at `pos` would go: on the end of one that
## is near, straight on or turning a corner, or else where it was aimed.
## Returns the place, the way it faces, and whether it joined a line.
func line_snap(pos: Vector3, yaw: float) -> Array:
	var best: float = 2.6
	var out: Array = [pos, yaw, false]
	for node in structures.values():
		if not node.kind in StructureScript.LINED or node.position.distance_to(pos) > 14.0:
			continue
		var along := Vector3(cos(node.rotation.y), 0.0, -sin(node.rotation.y))
		var across := Vector3(along.z, 0.0, -along.x)
		for side in [-1.0, 1.0]:
			var end: Vector3 = node.position + along * side * 3.0
			for to in [[along * side, 0.0], [across, PI * 0.5], [-across, PI * 0.5]]:
				var at: Vector3 = end + to[0] * 3.0
				var far: float = Vector2(at.x - pos.x, at.z - pos.z).length()
				if far < best:
					best = far
					at.y = terrain.height_at(at.x, at.z)
					out = [at, node.rotation.y + to[1], true]
	return out


func _slot_key(kind: String, pos: Vector3) -> String:
	var group: String = StructureScript.slot_group(kind)
	return "%s:%d:%d:%d" % [group, roundi(pos.x * 2.0), roundi(pos.y * 4.0), roundi(pos.z * 2.0)]


func _add_structure(id: int, kind: String, pos: Vector3, yaw: float, owner_id: int) -> void:
	var node = StructureScript.new()
	node.id = id
	node.owner_id = owner_id
	node.setup(kind)
	add_child(node)
	node.position = pos
	node.rotation.y = yaw
	structures[id] = node
	node.since = cal_day()
	weather_day = -1
	if kind == "campfire":
		fires[id] = pos
	if kind == "plot":
		plots[id] = node
	if kind == "glasshouse":
		homes.canopy(node,true)
	if StructureScript.PIECES[kind]["grid"]:
		occupied[_slot_key(kind, pos)] = id


# --- Messages between games -------------------------------------------------

func _join_server(key: String) -> void:
	# Both messages are reliable and ordered. Older servers ignore actions
	# before admission, so the original name and character key stay intact.
	srv_do.rpc_id(1, "protocol", NET_VERSION)
	srv_join.rpc_id(1, local_name, key)


@rpc("any_peer", "call_remote", "reliable")
func srv_join(player_name: String, key: String) -> void:
	if not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if peer_key.has(id) or joining_peers.has(id):
		return
	if peer_versions.get(id, 0) != NET_VERSION:
		_turn_away(id, "This world needs a different game version. Update your game to join.")
		return
	var clean: String = player_name.strip_edges().substr(0, 20)
	if clean == "":
		clean = "Player"
	var barred: String = admin.banned(clean, accounts.find(clean).get("key", "") if accounts_on else key, admin.address_of(id))
	if barred != "":
		admin.note("%s was turned away from %s: banned" % [clean, admin.address_of(id)])
		_turn_away(id, barred)
		return
	if not accounts_on:
		_schedule_join(id, _admit.bind(id, clean, key.substr(0, 64)))
		return
	# A world that keeps accounts: the name must be shown to be theirs.
	var problem: String = AccountsScript.name_problem(clean)
	if problem == "" and accounts.shut(clean):
		problem = "Too many wrong passwords for the name %s. Try again in a few minutes." % clean
	var account: Dictionary = accounts.find(clean)
	if problem == "" and not account.is_empty() and account["key"] in peer_key.values():
		problem = "%s is already playing here. If that was you, wait half a minute and join again." % account["name"]
	if problem != "":
		_turn_away(id, problem)
		return
	var once: PackedByteArray = Crypto.new().generate_random_bytes(16)
	pending[id] = {"name": clean, "once": once, "pc_key": key.substr(0, 64)}
	# No salt means the name is free, and theirs if they send a password for it.
	cl_challenge.rpc_id(id, account.get("salt", PackedByteArray()), account.get("stirs", 0), once)


## The server wants to know this name is ours. The password is never sent:
## see accounts.gd for what is.
@rpc("authority", "call_remote", "reliable")
func cl_challenge(salt: PackedByteArray, stirs: int, once: PackedByteArray) -> void:
	var free: bool = salt.is_empty()
	if password != "" and account_mode == "login" and free:
		_turned_away("There is no account named %s in that world yet. Choose Create account on the start screen to make one." % local_name)
	elif password != "" and account_mode == "create" and not free:
		_turned_away("The name %s already has an account in that world. Log in instead, or choose another name." % local_name)
	elif password == "":
		_turned_away("This world keeps accounts. Type a password on the start screen: the one you chose here before, or a new one to make the name %s yours." % local_name)
	elif salt.is_empty():
		var fresh: PackedByteArray = Crypto.new().generate_random_bytes(16)
		srv_register.rpc_id(1, fresh, AccountsScript.STIRS, AccountsScript.scramble(AccountsScript.key_from(password, fresh, AccountsScript.STIRS)))
	else:
		srv_login.rpc_id(1, AccountsScript.answer(AccountsScript.key_from(password, salt, clampi(stirs, 1, 200000)), once, local_name.strip_edges().substr(0, 20)))


## The player of a world hosted from this game, which keeps accounts: their
## account is checked, or made, here. Gives the character's key, or "" when
## they are turned away (and says why).
var _local_account_key := ""
var _local_made := false


func _local_account() -> String:
	var clean: String = local_name.strip_edges().substr(0, 20)
	var account: Dictionary = accounts.find(clean)
	var problem: String = AccountsScript.name_problem(clean)
	if problem == "" and password.length() < 6:
		problem = "A password needs at least six letters."
	elif problem == "" and account.is_empty() and account_mode == "login":
		problem = "There is no account named %s in this world yet. Choose Create account on the start screen to make one." % clean
	elif problem == "" and not account.is_empty() and account_mode == "create":
		problem = "The name %s already has an account in this world. Log in instead, or choose another name." % account["name"]
	elif problem == "" and not account.is_empty() and AccountsScript.scramble(AccountsScript.key_from(password, account["salt"], clampi(account["stirs"], 1, 200000))) != account["stored"]:
		problem = "Wrong password for %s in this world." % account["name"]
	if problem != "":
		_turned_away.call_deferred(problem)
		return ""
	if account.is_empty():
		# A character played on this PC before the world kept accounts goes
		# with the first account made here.
		var key: String = "account:" + clean.to_lower()
		if my_key.length() >= 16 and characters.has(my_key) and not accounts.owns(my_key):
			key = my_key
		var salt: PackedByteArray = Crypto.new().generate_random_bytes(16)
		accounts.make(clean, salt, AccountsScript.STIRS, AccountsScript.scramble(AccountsScript.key_from(password, salt, AccountsScript.STIRS)), key, day)
		saving.soon(saving.name_part(clean.to_lower()))
		admin.note("%s is a new account" % clean)
		account = accounts.find(clean)
		_local_made = true
	_local_account_key = account["key"]
	return _local_account_key


## This game: change the password of the name being played. The server
## asks a fresh question that only the old password answers, and is sent
## what to keep of the new one. Neither password is sent.
func change_password(old: String, new: String) -> void:
	if new.length() < 6:
		player.show_message("A password needs at least six letters")
		return
	if multiplayer.is_server():
		_change_own_password(old, new)
		return
	repass_words = [old, new]
	srv_repass_ask.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func srv_repass_ask() -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not peer_key.has(id):
		return
	var account: Dictionary = accounts.find(player_names.get(id, "")) if accounts_on else {}
	if account.is_empty():
		_notice(id, "This world keeps no accounts, so there is no password to change")
		return
	repass[id] = Crypto.new().generate_random_bytes(16)
	cl_repass.rpc_id(id, account["salt"], account["stirs"], repass[id])


@rpc("authority", "call_remote", "reliable")
func cl_repass(salt: PackedByteArray, stirs: int, once: PackedByteArray) -> void:
	if repass_words.size() != 2:
		return
	var words: Array = repass_words
	repass_words = []
	var fresh: PackedByteArray = Crypto.new().generate_random_bytes(16)
	var proof: PackedByteArray = AccountsScript.answer(AccountsScript.key_from(words[0], salt, clampi(stirs, 1, 200000)), once, local_name.strip_edges().substr(0, 20).to_lower())
	srv_repass.rpc_id(1, proof, fresh, AccountsScript.STIRS, AccountsScript.scramble(AccountsScript.key_from(words[1], fresh, AccountsScript.STIRS)))


@rpc("any_peer", "call_remote", "reliable")
func srv_repass(reply: PackedByteArray, salt: PackedByteArray, stirs: int, stored: PackedByteArray) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not repass.has(id) or not peer_key.has(id):
		return
	var once: PackedByteArray = repass[id]
	repass.erase(id)
	var title: String = player_names.get(id, "").to_lower()
	var account: Dictionary = accounts.find(title)
	if account.is_empty():
		return
	if accounts.shut(title) or not accounts.right(title, once, reply):
		accounts.miss(title)
		admin.note("%s gave a wrong password when changing it" % account["name"])
		_notice(id, "That is not your password as it stands. Nothing was changed")
		return
	if salt.size() != 16 or stored.size() != 32 or stirs < 1 or stirs > 200000:
		return
	account["salt"] = salt
	account["stirs"] = stirs
	account["stored"] = stored
	saving.soon(saving.name_part(title))
	admin.note("%s changed their password" % account["name"])
	_notice(id, "Your password is changed. Type the new one on the start screen next time you join")


## This game hosts: the player's own account is here, so it is changed here.
func _change_own_password(old: String, new: String) -> void:
	var account: Dictionary = accounts.find(player_names.get(1, local_name)) if accounts_on and not dedicated else {}
	if account.is_empty():
		player.show_message("This world keeps no accounts, so there is no password to change")
		return
	if AccountsScript.scramble(AccountsScript.key_from(old, account["salt"], clampi(account["stirs"], 1, 200000))) != account["stored"]:
		player.show_message("That is not your password as it stands. Nothing was changed")
		return
	var salt: PackedByteArray = Crypto.new().generate_random_bytes(16)
	account["salt"] = salt
	account["stirs"] = AccountsScript.STIRS
	account["stored"] = AccountsScript.scramble(AccountsScript.key_from(new, salt, AccountsScript.STIRS))
	saving.soon(saving.name_part(account["name"].to_lower()))
	admin.note("%s changed their password" % account["name"])
	player.show_message("Your password is changed. Type the new one on the start screen next time")


## Never build an entire wave of characters in the network poll. Keep
## account checks and mutation together so queued logins see earlier joins.
func _schedule_join(id: int, finish: Callable) -> void:
	if not dedicated:
		finish.call()
		return
	joining_peers[id] = finish
	peak_waiting = maxi(peak_waiting, joining_peers.size())


func _drain_joins() -> void:
	join_frame_pending = true
	var start := Time.get_ticks_usec()
	# One snapshot per frame bounds the work even when many arrive together.
	var id: int = joining_peers.keys()[0]
	var finish: Callable = joining_peers[id]
	joining_peers.erase(id)
	if id in multiplayer.get_peers() and not peer_key.has(id):
		finish.call()
	peak_join_us = maxi(peak_join_us, Time.get_ticks_usec() - start)


## A free name and what to keep of a password for it.
@rpc("any_peer", "call_remote", "reliable")
func srv_register(salt: PackedByteArray, stirs: int, stored: PackedByteArray) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not pending.has(id):
		return
	var asked: Dictionary = pending[id]
	pending.erase(id)
	if salt.size() != 16 or stored.size() != 32:
		_turn_away(id, "Invalid registration data")
		return
	_schedule_join(id, _finish_register.bind(id, asked, salt, stirs, stored))


func _finish_register(id: int, asked: Dictionary, salt: PackedByteArray, stirs: int, stored: PackedByteArray) -> void:
	# A character played from this PC before the world kept accounts goes
	# with the first name made from that PC.
	var key: String = "account:" + asked["name"].to_lower()
	var old: String = asked["pc_key"]
	if old.length() >= 16 and characters.has(old) and not accounts.owns(old) and old not in peer_key.values():
		key = old
	if not accounts.make(asked["name"], salt, stirs, stored, key, day):
		_turn_away(id, "The name %s has just been taken. Choose another." % asked["name"])
		return
	saving.soon(saving.name_part(asked["name"].to_lower()))
	admin.note("%s is a new account" % asked["name"])
	_admit(id, asked["name"], key)
	# Every new account gets a game wallet on BOING, if the world has BOING.
	boing.make_wallet(key)
	_notice(id, "The name %s is now yours in this world. Keep the password safe: it cannot be got back." % asked["name"])


## The answer to cl_challenge from someone who says the name is theirs.
@rpc("any_peer", "call_remote", "reliable")
func srv_login(reply: PackedByteArray) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not pending.has(id):
		return
	var asked: Dictionary = pending[id]
	pending.erase(id)
	_schedule_join(id, _finish_login.bind(id, asked, reply if reply.size() == 32 else PackedByteArray()))


func _finish_login(id: int, asked: Dictionary, reply: PackedByteArray) -> void:
	var account: Dictionary = accounts.find(asked["name"])
	if account.is_empty() or accounts.shut(asked["name"]) or not accounts.right(asked["name"], asked["once"], reply):
		accounts.miss(asked["name"])
		admin.note("Wrong password for %s from %s" % [asked["name"], admin.address_of(id)])
		_turn_away(id, "Wrong password for the name %s. If the name is not yours, choose another." % asked["name"])
	elif account["key"] in peer_key.values():
		_turn_away(id, "%s is already playing here. If that was you, wait half a minute and join again." % account["name"])
	else:
		accounts.wrong.erase(asked["name"].to_lower())
		_admit(id, account["name"], account["key"])


## Server: tell a game why it cannot come in, and close the door behind it.
func _turn_away(id: int, reason: String) -> void:
	joining_peers.erase(id)
	pending.erase(id)
	cl_turned_away.rpc_id(id, reason)
	await get_tree().create_timer(1.5).timeout
	if id in multiplayer.get_peers() and not peer_key.has(id):
		multiplayer.multiplayer_peer.disconnect_peer(id)


## Server: put a player out. They may join again unless they are banned.
func kick(id: int, reason: String) -> void:
	cl_turned_away.rpc_id(id, reason)
	await get_tree().create_timer(1.0).timeout
	if id in multiplayer.get_peers():
		multiplayer.multiplayer_peer.disconnect_peer(id)


# --- Talking ------------------------------------------------------------------

## Who hears a line: those in earshot, the speaker's civilization, or all.
## The fourth is word from whoever runs the world.
const SAY_NEAR := 0
const SAY_CIV := 1
const SAY_WORLD := 2
const SAY_SERVER := 3
const SAY_PARTY := 4
const SAY_TELL := 5
const SAY_ALLY := 6
const SAY_NAMES := ["near", "civ", "world", "server", "party", "tell", "allies"]


## What a player typed, made fit to show: print only, and no longer than
## `most` letters.
func clean_words(wanted: String, most: int) -> String:
	var clean := ""
	for i in mini(wanted.length(), most * 4):
		clean += wanted[i] if wanted.unicode_at(i) >= 32 and wanted.unicode_at(i) != 127 else " "
	return clean.strip_edges().left(most).strip_edges()


## Server: a player says something. Nobody hears a player they have muted.
func _say(peer: int, c: Dictionary, pos: Vector3, channel: int, wanted: String) -> void:
	var text: String = admin.hush(clean_words(wanted, Balance.CHAT_LETTERS))
	if text == "":
		return
	if admin.silenced.has(peer_key[peer]):
		_notice(peer, "Whoever runs this world has stopped you talking")
		return
	if channel == SAY_CIV and c.get("civ", 0) == 0:
		_notice(peer, "You belong to no civilization to speak to")
		return
	if channel == SAY_ALLY:
		var mine: int = c.get("civ", 0)
		if mine == 0 or not civ.civs.keys().any(func(id): return civ.allied(mine, id)):
			_notice(peer, "You belong to no civilization to speak for" if mine == 0 else "Your civilization has no allies to speak to")
			return
	if channel == SAY_PARTY and social.party(peer_key[peer]).is_empty():
		_notice(peer, "You are in no party to speak to")
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	var lately: Array = talked.get(peer, []).filter(func(t): return now - t < Balance.CHAT_WINDOW)
	talked[peer] = lately
	if lately.size() >= Balance.CHAT_BURST:
		_notice(peer, "You are talking too fast. Wait a moment")
		return
	lately.append(now)
	var to: Array = []
	match channel:
		SAY_NEAR:
			to = _peers_near(pos, Balance.CHAT_NEAR)
			if not peer in to:
				to.append(peer)
		SAY_CIV:
			for id in peer_key:
				if characters[peer_key[id]].get("civ", 0) == c["civ"]:
					to.append(id)
		SAY_WORLD:
			to = peer_key.keys()
		SAY_PARTY:
			to = social.mates(peer) + [peer]
		SAY_ALLY:
			# One's own people and those of every ally.
			for id in peer_key:
				var theirs: int = characters[peer_key[id]].get("civ", 0)
				if theirs == c["civ"] or civ.allied(theirs, c["civ"]):
					to.append(id)
	var key: String = peer_key[peer]
	for id in to:
		if not peer_key.has(id) or key in characters[peer_key[id]].get("muted", []):
			continue
		if _is_local(id):
			hud.chat_add(channel, c["name"], text)
		else:
			cl_said.rpc_id(id, channel, c["name"], text)
		# Words said aloud are seen over the head of whoever said them.
		if channel == SAY_NEAR:
			if _is_local(id):
				cl_spoke(peer, text)
			else:
				cl_spoke.rpc_id(id, peer, text)
	admin.note("[%s] %s: %s" % [SAY_NAMES[channel], c["name"], text])
	if channel == SAY_WORLD or channel == SAY_CIV:
		said_lately.append([channel, key, c["name"], text, int(c.get("civ", 0))])
		if said_lately.size() > Balance.SAID_KEPT:
			said_lately.pop_front()


## Server: somebody who has just come in is given the last few things said
## to the world and to their civilization while they were away.
func _catch_up(id: int, c: Dictionary) -> void:
	var lines: Array = []
	for said in said_lately:
		if said[1] in c.get("muted", []) or (said[0] == SAY_CIV and (said[4] == 0 or said[4] != int(c.get("civ", 0)))):
			continue
		lines.append(said)
	for said in lines.slice(maxi(lines.size() - Balance.SAID_GIVEN, 0)):
		if _is_local(id):
			hud.chat_add(said[0], said[2], said[3])
		else:
			cl_said.rpc_id(id, said[0], said[2], said[3])


@rpc("authority", "call_remote", "reliable")
func cl_room(standing: int, most: int) -> void:
	hud.set_room(standing, most)


@rpc("authority", "call_remote", "reliable")
func cl_spoke(id: int, text: String) -> void:
	if id == multiplayer.get_unique_id():
		# One's own words, over one's own head: seen in third person only.
		player.figure.say(text)
	elif remote_players.has(id):
		remote_players[id].say(text)


## Server: a line in what has been said, from nobody, for one player.
func chat_to(peer: int, channel: int, text: String) -> void:
	if _is_local(peer):
		hud.chat_add(channel, "", text)
	elif peer_key.has(peer):
		cl_said.rpc_id(peer, channel, "", text)


## Server: a word to one player who is here, heard by nobody else. What
## was typed begins with the name, which may have spaces in it.
func _tell(peer: int, c: Dictionary, wanted: String) -> void:
	var typed: String = clean_words(wanted, Balance.CHAT_LETTERS + 40)
	if admin.silenced.has(peer_key[peer]):
		_notice(peer, "Whoever runs this world has stopped you talking")
		return
	var others: Array = peer_key.keys().filter(func(id): return id != peer)
	others.sort_custom(func(a, b): return str(characters[peer_key[a]].get("name", "")).length() > str(characters[peer_key[b]].get("name", "")).length())
	var to: int = 0
	var text := ""
	for id in others:
		var called: String = str(characters[peer_key[id]].get("name", ""))
		if called != "" and typed.to_lower().begins_with(called.to_lower() + " "):
			to = id
			text = admin.hush(typed.substr(called.length()).strip_edges().left(Balance.CHAT_LETTERS))
			break
	if to == 0 or text == "":
		_notice(peer, "Type /tell, the name of somebody who is here, and the words")
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	var lately: Array = talked.get(peer, []).filter(func(t): return now - t < Balance.CHAT_WINDOW)
	talked[peer] = lately
	if lately.size() >= Balance.CHAT_BURST:
		_notice(peer, "You are talking too fast. Wait a moment")
		return
	lately.append(now)
	var hearer: Dictionary = characters[peer_key[to]]
	# Somebody who has muted the speaker hears nothing, and is not given away.
	var heard: Array = [[peer, "to %s" % hearer["name"]]]
	if not peer_key[peer] in hearer.get("muted", []):
		heard.append([to, c["name"]])
	for one in heard:
		if _is_local(one[0]):
			hud.chat_add(SAY_TELL, one[1], text)
		else:
			cl_said.rpc_id(one[0], SAY_TELL, one[1], text)
	admin.note("[tell] %s to %s: %s" % [c["name"], hearer["name"], text])


@rpc("authority", "call_remote", "reliable")
func cl_said(channel: int, speaker: String, text: String) -> void:
	hud.chat_add(channel, speaker, text)


## Server: stop hearing a player who is here, by name, or hear them again.
## It is the character that is remembered, so a new name does not undo it.
func _mute(peer: int, c: Dictionary, wanted: String, on: bool) -> void:
	var who: String = clean_words(wanted, 40)
	if who == "":
		return
	if not c.has("muted"):
		c["muted"] = []
	var muted: Array = c["muted"]
	if not on:
		for key in muted:
			if _owner_name(key).to_lower() == who.to_lower():
				muted.erase(key)
				_notice(peer, "You can hear %s again" % _owner_name(key))
				return
		_notice(peer, "You have not muted anybody called %s" % who)
		return
	var found := ""
	for id in peer_key:
		if id != peer and str(characters[peer_key[id]].get("name", "")).to_lower() == who.to_lower():
			found = peer_key[id]
			break
	# Somebody who has left can be muted too, before they come back.
	if found == "":
		for key in characters:
			if key != peer_key[peer] and str(characters[key].get("name", "")).to_lower() == who.to_lower():
				found = key
				break
	if found == "":
		_notice(peer, "Nobody called %s is here" % who)
	elif found in muted:
		_notice(peer, "You have already muted %s" % _owner_name(found))
	elif muted.size() >= Balance.MUTE_MOST:
		_notice(peer, "You have muted as many as you can. Unmute somebody first")
	else:
		muted.append(found)
		_notice(peer, "You will not hear %s any more. /unmute %s undoes it" % [_owner_name(found), _owner_name(found)])


## Server: say something to everyone playing.
func announce(text: String) -> void:
	for id in peer_key:
		if _is_local(id):
			player.show_message(text, 8.0)
			hud.chat_add(SAY_SERVER, "", text)
		else:
			cl_announce.rpc_id(id, text)


## Word from whoever runs the world; it stays on screen a while.
@rpc("authority", "call_remote", "reliable")
func cl_announce(text: String) -> void:
	player.show_message(text, 8.0)
	hud.chat_add(SAY_SERVER, "", text)


@rpc("authority", "call_remote", "reliable")
func cl_turned_away(reason: String) -> void:
	_turned_away(reason)


func _turned_away(reason: String) -> void:
	print("TURNED AWAY: %s" % reason)
	turned_away.emit(reason)


## Server: a player is who they say. Give them their character and the world.
func _admit(id: int, clean: String, key: String) -> void:
	# Keep the loading timeout until the first position arrives. A long
	# island build may still have unacknowledged packets in flight.
	var tamed: Array = []
	var c: Dictionary = _enter(id, clean, key, tamed)
	# From here on the server has its own word on where this player is.
	if c["has_pos"] or not loose_start:
		moves[id] = _fresh_move(c["pos"] if c["has_pos"] else c["spawn"])

	var built: Array = []
	for node in structures.values():
		built.append([node.id, node.kind, node.position, node.rotation.y, node.owner_id, node.health, node.since, node.lit])
		if node.kind in StructureScript.HOMES:
			built.back().append(homes.appearance(node))
	var dropped: Array = []
	for bag in bags.values():
		dropped.append([bag.id, bag.position, bag.label])
	var you := {"atlas":c.get("atlas", {}), "island_claim": c.get("island_claim", -1), "mastery": c.get("mastery", {}), "moonfall_day": c.get("moonfall_day", -1), "inventory": c["inventory"], "wear": Wear.shown(c["wear"]), "bags": dropped, "skills": c["skills"], "found": c["found"], "known": c["known"], "marks": c["marks"], "bed": c["bed"], "chart": c["chart"], "has_pos": c["has_pos"], "pos": c["pos"], "spawn": c["spawn"], "needs": [c["health"], c["hunger"], c["thirst"], c["warmth"]]}
	cl_world_state.rpc_id(id, {"protocol": NET_VERSION, "island_state": events.snapshot(), "day": day, "time": time_of_day, "names": player_names, "shown": shown, "outfits": outfits, "built": built, "tamed": tamed, "weather": weather, "you": you, "civs": civ.public()})
	var team: int = social.party_of.get(key,0)
	if commons.goals.has(team):
		commons.sync_goal(team)
	for plot in plots.values():
		cl_plot.rpc_id(id, plot.id, plot.planted, plot.growth, plot.wet > 0.0)
	if c.get("meal", "") != "":
		cl_meal.rpc_id(id, c["meal"], c["meal_left"])
	for node in structures.values():
		if node.open or node.locked:
			cl_door.rpc_id(id, node.id, node.open, node.locked)
		if node.text != "":
			cl_sign.rpc_id(id, node.id, node.text)
		if not node.needs.is_empty():
			cl_work.rpc_id(id, node.id, node.needs)
		if node.kind == "skiff" and node.fitted > 0:
			cl_skiff.rpc_id(id, node.id, node.fitted)
		if node.kind in StructureScript.ENGINES:
			cl_haul.rpc_id(id, node.id, hauled.get(node.id, 0), node.position, node.rotation.y, node.civ)
		elif node.civ != 0 and (node.kind in StructureScript.WORKS or node.kind in StructureScript.SITES):
			cl_whose.rpc_id(id, node.id, node.civ)
	cl_player_joined.rpc(id, clean)
	_sync_outfit(id, c)
	# The initial snapshot already includes public data. Only a member
	# changes the public roster. Other members see the new invite option.
	if c["civ"] != 0:
		civ.push_soon()
	else:
		send_civ(id, civ.private(id), false)
		for peer in peer_key:
			if _char(peer)["civ"] != 0:
				send_civ(peer, civ.private(peer), false)
	_catch_up(id, c)
	social.passing(id, true)
	c["address"] = admin.address_of(id)
	admin.note("%s joined from %s" % [clean, c["address"]])
	if not dedicated:
		print("%s joined" % clean)


@rpc("authority", "call_remote", "reliable")
func cl_world_state(state: Dictionary) -> void:
	if state.has("paths"):
		hud.paths.receive(state.paths)
		return
	if state.has("queue_status"):
		hud.show_queue(state.queue_status)
		return
	if state.has("commons"):
		commons.receive(state.commons)
		return
	if state.has("homestead"):
		homes.show(state.homestead[0],state.homestead[1])
		return
	if state.has("home_menu"):
		hud.homestead_menu(state.home_menu)
		return
	if state.has("journey"):
		atlas.begin_view(state.journey)
		return
	if state.has("atlas"):
		atlas.receive(state.atlas)
		return
	if state.has("myth_zone"):
		myths.show_zone(self, state.myth_zone)
		return
	if state.has("island"):
		events.sync(self, state.island)
		return
	if state.has("outfit"):
		_show_outfit(state.outfit, state.look)
		return
	if state.has("impact"):
		hud.show_impact(state.impact)
		return
	if state.has("event"):
		_apply_field_event(state["event"], state["value"])
		return
	# Acknowledge the snapshot before synchronously building vaults.
	var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if transport != null:
		transport.host.flush()
	events.enabled = state.get("protocol", 0) == NET_VERSION and state.has("island_state")
	if state.get("protocol", 0) == NET_VERSION:
		_build_vaults()
	else:
		# The old server never sends these appended animal indices.
		myths.beasts.clear()
		player.show_message("Older world. Guardians, island events and vaults need a server update.")
	day = state["day"]
	time_of_day = state["time"]
	weather = state["weather"]
	settle_weather()
	shown = state["shown"]
	outfits = state.get("outfits", {})
	var names: Dictionary = state["names"]
	for id in names:
		player_names[id] = names[id]
	for entry in state["built"]:
		_add_structure(entry[0], entry[1], entry[2], entry[3], entry[4])
		structures[entry[0]].health = entry[5]
		structures[entry[0]].since = entry[6]
		if entry.size() > 8:
			homes.show(entry[0],entry[8])
		if not entry[7]:
			cl_fire(entry[0], false)
	for entry in state["tamed"]:
		cl_creature_owner(entry[0], entry[1], entry[2], entry[3])
	cl_civs(state["civs"])
	var you: Dictionary = state["you"]
	atlas.progress = you.get("atlas", {})
	player.mastery = you.get("mastery", {})
	events.restore(state.get("island_state", []))
	events.claimed = you.get("island_claim", -1)
	moonfall_claimed = you.get("moonfall_day", -1)
	_refresh_moonfall()
	player.global_position = you["pos"] if you["has_pos"] else you["spawn"]
	player.velocity = Vector3.ZERO
	received_spawn = true
	player.set_inventory(you["inventory"], {}, you["wear"])
	player.skills = you["skills"]
	_set_found(you.get("found", []), you.get("known", []))
	_set_map(you.get("marks", []), you["spawn"], you.get("bed", false))
	if Chart.sound(you.get("chart")):
		chart = you["chart"]
		chart_version += 1
	_tell_lead()
	for entry in you["bags"]:
		cl_bag_add(entry[0], entry[1], entry[2])
	var needs: Array = you["needs"]
	player.set_needs(needs[0], needs[1], needs[2], needs[3], false)
	send_player_state(player.global_position, player.rotation.y)
	admitted.emit()


@rpc("authority", "call_local", "reliable")
func cl_player_joined(id: int, player_name: String) -> void:
	player_names[id] = player_name
	if id != multiplayer.get_unique_id():
		# Other games make a body for a player only once they come into view.
		if is_host:
			_ensure_remote(id).set_player_name(_display_name(id))
		elif remote_players.has(id):
			remote_players[id].set_player_name(_display_name(id))
		if not dedicated:
			player.show_message("%s joined" % player_name)


## A game tells the server where its player is. Only the server hears it;
## the server passes it on to the games whose players are near.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func srv_move(pos: Vector3, yaw: float) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not is_host or not peer_key.has(id):
		return
	if combat.battle.fallen.has(id):
		return
	if _judge_move(id, pos):
		var avatar = _ensure_remote(id)
		if not avatar.has_target:
			_join_timeout(id, 0)
		avatar.set_target(pos, yaw)


## The players near this game's own: who, and for each where and which way.
@rpc("authority", "call_remote", "unreliable_ordered")
func cl_players(ids: PackedInt32Array, data: PackedFloat32Array) -> void:
	var now: int = Time.get_ticks_msec()
	for n in ids.size():
		if ids[n] == multiplayer.get_unique_id() or data.size() < n * 4 + 4:
			continue
		var avatar = _ensure_remote(ids[n])
		avatar.set_target(Vector3(data[n * 4], data[n * 4 + 1], data[n * 4 + 2]), data[n * 4 + 3])
		avatar.seen_ms = now


## Where the others this player may see on the map are, and why each is shown.
@rpc("authority", "call_remote", "reliable")
func cl_friends(ids: PackedInt32Array, spots: PackedVector2Array, kinds: PackedByteArray) -> void:
	friends = {}
	friend_kinds = {}
	for n in mini(ids.size(), mini(spots.size(), kinds.size())):
		if ids[n] != multiplayer.get_unique_id():
			friends[ids[n]] = spots[n]
			friend_kinds[ids[n]] = kinds[n]


@rpc("authority", "call_remote", "reliable")
func cl_social(state: Dictionary, open: bool) -> void:
	hud.social.show_state(state, open)


## Server: a new record of where a player is, for one the server has just put
## somewhere or is not checking.
func _fresh_move(pos: Vector3) -> Dictionary:
	var now: int = Time.get_ticks_msec()
	return {"pos": pos, "safe": pos, "time": now, "allow": 2.0, "climb": CLIMB_MOST, "air_ms": now, "base": pos.y, "peak": pos.y, "up": true, "spent": 0.0, "told": 0}


## Server: may this player be where their game says they are? Each game moves
## its own player, so that walking feels immediate, but the server checks
## every step against what a player can do and keeps its own word on where
## everyone is. A step is refused if it is
##   - further than their speed allows (slower when out of breath, wading,
##     or with a guard up),
##   - higher than a jump could have taken them, or a climb no slope allows,
##   - under the ground, or
##   - through a wall, floor, or roof.
## A player whose step is refused is put back where they last stood. The
## server also works out how far they fell, and what it cost them.
func _judge_move(id: int, pos: Vector3) -> bool:
	if atlas.trips.has(id):
		return false
	var below = vault_at(pos)
	if atlas.visits.has(id) and (below == null or below != atlas.room_at(pos)):
		return false
	if below != null and not below.admits(id, pos):
		return false
	if not strict_moves or not moves.has(id):
		moves[id] = _fresh_move(pos)
		return true
	var m: Dictionary = moves[id]
	var c: Dictionary = _char(id)
	var now: int = Time.get_ticks_msec()
	var dt: float = clampf((now - m["time"]) / 1000.0, 0.0, 2.0)
	m["time"] = now
	var was: Vector3 = m["pos"]

	# How fast they may go. Out of breath means no more sprinting until
	# some of it is back.
	if c["stamina"] <= 0.0:
		m["spent"] += dt
	elif c["stamina"] > 10.0:
		m["spent"] = 0.0
	var top: float = PlayerScript.SPRINT_SPEED if m["spent"] < 1.0 else WINDED_SPEED
	var diving: bool = atlas.visits.get(id, {}).get("area") == "wreck"
	var wading: bool = diving or (below == null and pos.y < terrain.water_level - 0.5)
	# On a raft the raft sets the pace.
	var rafting: bool = afloat(c, pos) and afloat(c, was)
	if rafting:
		top = Balance.RAFT_SPEED * (0.5 if c["blocking"] else 1.0)
	elif wading or c["blocking"]:
		top = PlayerScript.WALK_SPEED * (0.55 if wading else 1.0) * (0.5 if c["blocking"] else 1.0)
	# Whoever has the shafts of a siege engine goes at its pace.
	if hauls.has(id):
		top = minf(top, Balance.ENGINE_SPEED)
	# Distance is allowed as time goes by, with a little saved up, so that
	# messages arriving in a bunch are not mistaken for a dash.
	m["allow"] = minf(m["allow"] + top * 1.1 * dt, top * 0.6 + 0.5)
	m["climb"] = minf(m["climb"] + (2.8 if diving else CLIMB_RATE) * dt, CLIMB_MOST)

	var flat: float = Vector2(pos.x - was.x, pos.z - was.z).length()
	# Height lost counts towards distance: a steep slope is slid down faster
	# than it could be walked.
	var need: float = maxf(flat - maxf(was.y - pos.y, 0.0), 0.0)
	# Rising faster than the steepest slope that can be walked is a jump, and
	# jumps are rationed.
	var steep: float = maxf(pos.y - was.y - flat * 1.2, 0.0)
	var ground: float = below.position.y if below != null else maxf(terrain.height_at(pos.x, pos.z), terrain.water_level - 1.5)
	if below == null and afloat(c, pos):
		ground = terrain.water_level
	var held_up: bool = diving or pos.y <= ground + 0.8 or _stood_on(id, pos, ground)
	var aloft: float = (now - m["air_ms"]) / 1000.0
	var why := ""
	if need > m["allow"]:
		why = "speed"
	elif pos.y < ground - 1.5:
		why = "ground"
	elif diving and (pos.y > ground + 4.2 or absf(pos.y - was.y) > m["climb"]):
		why = "air"
	elif steep > m["climb"]:
		why = "air"
	elif not held_up and pos.y > m["base"] + PlayerScript.JUMP_VELOCITY * aloft - 0.5 * PlayerScript.GRAVITY * aloft * aloft + 0.8:
		why = "air"
	elif flat > 0.02 and _wall_between(was, pos):
		why = "wall"
	if why != "":
		# Their game is told at once, and again if it goes on claiming. What
		# was already on its way when it was told does not count again.
		if now - m["told"] >= 400:
			refused[why] += 1
			admin.put_back(id, why)
			var back: Vector3 = m["safe"]
			var fresh: Dictionary = _fresh_move(back)
			fresh["told"] = now
			fresh["allow"] = 0.5
			fresh["spent"] = m["spent"]
			moves[id] = fresh
			if remote_players.has(id):
				remote_players[id].target_pos = back
			cl_correct.rpc_id(id, back)
		return false

	m["allow"] -= need
	m["climb"] -= absf(pos.y - was.y) if diving else steep
	m["pos"] = pos
	if held_up:
		if not m["up"] and not wading:
			# Down again: how far they dropped says how hard they landed.
			_fall(c, sqrt(2.0 * PlayerScript.GRAVITY * maxf(m["peak"] - pos.y, 0.0)))
		m["up"] = true
		m["safe"] = pos
		m["air_ms"] = now
		m["base"] = pos.y
		m["peak"] = pos.y
	else:
		m["up"] = false
		m["peak"] = maxf(m["peak"], pos.y)
	return true


## Server: is there something under these feet other than the ground? A
## floor, a roof, a rock, an animal, or somebody's head.
func _stood_on(id: int, pos: Vector3, ground: float) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var own: Array[RID] = []
	if remote_players.has(id) and remote_players[id].body != null:
		own.append(remote_players[id].body.get_rid())
	for offset in [Vector3.ZERO, Vector3(0.3, 0.0, 0.0), Vector3(-0.3, 0.0, 0.0), Vector3(0.0, 0.0, 0.3), Vector3(0.0, 0.0, -0.3)]:
		var query := PhysicsRayQueryParameters3D.create(pos + offset + Vector3(0.0, 0.3, 0.0), pos + offset - Vector3(0.0, 0.5, 0.0), 5)
		query.exclude = own
		if not space.intersect_ray(query).is_empty():
			return true
	# A server with nobody at it has made no trees or rocks, but it knows
	# where they stand.
	if pos.y > ground + 3.0:
		return false
	var looked := {}
	for dx in [-2.0, 2.0]:
		for dz in [-2.0, 2.0]:
			var piece: int = terrain.piece_number(terrain.piece_at(pos.x + dx, pos.z + dz))
			if piece < 0 or looked.has(piece):
				continue
			looked[piece] = true
			for record in field.in_piece(piece):
				if Vector2(record["pos"].x - pos.x, record["pos"].z - pos.z).length_squared() < 4.0:
					return true
	return false


## Server: is there a wall, floor, or roof between two places a player says
## they stepped between? Looked for at the height of the belly and the chin.
func _wall_between(from: Vector3, to: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for up in [0.9, 1.5]:
		var lift := Vector3(0.0, up, 0.0)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from + lift, to + lift, 4)).is_empty():
			return true
	return false


## Server: a landing at this speed, and what it costs.
func _fall(c: Dictionary, landing_speed: float) -> void:
	if landing_speed > PlayerScript.SAFE_FALL_SPEED:
		c["health"] -= (minf(landing_speed, 40.0) - PlayerScript.SAFE_FALL_SPEED) * Balance.FALL_DAMAGE


@rpc("authority", "call_remote", "reliable")
func cl_correct(at: Vector3) -> void:
	corrections += 1
	player.corrected(at)


@rpc("any_peer", "call_remote", "reliable")
func srv_harvest(id: int) -> void:
	if multiplayer.is_server():
		_harvest(multiplayer.get_remote_sender_id(), id)


@rpc("any_peer", "call_remote", "reliable")
func srv_attack(index: int) -> void:
	if multiplayer.is_server():
		_attack(multiplayer.get_remote_sender_id(), index)


@rpc("any_peer", "call_remote", "reliable")
func srv_place(kind: String, pos: Vector3, yaw: float) -> void:
	if multiplayer.is_server():
		_place(multiplayer.get_remote_sender_id(), kind, pos, yaw)


@rpc("any_peer", "call_remote", "reliable")
func srv_remove(id: int) -> void:
	if multiplayer.is_server():
		_remove(multiplayer.get_remote_sender_id(), id)


@rpc("any_peer", "call_remote", "reliable")
func srv_feed(index: int) -> void:
	if multiplayer.is_server():
		_feed(multiplayer.get_remote_sender_id(), index)


@rpc("any_peer", "call_remote", "reliable")
func srv_do(action: String, arg: Variant) -> void:
	if multiplayer.is_server():
		var peer := multiplayer.get_remote_sender_id()
		if action == "protocol" and typeof(arg) == TYPE_INT and not peer_key.has(peer):
			peer_versions[peer] = arg
			return
		_do(peer, action, arg)


@rpc("any_peer", "call_remote", "reliable")
func srv_command(index: int) -> void:
	if multiplayer.is_server():
		_command(multiplayer.get_remote_sender_id(), index)


@rpc("authority", "call_local", "reliable")
func cl_creature_owner(index: int, owner_id: int, staying: bool, owner_name: String) -> void:
	creatures[index].set_owner_state(owner_id, staying, owner_name)


@rpc("authority", "call_remote", "reliable")
func cl_notice(text: String) -> void:
	player.show_message(text)


## What a player has in their hand has changed.
@rpc("authority", "call_local", "reliable")
func cl_shown(id: int, item: String) -> void:
	shown[id] = item
	if remote_players.has(id):
		remote_players[id].hold(item)


## A player near this game's own has drawn back to strike at another.
@rpc("authority", "call_remote", "reliable")
func cl_windup(id: int, seconds: float) -> void:
	if remote_players.has(id):
		remote_players[id].wind(seconds)


func field_event(peer: int, kind: String, value: int) -> void:
	if _is_local(peer):
		_apply_field_event(kind, value)
	elif peer_key.has(peer):
		# Keep the released RPC table stable. Adding a method here shifted
		# the numeric IDs for harvest, time and other unrelated messages.
		cl_world_state.rpc_id(peer, {"event": kind, "value": value})


func _apply_field_event(kind: String, value: int) -> void:
	if player == null:
		return
	match kind:
		"down":
			player.set_downed(value)
		"rescued":
			hud.rescues.erase(value)
			hud.reticle.queue_redraw()
		"rescue":
			hud.rescues[value] = 18.0
			player.show_message("%s is down! Stand within 3 m and press %s with 20 stamina." % [player_names.get(value, "An ally"), Settings.key_name("bandage")], 8.0)
		"dodge":
			if value == multiplayer.get_unique_id():
				player.begin_dodge()
			elif remote_players.has(value):
				remote_players[value].dodge()
		"hit":
			hud.confirm_hit(value)
		"art_ready":
			player.art_ready_ms = Time.get_ticks_msec() + value
		"vault0", "vault1":
			vaults[0 if kind == "vault0" else 1].show_state(value)
		"island_claim":
			events.claimed = value
		"moonfall":
			moonfall_claimed = value
			_refresh_moonfall()


## A player near this game's own has struck at something.
@rpc("authority", "call_remote", "reliable")
func cl_swing(id: int) -> void:
	if remote_players.has(id):
		remote_players[id].swing()


## A player near this game's own has their guard up. Said again every half
## second while it is, so one that is dropped or missed soon stops showing.
@rpc("authority", "call_remote", "unreliable")
func cl_guard(id: int) -> void:
	if remote_players.has(id):
		remote_players[id].guard()


## What is left of one tree, rock, or bush near this game's player.
@rpc("authority", "call_remote", "reliable")
func cl_resource_update(id: int, stock: int) -> void:
	_apply_stock(id, stock, true)


## The player has come within sight of these pieces of the map: here is
## everything on them that is not whole. Anything else on them is.
@rpc("authority", "call_remote", "reliable")
func cl_stocks(pieces: PackedInt32Array, ids: PackedInt32Array, left: PackedByteArray) -> void:
	var given := {}
	for n in mini(ids.size(), left.size()):
		given[ids[n]] = left[n]
	for piece in pieces:
		for slot in FieldScript.SLOTS:
			var id: int = piece * FieldScript.SLOTS + slot
			if given.has(id):
				_apply_stock(id, given[id], false)
			elif stocks.has(id):
				_apply_stock(id, -1, false)


## Note what is left of something and show it, if it has been made in this
## game. Less than nothing means whole again.
func _apply_stock(id: int, value: int, animate: bool) -> void:
	var record: Dictionary = field.find(id)
	if record.is_empty():
		return
	var whole: int = ResourceScript.MAX_STOCK[record["kind"]]
	if value < 0 or value >= whole:
		value = whole
		stocks.erase(id)
	else:
		stocks[id] = value
	if nodes.has(id):
		nodes[id].set_stock(value, animate)


## What is left of the thing a record describes.
func stock_of(record: Dictionary) -> int:
	return stocks.get(record["id"], ResourceScript.MAX_STOCK[record["kind"]])


## Server: change what is left of something, and tell the games near it.
func _set_stock(id: int, value: int) -> void:
	_apply_stock(id, value, true)
	for peer in watchers.get(id / FieldScript.SLOTS, {}):
		cl_resource_update.rpc_id(peer, id, value)


## Server: work out which pieces of the map each game should be hearing
## about, and send what is left on the ones that have just come into view.
func _watch_pieces() -> void:
	# Adjacent newcomers share most pieces. Look up each piece once per
	# pass, then discard the cache so later harvesting is always visible.
	var changes := {}
	for id in remote_players:
		var avatar = remote_players[id]
		if not avatar.has_target or not peer_key.has(id):
			continue
		var middle: Vector2i = terrain.piece_at(avatar.target_pos.x, avatar.target_pos.z)
		if watch_at.get(id) == middle:
			continue
		watch_at[id] = middle
		var before: Dictionary = watching.get(id, {})
		var now := {}
		var fresh := PackedInt32Array()
		for dz in range(-WATCH_REACH, WATCH_REACH + 1):
			for dx in range(-WATCH_REACH, WATCH_REACH + 1):
				var piece: int = terrain.piece_number(middle + Vector2i(dx, dz))
				if piece < 0:
					continue
				now[piece] = true
				if not before.has(piece):
					fresh.append(piece)
					if not watchers.has(piece):
						watchers[piece] = {}
					watchers[piece][id] = true
		for piece in before:
			if not now.has(piece):
				watchers[piece].erase(id)
		watching[id] = now
		if fresh.is_empty():
			continue
		var ids := PackedInt32Array()
		var left := PackedByteArray()
		if not stocks.is_empty():
			for piece in fresh:
				if not changes.has(piece):
					var changed := PackedInt32Array()
					for slot in FieldScript.SLOTS:
						var thing: int = piece * FieldScript.SLOTS + slot
						if stocks.has(thing):
							changed.append(thing)
					changes[piece] = changed
				for thing in changes[piece]:
					ids.append(thing)
					left.append(stocks[thing])
		cl_stocks.rpc_id(id, fresh, ids, left)


## Make the trees, rocks, and bushes of the pieces of the map around this
## game's player, nearest first and up to two pieces a frame, and clear away those
## the player has left behind.
func _grow_pieces(_delta: float) -> void:
	var middle: Vector2i = terrain.piece_at(player.global_position.x, player.global_position.z)
	if middle != grow_center:
		grow_center = middle
		grow_cursor = 0
		# Recheck the fringe only when crossing a boundary. Returning to
		# a partially retired tile resumes construction from its prefix.
		retiring_cells.clear()
		for cell in grown:
			if absi(cell.x - middle.x) > GROW_REACH + 2 or absi(cell.y - middle.y) > GROW_REACH + 2:
				retiring_cells.append(cell)
	var completed := 0
	while completed < 2 and grow_cursor < grow_order.size():
		var offset: Vector2i = grow_order[grow_cursor]
		var next := middle + offset
		var piece: int = terrain.piece_number(next)
		if piece < 0 or (grown.has(next) and not growing.has(next)):
			grow_cursor += 1
			continue
		# The inner ring needs complete collisions. Farther away, yield even
		# mid-tile and resume at the first unbuilt resource, also after travel.
		var nearby := offset.length_squared() <= 2
		if not nearby and completed > 0 and (terrain.recovery_frames > 0 or terrain.stream_busy()):
			break
		var records: Array = field.in_piece(piece)
		var made: Array = grown.get_or_add(next, [])
		# A fast CPU can enqueue many expensive GPU uploads before it
		# notices the time budget. Bound distant submissions as well.
		var stop_after := made.size() + (10 if terrain.recovery_frames > 0 else 22)
		for index in range(made.size(), records.size()):
			var record: Dictionary = records[index]
			var node = ResourceScript.new()
			node.id = record["id"]
			# How each one looks comes from its id, so it is the same in every
			# game and every time it is made.
			var own := RandomNumberGenerator.new()
			own.seed = record["id"] * 7919 + 13
			node.setup(record["kind"], own, record["pos"].y, record["tier"], record["special"], terrain.region_at(record["pos"].x, record["pos"].z))
			node.cull_beyond(RESOURCE_VIEW_DISTANCE)
			node.position = record["pos"]
			node.rotation.y = own.randf() * TAU
			add_child(node)
			if stocks.has(node.id):
				node.set_stock(stocks[node.id], false)
			nodes[node.id] = node
			made.append(node)
			if not nearby and made.size() < records.size() and (made.size() >= stop_after or terrain.stream_busy()):
				growing[next] = true
				break
		if made.size() < records.size():
			break
		growing.erase(next)
		grow_cursor += 1
		completed += 1
		if terrain.stream_busy():
			break

	# queue_free releases whole mesh hierarchies at the frame boundary.
	# Avoid unloading an entire forest on the first frame after travel.
	var remaining := 48
	while remaining > 0 and not retiring_cells.is_empty():
		var cell: Vector2i = retiring_cells.back()
		var made: Array = grown[cell]
		while remaining > 0 and not made.is_empty():
			var node = made.pop_back()
			nodes.erase(node.id)
			node.queue_free()
			remaining -= 1
		if made.is_empty():
			retiring_cells.pop_back()
			grown.erase(cell)
			growing.erase(cell)
		else:
			growing[cell] = true


## Server: show every raised guard to the games near it.
func _tell_guards(delta: float) -> void:
	guard_wait -= delta
	if guard_wait > 0.0:
		return
	guard_wait = 0.5
	for peer in peer_key:
		var c = _char(peer)
		var at = player_position(peer)
		if c == null or at == null or not c["blocking"]:
			continue
		for id in _peers_near(at, EVENT_VIEW):
			if id == peer:
				continue
			if _is_local(id):
				cl_guard(peer)
			else:
				cl_guard.rpc_id(id, peer)


## Server: tell the games near a player that they have drawn back to strike.
func tell_windup(peer: int, seconds: float) -> void:
	var at = player_position(peer)
	if at == null:
		return
	for id in _peers_near(at, EVENT_VIEW):
		if id == peer:
			continue
		if _is_local(id):
			cl_windup(peer, seconds)
		else:
			cl_windup.rpc_id(id, peer, seconds)


## Server: tell the games near a place that a player there has swung.
func _tell_swing(peer: int) -> void:
	var at = player_position(peer)
	if at == null:
		return
	for id in _peers_near(at, EVENT_VIEW):
		if id == peer:
			continue
		if _is_local(id):
			cl_swing(peer)
		else:
			cl_swing.rpc_id(id, peer)


## Server: show something loosed to the games near where it leaves. Returns
## who was told, so that they can be told where it came down.
func tell_shot(id: int, from: Vector3, vel: Vector3, spear: bool) -> Array:
	var told: Array = _peers_near(from, EVENT_VIEW)
	for peer in told:
		if _is_local(peer):
			cl_shot(id, from, vel, spear)
		else:
			cl_shot.rpc_id(peer, id, from, vel, spear)
	return told


func tell_shot_end(told: Array, id: int, at: Vector3) -> void:
	for peer in told:
		if _is_local(peer):
			cl_shot_end(id, at)
		elif peer in multiplayer.get_peers():
			cl_shot_end.rpc_id(peer, id, at)


@rpc("authority", "call_local", "reliable")
func cl_structure_add(id: int, kind: String, pos: Vector3, yaw: float, owner_id: int) -> void:
	_add_structure(id, kind, pos, yaw, owner_id)
	Sounds.play_at(self, pos + Vector3(0.0, 1.0, 0.0), "place", -4.0)


@rpc("authority", "call_local", "reliable")
func cl_structure_remove(id: int) -> void:
	if structures.has(id):
		var node = structures[id]
		if StructureScript.PIECES[node.kind].grid:
			occupied.erase(_slot_key(node.kind, node.position))
		if node.kind == "glasshouse":
			homes.canopy(node,false)
		structures.erase(id)
		if player.hauling == id:
			player.hauling = -1
		fires.erase(id)
		plots.erase(id)
		Sounds.play_at(self, node.position + Vector3(0.0, 1.0, 0.0), "place", -5.0, 1.35)
		node.queue_free()


@rpc("authority", "call_remote", "reliable")
func cl_inventory(items: Dictionary, gained: Dictionary, wear: Dictionary) -> void:
	player.set_inventory(items, gained, wear)


@rpc("authority", "call_local", "reliable")
func cl_bag_add(id: int, at: Vector3, label: String) -> void:
	var bag = BagScript.new()
	bag.setup(id, label)
	add_child(bag)
	bag.position = at
	bags[id] = bag


@rpc("authority", "call_local", "reliable")
func cl_bag_remove(id: int) -> void:
	if bags.has(id):
		bags[id].queue_free()
		bags.erase(id)


@rpc("authority", "call_remote", "reliable")
func cl_chest(id: int, items: Dictionary, title: String, more: Dictionary) -> void:
	hud.show_chest(id, items, title, more)


@rpc("authority", "call_remote", "reliable")
func cl_exchange(state: Dictionary) -> void:
	hud.market.show_exchange(state)


@rpc("authority", "call_remote", "reliable")
func cl_prices(item: String, rows: Array) -> void:
	hud.market.show_prices(item, rows)


@rpc("authority", "call_remote", "reliable")
func cl_trade(state: Dictionary) -> void:
	hud.market.show_trade(state)


@rpc("authority", "call_remote", "reliable")
func cl_trade_end(text: String) -> void:
	hud.market.end_trade()
	player.show_message(text)


@rpc("authority", "call_remote", "unreliable_ordered")
func cl_needs(health: float, hunger: float, thirst: float, warmth: float, sheltered: bool, stamina: float) -> void:
	player.set_needs(health, hunger, thirst, warmth, sheltered, stamina)


## Somebody has been killed: their body topples over where they stood and
## lies there a while. It is only to look at.
@rpc("authority", "call_remote", "reliable")
func cl_fell(id: int, at: Vector3, yaw: float) -> void:
	fallen += 1
	if dedicated:
		return
	var corpse = RemotePlayerScript.new()
	corpse.setup(id, "", true)
	add_child(corpse)
	corpse.global_position = at
	corpse.rotation.y = yaw
	# Whatever was in the hand goes down with them.
	corpse.hold(shown.get(id, ""))
	Sounds.play_at(self, at + Vector3(0.0, 0.5, 0.0), "hit", -6.0, 0.7)
	var lay: Vector2 = _lie_on(at, yaw)
	var t := corpse.create_tween()
	# Back and down, a knee giving first, then flat on the ground, or along
	# the slope it falls on.
	t.tween_property(corpse, "rotation:x", 0.35, Balance.FALL_SECONDS * 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_property(corpse, "rotation:x", PI * 0.5 - lay.x, Balance.FALL_SECONDS * 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(corpse, "position:y", lay.y + 0.13, Balance.FALL_SECONDS * 0.65)
	t.tween_interval(Balance.FALLEN_SECONDS)
	t.tween_property(corpse, "position:y", lay.y - 0.6, 1.5)
	t.tween_callback(corpse.queue_free)


## How a body that falls from `at` with its head towards `yaw`'s back lies on
## the ground: x is the pitch that lays it along the slope under its length,
## y the height of its feet. The head end is kept above the ground, and
## nothing lies below the water.
func _lie_on(at: Vector3, yaw: float) -> Vector2:
	var along := Vector3(sin(yaw), 0.0, cos(yaw))
	var feet: float = maxf(terrain.height_at(at.x, at.z), terrain.water_level)
	var head: float = maxf(terrain.height_at(at.x + along.x * 1.8, at.z + along.z * 1.8), terrain.water_level)
	var slope: float = clampf(atan2(head - feet, 1.8), -0.8, 0.8)
	return Vector2(slope, maxf(feet, head - 1.8 * sin(slope)))


@rpc("authority", "call_remote", "reliable")
func cl_respawn(at: Vector3, reason: String) -> void:
	player.respawned(at, reason)


@rpc("authority", "call_remote", "reliable")
func cl_fish_bite(keys: String, seconds: float) -> void:
	player.fish_bite(keys, seconds)


@rpc("authority", "call_remote", "reliable")
func cl_xp(skill: String, total: int, gained: int) -> void:
	player.xp_gained(skill, total, gained)


@rpc("authority", "call_remote", "reliable")
func cl_fish_end(text: String) -> void:
	player.stop_fishing(text, false)


@rpc("authority", "call_remote", "reliable")
func cl_hurt(text: String, blocked: bool, stagger: bool) -> void:
	player.hurt(text, blocked, stagger)


## An arrow or a spear has been loosed near this game's player. This game
## flies it the same way the server does, until told where it came down.
@rpc("authority", "call_remote", "reliable")
func cl_shot(id: int, from: Vector3, vel: Vector3, spear: bool) -> void:
	var shaft := MeshInstance3D.new()
	shaft.mesh = Mat.box(Vector3(0.05, 0.05, 2.0) if spear else Vector3(0.03, 0.03, 1.0))
	shaft.material_override = Mat.make(Color(0.5, 0.36, 0.22) if spear else Color(0.85, 0.8, 0.65), 0.8)
	add_child(shaft)
	shaft.global_position = from
	Sounds.play_at(self, from, "swing", -6.0, 1.0 if spear else 1.5)
	flying[id] = {"node": shaft, "vel": vel, "age": 0.0}
	_fly_shots(0.0)


@rpc("authority", "call_remote", "reliable")
func cl_shot_end(id: int, at: Vector3) -> void:
	if not flying.has(id):
		return
	var shaft: MeshInstance3D = flying[id]["node"]
	flying.erase(id)
	shaft.global_position = at
	Sounds.play_at(self, at, "hit", -8.0, 1.3)
	var t := create_tween()
	t.tween_interval(0.6)
	t.tween_callback(shaft.queue_free)


## Move the arrows and spears this game is showing.
func _fly_shots(delta: float) -> void:
	for id in flying.keys():
		var shot: Dictionary = flying[id]
		shot["vel"].y -= Balance.SHOT_GRAVITY * delta
		shot["age"] += delta
		var shaft: MeshInstance3D = shot["node"]
		var at: Vector3 = shaft.global_position + shot["vel"] * delta
		var ahead: Vector3 = shot["vel"].normalized()
		shaft.look_at_from_position(at, at + ahead, Vector3.UP if absf(ahead.y) < 0.95 else Vector3.RIGHT)
		# The server always says where one came down; this is for one it
		# could not tell this game of.
		if shot["age"] > Balance.SHOT_SECONDS + 2.0:
			flying.erase(id)
			shaft.queue_free()


@rpc("authority", "call_local", "reliable")
func cl_structure_hit(id: int, health: float) -> void:
	if structures.has(id):
		var louder: bool = health < structures[id].health
		structures[id].health = health
		if louder:
			Sounds.play_at(self, structures[id].position + Vector3(0.0, 1.0, 0.0), "hit", -2.0, 0.7)


@rpc("authority", "call_remote", "unreliable_ordered")
func cl_creatures(data: PackedFloat32Array) -> void:
	for n in data.size() / CREATURE_FLOATS:
		var o: int = n * CREATURE_FLOATS
		var i: int = int(data[o])
		if i < 0 or i >= creatures.size():
			continue
		creatures[i].set_target(Vector3(data[o + 1], data[o + 2], data[o + 3]), data[o + 4], int(data[o + 5]), data[o + 6])


@rpc("authority", "call_remote", "reliable")
func cl_time(new_day: int, new_time: float, new_weather: int) -> void:
	day = new_day
	time_of_day = new_time
	if new_weather != weather:
		weather = new_weather
		_announce_weather()


# --- Server decisions -------------------------------------------------------

## Check a gather request and, if it is fair, apply it for everyone.
func _harvest(peer: int, id: int) -> void:
	if combat.battle.fallen.has(peer):
		return
	var c = _char(peer)
	# The server keeps no tree or rock, only where each is and what is left.
	var node: Dictionary = field.find(id) if c != null else {}
	if node.is_empty() or stock_of(node) <= 0:
		return
	if not _peer_within(peer, node["pos"], MAX_HARVEST_DISTANCE):
		return
	var kind: int = node["kind"]
	var tier: int = node["tier"]

	# Better trees and ore need the skill, and a tool one tier below or better.
	var skill: String = ResourceScript.SKILL[kind]
	var lvl: int = Skills.level_of(c["skills"], skill)
	var tool_kind: String = ResourceScript.TOOL[kind]
	var tool_tier: int = Items.tool_tier(c["inventory"], tool_kind)
	if lvl < Skills.TIER_LEVEL[tier]:
		_notice(peer, "You need %s level %d for this" % [skill, Skills.TIER_LEVEL[tier]])
		return
	if tier > 1 and tool_tier < tier - 1:
		_notice(peer, "You need a %s %s or better" % [Skills.TIER_NAME[tier - 1], "axe" if tool_kind == "axe" else "pickaxe"])
		return

	# On a mini planet, the rarer the planet the more comes off each swing
	# and the sooner it grows back.
	var planet: int = Realms.planet_of(terrain.realm_at(node["pos"].x, node["pos"].z))
	var rarity: int = Realms.planet_rarity(planet) if planet > 0 else -1
	var left: int = stock_of(node) - 1
	if left <= 0:
		regrow[id] = age + ResourceScript.regrow_for(kind, tier) * (Realms.PLANET_REGROW[rarity] if rarity >= 0 else 1.0)
	_set_stock(id, left)
	var amount: int = ResourceScript.AMOUNT[kind]
	# A tool as good as the tree or rock doubles what comes off it.
	if tool_kind != "" and tool_tier >= tier:
		amount *= 2
	if rarity > 0:
		amount = int(ceilf(amount * Realms.PLANET_YIELD[rarity]))
	_wear(peer, Items.best_tool(c["inventory"], tool_kind))
	if kind == ResourceScript.Kind.ROCK and Items.has(c["inventory"], "Lodestone"):
		amount += 1
	var what: String = ResourceScript.item_for(kind, tier, node["special"])
	var gained := {what: amount}
	# Now and then a pickaxe turns up a gem.
	if kind == ResourceScript.Kind.ROCK and tool_kind != "" and _rare(Balance.GEM_ONE_IN):
		gained["Uncut Gem"] = 1
	if kind == ResourceScript.Kind.BUSH:
		gained[what] += lvl / 20
		gained["Fiber"] = 2
		# Now and then there is a seed worth keeping.
		c["foraged"] = int(c.get("foraged", 0)) + 1
		if c["foraged"] % Balance.SEED_EVERY == 0:
			gained["Seeds"] = 1
	if left == 0:
		var meal: String = c.get("meal", "")
		if meal == "bramble" and kind == ResourceScript.Kind.BUSH:
			gained["Seeds"] = int(gained.get("Seeds", 0)) + 1
		elif meal == "delver" and kind in [ResourceScript.Kind.TREE, ResourceScript.Kind.ROCK]:
			gained[what] += Balance.LAST_CUT
	_grant_all(peer, gained)
	_xp(peer, skill, ResourceScript.BASE_XP[kind] * Skills.TIER_XP[tier])


## Check a hit on an animal and hand over meat and hide if it dies.
func _attack(peer: int, index: int) -> void:
	if combat.battle.fallen.has(peer):
		return
	var c = _char(peer)
	if c == null or index < 0 or index >= creatures.size():
		return
	var creature = creatures[index]
	if not creature.is_alive() or (creature.is_tame() and not _pet_foe(peer, creature)) or not _peer_within(peer, creature.global_position, MAX_ATTACK_DISTANCE):
		return
	var struck_with: Dictionary = Items.striking_info(c["inventory"], c.get("held", ""))
	if struck_with.has("art"):
		combat.techniques.strike(combat, peer, c, player_position(peer), [index, "light", creature.shape.global_position])
		return
	if not combat.ready_with(peer, c, struck_with):
		return
	var weapon: String = Items.striking(c["inventory"], c.get("held", ""))
	_wear(peer, weapon)
	_push_inventory(peer)
	var damage: float = struck_with["damage"] * (1.0 + Skills.level_of(c["skills"], "Combat") / 100.0)
	if creature.is_tame():
		combat.chains.erase(peer)
	else:
		var hits: int = combat.chain_hit(peer, index, weapon)
		var multiplier := Balance.FINISHER if hits == 3 else 1.0
		var counter: bool = combat.take_counter(peer, index)
		if counter:
			multiplier += Balance.COUNTER_BONUS
		if CombatScript.active_art(weapon, hits, counter, creature.wind > 0.0, creature.health / creature.max_health()):
			var art: Array = Balance.ARTS[weapon]
			multiplier += art[2]
			_notice(peer, "%s! +%d%%" % [art[0], roundi(art[2] * 100.0)])
		elif counter:
			_notice(peer, "Counterstrike!")
		if hits == 3 and weapon != "" and c.get("meal", "") == "moonlace":
			c["stamina"] = minf(100.0, c["stamina"] + Balance.MOONLACE_STAMINA)
		damage *= multiplier
		field_event(peer, "hit", hits)
	_hit_creature(peer, c, creature, damage, 18.0, "", false, 0, weapon)
	if not creature.is_alive():
		combat.chains.erase(peer)


## Server: a blow or an arrow has landed on an animal.
func _hit_creature(peer: int, c: Dictionary, creature, damage: float, force: float = 18.0, tag: String = "", crit: bool = false, mastery: int = 0, weapon: String = "", siege: bool = false) -> void:
	var feedback := ""
	if not creature.is_tame():
		if weapon != "":
			if creature.elemental_until > age:
				if creature.element == "Fire":
					damage *= 1.15
					feedback = "Ignite "
				else:
					force += 35.0
					feedback = "Discharge "
				creature.elemental_until = 0.0
			if combat.battle.link(self, peer, creature):
				damage *= 1.2
				force += 30.0
				feedback += "Crossfire "
		var boost := Ascension.strike(c, age, "" if tag == "Throw" else weapon, siege)
		damage *= Gear.wild_bonus(c, creature.realm) * boost.x
		force += boost.y
		if weapon != "" and not Items.ITEMS[weapon].has("art"):
			var style := Items.discipline(weapon)
			var book: Dictionary = c.get_or_add("mastery", {})
			var total := int(book.get(style, 0)) + 1
			book[style] = total
			mastery = Ascension.Techniques.rank(total)
			damage *= 1.0 + mastery * 0.03
			if mastery > Ascension.Techniques.rank(total - 1):
				_notice(peer, "%s mastery %d  ·  +%d%%" % [style, mastery, mastery * 3])
	if creature.fracture > 0.0:
		damage *= 1.2
	if creature.guardian():
		damage = creature.armored_hit(damage, force, peer_key[peer])
	var great: bool = creature.kind in CreatureScript.GREAT
	if great:
		var whole: float = damage
		damage = creature.turned(player_position(peer), damage, peer_key.get(peer, ""))
		if damage < whole and creature.tell(peer, "turned", 8.0):
			_notice(peer, "Its hide turns your blow. Strike from the side or from behind")
	var broken: bool = creature.pressure(force)
	if broken and Items.original(weapon) == "Heartfire" and tag == "Phoenix Cut":
		c.health = minf(100.0, c.health + 8.0)
	var impact := {
		"weapon": Items.discipline(weapon), "progress": c.get("mastery", {}).get(Items.discipline(weapon), 0),
		"at": creature.shape.global_position, "amount": roundi(minf(damage, creature.health)),
		"target": creature.index, "tag": (feedback + tag).strip_edges(), "crit": crit, "mastery": mastery, "posture": roundi(creature.posture), "broken": broken,
	}
	if _is_local(peer):
		hud.show_impact(impact)
	elif peer_key.has(peer):
		cl_world_state.rpc_id(peer, {"impact": impact})
	_xp(peer, "Combat", minf(damage, creature.health) * 0.5)
	var master: int = creature.owner_id
	if creature.take_damage(damage):
		if master != 0:
			# A tame animal killed in a war is nobody's any more.
			_notice(master, "Your %s was killed by %s" % [creature.creature_name().to_lower(), c["name"]])
			cl_creature_owner.rpc(creature.index, 0, false, "")
		# A practised hunter wastes less of the animal.
		var hunting: int = Skills.level_of(c["skills"], "Hunting")
		var bonus: int = 2 if hunting >= 50 else (1 if hunting >= 20 else 0)
		# The meat is taken at once; the hide stays on the body until skinned.
		var drops: Dictionary = creature.drops()
		drops.erase("Hide")
		for item in drops:
			drops[item] += bonus
		if creature.emberhide and master == 0:
			drops["Coins"] = 5 * creature.tier
		if master == 0 and events.blood and creature.kind not in CreatureScript.PREY and creature.realm == 0 and events.hunt_reward(c):
			drops["Star Filament"] = 1
			saving.soon(saving.char_part(peer_key[peer]))
		if master == 0 and creature.emberhide:
			drops["Sun Ruby"] = 1
		_grant_all(peer, drops)
		_xp(peer, "Hunting", Balance.HUNT_XP[creature.kind] * (1.0 + 1.5 * (creature.tier - 1)))
		_kill_counts(peer, creature.kind)
		if master == 0 and Gear.worn(c, "accessory") == "Spring Reliquary":
			c.health = minf(100.0, c.health + 4.0)
		if creature.guardian():
			myths.fallen(self, creature, peer)
		elif great:
			_great_fallen(peer, creature)


## Server: a great beast is dead. Whoever struck the last blow, and everyone
## who did a fair share of the harm, has its trophy, and the island is told.
func _great_fallen(killer: int, creature) -> void:
	var trophy: String = Balance.GREAT_TROPHY[creature.kind - CreatureScript.Kind.TUSK]
	var names := PackedStringArray()
	var winners := []
	for id in peer_key:
		if id == killer or creature.harm.get(peer_key[id], 0.0) >= creature.max_health() * Balance.GREAT_SHARE:
			_grant_all(id, {trophy: 1, "Star Filament": 1, "Tide Opal": 1})
			winners.append(id)
			boing.award(peer_key[id], "slayer")
			names.append(player_names.get(id, "Someone"))
			if id != killer:
				_xp(id, "Hunting", Balance.HUNT_XP[creature.kind] * (1.0 + 1.5 * (creature.tier - 1)))
	commons.boss(winners)
	creature.harm.clear()
	var last: String = names[names.size() - 1]
	names.remove_at(names.size() - 1)
	var who: String = last if names.is_empty() else "%s and %s" % [", ".join(names), last]
	admin.note("%s was killed by %s" % [creature.creature_name(), who])
	announce("%s has fallen to %s" % [creature.creature_name(), who])


## Check an offer of food. Enough meals and the animal belongs to the player.
func _feed(peer: int, index: int) -> void:
	if combat.battle.fallen.has(peer):
		return
	var c = _char(peer)
	if c == null or index < 0 or index >= creatures.size():
		return
	var creature = creatures[index]
	var food := ""
	for item in creature.diet():
		if Items.has(c["inventory"], item):
			food = item
			break
	var problem := ""
	if food == "" or not creature.is_alive() or creature.is_tame():
		problem = "It is not interested"
	elif not _peer_within(peer, creature.global_position, MAX_FEED_DISTANCE):
		problem = "Too far away"
	else:
		problem = creature.feed()
	if problem != "":
		_notice(peer, problem)
		return
	c["inventory"][food] -= 1
	_push_inventory(peer)
	# The rest of a wolf pack holds back and watches while one of them eats.
	if creature.kind == CreatureScript.Kind.WOLF and creature.legend < 0:
		for other in creatures:
			if other != creature and other.kind == creature.kind and not other.is_tame() and other.global_position.distance_to(creature.global_position) < 30.0:
				other.chew_timer = CreatureScript.CHEW_SECONDS
				other.bite_timer = CreatureScript.CHEW_SECONDS + 1.0
				other.alert = 0.0
	var kind_name: String = creature.creature_name().to_lower()
	var needed: int = creature.meals_needed()
	if Skills.level_of(c["skills"], "Taming") >= 20:
		needed -= 1
	_xp(peer, "Taming", 75.0 if creature.feeds >= needed else 15.0)
	if creature.feeds >= needed:
		creature.owner_key = peer_key[peer]
		cl_creature_owner.rpc(index, peer, false, c["name"])
		creature.owner_key = peer_key[peer]
		_notice(peer, "The %s is yours now" % kind_name)
	else:
		_notice(peer, "The %s eats from your hand  (%d of %d)" % [kind_name, creature.feeds, needed])


## A player tells their own animal to stay or to follow again.
func _command(peer: int, index: int) -> void:
	if combat.battle.fallen.has(peer):
		return
	if index < 0 or index >= creatures.size():
		return
	var creature = creatures[index]
	if creature.owner_id != peer:
		return
	cl_creature_owner.rpc(index, peer, not creature.staying, player_names.get(peer, "Someone"))
	_notice(peer, "It will %s" % ("follow you" if creature.staying else "stay here"))


func _notice(peer: int, text: String) -> void:
	if _is_local(peer):
		player.show_message(text)
	elif peer_key.has(peer):
		cl_notice.rpc_id(peer, text)


## Server: what the Esc menu says of a player's BOING wallets.
func send_wallets(peer: int) -> void:
	var c = _char(peer)
	if c == null:
		return
	var lines: Array = boing.menu_words(c)
	if _is_local(peer):
		hud.set_wallets(lines)
	elif peer_key.has(peer):
		cl_wallets.rpc_id(peer, lines)


@rpc("authority", "call_remote", "reliable")
func cl_wallets(lines: Array) -> void:
	hud.set_wallets(lines)


## Server: how many pieces a player may have standing outside claimed land.
func wild_limit(c: Dictionary) -> int:
	return wild_room + Balance.WILD_PIECES_PER_LEVEL * (Skills.level_of(c["skills"], "Building") - 1)


## Server: how many pieces a player has standing outside claimed land.
func wild_built(key: String) -> int:
	var count := 0
	for node in structures.values():
		if node.owner_key == key and node.kind != "townhall" and node.kind != "outpost" and not node.kind in StructureScript.ENGINES and claim_at(node.position).is_empty():
			count += 1
	return count


## Server: whether a chest outside claimed land opens for this player: for
## whoever built it and for the others of their civilization. A chest from
## before chests had owners opens for anyone.
func _chest_opens(node, key: String, c: Dictionary) -> bool:
	if node.owner_key == "" or node.owner_key == key:
		return true
	var theirs: int = int(characters.get(node.owner_key, {}).get("civ", 0))
	return theirs != 0 and theirs == int(c["civ"])


## Check a build request and, if it fits and is paid for, build it for everyone.
func _place(peer: int, kind: String, pos: Vector3, yaw: float) -> void:
	if combat.battle.fallen.has(peer):
		return
	var c = _char(peer)
	if c == null or not StructureScript.PIECES.has(kind) or kind == "guildhall" or vault_at(pos) != null:
		return
	var piece: Dictionary = StructureScript.PIECES[kind]
	var taken: bool = piece["grid"] and occupied.has(_slot_key(kind, pos))
	if taken or not _peer_within(peer, pos, MAX_BUILD_DISTANCE + 3.0):
		return
	var problem: String = site_problem(kind, pos, c["civ"])
	if problem == "" and (kind in StructureScript.DOORS or kind in ["flagstone","ridge","plaster"]):
		problem = fit_problem(kind, pos, yaw)
	if problem == "" and kind == "outpost" and civ.rank(peer) < 1:
		problem = "Only officers can build an outpost"
	if problem == "" and kind in StructureScript.SITES:
		problem = civ.work_problem(peer, c, kind, pos)
	if problem == "" and kind in StructureScript.ENGINES:
		problem = civ.engine_problem(c)
	if Skills.level_of(c["skills"], "Building") < StructureScript.level_for(kind):
		problem = "You need Building level %d for this" % StructureScript.level_for(kind)
	# Outside claimed land one player can only build so much.
	var wild: bool = kind != "townhall" and kind != "outpost" and not kind in StructureScript.ENGINES and claim_at(pos).is_empty()
	var room: int = wild_limit(c) - wild_built(peer_key[peer]) if wild else 0
	if problem == "" and wild and room <= 0:
		problem = "You have built your %d pieces in the wilds. Take some apart, or build on a civilization's land" % wild_limit(c)
	if problem != "":
		_notice(peer, problem)
		return
	if not Items.can_afford(c["inventory"], piece["cost"]):
		return
	Items.pay(c["inventory"], piece["cost"])
	_push_inventory(peer)
	cl_structure_add.rpc(next_structure_id, kind, pos, yaw, peer)
	var built = structures[next_structure_id]
	built.owner_key = peer_key[peer]
	next_structure_id += 1
	if kind == "townhall":
		civ.founded(peer, c, built)
	elif kind == "outpost":
		built.civ = c["civ"]
	elif kind in StructureScript.SITES:
		built.civ = c["civ"]
		_tell_whose(built)
		_tell_work(built, StructureScript.PIECES[piece["work"]]["cost"].duplicate())
		_notice(peer, "Staked out. It needs %s: anyone of %s can bring it" % [built.needs_text(), civ.civs[c["civ"]]["name"]])
	elif kind in StructureScript.ENGINES:
		built.civ = c["civ"]
		cl_haul.rpc(built.id, 0, pos, yaw, built.civ)
	if kind in ["townhall", "outpost"]:
		civ.push()
	# A piece is worth what went into it.
	var went_in := 0
	for item in piece["cost"]:
		went_in += int(piece["cost"][item])
	# A piece put up in place of one just taken apart teaches nothing, or
	# one wall put up and pulled down all day would make a master builder.
	if int(c.get("unbuilt", 0)) > 0:
		c["unbuilt"] = int(c["unbuilt"]) - 1
	else:
		_xp(peer, "Building", maxf(Balance.BUILD_XP_LEAST, went_in * Balance.BUILD_XP_EACH))
	if kind == "bed":
		c["spawn"] = pos + Vector3(0.0, 0.8, 0.0)
		c["bed"] = true
		_push_map(peer, c)
		_notice(peer, "You will wake up here from now on")
	elif wild and (room - 1 in [0, 1, 2, 3, 5] or (room - 1) % 10 == 0):
		_notice(peer, "That is the last piece you can build in the wilds" if room == 1 else "You can build %d more piece%s in the wilds" % [room - 1, "" if room == 2 else "s"])


## Server: say whose a work or a site is, to every game, so that its name
## can be read on it.
func _tell_whose(node) -> void:
	cl_whose.rpc(node.id, node.civ)


@rpc("authority", "call_local", "reliable")
func cl_whose(id: int, whose: int) -> void:
	if structures.has(id):
		structures[id].civ = whose
		_fly(structures[id])


## Server: say what a site still needs, to every game.
func _tell_work(site, needs: Dictionary) -> void:
	site.needs = needs
	site.show_work()
	cl_work.rpc(site.id, needs)


@rpc("authority", "call_remote", "reliable")
func cl_work(id: int, needs: Dictionary) -> void:
	if structures.has(id):
		structures[id].needs = needs
		structures[id].show_work()
		Sounds.play_at(self, structures[id].position + Vector3(0.0, 1.0, 0.0), "place", -7.0, 0.8)


## Server: a member brings a site what they carry of what it needs. When it
## has everything, the work stands.
func _work_give(peer: int, c: Dictionary, site) -> void:
	var title: String = StructureScript.PIECES[site.kind]["name"].to_lower()
	if not civ.civs.has(site.civ):
		_notice(peer, "Nobody is raising this any more. Take it apart")
		return
	if c["civ"] != site.civ:
		_notice(peer, "Only the people of %s can work on this" % civ.civs[site.civ]["name"])
		return
	var inv: Dictionary = c["inventory"]
	var left: Dictionary = site.needs.duplicate()
	var gave := PackedStringArray()
	var count := 0
	var points := 0
	for item in left:
		var some: int = mini(int(left[item]), int(inv.get(item, 0)))
		if some > 0:
			inv[item] -= some
			left[item] -= some
			count += some
			points += some * Items.value_of(item)
			gave.append("%d %s" % [some, item.to_lower()])
	if count == 0:
		_notice(peer, "The %s needs %s, and you carry none of it" % [title, site.needs_text()])
		return
	_push_inventory(peer)
	_xp(peer, "Building", count * Balance.BUILD_XP_EACH)
	civ.credit(site.civ, points)
	commons.award(peer,"build",count)
	var more := 0
	for item in left:
		more += int(left[item])
	if more > 0:
		_tell_work(site, left)
		_notice(peer, "You add %s. The %s still needs %s" % [", ".join(gave), title, site.needs_text()])
		return
	# Done: the work stands where the site was.
	var kept: Array = [site.position, site.rotation.y, site.owner_key, site.civ]
	var work: String = StructureScript.PIECES[site.kind]["work"]
	cl_structure_remove.rpc(site.id)
	cl_structure_add.rpc(next_structure_id, work, kept[0], kept[1], peer)
	var built = structures[next_structure_id]
	next_structure_id += 1
	built.owner_key = kept[2]
	built.civ = kept[3]
	_tell_whose(built)
	_notice(peer, "You add %s" % ", ".join(gave))
	civ.tell(kept[3], "%s laid the last of a %s: it stands" % [c["name"], StructureScript.PIECES[work]["name"].to_lower()])


## Server: a gate opens and shuts for the people of its civilization and
## for their allies, and for anyone once that civilization is gone.
func _use_gate(peer: int, c: Dictionary, gate) -> void:
	if civ.civs.has(gate.civ) and c["civ"] != gate.civ and not civ.allied(c["civ"], gate.civ):
		_notice(peer, "The gate of %s is shut to you" % civ.civs[gate.civ]["name"])
		return
	gate.open = not gate.open
	gate.show_door()
	cl_door.rpc(gate.id, gate.open, false)


## Server: a member takes a siege engine by its shafts, or lets go of the
## one they have.
func _haul(peer: int, c: Dictionary, id: int) -> void:
	if hauls.has(peer):
		_let_go(hauls[peer])
		return
	if not structures.has(id) or not structures[id].kind in StructureScript.ENGINES:
		return
	var node = structures[id]
	var at = player_position(peer)
	if at == null or at.distance_to(node.position) > Balance.ENGINE_LET_GO:
		return
	if hauled.has(id):
		_notice(peer, "%s has its shafts" % player_names.get(hauled[id], "Somebody"))
		return
	if civ.civs.has(node.civ) and c["civ"] != node.civ:
		var title: String = StructureScript.PIECES[node.kind]["name"].to_lower()
		var theirs: String = civ.civs[node.civ]["name"]
		if not civ.at_war(c["civ"], node.civ):
			_notice(peer, "This %s belongs to %s" % [title, theirs])
			return
		# An enemy's engine that has been beaten down, with nobody at its
		# shafts, is taken by whoever takes them.
		if node.health > node.max_health() * Balance.ENGINE_CAPTURE:
			_notice(peer, "This %s belongs to %s. Beaten below a third of its strength, it could be taken" % [title, theirs])
			return
		civ.tell(node.civ, "%s of %s has captured your %s" % [c["name"], civ.civs[c["civ"]]["name"], title])
		civ.tell(c["civ"], "%s has captured a %s from %s" % [c["name"], title, theirs])
		civ.record("%s captured a %s from %s" % [civ.civs[c["civ"]]["name"], title, theirs])
		node.civ = c["civ"]
		node.owner_key = peer_key[peer]
	hauled[id] = peer
	hauls[peer] = id
	cl_haul.rpc(id, peer, node.position, node.rotation.y, node.civ)


## Server: a siege engine is let go of, and stands where it is.
func _let_go(id: int) -> void:
	hauls.erase(hauled.get(id, 0))
	hauled.erase(id)
	if structures.has(id):
		var node = structures[id]
		cl_haul.rpc(id, 0, node.position, node.rotation.y, node.civ)


## Who has a siege engine's shafts (0 for nobody), exactly where it stands,
## and whose it is.
@rpc("authority", "call_local", "reliable")
func cl_haul(id: int, peer: int, pos: Vector3, yaw: float, whose: int) -> void:
	if not structures.has(id):
		return
	var node = structures[id]
	node.civ = whose
	_fly(node)
	node.set_held(peer)
	node.roll_to(pos, yaw, true)
	if peer == multiplayer.get_unique_id() and not dedicated:
		player.hauling = id
		player.show_message("You take the shafts. Walk, and it rolls ahead of you" if node.kind == "ram" else "You take the shafts. Walk, and it rolls ahead of you; it throws the way it faces")
	elif player.hauling == id:
		player.hauling = -1


## Where a siege engine that is being wheeled has got to.
@rpc("authority", "call_remote", "unreliable_ordered")
func cl_engine_at(id: int, pos: Vector3, yaw: float) -> void:
	if structures.has(id):
		structures[id].roll_to(pos, yaw, false)


## A siege engine is worked. With a time, a stone flies from it to a place.
@rpc("authority", "call_local", "reliable")
func cl_engine_work(id: int, to: Vector3, seconds: float) -> void:
	if not structures.has(id) or dedicated:
		return
	var node = structures[id]
	node.work()
	Sounds.play_at(self, node.position + Vector3(0.0, 1.5, 0.0), "swing" if seconds > 0.0 else "hit", 0.0, 0.6, 70.0)
	if seconds <= 0.0:
		return
	var stone := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.32
	ball.height = 0.6
	stone.mesh = ball
	stone.material_override = Mat.shader("res://shaders/rock.gdshader")
	add_child(stone)
	var from: Vector3 = node.position + Vector3(0.0, 3.4, 0.0)
	var high: float = from.distance_to(to) * 0.3
	stone.position = from
	var fly := func(t: float) -> void:
		stone.position = from.lerp(to, t) + Vector3(0.0, 4.0 * high * t * (1.0 - t), 0.0)
	var t := create_tween()
	t.tween_method(fly, 0.0, 1.0, seconds)
	t.tween_callback(func() -> void:
		Sounds.play_at(self, to + Vector3(0.0, 0.5, 0.0), "place", 2.0, 0.5, 90.0)
		stone.queue_free())


## Server: why a siege engine cannot be wheeled from one spot to another by
## this character, or "".
func _roll_problem(c: Dictionary, from: Vector3, to: Vector3) -> String:
	if terrain.height_at(to.x, to.z) < terrain.water_level - 0.3:
		return "It will not roll into the water"
	if town_at(to, 3.0) != "":
		return "Siege engines are kept out of market towns"
	var land: Dictionary = claim_at(to)
	if not land.is_empty() and land["id"] != c["civ"] and not civ.allied(c["civ"], land["id"]) and not civ.at_war(c["civ"], land["id"]):
		return "You are not at war with %s: it stays off their land" % land["name"]
	if _wall_between(from, to):
		return "Something is in its way"
	return ""


## Server: every siege engine in hand keeps ahead of whoever has it, and
## every stone in the air comes down when its time is up.
func _tick_engines() -> void:
	var now: int = Time.get_ticks_msec()
	for id in hauled.keys():
		var peer: int = hauled[id]
		var c = _char(peer) if peer_key.has(peer) else null
		var at = player_position(peer) if c != null else null
		if not structures.has(id):
			hauled.erase(id)
			hauls.erase(peer)
			continue
		var node = structures[id]
		if at == null or Vector2(at.x - node.position.x, at.z - node.position.z).length() > Balance.ENGINE_LET_GO:
			_let_go(id)
			continue
		var yaw: float = combat._yaw(peer)
		var want: Vector3 = at + Vector3(-sin(yaw), 0.0, -cos(yaw)) * Balance.ENGINE_AHEAD
		want.y = terrain.height_at(want.x, want.z)
		if want.distance_to(node.position) < 0.02 and absf(angle_difference(yaw, node.rotation.y)) < 0.01:
			continue
		var why: String = _roll_problem(c, node.position, want)
		if why != "":
			# It turns where it stands, and goes no further.
			want = node.position
			if now - int(engine_said.get(id, 0)) > 4000:
				engine_said[id] = now
				_notice(peer, why)
		node.roll_to(want, yaw, true)
		if now - int(engine_told.get(id, 0)) >= 100:
			engine_told[id] = now
			cl_engine_at.rpc(id, want, yaw)
	for shot in boulders.duplicate():
		if now < shot["when"]:
			continue
		boulders.erase(shot)
		var c = _char(shot["peer"]) if peer_key.has(shot["peer"]) else null
		if c == null:
			continue
		var at: Vector3 = shot["at"]
		for node in structures.values():
			if structures.has(node.id) and absf(node.position.y - at.y) < 8.0 and StructureScript.ground_distance(node, at) <= Balance.CATAPULT_BURST and combat.siege_problem(c, node) == "":
				combat.batter(shot["peer"], c, node, Balance.CATAPULT_DAMAGE)
		for target in peer_key.keys():
			var there = player_position(target)
			if target != shot["peer"] and there != null and there.distance_to(at) <= Balance.CATAPULT_BURST and combat.fight_problem(shot["peer"], target) == "":
				combat._strike(shot["peer"], target, Balance.CATAPULT_HURT, "A stone from a catapult hits you")
		# And animals under it: wild ones, and the tame ones of an enemy.
		for creature in creatures:
			if creature.is_alive() and (not creature.is_tame() or _pet_foe(shot["peer"], creature)) and creature.global_position.distance_to(at) <= Balance.CATAPULT_BURST:
				_hit_creature(shot["peer"], c, creature, Balance.CATAPULT_HURT, 18.0, "", false, 0, "", true)


## Server: whoever has a siege engine's shafts works it. A ram strikes the
## nearest thing of an enemy's at its head; a catapult throws stone `far`
## metres the way it faces.
func _engine_use(peer: int, c: Dictionary, far: float) -> void:
	if not hauls.has(peer) or not structures.has(hauls[peer]):
		return
	var node = structures[hauls[peer]]
	var now: int = Time.get_ticks_msec()
	var ahead := Vector3(-sin(node.rotation.y), 0.0, -cos(node.rotation.y))
	if node.kind == "ram":
		var head: Vector3 = node.position + ahead * 2.0
		var best = null
		var best_d: float = Balance.RAM_REACH * 2.0
		var why := ""
		for other in structures.values():
			if other == node or absf(other.position.y - node.position.y) > 6.0:
				continue
			var d: float = StructureScript.ground_distance(other, head)
			if d > Balance.RAM_REACH:
				continue
			var problem: String = combat.siege_problem(c, other)
			# A wall or a door before the floor under it or the roof over it.
			if other.kind in ["floor", "roof", "stairs", "flagstone", "ridge"]:
				d += Balance.RAM_REACH
			if problem == "" and d <= best_d:
				best = other
				best_d = d
			elif problem != "" and problem != "no":
				why = problem
		if best == null:
			_notice(peer, why if why != "" else "Bring its head up to a building of a civilization you are at war with")
			return
		if not combat.ready(peer, c, Balance.RAM_STAMINA, Balance.RAM_SECONDS):
			return
		cl_engine_work.rpc(node.id, Vector3.ZERO, 0.0)
		combat.batter(peer, c, best, Balance.RAM_DAMAGE)
		return
	if now < int(engine_next.get(node.id, 0)):
		_notice(peer, "Its arm is still being wound back")
		return
	if town_at(node.position, 3.0) != "":
		return
	var have: int = int(c["inventory"].get("Stone", 0))
	if have < Balance.CATAPULT_STONE:
		_notice(peer, "A catapult throws %d stone at a time, and you carry %d" % [Balance.CATAPULT_STONE, have])
		return
	Items.pay(c["inventory"], {"Stone": Balance.CATAPULT_STONE})
	_push_inventory(peer)
	engine_next[node.id] = now + int(Balance.CATAPULT_SECONDS * 1000.0)
	var reach: float = clampf(far, Balance.CATAPULT_NEAR, Balance.CATAPULT_FAR)
	var to: Vector3 = node.position + ahead * reach
	to.y = maxf(terrain.height_at(to.x, to.z), terrain.water_level)
	var seconds: float = 1.0 + reach / 30.0
	boulders.append({"at": to, "when": now + int(seconds * 1000.0), "peer": peer})
	cl_engine_work.rpc(node.id, to, seconds)


## Server: an officer keeps a chest on their civilization's land for its
## officers and leader, or opens it to every member again.
func _keep_chest(peer: int, c: Dictionary, chest) -> void:
	var land: Dictionary = claim_at(chest.position)
	if land.is_empty() or land["id"] != c["civ"]:
		_notice(peer, "Only a chest on your civilization's land can be kept for its officers")
		return
	if civ.rank(peer) < 1:
		_notice(peer, "Only the leader and officers can do that")
		return
	chest.locked = not chest.locked
	chest.show_door()
	cl_door.rpc(chest.id, false, chest.locked)
	_notice(peer, "This chest is now kept for the officers and leader of %s" % land["name"] if chest.locked else "This chest is open to every member of %s again" % land["name"])


## Server: a player writes on a sign. Only whoever put it up can, or on a
## civilization's land its members.
func _write_sign(peer: int, c: Dictionary, node, wanted: String) -> void:
	if admin.silenced.has(peer_key[peer]):
		_notice(peer, "Whoever runs this world has stopped you writing")
		return
	var mine: bool = node.owner_key == peer_key[peer]
	var land: Dictionary = claim_at(node.position)
	if not land.is_empty():
		mine = land["id"] == c["civ"]
	if not mine:
		_notice(peer, "Only %s can write on this sign" % ("the people of %s" % land["name"] if not land.is_empty() else "whoever put it up"))
		return
	# Letters only: anything that is not print becomes a space.
	var clean := ""
	for i in mini(wanted.length(), 200):
		clean += wanted[i] if wanted.unicode_at(i) >= 32 and wanted.unicode_at(i) != 127 else " "
	clean = admin.hush(clean.strip_edges().left(Balance.SIGN_LETTERS).strip_edges())
	cl_sign.rpc(node.id, clean)


@rpc("authority", "call_local", "reliable")
func cl_sign(id: int, text: String) -> void:
	if structures.has(id):
		structures[id].text = text
		structures[id].show_text()


## Server: a player mends a weathered piece, or, if it is sound and made of
## wood, rebuilds it where it stands as the stone or iron piece.
func _mend(peer: int, c: Dictionary, node) -> void:
	var today: int = cal_day()
	var inv: Dictionary = c["inventory"]
	if node.weathered(today) >= Balance.WEATHER_MEND_FROM:
		var needs: Dictionary = node.mend_cost(today)
		if not Items.can_afford(inv, needs):
			_notice(peer, "Mending this needs %s" % Items.cost_text(needs))
			return
		Items.pay(inv, needs)
		_push_inventory(peer)
		var spent := 0
		for item in needs:
			spent += int(needs[item])
		cl_mended.rpc(node.id, today)
		_xp(peer, "Building", spent * Balance.BUILD_XP_EACH)
		_notice(peer, "Mended: it is as good as new")
		return
	var into: String = StructureScript.REBUILT.get(node.kind, "")
	if into == "":
		_notice(peer, "There is nothing to mend" if StructureScript.PIECES[node.kind].has("health") else "This does not weather")
		return
	var problem: String = civ.remove_problem(peer, c, node)
	if problem == "" and Skills.level_of(c["skills"], "Building") < StructureScript.level_for(into):
		problem = "You need Building level %d for this" % StructureScript.level_for(into)
	var piece: Dictionary = StructureScript.PIECES[into]
	if problem == "" and not Items.can_afford(inv, piece["cost"]):
		problem = "Rebuilding this as %s %s needs %s" % ["an" if into == "irondoor" else "a", piece["name"].to_lower(), Items.cost_text(piece["cost"])]
	if problem != "":
		_notice(peer, problem)
		return
	Items.pay(inv, piece["cost"])
	# The old piece comes back as if it had been taken apart, and the new
	# one keeps its builder, its lock, and any blows it has taken.
	var kept: Array = [node.position, node.rotation.y, node.owner_key, node.civ, node.open, node.locked, minf(node.health / node.max_health(), 1.0)]
	var back: Dictionary = _back_from(c, node.kind)
	cl_structure_remove.rpc(node.id)
	cl_structure_add.rpc(next_structure_id, into, kept[0], kept[1], peer)
	var built = structures[next_structure_id]
	next_structure_id += 1
	built.owner_key = kept[2]
	built.civ = kept[3]
	if into in StructureScript.DOORS:
		built.open = kept[4]
		built.locked = kept[5]
		built.show_door()
		cl_door.rpc(built.id, built.open, built.locked)
	if kept[6] < 1.0:
		cl_structure_hit.rpc(built.id, built.max_health() * kept[6])
	var went_in := 0
	for item in piece["cost"]:
		went_in += int(piece["cost"][item])
	_xp(peer, "Building", maxf(Balance.BUILD_XP_LEAST, went_in * Balance.BUILD_XP_EACH))
	_grant_all(peer, back)
	if back.is_empty():
		_push_inventory(peer)


## What taking a piece of this kind apart gives this character back.
func _back_from(c: Dictionary, kind: String) -> Dictionary:
	var skilled: bool = Skills.level_of(c["skills"], "Building") >= Balance.BUILD_BACK_LEVEL
	var share: float = Balance.BUILD_BACK_SKILLED if skilled else Balance.BUILD_BACK
	var cost: Dictionary = StructureScript.PIECES[kind]["cost"]
	var back := {}
	for item in cost:
		if floori(int(cost[item]) * share) > 0:
			back[item] = floori(int(cost[item]) * share)
	return back


## Server: a player mends every weathered piece near them that they carry
## the materials for, the worst first.
func _mend_all(peer: int, c: Dictionary, at: Vector3) -> void:
	var today: int = cal_day()
	var inv: Dictionary = c["inventory"]
	var worn: Array = []
	for node in structures.values():
		if node.position.distance_to(at) <= Balance.MEND_ALL_REACH and node.weathered(today) >= Balance.WEATHER_MEND_FROM:
			worn.append(node)
	if worn.is_empty():
		_notice(peer, "Nothing within %d m needs mending" % int(Balance.MEND_ALL_REACH))
		return
	worn.sort_custom(func(a, b): return a.weathered(today) > b.weathered(today))
	var done := 0
	var spent := 0
	for node in worn:
		var needs: Dictionary = node.mend_cost(today)
		if not Items.can_afford(inv, needs):
			continue
		Items.pay(inv, needs)
		for item in needs:
			spent += int(needs[item])
		cl_mended.rpc(node.id, today)
		done += 1
	if done > 0:
		_push_inventory(peer)
		_xp(peer, "Building", spent * Balance.BUILD_XP_EACH)
	var left: int = worn.size() - done
	if done == 0:
		_notice(peer, "You do not carry what the weathered piece here needs" if left == 1 else "You do not carry what any of the %d weathered pieces here needs" % left)
	else:
		_notice(peer, "Mended %d piece%s%s" % [done, "" if done == 1 else "s", "" if left == 0 else "; %d more need%s materials you do not carry" % [left, "s" if left == 1 else ""]])


## Many pieces mended at once, and quietly: a civilization's upkeep.
@rpc("authority", "call_local", "reliable")
func cl_mended_many(ids: PackedInt32Array, on_day: int) -> void:
	for id in ids:
		if structures.has(id):
			structures[id].since = on_day
			structures[id].show_wear(cal_day())


@rpc("authority", "call_local", "reliable")
func cl_mended(id: int, on_day: int) -> void:
	if structures.has(id):
		structures[id].since = on_day
		structures[id].show_wear(cal_day())
		Sounds.play_at(self, structures[id].position + Vector3(0.0, 1.0, 0.0), "place", -5.0, 1.2)


## Server: a player opens or shuts a door, or locks it. A locked door opens
## only for whoever built it, or on a civilization's land for its members.
func _use_door(peer: int, c: Dictionary, door, lock: bool) -> void:
	var mine: bool = door.owner_key == peer_key[peer]
	var land: Dictionary = claim_at(door.position)
	if not land.is_empty():
		mine = land["id"] == c["civ"]
	if lock:
		if not mine:
			_notice(peer, "Only %s can lock this door" % ("the people of %s" % land["name"] if not land.is_empty() else "whoever built it"))
			return
		door.locked = not door.locked
		_notice(peer, "Locked: it opens only for %s" % ("your civilization" if not land.is_empty() else "you") if door.locked else "Unlocked: anyone can open it")
	else:
		if door.locked and not mine:
			_notice(peer, "The door is locked")
			return
		door.open = not door.open
	door.show_door()
	cl_door.rpc(door.id, door.open, door.locked)


@rpc("authority", "call_remote", "reliable")
func cl_door(id: int, open: bool, locked: bool) -> void:
	if structures.has(id):
		structures[id].open = open
		structures[id].locked = locked
		structures[id].show_door()
		Sounds.play_at(self, structures[id].position + Vector3(0.0, 1.0, 0.0), "place", -8.0, 1.5)


## Server: time passes for every plot. Rain waters them all; wet soil dries.
func _grow_crops(step: float) -> void:
	for plot in plots.values():
		var stage: int = plot.crop_stage()
		var was_wet: bool = plot.wet > 0.0
		# Rain waters a plot; snow does not.
		if raining and not snows_at(plot.position):
			plot.wet = maxf(plot.wet, Balance.CROP_RAIN_WET + step)
		var wet_time: float = minf(plot.wet, step)
		plot.wet = maxf(plot.wet - step, 0.0)
		if plot.planted and plot.growth < 1.0:
			var rate := 1.5 if homes.sheltered(plot.position) else 1.0
			plot.growth = minf(plot.growth + rate * (wet_time + (step - wet_time) * Balance.CROP_DRY) / Balance.CROP_SECONDS, 1.0)
		if plot.crop_stage() != stage or (plot.wet > 0.0) != was_wet:
			_tell_plot(plot)


func _tell_plot(plot) -> void:
	plot.show_crop()
	cl_plot.rpc(plot.id, plot.planted, plot.growth, plot.wet > 0.0)


@rpc("authority", "call_remote", "reliable")
func cl_plot(id: int, planted: bool, growth: float, wet: bool) -> void:
	if plots.has(id):
		plots[id].planted = planted
		plots[id].growth = growth
		plots[id].wet = 1.0 if wet else 0.0
		plots[id].show_crop()


## Server: a player presses E on a plot: plant it, water it, or harvest it,
## whichever it needs.
func _tend(peer: int, c: Dictionary, plot) -> void:
	var inv: Dictionary = c["inventory"]
	var land: Dictionary = claim_at(plot.position)
	if not land.is_empty() and land["id"] != c["civ"]:
		_notice(peer, "This plot belongs to %s" % land["name"])
		return
	if not plot.planted:
		if not Items.has(inv, "Seeds"):
			_notice(peer, "You need seeds: a bush gives one at every third picking")
			return
		inv["Seeds"] -= 1
		plot.planted = true
		plot.growth = 0.0
		_push_inventory(peer)
		_notice(peer, "You plant the seeds. Water them, or wait for rain" if plot.wet <= 0.0 else "You plant the seeds in wet earth")
		_xp(peer, "Foraging", 5.0)
	elif plot.growth >= 1.0:
		plot.planted = false
		plot.growth = 0.0
		_grant_all(peer, {"Squash": Balance.CROP_YIELD, "Seeds": Balance.CROP_SEEDS})
		_xp(peer, "Foraging", 20.0)
	elif plot.wet <= 0.0 and Items.has(inv, "Full Waterskin"):
		inv["Full Waterskin"] -= 1
		inv["Waterskin"] = int(inv.get("Waterskin", 0)) + 1
		plot.wet = Balance.CROP_WET_SECONDS
		_push_inventory(peer)
		_notice(peer, "You water the plot: it will stay wet for a day")
	else:
		var grown: int = floori(plot.growth * 100.0)
		_notice(peer, "%d%% grown, and watered" % grown if plot.wet > 0.0 else "%d%% grown. The soil is dry: fill a waterskin to water it" % grown)
		return
	_tell_plot(plot)


## Take a piece apart and return half of what it cost, or three quarters to
## a practised builder.
func _remove(peer: int, id: int) -> void:
	if combat.battle.fallen.has(peer):
		return
	if _char(peer) == null or not structures.has(id):
		return
	var node = structures[id]
	if not _peer_within(peer, node.position, MAX_BUILD_DISTANCE + 3.0):
		return
	var problem: String = civ.remove_problem(peer, _char(peer), node)
	# Somebody else's chest in the wilds stays where it is, full or empty.
	if problem == "" and node.kind == "chest" and claim_at(node.position).is_empty() and not _chest_opens(node, peer_key[peer], _char(peer)):
		_notice(peer, "This chest belongs to %s" % _owner_name(node.owner_key))
		return
	if problem != "":
		# In a war, what cannot be taken apart can be broken down.
		var blow: String = combat.siege(peer, _char(peer), node)
		if blow != "hit":
			_notice(peer, problem if blow == "" else blow)
		return
	if node.kind == "stall" and (node.home.get("stock",0) > 0 or node.home.get("coins",0) > 0):
		_notice(peer,"Withdraw stock and collect proceeds before dismantling")
		return
	if node.kind in ["lodge","warren"] and node.home.get("count",0) > 0 and node.owner_key != peer_key[peer]:
		_notice(peer,"Only its owner can dismantle an occupied home")
		return
	if Items.weight(node.items) > 0.0:
		_notice(peer, "Empty the chest first")
		return
	if node.kind in StructureScript.DOORWAYS and occupied.has(_slot_key("door", node.position)):
		_notice(peer, "Take the door out first")
		return
	var gone: Array = [node.kind, node.civ, node.position]
	var back: Dictionary = _back_from(_char(peer), gone[0])
	_char(peer)["unbuilt"] = mini(int(_char(peer).get("unbuilt", 0)) + 1, Balance.UNBUILT_MOST)
	if node.kind in StructureScript.SITES:
		# Half of what had been brought to it comes back as well.
		var cost: Dictionary = StructureScript.PIECES[StructureScript.PIECES[node.kind]["work"]]["cost"]
		for item in cost:
			var half: int = (int(cost[item]) - int(node.needs.get(item, 0))) / 2
			if half > 0:
				back[item] = int(back.get(item, 0)) + half
	cl_structure_remove.rpc(id)
	civ.removed(gone[0], gone[1], gone[2])
	_grant_all(peer, back)


func _grant(peer: int, item: String, amount: int) -> void:
	_grant_all(peer, {item: amount})


## Server: add things to what a player carries and tell them.
func _grant_all(peer: int, gained: Dictionary) -> void:
	var c = _char(peer)
	if c == null or gained.is_empty():
		return
	for item in gained:
		c["inventory"][item] = int(c["inventory"].get(item, 0)) + int(gained[item])
	_push_inventory(peer, gained)


func _show_outfit(id: int, look: Dictionary) -> void:
	outfits[id] = look
	if _is_local(id):
		player.outfit = look
		player.figure.dress_gear(look)
	elif remote_players.has(id):
		remote_players[id].dress_gear(look)


# Send only changes, never the private inventory behind the equipped slots.
func _sync_outfit(id: int, c: Dictionary) -> void:
	var look := Gear.outfit(c)
	Ascension.decorate(c, look)
	if outfits.get(id, {}) == look:
		return
	_show_outfit(id, look)
	for other in peer_key:
		if not _is_local(other):
			cl_world_state.rpc_id(other, {"outfit": id, "look": look})


## Server: send a player the current list of what they carry.
func _push_inventory(peer: int, gained: Dictionary = {}) -> void:
	var c = _char(peer)
	if c == null:
		return
	Wear.tidy(c["inventory"], c["wear"])
	_sync_outfit(peer, c)
	if _is_local(peer):
		player.set_inventory(c["inventory"], gained, Wear.shown(c["wear"]))
	else:
		cl_inventory.rpc_id(peer, c["inventory"], gained, Wear.shown(c["wear"]))


## Server: one more use of a tool or piece of gear. It breaks when used up.
## The caller sends the inventory afterwards.
func _wear(peer: int, item: String) -> void:
	var c = _char(peer)
	var most: int = Items.max_uses(item)
	if c == null or most == 0 or not Items.has(c["inventory"], item):
		return
	var left: int = Wear.in_use(c["wear"], item, most) - 1
	if left > 0:
		Wear.set_in_use(c["wear"], item, left)
		return
	# One breaks. The next most worn carried, if any, is in use now.
	c["inventory"][item] = int(c["inventory"][item]) - 1
	Wear.drop_in_use(c["wear"], item)
	_notice(peer, "Your torch has burned out" if item == "Torch" else "Your %s broke" % item.to_lower())


## Server: experience earned in a skill. Those of the earner's party who are
## near have a share of it too, which costs the earner nothing.
func _xp(peer: int, skill: String, amount: float) -> void:
	_xp_one(peer, skill, amount)
	var now: int = Time.get_ticks_msec()
	earned_at[peer] = now
	var share: float = amount * Balance.PARTY_SHARE
	if roundi(share) < 1 or skill in Balance.PARTY_NOT_SHARED:
		return
	for id in social.near(peer, Balance.PARTY_REACH):
		# A share is for those who are at work themselves: what is shared
		# with somebody does not count as their earning it.
		if earned_at.has(id) and now - int(earned_at[id]) <= int(Balance.PARTY_IDLE_SECONDS * 1000.0):
			_xp_one(id, skill, share)


## Server: when each player last earned experience by their own doing.
var earned_at := {}


## Server: experience for one player alone.
func _xp_one(peer: int, skill: String, amount: float) -> void:
	var c = _char(peer)
	if c == null or amount <= 0.0:
		return
	var gained: int = maxi(roundi(amount * Ascension.xp_factor(c, skill)), 1)
	var was: int = Skills.level_of(c["skills"], skill)
	var total: int = int(c["skills"].get(skill, 0)) + gained
	c["skills"][skill] = total
	if was < Skills.MAX_LEVEL and Skills.level_of(c["skills"], skill) >= Skills.MAX_LEVEL:
		boing.award(peer_key.get(peer, ""), "master")
	if _is_local(peer):
		player.xp_gained(skill, total, gained)
	else:
		cl_xp.rpc_id(peer, skill, total, gained)


func _peer_within(peer: int, point: Vector3, distance: float) -> bool:
	var from = player_position(peer)
	return from != null and from.distance_to(point) <= distance


# --- Characters (server) ----------------------------------------------------

## The character a connected player is playing, or null.
func _char(peer: int) -> Variant:
	return characters.get(peer_key.get(peer, ""), null)


func _owner_name(key: String) -> String:
	return characters.get(key, {}).get("name", "Someone")


## A player has arrived: find their character from last time, or start one.
func _enter(peer: int, player_name: String, key: String, tamed: Variant = null) -> Dictionary:
	key = key.substr(0, 64)
	if key.length() < 8:
		key = "guest-%d" % peer
	# The same key twice at once (two games on one PC) is a second character.
	while key in peer_key.values():
		key += "+"
	peer_key[peer] = key
	if not characters.has(key):
		saving.note_character(key)
		characters[key] = {"inventory": {}, "skills": {}, "health": 100.0, "hunger": 100.0, "thirst": 100.0, "warmth": 100.0, "pos": Vector3.ZERO, "has_pos": false, "born": cal_day()}
	var c: Dictionary = characters[key]
	if not c.has("spawn"):
		# Newcomers are shared out among the towns of the first region, so
		# that a crowd does not all arrive in one place. Tests keep together.
		var town: int = 0 if allow_tests else starters[(characters.size() - 1) % starters.size()]
		c["spawn"] = _spawn_for(peer, town)
	c["name"] = player_name
	# Once their game is ready for it, it is told of the hunts they hold.
	if c.has("jobs"):
		get_tree().create_timer(2.0).timeout.connect(func(): _push_hunts(peer))
	if not c.has("skills"):
		c["skills"] = {}
	for part in ["wear", "bank", "bank_wear", "collect"]:
		if not c.has(part):
			c[part] = {}
	if not c.has("found"):
		c["found"] = []
	# The towns they have walked into, which is where the carter will take them.
	if not c.has("towns"):
		c["towns"] = []
	if not c.has("known"):
		c["known"] = []
		# A newcomer has heard of one place: the nearest to where they begin.
		var heard = place_lead(c, c["spawn"]) if c["found"].is_empty() else null
		if heard != null:
			c["known"].append(heard.title)
	if not c.has("marks"):
		c["marks"] = []
	if not c.has("bed"):
		c["bed"] = false
	if not Chart.sound(c.get("chart")):
		# They know the country round where they begin.
		c["chart"] = Chart.blank()
		Chart.uncover(c["chart"], c["spawn"], terrain.SIZE, Chart.START)
		if c["has_pos"]:
			Chart.uncover(c["chart"], c["pos"], terrain.SIZE)
	c["sheltered"] = false
	c["shelter_timer"] = 0.0
	c["stamina"] = 100.0
	c["blocking"] = false
	c["next_swing"] = 0
	# A disconnected player starts outside the entrance, never behind a seal.
	if c.has("expedition_return"):
		c.pos = c.expedition_return
		c.erase("expedition_return")
	var chamber = vault_at(c["pos"])
	if chamber != null:
		c["pos"] = chamber.outside
	civ.enter(c, key)
	player_names[peer] = player_name
	# Their animals have been waiting for them.
	for animal in tame_animals.values():
		if animal.owner_key == key:
			cl_creature_owner.rpc(animal.index, peer, animal.staying, player_name)
		if tamed != null and animal.is_tame():
			tamed.append([animal.index, animal.owner_id, animal.staying, _owner_name(animal.owner_key)])
	return c


## Hunger, thirst, warmth, and health for everyone in the world.
func _tick_characters(delta: float) -> void:
	needs_timer -= delta
	var due := needs_timer <= 0.0
	if due:
		if dedicated:
			needs_group = (needs_group + 1) % NEEDS_GROUPS
			needs_timer = maxf(0.0, needs_timer + NEEDS_SYNC_INTERVAL / NEEDS_GROUPS)
		else:
			needs_timer = NEEDS_SYNC_INTERVAL
	var current_season := season()
	for peer in peer_key.keys():
		var c: Dictionary = _char(peer)
		var at = player_position(peer)
		if at == null:
			continue
		var pos: Vector3 = at
		c["pos"] = pos
		c["has_pos"] = true
		if combat.battle.fallen.has(peer):
			if age >= combat.battle.fallen[peer]:
				_kill(peer, "Your rescue window expired.")
			continue
		if c.has("rescue_interrupted"):
			_kill(peer, "You fell before help arrived.")
			continue
		var send: bool = due and (not dedicated or peer % NEEDS_GROUPS == needs_group)
		if send:
			var inside: String = town_at(pos)
			if inside != "" and not inside in c["towns"]:
				c["towns"].append(inside)
		if torch_lit(peer):
			# A torch in the hand burns down, a second at a time.
			# In a storm, out from under a roof, it burns away faster.
			torch_time[peer] = torch_time.get(peer, 0.0) + delta * (Balance.TORCH_STORM if weather == W_STORM and not c.get("sheltered", false) else 1.0)
			if torch_time[peer] >= 1.0:
				torch_time[peer] -= 1.0
				_wear(peer, "Torch")
				if not Items.has(c["inventory"], "Torch") or Wear.in_use(c["wear"], "Torch", 0) % 10 == 0:
					_push_inventory(peer)

		# Running burns food and water faster.
		var speed: float = Vector2(player.velocity.x, player.velocity.z).length() if _is_local(peer) else remote_players[peer].speed
		var effort: float = Balance.RUNNING_EFFORT if speed > 6.0 else 1.0
		c["hunger"] = maxf(c["hunger"] - Balance.HUNGER_PER_SECOND * effort * delta, 0.0)
		c["thirst"] = maxf(c["thirst"] - Balance.THIRST_PER_SECOND * effort * delta, 0.0)
		# _sort_players just checked this same position for wildlife.
		var inside_vault: bool = remote_players[peer].nearby_entry[3] if dedicated else vault_at(pos) != null
		_tick_warmth(peer, c, pos, delta, current_season, inside_vault)
		# Sprinting spends stamina; a raised guard keeps it from coming back.
		var meal: String = c.get("meal", "")
		if atlas.trips.has(peer):
			pass
		elif speed > 6.0:
			c["stamina"] = maxf(c["stamina"] - Balance.SPRINT_STAMINA * Items.sprint_cost(c["inventory"], meal) * delta, 0.0)
		elif not c["blocking"] and c["stamina"] < 100.0:
			c["stamina"] = minf(c["stamina"] + Balance.STAMINA_BACK * Items.breath_back(c["inventory"], meal) * delta, 100.0)
		# The good of a meal wears off.
		if c.get("meal", "") != "":
			c["meal_left"] = float(c.get("meal_left", 0.0)) - delta
			if c["meal_left"] <= 0.0:
				_set_meal(peer, c, "", 0.0)
				_notice(peer, "The good of your meal has worn off")
		if c["hunger"] <= 0.0 or c["thirst"] <= 0.0:
			c["health"] -= Balance.STARVING_DAMAGE * delta
		elif c["hunger"] > Balance.HEALING_NEEDS_FOOD and c["thirst"] > Balance.HEALING_NEEDS_FOOD and c["warmth"] > Balance.HEALING_NEEDS_WARMTH:
			c["health"] = minf(c["health"] + Balance.HEALING * delta, 100.0)
		if c["warmth"] <= 0.0:
			c["health"] -= Balance.FREEZING_DAMAGE * delta
		if c["health"] <= 0.0:
			_kill(peer, "You died.")

		if _is_local(peer):
			player.set_needs(c["health"], c["hunger"], c["thirst"], c["warmth"], c["sheltered"], c["stamina"])
		elif send:
			cl_needs.rpc_id(peer, c["health"], c["hunger"], c["thirst"], c["warmth"], c["sheltered"], c["stamina"])


## Cold comes from the night, the rain, and the water. A campfire warms you
## quickly, a roof keeps the rain off, and hide armor halves the chill.
func _tick_warmth(peer: int, c: Dictionary, pos: Vector3, delta: float, current_season: int = season(), inside_vault: bool = vault_at(pos) != null) -> void:
	if inside_vault:
		c["sheltered"] = true
		c["shelter_timer"] = 0.0
		return
	c["shelter_timer"] -= delta
	if c["shelter_timer"] <= 0.0:
		c["shelter_timer"] = 0.5
		# What they have seen of the island is kept with them.
		Chart.uncover(c["chart"], pos, terrain.SIZE, Chart.SIGHT * (Balance.COMPASS_REACH if Items.has(c["inventory"], "Old Compass") else 1.0))
		if structures.is_empty():
			c["sheltered"] = false
		else:
			var from: Vector3 = pos + Vector3(0.0, 1.7, 0.0)
			var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, 7.0, 0.0))
			query.exclude = [player.get_rid()]
			var above: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
			c["sheltered"] = not above.is_empty() and above["collider"].has_method("structure_kind")

	var cold: float = 0.0
	var region: int
	var avatar = remote_players.get(peer) if dedicated else null
	if avatar != null:
		if avatar.region_sample != pos:
			avatar.region_sample = pos
			avatar.region_number = terrain.region_at(pos.x, pos.z)
		region = avatar.region_number
	else:
		region = terrain.region_at(pos.x, pos.z)
	var realm: int = Realms.realm_of_region(region)
	var snowy: bool = Realms.SNOWY[realm] if region >= Realms.FIRST_REGION else region >= Balance.SNOW_LINE[current_season]
	# The Ember Moon's nights are as warm as its days.
	if is_night() and realm != 1:
		cold += (Balance.COLD_NIGHT_SHELTERED if c["sheltered"] else Balance.COLD_NIGHT) * Balance.SEASON_NIGHT[current_season]
	if rain_amount > 0.3 and Realms.WET[realm] and not c["sheltered"] and not Items.has(c["inventory"], "Ember Stone"):
		if weather == W_STORM:
			cold += Balance.COLD_BLIZZARD if snowy else Balance.COLD_STORM
		else:
			cold += Balance.COLD_SNOW if snowy else Balance.COLD_RAIN
	if terrain.water_level - pos.y > 0.5 and Realms.SEA_BURN[realm] > 0.0:
		# The Ember Moon's sea is fire.
		c["health"] -= Realms.SEA_BURN[realm] * delta
		if c.get("burn_said", 0.0) < Time.get_ticks_msec() / 1000.0:
			c["burn_said"] = Time.get_ticks_msec() / 1000.0 + 6.0
			_notice(peer, "The sea here is fire: get out of it")
	elif terrain.water_level - pos.y > 0.5:
		cold += Balance.COLD_WATER
	# The moor is chilly and the peaks are freezing, day and night, and so
	# is any ground the season has put under snow.
	var harsh: float = REGION_COLD[region]
	if snowy and region < terrain.REGIONS:
		harsh += Balance.COLD_SNOW_GROUND
	cold += harsh * (Balance.SHELTER_FROM_REGION if c["sheltered"] else 1.0)
	if cold > 0.0:
		cold *= avatar.warmth_multiplier(c) if avatar != null else Items.ITEMS.get(Gear.warmth(c.inventory, Gear.worn(c, "armor")), {}).get("insulation", 1.0)
	if c.get("meal", "") == "warm":
		cold *= Balance.MEAL_WARM

	var before: float = c["warmth"]
	if before >= 100.0 and cold <= 0.0:
		return
	if not fires.is_empty() and near_fire(pos, Balance.FIRE_REACH):
		c["warmth"] = minf(before + Balance.FIRE_WARMTH * delta, 100.0)
	elif cold > 0.0:
		c["warmth"] = maxf(before - cold * delta, 0.0)
	else:
		c["warmth"] = minf(before + Balance.WARMING_UP * delta, 100.0)
	if before >= 30.0 and c["warmth"] < 30.0:
		_notice(peer, "You are getting cold. Find a fire or a roof")
	elif before > 0.0 and c["warmth"] <= 0.0:
		_notice(peer, "You are freezing")


## Server: a meal begins to help, or stops. The player's own game is told,
## since it shows the meal and reckons its own load and breath.
func _set_meal(peer: int, c: Dictionary, kind: String, seconds: float) -> void:
	c["meal"] = kind
	c["meal_left"] = seconds
	if _is_local(peer):
		player.set_meal(kind, seconds)
	elif peer in multiplayer.get_peers():
		cl_meal.rpc_id(peer, kind, seconds)


@rpc("authority", "call_remote", "reliable")
func cl_meal(kind: String, seconds: float) -> void:
	player.set_meal(kind, seconds)


## A character has died. They keep their skills, tools, and gear, and wake at
## their bed or starting point; everything else they carried is left in a
## bag where they fell.
func _kill(peer: int, reason: String) -> void:
	combat.battle.fallen.erase(peer)
	_char(peer).erase("rescue_interrupted")
	atlas.cancel(peer)
	_char(peer).erase("expedition_return")
	combat.clear_actions(peer)
	for vault in vaults:
		vault.trials.erase(peer)
	var c: Dictionary = _char(peer)
	if c.get("meal", "") != "":
		_set_meal(peer, c, "", 0.0)
	var dropped := {}
	for item in c["inventory"].keys():
		if Items.has(c["inventory"], item) and not Items.kept_on_death(item):
			dropped[item] = c["inventory"][item]
			c["inventory"][item] = 0
	if not dropped.is_empty():
		var at: Vector3 = c["pos"]
		var chamber = vault_at(at)
		if chamber != null:
			at = chamber.outside
			reason += " Your bag is outside " + chamber.hollow.title + "."
		at.y = maxf(terrain.height_at(at.x, at.z), terrain.water_level)
		_drop_bag(at, dropped, "%s's bag" % c["name"], BAG_SECONDS)
		if chamber == null:
			reason += " What you carried is in a bag where you fell."
	for need in ["health", "hunger", "thirst", "warmth", "stamina"]:
		c[need] = 100.0
	c["blocking"] = false
	fishers.erase(peer)
	_push_inventory(peer)
	# They are seen to fall where they stood, by everyone near.
	var fell_at: Vector3 = c["pos"]
	fell_at.y = maxf(maxf(terrain.height_at(fell_at.x, fell_at.z), terrain.water_level), minf(fell_at.y, terrain.height_at(fell_at.x, fell_at.z) + 12.0))
	var facing: float = combat._yaw(peer) if _is_local(peer) or remote_players.has(peer) else 0.0
	# Killed by a blow, they go over backwards away from it, whichever way
	# they were looking.
	var blow = struck.get(peer)
	struck.erase(peer)
	if blow != null and Time.get_ticks_msec() - int(blow[1]) < 3000:
		var d: Vector3 = blow[0] - fell_at
		if Vector2(d.x, d.z).length() > 0.3:
			facing = atan2(-d.x, -d.z)
	for near in _peers_near(fell_at, EVENT_VIEW):
		if _is_local(near):
			cl_fell(peer, fell_at, facing)
		else:
			cl_fell.rpc_id(near, peer, fell_at, facing)
	if batches.erase(peer):
		_queue_status(peer)
	_send_home(peer, reason)
	# A skiff left on another world comes home after its owner.
	voyage.recall(peer, c)


func _drop_bag(at: Vector3, items: Dictionary, label: String, seconds: float, wear: Dictionary = {}) -> void:
	cl_bag_add.rpc(next_bag_id, at, label)
	bags[next_bag_id].items = items
	bags[next_bag_id].wear = wear
	bags[next_bag_id].time_left = seconds
	next_bag_id += 1


func _container(peer: int, id: int) -> Variant:
	return market._container(peer, id)


func _show_chest(peer: int, id: int, refresh := false) -> void:
	market._show_chest(peer, id, refresh)

## Server: take coins from a character for good, or tell them they are short.
func _charge(peer: int, c: Dictionary, coins: int, what: String) -> bool:
	var have: int = int(c["inventory"].get("Coins", 0))
	if have < coins:
		_notice(peer, "%s costs %d coins. You have %d" % [what, coins, have])
		return false
	c["inventory"]["Coins"] = have - coins
	count_coins("Rides" if what.begins_with("The ride") else ("Mending at the smith" if what.begins_with("Mending") else what), -coins)
	return true


## Server: note coins made from nothing (more than 0) or gone for good
## (less), so whoever runs the world can see whether it fills or drains.
## Coins passing between players are neither.
func count_coins(what: String, coins: int) -> void:
	if coins != 0:
		coin_flow[what] = int(coin_flow.get(what, 0)) + coins


func _bank_room(c: Dictionary) -> float:
	return market._bank_room(c)


func _bank_terms(c: Dictionary) -> Dictionary:
	return market._bank_terms(c)


func _bank_rent(peer: int, c: Dictionary) -> void:
	market._bank_rent(peer, c)


## What a smith would mend of what a character carries, as rows for the list:
## [item, what, price, what the button says, a note]. With more than one worn
## thing there is a last row for all of them.
func _smith_rows(c: Dictionary) -> Array:
	var rows: Array = []
	var total := 0
	for item in c["wear"]:
		if not Items.has(c["inventory"], item):
			continue
		# The one in use is mended; another worn one is then in use.
		var left: int = Wear.in_use(c["wear"], item, Items.max_uses(item))
		var price: int = Items.mend_price(item, left)
		if price <= 0:
			continue
		total += price
		rows.append([item, "Mend your %s" % item.to_lower(), price, "Mend", "%d of %d uses left" % [left, Items.max_uses(item)]])
	if rows.size() > 1:
		rows.append(["all", "Mend everything", total, "Mend all", ""])
	return rows


func _show_smith(peer: int, c: Dictionary, town) -> void:
	_send_list(peer, {"title": "The smith of %s" % town.town_name, "action": "smith_do", "rows": _smith_rows(c), "empty": "Nothing you carry is worn.", "hint": "The smith mends for coin alone, and the more worn a thing is the more it costs. Mending it yourself takes half its materials, and the bench it was made at."})


## Server: a player has the smith mend one thing, or everything.
func _smith_do(peer: int, c: Dictionary, key: String) -> void:
	var wanted: Array = _smith_rows(c).filter(func(row): return row[0] != "all" and (key == "all" or row[0] == key))
	if wanted.is_empty():
		return
	var total := 0
	for row in wanted:
		total += row[2]
	if not _charge(peer, c, total, "Mending that"):
		return
	for row in wanted:
		Wear.drop_in_use(c["wear"], row[0])
	_push_inventory(peer)
	if wanted.size() == 1:
		_notice(peer, "The smith mends your %s for %d coins" % [wanted[0][0].to_lower(), total])
	else:
		_notice(peer, "The smith mends %d things for %d coins" % [wanted.size(), total])


## What the carter asks to take someone from one town to another.
func carter_fare(from, to) -> int:
	var gap: float = Vector2(to.position.x - from.position.x, to.position.z - from.position.z).length()
	return maxi(ceili(gap / 100.0 * Balance.CARTER_PER_100), Balance.CARTER_LEAST)


## The other towns, nearest first, as rows for the list. The carter goes only
## to towns the character has walked into.
func _carter_rows(c: Dictionary, town) -> Array:
	var rows: Array = []
	for other in towns:
		if other == town:
			continue
		var gap: float = Vector2(other.position.x - town.position.x, other.position.z - town.position.z).length()
		var been: bool = other.town_name in c["towns"]
		rows.append([other.town_name, "%s, %d m %s" % [other.town_name, roundi(gap / 10.0) * 10, compass(town.position, other.position)], carter_fare(town, other), "Ride" if been else "", "" if been else "You have not been there", gap])
	rows.sort_custom(func(a, b): return a[5] < b[5])
	return rows.map(func(row): return row.slice(0, 5))


func _show_carter(peer: int, c: Dictionary, town) -> void:
	_send_list(peer, {"title": "The carter of %s" % town.town_name, "action": "carter_do", "rows": _carter_rows(c, town), "hint": "The carter takes you and what you carry to any town you have walked into before. The fare is %d coins for every hundred metres, and %d at the least." % [Balance.CARTER_PER_100, Balance.CARTER_LEAST]})


## Server: a player pays the carter and is set down in another town.
func _carter_do(peer: int, c: Dictionary, town, key: String) -> bool:
	for i in towns.size():
		var other = towns[i]
		if other.town_name != key or other == town:
			continue
		if not key in c["towns"]:
			_notice(peer, "The carter takes nobody to a town they have not walked to")
			return false
		if not _charge(peer, c, carter_fare(town, other), "The ride to %s" % key):
			return false
		if trades.has(peer):
			_end_trade(peer, "The trade fell through: one of you rode away")
		_push_inventory(peer)
		var to: Vector3 = _spawn_for(peer, i)
		# Those in either square are told who went and who came.
		for id in _peers_near(town.position, Balance.CARTER_SEEN):
			if id != peer:
				chat_to(id, SAY_NEAR, "%s rides off with the carter, bound for %s" % [c["name"], key])
		for id in _peers_near(other.position, Balance.CARTER_SEEN):
			if id != peer:
				chat_to(id, SAY_NEAR, "%s climbs down from the carter's wagon, come from %s" % [c["name"], town.town_name])
		c["pos"] = to
		moves[peer] = _fresh_move(to)
		# Word of where they were may still be on its way.
		moves[peer]["told"] = Time.get_ticks_msec()
		var text: String = "The carter sets you down in %s" % key
		if _is_local(peer):
			player.carried(to, text)
		else:
			cl_carried.rpc_id(peer, to, text)
		return true
	return false


@rpc("authority", "call_remote", "reliable")
func cl_carried(at: Vector3, text: String) -> void:
	player.carried(at, text)


## A star skiff has had something fitted to it.
@rpc("authority", "call_local", "reliable")
func cl_skiff(id: int, fitted: int) -> void:
	if structures.has(id):
		structures[id].fitted = fitted
		structures[id].show_fitted()


## A star skiff rises from one world and sets down on another.
@rpc("authority", "call_local", "reliable")
func cl_skiff_flown(id: int, from: Vector3, to: Vector3) -> void:
	if not structures.has(id):
		return
	structures[id].position = to
	if dedicated:
		return
	Sounds.play_at(self, from + Vector3(0.0, 2.0, 0.0), "thunder", -6.0, 1.7, 90.0)
	Sounds.play_at(self, to + Vector3(0.0, 2.0, 0.0), "thunder", -8.0, 1.9, 90.0)
	# A pillar of light where it rose, and where it came down.
	for at in [from, to]:
		var beam := MeshInstance3D.new()
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.3
		shaft.bottom_radius = 2.2
		shaft.height = 60.0
		beam.mesh = shaft
		var glow: StandardMaterial3D = Mat.glowing(Color(0.85, 0.9, 1.0), 3.0).duplicate()
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.albedo_color = Color(0.85, 0.9, 1.0, 0.6)
		beam.material_override = glow
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		beam.global_position = at + Vector3(0.0, 30.0, 0.0)
		var fade: Tween = beam.create_tween()
		fade.tween_property(glow, "albedo_color:a", 0.0, 2.5)
		fade.tween_callback(beam.queue_free)


## Server: show a player a list of things with prices: see hud.show_board.
func _send_list(peer: int, state: Dictionary) -> void:
	if _is_local(peer):
		hud.show_board(state)
	else:
		cl_board.rpc_id(peer, state)


# --- Notice boards (server) ---------------------------------------------------

## The town whose notice board a point is beside, or null.
func _board_town(point: Vector3) -> Variant:
	for town in towns:
		if town.board.global_position.distance_to(point) < 8.0:
			return town
	return null


## What a town's board offers today.
func jobs_at(town) -> Array:
	return Jobs.today(town.town_name, terrain.region_at(town.position.x, town.position.z), cal_day())


## What a character has to do with one town's board: the hunts taken there,
## by key, and the keys of today's jobs already paid. Yesterday's are dropped.
func _job_book(c: Dictionary, town) -> Array:
	if not c.has("jobs"):
		c["jobs"] = {}
	if not c.has("jobs_done"):
		c["jobs_done"] = {}
	var title: String = town.town_name
	if not c["jobs"].has(title):
		c["jobs"][title] = {}
	var today: String = "%d/" % cal_day()
	c["jobs_done"][title] = c["jobs_done"].get(title, []).filter(func(key): return key.begins_with(today))
	return [c["jobs"][title], c["jobs_done"][title]]


## Server: tell a player what is on the board they are reading. Each row is
## [key, what, pay, what the button says or "", a note].
func _show_board(peer: int, c: Dictionary, town) -> void:
	var book: Array = _job_book(c, town)
	var held: Dictionary = book[0]
	var rows: Array = []
	var listed := {}
	for job in jobs_at(town):
		listed[job["key"]] = true
		if held.has(job["key"]):
			rows.append(_hunt_row(held[job["key"]], job["key"], ""))
		elif job["key"] in book[1]:
			rows.append([job["key"], job["text"], job["pay"], "", "Paid"])
		elif job["kind"] == "bring":
			rows.append([job["key"], job["text"], job["pay"], "Hand in", "You have %d" % int(c["inventory"].get(job["what"], 0))])
		else:
			rows.append([job["key"], job["text"], job["pay"], "Take", ""])
	# Hunts taken on an earlier day are still paid.
	for key in held:
		if not listed.has(key):
			rows.append(_hunt_row(held[key], key, " (taken earlier)"))
	_send_list(peer, {"title": "Notice board of %s" % town.town_name, "action": "board_do", "rows": rows, "hint": "New work is posted every day. Things are handed in here; a hunt is taken here, done anywhere, and paid here."})


func _hunt_row(job: Dictionary, key: String, more: String) -> Array:
	var done: bool = job["have"] >= job["need"]
	return [key, job["text"] + more, job["pay"], "Collect" if done else "", "Done" if done else "%d of %d so far" % [job["have"], job["need"]]]


@rpc("authority", "call_remote", "reliable")
func cl_board(state: Dictionary) -> void:
	hud.show_board(state)


## Server: a player presses the button beside a job: hand in, take, or collect.
func _board_do(peer: int, c: Dictionary, town, key: String) -> void:
	var book: Array = _job_book(c, town)
	var held: Dictionary = book[0]
	if held.has(key):
		var taken: Dictionary = held[key]
		if taken["have"] < taken["need"]:
			_notice(peer, "%d of %d so far" % [taken["have"], taken["need"]])
			return
		held.erase(key)
		_job_paid(peer, town, taken["pay"])
		return
	for job in jobs_at(town):
		if job["key"] != key:
			continue
		if key in book[1]:
			_notice(peer, "%s has paid you for that already" % town.town_name)
		elif job["kind"] == "bring":
			var have: int = int(c["inventory"].get(job["what"], 0))
			if have < job["need"]:
				_notice(peer, "%s wants %d %s. You have %d" % [town.town_name, job["need"], job["what"].to_lower(), have])
				return
			c["inventory"][job["what"]] = have - job["need"]
			book[1].append(key)
			_job_paid(peer, town, job["pay"])
		else:
			var hunts := 0
			for title in c["jobs"]:
				hunts += c["jobs"][title].size()
			if hunts >= Balance.JOBS_HELD:
				_notice(peer, "You have %d hunts in hand already. Finish one first" % hunts)
				return
			held[key] = {"what": job["what"], "need": job["need"], "have": 0, "pay": job["pay"], "text": job["text"]}
			book[1].append(key)
			_notice(peer, "%s. Come back here to be paid" % job["text"])
			_push_hunts(peer)
		return


## Server: the hunts a character has in hand, a line each.
func _hunt_lines(c: Dictionary) -> Array:
	var lines: Array = []
	for title in c.get("jobs", {}):
		for key in c["jobs"][title]:
			var job: Dictionary = c["jobs"][title][key]
			var many: String = Jobs.MANY[job["what"]] if int(job["what"]) < Jobs.MANY.size() else "animals"
			lines.append("%s for %s, %s" % [many, title, "done: go and be paid" if job["have"] >= job["need"] else "%d of %d" % [job["have"], job["need"]]])
	return lines


## Server: a player's game is told what hunts they have in hand, to show at
## the edge of the screen: when one is taken, counts a kill, or is paid.
func _push_hunts(peer: int) -> void:
	var c = _char(peer)
	if c == null:
		return
	if _is_local(peer):
		if hud != null:
			hud.set_hunts(_hunt_lines(c))
	else:
		cl_hunts.rpc_id(peer, PackedStringArray(_hunt_lines(c)))


@rpc("authority", "call_remote", "reliable")
func cl_hunts(lines: PackedStringArray) -> void:
	hud.set_hunts(Array(lines))


func _job_paid(peer: int, town, coins: int) -> void:
	_push_hunts(peer)
	_grant(peer, "Coins", coins)
	count_coins("Town work", coins)
	_notice(peer, "%s pays you %d coins" % [town.town_name, coins])


## Server: a kill counts for whoever made it and for those of their party
## who are near.
func _kill_counts(peer: int, kind: int) -> void:
	_job_kill(peer, kind)
	for id in social.near(peer, Balance.PARTY_REACH):
		_job_kill(id, kind)


## Server: a player has killed an animal. It counts towards every hunt they
## have taken for that kind, wherever it was killed.
func _job_kill(peer: int, kind: int) -> void:
	var c = _char(peer)
	if c == null or not c.has("jobs"):
		return
	for title in c["jobs"]:
		for key in c["jobs"][title]:
			var job: Dictionary = c["jobs"][title][key]
			if job["what"] == kind and job["have"] < job["need"]:
				job["have"] += 1
				if job["have"] == job["need"]:
					_notice(peer, "That is the last of them. The board at %s will pay you" % title)
				else:
					_notice(peer, "%d of %d for the board at %s" % [job["have"], job["need"], title])
				_push_hunts(peer)


# --- The exchange (server) --------------------------------------------------

func _show_exchange(peer: int) -> void:
	market._show_exchange(peer)


func _log_price(item: String, price: int, count: int) -> void:
	market._log_price(item, price, count)


func price_days(item: String) -> Array:
	return market.price_days(item)


func _price_trend(item: String) -> int:
	return market._price_trend(item)


func _show_prices(peer: int, item: String) -> void:
	market._show_prices(peer, item)


func _post_offer(peer: int, kind: String, item: String, amount: int, price: int) -> void:
	market._post_offer(peer, kind, item, amount, price)

func _trade_ask(peer: int, pos: Vector3) -> void:
	market._trade_ask(peer, pos)


func _show_trade(peer: int) -> void:
	market._show_trade(peer)


func _end_trade(peer: int, text: String) -> void:
	market._end_trade(peer, text)


func _finish_trade(peer: int) -> void:
	market._finish_trade(peer)


func _send_home(peer: int, reason: String) -> void:
	var c: Dictionary = _char(peer)
	moves[peer] = _fresh_move(c["spawn"])
	# Word of where they were may still be on its way.
	moves[peer]["told"] = Time.get_ticks_msec()
	if _is_local(peer):
		player.respawned(c["spawn"], reason)
	else:
		cl_respawn.rpc_id(peer, c["spawn"], reason)


## Everything a player can ask for that only concerns themselves. Each is
## checked here against what the server knows; nothing is taken on trust.
func _do(peer: int, action: String, arg: Variant) -> void:
	if combat.battle.fallen.has(peer) and action != "say":
		return
	var c = _char(peer)
	var at = player_position(peer)
	if c == null or at == null:
		return
	var pos: Vector3 = at
	var inv: Dictionary = c["inventory"]
	match action:
		"ascend":
			Ascension.use(self, peer, c, pos, arg)
		"commons":
			commons.use(peer,c,pos,arg)
		"homestead":
			homes.use(peer,c,pos,arg)
		"expedition":
			atlas.use(peer, c, pos, arg)
		"vault":
			if typeof(arg) == TYPE_ARRAY and arg.size() == 2 and typeof(arg[0]) == TYPE_INT and typeof(arg[1]) == TYPE_STRING and arg[0] >= 0 and arg[0] < vaults.size():
				vaults[arg[0]].use(peer, c, pos, arg[1])
		"moonfall":
			_claim_moonfall(peer, c, pos, arg)
		"island":
			events.use(self, peer, c, pos, arg)
		"gear":
			Gear.act(self, peer, c, pos, arg)
		"charge":
			combat.techniques.start(self, peer, c)
		"technique":
			combat.techniques.strike(combat, peer, c, pos, arg)
		"dodge":
			combat.dodge(peer, c, pos)
		"craft", "supply_craft":
			if typeof(arg) != TYPE_INT or arg < 0 or arg >= Items.RECIPES.size():
				return
			_make_one(peer,c,pos,arg,action == "supply_craft")
		"enqueue":
			if not arg is Array or arg.size() != 3 or not arg[0] is int or not arg[1] is int or not arg[2] is bool:
				return
			if arg[0] < 0 or arg[0] >= Items.RECIPES.size() or arg[1] < 1 or arg[1] > 10:
				return
			var jobs: Array = batches.get(peer,[])
			if jobs.size() >= 5 or Items.RECIPES[arg[0]].once:
				_notice(peer,"Queue full or recipe limited to one")
				return
			jobs.append(arg.duplicate())
			batches[peer] = jobs
			_queue_status(peer)
		"cancel_batches":
			batches.erase(peer)
			_queue_status(peer)
		"skin":
			if typeof(arg) != TYPE_INT or arg < 0 or arg >= creatures.size():
				return
			var body = creatures[arg]
			if body.gait != CreatureScript.Gait.DEAD or not _peer_within(peer, body.global_position, MAX_FEED_DISTANCE):
				return
			# A practised hand spoils less of the hide.
			var skinning: int = Skills.level_of(c["skills"], "Skinning")
			var hides: int = body.drops()["Hide"] + (2 if skinning >= 50 else (1 if skinning >= 20 else 0))
			# And a knife gets under it better than fingers do.
			var knife := ""
			for item in inv:
				if Items.has(inv, item) and Items.ITEMS.get(item, {}).get("skinning", 0) > (Items.ITEMS[knife]["skinning"] if knife != "" else 0):
					knife = item
			if knife != "":
				hides += Items.ITEMS[knife]["skinning"]
				_wear(peer, knife)
			body.skin()
			_grant(peer, "Hide", hides)
			_xp(peer, "Skinning", Balance.SKIN_XP[body.kind] * (1.0 + 1.5 * (body.tier - 1)))
		"repair":
			if typeof(arg) != TYPE_INT or arg < 0 or arg >= Items.RECIPES.size():
				return
			var worn := Gear.product_recipe(Items.RECIPES[arg], c.skills)
			var trouble: String = repair_problem(worn, inv, Wear.shown(c["wear"]), pos)
			if trouble != "":
				_notice(peer, trouble)
				return
			Items.pay(inv, Items.repair_cost(worn))
			Wear.drop_in_use(c["wear"], worn["item"])
			_push_inventory(peer)
			_notice(peer, "Your %s is as good as new" % worn["item"].to_lower())
			_xp(peer, "Crafting", 8.0 * Skills.TIER_XP[worn["tier"]])
		"loot":
			if typeof(arg) != TYPE_INT or not bags.has(arg) or pos.distance_to(bags[arg].position) > 7.0:
				return
			var found: Dictionary = bags[arg].items
			# Worn things inside keep their wear.
			var marks: Dictionary = bags[arg].wear
			for item in marks:
				Wear.set_worn(c["wear"], item, Wear.worn(c["wear"], item) + Wear.worn(marks, item))
			cl_bag_remove.rpc(arg)
			_grant_all(peer, found)
		"chest_open":
			if typeof(arg) == TYPE_INT:
				_show_chest(peer, arg)
		"chest_put", "chest_take":
			# arg is [chest id, item, how many].
			if typeof(arg) != TYPE_ARRAY or arg.size() != 3 or typeof(arg[0]) != TYPE_INT or typeof(arg[1]) != TYPE_STRING or typeof(arg[2]) != TYPE_INT:
				return
			var box = _container(peer, arg[0])
			if box == null:
				return
			var chest: Dictionary = box["items"]
			var from: Dictionary = inv if action == "chest_put" else chest
			var to: Dictionary = chest if action == "chest_put" else inv
			var item: String = arg[1]
			var amount: int = mini(arg[2], int(from.get(item, 0)))
			if action == "chest_put":
				# Only as many as the chest has room for.
				amount = mini(amount, int((box["limit"] - Items.weight(chest)) / maxf(Items.weight_of(item), 0.001)))
				if amount <= 0 and int(from.get(item, 0)) > 0:
					_notice(peer, "There is no room for that")
			if amount <= 0:
				return
			# A tool's wear travels with it: new ones go first, and the one in
			# use stays with whoever keeps any.
			if Items.max_uses(item) > 0:
				var marks: Dictionary = box["wear"]
				if action == "chest_put":
					Wear.move(item, amount, int(from[item]), c["wear"], marks)
				else:
					Wear.move(item, amount, int(from[item]), marks, c["wear"])
			from[item] -= amount
			to[item] = int(to.get(item, 0)) + amount
			_push_inventory(peer)
			_show_chest(peer, arg[0])
		"exchange_open":
			if _at_service(pos, "exchange"):
				_show_exchange(peer)
		"social_open", "social_look", "friend_ask", "friend_drop", "party_ask", "party_join", "party_no", "party_leave", "party_out":
			social.do(peer, c, action, arg)
		"exchange_look":
			if _at_service(pos, "exchange") and typeof(arg) == TYPE_STRING and Items.on_exchange(arg):
				_show_prices(peer, arg)
		"board_open":
			var reading = _board_town(pos)
			if reading != null:
				_show_board(peer, c, reading)
		"board_do":
			var board_of = _board_town(pos)
			if board_of != null and typeof(arg) == TYPE_STRING:
				_board_do(peer, c, board_of, arg)
				_show_board(peer, c, board_of)
		"boing_link":
			if _at_service(pos, "bank"):
				boing.link(peer, peer_key.get(peer, ""), c)
		"boing_export":
			if _at_service(pos, "bank"):
				boing.export_key(peer, peer_key.get(peer, ""), c)
		"wallets_ask":
			# The Esc menu shows the player's wallets, wherever they are.
			boing.freshen(peer, c)
			send_wallets(peer)
		"boing_withdraw", "boing_deposit":
			if _at_service(pos, "bank") and (typeof(arg) == TYPE_INT or typeof(arg) == TYPE_FLOAT):
				var amount: int = clampi(int(arg), 0, 1000000)
				if action == "boing_withdraw":
					boing.withdraw(peer, peer_key.get(peer, ""), c, amount)
				else:
					boing.deposit(peer, peer_key.get(peer, ""), c, amount)
		"boing_item_out", "boing_item_in":
			if _at_service(pos, "bank") and typeof(arg) == TYPE_STRING and arg.length() <= 80:
				if action == "boing_item_out":
					boing.item_out(peer, peer_key.get(peer, ""), c, arg)
				else:
					boing.item_in(peer, peer_key.get(peer, ""), c, arg)
		"boing_deed":
			if _at_service(pos, "bank") and (typeof(arg) == TYPE_INT or typeof(arg) == TYPE_FLOAT):
				boing.deed_out(peer, peer_key.get(peer, ""), c, int(arg))
		"boing_name":
			if _at_service(pos, "bank"):
				boing.claim_name(peer, peer_key.get(peer, ""), c)
		"boing_unlink":
			if _at_service(pos, "bank"):
				boing.unlink(peer, c)
				saving.soon(saving.char_part(peer_key.get(peer, "")))
		"bank_rent":
			if _at_service(pos, "bank"):
				_bank_rent(peer, c)
				_show_chest(peer, -1)
		"smith_open":
			var forge = _town_with(pos, "smith")
			if forge != null:
				_show_smith(peer, c, forge)
		"smith_do":
			var mender = _town_with(pos, "smith")
			if mender != null and typeof(arg) == TYPE_STRING:
				_smith_do(peer, c, arg)
				_show_smith(peer, c, mender)
		"skiff_open":
			var skiff = structures.get(arg) if typeof(arg) == TYPE_INT else null
			if skiff != null and skiff.kind == "skiff" and skiff.position.distance_to(pos) <= Realms.ABOARD + 2.0:
				var why: String = voyage.pilot_problem(peer, c, skiff)
				if why != "":
					_notice(peer, why)
				else:
					voyage.show(peer, c, skiff)
		"skiff_do":
			if typeof(arg) == TYPE_STRING:
				voyage.act(peer, c, pos, arg)
		"waystone":
			if typeof(arg) == TYPE_INT and arg > 0 and arg == terrain.realm_at(pos.x, pos.z) and voyage.waystone_point(arg).distance_to(pos) < 8.0:
				voyage.go_home(peer, c)
		"carter_open":
			var wagon = _town_with(pos, "carter")
			if wagon != null:
				_show_carter(peer, c, wagon)
		"carter_do":
			var leaving = _town_with(pos, "carter")
			if leaving != null and typeof(arg) == TYPE_STRING and not _carter_do(peer, c, leaving, arg):
				_show_carter(peer, c, leaving)
		"town_sell":
			# arg is [item, how many]: the town buys anything, cheaply.
			if not _at_service(pos, "exchange") or typeof(arg) != TYPE_ARRAY or arg.size() != 2 or typeof(arg[0]) != TYPE_STRING or typeof(arg[1]) != TYPE_INT:
				return
			if not Items.tradeable(arg[0]):
				return
			var sold: int = mini(arg[1], int(inv.get(arg[0], 0)))
			if sold > 0:
				inv[arg[0]] -= sold
				_grant(peer, "Coins", sold * Items.value_of(arg[0]))
				count_coins("Sold to a town", sold * Items.value_of(arg[0]))
				_show_exchange(peer)
		"offer":
			# arg is ["sell" or "buy", item, how many, coins each].
			if not _at_service(pos, "exchange") or typeof(arg) != TYPE_ARRAY or arg.size() != 4 or typeof(arg[0]) != TYPE_STRING or typeof(arg[1]) != TYPE_STRING or typeof(arg[2]) != TYPE_INT or typeof(arg[3]) != TYPE_INT:
				return
			_post_offer(peer, arg[0], arg[1], arg[2], arg[3])
			_show_exchange(peer)
		"offer_cancel":
			if not _at_service(pos, "exchange") or typeof(arg) != TYPE_INT or not offers.has(arg) or offers[arg]["key"] != peer_key[peer]:
				return
			# Hand back what was set aside for it.
			var gone: Dictionary = offers[arg]
			offers.erase(arg)
			if gone["kind"] == "sell":
				_grant(peer, gone["item"], gone["amount"])
			else:
				_grant(peer, "Coins", gone["amount"] * gone["price"])
			_show_exchange(peer)
		"collect":
			if _at_service(pos, "exchange") and not c["collect"].is_empty():
				var due: Dictionary = c["collect"]
				c["collect"] = {}
				_grant_all(peer, due)
				_show_exchange(peer)
		"trade_ask":
			_trade_ask(peer, pos)
		"trade_add":
			# arg is [item, how many more (or fewer) to offer].
			if trades.has(peer) and typeof(arg) == TYPE_ARRAY and arg.size() == 2 and typeof(arg[0]) == TYPE_STRING and typeof(arg[1]) == TYPE_INT:
				var deal: Dictionary = trades[peer]
				deal["offer"][arg[0]] = clampi(int(deal["offer"].get(arg[0], 0)) + arg[1], 0, int(inv.get(arg[0], 0)))
				deal["ok"] = false
				trades[deal["with"]]["ok"] = false
				_show_trade(peer)
		"trade_ok":
			if trades.has(peer):
				trades[peer]["ok"] = true
				if trades[trades[peer]["with"]]["ok"]:
					_finish_trade(peer)
				else:
					_show_trade(peer)
		"trade_cancel":
			if trades.has(peer):
				_end_trade(peer, "The trade was called off")
		"cook":
			if not near_fire(pos, 6.0):
				return
			var cooked := {}
			var earned := 0.0
			# A better cook sometimes gets an extra portion out of the same meat.
			var luck: float = Skills.level_of(c["skills"], "Cooking") / 200.0
			for item in inv.keys():
				var becomes: String = Items.ITEMS.get(item, {}).get("cooks_to", "")
				if becomes != "" and Items.has(inv, item):
					var portions: int = inv[item]
					earned += 8.0 * Skills.TIER_XP[Items.ITEMS[item]["tier"]] * portions
					for n in mini(inv[item], 200):
						if live_rng.randf() < luck:
							portions += 1
					cooked[becomes] = portions
					inv[item] = 0
			if cooked.is_empty():
				_notice(peer, "You have nothing raw to cook")
			else:
				_grant_all(peer, cooked)
				_xp(peer, "Cooking", earned)
		"eat":
			# A food asked for by name is the one eaten; otherwise the best.
			var food: String = Items.best_food(inv)
			if typeof(arg) == TYPE_STRING and Items.has(inv, arg) and Items.ITEMS.get(arg, {}).has("food"):
				food = arg
			if food == "":
				_notice(peer, "Raw food needs cooking at a campfire" if Items.has_raw(inv) else "Nothing to eat")
				return
			var info: Dictionary = Items.ITEMS[food]
			# Eaten at a table, food fills more and a dish helps for longer.
			var seated: bool = near_structure("table", pos, Balance.TABLE_REACH)
			var where: String = " at the table" if seated else ""
			inv[food] -= 1
			c["hunger"] = minf(c["hunger"] + info["food"] * (Balance.TABLE_FOOD if seated else 1.0), 100.0)
			c["thirst"] = minf(c["thirst"] + info.get("water", 0.0) * (Balance.TABLE_FOOD if seated else 1.0), 100.0)
			_push_inventory(peer)
			if info.has("meal"):
				var lasts: float = info["meal_seconds"] * (Balance.TABLE_MEAL if seated else 1.0)
				_set_meal(peer, c, info["meal"], lasts)
				_notice(peer, "You eat %s%s: for %s minutes %s" % [food.to_lower(), where, String.num(lasts / 60.0, 1).trim_suffix(".0"), Items.meal_words(info["meal"])])
			else:
				_notice(peer, "You eat %s%s" % ["a berry" if food == "Berries" else food.to_lower(), where])
		"drink":
			if pos.y < terrain.water_level + 1.0:
				c["thirst"] = minf(c["thirst"] + 25.0, 100.0)
				if Items.has(inv, "Waterskin"):
					inv["Full Waterskin"] = int(inv.get("Full Waterskin", 0)) + int(inv["Waterskin"])
					inv["Waterskin"] = 0
					_push_inventory(peer)
					_notice(peer, "You drink, and fill your waterskin")
				else:
					_notice(peer, "You drink some water")
			elif Items.has(inv, "Full Waterskin"):
				if c["thirst"] >= 95.0:
					_notice(peer, "You are not thirsty")
				else:
					inv["Full Waterskin"] -= 1
					inv["Waterskin"] = int(inv.get("Waterskin", 0)) + 1
					c["thirst"] = minf(c["thirst"] + Items.ITEMS["Full Waterskin"]["drink"], 100.0)
					_push_inventory(peer)
					_notice(peer, "You drink from your waterskin")
		"light":
			if typeof(arg) != TYPE_INT or not structures.has(arg) or structures[arg].kind != "campfire" or structures[arg].lit or structures[arg].position.distance_to(pos) > 6.0:
				return
			if weather == W_STORM and not _roofed(structures[arg].position):
				_notice(peer, "The storm will not let it catch. It needs a roof over it")
			elif not Items.has(inv, "Wood"):
				_notice(peer, "You need a piece of wood to relight it")
			else:
				inv["Wood"] -= 1
				_push_inventory(peer)
				cl_fire.rpc(arg, true)
				_notice(peer, "The fire catches")
		"bandage":
			if arg == null and combat.battle.revive(self, peer):
				return
			var dressing: String = Items.best_heal(inv, 100.0 - c["health"])
			if typeof(arg) == TYPE_STRING and Items.has(inv, arg) and Items.ITEMS.get(arg, {}).has("heals"):
				dressing = arg
			if dressing == "":
				_notice(peer, "No bandages. Craft one from fiber (Tab)")
			elif c["health"] >= 100.0:
				_notice(peer, "You are not hurt")
			else:
				inv[dressing] -= 1
				c["health"] = minf(c["health"] + Items.ITEMS[dressing]["heals"], 100.0)
				_push_inventory(peer)
				_notice(peer, "You bandage your wounds" if dressing == "Bandage" else "You rub %s into your wounds" % dressing.to_lower())
		"bed":
			if typeof(arg) == TYPE_INT and structures.has(arg) and structures[arg].kind == "bed" and pos.distance_to(structures[arg].position) < 8.0:
				c["spawn"] = structures[arg].position + Vector3(0.0, 0.8, 0.0)
				c["bed"] = true
				_push_map(peer, c)
				_notice(peer, "You will wake up here from now on")
		"mark":
			# arg is [name, x, z]: a marker of the player's own on their map.
			if typeof(arg) != TYPE_ARRAY or arg.size() != 3 or typeof(arg[0]) != TYPE_STRING or typeof(arg[1]) != TYPE_FLOAT or typeof(arg[2]) != TYPE_FLOAT:
				return
			if absf(arg[1]) > terrain.SIZE * 0.5 or absf(arg[2]) > terrain.SIZE * 0.5:
				return
			if c["marks"].size() >= Balance.MAP_MARKS:
				_notice(peer, "You have %d markers. Right-click one on the map to take it off" % Balance.MAP_MARKS)
				return
			var title: String = arg[0].strip_edges().substr(0, Balance.MARK_LETTERS)
			c["marks"].append(["Marker" if title == "" else title, arg[1], arg[2]])
			_push_map(peer, c)
		"unmark":
			if typeof(arg) == TYPE_INT and arg >= 0 and arg < c["marks"].size():
				c["marks"].remove_at(arg)
				_push_map(peer, c)
		"fall":
			# Only the game the server runs in says this of its own player.
			# The server works out everyone else's falls (see _judge_move).
			if _is_local(peer) and typeof(arg) == TYPE_FLOAT:
				_fall(c, arg)
		"test_command":
			# Command-line tests only: what would be typed in the server's window.
			if allow_tests and typeof(arg) == TYPE_STRING:
				_notice(peer, admin.command(arg))
		"test_strict":
			# Command-line tests only: check every step, or stop checking.
			if allow_tests and typeof(arg) == TYPE_BOOL:
				strict_moves = arg
		"cast":
			var rod: String = Items.best_rod(inv)
			var ok: bool = typeof(arg) == TYPE_VECTOR3 and rod != ""
			ok = ok and pos.distance_to(arg) < PlayerScript.CAST_REACH + 4.0 and terrain.height_at(arg.x, arg.z) < terrain.water_level - 0.3
			if ok:
				# Half the time the best fish this angler and this rod can land,
				# else a lesser one.
				var top: int = fish_top(c)
				# Told now and then, or nobody learns why the fish are no better.
				if Skills.tier_for(Skills.level_of(c["skills"], "Fishing")) > top and Time.get_ticks_msec() - int(rod_told.get(peer, -10000000)) > 600000:
					rod_told[peer] = Time.get_ticks_msec()
					_notice(peer, "You could land better fish than this rod will hold. A better rod is made at a workbench")
				_wear(peer, rod)
				_push_inventory(peer)
				var tier: int = top if live_rng.randf() < 0.5 else live_rng.randi_range(1, top)
				# Out on a raft the fish are less wary.
				fishers[peer] = {"bite_in": live_rng.randf_range(2.5, 7.0) * (Balance.RAFT_BITE if afloat(c, pos) else 1.0) * (Balance.RAIN_BITE if raining else 1.0), "keys": "", "time_left": 0.0, "tier": tier}
			else:
				_end_fishing(peer, "You can't fish there")
		"fish_stop":
			fishers.erase(peer)
		"search":
			# arg is the name of the place whose strongbox is searched.
			if typeof(arg) != TYPE_STRING:
				return
			for place in places:
				if place.title != arg or pos.distance_to(place.cache.global_position) > 6.0:
					continue
				if arg in c["found"]:
					_notice(peer, "You have already searched here")
					return
				c["found"].append(arg)
				var loot: Dictionary = place_loot(place.kind, place.tier)
				var relic: String = relic_at(player_names.get(peer, ""), place)
				if relic != "":
					loot[relic] = 1
					boing.award(peer_key[peer], "relic")
					# A find worth a word to everybody else.
					for id in peer_key:
						if id != peer:
							chat_to(id, SAY_SERVER, "%s has found %s at %s" % [c["name"], relic.to_lower(), place.title])
				count_coins("Found in strongboxes", int(loot.get("Coins", 0)))
				_grant_all(peer, loot)
				_xp(peer, "Foraging", Balance.PLACE_XP * Skills.TIER_XP[place.tier])
				_notice(peer, "You search the strongbox at %s" % place.title if relic == "" else "Under everything else in the strongbox at %s: %s" % [place.title, relic.to_lower()])
				# A note inside leads on to the nearest place not yet heard of.
				var lead = place_lead(c, place.position)
				if lead != null:
					c["known"].append(lead.title)
				_push_found(peer, c)
				if _is_local(peer):
					show_note(arg, lead.title if lead != null else "")
				else:
					cl_note.rpc_id(peer, arg, lead.title if lead != null else "")
		"seen":
			# arg is the name of a place the player has walked up to.
			if typeof(arg) != TYPE_STRING or arg in c["known"]:
				return
			for place in places:
				if place.title == arg and pos.distance_to(place.position) < PlaceScript.NEAR + 15.0:
					c["known"].append(arg)
					_push_found(peer, c)
		"fish_done":
			# The keys must be the ones asked for, and in time.
			var f = fishers.get(peer)
			fishers.erase(peer)
			if f == null or f["keys"] == "" or typeof(arg) != TYPE_STRING or arg != f["keys"] or f["time_left"] < -0.5:
				return
			var fish: String = Items.FISH[f["tier"]]
			var big: bool = f["keys"].length() >= 5 + f["tier"]
			_grant(peer, fish, 2 if big else 1)
			if big:
				_notice(peer, "A big one!  +2 %s" % fish)
			if _rare(Balance.PEARL_ONE_IN):
				_grant(peer, "Pearl", 1)
				_notice(peer, "There is a pearl in it")
			_xp(peer, "Fishing", 6.0 * f["keys"].length() * Skills.TIER_XP[f["tier"]])
		"say":
			if typeof(arg) == TYPE_ARRAY and arg.size() == 2 and typeof(arg[0]) == TYPE_INT and typeof(arg[1]) == TYPE_STRING and arg[0] in [SAY_NEAR, SAY_CIV, SAY_WORLD, SAY_PARTY, SAY_ALLY]:
				_say(peer, c, pos, arg[0], arg[1])
		"tell":
			if typeof(arg) == TYPE_STRING:
				_tell(peer, c, arg)
		"mute", "unmute":
			if typeof(arg) == TYPE_STRING:
				_mute(peer, c, arg, action == "mute")
		"muted":
			var names: Array = c.get("muted", []).map(func(key): return _owner_name(key))
			_notice(peer, "You have muted nobody" if names.is_empty() else "Muted: %s" % ", ".join(PackedStringArray(names)))
		"sign":
			if typeof(arg) == TYPE_ARRAY and arg.size() == 2 and typeof(arg[0]) == TYPE_INT and typeof(arg[1]) == TYPE_STRING and structures.has(arg[0]) and structures[arg[0]].kind == "sign" and pos.distance_to(structures[arg[0]].position) < 8.0:
				_write_sign(peer, c, structures[arg[0]], arg[1])
		"mend":
			if typeof(arg) == TYPE_INT and structures.has(arg) and pos.distance_to(structures[arg].position) < MAX_BUILD_DISTANCE + 3.0:
				_mend(peer, c, structures[arg])
		"mend_all":
			_mend_all(peer, c, pos)
		"hunts":
			# What has been taken from the boards and how each stands.
			var lines: Array = _hunt_lines(c)
			_notice(peer, "You have no hunt in hand. A town's notice board gives them" if lines.is_empty() else "In hand: %s" % "; ".join(PackedStringArray(lines)))
		"wild_room_ask":
			# The same, for the build menu, with no words.
			if _is_local(peer):
				hud.set_room(wild_built(peer_key[peer]), wild_limit(c))
			else:
				cl_room.rpc_id(peer, wild_built(peer_key[peer]), wild_limit(c))
		"wild_room":
			var standing: int = wild_built(peer_key[peer])
			var most: int = wild_limit(c)
			_notice(peer, "You have %d of your %d pieces standing in the wilds%s. What stands on a civilization's land is not counted" % [standing, most, ", and can build %d more" % (most - standing) if standing < most else ", and can build no more there"])
		"report_sign":
			# With the name of somebody who has lately spoken to the world
			# or to the reporter's civilization, it is their words that
			# are reported: the last five the reporter could have heard.
			var named: String = clean_words(arg, 40).to_lower() if typeof(arg) == TYPE_STRING else ""
			var theirs: Array = []
			var whom: String = ""
			for said in said_lately:
				if named != "" and str(said[2]).to_lower() == named and said[1] != peer_key[peer] and (said[0] == SAY_WORLD or int(said[4]) == int(c.get("civ", 0))):
					theirs.append(said[3])
					whom = said[2]
			if not theirs.is_empty():
				_notice(peer, admin.report_talk(peer_key[peer], whom, theirs.slice(maxi(theirs.size() - 5, 0))))
				return
			# The nearest sign with writing on it, close enough to be read.
			var nearest = null
			for node in structures.values():
				if node.kind == "sign" and node.text != "" and node.position.distance_to(pos) < Balance.REPORT_REACH and (nearest == null or node.position.distance_to(pos) < nearest.position.distance_to(pos)):
					nearest = node
			if nearest == null:
				_notice(peer, "Stand beside the sign you mean, one with writing on it, and type /report")
			else:
				_notice(peer, admin.report(nearest, peer_key[peer], str(arg).left(80) if typeof(arg) == TYPE_STRING else ""))
		"door", "door_lock":
			if typeof(arg) == TYPE_INT and structures.has(arg) and structures[arg].kind in StructureScript.DOORS and pos.distance_to(structures[arg].position) < 8.0:
				_use_door(peer, c, structures[arg], action == "door_lock")
			elif typeof(arg) == TYPE_INT and action == "door" and structures.has(arg) and structures[arg].kind == "gate" and pos.distance_to(structures[arg].position) < 9.0:
				_use_gate(peer, c, structures[arg])
			elif typeof(arg) == TYPE_INT and action == "door_lock" and structures.has(arg) and structures[arg].kind == "chest" and pos.distance_to(structures[arg].position) < 8.0:
				_keep_chest(peer, c, structures[arg])
		"haul":
			if typeof(arg) == TYPE_INT:
				_haul(peer, c, arg)
		"engine_use":
			if typeof(arg) in [TYPE_FLOAT, TYPE_INT]:
				_engine_use(peer, c, float(arg))
		"work_give":
			if typeof(arg) == TYPE_INT and structures.has(arg) and structures[arg].kind in StructureScript.SITES and pos.distance_to(structures[arg].position) < 10.0:
				_work_give(peer, c, structures[arg])
		"plot":
			if typeof(arg) == TYPE_INT and plots.has(arg) and pos.distance_to(plots[arg].position) < 8.0:
				_tend(peer, c, plots[arg])
		"test_grow":
			# Command-line tests only: let so many seconds pass for the plots.
			if allow_tests and typeof(arg) in [TYPE_FLOAT, TYPE_INT]:
				_grow_crops(float(arg))
		"test_set":
			# Command-line tests only: start with a given backpack.
			if allow_tests and typeof(arg) == TYPE_DICTIONARY:
				c["inventory"] = arg.duplicate()
				_push_inventory(peer)
		"test_xp":
			# Command-line tests only: set skills to given experience.
			if allow_tests and typeof(arg) == TYPE_DICTIONARY:
				for skill in arg:
					c["skills"][skill] = int(arg[skill])
					_xp_one(peer, skill, 1.0)
		"test_die":
			# At once, not at the next round of needs: on a slow machine that
			# can be seconds away, and a test's blow forgotten by then.
			if allow_tests:
				c["health"] = -5.0
				_kill(peer, "You died.")
		"test_wear":
			# Command-line tests only: set the uses left on things.
			if allow_tests and typeof(arg) == TYPE_DICTIONARY:
				for worn_item in arg:
					Wear.set_in_use(c["wear"], worn_item, int(arg[worn_item]))
				_push_inventory(peer)
		"test_bite":
			if allow_tests and fishers.has(peer):
				fishers[peer]["bite_in"] = 0.3
		"hit":
			if typeof(arg) == TYPE_INT:
				combat.hit(peer, arg)
		"shoot":
			if typeof(arg) == TYPE_VECTOR3:
				combat.shoot(peer, arg)
		"throw":
			if typeof(arg) == TYPE_VECTOR3:
				combat.throw(peer, arg)
		"hold":
			combat.techniques.charges.erase(peer)
			# What the player has chosen to hold; "" lets the game choose.
			c["held"] = arg if typeof(arg) == TYPE_STRING and Items.has(c["inventory"], arg) else ""
		"show":
			# What is in the player's hand, chosen or not, for others to see.
			var item: String = arg if typeof(arg) == TYPE_STRING and Items.has(inv, arg) else ""
			if shown.get(peer, "") != item:
				cl_shown.rpc(peer, item)
		"swing":
			_tell_swing(peer)
		"block":
			combat.techniques.guard(peer, c, typeof(arg) == TYPE_BOOL and arg and c["stamina"] > 5.0)
			# Others see it at once, not at the next half second.
			if c["blocking"]:
				guard_wait = 0.0
			elif remote_players.has(peer):
				# The host knows the guard dropped. Do not wait for the
				# visual fallback timer meant for lost network updates.
				remote_players[peer].guard_time = 0.0
		"test_born":
			# Command-line tests only: an old hand, not a newcomer.
			if allow_tests:
				c["born"] = -100
		"test_clock":
			# Command-line tests only: move the real clock on by some hours,
			# then on to an hour of the day.
			if allow_tests and typeof(arg) == TYPE_ARRAY and arg.size() == 2:
				clock_shift += float(arg[1])
				if arg[0] >= 0.0:
					clock_shift += fposmod(float(arg[0]) - cal_hour(), 24.0)
				civ.push()
		"test_time":
			if allow_tests and typeof(arg) == TYPE_FLOAT:
				time_of_day = arg
				time_timer = 0.0
		"test_day":
			# Command-line tests only: let days go by.
			if allow_tests and typeof(arg) == TYPE_INT:
				day += arg
				time_timer = 0.0
		_:
			if action.begins_with("civ_"):
				civ.handle(peer, c, action, arg)


## Server: the best kind of fish a player can land: what their Fishing
## allows and their best rod holds, whichever is less.
func fish_top(c: Dictionary) -> int:
	var rod: String = Items.best_rod(c["inventory"])
	return mini(Skills.tier_for(Skills.level_of(c["skills"], "Fishing")), Items.ITEMS[rod]["tier"] if rod != "" else 1)


## Server: whether a character at a spot is riding a raft: one is carried,
## the water there is deep, and they are at its surface.
func afloat(c: Dictionary, pos: Vector3) -> bool:
	return Items.has(c["inventory"], "Raft") and pos.y > terrain.water_level - 0.4 and RaftScript.floats(terrain, pos, true)


## Fish bite when the server says so, and it picks the keys.
func _tick_fishing(delta: float) -> void:
	for peer in fishers.keys():
		var f: Dictionary = fishers[peer]
		if f["keys"] != "":
			f["time_left"] -= delta
			if f["time_left"] < -2.0:
				fishers.erase(peer)
			continue
		f["bite_in"] -= delta
		if f["bite_in"] > 0.0:
			continue
		# A bite: more keys means a bigger fish, and better kinds of fish
		# ask for more keys with less time for each.
		var letters: String = PlayerScript.FISH_KEYS
		var tier: int = f["tier"]
		for i in live_rng.randi_range(4, 7) + tier - 1:
			f["keys"] += letters[live_rng.randi() % letters.length()]
		f["time_left"] = PlayerScript.FISH_BASE_SECONDS + (PlayerScript.FISH_SECONDS_PER_KEY - 0.06 * (tier - 1)) * f["keys"].length()
		if _is_local(peer):
			player.fish_bite(f["keys"], f["time_left"])
		else:
			cl_fish_bite.rpc_id(peer, f["keys"], f["time_left"])


func _end_fishing(peer: int, text: String) -> void:
	fishers.erase(peer)
	if _is_local(peer):
		player.stop_fishing(text, false)
	else:
		cl_fish_end.rpc_id(peer, text)


# --- Saving (server) --------------------------------------------------------

## This PC's private player id, made the first time the game runs.
## `--profile=NAME` keeps a separate one, for running two games on one PC.
func _load_key(profile: String) -> String:
	var path: String = "user://player%s.cfg" % ("" if profile == "" else "-" + profile.validate_filename())
	var config := ConfigFile.new()
	config.load(path)
	var key: String = config.get_value("player", "key", "")
	if key.length() < 16:
		var bytes: PackedByteArray = Crypto.new().generate_random_bytes(16)
		key = bytes.hex_encode()
		config.set_value("player", "key", key)
		config.save(path)
	return key


## Write everything that has changed, now. The server does this a part at a
## time as it runs (see saving.gd); this is for stopping and for `save`.
func save_world() -> void:
	if is_host and saving != null:
		saving.flush()


func _tick_split(index: int) -> void:
	var stamp := Time.get_ticks_usec()
	tick_parts[index] = stamp - tick_mark_us
	tick_mark_us = stamp


func _tick_summary(total: int) -> String:
	return "total_us=%d joins_us=%d upkeep_us=%d saving_us=%d weather_wake_us=%d watching_us=%d network_us=%d vaults_us=%d" % [total, tick_parts[0], tick_parts[1], tick_parts[2], tick_parts[3], tick_parts[4], tick_parts[5], tick_parts[6]]


func _server_tick(delta: float) -> void:
	# Keep snapshot construction and the new account's disk write on
	# separate frames. Never defer a save twice, even with a full queue.
	var admitting := not joining_peers.is_empty() and deferred_save_time == 0.0
	if admitting:
		_drain_joins()
	if stats:
		_tick_split(0)
	age += delta
	homes.tick(delta)
	commons.tick(delta)
	_step_batches(delta)
	if not snares.is_empty():
		Ascension.step_snares(self)
	crop_wait += delta
	if crop_wait >= 1.0:
		_grow_crops(crop_wait)
		crop_wait = 0.0
	regrow_wait -= delta
	if regrow_wait <= 0.0:
		regrow_wait = 1.0
		for id in regrow.keys():
			if age >= regrow[id]:
				regrow.erase(id)
				_set_stock(id, -1)

	# Showers come and go.
	for id in trades.keys():
		if trades.has(id):
			var a = player_position(id)
			var b = player_position(trades[id]["with"])
			if a == null or b == null or a.distance_to(b) > 12.0:
				_end_trade(id, "The trade was called off")

	for id in bags.keys():
		bags[id].time_left -= delta
		if bags[id].time_left <= 0.0:
			# Coins nobody came back for are gone for good.
			count_coins("Left in bags that rotted", -int(bags[id].items.get("Coins", 0)))
			cl_bag_remove.rpc(id)

	civ.daily()
	civ.tick()
	combat.tick()
	if stats:
		_tick_split(1)

	if admitting:
		deferred_save_time = delta
	else:
		var save_start := Time.get_ticks_usec() if stats else 0
		saving.step(delta + deferred_save_time)
		deferred_save_time = 0.0
		if stats:
			peak_save_us = maxi(peak_save_us, Time.get_ticks_usec() - save_start)
	if stats:
		_tick_split(2)

	weather_timer -= delta
	if weather_timer <= 0.0:
		_turn_weather()
	if weather == W_STORM:
		douse_timer -= delta
		if douse_timer <= 0.0:
			douse_timer = Balance.STORM_DOUSE
			_douse()

	wake_timer -= delta
	var waking := wake_timer <= 0.0
	if waking:
		wake_timer = WAKE_INTERVAL
		_wake_creatures()
	if stats:
		_tick_split(3)

	watch_timer -= delta
	# Separate the two grid rebuilds even after a hitch lines them up.
	# An already overdue watch runs on the next frame regardless.
	if watch_timer <= 0.0 and not (dedicated and waking and watch_timer + delta > 0.0):
		watch_timer = WATCH_INTERVAL
		var began := Time.get_ticks_usec() if stats else 0
		_watch_pieces()
		if stats:
			peak_watch_us = maxi(peak_watch_us, Time.get_ticks_usec() - began)
	if stats:
		_tick_split(4)

	if multiplayer.get_peers().is_empty():
		return
	var send_start := Time.get_ticks_usec() if stats else 0
	_send_nearby(delta)
	if stats:
		peak_send_us = maxi(peak_send_us, Time.get_ticks_usec() - send_start)
	time_timer -= delta
	if time_timer <= 0.0:
		time_timer = TIME_SYNC_INTERVAL
		cl_time.rpc(day, time_of_day, weather)


## Which square of a grid a place is in. Sorting things into squares as wide
## as the view means only the nine squares around a player need looking at.
func _cell(p: Vector3, size: float) -> Vector2i:
	return Vector2i(floori(p.x / size), floori(p.z / size))


## Server: let animals with nobody near stand still, and wake the rest.
## The animals are sorted into squares as wide as they can be seen from, and
## an animal is awake if a player is in its square or one beside it; so every
## animal a player can see is awake.
func _wake_creatures() -> void:
	var lived_in := {}
	if not dedicated:
		lived_in[_cell(player.global_position, CREATURE_VIEW)] = true
	for id in remote_players:
		if remote_players[id].has_target:
			lived_in[_cell(remote_players[id].global_position, CREATURE_VIEW)] = true
	# Expand occupied squares once per distinct player cell. The same nine
	# neighbours used to be checked separately for every animal, even at idle.
	var awake_cells := {}
	for cell: Vector2i in lived_in:
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				awake_cells[cell + Vector2i(dx, dz)] = true
	herd_cells = {}
	for animal in creatures:
		var home: Vector2i = _cell(animal.global_position, CREATURE_VIEW)
		if not herd_cells.has(home):
			herd_cells[home] = []
		herd_cells[home].append(animal)
		var active := awake_cells.has(home)
		if animal.awake != active:
			animal.awake = active
			if dedicated and active:
				animal.set_physics_process(true)


## Server: tell each game where the players and animals near its own player
## are. Nothing further off is sent at all, which is what lets a world hold
## many players.
func _send_nearby(delta: float) -> void:
	player_timer -= delta
	creature_timer -= delta
	friend_timer -= delta
	var players_due: bool = player_timer <= 0.0
	var creatures_due: bool = creature_timer <= 0.0
	if not players_due and not creatures_due:
		return

	# Where everyone is, and which way they face.
	var where := {}
	var facing := {}
	if not dedicated:
		where[1] = player.global_position
		facing[1] = player.rotation.y
	for id in remote_players:
		var avatar = remote_players[id]
		if avatar.has_target and peer_key.has(id):
			where[id] = avatar.target_pos
			facing[id] = avatar.target_yaw

	# Split dedicated sends across frames while keeping the full player
	# grid. Each recipient gets both near and distant updates on its own
	# regular cycle. Do not use the low bits reserved for FAR_EVERY.
	if players_due:
		if dedicated:
			player_timer = maxf(0.0, player_timer + PLAYER_SYNC_INTERVAL / PLAYER_BATCHES)
		else:
			player_timer = PLAYER_SYNC_INTERVAL
		if player_batch == 0:
			player_ticks += 1
		var cells := {}
		for id in where:
			var cell: Vector2i = _cell(where[id], PLAYER_VIEW)
			if not cells.has(cell):
				cells[cell] = []
			cells[cell].append(id)
		for id in where:
			# The host's own game is this one and needs no message.
			if id == 1 or (dedicated and (id / FAR_EVERY) % PLAYER_BATCHES != player_batch):
				continue
			var at: Vector3 = where[id]
			# Each game gets the far ones on a different turn, to even the work out.
			var reach: float = PLAYER_VIEW if (player_ticks + id) % FAR_EVERY == 0 else NEAR_VIEW
			# Allocate a packet once per viewer, then reuse it until the
			# final partial packet. RPC serializes each full packet here.
			var ids := PackedInt32Array()
			var data := PackedFloat32Array()
			var used := 0
			var capacity := mini(PLAYERS_PER_MESSAGE, where.size())
			ids.resize(capacity)
			data.resize(capacity * 4)
			# This grid and the position snapshot are built together. Most
			# near updates touch fewer than the full nine neighbouring cells.
			var extent := Vector3(reach, 0, reach)
			var low := _cell(at - extent, PLAYER_VIEW)
			var high := _cell(at + extent, PLAYER_VIEW)
			var radius_sq := reach * reach
			for z in range(low.y, high.y + 1):
				for x in range(low.x, high.x + 1):
					var cell := Vector2i(x, z)
					if not cells.has(cell):
						continue
					for other in cells[cell]:
						var p: Vector3 = where[other]
						if other == id or p.distance_squared_to(at) > radius_sq:
							continue
						ids[used] = other
						data[used * 4] = p.x
						data[used * 4 + 1] = p.y
						data[used * 4 + 2] = p.z
						data[used * 4 + 3] = facing[other]
						used += 1
						if used == capacity:
							cl_players.rpc_id(id, ids, data)
							used = 0
			if used > 0:
				ids.resize(used)
				data.resize(used * 4)
				cl_players.rpc_id(id, ids, data)

		if dedicated:
			player_batch = (player_batch + 1) % PLAYER_BATCHES

	if creatures_due:
		if dedicated:
			creature_timer = maxf(0.0, creature_timer + CREATURE_SYNC_INTERVAL / CREATURE_BATCHES)
		else:
			creature_timer = CREATURE_SYNC_INTERVAL
		if creature_batch == 0:
			creature_ticks += 1
		# The squares were sorted when the animals were last woken, a moment ago.
		# A crowded square may have dozens of viewers. Pack each visible
		# animal once per send pass, never across simulation steps.
		var records := {}
		var herds: Dictionary = herd_cells
		# A dedicated audience shares one position snapshot per visited
		# cell. Use live positions, as herds can cross a grid boundary
		# between wake passes. Skip the cache for small groups.
		var positions := {}
		var share := dedicated and where.size() >= 24
		for id in where:
			if id == 1 or (dedicated and (id / FAR_EVERY) % CREATURE_BATCHES != creature_batch):
				continue
			var at: Vector3 = where[id]
			var home: Vector2i = _cell(at, CREATURE_VIEW)
			var reach: float = CREATURE_VIEW if (creature_ticks + id) % FAR_EVERY == 0 else NEAR_VIEW
			var data := PackedFloat32Array()
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var cell := home + Vector2i(dx, dz)
					if not herds.has(cell):
						continue
					var group: Array = herds[cell]
					var points := PackedVector3Array()
					if share:
						if not positions.has(cell):
							points.resize(group.size())
							for i in group.size():
								points[i] = group[i].global_position
							positions[cell] = points
						else:
							points = positions[cell]
					for i in group.size():
						var p: Vector3 = points[i] if share else group[i].global_position
						if p.distance_squared_to(at) > reach * reach:
							continue
						var c = group[i]
						if not records.has(c):
							records[c] = PackedFloat32Array([c.index, p.x, p.y, p.z, c.rotation.y, c.gait, c.health])
						data.append_array(records[c])
						# A herd at a time, so each message travels in one piece.
						if data.size() >= CREATURES_PER_MESSAGE * CREATURE_FLOATS:
							cl_creatures.rpc_id(id, data)
							data = PackedFloat32Array()
			if not data.is_empty():
				cl_creatures.rpc_id(id, data)

		if dedicated:
			creature_batch = (creature_batch + 1) % CREATURE_BATCHES

	if friend_timer <= 0.0:
		friend_timer = FRIEND_SYNC_INTERVAL
		var groups := {}
		var by_key := {}
		for id in where:
			by_key[peer_key.get(id, "")] = id
			var c: int = civ_public["who"].get(id, 0)
			if c != 0:
				if not groups.has(c):
					groups[c] = []
				groups[c].append(id)
		# Each is told where their civilization, friends, and party are.
		for id in where:
			var seen: Dictionary = social.seen_by(id, by_key)
			for mate in groups.get(civ_public["who"].get(id, 0), []):
				if mate != id:
					seen[mate] = int(seen.get(mate, 0)) | 1
			# A friend whose civilization is at war with one's own is not
			# shown: the map is not for hunting. A party is kept, being
			# chosen afresh each time.
			for mate in seen.keys():
				if not int(seen[mate]) & 4 and civ.at_war(civ_public["who"].get(id, 0), civ_public["who"].get(mate, 0)):
					seen.erase(mate)
			# Someone with nobody to see is told so once, and then left alone.
			if seen.is_empty():
				if not friend_sent.has(id):
					continue
				friend_sent.erase(id)
			else:
				friend_sent[id] = true
			var ids := PackedInt32Array(seen.keys())
			var spots := PackedVector2Array()
			var kinds := PackedByteArray()
			for mate in ids:
				spots.append(Vector2(where[mate].x, where[mate].z))
				kinds.append(seen[mate])
			if id == 1:
				cl_friends(ids, spots, kinds)
			else:
				cl_friends.rpc_id(id, ids, spots, kinds)


func _ensure_remote(id: int) -> Node3D:
	if remote_players.has(id):
		return remote_players[id]
	var known_name: String = _display_name(id)
	var avatar = RemotePlayerScript.new()
	# A server with nobody at it needs something to hit and nothing to look at.
	avatar.setup(id, known_name, false, dedicated, not is_host)
	avatar.terrain = terrain
	add_child(avatar)
	avatar.hold(shown.get(id, ""))
	avatar.dress_gear(outfits.get(id, {}))
	remote_players[id] = avatar
	return avatar


## Server: a game that connects has a while to say who it is and be let in.
## One that does not is dropped, so that it cannot sit and listen.
func _on_peer_connected(id: int) -> void:
	if not multiplayer.is_server():
		return
	# A connecting game builds the island synchronously before its first
	# join RPC. Let the admission deadline below govern that short window.
	_join_timeout(id, ceili(join_seconds * 1000.0))
	if testing:
		print("TEST peer connected at %d ms" % Time.get_ticks_msec())
	await get_tree().create_timer(join_seconds).timeout
	if peer_key.has(id):
		# Bound the loading allowance even if a client never sends movement.
		_join_timeout(id, 0)
	elif id in multiplayer.get_peers():
		admin.note("%s connected and was not let in within %d seconds, and was dropped" % [admin.address_of(id), int(join_seconds)])
		pending.erase(id)
		joining_peers.erase(id)
		multiplayer.multiplayer_peer.disconnect_peer(id)


func _join_timeout(id: int, milliseconds: int) -> void:
	var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if transport != null and id in multiplayer.get_peers():
		var connection := transport.get_peer(id)
		if connection != null:
			connection.set_timeout(0, milliseconds, milliseconds)


func _on_peer_disconnected(id: int) -> void:
	combat.battle.fallen.erase(id)
	batches.erase(id)
	commons.depart(id)
	atlas.cancel(id)
	joining_peers.erase(id)
	if testing and multiplayer.is_server() and not peer_key.has(id):
		print("TEST disconnected before admission at %d ms" % Time.get_ticks_msec())
	peer_versions.erase(id)
	struck.erase(id)
	repass.erase(id)
	rod_told.erase(id)
	if remote_players.has(id):
		player.show_message("%s left" % player_names.get(id, "A player"))
		remote_players[id].queue_free()
		remote_players.erase(id)
	shown.erase(id)
	outfits.erase(id)
	friends.erase(id)
	# Animals whose owner has gone wait where they are until the owner is back.
	if is_host:
		for animal in tame_animals.values():
			if animal.owner_id == id:
				cl_creature_owner.rpc(animal.index, -1, animal.staying, player_names.get(id, "Someone"))
		if peer_key.has(id):
			admin.note("%s left" % player_names.get(id, "A player"))
			if not dedicated:
				print("%s left" % player_names.get(id, "A player"))
		admin.put_backs.erase(id)
		friend_sent.erase(id)
		torch_time.erase(id)
		earned_at.erase(id)
		if trades.has(id):
			_end_trade(id, "The trade was called off")
		trade_asks.erase(id)
		pending.erase(id)
		# Their character is written soon, not when its turn next comes.
		if peer_key.has(id):
			social.passing(id, false)
			saving.soon(saving.char_part(peer_key[id]))
		peer_key.erase(id)
		talked.erase(id)
		fishers.erase(id)
		combat.clear_actions(id)
		for vault in vaults:
			vault.trials.erase(id)
		moves.erase(id)
		for piece in watching.get(id, {}):
			watchers[piece].erase(id)
		watching.erase(id)
		watch_at.erase(id)
		civ.push_soon()
	player_names.erase(id)


# --- World building ---------------------------------------------------------

func _draw_started() -> void:
	draw_begin_us = Time.get_ticks_usec()


func _draw_finished() -> void:
	if draw_begin_us > 0:
		_track_pressure(Time.get_ticks_msec(), Time.get_ticks_usec() - draw_begin_us)
		draw_begin_us = 0


## At the default 120 FPS, leave headroom after repeated long draw waits.
## Do not count physics, loading or the limiter's own sleep as GPU work.
func _track_pressure(now: int, draw_us: int) -> void:
	if reduced_rendering or applied_limit != Settings.DEFAULT_FPS or (original_fps > 0 and original_fps <= 60):
		return
	if now < pressure_window_ms:
		return
	var elapsed := now - pressure_window_ms
	if elapsed >= 1000:
		# Draw wall time includes presentation waits. Reserve headroom when
		# even short draws occupy most of a second. Bound each contribution
		# so a single hitch cannot sustain the lower cap.
		if draw_busy_us >= elapsed * 650:
			recovery_until_ms = maxi(recovery_until_ms, now + 3000)
		draw_busy_us = 0
		pressure_window_ms = now
		slow_draws = 0
		severe_draws = 0
	draw_busy_us += mini(draw_us, 14000)
	if draw_us >= 30000:
		severe_draws += 1
	if draw_us >= 14000:
		slow_draws += 1
		# Repeated 30+ ms draws cannot keep up with 90 FPS. Back off
		# before a single draw has already blocked for a tenth of a second.
		var severe := severe_draws >= 4 or draw_us >= 100000
		if slow_draws >= 4 or severe:
			recovery_until_ms = now + 6000
			if severe:
				severe_until_ms = now + 2000
				severe_draws = 0
			slow_draws = 0
	if recovery_until_ms == 0:
		return
	if now >= recovery_until_ms:
		_apply_frame_limit()
	else:
		# A 60 Hz sleep plus a late present can cost two display periods.
		# Reserve that cap for severe stalls, then recover via 90 FPS.
		var cap := Settings.frame_cap(original_fps, 60 if now < severe_until_ms else 90, false)
		if Engine.max_fps != cap:
			Engine.max_fps = cap


func _apply_frame_limit() -> void:
	recovery_until_ms = 0
	severe_until_ms = 0
	severe_draws = 0
	draw_busy_us = 0
	pressure_window_ms = Time.get_ticks_msec() + 3000
	slow_draws = 0
	applied_limit = Settings.fps_limit
	Engine.max_fps = Settings.frame_cap(original_fps, applied_limit, reduced_rendering)


func _set_render_load(reduce: bool) -> void:
	reduced_rendering = reduce
	_apply_frame_limit()
	applied_graphics = Settings.graphics_revision
	var level := 0 if reduce else Settings.quality
	get_viewport().msaa_3d = Settings.samples(original_msaa)
	# Change the 3D buffers only when switching modes. Resizing them during
	# a slow frame would itself stall rendering. The HUD stays native.
	get_viewport().scaling_3d_scale = minf(original_scale, 0.8 if level == 0 else 0.9) if level < 2 else original_scale
	env.ssao_enabled = Settings.effect("ao")
	env.ssil_enabled = Settings.effect("indirect")
	# A point sun skips the variable penumbra search for soft shadows.
	var soft := Settings.effect("shadows")
	sun.light_angular_distance = 0.62 if soft else 0.0
	sun.shadow_blur = 1.48 if soft else 1.0
	env.volumetric_fog_enabled = Settings.effect("mist")
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if soft else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = soft
	shadow_reach = [85.0, 110.0, 150.0, 185.0, 225.0][level]
	sun.directional_shadow_max_distance = shadow_reach if reduce or terrain == null else shadow_reach * (1.0 - 0.3 * terrain.draw_pressure)


func _build_sky() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	# Only the lighting reflection map is smaller. The visible procedural
	# sky and stars keep their full resolution as the sun moves.
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.sky_material = sky_mat
	sky_mat.sky_cover = star_texture if star_texture != null else ImageTexture.create_from_image(star_image())

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# Part of the fill light is steady, so dusk and night stay readable.
	env.ambient_light_sky_contribution = 0.65
	# Bright, clean colour, as in a 3D anime: a gentle tone curve that keeps
	# hues pure, a lift in saturation, and only light contact shadows.
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.03
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.045
	env.adjustment_contrast = 1.04
	env.ssao_radius = 0.74
	env.ssao_intensity = 1.45
	env.ssao_power = 1.3
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_density = HAZE
	env.fog_aerial_perspective = 0.75
	env.fog_sun_scatter = 0.12
	# Thin mist that the sun's rays show up in, under trees and at dawn.
	env.volumetric_fog_density = MIST
	env.volumetric_fog_albedo = Color(0.9, 0.93, 1.0)
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_ambient_inject = 0.3
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	original_fps = Engine.max_fps
	original_msaa = get_viewport().msaa_3d
	original_scale = get_viewport().scaling_3d_scale
	_set_render_load(Settings.reduce_gpu_load)
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_pre_draw.connect(_draw_started)
		RenderingServer.frame_post_draw.connect(_draw_finished)
	sun.light_volumetric_fog_energy = 1.0
	add_child(sun)

	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.rotation_degrees = Vector3(-55.0, -120.0, 0.0)
	# It lights the ground but is not drawn as a second sun: the moon
	# itself is painted among the stars.
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(moon)
	_build_motes()
	_build_aurora()

	cloud_mat = Mat.shader("res://shaders/clouds.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(6000.0, 6000.0)
	var clouds := MeshInstance3D.new()
	clouds_node = clouds
	clouds.mesh = plane
	clouds.material_override = cloud_mat
	clouds.position.y = 280.0
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)


func _update_sky() -> void:
	# On a moon the sky is the moon's own, and on the Ember Moon no rain falls.
	var realm: int = terrain.realm_at(player.global_position.x, player.global_position.z) if player != null else 0
	var look: int = Realms.look(realm)
	_field_contacts()
	var cycle := Vector3.ZERO
	if realm == 0:
		match season():
			0: cycle.x = 1
			2: cycle.y = 1
			3: cycle.z = 1
	RenderingServer.global_shader_parameter_set("leaf_cycle", cycle)
	var rain_seen: float = rain_amount * (1.0 if Realms.WET[look] else 0.0)
	if clouds_node != null:
		clouds_node.position.x = Realms.center(realm).x
		clouds_node.position.z = Realms.center(realm).y
	# 06:00 sunrise, 12:00 overhead, 18:00 sunset.
	var elevation: float = sin((time_of_day - 6.0) / 24.0 * TAU)
	var daylight: float = clampf(elevation * 2.0 + 0.4, 0.0, 1.0)
	var warmth: float = 1.0 - clampf(elevation * 3.0, 0.0, 1.0)

	if realm == 0 and events.kind == events.ECLIPSE and events.fight():
		daylight *= 0.38
	moon.light_color = Color("ff5154") if realm == 0 and events.blood else Color(0.6, 0.7, 1.0)
	sun.rotation_degrees = Vector3(-(time_of_day - 6.0) / 24.0 * 360.0, 35.0, 0.0)
	sun.light_energy = daylight * 2.24 * (1.0 - 0.7 * rain_seen - 0.15 * storm_amount) * (1.0 - 0.5 * fog_amount)
	sun.light_color = Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.55, 0.3), warmth)
	sun.visible = daylight > 0.01
	moon.light_energy = (1.0 - daylight) * 0.43
	# Everything that glows is told how far into the night it is, and its
	# light is let bloom further in the dark.
	var dark: float = 1.0 - daylight
	RenderingServer.global_shader_parameter_set("night", dark)
	env.glow_intensity = lerpf(0.48, 0.72, dark)
	env.glow_bloom = lerpf(0.02, 0.1, dark)
	env.glow_hdr_threshold = lerpf(1.1, 0.85, dark)
	_show_motes(dark)

	# The night sky is deep violet overhead, with sea-green low down.
	# By day, a deep clear blue overhead paling to near white at the
	# horizon; at dusk, peach and rose low down.
	sky_mat.sky_top_color = Color(0.055, 0.048, 0.16).lerp(Color(0.055, 0.29, 0.81), daylight)
	var dawn := time_of_day < 12.0
	var sunset := Color("ffb687") if dawn else Color("ff795e")
	var horizon: Color = Color(0.68, 0.87, 0.99).lerp(sunset, warmth * 0.96)
	env.volumetric_fog_albedo = Color("c8dcff").lerp(Color.WHITE, daylight).lerp(sunset, warmth * daylight * 0.48)
	env.volumetric_fog_anisotropy = 0.28 + warmth * daylight * 0.34
	sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(Color(0.22, 0.12, 0.49), warmth * daylight * 0.88)
	sky_mat.sky_horizon_color = Color("21355c").lerp(horizon, smoothstep(0.0,0.8,daylight))
	sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(sunset, warmth * 0.36 * sin(PI * daylight))
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = Color(0.02, 0.03, 0.05).lerp(Color(0.2, 0.3, 0.36), daylight)
	env.fog_light_color = sky_mat.sky_horizon_color
	env.ambient_light_energy = lerpf(0.56, 1.10, daylight) + flash * 3.0
	env.ambient_light_color = Color(0.39, 0.46, 0.73).lerp(Color(0.76, 0.83, 0.98), daylight)
	if aurora != null:
		aurora.visible = look == 3 and dark > 0.2
		if aurora.visible:
			# Over whichever world with the Rime Moon's look this is.
			aurora.position = Realms.centre3(realm) + Vector3(0.0, 150.0, -120.0 * Realms.radius(realm) / Realms.RADIUS)
		aurora_mat.albedo_color = Color(1.0, 1.0, 1.0, clampf((dark - 0.2) * 1.6, 0.0, 1.0) * (1.0 - 0.8 * rain_seen))
	if realm > 0:
		var own: Array = Realms.SKY[look]
		sky_mat.sky_top_color = own[2].lerp(own[0], daylight)
		sky_mat.sky_horizon_color = own[3].lerp(own[1], daylight).lerp(Color(1.0, 0.6, 0.4), warmth * daylight * 0.3)
		sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
		sky_mat.ground_bottom_color = sky_mat.sky_horizon_color.darkened(0.7)
		env.fog_light_color = sky_mat.sky_horizon_color
		sun.light_color = own[4].lerp(Color(1.0, 0.55, 0.3), warmth * 0.6)
		sun.light_energy *= Realms.DIM[look]
		env.ambient_light_color = own[3].lightened(0.35).lerp(own[1], daylight)

	var cloud: Color = Color(0.07, 0.08, 0.13).lerp(Color(1.0, 1.0, 1.0), daylight)
	cloud = cloud.lerp(Color(1.0, 0.68, 0.5), warmth * daylight * 0.6)

	# Rain: a grey sky, thick dark cloud, heavy haze, and no stars.
	# A storm is darker; fog is a pale veil over everything, thick enough
	# to lose a tree in; a storm of snow is nearly as thick.
	var grey: Color = Color(0.03, 0.035, 0.045).lerp(Color(0.42, 0.45, 0.5), daylight).darkened(0.4 * storm_amount)
	var pale: Color = Color(0.05, 0.055, 0.065).lerp(Color(0.74, 0.77, 0.8), daylight)
	var veil: Color = grey.lerp(pale, fog_amount / maxf(fog_amount + rain_seen, 0.001))
	var dull: float = maxf(rain_seen * 0.85, fog_amount * 0.95)
	sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(veil, dull).lerp(Color(0.85, 0.88, 1.0), flash * 0.6)
	sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(veil.lightened(0.15), dull)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	env.fog_light_color = sky_mat.sky_horizon_color
	var thick: float = maxf(fog_amount, storm_amount * snow_here * 0.7)
	env.fog_density = lerpf(lerpf(HAZE, 0.006, rain_seen), 0.03, thick)
	env.volumetric_fog_density = lerpf(lerpf(MIST, 0.02, rain_seen) * lerpf(1.0, 2.5, warmth * daylight), 0.045, thick)
	sky_mat.sky_cover_modulate = Color(1.0, 1.0, 1.0, (1.0 - daylight) * (1.0 - maxf(rain_seen, fog_amount)))
	cloud = cloud.lerp(grey.lightened(0.1), rain_seen * 0.8).lerp(pale, fog_amount * 0.7).lerp(Color(1.0, 1.0, 1.0), flash * 0.5)
	cloud_mat.set_shader_parameter("cloud_color", Vector3(cloud.r, cloud.g, cloud.b))
	cloud_mat.set_shader_parameter("cover", maxf(rain_seen, fog_amount * 0.7))
	# Keep the local lamps and the guardian's warning readable through storms.
	var chamber = vault_at(player.global_position) if player != null else null
	if chamber is Expedition.Chamber and chamber.area not in ["wreck", "cave"]:
		chamber = null # Sky islands keep their outdoor lighting.
	# Materials follow the same blended weather as the particle curtains.
	var wetness := rain_seen * (1.0 - snow_here) if chamber == null else 0.0
	RenderingServer.global_shader_parameter_set("surface_rain", wetness)
	RenderingServer.global_shader_parameter_set("sky_key", sun.global_basis.z)
	# Reflect the final sky tint, including realm colours and weather.
	var water_tint := sky_mat.sky_horizon_color.srgb_to_linear()
	var lunar := moon.global_basis.z
	RenderingServer.global_shader_parameter_set("water_horizon", Vector3(water_tint.r, water_tint.g, water_tint.b))
	RenderingServer.global_shader_parameter_set("moon_key", Vector4(lunar.x, lunar.y, lunar.z, 1.0 if events.blood and realm == 0 else 0.0))
	# A low sun scatters through the haze. Keep storm and vault silhouettes clear.
	var low_sun := warmth * daylight * (1.0 - dull) if chamber == null else 0.0
	env.fog_sun_scatter = 0.09 + 0.34 * low_sun
	env.fog_aerial_perspective = 0.75 - 0.17 * low_sun
	env.ambient_light_sky_contribution = 0.65 if chamber == null else 0.12
	if chamber != null:
		sun.light_energy = 0.0
		moon.light_energy = 0.0
		if chamber is Expedition.Chamber:
			env.ambient_light_color = Color("439fca") if chamber.area == "wreck" else Color("96b0df")
		else:
			env.ambient_light_color = Color("96b0df") if chamber.number == 0 else Color("e0b4ae")
		env.ambient_light_energy = 0.94
		env.fog_density = 0.002
		env.fog_light_color = env.ambient_light_color.darkened(0.45)
		env.volumetric_fog_density = 0.004
		env.glow_intensity = 0.62
		env.glow_bloom = 0.04
		env.glow_hdr_threshold = 0.96


## Curtains of green light hung high over the Rime Moon, rippling, bright
## at their feet and fading upwards. They show only by night.
func _build_aurora() -> void:
	aurora_mat = StandardMaterial3D.new()
	aurora_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aurora_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aurora_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	aurora_mat.vertex_color_use_as_albedo = true
	aurora_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	aurora_mat.disable_fog = true
	aurora = Node3D.new()
	aurora.position = Realms.centre3(3) + Vector3(0.0, 150.0, -120.0)
	add_child(aurora)
	var waves := RandomNumberGenerator.new()
	waves.seed = 8
	for curtain in 4:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var phase: float = waves.randf() * TAU
		var shift := Vector3(waves.randf_range(-200.0, 200.0), waves.randf_range(-20.0, 30.0), curtain * 70.0 - 110.0)
		var hue: Color = Color(0.3, 1.0, 0.55).lerp(Color(0.55, 0.4, 1.0), 0.25 * curtain / 3.0)
		for n in 61:
			var t: float = n / 60.0
			var x: float = (t - 0.5) * 900.0
			var z: float = sin(t * 7.0 + phase) * 45.0 + sin(t * 17.0 + phase * 2.0) * 12.0
			var tall: float = 70.0 + 30.0 * sin(t * 5.0 + phase)
			var fade: float = sin(t * PI)
			st.set_color(Color(hue.r, hue.g, hue.b, 0.55 * fade))
			st.add_vertex(shift + Vector3(x, 0.0, z))
			st.set_color(Color(hue.r * 0.6, hue.g * 0.5, hue.b, 0.0))
			st.add_vertex(shift + Vector3(x, tall, z + 10.0))
		var sheet := MeshInstance3D.new()
		sheet.mesh = st.commit()
		sheet.material_override = aurora_mat
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		aurora.add_child(sheet)


## A crescent projected onto the sky panorama at its own latitude.
static func _companion(sky: Image, stars: Image, centre: Vector2i, radius: int, tint: Color) -> void:
	var stretch := sin(PI * centre.y / sky.get_height())
	for y in range(-radius * 3, radius * 3):
		for x in range(-radius * 3, radius * 3):
			var p := Vector2(x * stretch, y) / radius
			var r := p.length()
			var at := centre + Vector2i(x,y)
			var disc := 1.0 - smoothstep(0.95, 1.05, r)
			var sunlit := smoothstep(0.83, 0.93, (p - Vector2(0.32, -0.32)).length())
			var halo := 0.24 * pow(maxf(0.0, 1.0 - r / 2.5), 2.0)
			var sky_color := sky.get_pixelv(at)
			var face := Color("373459").lerp(tint, sunlit)
			var color := sky_color.lerp(tint, halo / maxf(sky_color.a + halo, 0.001)).lerp(face, disc)
			color.a = lerpf(maxf(sky_color.a, halo), 0.98, disc)
			sky.set_pixelv(at, color)
			if disc > 0.5:
				stars.set_pixelv(at, Color.TRANSPARENT)


## A night sky with three moons and a river of stars.
static func star_image() -> Image:
	var image := Image.create(2048, 1024, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var stars := RandomNumberGenerator.new()
	stars.seed = 99
	for i in 3200:
		# Spread evenly over the sphere rather than bunching at the top.
		var v: float = acos(stars.randf_range(-1.0, 1.0)) / PI
		var x: int = stars.randi_range(0, 2047)
		var y: int = clampi(int(v * 1024.0), 0, 1023)
		var bright: float = pow(stars.randf(), 3.0) * 0.85 + 0.15
		var tint: Color = Color(1.0, 0.95, 0.85).lerp(Color(0.8, 0.88, 1.0), stars.randf())
		image.set_pixel(x, y, Color(tint.r, tint.g, tint.b, bright))
		if bright > 0.7:
			image.set_pixel((x + 1) % 2048, y, Color(tint.r, tint.g, tint.b, bright * 0.5))
	# A river of coloured mist across the sky behind the stars. It is soft,
	# so it is worked out small and stretched to fit.
	var mist := FastNoiseLite.new()
	mist.seed = 77
	mist.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	mist.frequency = 1.6
	mist.fractal_octaves = 4
	var pole := Vector3(0.45, 0.6, 0.66).normalized()
	var sky_image := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		var polar: float = (y + 0.5) / 256.0 * PI
		for x in 512:
			var around: float = ((x + 0.5) / 512.0 - 0.5) * TAU
			var d := Vector3(sin(polar) * sin(around), cos(polar), -sin(polar) * cos(around))
			var band: float = 1.0 - smoothstep(0.0, 0.42, absf(d.dot(pole)))
			if band <= 0.0:
				sky_image.set_pixel(x, y, Color(0.3, 0.6, 0.8, 0.0))
				continue
			var cloud: float = clampf(mist.get_noise_3dv(d) * 0.5 + 0.5, 0.0, 1.0)
			var hue: Color = Color(0.25, 0.9, 0.8).lerp(Color(0.75, 0.3, 1.0), clampf(mist.get_noise_3dv(d * 0.5 + Vector3(4.0, 0.0, 0.0)) + 0.5, 0.0, 1.0))
			sky_image.set_pixel(x, y, Color(hue.r, hue.g, hue.b, band * smoothstep(0.35, 0.8, cloud) * 0.3))
	sky_image.resize(2048, 1024, Image.INTERPOLATE_BILINEAR)
	# The moon, where its light comes from: a great pale disc with grey
	# seas, in a wide halo.
	var moon_dir: Vector3 = Basis.from_euler(Vector3(deg_to_rad(-55.0), deg_to_rad(-120.0), 0.0)).z
	var moon_size := 0.075
	var reach: float = moon_size * 4.0
	var moon_polar: float = acos(moon_dir.y)
	var moon_x: int = int((atan2(moon_dir.x, -moon_dir.z) / TAU + 0.5) * 2048.0)
	var rows: int = int(reach / PI * 1024.0) + 2
	var columns: int = int(reach / maxf(sin(moon_polar) - reach, 0.2) / TAU * 2048.0) + 2
	for y in range(maxi(int(moon_polar / PI * 1024.0) - rows, 0), mini(int(moon_polar / PI * 1024.0) + rows, 1023) + 1):
		var polar: float = (y + 0.5) / 1024.0 * PI
		for column in range(moon_x - columns, moon_x + columns + 1):
			var x: int = posmod(column, 2048)
			var around: float = ((x + 0.5) / 2048.0 - 0.5) * TAU
			var d := Vector3(sin(polar) * sin(around), cos(polar), -sin(polar) * cos(around))
			var away: float = acos(clampf(d.dot(moon_dir), -1.0, 1.0))
			if away >= reach:
				continue
			var disc: float = 1.0 - smoothstep(moon_size * 0.96, moon_size, away)
			var seas: float = smoothstep(0.45, 0.65, clampf(mist.get_noise_3dv(d * 9.0) * 0.5 + 0.5, 0.0, 1.0))
			var face: Color = Color(0.86, 0.95, 1.0).lerp(Color(0.5, 0.62, 0.78), seas * 0.6)
			var halo: float = pow(1.0 - away / reach, 3.0) * 0.4
			var under: Color = sky_image.get_pixel(x, y)
			var lit: Color = under.lerp(Color(0.5, 0.8, 1.0), halo / maxf(halo + under.a, 0.001)).lerp(face, disc)
			sky_image.set_pixel(x, y, Color(lit.r, lit.g, lit.b, lerpf(maxf(under.a, halo), 1.0, disc)))
			# No star shines through the moon.
			if disc > 0.0:
				var star: Color = image.get_pixel(x, y)
				image.set_pixel(x, y, Color(star.r, star.g, star.b, star.a * (1.0 - disc)))
	# The two companions from the title screen. Paint only their small
	# patches of the sky texture, once at setup, behind weather and cloud.
	_companion(sky_image, image, Vector2i(890, 358), 21, Color("ffc68b"))
	_companion(sky_image, image, Vector2i(1184, 400), 14, Color("9df6ff"))
	sky_image.blend_rect(image, Rect2i(0, 0, 2048, 1024), Vector2i.ZERO)
	return sky_image


## Motes of light that drift on the air around the player: a few by day,
## many at night, in the colour of the region.
func _build_motes() -> void:
	var dot := GradientTexture2D.new()
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = 32
	dot.height = 32
	var fade := Gradient.new()
	dot.gradient = fade
	mote_mat = StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mat.albedo_texture = dot
	mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mote_mat.vertex_color_use_as_albedo = true
	mote_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	# A small luminous core and a wider, soft halo. Lifetime jitter
	# keeps neighbouring fireflies from pulsing in unison.
	fade.colors = PackedColorArray([Color.WHITE, Color(1.0,1.0,1.0,0.94), Color(1.0,1.0,1.0,0.17), Color.TRANSPARENT])
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.31, 1.0])
	quad.size = Vector2(0.16, 0.16)
	quad.material = mote_mat

	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(22.0, 3.0, 22.0)
	drift.direction = Vector3(0.3, 1.0, 0.1)
	drift.spread = 70.0
	drift.initial_velocity_min = 0.05
	drift.initial_velocity_max = 0.35
	drift.gravity = Vector3.ZERO
	drift.lifetime_randomness = 0.38
	drift.turbulence_enabled = true
	drift.turbulence_noise_strength = 0.6
	drift.turbulence_noise_scale = 3.0
	drift.scale_min = 0.5
	drift.scale_max = 1.6
	# Each one swells and fades, like a firefly.
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.0))
	swell.add_point(Vector2(0.2, 1.0))
	swell.add_point(Vector2(0.5, 0.45))
	swell.add_point(Vector2(0.75, 1.0))
	swell.add_point(Vector2(1.0, 0.0))
	var swell_tex := CurveTexture.new()
	swell_tex.curve = swell
	drift.scale_curve = swell_tex

	motes = GPUParticles3D.new()
	motes.amount = 420
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.process_material = drift
	motes.draw_pass_1 = quad
	motes.visibility_aabb = AABB(Vector3(-30.0, -12.0, -30.0), Vector3(60.0, 24.0, 60.0))
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)

	# A single small emitter follows the camera, never one per tree.
	leaf_fall = GPUParticles3D.new()
	leaf_fall.emitting = false
	leaf_fall.amount = 46
	leaf_fall.lifetime = 6.0
	leaf_fall.visibility_aabb = motes.visibility_aabb
	leaf_fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fall := drift.duplicate() as ParticleProcessMaterial
	fall.emission_box_extents = Vector3(13,1,13)
	fall.direction = Vector3(0.6,-1,0.2)
	fall.spread = 25
	fall.initial_velocity_min = 0.8
	fall.initial_velocity_max = 1.5
	fall.gravity = Vector3(0.14,-0.21,0.0)
	fall.angular_velocity_min = -155
	fall.angular_velocity_max = 155
	leaf_fall.process_material = fall
	var blade := QuadMesh.new()
	blade.size = Vector2(0.065,0.145)
	var autumn := StandardMaterial3D.new()
	autumn.albedo_color = Color("eb8532")
	autumn.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	autumn.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shape := Gradient.new()
	shape.colors = PackedColorArray([Color.WHITE,Color("ffc167"),Color.TRANSPARENT])
	shape.offsets = PackedFloat32Array([0.0,0.68,0.97])
	var oval := dot.duplicate() as GradientTexture2D
	oval.gradient = shape
	autumn.albedo_texture = oval
	autumn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	blade.material = autumn
	leaf_fall.draw_pass_1 = blade
	add_child(leaf_fall)


## Keep the motes round the player, in the region's colour, and thicker
## and brighter the darker it is. Rain and storms beat them down.
func _show_motes(dark: float) -> void:
	if motes == null or player == null:
		return
	if not Settings.effect("particles"):
		motes.visible = false
		motes.emitting = false
		leaf_fall.visible = false
		leaf_fall.emitting = false
		return
	motes.visible = true
	motes.emitting = true
	motes.global_position = player.global_position + Vector3(0.0, 2.2, 0.0)
	var hue: Color = Mat.REGION_GLOW[clampi(player.region, 1, Mat.REGION_GLOW.size() - 1)]
	var outdoors: bool = player.realm == 0 and player.global_position.y >= terrain.water_level and vault_at(player.global_position) == null
	leaf_fall.global_position = player.global_position + Vector3.UP * 6.0
	# One emitter serves both seasons. Change the mesh and drift only at
	# a season boundary, never per tree or per sky update.
	var current := season()
	if fall_season != current:
		fall_season = current
		var spring := current == 0
		var blade := leaf_fall.draw_pass_1 as QuadMesh
		var paint := blade.material as StandardMaterial3D
		var drift := leaf_fall.process_material as ParticleProcessMaterial
		blade.size = Vector2(0.058, 0.078) if spring else Vector2(0.065, 0.145)
		paint.albedo_color = Color("ffb8ce") if spring else Color("eb8532")
		var oval := paint.albedo_texture as GradientTexture2D
		oval.gradient.set_color(1, Color("ffe4f4") if spring else Color("ffc167"))
		drift.gravity = Vector3(0.17, -0.12, 0.1) if spring else Vector3(0.14, -0.21, 0.08)
		leaf_fall.amount_ratio = 0.65 if spring else 1.0
	var in_bloom: bool = current == 0 and player.region in [1, 2]
	var falling: bool = outdoors and (current == 2 or in_bloom) and not reduced_rendering and rain_amount < 0.7
	leaf_fall.emitting = falling
	leaf_fall.visible = falling
	if outdoors:
		var pollen := Color("ffd57a") if season() == 0 else Color("ffa35b")
		hue = pollen.lerp(hue, smoothstep(0.08,0.9,dark))
	var bright: float = lerpf(0.3, 1.15, dark) * (1.0 - 0.8 * rain_amount)
	if outdoors and dark > 0.0:
		var pulse := sin(Time.get_ticks_msec() * 0.0017 + player.region)
		bright *= 1.0 + dark * 0.13 * pulse
	mote_mat.albedo_color = Color(hue.r * 1.6, hue.g * 1.6, hue.b * 1.6, bright)
	motes.amount_ratio = lerpf(0.25, 1.0, dark) * (1.0 - 0.7 * rain_amount)


## Round flakes and taper rain by stretching the same soft-edged profile.
## Fade the closest particles before a streak can fill the camera.
func _precipitation_material(tint: Color) -> StandardMaterial3D:
	var profile := GradientTexture2D.new()
	profile.width = 32
	profile.height = 32
	profile.fill = GradientTexture2D.FILL_RADIAL
	profile.fill_from = Vector2(0.5, 0.5)
	profile.fill_to = Vector2(0.5, 0.0)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.84), Color(1, 1, 1, 0)])
	profile.gradient = fade
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = tint
	mat.albedo_texture = profile
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.75
	mat.distance_fade_max_distance = 2.4
	return mat


## Streaks of rain that fall around the player and stop at roofs.
func _build_rain() -> void:
	var streak := _precipitation_material(Color(0.8, 0.86, 0.95, 0.32))
	streak.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	var quad := QuadMesh.new()
	quad.size = Vector2(0.012, 0.6)
	quad.material = streak

	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(16.0, 0.5, 16.0)
	fall.direction = Vector3(0.08, -1.0, 0.0)
	fall.spread = 2.0
	fall.initial_velocity_min = 20.0
	fall.initial_velocity_max = 24.0
	fall.gravity = Vector3(0.0, -6.0, 0.0)
	fall.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT

	rain_fall = fall
	rain = GPUParticles3D.new()
	rain.amount = 3500
	rain.lifetime = 0.6
	rain.process_material = fall
	rain.draw_pass_1 = quad
	rain.emitting = false
	rain.visibility_aabb = AABB(Vector3(-20.0, -20.0, -20.0), Vector3(40.0, 40.0, 40.0))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)


## Flakes of snow that drift down around the player and stop at roofs.
func _build_snow() -> void:
	var flake := _precipitation_material(Color(0.96, 0.97, 1.0, 0.92))
	flake.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	quad.material = flake

	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(18.0, 0.5, 18.0)
	fall.direction = Vector3(0.15, -1.0, 0.1)
	fall.spread = 14.0
	fall.initial_velocity_min = 2.2
	fall.initial_velocity_max = 3.2
	fall.gravity = Vector3(0.0, -0.4, 0.0)
	fall.turbulence_enabled = true
	fall.turbulence_noise_strength = 0.6
	fall.turbulence_noise_scale = 4.0
	fall.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT

	snow = GPUParticles3D.new()
	snow.amount = 5000
	snow.lifetime = 4.5
	snow.process_material = fall
	snow.draw_pass_1 = quad
	snow.emitting = false
	snow.visibility_aabb = AABB(Vector3(-24.0, -24.0, -24.0), Vector3(48.0, 48.0, 48.0))
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(snow)


## Players start in a ring around the spawn so they do not overlap.
## Server: a character whose bed is on land that has just been taken in a
## war wakes in the nearest market town from now on. `land` is a list of
## [middle, reach].
func unbed(key: String, land: Array) -> void:
	var c = characters.get(key)
	if c == null or not c.get("bed", false) or typeof(c.get("spawn")) != TYPE_VECTOR3:
		return
	var bed: Vector3 = c["spawn"]
	var on_it := false
	for patch in land:
		if Vector2(bed.x - patch[0].x, bed.z - patch[0].z).length() <= patch[1]:
			on_it = true
	if not on_it or towns.is_empty():
		return
	var nearest := 0
	for i in towns.size():
		if towns[i].position.distance_to(bed) < towns[nearest].position.distance_to(bed):
			nearest = i
	var peer: int = 0
	for id in peer_key:
		if peer_key[id] == key:
			peer = id
	c["bed"] = false
	c["spawn"] = _spawn_for(peer, nearest)
	saving.soon(saving.char_part(key))
	if peer != 0:
		_push_map(peer, c)
		_notice(peer, "Your bed is on land that was taken. You will wake in %s from now on" % towns[nearest].town_name)


func _spawn_for(id: int, town: int = 0) -> Vector3:
	var a: float = float(id % 12) / 12.0 * TAU
	var x: float = towns[town].position.x + cos(a) * 2.5
	var z: float = towns[town].position.z + 9.0 + sin(a) * 2.5
	return Vector3(x, maxf(terrain.height_at(x, z), 0.0) + 0.5, z)


## Somewhere on dry land on a moon, away from where skiffs set down.
func moon_point(realm: int, r: RandomNumberGenerator) -> Vector3:
	var middle: Vector2 = Realms.CENTER[realm]
	var landing: Vector3 = voyage.waystone_point(realm)
	for attempt in 200:
		var a: float = r.randf() * TAU
		var d: float = sqrt(r.randf()) * (Realms.RADIUS - 24.0)
		var x: float = middle.x + cos(a) * d
		var z: float = middle.y + sin(a) * d
		var h: float = terrain.height_at(x, z)
		if h < 1.2 or h > 16.0 or Vector2(x - landing.x, z - landing.z).length() < 45.0:
			continue
		return Vector3(x, h, z)
	return landing


## The animals of the moons. They are made after the island's, from their
## own random numbers, so that nothing on the island has moved.
func _moon_creatures() -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 6144
	for realm in range(1, Realms.COUNT + 1):
		for entry in Realms.CREATURES[realm]:
			var kind: int = entry[0]
			var together: int = Balance.GROUP_SIZE[kind]
			var first = null
			for i in entry[1]:
				var creature = CreatureScript.new()
				creature.world = self
				creature.terrain = terrain
				creature.kind = kind
				creature.realm = realm
				creature.tier = Realms.TIER[realm]
				creature.index = creatures.size()
				creature.puppet = not multiplayer.is_server()
				if together <= 1 or i % together == 0:
					first = null
				var home: Vector3 = moon_point(realm, own)
				if first != null:
					home = first.lair
					for attempt in 6:
						var beside := Vector3(first.lair.x + own.randf_range(-8.0, 8.0), 0.0, first.lair.z + own.randf_range(-8.0, 8.0))
						beside.y = terrain.height_at(beside.x, beside.z)
						if beside.y > 1.2:
							home = beside
							break
				creature.lair = first.lair if first != null else home
				creature.group = first.group if first != null else []
				creature.group.append(creature)
				if first == null and (kind == CreatureScript.Kind.WOLF or kind == CreatureScript.Kind.BEAR):
					_build_den(home, kind)
				creature.position = to_local(home)
				add_child(creature)
				creatures.append(creature)
				if first == null and together > 1:
					first = creature


func _random_land_point(min_h: float, max_h: float, avoid_dist: float, r: RandomNumberGenerator = null) -> Vector3:
	if r == null:
		r = rng
	var limit: float = terrain.play_radius()
	for attempt in 200:
		var x: float = r.randf_range(-limit, limit)
		var z: float = r.randf_range(-limit, limit)
		var h: float = terrain.height_at(x, z)
		if h < min_h or h > max_h:
			continue
		if Vector2(x - spawn.x, z - spawn.z).length() < avoid_dist:
			continue
		return Vector3(x, h, z)
	return Vector3(spawn.x + avoid_dist, terrain.height_at(spawn.x + avoid_dist, spawn.z), spawn.z)


## Which tier a tree or rock is. Four in ten everywhere are ordinary. Of the
## rest, most are the tier of the region they stand in and a few are lower.
## Worked out from the id alone, so it is the same in every game.
func tier_at(p: Vector3, id: int, kind: int) -> int:
	if kind == ResourceScript.Kind.BUSH:
		return 1
	var top: int = terrain.region_at(p.x, p.z)
	var roll: float = float((id * 2654435761) % 1000) / 1000.0
	var planet: int = Realms.planet_of(terrain.realm_at(p.x, p.z))
	if planet > 0:
		# A mini planet's rarity says how good its trees and rocks are.
		var rarity: int = Realms.planet_rarity(planet)
		top = Realms.PLANET_TIER[rarity]
		var best: float = Realms.PLANET_BEST[rarity] / 100.0
		if roll < 0.85 - best:
			return 1
		if roll < 0.85:
			return top
		return mini(1 + int((roll - 0.85) / 0.15 * top), top)
	if top >= Realms.FIRST_REGION:
		top = Realms.TIER[Realms.realm_of_region(top)]
	if roll < 0.4:
		return 1
	if roll < 0.85:
		return top
	return mini(1 + int((roll - 0.85) / 0.15 * top), top)


# --- Test hooks (command line only) -----------------------------------------

## The self-tests are in world_tests.gd, which is this script with the tests
## added. main.gd makes the world from that one when a test is asked for, and
## it answers this; an ordinary game does nothing here.
func _start_tests(_on: Dictionary, _shot_path: String, _delay: float, _look_at: int, _show_menu: bool) -> void:
	pass


## Whether the stand-in sidecar says this world has mini planets
## (--test-planets).
var test_planets_on := false


## The stand-in for the BOING sidecar that --test-boing uses (world_tests.gd).
func _test_sidecar(_method: String, _path: String, _body, done: Callable) -> void:
	done.call(0, null)


# Queue entries reserve nothing. Validate every step at the current position.
var batches := {}
var batch_time := 0.0


func _queue_status(peer: int) -> void:
	var lines := PackedStringArray()
	for job in batches.get(peer,[]):
		lines.append("%s × %d" % [Items.RECIPES[job[0]].item,job[1]])
	var status := "  •  ".join(lines)
	if _is_local(peer):
		hud.show_queue(status)
	else:
		cl_world_state.rpc_id(peer,{"queue_status":status})


func _step_batches(delta: float) -> void:
	if batches.is_empty():
		return
	batch_time += delta
	if batch_time < 0.65:
		return
	batch_time = 0.0
	for peer in batches.keys():
		var jobs: Array = batches[peer]
		var job: Array = jobs[0]
		var c = _char(peer)
		var pos = player_position(peer)
		var boosted: bool = c != null and Ascension.selected(c) == 5 and Ascension.active(c, age)
		for attempt in (2 if boosted else 1):
			if c == null or pos == null or c.health <= 0 or not _make_one(peer,c,pos,job[0],job[2]):
				jobs.clear()
				break
			job[1] -= 1
			if job[1] == 0:
				jobs.pop_front()
				break
		if jobs.is_empty():
			batches.erase(peer)
		if c != null:
			_queue_status(peer)


func _make_one(peer: int,c: Dictionary,pos: Vector3,arg: int,supply: bool) -> bool:
	var inv: Dictionary = c.inventory
	var recipe: Dictionary = Items.RECIPES[arg]
	var problem: String = craft_problem(recipe, inv, c["skills"], pos)
	if supply and problem == "Not enough materials":
		if homes.supply(peer,inv,recipe.cost):
			problem = ""
		else:
			problem = "Not enough materials in your bag and nearby personal chests"
	if problem != "":
		_notice(peer, problem)
		return false
	Items.pay(inv, recipe["cost"])
	# A new one is new; any worn ones carried stay as worn as they are.
	var makes: int = recipe.get("makes", 1)
	# Something carried can better what comes of it: coal at the
	# furnace, a flint for arrows. One is used up.
	# At their own great forge a civilization's people need no coal.
	if recipe["station"] == "furnace" and c["civ"] != 0 and forge_at(pos) == c["civ"]:
		makes = Balance.FORGE_BARS
	elif recipe.has("boost") and Items.has(inv, recipe["boost"][0]):
		inv[recipe["boost"][0]] = int(inv[recipe["boost"][0]]) - 1
		makes = recipe["boost"][1]
	_grant(peer, Gear.crafted(recipe["item"], c.skills), makes)
	var worth: float = 30.0 if recipe["once"] else (12.0 if recipe["station"] == "furnace" else 5.0)
	_xp(peer, recipe.get("skill", "Crafting"), recipe.get("xp", worth) * Skills.TIER_XP[recipe["tier"]])
	return true
