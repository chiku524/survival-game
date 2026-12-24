extends CharacterBody3D
## The local first-person player: movement, looking, building previews, and
## the fishing display. What the player carries and how healthy they are is
## decided by the server; this script shows it and asks the world for changes.

const Balance := preload("res://src/balance.gd")
const Mat := preload("res://src/materials.gd")
const Items := preload("res://src/items.gd")
const Skills := preload("res://src/skills.gd")
const StructureScript := preload("res://src/structure.gd")
const Sounds := preload("res://src/sounds.gd")
const Settings := preload("res://src/settings.gd")
const Gatherable := preload("res://src/resource_node.gd")
const Held := preload("res://src/held.gd")
const RaftScript := preload("res://src/raft.gd")
const RemotePlayerScript := preload("res://src/remote_player.gd")
const Realms := preload("res://src/realms.gd")

const WALK_SPEED := Balance.PLAYER_WALK_SPEED
const SPRINT_SPEED := Balance.PLAYER_SPRINT_SPEED
const SNEAK_SPEED := Balance.PLAYER_SNEAK_SPEED
const CAST_REACH := 14.0
## Letters a fish can make you press, and the time allowed.
const FISH_KEYS := "WASDQERF"
const FISH_BASE_SECONDS := Balance.FISH_BASE_SECONDS
const FISH_SECONDS_PER_KEY := Balance.FISH_SECONDS_PER_KEY

enum Fishing { NONE, WAITING, BITE }
const JUMP_VELOCITY := Balance.JUMP_VELOCITY
const GRAVITY := 18.0
const MOUSE_SENS := 0.0025
const REACH := Balance.REACH
const SPEAR_REACH := Balance.SPEAR_REACH
const AIM_REACH := 5.0
const BUILD_REACH := 7.0
const EYE_HEIGHT := 1.65
## Landing faster than this (about a 3.4 m drop) hurts.
const SAFE_FALL_SPEED := Balance.SAFE_FALL_SPEED
const NET_INTERVAL := 0.05
const SWING_INTERVAL := Balance.SWING_INTERVAL
const HAND_REST := Vector3(0.36, -0.33, -0.5)
## Tool head colours: stone, copper, iron, cobalt, star metal.
## Third person: how far behind, to the side of, and above the head the
## camera sits.
const THIRD_BACK := 3.2
const THIRD_SIDE := 0.55
const THIRD_UP := 0.3

var world
var terrain
var hud
var spawn_point := Vector3.ZERO
var capture_mouse := true

## Copies of what the server holds for this player.
var health := 100.0
var hunger := 100.0
var thirst := 100.0
var warmth := 100.0
var sheltered := false
var inventory := {}
## Uses left on worn tools and gear, by item name.
var wear := {}
var carried_weight := 0.0
## Skill name to total experience.
var skills := {}
## The skill that last earned experience, shown briefly by the HUD.
var xp_skill := ""
var xp_gain := 0
var xp_time := 0.0
## The region last announced on screen.
var region := 0
## The realm the player is on (see realms.gd): the island, a moon, or a mini planet.
var realm := 0
var region_timer := 0.0
## The market town the player is standing in, or "".
var town := ""
## Stamina only affects movement, so each game keeps its own.
var stamina := 100.0
## The dish that is helping for a while ("warm", "stamina", or ""),
## and the seconds of it left.
var meal := ""
var meal_left := 0.0

## Shown under the crosshair by the HUD.
var prompt := ""
var message := ""
var message_time := 0.0
## 1 right after being hurt, fading to 0; the HUD tints the screen with it.
var hurt_flash := 0.0

var camera: Camera3D
var bob_phase := 0.0
var bob_strength := 0.0
var step_count := 0
const Trails := preload("res://src/trails.gd")
var trails: Trails
var step_distance := 0.0
var step_side := -1.0
var net_timer := 0.0
var swing_timer := 0.0
## Seconds left of reeling from a blow, and how many blows have done it.
var stagger_timer := 0.0
const Techniques := preload("res://src/techniques.gd")
var mastery := {}
var outfit := {}
var focus_target: Node3D
var charge_start := -1
var art_ready_ms := 0
var practice := preload("res://src/practice.gd").new()
var down_left := 0.0
var move_direction := Vector3.ZERO
var dodge_direction := Vector3.ZERO
var dodge_left := 0.0
var dodge_cooldown := 0.0
var staggers := 0
var hand: Node3D
var hand_item := ""
## What the player has chosen to hold with the mouse wheel, or "" to let
## the game show and use whatever suits the job.
var held := ""
## Seen from behind the shoulder instead of through the eyes.
var third := false
## How far back the camera is now; it glides between the two views.
var cam_back := 0.0
## The player's own body, shown only in third person.
var figure: Node3D
## The light of a torch in the hand.
var torch: OmniLight3D
var sneaking := false
## Riding a raft: one is carried and the water here is deep.
var aboard := false
var raft: Node3D
## The siege engine whose shafts this player has, or -1.
var hauling := -1
## A ring on the ground where a catapult in hand would land its stone.
var landing: MeshInstance3D
## Holding the right mouse button: blows from the front do far less.
var blocking := false
var eye_drop := 0.0
## Set by a test to walk the player as if keys were held:
## {"move": Vector2, "sprint": bool, "jump": bool}.
var driven := {}

var fishing: int = Fishing.NONE
## Letters to press, in order, once a fish bites.
var fish_keys: Array = []
var fish_index := 0
var fish_timer := 0.0
var fish_limit := 1.0
## Fraction of the time left to land the fish.
var fish_progress := 0.0
var fish_clock := 0.0
var bobber: Node3D
var rod_tip: Node3D
var line: MeshInstance3D

## The piece being placed, or "" when not building.
var build_kind := ""
var build_turn := 0
var ghost: Node3D
var ghost_mat: StandardMaterial3D
var ghost_ok := false
var ghost_pos := Vector3.ZERO
var ghost_yaw := 0.0


func _ready() -> void:
	if DisplayServer.get_name() != "headless" and not world.dedicated:
		trails = Trails.new()
		add_child(trails)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	camera = Camera3D.new()
	camera.position.y = EYE_HEIGHT
	camera.near = 0.08
	camera.far = 4000.0
	add_child(camera)
	camera.current = true
	Mat.ink_lines(camera)

	hand = Node3D.new()
	hand.position = HAND_REST
	camera.add_child(hand)

	figure = RemotePlayerScript.new()
	add_child(figure)
	figure.setup(multiplayer.get_unique_id(), "", true)
	figure.visible = false
	third = third or Settings.third

	torch = OmniLight3D.new()
	torch.position = Vector3(0.5, 2.0, -0.8)
	torch.light_color = Color(1.0, 0.72, 0.42)
	torch.light_energy = 4.5
	torch.omni_range = 20.0
	torch.omni_attenuation = 1.3
	torch.visible = false
	add_child(torch)

	ghost_mat = StandardMaterial3D.new()
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if down_left > 0 and not (event is InputEventKey and event.physical_keycode == KEY_ESCAPE):
		return
	# A test plays by itself; a stray click on its window must not join in.
	if Settings.frozen or not world.atlas.local_trip.is_empty():
		return
	var captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if fishing != Fishing.NONE and _fishing_input(event, captured):
		return
	var charge_button: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE
	if charge_button and event.pressed:
		if captured:
			_begin_charge()
		return
	if (charge_button or (event is InputEventKey and event.physical_keycode == Settings.key("charge"))) and not event.pressed and charge_start >= 0:
		var elapsed := Time.get_ticks_msec() - charge_start
		_cancel_charge()
		if captured and elapsed >= 200 and elapsed <= 4000:
			_technique("heavy")
		return
	if event is InputEventMouseMotion and captured:
		rotate_y(-event.relative.x * MOUSE_SENS * Settings.sensitivity)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * MOUSE_SENS * Settings.sensitivity * (-1.0 if Settings.display["Invert look"] else 1.0), -1.5, 1.5)
	elif event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT and blocking:
			_block(false)
	elif event is InputEventMouseButton and event.pressed:
		if not captured:
			# A click on the world closes whatever is open; the wheel does not.
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
				return
			hud.close_menu()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_primary()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if build_kind != "":
				stop_building()
			else:
				_block(true)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if build_kind != "":
				_cycle_piece(-1)
			else:
				cycle_held(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if build_kind != "":
				_cycle_piece(1)
			else:
				cycle_held(1)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			if hud.menu_open:
				hud.toggle_menu()
			elif build_kind != "":
				stop_building()
			else:
				hud.open_panel(hud.pause_panel)
				return
		# The number keys, unless the player has given one to something else.
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < Settings.quick.size() and Settings.action_for(event.physical_keycode) == "":
			if hud.pack_panel.visible:
				hud.pack_key(number)
			elif captured:
				use_quick(number)
			return
		match Settings.action_for(event.physical_keycode):
			"menu":
				hud.toggle_menu()
			"paths":
				if hud.paths.panel.visible:
					hud.toggle_menu()
				else:
					hud.paths.open()
			"practice":
				if captured:
					practice.toggle(self)
			"signature":
				if captured:
					world.request("ascend", ["cast", 0])
			"journal":
				if hud.journal.panel != null and hud.journal.panel.visible:
					hud.toggle_menu()
				else:
					hud.journal.open()
			"inventory":
				hud.toggle_pack()
			"use":
				if captured:
					var action: Array = world.atlas.focus(self)
					if not action.is_empty():
						world.request("expedition", action)
					else:
						_interact()
			"eat":
				if captured:
					_eat()
			"focus":
				if captured:
					_toggle_focus()
			"charge":
				if captured:
					_begin_charge()
			"dodge":
				if captured and dodge_cooldown <= 0.0 and not blocking and not aboard and fishing == Fishing.NONE:
					world.request("dodge")
			"bandage":
				if captured:
					_bandage()
			"turn":
				build_turn += 1
				# Not building, the same key locks the door aimed at.
				var aimed: Dictionary = _aim(AIM_REACH) if captured and build_kind == "" else {}
				if not aimed.is_empty() and aimed["collider"].has_method("structure_kind") and aimed["collider"].structure_kind() in StructureScript.DOORS:
					world.request("door_lock", aimed["collider"].id)
				elif not aimed.is_empty() and aimed["collider"].has_method("structure_kind") and aimed["collider"].structure_kind() == "chest":
					world.request("door_lock", aimed["collider"].id)
			"take_apart":
				if captured:
					_demolish()
			"mend":
				var worn: Dictionary = _aim(AIM_REACH) if captured and build_kind == "" else {}
				if captured and build_kind == "" and Input.is_key_pressed(KEY_SHIFT):
					# With Shift, everything weathered round about.
					world.request("mend_all")
				elif not worn.is_empty() and worn["collider"].has_method("structure_kind"):
					world.request("mend", worn["collider"].id)
			"trade":
				if captured:
					world.request("trade_ask")
			"shoot":
				if captured:
					if Items.ITEMS.get(held, {}).has("art"):
						_technique("art")
					else:
						_shoot()
			"history":
				if hud.civ.annals_panel.visible:
					hud.toggle_menu()
				elif captured:
					# Opened with what is known, and filled when the server answers.
					hud.civ.toggle_annals()
					world.request("civ_look")
			"civ":
				if hud.civ.panel.visible:
					hud.toggle_menu()
				elif captured:
					world.request("civ_open")
			"map":
				# Not while the name of a marker is being typed.
				if get_viewport().gui_get_focus_owner() is LineEdit:
					pass
				elif captured or hud.civ.map_panel.visible:
					hud.civ.toggle_map()
			"friends":
				# Not while a name is being typed into its box.
				if get_viewport().gui_get_focus_owner() is LineEdit:
					pass
				elif hud.social.panel.visible:
					hud.toggle_menu()
				elif captured:
					world.request("social_open")
			"view":
				if captured:
					third = not third
					Settings.third = third
					Settings.save_file()
					show_message("Third person" if third else "First person")
			"chat":
				if captured:
					hud.open_chat()
			"mute":
				if captured:
					var off: bool = not AudioServer.is_bus_mute(0)
					AudioServer.set_bus_mute(0, off)
					show_message("Sound off" if off else "Sound on")


func _physics_process(delta: float) -> void:
	if down_left > 0:
		down_left = maxf(0.01, down_left - delta)
		hud.reticle.queue_redraw()
		return
	if practice.target != null:
		practice.update(self)
	if not world.atlas.local_trip.is_empty():
		world.atlas.ride_frame(delta)
		return
	if focus_target != null or charge_start >= 0:
		_update_combat(delta)
	var input := Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if Settings.down("forward"):
			input.y -= 1.0
		if Settings.down("back"):
			input.y += 1.0
		if Settings.down("left"):
			input.x -= 1.0
		if Settings.down("right"):
			input.x += 1.0
	input = input.normalized()
	if Settings.pad >= 0 and Settings.display.Gamepad and not Settings.frozen and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var left := Settings.stick(Settings.pad,JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
		if left != Vector2.ZERO:
			input = left.normalized()
		var look := Settings.stick(Settings.pad,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y) * delta * 2.8 * Settings.sensitivity
		rotate_y(-look.x)
		camera.rotation.x = clampf(camera.rotation.x - look.y * (-1 if Settings.display["Invert look"] else 1),-1.5,1.5)
	if not driven.is_empty():
		input = driven["move"]
	if fishing != Fishing.NONE:
		input = Vector2.ZERO

	var dive: bool = world.atlas.local_area == "wreck"
	var depth: float = terrain.water_level - global_position.y if world.atlas.local_area.is_empty() else (1.0 if dive else 0.0)
	var wading: bool = depth > 0.5
	var floating: bool = depth > 1.4
	var was_on_floor: bool = is_on_floor()
	# With a raft carried, deep water is ridden over and not swum.
	var rode: bool = aboard
	aboard = world.atlas.local_area.is_empty() and count("Raft") > 0 and RaftScript.floats(terrain, global_position, aboard)
	if aboard:
		wading = false
		floating = false
	if aboard != rode and not world.testing:
		show_message("You push off on your raft" if aboard else "You haul your raft ashore")

	sneaking = Settings.down("sneak") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var sprinting: bool = (Settings.down("sprint") or driven.get("sprint", false)) and stamina > 0.0 and input != Vector2.ZERO and not wading and not aboard and not sneaking and not blocking and hauling < 0
	var speed: float = SPRINT_SPEED if sprinting else WALK_SPEED
	if blocking:
		speed *= 0.5
		figure.guard()
	if stagger_timer > 0.0:
		speed *= Balance.STAGGER_SLOW
	hand.rotation.z = lerp_angle(hand.rotation.z, 1.0 if blocking else 0.0, 14.0 * delta)
	if sneaking:
		speed = SNEAK_SPEED
	if wading:
		speed *= 0.55
	if aboard:
		# The raft bears the load, and goes at its own pace.
		speed = Balance.RAFT_SPEED * (0.5 if blocking else 1.0)
	if hauling >= 0:
		speed = minf(speed, Balance.ENGINE_SPEED)

	# Ease in and out of movement instead of snapping to full speed.
	var dir: Vector3 = transform.basis * Vector3(input.x, 0.0, input.y)
	move_direction = dir
	var accel: float = 40.0 if was_on_floor or floating else 9.0
	if aboard:
		accel = 5.0
	var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2(dir.x, dir.z) * speed, accel * delta)
	if dodge_left > 0.12 and dodge_direction != Vector3.ZERO and not wading and not aboard and hauling < 0:
		flat = Vector2(dodge_direction.x, dodge_direction.z) * SPRINT_SPEED
	velocity.x = flat.x
	velocity.z = flat.y

	if dive:
		var rise: bool = Settings.down("jump") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		velocity.y = 2.4 if rise else (-2.4 if sneaking else 0.0)
		if global_position.y >= -29.0 and velocity.y > 0:
			velocity.y = 0.0
	elif aboard:
		velocity.y = (terrain.water_level + RaftScript.DECK - global_position.y) * 8.0
	elif floating:
		# Bob at the surface instead of walking along the sea floor.
		velocity.y = move_toward(velocity.y, 1.5, 30.0 * delta)
	elif not was_on_floor:
		velocity.y -= GRAVITY * delta
	elif ((Settings.down("jump") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED) or driven.get("jump", false)) and fishing == Fishing.NONE:
		velocity.y = JUMP_VELOCITY

	var fall_speed: float = -velocity.y
	# The ground is made a piece at a time; be sure of the piece underfoot.
	terrain.stand_on(global_position)
	var before_step := global_position
	move_and_slide()
	if trails != null and not aboard and not dive and Settings.effect("trails"):
		_track_steps(before_step, not was_on_floor and is_on_floor() and fall_speed > 3.0, fall_speed)
	figure.motion = "swim" if dive or (floating and not aboard) else ""
	# Reuse the character's contact plane. No extra raycasts or body movement.
	figure.slope = -get_floor_normal().dot(global_basis.x) / maxf(0.5, get_floor_normal().y) if is_on_floor() else 0.0
	figure.landing = maxf(0.0, figure.landing - delta * 3.5) if not third else figure.landing
	if is_on_floor() and not was_on_floor and fall_speed > 3.0:
		figure.landing = 1.0 if not wading else 0.0
		_footstep(-8.0)
	if is_on_floor() and not was_on_floor and fall_speed > SAFE_FALL_SPEED and not wading:
		Sounds.play(self, "hit", -4.0)
		# The server works out what a fall costs; only its own game tells it.
		if world.is_host:
			world.request("fall", fall_speed)
		hurt_flash = 1.0
		show_message("That fall hurt")

	_keep_in_bounds()
	if aboard and raft == null:
		raft = RaftScript.new()
		add_child(raft)
	if raft != null:
		raft.ride(aboard, global_position, rotation.y, terrain.water_level, delta)
	_update_camera(delta, flat.length(), sprinting)
	_update_needs(delta, sprinting)
	_update_ghost()
	_update_fishing(delta)
	_update_prompt()
	_update_landing()

	swing_timer = maxf(swing_timer - delta, 0.0)
	stagger_timer = maxf(stagger_timer - delta, 0.0)
	xp_time = maxf(xp_time - delta, 0.0)
	region_timer -= delta
	if region_timer <= 0.0:
		region_timer = 0.5
		var now: int = terrain.region_at(global_position.x, global_position.z)
		var realm_now: int = terrain.realm_at(global_position.x, global_position.z)
		if (now != region or realm_now != realm) and world.vault_at(global_position) == null:
			if region != 0:
				if Realms.is_planet(realm_now):
					show_message("You are on %s" % Realms.planet_words(Realms.planet_of(realm_now)))
				else:
					show_message("You enter the %s" % terrain.REGION_NAME[now])
			region = now
			realm = realm_now
		var here: String = world.town_at(global_position)
		if here != town and here != "":
			show_message("You enter %s. Nothing can hurt you here" % here)
		town = here
	hurt_flash = maxf(hurt_flash - delta * 1.8, 0.0)
	if message_time > 0.0:
		message_time -= delta
		if message_time <= 0.0:
			message = ""

	net_timer -= delta
	if net_timer <= 0.0:
		net_timer = NET_INTERVAL
		world.send_player_state(global_position, rotation.y)


# --- Inventory and crafting -------------------------------------------------

func count(item: String) -> int:
	return int(inventory.get(item, 0))


## The server's word on the meal that is helping, or "" when it has worn off.
func set_meal(kind: String, seconds: float) -> void:
	meal = kind
	meal_left = seconds


## How worn something is, from 1 (new) down to 0. Things that do not wear
## are always 1.
func condition(item: String) -> float:
	var most: int = Items.max_uses(item)
	return 1.0 if most == 0 else float(wear.get(item, most)) / most


## The server's word on what this player carries. `gained` lists anything
## just picked up, to show on screen.
func set_inventory(items: Dictionary, gained: Dictionary, uses: Dictionary = {}) -> void:
	inventory = items
	wear = uses
	carried_weight = Items.weight(items)
	for item in gained:
		var text: String = "+%d %s" % [gained[item], item]
		# Several things picked up at once share one line.
		if message_time > 1.9 and message.begins_with("+"):
			text = message + ",  " + text
		show_message(text)
	_fill_quick()
	_update_hand()
	if hud != null and hud.menu_open:
		hud.refresh_menu()


func set_needs(new_health: float, new_hunger: float, new_thirst: float, new_warmth: float, under_roof: bool, new_stamina: float = -1.0) -> void:
	health = new_health
	hunger = new_hunger
	thirst = new_thirst
	warmth = new_warmth
	sheltered = under_roof
	# The server keeps the stamina that fighting spends.
	if new_stamina >= 0.0:
		stamina = new_stamina


## The server's word on experience just earned.
func xp_gained(skill: String, total: int, gained: int) -> void:
	var before: int = Skills.level(total - gained)
	skills[skill] = total
	# Gains in quick succession add up on screen.
	xp_gain = gained + (xp_gain if xp_skill == skill and xp_time > 0.0 else 0)
	xp_skill = skill
	xp_time = 3.0
	var now: int = Skills.level(total)
	if now > before:
		Sounds.play(self, "level_up", -6.0, 1.0, 0.0)
		show_message("%s is now level %d" % [skill, now])
	if hud != null and hud.menu_open:
		hud.refresh_menu()


func show_message(text: String, seconds: float = 2.0) -> void:
	message = text
	message_time = seconds


## Ask the server to craft something, or to mend it if it is owned and worn.
## Returns false if it clearly cannot be done.
func craft(recipe_index: int) -> bool:
	var recipe: Dictionary = Items.RECIPES[recipe_index]
	var problem: String = world.craft_problem(recipe, inventory, skills, global_position)
	if problem == "Owned" and world.repair_problem(world.Gear.product_recipe(recipe, skills), inventory, wear, global_position) == "":
		Sounds.play(self, "craft", -8.0)
		world.request("repair", recipe_index)
		return true
	if problem != "":
		return false
	Sounds.play(self, "craft", -8.0)
	world.request("craft", recipe_index)
	return true


func attack_damage() -> float:
	return Items.striking_info(inventory, held)["damage"]


## Called by the world when something hurts this player.
func hurt(text: String, blocked: bool = false, stagger: bool = false) -> void:
	if stagger:
		# No striking back for a moment, and slow on the feet.
		stagger_timer = Balance.STAGGER_SECONDS
		swing_timer = maxf(swing_timer, Balance.STAGGER_SECONDS)
		staggers += 1
	hurt_flash = 0.4 if blocked else 1.0
	Sounds.play(self, "hit" if blocked else "bite", -3.0)
	show_message(text + ("  (blocked)" if blocked else ""))


func _block(on: bool) -> void:
	blocking = on
	if not on and figure != null:
		figure.guard_time = 0.0
	world.request("block", on)


## Q: loose an arrow the way you are looking, or throw the spear in hand.
## With both a bow and a spear, the spear is thrown only if it was chosen
## with the wheel.
func _shoot() -> void:
	var spear: bool = hand_item != "" and Items.ITEMS.get(hand_item, {}).get("tool", "") == "spear"
	if spear and (held == hand_item or count("Bow") == 0 or count("Arrow") == 0):
		if swing_timer <= 0.0 and not blocking:
			_swing()
			swing_timer = Balance.THROW_SECONDS
			world.request("throw", _loose_dir(Balance.THROW_RANGE))
	elif count("Bow") == 0 or count("Arrow") == 0:
		show_message("You need a bow and arrows (Tab to craft them)")
	elif swing_timer <= 0.0 and not blocking:
		_swing()
		swing_timer = 0.9
		world.request("shoot", _loose_dir(45.0))


## Which way to loose something. It leaves from the chest, not from the
## camera, so it is sent at whatever the crosshair is on.
func _loose_dir(reach: float) -> Vector3:
	var dir: Vector3 = -camera.global_transform.basis.z
	var chest: Vector3 = global_position + Vector3(0.0, 1.55, 0.0)
	var hit: Dictionary = _aim(reach)
	var mark: Vector3 = hit["position"] if not hit.is_empty() else _eye() + dir * reach
	if chest.distance_to(mark) > 2.5:
		dir = (mark - chest).normalized()
	return dir


# --- Looking and acting -----------------------------------------------------

func look_at_point(point: Vector3) -> void:
	var to: Vector3 = point - (global_position + camera.position)
	if third:
		to = point - (global_position + Vector3(0.0, EYE_HEIGHT, 0.0))
	rotation.y = atan2(-to.x, -to.z)
	camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


## Which way the player faces, as a compass point. North is away from the
## starting shore, towards the richer regions.
func heading() -> String:
	var points := ["N", "NW", "W", "SW", "S", "SE", "E", "NE"]
	return points[posmod(roundi(rotation.y / (TAU / 8.0)), 8)]


## Where aiming starts. Through the eyes that is the camera; in third person
## it is the point on the line of sight level with the head, so that reach
## is measured from the player and nothing behind them is aimed at.
func _eye() -> Vector3:
	var dir: Vector3 = -camera.global_transform.basis.z
	var head: Vector3 = global_position + Vector3(0.0, EYE_HEIGHT - eye_drop, 0.0)
	return camera.global_position + dir * maxf((head - camera.global_position).dot(dir), 0.0)


## What the crosshair is on, up to `reach` metres away. Empty if nothing.
func _aim(reach: float) -> Dictionary:
	var from: Vector3 = _eye()
	var to: Vector3 = from - camera.global_transform.basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		hit["distance"] = from.distance_to(hit["position"])
	return hit


func _weapon_reach() -> float:
	return Items.striking_info(inventory, held)["reach"]


func _update_prompt() -> void:
	if build_kind != "":
		var piece: Dictionary = StructureScript.PIECES[build_kind]
		prompt = "%s  (%s)\n[Click] place   [R] turn   [Wheel] change piece   [Right click] stop" % [piece["name"], Items.cost_text(piece["cost"])]
		return
	if hauling >= 0 and world.structures.has(hauling):
		if world.structures[hauling].kind == "ram":
			prompt = "Battering ram\n[Click] Strike what is in front of it   [E] Let go"
		else:
			prompt = "Catapult: it will throw %d m, to the ring. Look higher to throw further\n[Click] Throw %d stone   [E] Let go" % [roundi(throw_reach()), Balance.CATAPULT_STONE]
		return
	if fishing == Fishing.WAITING:
		prompt = "Waiting for a bite...\n[Esc] or move to reel in"
		return
	if fishing == Fishing.BITE:
		prompt = ""
		return
	prompt = ""
	var expedition: Array = world.atlas.focus(self)
	if not expedition.is_empty():
		prompt = world.atlas.hint(expedition)
		return
	if world.events.aimed(self):
		prompt = ("[Click] " if world.events.fight() else "[E] ") + world.events.hint()
		if world.events.warning:
			prompt += "\nDodge or move 6 m away!"
		return
	var hit: Dictionary = _aim(AIM_REACH)
	if not hit.is_empty():
		var obj: Object = hit["collider"]
		var dist: float = hit["distance"]
		if obj.has_meta("peer"):
			prompt = "%s\n[Click] Attack   [T] Trade" % world.player_names.get(obj.get_meta("peer"), "Player")
			return
		if obj.has_method("creature_name"):
			if not obj.is_alive():
				if dist <= REACH + 1.5:
					prompt = "Dead %s\n[E] Skin it for its hide" % obj.creature_name().to_lower()
				return
			if obj.owner_id == multiplayer.get_unique_id():
				prompt = "Your %s\n[E] Tell it to %s" % [obj.creature_name().to_lower(), "follow" if obj.staying else "stay"]
			elif obj.is_tame():
				prompt = obj.label.text
				if world.pet_is_foe(obj) and dist <= _weapon_reach() + 1.0:
					prompt += "   %d / %d\n[Click] Attack" % [ceili(obj.health), int(obj.max_health())]
			elif dist <= _weapon_reach() + 1.0:
				prompt = "%s   %d / %d\n[Click] Attack" % [obj.creature_name(), ceili(obj.health), int(obj.max_health())]
				var food: String = _food_for(obj)
				if food != "":
					prompt += "   [E] Feed %s" % food.to_lower()
			return
		if obj.has_method("structure_kind"):
			var text: String = obj.prompt_text()
			var land: Dictionary = world.claim_at(obj.global_position)
			var engine: bool = obj.structure_kind() in StructureScript.ENGINES
			var mine: bool = (obj.civ == 0 or obj.civ == world.my_civ()) if engine else (land.is_empty() or land["id"] == world.my_civ())
			prompt = (text + "\n" if text != "" else "") + ("[X] Take apart" if mine else ("[X] Break it, in a war" if engine else "%s   [X] Break it down, in a war" % land["name"]))
			var today: int = world.cal_day()
			var whole: float = minf(obj.health, obj.sound(today))
			if whole < obj.max_health():
				prompt += "   (%d%% sound)" % ceili(whole / obj.max_health() * 100.0)
			var into: String = StructureScript.REBUILT.get(obj.structure_kind(), "")
			if obj.weathered(today) >= Balance.WEATHER_MEND_FROM:
				prompt += "\n[B] Mend the weathering (%s)   with Shift, all within %d m" % [Items.cost_text(obj.mend_cost(today)), int(Balance.MEND_ALL_REACH)]
			elif into != "" and mine and Skills.level_of(skills, "Building") >= StructureScript.level_for(into):
				prompt += "\n[B] Rebuild as %s %s (%s)" % ["an" if into == "irondoor" else "a", StructureScript.PIECES[into]["name"].to_lower(), Items.cost_text(StructureScript.PIECES[into]["cost"])]
			return
		if obj.has_method("prompt_text") and dist <= REACH and obj.prompt_text() != "":
			prompt = obj.prompt_text()
			return
	if _cast_point() != null:
		prompt = "[E] Cast your line"
	elif _near_water():
		prompt = "[E] Drink" + (" and fill your waterskin" if count("Waterskin") > 0 else "")
	elif count("Full Waterskin") > 0 and thirst < 70.0:
		prompt = "[E] Drink from your waterskin"


## Left click: place, attack, or gather.
func _can_technique() -> bool:
	return not blocking and not aboard and hauling < 0 and fishing == Fishing.NONE and swing_timer <= 0.0 and build_kind == "" and health > 0.0


func _begin_charge() -> void:
	if _can_technique() and charge_start < 0 and Items.striking(inventory, held) != "":
		charge_start = Time.get_ticks_msec()
		world.request("charge")


func _cancel_charge() -> void:
	charge_start = -1
	figure.wind_time = 0.0
	figure.charging = false
	hand.rotation.x = 0.0
	hud.reticle.queue_redraw()


func _toggle_focus() -> void:
	if focus_target != null:
		focus_target = null
		hud.reticle.queue_redraw()
		return
	var hit := _aim(48.0)
	var obj = hit.get("collider")
	if obj != null and obj.has_method("creature_name") and obj.is_alive() and not obj.is_tame():
		focus_target = obj
	else:
		show_message("Aim at a wild creature to lock on")


func _update_combat(delta: float) -> void:
	if charge_start >= 0:
		if not _can_technique() or hud.menu_open or Time.get_ticks_msec() - charge_start > 4000:
			_cancel_charge()
		else:
			figure.wind(0.08)
			figure.charging = true
			hand.rotation.x = lerpf(hand.rotation.x, 0.92, minf(1.0, 7.0 * delta))
	if is_instance_valid(focus_target):
		if hud.menu_open or not focus_target.is_alive() or focus_target.is_tame() or global_position.distance_to(focus_target.global_position) > 48.0 or focus_target.lost:
			focus_target = null
		else:
			var look: Vector3 = Techniques.aim_point(focus_target) - _eye()
			var follow := 1.0 - exp(-14.0 * delta)
			rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), follow)
			camera.rotation.x = lerpf(camera.rotation.x, atan2(look.y, Vector2(look.x, look.z).length()), follow)
	hud.reticle.queue_redraw()


func _technique(move: String) -> void:
	if not _can_technique() or charge_start >= 0:
		return
	var cooldown := art_ready_ms - Time.get_ticks_msec()
	if move == "art" and cooldown > 0:
		show_message("Ability ready in %d s" % ceili(cooldown / 1000.0))
		return
	var reach := _weapon_reach() + 0.8
	if move == "leap":
		reach += 1.25
	elif Items.discipline(held) == "Longbow":
		reach = 48.0
	elif Items.discipline(held) == "Arcane Staff":
		reach = 26.0
	elif Items.discipline(held) == "Chainblade" and move == "art":
		reach = 11.0
	var hit := _aim(reach)
	var obj = hit.get("collider")
	if obj == null or not obj.has_method("creature_name") or not obj.is_alive() or obj.is_tame():
		show_message("Aim at a wild creature in reach")
		return
	world.request("technique", [obj.index, move, hit.position])
	swing_timer = Items.swing_seconds(Items.striking_info(inventory, held))
	_show_swing()


func _primary() -> void:
	if charge_start >= 0:
		return
	if build_kind != "":
		_place()
		return
	if hauling >= 0:
		# With the shafts in hand a click works the engine.
		if swing_timer <= 0.0:
			swing_timer = 0.4
			world.request("engine_use", throw_reach())
		return
	if world.events.aimed(self):
		# A click must never fall through to a caravan purchase.
		if not world.events.fight():
			return
		if swing_timer <= 0.0 and not blocking:
			_swing()
			swing_timer = Items.swing_seconds(Items.striking_info(inventory, held))
			world.request("island", world.events.action())
		return
	if practice.target != null and practice.hit(self):
		return
	if not is_on_floor() and _can_technique():
		var melee := Items.striking(inventory, held)
		if melee != "" and Items.discipline(melee) not in ["Longbow", "Arcane Staff"] and global_position.y > terrain.height_at(global_position.x, global_position.z) + 0.5:
			var victim = _aim(_weapon_reach() + 2.05).get("collider")
			if victim != null and victim.has_method("creature_name") and victim.is_alive() and not victim.is_tame():
				_technique("leap")
				return
	var hit: Dictionary = _aim(AIM_REACH)
	if Items.ITEMS.get(held, {}).has("art") and (hit.is_empty() or (hit.collider.has_method("creature_name") and hit.collider.is_alive() and not hit.collider.is_tame())):
		_technique("light")
		return
	# With the bow in hand a click looses an arrow, unless it is aimed at
	# something to gather or use.
	if held == "Bow" and (hit.is_empty() or hit["collider"].has_meta("peer") or (hit["collider"].has_method("creature_name") and hit["collider"].is_alive() and (not hit["collider"].is_tame() or world.pet_is_foe(hit["collider"])))):
		_shoot()
		return
	if not hit.is_empty() and hit["collider"].has_meta("peer"):
		if swing_timer <= 0.0 and not blocking:
			var with: Dictionary = Items.striking_info(inventory, held)
			swing_timer = Items.swing_seconds(with)
			world.request("hit", hit["collider"].get_meta("peer"))
			_wind_up(Items.windup_seconds(with))
		return
	if not hit.is_empty() and hit["collider"].has_method("creature_name") and hit["collider"].is_alive():
		if swing_timer > 0.0 or blocking:
			return
		_swing()
		swing_timer = Items.swing_seconds(Items.striking_info(inventory, held))
		if hit["distance"] <= _weapon_reach() and (not hit["collider"].is_tame() or world.pet_is_foe(hit["collider"])):
			world.request_attack(hit["collider"].index)
		return
	_interact()


## E: gather, cook, set a bed, or drink.
func _interact() -> void:
	if hauling >= 0:
		world.request("haul", hauling)
		return
	if not world.events.fight() and world.events.aimed(self):
		world.request("island", world.events.action())
		return
	var hit: Dictionary = _aim(AIM_REACH)
	if not hit.is_empty():
		var obj: Object = hit["collider"]
		if obj.has_method("creature_name"):
			_interact_creature(obj, hit["distance"])
			return
		if obj.has_method("speak"):
			if hit["distance"] <= REACH + 1.0:
				var line: String = obj.speak()
				show_message(line, 6.0)
				hud.chat_add(0, obj.folk_name(), line)
			return
		if obj.has_method("town_service"):
			if hit["distance"] <= REACH + 1.0:
				world.request({"exchange": "exchange_open", "bank": "chest_open", "board": "board_open", "smith": "smith_open", "carter": "carter_open"}[obj.town_service()], -1)
			return
		if obj.has_method("bag_id"):
			if hit["distance"] <= REACH + 1.0:
				world.request("loot", obj.bag_id())
			return
		if obj.has_method("waystone_realm"):
			if hit["distance"] <= REACH + 1.5:
				world.request("waystone", obj.waystone_realm())
			return
		if obj.has_method("vault_action"):
			var action: Array = obj.vault_action()
			if action[1] == "strike":
				if swing_timer <= 0.0 and not blocking and hit["distance"] <= _weapon_reach():
					_swing()
					swing_timer = Items.swing_seconds(Items.striking_info(inventory, held))
					world.request("vault", action)
			elif hit["distance"] <= REACH:
				world.request("vault", action)
			return
		if obj.has_method("place_cache"):
			if hit["distance"] <= REACH + 1.0:
				if obj.place.searched and obj.place.moonfall:
					world.request("moonfall", obj.place.title)
				elif obj.place.searched:
					world.show_note(obj.place.title, "")
				else:
					world.request("search", obj.place.title)
			return
		if obj.has_method("structure_kind"):
			if obj.structure_kind() in StructureScript.HOMES:
				world.request("homestead",[obj.id,"open"])
				return
			match obj.structure_kind():
				"campfire":
					if obj.lit:
						_cook()
					else:
						world.request("light", obj.id)
					return
				"chest", "guildhall":
					world.request("chest_open", obj.id)
					return
				"bed":
					world.request("bed", obj.id)
					return
				"sign":
					if hit["distance"] <= REACH + 1.0:
						hud.open_sign(obj.id, obj.text)
					return
				"townhall":
					world.request("civ_open")
					return
				"skiff":
					world.request("skiff_open", obj.id)
					return
				"door", "irondoor":
					if hit["distance"] <= REACH + 1.0:
						world.request("door", obj.id)
					return
				"gate":
					if hit["distance"] <= REACH + 2.5:
						world.request("door", obj.id)
					return
				"rampartsite", "gatesite", "forgesite", "guildsite":
					if hit["distance"] <= REACH + 2.5:
						world.request("work_give", obj.id)
					return
				"ram", "catapult":
					if hit["distance"] <= REACH + 2.5:
						world.request("haul", obj.id)
					return
				"plot":
					if hit["distance"] <= REACH + 1.0:
						Sounds.play(self, "rustle", -9.0)
						world.request("plot", obj.id)
					return
		elif obj.has_method("prompt_text") and not obj.has_method("creature_name"):
			if hit["distance"] <= REACH and obj.prompt_text() != "" and swing_timer <= 0.0:
				var gesture := ""
				if obj is Gatherable:
					gesture = ["axe", "pick", "pluck"][obj.kind]
				_swing(gesture)
				world.request_harvest(obj.id)
			return
	var cast = _cast_point()
	if cast != null:
		start_fishing(cast)
		world.request("cast", cast)
	elif _near_water() or (count("Full Waterskin") > 0 and thirst < 95.0):
		Sounds.play(self, "drink", -8.0)
		world.request("drink")


## Show where the stone of a catapult in hand would come down.
func _update_landing() -> void:
	var engine = world.structures.get(hauling) if hauling >= 0 else null
	var on: bool = engine != null and engine.kind == "catapult"
	if landing == null:
		if not on:
			return
		landing = MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = Balance.CATAPULT_BURST - 0.12
		ring.outer_radius = Balance.CATAPULT_BURST
		landing.mesh = ring
		landing.material_override = Mat.glowing(Color(1.0, 0.75, 0.25), 1.6)
		landing.top_level = true
		landing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(landing)
	landing.visible = on
	if on:
		var at: Vector3 = engine.position + Vector3(-sin(engine.rotation.y), 0.0, -cos(engine.rotation.y)) * throw_reach()
		landing.global_position = Vector3(at.x, maxf(terrain.height_at(at.x, at.z), terrain.water_level) + 0.15, at.z)


## How far a catapult in hand would throw: further the higher the view.
func throw_reach() -> float:
	return lerpf(Balance.CATAPULT_NEAR, Balance.CATAPULT_FAR, clampf((camera.rotation.x + 0.15) / 0.75, 0.0, 1.0))


## The first thing carried that this animal will eat, or "".
func _food_for(creature: Object) -> String:
	for item in creature.diet():
		if count(item) > 0:
			return item
	return ""


## E on an animal: feed a wild one to tame it, or tell your own to stay/follow.
func _interact_creature(creature: Object, distance: float) -> void:
	if not creature.is_alive():
		if distance <= REACH + 1.5:
			Sounds.play(self, "rustle", -8.0)
			world.request("skin", creature.index)
	elif creature.owner_id == multiplayer.get_unique_id():
		world.request_command(creature.index)
	elif creature.is_tame() or distance > _weapon_reach() + 1.0:
		pass
	else:
		var food: String = _food_for(creature)
		if food == "":
			if creature.diet().is_empty():
				show_message("%s will not eat from a hand" % (creature.creature_name() if creature.kind in creature.GREAT else "A " + creature.creature_name().to_lower()))
			else:
				show_message("%s eat %s" % [creature.creature_name() + ("" if creature.kind in [creature.Kind.DEER, creature.Kind.ELK] else "s"), " or ".join(creature.diet()).to_lower()])
		else:
			world.request_feed(creature.index)
			Sounds.play(self, "eat", -12.0)


func _near_water() -> bool:
	return global_position.y < terrain.water_level + 0.5


func _cook() -> void:
	if Items.has_raw(inventory):
		Sounds.play(self, "sizzle", -8.0)
	world.request("cook")


func _eat() -> void:
	if Items.best_food(inventory) != "":
		Sounds.play(self, "eat", -8.0)
	world.request("eat")


func _bandage() -> void:
	if Items.best_heal(inventory, 100.0 - health) != "" and health < 100.0:
		Sounds.play(self, "rustle", -10.0)
	world.request("bandage")


# --- Building ---------------------------------------------------------------

var ghost_why := ""


func start_building(kind: String) -> void:
	stop_building()
	build_kind = kind
	ghost = StructureScript.new()
	ghost.setup(kind, ghost_mat)
	world.add_child(ghost)
	_update_ghost()


func stop_building() -> void:
	build_kind = ""
	if ghost != null:
		ghost.queue_free()
		ghost = null


func _cycle_piece(step: int) -> void:
	# The wheel passes over pieces the Building skill has not opened yet.
	var order: Array = StructureScript.ORDER
	var at: int = order.find(build_kind)
	for tries in order.size():
		at = posmod(at + step, order.size())
		if Skills.level_of(skills, "Building") >= StructureScript.level_for(order[at]):
			break
	start_building(order[at])


func _update_ghost() -> void:
	if build_kind == "":
		return
	var hit: Dictionary = _aim(BUILD_REACH)
	var forward: Vector3 = -camera.global_transform.basis.z
	var point: Vector3 = _eye() + forward * 5.0
	var normal := Vector3.UP
	if not hit.is_empty():
		point = hit["position"]
		normal = hit["normal"]
	var snap: Dictionary = world.snap_piece(build_kind, point, forward, not hit.is_empty(), normal, rotation.y, build_turn)
	ghost_pos = snap["pos"]
	ghost_yaw = snap["yaw"]
	ghost_why = snap["why"]
	ghost_ok = snap["ok"] and Items.can_afford(inventory, StructureScript.PIECES[build_kind]["cost"])
	ghost.global_position = ghost_pos
	ghost.rotation.y = ghost_yaw
	ghost_mat.albedo_color = Color(0.45, 1.0, 0.5, 0.5) if ghost_ok else Color(1.0, 0.3, 0.25, 0.45)


func _place() -> void:
	var cost: Dictionary = StructureScript.PIECES[build_kind]["cost"]
	if not Items.can_afford(inventory, cost):
		show_message("Not enough materials: needs %s" % Items.cost_text(cost))
	elif not ghost_ok:
		show_message(ghost_why if ghost_why != "" else "Can't build there")
	else:
		build_piece(build_kind, ghost_pos, ghost_yaw)


## Ask the server to put a piece in the world; it takes the materials.
func build_piece(kind: String, pos: Vector3, yaw: float) -> void:
	world.request_place(kind, pos, yaw)


func _demolish() -> void:
	var hit: Dictionary = _aim(AIM_REACH)
	if not hit.is_empty() and hit["collider"].has_method("structure_kind"):
		world.request_remove(hit["collider"].id)


# --- Held tool --------------------------------------------------------------

## The mouse wheel: hold the next or the last thing carried. One stop on the
## way round is "whatever suits", which is how the game starts out.
func cycle_held(step: int) -> void:
	var choices: Array = [""] + Items.holdable(inventory)
	if choices.size() == 1:
		show_message("You have nothing to hold yet")
		return
	hold(choices[posmod(choices.find(held) + step, choices.size())])


## Choose what to hold; "" leaves the game to pick whatever suits the job.
func hold(item: String) -> void:
	if charge_start >= 0:
		_cancel_charge()
	held = item
	world.request("hold", held)
	_update_hand()
	if held == "":
		show_message("Holding whatever suits the job")
	elif Items.ITEMS[held].has("art"):
		show_message("%s  •  %s %s  •  Hold %s to charge  •  %s lock" % [held, Settings.key_name("shoot"), Items.ITEMS[held].art, Settings.key_name("charge"), Settings.key_name("focus")], 5.0)
	elif held == "Bow":
		show_message("Holding your bow: click to loose an arrow")
	elif held == "Torch":
		show_message("Holding your torch")
	else:
		show_message("Holding your %s%s" % [held.to_lower(), ": %s throws it" % Settings.key_name("shoot") if Items.ITEMS[held].get("tool", "") == "spear" else ""])


## Press a number key: hold, eat, or use whatever is on it.
func use_quick(index: int) -> void:
	var item: String = Settings.quick[index]
	if item == "":
		show_message("Nothing is on key %d. Open what you carry (%s) to put something there" % [index + 1, Settings.key_name("inventory")])
	else:
		use_item(item)


## Use one thing straight from what is carried: hold a tool (or put it away
## if it is the one held), eat that food, use that dressing.
func use_item(item: String) -> void:
	if count(item) == 0:
		show_message("You have no %s" % item.to_lower())
		return
	match Items.use_word(item):
		"Hold":
			hold("" if held == item else item)
		"Eat":
			Sounds.play(self, "eat", -8.0)
			world.request("eat", item)
		"Use":
			if health < 100.0:
				Sounds.play(self, "rustle", -10.0)
			world.request("bandage", item)
		"Drink":
			world.request("drink")
		_:
			show_message("%s is only carried" % item)


## Anything that can be held and is on no number key yet goes on the first
## free one, or takes the place of something that has run out.
func _fill_quick() -> void:
	var changed := false
	for item in Items.holdable(inventory):
		if item in Settings.quick:
			continue
		var at: int = Settings.quick.find("")
		if at < 0:
			for i in Settings.quick.size():
				if count(Settings.quick[i]) == 0:
					at = i
					break
		if at < 0:
			break
		Settings.quick[at] = item
		changed = true
	if changed:
		Settings.save_file()


## Show what the player chose to hold, or else the best thing carried:
## spear, then axe, then pickaxe.
func _update_hand() -> void:
	if held != "" and count(held) == 0:
		# It broke, or was sold, banked, or lost.
		held = ""
		world.request("hold", "")
	var want: String = held
	for kind in ["sword", "spear", "axe", "pick"]:
		if want != "":
			break
		want = Items.best_tool(inventory, kind)
	if fishing != Fishing.NONE:
		want = Items.best_rod(inventory)
	if want == hand_item:
		return
	hand_item = want
	# Other players see what is in the hand too.
	world.request("show", want)
	for child in hand.get_children():
		child.queue_free()
	rod_tip = null
	torch.visible = want == "Torch"
	figure.hold(want)
	if want == "":
		return
	var tool: Node3D = Held.make(want)
	hand.add_child(tool)
	if Items.ITEMS[want].has("rod"):
		# Held out to the right, leaning forward over the water.
		tool.position = Vector3(0.12, 0.0, -0.2)
		tool.rotation = Vector3(-0.8, 0.0, -0.35)
		rod_tip = tool.get_node("Tip")
	elif Items.discipline(want) == "Dual Daggers":
		var left := Held.make(want)
		hand.add_child(left)
		left.position.x = -2.0 * HAND_REST.x
		left.rotation.z = -0.36
		tool.rotation.z = 0.36
	elif Items.discipline(want) in ["Bow", "Longbow"]:
		# Keep the first-person sight line with the grip now at the origin.
		tool.rotation = Vector3(0.0, 1.0, 0.12)
		tool.position = Vector3(-0.02, 0.12, -0.3) + tool.basis * Vector3(0, 0, -0.17)
	elif want == "Torch":
		tool.position = Vector3(0.0, -0.08, -0.1)
		tool.rotation = Vector3(-0.25, 0.0, -0.1)
	elif want.ends_with("Spear"):
		# The shaft and tip point forward, away from the camera.
		tool.rotation.x = -PI * 0.5
	elif want.ends_with("Sword"):
		tool.position = Vector3(-0.04, -0.05, 0.0)
		tool.rotation = Vector3(-0.55, 0.5, 0.0)
	else:
		tool.rotation.x = -0.5
	for child in hand.find_children("*", "MeshInstance3D", true, false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A blow at another player: the hand is drawn back for as long as the
## server waits, and then the blow is shown. The server tells the others.
func _wind_up(seconds: float) -> void:
	figure.wind(seconds)
	var t := create_tween()
	if hand_item.ends_with("Spear"):
		t.tween_property(hand, "position:z", HAND_REST.z + 0.18, seconds)
	else:
		t.tween_property(hand, "rotation:x", 0.45, seconds)
	t.tween_callback(_show_swing)


func _swing(gesture := "") -> void:
	swing_timer = SWING_INTERVAL
	world.request("swing")
	_show_swing(gesture)


func _show_swing(gesture := "") -> void:
	Sounds.play(self, "swing", -11.0)
	figure.swing()
	figure.gather_pose = gesture
	var t := create_tween()
	if gesture == "axe":
		t.tween_property(hand, "rotation:y", -0.44, 0.065)
		t.tween_property(hand, "rotation:y", 0.62, 0.105)
		t.parallel().tween_property(hand, "rotation:x", -0.61, 0.105)
		t.tween_property(hand, "rotation:y", 0.0, 0.14)
		t.parallel().tween_property(hand, "rotation:x", 0.0, 0.14)
	elif gesture == "pick":
		t.tween_property(hand, "rotation:x", 0.54, 0.09)
		t.tween_property(hand, "rotation:x", -1.24, 0.09)
		t.tween_property(hand, "rotation:x", 0.0, 0.13)
	elif gesture == "pluck":
		t.tween_property(hand, "position", HAND_REST + Vector3(-0.14,-0.09,-0.24), 0.16)
		t.tween_property(hand, "position", HAND_REST, 0.15)
	elif hand_item.ends_with("Spear"):
		t.tween_property(hand, "position:z", HAND_REST.z - 0.45, 0.08)
		t.tween_property(hand, "position:z", HAND_REST.z, 0.22)
	else:
		t.tween_property(hand, "rotation:x", -0.9, 0.09)
		t.tween_property(hand, "rotation:x", 0.0, 0.22)


# --- Body -------------------------------------------------------------------

func set_downed(seconds: int) -> void:
	down_left = seconds
	if seconds > 0:
		health = 0
		focus_target = null
		_cancel_charge()
		blocking = false
		velocity = Vector3.ZERO
		practice.clear()
		hud.close_menu()
		if capture_mouse:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.reticle.queue_redraw()


func begin_dodge() -> void:
	dodge_direction = move_direction.normalized()
	dodge_left = Balance.DODGE_MS / 1000.0
	dodge_cooldown = Balance.DODGE_RECOVERY_MS / 1000.0
	figure.dodge()
	Sounds.play(self, "swing", -13.0)


## Head bob while walking and a wider view while sprinting.
func _update_camera(delta: float, ground_speed: float, sprinting: bool) -> void:
	var walking: bool = is_on_floor() and ground_speed > 0.5
	bob_strength = move_toward(bob_strength, 1.0 if walking else 0.0, 5.0 * delta)
	var swimming: bool = world.atlas.local_area != "cave" and terrain.water_level - global_position.y > 1.4 and ground_speed > 0.5
	if walking or swimming:
		bob_phase += ground_speed * delta * 1.7
		# One footfall each time the view dips.
		var steps: int = floori((bob_phase * 2.0 + PI * 0.5) / TAU)
		if steps != step_count:
			step_count = steps
			_footstep(-24.0 if sneaking else (-10.0 if sprinting else -14.0))
	eye_drop = move_toward(eye_drop, 0.55 if sneaking else 0.0, 3.0 * delta)
	dodge_left = maxf(0.0, dodge_left - delta)
	dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
	var dip := sin(PI * dodge_left * 1000.0 / Balance.DODGE_MS)
	var eye := Vector3(0.0, EYE_HEIGHT - eye_drop - 0.23 * dip, 0.0)
	cam_back = move_toward(cam_back, THIRD_BACK if third else 0.0, 12.0 * delta)
	figure.visible = cam_back > 0.7
	hand.visible = not figure.visible
	if cam_back > 0.01:
		# Behind the right shoulder, and never through a wall or the ground.
		var share: float = cam_back / THIRD_BACK
		var offset: Vector3 = Basis(Vector3.RIGHT, camera.rotation.x) * Vector3(THIRD_SIDE * share, THIRD_UP * share, cam_back)
		var from: Vector3 = global_transform * eye
		var query := PhysicsRayQueryParameters3D.create(from, global_transform * (eye + offset))
		query.exclude = [get_rid()]
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			offset *= clampf((from.distance_to(hit["position"]) - 0.3) / offset.length(), 0.05, 1.0)
		camera.position = eye + offset
		figure.walk(ground_speed if is_on_floor() else 0.0, delta)
	else:
		camera.position = eye + Vector3(cos(bob_phase) * 0.03, sin(bob_phase * 2.0) * 0.045, 0.0) * bob_strength
	camera.fov = lerpf(camera.fov, Settings.fov + (7.0 if sprinting else 0.0), 8.0 * delta)


## Grass, planks, or water, whichever is underfoot.
# Use distance actually travelled, independent of camera bob, audio and
# movement corrections. A landing leaves a pair of prints or one splash.
func _track_steps(before: Vector3, landed: bool, fall: float) -> void:
	var water: float = terrain.water_level
	var wet := global_position.y < water - 0.025
	var entry := wet and before.y >= water - 0.025 and fall > 2.0
	if not is_on_floor() and not wet:
		return
	var stride := global_position - before
	stride.y = 0.0
	step_distance += stride.length()
	var spacing := 1.32 if wet else (0.62 if sneaking else 0.91)
	if step_distance < spacing and not landed and not entry:
		return
	step_distance = 0.0
	var normal := get_floor_normal() if is_on_floor() else Vector3.UP
	var facing := -global_basis.z
	var force := clampf(maxf(fall, Vector2(velocity.x, velocity.z).length()) / 8.0, 0.15, 1.0)
	step_side = -step_side
	if not wet:
		for i in get_slide_collision_count():
			var hit := get_slide_collision(i)
			if hit.get_normal().y > 0.68 and hit.get_collider() != terrain:
				return
		if landed:
			trails.contact(world, global_position, facing, normal, -step_side, force, true)
	trails.contact(world, global_position, facing, normal, step_side, force, is_on_floor())


func _footstep(volume: float) -> void:
	var sound := "step"
	if world.atlas.local_area != "cave" and terrain.water_level - global_position.y > 0.1:
		sound = "step_water"
	else:
		for i in get_slide_collision_count():
			var under: Object = get_slide_collision(i).get_collider()
			if under != null and under.has_method("structure_kind"):
				sound = "step_wood"
	Sounds.play(self, sound, volume, 1.0, 0.12)


func _update_needs(delta: float, sprinting: bool) -> void:
	if sprinting:
		stamina = maxf(stamina - Balance.SPRINT_STAMINA * Items.sprint_cost(inventory, meal) * delta, 0.0)
	else:
		stamina = minf(stamina + Balance.STAMINA_BACK * Items.breath_back(inventory, meal) * delta, 100.0)
	meal_left = maxf(meal_left - delta, 0.0)


func _keep_in_bounds() -> void:
	# On the island or on a moon, whichever this is.
	var inside: Vector3 = terrain.keep_inside(global_position)
	if inside != global_position:
		global_position = inside
	if global_position.y < -40.0:
		# Fell through the world: back onto it.
		global_position.y = maxf(terrain.height_at(global_position.x, global_position.z), terrain.water_level) + 1.0
		velocity = Vector3.ZERO


## The server has put this player back at their bed or starting point.
func respawned(at: Vector3, reason: String) -> void:
	set_downed(0)
	practice.clear()
	world.atlas.cancel(multiplayer.get_unique_id())
	focus_target = null
	art_ready_ms = 0
	_cancel_charge()
	dodge_left = 0.0
	dodge_cooldown = 0.0
	global_position = at
	velocity = Vector3.ZERO
	stamina = 100.0
	blocking = false
	stop_fishing("", false)
	show_message((reason + " You wake up, rested").strip_edges() if reason != "" else "")


## The server has set this player down somewhere else: a ride between towns.
func carried(at: Vector3, text: String) -> void:
	global_position = at
	var chamber = world.vault_at(at)
	if chamber != null:
		look_at_point(chamber.position + chamber.BOSS + Vector3.UP * 1.6)
	velocity = Vector3.ZERO
	stop_fishing("", false)
	if hud.menu_open:
		hud.close_menu()
	show_message(text)


## The server did not accept where this game said the player was.
func corrected(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO


# --- Fishing ----------------------------------------------------------------

## The patch of open water under the crosshair, or null if there is none in
## reach or the player has no rod.
func _cast_point() -> Variant:
	if Items.best_rod(inventory) == "" or fishing != Fishing.NONE or build_kind != "":
		return null
	var from: Vector3 = _eye()
	var dir: Vector3 = -camera.global_transform.basis.z
	if dir.y > -0.05:
		return null
	var t: float = (from.y - terrain.water_level) / -dir.y
	if t < 2.0 or t > CAST_REACH:
		return null
	var point: Vector3 = from + dir * t
	if terrain.height_at(point.x, point.z) > terrain.water_level - 0.35:
		return null
	if not _aim(t).is_empty():
		return null
	return point


func start_fishing(point: Vector3) -> void:
	# The server decides when a fish bites and which keys it asks for.
	fishing = Fishing.WAITING
	fish_keys = []
	fish_index = 0
	fish_clock = 0.0

	bobber = Node3D.new()
	world.add_child(bobber)
	bobber.global_position = Vector3(point.x, terrain.water_level, point.z)
	Mat.add_mesh(bobber, Mat.sphere(), Mat.make(Color(0.95, 0.95, 0.92), 0.4), Vector3(0.0, -0.02, 0.0), Vector3.ONE * 0.13)
	Mat.add_mesh(bobber, Mat.sphere(), Mat.make(Color(0.85, 0.12, 0.1), 0.4), Vector3(0.0, 0.04, 0.0), Vector3(0.115, 0.1, 0.115))

	var thread := CylinderMesh.new()
	thread.top_radius = 0.004
	thread.bottom_radius = 0.004
	thread.height = 1.0
	thread.radial_segments = 4
	line = MeshInstance3D.new()
	line.mesh = thread
	line.material_override = Mat.make(Color(0.92, 0.92, 0.9), 0.6)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(line)

	_update_hand()
	Sounds.play(self, "cast", -6.0)
	show_message("You cast your line")


## Reel in. `text` says why, or is "" to say nothing. `tell` is false when
## the server already knows.
func stop_fishing(text: String, tell: bool = true) -> void:
	if fishing == Fishing.NONE:
		return
	fishing = Fishing.NONE
	fish_keys = []
	bobber.queue_free()
	line.queue_free()
	bobber = null
	line = null
	_update_hand()
	if tell:
		world.request("fish_stop")
	if text != "":
		show_message(text)


## The server says a fish is on: these letters, in this order.
func fish_bite(keys: String, seconds: float) -> void:
	if fishing != Fishing.WAITING:
		return
	fishing = Fishing.BITE
	fish_index = 0
	fish_keys = []
	for letter in keys:
		fish_keys.append(letter)
	fish_limit = seconds
	fish_timer = fish_limit
	Sounds.play(self, "plop", -2.0)


func _update_fishing(delta: float) -> void:
	if fishing == Fishing.NONE:
		return
	fish_clock += delta
	var dip: float = 0.0
	if fishing == Fishing.BITE:
		fish_timer -= delta
		dip = -0.1 + sin(fish_clock * 30.0) * 0.03
		if fish_timer <= 0.0:
			Sounds.play(self, "fail", -8.0)
			stop_fishing("Too slow. The fish got away")
			return
	fish_progress = clampf(fish_timer / fish_limit, 0.0, 1.0)
	bobber.position.y = terrain.water_level + sin(fish_clock * 2.5) * 0.025 + dip

	# Stretch the line from the rod tip to the bobber.
	var a: Vector3 = figure.tip() if figure.visible else rod_tip.global_position
	var b: Vector3 = bobber.global_position
	var along: Vector3 = b - a
	var y: Vector3 = along.normalized()
	var x: Vector3 = y.cross(Vector3.UP).normalized()
	line.global_transform = Transform3D(Basis(x, y * along.length(), x.cross(y)), (a + b) * 0.5)


## Keys and clicks while the line is out. Returns true if the event was used.
func _fishing_input(event: InputEvent, captured: bool) -> bool:
	if event is InputEventMouseButton and event.pressed and captured:
		stop_fishing("You reel in your line")
		return true
	if not (event is InputEventKey and event.pressed and not event.echo):
		return false
	var code: int = event.physical_keycode
	if code == KEY_ESCAPE:
		stop_fishing("You reel in your line")
	elif fishing == Fishing.BITE:
		var letter: String = OS.get_keycode_string(code)
		if letter.length() == 1 and FISH_KEYS.contains(letter):
			fish_press(letter)
	elif code in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE]:
		stop_fishing("You reel in your line")
	return true


## One key of the sequence. The wrong one loses the fish.
func fish_press(letter: String) -> void:
	if fishing != Fishing.BITE:
		return
	if letter != fish_keys[fish_index]:
		Sounds.play(self, "fail", -8.0)
		stop_fishing("Wrong key. The fish got away")
		return
	# Each right key rings a little higher than the last.
	Sounds.play(self, "tick", -10.0, 1.0 + fish_index * 0.07, 0.0)
	fish_index += 1
	if fish_index >= fish_keys.size():
		# The server checks the keys and hands over the fish.
		world.request("fish_done", "".join(fish_keys))
		stop_fishing("", false)
		Sounds.play(self, "catch", -6.0)
