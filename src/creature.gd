extends CharacterBody3D
## An animal. Deer graze and run away; boars and wolves hunt players.
## Any of them can be tamed by feeding, after which it follows its owner and
## (for boars and wolves) fights wild predators that come close.
## The server runs the behaviour; other players' games only display it.

const Balance := preload("res://src/balance.gd")
const Mat := preload("res://src/materials.gd")
const Realms := preload("res://src/realms.gd")
const Sounds := preload("res://src/sounds.gd")

enum Kind { DEER, BOAR, WOLF, CAT, HARE, BEAR, RAM, ELK, SNOWCAT, TUSK, MOTHER, HORN, PALE, MOSSBACK, LANTERN, DRAKE }
## The great beasts: one of each, at its own lair, and too much for one player.
const GREAT := [Kind.TUSK, Kind.MOTHER, Kind.HORN, Kind.PALE]
## Those that run from players and never fight, and those a lit torch keeps off.
const PREY := [Kind.DEER, Kind.HARE, Kind.ELK, Kind.MOSSBACK, Kind.LANTERN]
const LIGHT_SHY := [Kind.WOLF, Kind.CAT, Kind.SNOWCAT]
## DEAD is a body lying where it fell; GONE is nothing there until it comes back.
## REAR is drawing back to strike.
enum Gait { IDLE, WALK, RUN, REAR, DEAD, GONE }

const NAME := ["Deer", "Boar", "Wolf", "Shadowcat", "Hare", "Bear", "Ram", "Elk", "Snowcat", "Old Tusk", "The Red Mother", "Grey Horn", "The Pale Hunter", "Mossback", "Lanternstag", "Emberdrake"]
## Animals of the outer regions are bigger, tougher, and bite harder.
const TIER_PREFIX := ["", "", "Hardy", "Fierce", "Dire", "Elder"]
const MAX_HEALTH := Balance.CREATURE_HEALTH
const WALK_SPEED := Balance.CREATURE_WALK_SPEED
const RUN_SPEED := Balance.CREATURE_RUN_SPEED
## How close a player must be for a deer to bolt, or a predator to attack.
const SIGHT := Balance.CREATURE_SIGHT
const BITE := Balance.CREATURE_BITE
const DROPS := Balance.CREATURE_DROPS
const BODY_HEIGHT := [1.2, 0.9, 0.9, 0.85, 0.45, 1.25, 1.0, 1.6, 0.85, 2.0, 2.2, 2.1, 1.7, 1.7, 1.3, 0.8]
## How high or low each one's growl or grunt is.
const VOICE_PITCH := [1.0, 1.0, 1.0, 1.7, 1.0, 0.6, 1.4, 1.0, 1.7, 0.55, 0.45, 0.7, 0.9, 0.5, 1.25, 0.75]
const BODY_RADIUS := [0.35, 0.35, 0.35, 0.35, 0.25, 0.55, 0.35, 0.45, 0.35, 0.75, 0.95, 0.75, 0.7, 0.65, 0.38, 0.4]
## How much bigger than its drawing each is made.
const KIND_SCALE := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.35, 1.0, 2.2, 1.8, 2.1, 2.0, 1.0, 1.1, 1.0]
## What each animal will eat from a player's hand, and how many times it must
## be fed before it is tame.
const FOOD := [["Berries"], ["Berries"], ["Raw Meat", "Raw Fish", "Cooked Meat"], [], ["Berries"], ["Raw Meat", "Raw Fish", "Cooked Meat"], ["Berries"], ["Berries"], [], [], [], [], [], ["Berries"], ["Berries"], ["Raw Meat", "Raw Fish", "Cooked Meat"]]
const FEEDS_TO_TAME := Balance.FEEDS_TO_TAME
## Seconds an animal spends eating; it neither bites nor bolts meanwhile.
const CHEW_SECONDS := Balance.CHEW_SECONDS
## Deer only bolt from players moving faster than this, so sneaking works.
const QUIET_SPEED := Balance.QUIET_SPEED
const ATTACK_RANGE := Balance.CREATURE_ATTACK_RANGE
const ATTACK_INTERVAL := Balance.CREATURE_ATTACK_INTERVAL
const RESPAWN_SECONDS := Balance.CREATURE_RESPAWN_SECONDS
## How long a body lies before it is gone, if nobody skins it.
const BODY_SECONDS := Balance.BODY_SECONDS
## Predators leave players alone this close to a campfire.
const FIRE_FEAR := Balance.FIRE_FEAR

## The light each kind is marked with, and what makes it fierce: the
## colour of its markings and how strong they are; how close its stripes
## lie (below zero it is dappled instead, and a spotted coat's rosettes
## glow whatever this says); how tall a crest of crystal stands along its
## back; how long its fangs hang; how long the horns on its brow are; and
## whether its eyes burn with the same light.
const MYTH_GLOW := [Color(1.0, 0.8, 0.35), Color(1.0, 0.35, 0.08), Color(0.3, 0.75, 1.0), Color(0.75, 0.3, 1.0), Color(0.45, 1.0, 0.9), Color(1.0, 0.62, 0.15), Color(1.0, 0.78, 0.3), Color(0.3, 1.0, 0.8), Color(0.45, 0.8, 1.0), Color(1.0, 0.3, 0.05), Color(1.0, 0.16, 0.1), Color(0.5, 0.62, 1.0), Color(0.7, 0.9, 1.0), Color(0.5, 1.0, 0.3), Color(0.35, 1.0, 0.85), Color(1.0, 0.35, 0.08)]
const MYTH_POWER := [0.8, 1.0, 1.0, 1.1, 0.7, 1.0, 0.9, 0.9, 1.0, 1.4, 1.4, 1.4, 1.5, 0.9, 1.0, 0.0]
const MYTH_BANDS := [-5.0, 30.0, 34.0, 40.0, -11.0, 20.0, 26.0, -5.0, 15.0, 26.0, 18.0, 24.0, 15.0, -3.5, -5.0, 0.0]
const MYTH_CREST := [0.0, 0.24, 0.2, 0.1, 0.0, 0.34, 0.0, 0.0, 0.12, 0.3, 0.36, 0.2, 0.18, 0.0, 0.0, 0.0]
const MYTH_FANG := [0.0, 0.0, 0.085, 0.075, 0.0, 0.07, 0.0, 0.0, 0.08, 0.0, 0.08, 0.0, 0.1, 0.0, 0.0, 0.0]
const MYTH_HORN := [0.0, 0.0, 0.0, 0.07, 0.1, 0.0, 0.0, 0.0, 0.0, 0.11, 0.11, 0.0, 0.09, 0.0, 0.0, 0.0]
const MYTH_EYES := [false, true, true, false, false, true, false, false, false, true, true, true, false, false, false, false]
const FUR := "res://shaders/fur.gdshader"

var world
var terrain
var kind: int = Kind.DEER
## The region this animal belongs to, 1 to 5. Set before it enters the world.
var tier := 1
var emberhide := false
## The moon it lives on (see realms.gd), or 0 for the island.
var realm := 0
var legend := -1
var juvenile := false
var rare_coat := false
var coat_dye := Color.TRANSPARENT
## Position in the world's creature list; identical on every connected game.
var index := -1
## True on a client: position comes from the server.
var puppet := false
var target_pos := Vector3.ZERO
var target_yaw := 0.0
## Client: when the server last mentioned this animal, and whether it has
## been so long that it must be out of view.
var seen_ms := 0
var lost := false
## Server: false while no player is anywhere near, when a wild animal
## simply stands where it is and costs nothing.
var awake := true
## Distant wildlife accumulates elapsed time between staggered steps.
var far := false
var think_stride := 1
var think_time := 0.0
# Terrain height is deterministic. Share this sample only while the
# creature stays on the very same point, including its vertical position.
var grounded_at := Vector3.INF
## The body is only made once somebody could see it.
var dressed := false
var pose_elapsed := 0.0
static var last_distant_frame := -1
var look_wait := 0.0

var health := 30.0
var gait: int = Gait.IDLE
var rng := RandomNumberGenerator.new()
var dir := Vector3.FORWARD
var timer := 0.0
var bite_timer := 0.0
## Seconds left of drawing back before a strike, and of flinching from a blow.
var wind := 0.0
var reel := 0.0
var posture := 0.0
var stagger_left := 0.0
var link_peer := 0
var link_key := ""
var link_until := 0.0
var elemental_until := 0.0
var element := ""
var fracture := 0.0
var bleed_left := 0
var bleed_wait := 0.0
var bleed_peer := 0
var bleed_key := ""
var respawn_timer := 0.0
var body_timer := 0.0
## Seconds left of being on edge after getting hurt.
var alert := 0.0
## Network id of the player who tamed this animal, or 0 if it is wild.
## -1 means the owner is not in the game right now.
var owner_id := 0
## Server: where a tame animal was told to stay.
var stay_at := Vector3.ZERO
## A great beast's home, which it does not go far from; a herd's own
## ground; a pack's den, or a bear's.
var lair := Vector3.ZERO
## Its herd or pack, itself among them, in the order they were made. Every
## one of them holds the same list.
var group: Array = []
const HERD := [Kind.DEER, Kind.RAM, Kind.ELK, Kind.MOSSBACK, Kind.LANTERN]
## Server: how much harm each player has done a great beast since it was last
## whole, by their lasting key; and when each was last told its hide turned
## their blow, or that it had seen them.
var harm := {}
var told := {}
## Server: the owner's lasting key, so the animal is still theirs next time.
var owner_key := ""
## A tame animal told to wait where it is.
var staying := false
var feeds := 0
var chew_timer := 0.0
var label: Label3D
var collapse: Tween
const BeastArt := preload("res://src/beast_art.gd")
var sails: Array[MeshInstance3D] = []
var model: Node3D
## How far a bear has lain down to sleep, from 0 (standing) to 1.
var down := 0.0
var shape: CollisionShape3D
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var ears: Array[Node3D] = []
var ear_rest: Array[float] = []
var head: Node3D
## The trunk, which swells a little with each breath.
var body: MeshInstance3D
## What its skin is drawn with: fur for most, scales for an emberdrake.
var coat := "res://shaders/fur.gdshader"
## How shaggy its coat is, from 0 to 1, and how strongly marked with rosettes.
var shag := 0.0
var spots := 0.0
## Its markings of light (see MYTH_GLOW), stronger in the higher tiers.
var glow_color := Color.WHITE
var glow_power := 0.0
var glow_bands := 14.0
## The rings its body and head were skinned over, for setting a crest,
## fangs, and horns on them afterwards.
var body_rings: Array = []
var head_rings: Array = []
var tail: Node3D
var idle_time := 0.0
## How far into a run it is, from 0 to 1, so it eases into and out of a gallop.
var running := 0.0
var breath := 0.0
## Where in its stride each leg is, as a share of the stride, for the legs
## in order: front right, front left, hind right, hind left. A walk sets
## down each foot in turn, a hind foot and then the front on the same side.
## A gallop sets down the hind pair close together, then the front pair.
const WALK_FEET := [0.25, 0.75, 0.0, 0.5]
const GALLOP_FEET := [0.55, 0.67, 0.0, 0.12]
## An emberdrake, like a lizard, moves its legs in diagonal pairs at any speed.
const TROT_FEET := [0.0, 0.5, 0.5, 0.0]
## Standing still to be looked at, for screenshots.
var posed := false
## Seconds it has been trying to move and getting nowhere, seconds left of
## going round what is in the way, and which side it goes round by.
var held_up := 0.0
var dodge := 0.0
var dodge_side := 1.0
var phase := 0.0
var last_gait: int = Gait.IDLE
## Seconds until this animal next makes a noise of its own accord.
var voice_timer := 0.0
var growl_wait := 0.0


func _ready() -> void:
	rng.randomize()
	voice_timer = rng.randf_range(5.0, 70.0)
	health = max_health()
	var capsule := CapsuleShape3D.new()
	var body_scale := 0.72 if juvenile else 1.0
	capsule.radius = BODY_RADIUS[kind] * body_scale
	capsule.height = BODY_HEIGHT[kind] * body_scale
	shape = CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)
	model = Node3D.new()
	add_child(model)
	model.scale = _size()
	target_pos = global_position
	# It is put at the height of the ground and pushes only against what
	# stands on it: buildings, trees, and other animals.
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	if puppet:
		_lose_target()


## Wild creatures never need an ownership label.
func _make_label() -> void:
	label = Label3D.new()
	label.position.y = shape.position.y * 2.0 + 0.9
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.004
	label.font_size = 44
	label.outline_size = 12
	label.modulate = Color(0.75, 1.0, 0.75)
	label.visible = false
	add_child(label)


## A snapshot can contain a whole herd. Load nearby threats, pets and
## bosses immediately, then build one distant model per rendered frame.
func _dress_visible() -> void:
	if dressed or gait == Gait.GONE:
		return
	if not is_tame() and not kind in GREAT and global_position.distance_squared_to(world.player.global_position) > 45.0 * 45.0:
		var frame := Engine.get_process_frames()
		if frame == last_distant_frame:
			return
		last_distant_frame = frame
	_dress()


## Make the body, the first time somebody is near enough to see it.
func _dress() -> void:
	if dressed:
		return
	dressed = true
	glow_color = MYTH_GLOW[kind]
	if realm > 0:
		# A moon's animals are marked in its own light.
		glow_color = MYTH_GLOW[kind].lerp(Realms.GLOW[realm], 0.8)
	glow_power = MYTH_POWER[kind] * (1.0 + 0.15 * (tier - 1))
	glow_bands = MYTH_BANDS[kind]
	if rare_coat:
		glow_color = Color("8ffff1")
		glow_power = 2.5
		glow_bands = -8.0
		coat_dye = Color("bbf0ffce")
	_build_kind()
	_mythic()
	BeastArt.new("head_%d" % kind).crown(self)
	if kind == Kind.DRAKE:
		for side in [-1.0, 1.0]:
			var wing := BeastArt.new("drake_wing").drake_wing(model)
			wing.position = Vector3(side * 0.13, 0.62, -0.38)
			wing.scale.x = side
			sails.append(wing)


func _build_kind() -> void:
	match kind:
		Kind.DEER:
			_build_deer()
		Kind.BOAR:
			_build_boar()
		Kind.WOLF:
			_build_wolf()
		Kind.CAT:
			_build_cat()
		Kind.HARE:
			_build_hare()
		Kind.BEAR:
			if emberhide:
				_build_bear("emberhide", Color(2.2, 0.78, 0.48))
			else:
				_build_bear()
		Kind.RAM:
			_build_ram()
		Kind.ELK:
			_build_deer("elk", Color(0.36, 0.26, 0.18), Color(0.24, 0.17, 0.12), Color(0.66, 0.58, 0.46), Color(0.2, 0.15, 0.11), true)
		Kind.SNOWCAT:
			_build_cat("snowcat", Color(0.86, 0.87, 0.9), Color(0.7, 0.72, 0.78), Color(0.95, 0.95, 0.97), Color(0.25, 0.26, 0.3), Color(0.55, 0.8, 1.0), 0.5)
		Kind.TUSK:
			_build_boar("tusk", Color(0.5, 0.5, 0.58))
		Kind.MOTHER:
			_build_bear("mother", Color(1.3, 0.82, 0.74))
		Kind.HORN:
			_build_ram("horn", Color(0.5, 0.53, 0.63))
		Kind.PALE:
			_build_cat("pale", Color(0.78, 0.8, 0.9), Color(0.55, 0.58, 0.72), Color(0.92, 0.93, 0.98), Color(0.18, 0.18, 0.25), Color(0.21, 0.58, 0.87), 0.86)
		Kind.MOSSBACK:
			_build_mossback()
		Kind.LANTERN:
			_build_deer("lantern", Color(0.6, 0.59, 0.56), Color(0.42, 0.42, 0.42), Color(0.86, 0.85, 0.81), Color(0.18, 0.18, 0.2), true)
		Kind.DRAKE:
			_build_drake()


func guardian() -> bool:
	return legend >= 0 and legend < 6


func diet() -> Array:
	return FOOD[kind]


func meals_needed() -> int:
	return maxi(2, FEEDS_TO_TAME[kind] - int(juvenile))


func creature_name() -> String:
	if juvenile or rare_coat:
		return ("Opaline " if rare_coat else "") + ("Young " if juvenile else "") + NAME[kind].to_lower()
	if emberhide:
		return "Emberhide bear"
	if realm > 0 and not kind in GREAT:
		return "%s %s" % [Realms.PREFIX[realm], NAME[kind].to_lower()]
	return NAME[kind] if tier == 1 or kind in GREAT else "%s %s" % [TIER_PREFIX[tier], NAME[kind].to_lower()]


func max_health() -> float:
	return MAX_HEALTH[kind] * (1.0 if kind in GREAT else 1.0 + 0.7 * (tier - 1))


func bite() -> float:
	var base: float = BITE[kind] * (1.0 if kind in GREAT else 1.0 + 0.5 * (tier - 1))
	return base * 1.25 if emberhide and not is_tame() else base


## What a kill yields: more from the bigger animals.
func drops() -> Dictionary:
	var out: Dictionary = DROPS[kind].duplicate()
	if not kind in GREAT:
		for item in out:
			out[item] += tier - 1
	return out


func _size() -> Vector3:
	return Vector3.ONE * (0.72 if juvenile else 1.0) * (1.0 if kind in GREAT else 1.0 + 0.08 * (tier - 1)) * KIND_SCALE[kind]


## How close it must be to strike: further for a bigger body.
func reach() -> float:
	return ATTACK_RANGE + BODY_RADIUS[kind] - 0.35


func windup() -> float:
	if kind in GREAT:
		return Balance.GREAT_WINDUP
	return Balance.BEAR_WINDUP if kind == Kind.BEAR else Balance.CREATURE_WINDUP


## True if the point is in front of this animal, where a great beast's hide
## is thickest.
func facing(point: Vector3) -> bool:
	var to: Vector3 = point - global_position
	return Vector2(-sin(rotation.y), -cos(rotation.y)).dot(Vector2(to.x, to.z).normalized()) > Balance.GREAT_FRONT_DOT


## Server: what is left of a blow struck at a great beast from `from`, and a
## note of who struck it.
func turned(from: Variant, damage: float, who: String) -> float:
	if fracture <= 0.0 and from != null and facing(from):
		damage *= Balance.GREAT_FRONT
	harm[who] = harm.get(who, 0.0) + minf(damage, health)
	return damage


## Server: true if this player has not been told `what` for a while.
func tell(peer: int, what: String, every: float) -> bool:
	var now: int = Time.get_ticks_msec()
	if now - int(told.get([peer, what], -1000000)) < int(every * 1000.0):
		return false
	told[[peer, what]] = now
	return true


func is_alive() -> bool:
	return gait < Gait.DEAD


## Server: the body has been skinned, and is cleared away.
func skin() -> void:
	gait = Gait.GONE
	_show_state()


func is_tame() -> bool:
	return owner_id != 0


func eats(item: String) -> bool:
	return item in diet()


## Applied on every game when the server says who owns this animal.
func set_owner_state(new_owner: int, new_staying: bool, owner_name: String) -> void:
	if new_staying and not staying:
		# Where it was told to stay is where it goes back to.
		stay_at = global_position
	owner_id = new_owner
	if world.is_host:
		if new_owner == 0:
			world.tame_animals.erase(index)
		else:
			world.tame_animals[index] = self
	if world.dedicated and new_owner > 0:
		set_physics_process(true)
	staying = new_staying
	if new_owner != 0 and label == null:
		_make_label()
	if label != null:
		label.visible = new_owner != 0
		label.text = "%s's %s%s" % [owner_name, NAME[kind].to_lower(), "  (staying)" if new_staying else ""]
	if new_owner == 0:
		feeds = 0
		owner_key = ""


## Server: put this animal back as it was when the world was saved.
func restore(pos: Vector3, new_health: float, dead: bool, respawn: float, key: String, stay: bool, fed: int, owner_name: String) -> void:
	global_position = pos
	target_pos = pos
	health = new_health
	respawn_timer = respawn
	feeds = fed
	if dead:
		# Bodies do not last through a save.
		gait = Gait.GONE
		visible = false
		shape.disabled = true
	if key != "":
		set_owner_state(-1, stay, owner_name)
		owner_key = key


## Server: a player has offered food. Returns "" if eaten, or why not.
func feed() -> String:
	if chew_timer > 0.0:
		return "It is still eating"
	feeds += 1
	chew_timer = CHEW_SECONDS
	# A moment's grace after the meal before it thinks of biting again.
	bite_timer = CHEW_SECONDS + 1.0
	alert = 0.0
	_pop()
	return ""


## Server: apply a hit. Returns true if this killed the animal.
func take_damage(amount: float) -> bool:
	if gait >= Gait.DEAD:
		return false
	if world.dedicated:
		set_physics_process(true)
	health -= amount
	if juvenile and not is_tame():
		rouse_group(8.0)
	alert = 8.0
	reel = Balance.CREATURE_REEL
	_pop()
	_cry()
	if health <= 0.0:
		health = 0.0
		posture = 0.0
		stagger_left = 0.0
		elemental_until = 0.0
		link_until = 0.0
		fracture = 0.0
		bleed_left = 0
		gait = Gait.DEAD
		respawn_timer = Balance.GREAT_RESPAWN if kind in GREAT else RESPAWN_SECONDS
		body_timer = BODY_SECONDS
		velocity = Vector3.ZERO
		_show_state()
		return true
	return false


## A dormant client copy needs no physics callbacks. Network snapshots reach
## set_target directly, even while interpolation is asleep.
func _lose_target() -> void:
	pose_elapsed = 0.0
	lost = true
	visible = false
	shape.disabled = true
	set_physics_process(false)


## Client: take the latest state from the server.
func set_target(pos: Vector3, yaw: float, new_gait: int, new_health: float) -> void:
	seen_ms = Time.get_ticks_msec()
	if lost:
		# Back in view: put it where it is now, as it is now.
		lost = false
		set_physics_process(true)
		global_position = pos
		rotation.y = yaw
		health = new_health
		gait = new_gait
		_show_state()
	if new_health < health - 0.01 and gait < Gait.DEAD:
		_cry()
		if new_gait < Gait.DEAD:
			_pop()
	health = new_health
	var was: int = gait
	gait = new_gait
	if gait == Gait.REAR and was != Gait.REAR:
		_rear()
	elif was == Gait.REAR and gait < Gait.DEAD:
		_lunge()
	if was != gait and (was >= Gait.DEAD or gait >= Gait.DEAD):
		_show_state()
		global_position = pos
	target_pos = pos
	target_yaw = yaw


func _physics_process(delta: float) -> void:
	if posed:
		_dress()
		_animate(delta)
		return
	if puppet:
		if lost:
			return
		if Time.get_ticks_msec() - seen_ms > world.STALE_MS:
			# Too far from this game's player for the server to mention it.
			_lose_target()
			return
		global_position = global_position.lerp(target_pos, minf(10.0 * delta, 1.0))
		rotation.y = lerp_angle(rotation.y, target_yaw, 10.0 * delta)
		if not dressed:
			_dress_visible()
		if dressed:
			_pose_visible(delta)
		return
	if awake or gait >= Gait.DEAD or owner_id > 0:
		if world.dedicated and world.stats:
			var began := Time.get_ticks_usec()
			_simulate(delta)
			world.wildlife_us += Time.get_ticks_usec() - began
		else:
			_simulate(delta)
	elif kind in GREAT and health < max_health():
		# With nobody anywhere near, it is soon whole again.
		health = max_health()
		harm.clear()
	if world.dedicated and not awake and gait < Gait.DEAD and owner_id <= 0:
		set_physics_process(false)
	# A server with nobody at it has nobody to see legs move or hear a growl.
	if world.dedicated:
		return
	# The host's own player sees only the animals that are near.
	look_wait -= delta
	if look_wait <= 0.0:
		look_wait = 0.5
		model.visible = global_position.distance_to(world.player.global_position) < world.CREATURE_VIEW
	if model.visible and not dressed:
		_dress_visible()
	if model.visible and dressed:
		_pose_visible(delta)


func _pose_visible(delta: float) -> void:
	# Stagger distant joints, without slowing AI, movement or voice cues.
	pose_elapsed += delta
	if not kind in GREAT and gait < Gait.REAR and global_position.distance_squared_to(world.player.global_position) > 45.0 * 45.0:
		if (Engine.get_physics_frames() + index) % 3 != 0:
			_voice(delta)
			return
	_animate(pose_elapsed, delta)
	pose_elapsed = 0.0


func pressure(force: float) -> bool:
	if force <= 0 or stagger_left > 0.0 or not is_alive() or is_tame():
		return false
	posture += force / (1.5 if kind in GREAT else 1.0)
	if posture < 100.0:
		return false
	posture = 0.0
	stagger_left = 0.7 if kind in GREAT else 1.15
	wind = 0.0
	gait = Gait.IDLE
	velocity = Vector3.ZERO
	bite_timer = maxf(bite_timer, 0.55)
	return true


func bleed(peer: int, key: String) -> void:
	bleed_peer = peer
	bleed_key = key
	bleed_left = 3
	bleed_wait = 0.6


func _simulate(delta: float) -> void:
	if gait < Gait.DEAD:
		posture = maxf(0.0, posture - 6.0 * delta)
		fracture = maxf(0.0, fracture - delta)
		if bleed_left:
			bleed_wait -= delta
			if is_tame() or world.peer_key.get(bleed_peer) != bleed_key:
				bleed_left = 0
			elif bleed_wait <= 0.0:
				bleed_wait += 0.6
				bleed_left -= 1
				world._hit_creature(bleed_peer, world._char(bleed_peer), self, 7.0, 0.0, "Bleed")
				if not is_alive():
					return
		if stagger_left > 0.0:
			stagger_left = maxf(0.0, stagger_left - delta)
			return
		think_time += delta
		# When catching up, let calm, distant wildlife use the existing
		# six-step cadence. Preserve elapsed time and immediate combat wakeup.
		var stride := think_stride
		if world.catching_up and legend < 0 and not kind in GREAT:
			if stride == 3:
				stride = 6
			elif stride == 2:
				stride = 3
		# Bound the distant update gap to 100 ms at either server rate.
		if world.crowd_physics and stride > 2:
			stride = 3 if stride == 6 else 2
		if stride > 1 and (Engine.get_physics_frames() + index) % stride != 0 and alert <= 0.0 and wind <= 0.0 and reel <= 0.0 and bleed_left == 0 and owner_id == 0:
			return
		var step: float = think_time
		think_time = 0.0
		_think(step)
		if far:
			if velocity.x != 0.0 or velocity.z != 0.0:
				move_and_collide(Vector3(velocity.x, 0.0, velocity.z) * step)
		else:
			velocity.y = 0.0
			# Held up by a tree or a rock, it goes round: off to one side for
			# a moment, then on its way again.
			if dodge > 0.0:
				dodge -= step
				velocity = velocity.rotated(Vector3.UP, dodge_side * 1.25)
			var before: Vector3 = global_position
			var wanted: float = Vector2(velocity.x, velocity.z).length() * step
			# Stationary wild animals need occasional overlap recovery when
			# something moves into them. Stagger these zero-motion queries.
			if not world.dedicated or wanted > 0.0 or gait != Gait.IDLE or owner_id != 0 or kind in GREAT or global_position != grounded_at or (Engine.get_physics_frames() + index) % 4 == 0:
				# A full-detail step may follow a staggered step. move_and_slide
				# integrates just one physics delta, so include skipped time.
				if world.dedicated and step > delta and delta > 0.0:
					velocity *= step / delta
					move_and_slide()
					velocity *= delta / step
				else:
					move_and_slide()
			if wanted > 0.01 and Vector2(global_position.x - before.x, global_position.z - before.z).length() < wanted * 0.25:
				held_up += step
				if held_up > 0.35 and dodge <= 0.0:
					dodge = 0.9
					dodge_side = -dodge_side
					held_up = 0.0
			else:
				held_up = 0.0
		var at := global_position
		if at != grounded_at:
			at.y = terrain.height_at(at.x, at.z)
			if at.y != global_position.y:
				global_position = at
			grounded_at = at
		return
	_lie_dead(delta)


## Server: a body waits to be skinned, then to come back somewhere else.
func _lie_dead(delta: float) -> void:
	if gait >= Gait.DEAD:
		respawn_timer -= delta
		body_timer -= delta
		if gait == Gait.DEAD and body_timer <= 0.0:
			gait = Gait.GONE
			_show_state()
		# A shadowcat comes back only in the dark.
		if respawn_timer <= 0.0 and (kind != Kind.CAT or world.is_night()):
			global_position = _return_point()
			harm.clear()
			health = max_health()
			gait = Gait.IDLE
			timer = 0.0
			alert = 0.0
			_show_state()


## The first of its herd or pack that is alive and wild: the rest keep to it.
func leader():
	for other in group:
		if other.is_alive() and not other.is_tame():
			return other
	return self


## Where it keeps to: its leader, for one of a herd, or else its ground or den.
func ground() -> Vector3:
	var first = leader()
	if (kind in HERD or juvenile) and first != self:
		return first.global_position
	return lair


## How far from there it will wander. Most animals go where they like.
func roam() -> float:
	if juvenile:
		return 6.0
	if kind in HERD:
		return Balance.HERD_RANGE if leader() == self else Balance.HERD_SPREAD
	if kind == Kind.WOLF:
		return Balance.PACK_RANGE_NIGHT if world.is_night() else Balance.PACK_RANGE_DAY
	if kind == Kind.BEAR:
		return 4.0 if den_time() else Balance.BEAR_RANGE
	return INF


## A bear keeps to its den by night, and all winter.
func den_time() -> bool:
	return kind == Kind.BEAR and (world.is_night() or world.season() == 3)


func asleep() -> bool:
	return den_time() and owner_id == 0 and alert <= 0.0 and is_alive() and global_position.distance_to(lair) < 8.0


## Server: the rest of the herd takes fright, or takes offence.
func rouse_group(seconds: float) -> void:
	for other in group:
		if other != self and other.is_alive() and not other.is_tame() and other.global_position.distance_to(global_position) < 35.0:
			other.alert = maxf(other.alert, seconds)


## Server: where one comes back. One of a herd or a pack, or a bear, comes
## back where it belongs if nobody is there to see it.
func _return_point() -> Vector3:
	if kind in GREAT or legend >= 0:
		return lair
	if group.size() > 1 or kind == Kind.BEAR:
		var at: Vector3 = ground()
		var who: Dictionary = world.nearest_player(at)
		if who["id"] == 0 or who["pos"].distance_to(at) > 60.0:
			return Vector3(at.x, terrain.height_at(at.x, at.z), at.z)
	return world.creature_point(kind, true, tier if realm == 0 else Realms.region_of(realm))


# The surrounding 3x3 search can include players more than 150 m away.
# Keep active fights at full rate and limit staggering to calm animals.
# The existing no-player route still handles ordinary hosted games.
func _wild_stride(dedicated: bool, distance: float, absent: bool, crowded := false) -> int:
	if owner_id != 0:
		return 1
	if not dedicated or legend >= 0:
		return 3 if absent else 1
	if alert > 0.0 or wind > 0.0 or reel > 0.0 or bleed_left > 0:
		return 1
	if distance <= 60.0:
		# Keep full-rate motion and collision response for nearby threats.
		# A quiet herd outside 32 m can share the work across two steps.
		return 2 if crowded and distance > 32.0 and gait in [Gait.IDLE, Gait.WALK] else 1
	return 6 if absent or distance > 130.0 else 3


## Server: decide what to do and which way to go.
func _think(delta: float) -> void:
	if kind == Kind.CAT and not world.is_night():
		# First light: it is gone until dark, from wherever it was.
		gait = Gait.GONE
		respawn_timer = 0.0
		body_timer = 0.0
		wind = 0.0
		velocity = Vector3.ZERO
		_show_state()
		return
	if kind in GREAT:
		_great_think(delta)
		return
	bite_timer -= delta
	reel = maxf(reel - delta, 0.0)
	alert = maxf(alert - delta, 0.0)
	chew_timer = maxf(chew_timer - delta, 0.0)

	var near: Dictionary = world.nearest_player(global_position)
	var to_player: Vector3 = near["pos"] - global_position
	to_player.y = 0.0
	var dist: float = to_player.length() if near["id"] != 0 else INF
	think_stride = _wild_stride(world.dedicated, dist, near["id"] == 0, world.crowd_physics)
	far = think_stride > 2

	var sight: float = SIGHT[kind] * world.sight_scale() * world.notice_scale(near["id"])
	var fleeing := false
	var hunting := false
	var tame: bool = owner_id != 0
	if tame or chew_timer > 0.0:
		pass
	elif kind in PREY:
		var startled: bool = dist < sight and near["speed"] > QUIET_SPEED
		fleeing = dist > 0.01 and (startled or (alert > 0.0 and dist < 30.0))
	else:
		if world.events.blood and world.terrain.realm_at(global_position.x, global_position.z) == 0:
			sight *= 1.7
		if kind == Kind.WOLF and world.is_night():
			sight *= 1.6
		if alert > 0.0:
			sight *= 2.0
		# A sleeping bear is woken by what comes close and is not quiet.
		if asleep():
			sight *= Balance.BEAR_SLEEP_SIGHT
			if near["speed"] <= QUIET_SPEED:
				sight = 0.0
		hunting = dist > 0.01 and dist < sight and not world.near_fire(near["pos"], FIRE_FEAR) and world.town_at(near["pos"]) == ""
		# A wolf will not close with a lit torch, unless it has been hurt.
		if hunting and kind in LIGHT_SHY and alert <= 0.0 and world.torch_lit(near["id"]):
			hunting = false

	if think_stride == 2 and (hunting or fleeing):
		think_stride = 1
	if not hunting and not tame:
		wind = 0.0
	if tame:
		_tame_brain(delta)
	elif chew_timer > 0.0:
		gait = Gait.IDLE
	elif fleeing:
		# One of a herd bolting sets off the rest.
		if gait != Gait.RUN and alert <= 0.0:
			rouse_group(6.0)
		dir = -to_player.normalized()
		gait = Gait.RUN
		timer = 1.5
	elif hunting:
		# One wolf starting a hunt brings the rest of the pack.
		if gait != Gait.RUN and kind == Kind.WOLF and alert <= 0.0:
			world.rouse_pack(self)
		elif gait != Gait.RUN and kind == Kind.RAM and alert <= 0.0:
			# Rams stand together.
			rouse_group(8.0)
		dir = to_player.normalized()
		timer = 0.5
		if wind > 0.0:
			# Drawn back to strike: the moment for a player to step away.
			gait = Gait.REAR
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
			wind -= delta
			if wind <= 0.0:
				gait = Gait.IDLE
				_lunge()
				if dist < reach() + Balance.CREATURE_STRIKE_SLACK:
					world.damage_player(near["id"], bite(), creature_name(), global_position, index)
		elif dist < reach():
			gait = Gait.IDLE
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
			if bite_timer <= 0.0:
				bite_timer = ATTACK_INTERVAL
				wind = windup()
				gait = Gait.REAR
				_rear()
		else:
			gait = Gait.RUN
	else:
		timer -= delta
		if timer <= 0.0:
			gait = Gait.WALK if rng.randf() < 0.65 else Gait.IDLE
			var a: float = rng.randf() * TAU
			dir = Vector3(cos(a), 0.0, sin(a))
			timer = rng.randf_range(2.0, 5.0)
			# Strayed too far from the herd, the den, or its own ground:
			# it turns back, more or less.
			var back: Vector3 = ground() - global_position
			back.y = 0.0
			if back.length() > roam():
				dir = back.normalized().rotated(Vector3.UP, rng.randf_range(-0.4, 0.4))
				gait = Gait.WALK
			elif asleep():
				gait = Gait.IDLE

	if gait != Gait.IDLE and gait != Gait.REAR and reel <= 0.0:
		var speed: float = RUN_SPEED[kind] if gait == Gait.RUN else WALK_SPEED[kind]
		# Steer away from water, the edge of the island, and campfires.
		var ahead: Vector3 = global_position + dir * 2.5
		var blocked: bool = terrain.height_at(ahead.x, ahead.z) < 0.4
		if not kind in PREY and world.near_fire(ahead, FIRE_FEAR - 1.5):
			blocked = true
		if owner_id == 0 and world.town_at(ahead, 4.0) != "":
			blocked = true
		if blocked and tame:
			# A tame animal goes round what is in its way to reach its owner.
			for turn in [0.8, -0.8, 1.5, -1.5]:
				var aside: Vector3 = dir.rotated(Vector3.UP, turn)
				var there: Vector3 = global_position + aside * 2.5
				if terrain.height_at(there.x, there.z) >= 0.4 and not (not kind in PREY and world.near_fire(there, FIRE_FEAR - 1.5)):
					dir = aside
					blocked = false
					break
		if blocked and (hunting or tame):
			gait = Gait.IDLE
			speed = 0.0
		elif blocked:
			dir = dir.rotated(Vector3.UP, PI * 0.5) if fleeing else -dir
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 8.0 * delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0


## Server: a great beast keeps to its lair, goes for whoever is nearest, hits
## everyone within its reach at once, and mends all the while. Fire and
## torches mean nothing to it.
func _great_think(delta: float) -> void:
	bite_timer -= delta
	reel = maxf(reel - delta, 0.0)
	alert = maxf(alert - delta, 0.0)
	var near: Dictionary = world.nearest_player(global_position)
	far = near["id"] == 0
	think_stride = 3 if far else 1
	var to_player: Vector3 = near["pos"] - global_position
	to_player.y = 0.0
	var dist: float = to_player.length() if near["id"] != 0 else INF
	var sight: float = SIGHT[kind] * (2.0 if alert > 0.0 else 1.0) * world.sight_scale()
	var hunting: bool = dist > 0.01 and dist < sight and near["pos"].distance_to(lair) < Balance.GREAT_LEASH and world.town_at(near["pos"]) == ""
	if health < max_health():
		health = minf(health + Balance.GREAT_MEND[kind - Kind.TUSK] * delta * (1.0 if hunting else Balance.GREAT_REST_MEND), max_health())
		if health >= max_health():
			harm.clear()
	if hunting and tell(near["id"], "seen", 120.0):
		world._notice(near["id"], "%s has seen you" % creature_name())

	if not hunting:
		wind = 0.0
		var home: Vector3 = lair - global_position
		home.y = 0.0
		if home.length() > 5.0:
			dir = home.normalized()
			gait = Gait.WALK
			timer = 1.0
		else:
			timer -= delta
			if timer <= 0.0:
				gait = Gait.WALK if rng.randf() < 0.4 else Gait.IDLE
				var a: float = rng.randf() * TAU
				dir = Vector3(cos(a), 0.0, sin(a))
				timer = rng.randf_range(2.0, 5.0)
	else:
		dir = to_player.normalized()
		if wind > 0.0:
			gait = Gait.REAR
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
			wind -= delta
			if wind <= 0.0:
				gait = Gait.IDLE
				_lunge()
				for id in world._peers_near(global_position, reach() + Balance.GREAT_SWEEP):
					world.combat.wild_hit(id, bite(), "%s strikes you" % creature_name(), global_position, index)
		elif dist < reach():
			gait = Gait.IDLE
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
			if bite_timer <= 0.0:
				bite_timer = ATTACK_INTERVAL
				wind = windup()
				gait = Gait.REAR
				_rear()
		else:
			gait = Gait.RUN

	if gait != Gait.IDLE and gait != Gait.REAR and reel <= 0.0:
		var speed: float = RUN_SPEED[kind] if gait == Gait.RUN else WALK_SPEED[kind]
		var ahead: Vector3 = global_position + dir * 2.5
		if terrain.height_at(ahead.x, ahead.z) < 0.4:
			speed = 0.0
			gait = Gait.IDLE
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 8.0 * delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0


## Server: what a tame animal does. Guard first, then follow or wait.
func _tame_brain(delta: float) -> void:
	if not kind in PREY:
		# In a war it goes for the nearest of its owner's enemies.
		var enemy: int = world.nearest_enemy(self, stay_at if staying else global_position, Balance.STAY_GUARD if staying else Balance.PET_WAR_SIGHT)
		if enemy != 0:
			_fight_player(enemy, delta)
			return
		wind = 0.0
		# Told to stay, it guards its spot and does not go looking further.
		var foe = world.nearest_threat(stay_at, Balance.STAY_GUARD) if staying else world.nearest_threat(global_position, 9.0)
		if foe != null:
			var to_foe: Vector3 = foe.global_position - global_position
			to_foe.y = 0.0
			dir = to_foe.normalized()
			if to_foe.length() < reach():
				gait = Gait.IDLE
				rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
				if bite_timer <= 0.0:
					bite_timer = ATTACK_INTERVAL
					_lunge()
					if foe.take_damage(bite() * 1.5):
						world.pet_kill(owner_id, foe)
			else:
				gait = Gait.RUN
			return

	if staying:
		# Back to its spot after a fight, or after being pushed off it.
		var back: Vector3 = stay_at - global_position
		back.y = 0.0
		if back.length() > 1.5:
			dir = back.normalized()
			gait = Gait.RUN if back.length() > 6.0 else Gait.WALK
		else:
			gait = Gait.IDLE
		return
	var home = world.player_position(owner_id)
	if home == null:
		gait = Gait.IDLE
		return
	var to_owner: Vector3 = home - global_position
	to_owner.y = 0.0
	var d: float = to_owner.length()
	if d > 45.0:
		# Hopelessly left behind: catch up in one go.
		global_position = home + Vector3(2.0, 0.6, 2.0)
		gait = Gait.IDLE
	elif d > 4.5:
		dir = to_owner.normalized()
		gait = Gait.RUN if d > 9.0 else Gait.WALK
	else:
		gait = Gait.IDLE


## Server: a tame animal closes with one of its owner's enemies, draws back,
## and strikes, as a wild one would.
func _fight_player(enemy: int, delta: float) -> void:
	var to_enemy: Vector3 = world.player_position(enemy) - global_position
	to_enemy.y = 0.0
	dir = to_enemy.normalized()
	if wind > 0.0:
		gait = Gait.REAR
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
		wind -= delta
		if wind <= 0.0:
			gait = Gait.IDLE
			_lunge()
			if to_enemy.length() < reach() + Balance.CREATURE_STRIKE_SLACK:
				world.combat.hurt(enemy, bite(), "%s's %s attacks you" % [world._owner_name(owner_key), NAME[kind].to_lower()], global_position)
	elif to_enemy.length() < reach():
		gait = Gait.IDLE
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
		if bite_timer <= 0.0:
			bite_timer = ATTACK_INTERVAL
			wind = windup()
			gait = Gait.REAR
			_rear()
	else:
		gait = Gait.RUN


## The thud of a hit and the animal's cry.
func _cry() -> void:
	var at: Vector3 = global_position + Vector3(0.0, 0.7, 0.0)
	Sounds.play_at(self, at, "hit", -4.0)
	Sounds.play_at(self, at, ["bleat", "squeal", "yelp", "yelp", "squeal", "squeal", "bleat", "bleat", "yelp", "squeal", "squeal", "bleat", "yelp", "grunt", "bleat", "growl"][kind], -6.0, VOICE_PITCH[kind])


## Growls when a predator starts a charge, and the odd grunt or howl.
func _voice(delta: float) -> void:
	growl_wait = maxf(growl_wait - delta, 0.0)
	var wild_hunter: bool = not kind in PREY and owner_id == 0
	if gait != last_gait:
		if gait == Gait.RUN and wild_hunter and growl_wait <= 0.0:
			growl_wait = 4.0
			# A shadowcat's is a thin, high snarl.
			Sounds.play_at(self, global_position, "grunt" if kind in [Kind.BOAR, Kind.RAM, Kind.TUSK, Kind.HORN] else "growl", -2.0, VOICE_PITCH[kind], 55.0)
		last_gait = gait
	if gait >= Gait.DEAD or not wild_hunter:
		return
	voice_timer -= delta
	if voice_timer <= 0.0:
		if kind == Kind.BOAR:
			voice_timer = rng.randf_range(9.0, 26.0)
			Sounds.play_at(self, global_position, "grunt", -10.0, 1.0, 30.0)
		elif kind in GREAT:
			# A great beast is heard from a long way off.
			voice_timer = rng.randf_range(20.0, 45.0)
			Sounds.play_at(self, global_position, "growl", -3.0, VOICE_PITCH[kind], 170.0)
		else:
			voice_timer = rng.randf_range(50.0, 150.0)
			# Wolves howl; a shadowcat makes no sound until it comes.
			if kind == Kind.WOLF and world.is_night():
				Sounds.play_at(self, global_position, "howl", -8.0, 1.0, 170.0, 0.12)


func _animate(delta: float, voice_delta: float = delta) -> void:
	_voice(voice_delta)
	var stride: float = 0.0
	var offsets: Array = WALK_FEET if kind != Kind.DRAKE else TROT_FEET
	if gait == Gait.WALK:
		phase += delta * 6.5
		stride = 0.45
	elif gait == Gait.RUN:
		phase += delta * 16.0
		stride = 0.75
		offsets = GALLOP_FEET if kind != Kind.DRAKE else TROT_FEET
	for i in legs.size():
		var offset: float = offsets[i] * TAU
		# Forelegs catch the landing while the rear hocks push off.
		var drive := sin(phase + offset)
		var extension := 1.0 + 0.19 * running * drive * (1.0 if i < 2 else -1.0)
		legs[i].rotation.x = lerp_angle(legs[i].rotation.x, drive * stride * extension, 1.0 - exp(-12.0 * delta))
		# The lower leg folds back as the leg swings forward, and further
		# at a gallop, where each foot is snatched up off the ground.
		var fold: float = 1.5 if gait != Gait.RUN else 2.0
		knees[i].rotation.x = lerp_angle(knees[i].rotation.x, -maxf(cos(phase + offset), 0.0) * stride * fold, 1.0 - exp(-12.0 * delta))
	if gait >= Gait.DEAD:
		return
	# A bear at its den in den time, standing still, is asleep: it lies
	# on its belly with its legs out and its head down. Each game works
	# this out for itself from what it is already told.
	var lying: bool = kind == Kind.BEAR and gait == Gait.IDLE and owner_id == 0 and den_time() and global_position.distance_to(lair) < 8.0
	down = move_toward(down, 1.0 if lying else 0.0, delta * (0.8 if lying else 2.5))
	if down > 0.0:
		for i in legs.size():
			legs[i].rotation.x = lerpf(legs[i].rotation.x, 1.35 if i < 2 else -1.35, down)
	idle_time += delta
	var moving: float = stride / 0.75
	running = move_toward(running, 1.0 if gait == Gait.RUN else 0.0, delta * 3.0)
	# Walking, the body dips twice a stride, once for each step of the
	# front legs. Galloping, it bounds once a stride, rocking nose-down as
	# the front feet land and nose-up as the hind feet drive it on.
	var bob: float = absf(sin(phase)) * 0.035 * moving * (1.0 - running) + (0.5 + 0.5 * sin(phase - 0.4)) * 0.07 * running
	model.rotation.z = lerpf(model.rotation.z, 0.038 * sin(phase) * moving * (1.0-running), 1.0-exp(-8.0*delta))
	model.position.y = bob - down * 0.5 * model.scale.y
	if kind == Kind.DRAKE:
		# No gallop: the body swings from side to side with each pair of legs.
		model.position.y = absf(sin(phase)) * 0.015 * moving - down * 0.5 * model.scale.y
		model.rotation.y = sin(phase) * 0.14 * moving
		# Folded sails flex with the shoulder and fan on a run.
		for i in sails.size():
			sails[i].rotation.z = (-1.0 if i == 0 else 1.0) * (0.12 + 0.06 * sin(breath) - running * (0.44 + 0.13 * sin(phase)))
	else:
		model.rotation.x = lerp_angle(model.rotation.x, sin(phase + 1.2) * 0.07 * running, 10.0 * delta)
	# It breathes: slowly standing, quickly after running.
	breath += delta * (1.4 + 4.5 * running + 1.2 * moving)
	if body != null:
		var swell: float = sin(breath) * (0.012 + 0.018 * running)
		body.scale = Vector3(1.0 + swell, 1.0 + swell * 0.4, 1.0)
	var look: float = sin(idle_time * 0.31 + index) * sin(idle_time * 0.13 + index * 2.0)
	var graze: float = 0.0
	if kind in [Kind.DEER, Kind.BOAR, Kind.HARE, Kind.RAM, Kind.ELK, Kind.MOSSBACK, Kind.LANTERN] and gait == Gait.IDLE and sin(idle_time * 0.17 + index * 1.7) > 0.35:
		graze = 0.95 if kind in [Kind.DEER, Kind.ELK, Kind.LANTERN] else (0.5 if kind == Kind.MOSSBACK else 0.3)
	# The head is held steady against the body's rocking, and stretched
	# out and low at a run.
	var nod: float = sin(phase * 2.0) * 0.05 * moving * (1.0 - running) - sin(phase + 1.2) * 0.05 * running
	head.rotation.x = lerp_angle(head.rotation.x, nod - graze - 0.15 * running - 0.55 * down, 3.0 * delta + 6.0 * running * delta)
	head.rotation.y = lerp_angle(head.rotation.y, look * 0.5 * (1.0 - moving) * (1.0 - graze) * (1.0 - down), 3.0 * delta)
	tail.rotation.y = sin(idle_time * (2.0 + 6.0 * moving) + index) * (0.25 + 0.2 * moving) * (1.0 - 0.6 * running)
	if kind in [Kind.DEER, Kind.ELK, Kind.LANTERN]:
		# A deer in flight raises its tail and shows the white beneath.
		tail.rotation.x = lerp_angle(tail.rotation.x, -1.3 * running, 6.0 * delta)
	elif kind in [Kind.WOLF, Kind.CAT, Kind.SNOWCAT, Kind.PALE]:
		tail.rotation.x = 0.5 * moving
	else:
		tail.rotation.x = 0.0
	# Hunters lay their ears back when they charge; the rest flick them now and then.
	var pinned: float = 0.7 * running if not kind in PREY and owner_id == 0 else 0.0
	for i in ears.size():
		var flick: float = maxf(sin(idle_time * 0.9 + index + i * 2.3) - 0.93, 0.0) * 6.0
		ears[i].rotation.x = lerp_angle(ears[i].rotation.x, ear_rest[i] - flick + pinned, 10.0 * delta)


## Stand, lie where it fell, or be gone, as `gait` says.
func _show_state() -> void:
	# A body can still be aimed at; it is solid until it is cleared away.
	shape.set_deferred("disabled", gait == Gait.GONE)
	if collapse != null:
		collapse.kill()
	model.rotation.x = 0.0
	if gait < Gait.DEAD:
		model.rotation.z = 0.0
		visible = true
	elif gait == Gait.DEAD:
		visible = true
		if label != null:
			label.visible = false
		collapse = create_tween()
		collapse.tween_property(model, "rotation:z", PI * 0.5, 0.35)
	else:
		visible = false


## A quick swell when hit.
func _pop() -> void:
	model.scale = _size() * 1.18
	create_tween().tween_property(model, "scale", _size(), 0.25)


## Draw back before a strike, for anyone watching to read.
func _rear() -> void:
	if world != null and world.hud != null and not is_tame():
		world.hud.warn_strike(self)
	var t := create_tween()
	t.tween_property(model, "position:z", 0.3, windup() * 0.8)


func _lunge() -> void:
	var t := create_tween()
	t.tween_property(model, "position:z", -0.45, 0.08)
	t.tween_property(model, "position:z", 0.0, 0.22)


## A wet, bright stuff that gives its own light: burning eyes, and the
## crystal of crests and horns.
func _burning(color: Color, energy: float) -> StandardMaterial3D:
	var key := "burning_%s_%.1f" % [color.to_html(), energy]
	if not Mat._cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color.darkened(0.35)
		m.roughness = 0.12
		m.clearcoat_enabled = true
		m.clearcoat_roughness = 0.05
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		Mat._cache[key] = m
	return Mat._cache[key]


## Where the skin over `rings` is at a distance `z` along it: the ring
## there, as [centre, half-width, half-height].
func _ring_at(rings: Array, z: float) -> Array:
	for i in rings.size() - 1:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		var az: float = (a[0] as Vector3).z
		var bz: float = (b[0] as Vector3).z
		if (z - az) * (z - bz) <= 0.0 and az != bz:
			var w: float = (z - az) / (bz - az)
			return [(a[0] as Vector3).lerp(b[0], w), lerpf(a[1], b[1], w), lerpf(a[2], b[2], w)]
	return [rings[0][0], rings[0][1], rings[0][2]]


## One shard of crystal: four-sided, sharp, standing along `rot`.
func _shard(parent: Node3D, pos: Vector3, height: float, rot: Vector3, material: Material) -> void:
	var white := Color.WHITE
	var mi: MeshInstance3D = Mat.add_mesh(parent, Mat.loft("shard", [
		[Vector3(0.0, 0.0, 0.0), 0.15, 0.26, white],
		[Vector3(0.0, 0.45, 0.0), 0.11, 0.18, white],
		[Vector3(0.0, 1.0, 0.0), 0.004, 0.008, white],
	], 4), material, pos, Vector3(height, height, height), rot)
	mi.extra_cull_margin = 0.1


## What makes each kind a thing out of a story, set on the body once it is
## built: a crest of glowing crystal down the back, long fangs, and horns
## of crystal on the brow, each where MYTH_* gives it to this kind.
func _mythic() -> void:
	var crystal: StandardMaterial3D = _burning(glow_color, 1.9)
	var crest: float = MYTH_CREST[kind]
	if crest > 0.0 and body_rings.size() >= 3:
		# From the neck back to the rump, tallest over the shoulders.
		var front: float = (body_rings[body_rings.size() - 1][0] as Vector3).z
		var back: float = (body_rings[0][0] as Vector3).z
		var count: int = 9
		for i in count:
			var u: float = i / float(count - 1)
			var z: float = lerpf(front, back, lerpf(0.1, 0.84, u))
			var ring: Array = _ring_at(body_rings, z)
			var tall: float = crest * lerpf(1.0, 0.4, u) * (0.75 if i == 0 else 1.0) * (1.15 if i % 2 == 1 else 0.9)
			var top: Vector3 = (ring[0] as Vector3) + Vector3(0.0, ring[2] - tall * 0.22, 0.0)
			_shard(model, top, tall, Vector3(0.45 + 0.25 * u, 0.0, 0.0), crystal)
			# A smaller one to either side over the shoulders.
			if i in [1, 2] and crest >= 0.12:
				for side in [-1.0, 1.0]:
					_shard(model, top + Vector3(ring[1] * 0.42 * side, -ring[2] * 0.1, 0.0), tall * 0.6, Vector3(0.5, 0.0, -0.55 * side), crystal)
	var fang: float = MYTH_FANG[kind]
	if fang > 0.0 and head_rings.size() >= 4:
		# Two long teeth from the upper jaw, behind the nose.
		var at: Array = head_rings[head_rings.size() - 3]
		var ivory: StandardMaterial3D = Mat.make(Color(0.93, 0.9, 0.8), 0.25)
		for side in [-1.0, 1.0]:
			var root: Vector3 = (at[0] as Vector3) + Vector3(at[1] * 0.62 * side, -at[2] * 0.55, 0.0)
			Mat.add_mesh(head, Mat.loft("fang", [
				[Vector3(0.0, 0.0, 0.0), 0.16, 0.2, Color.WHITE],
				[Vector3(0.0, -0.5, -0.03), 0.11, 0.14, Color.WHITE],
				[Vector3(0.0, -1.0, 0.1), 0.008, 0.01, Color.WHITE],
			], 6), ivory, root, Vector3(fang, fang, fang), Vector3(0.0, 0.0, 0.12 * side))
	var horn: float = MYTH_HORN[kind]
	if horn > 0.0 and head_rings.size() >= 3:
		# On the widest part of the skull, swept up and back.
		var widest: Array = head_rings[0]
		for ring in head_rings:
			if ring[1] > widest[1]:
				widest = ring
		for side in [-1.0, 1.0]:
			_shard(head, (widest[0] as Vector3) + Vector3(widest[1] * 0.5 * side, widest[2] * 0.78, 0.02), horn, Vector3(0.5, 0.0, -0.35 * side), crystal)


## One ring of a body's skin: height, distance back, half-width, half-height.
func _ring(y: float, z: float, rx: float, ry: float, top: Color, under: Color) -> Array:
	return [Vector3(0.0, y, z), rx, ry, top, under]


func _skin(key: String, rings: Array, parent: Node3D, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, sides: int = 14) -> MeshInstance3D:
	var mi: MeshInstance3D = Mat.add_mesh(parent, Mat.loft(key, rings, sides), Mat.shader(coat), pos, Vector3.ONE, rot)
	if key.ends_with("_body") and body_rings.is_empty():
		body_rings = rings
	elif key.ends_with("_head") and head_rings.is_empty():
		head_rings = rings
	if coat == FUR and coat_dye.a > 0:
		mi.set_instance_shader_parameter("coat_dye", coat_dye)
	if glow_power > 0.0 and coat == FUR:
		mi.set_instance_shader_parameter("glow_color", glow_color)
		mi.set_instance_shader_parameter("glow", glow_power)
		mi.set_instance_shader_parameter("glow_bands", glow_bands)
	if shag > 0.0:
		mi.set_instance_shader_parameter("shag", shag)
		# The hair stands out past the skin the mesh was measured by.
		mi.extra_cull_margin = 0.15
	if spots > 0.0:
		mi.set_instance_shader_parameter("spots", spots)
	return mi


## Four jointed legs. Hind legs have a heavier thigh and a hock set back.
## Deer, elk, boars and rams stand on hard, glossy hooves; the rest on
## broad furred paws with a dark pad and claws. `hind_foot` lays a long
## foot flat along the ground behind, as a hare's. `flank` is the colour of
## the body where the legs join it, so shoulder and haunch run into the
## trunk without a seam. `stout` thickens the lower leg: a bear has no
## slender shank or fetlock, and walks on the flat of a long hind foot.
func _add_legs(key: String, coat: Color, sock: Color, foot: Color, hip_y: float, upper: float, lower: float, thick: float, half_width: float, front_z: float, back_z: float, foot_size: float, hind_foot: float = 0.0, flank: Color = Color(0.0, 0.0, 0.0, 0.0), stout: float = 1.0, hind_flank: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	if flank.a == 0.0:
		flank = coat
	if hind_flank.a == 0.0:
		hind_flank = flank
	var bearish: bool = kind == Kind.BEAR or kind == Kind.MOTHER
	var mid: float = (1.0 + stout) * 0.5
	var hooved: bool = kind in [Kind.DEER, Kind.ELK, Kind.BOAR, Kind.RAM, Kind.TUSK, Kind.HORN, Kind.MOSSBACK, Kind.LANTERN]
	var horn := Mat.make(foot.darkened(0.25), 0.35)
	var claw := Mat.make(Color(0.16, 0.14, 0.12), 0.3)
	for n in 4:
		var front: bool = n < 2
		var side: float = 1.0 if n % 2 == 0 else -1.0
		var hip := Node3D.new()
		hip.position = Vector3(half_width * side, hip_y, front_z if front else back_z)
		model.add_child(hip)
		var kz: float = -0.02 if front else 0.09
		var bulk: float = 1.0 if front else 1.3
		var long_foot: bool = hind_foot > 0.0 and not front
		if long_foot:
			# A hare sits on folded hind legs: a big round thigh with the
			# knee carried forward, and the shank coming back to the heel.
			kz = -upper * 0.85
			bulk = 2.1
		var join: Color = flank if front else hind_flank
		# The top is tucked up inside the body and flares into it, as a
		# shoulder or a haunch does, so the leg grows out of the trunk
		# instead of being stuck on beside it.
		_skin("%s_upper_%s" % [key, front], [
			[Vector3(-0.45 * thick * side, thick * 2.9, 0.0), thick * 0.5 * bulk, thick * 1.0 * bulk, join],
			[Vector3(-0.22 * thick * side, thick * 1.5, 0.0), thick * 1.0 * bulk, thick * 1.7 * bulk, join],
			[Vector3(-0.05 * thick * side, thick * 0.3, 0.0), thick * 1.1 * bulk, thick * 1.8 * bulk, join],
			[Vector3(0.0, -upper * 0.35, kz * 0.2), thick * 1.0 * bulk, thick * 1.5 * bulk, join.lerp(coat, 0.6)],
			[Vector3(0.0, -upper * 0.75, kz * 0.7), thick * 0.78 * mid, thick * 1.0 * mid, coat],
			[Vector3(0.0, -upper, kz), thick * 0.66 * mid, thick * 0.78 * mid, coat],
		], hip, Vector3.ZERO, Vector3.ZERO, 12)
		var knee := Node3D.new()
		knee.position = Vector3(0.0, -upper, kz)
		hip.add_child(knee)
		# How far above its sole the foot begins: by the size of the foot,
		# so that small animals stand on the ground as the big ones do.
		var ankle: float = -lower + 0.06 * foot_size
		if long_foot:
			ankle = -lower + thick * 0.45
		elif not hooved:
			ankle = -lower + thick * 0.6 * foot_size * 0.75 + thick * 0.1
		_skin("%s_lower_%s" % [key, front], [
			[Vector3(0.0, 0.03, 0.0), thick * 0.7 * mid, thick * 0.82 * mid, coat],
			[Vector3(0.0, -lower * 0.25, -kz * 0.3), thick * 0.55 * stout, thick * 0.66 * stout, coat],
			[Vector3(0.0, -lower * 0.6, -kz * 0.6), thick * 0.44 * stout, thick * 0.52 * stout, sock],
			[Vector3(0.0, -lower * 0.75, -kz * 0.84), thick * 0.39 * stout, thick * 0.47 * stout, sock],
			# The fetlock or wrist: a small knot above the foot.
			[Vector3(0.0, ankle + 0.02, -kz - 0.005), thick * 0.5 * stout, thick * 0.6 * stout, sock],
			[Vector3(0.0, ankle - 0.005, -kz - 0.015), thick * 0.46 * stout, thick * 0.56 * stout, sock],
		], knee, Vector3.ZERO, Vector3.ZERO, 10)
		var toe := Vector3(0.0, ankle, -kz - 0.015)
		if long_foot:
			# A long hind foot lying flat, heel up behind.
			_skin("%s_hindfoot" % key, [
				[Vector3(0.0, 0.025, 0.025), thick * 0.55, thick * 0.5, sock],
				[Vector3(0.0, 0.008, -hind_foot * 0.3), thick * 0.7, thick * 0.4, sock],
				[Vector3(0.0, 0.004, -hind_foot * 0.75), thick * 0.75, thick * 0.36, foot],
				[Vector3(0.0, 0.004, -hind_foot), thick * 0.45, thick * 0.28, foot],
			], knee, toe, Vector3.ZERO, 10)
		elif hooved:
			# A hoof: a hard wedge, wider at the ground and sloping at the
			# front, cleft down the middle.
			var h: float = 0.075 * foot_size + thick * 0.15
			for half in [-1.0, 1.0]:
				_skin("%s_hoof_%.3f" % [key, thick], [
					[Vector3(0.0, 0.0, 0.0), thick * 0.24, thick * 0.4, foot],
					[Vector3(0.0, -h * 0.55, -h * 0.18), thick * 0.29, thick * 0.55, foot],
					[Vector3(0.0, -h, -h * 0.32), thick * 0.3, thick * 0.62, foot],
				], knee, toe + Vector3(half * thick * 0.21, 0.0, 0.0), Vector3.ZERO, 8).material_override = horn
		else:
			# A paw: broad and a little longer than wide, with the toes
			# spread at the front and a claw at the tip of each.
			var w: float = thick * 0.6 * foot_size
			if bearish:
				# A bear's foot is broad and flat, the hind one long, with
				# the heel on the ground behind the leg.
				var heel: float = 0.25 if front else 0.95
				_skin("%s_paw_%s" % [key, front], [
					[Vector3(0.0, -w * 0.3, w * heel), w * 0.6, w * 0.4, sock],
					[Vector3(0.0, -w * 0.1, w * heel * 0.4), w * 0.92, w * 0.6, sock],
					[Vector3(0.0, -w * 0.3, -w * 0.35), w * 1.05, w * 0.62, sock],
					[Vector3(0.0, -w * 0.5, -w * 0.9), w * 1.1, w * 0.46, sock],
					[Vector3(0.0, -w * 0.62, -w * 1.3), w * 0.85, w * 0.3, foot],
				], knee, toe, Vector3.ZERO, 12)
				for t in 5:
					var cx: float = (t - 2.0) * w * 0.36
					var back: float = absf(t - 2.0) * w * 0.07
					_skin("%s_claw" % key, [
						[Vector3(0.0, 0.0, 0.0), w * 0.075, w * 0.085, Color.WHITE],
						[Vector3(0.0, -w * 0.05, -w * 0.2), w * 0.055, w * 0.06, Color.WHITE],
						[Vector3(0.0, -w * 0.17, -w * 0.36), w * 0.012, w * 0.012, Color.WHITE],
					], knee, toe + Vector3(cx, -w * 0.52, -w * 1.42 + back), Vector3.ZERO, 6).material_override = claw
				legs.append(hip)
				knees.append(knee)
				continue
			_skin("%s_paw_%.3f" % [key, thick], [
				[Vector3(0.0, 0.0, 0.01), thick * 0.5, thick * 0.55, sock],
				[Vector3(0.0, -w * 0.45, -w * 0.25), w * 0.85, w * 0.7, sock],
				[Vector3(0.0, -w * 0.62, -w * 0.75), w * 0.95, w * 0.48, sock],
				[Vector3(0.0, -w * 0.66, -w * 1.15), w * 0.7, w * 0.3, foot],
			], knee, toe, Vector3.ZERO, 10)
			if kind in [Kind.WOLF, Kind.DRAKE]:
				for t in 4:
					var x: float = (t - 1.5) * w * 0.42
					Mat.add_mesh(knee, Mat.sphere(), claw, toe + Vector3(x, -w * 0.6, -w * 1.3), Vector3(w * 0.12, w * 0.1, w * 0.38))
		legs.append(hip)
		knees.append(knee)


## A leaf-shaped ear standing along its own Y axis, pale inside.
## A `round` one is a bear's: a thick furred half-moon.
func _ear(key: String, coat: Color, inner: Color, pos: Vector3, rot: Vector3, length: float, width: float, round: bool = false) -> void:
	var ear := Node3D.new()
	ear.position = pos
	ear.rotation = rot
	head.add_child(ear)
	ears.append(ear)
	ear_rest.append(rot.x)
	if round:
		_skin(key, [
			[Vector3(0.0, -length * 0.3, 0.0), width * 0.85, width * 0.5, coat, inner],
			[Vector3(0.0, length * 0.3, 0.0), width, width * 0.5, coat, inner],
			[Vector3(0.0, length * 0.75, 0.0), width * 0.82, width * 0.42, coat, inner],
			[Vector3(0.0, length, 0.0), width * 0.42, width * 0.26, coat, coat],
		], ear, Vector3.ZERO, Vector3.ZERO, 10)
		return
	_skin(key, [
		[Vector3(0.0, 0.0, 0.0), width * 0.8, width * 0.45, coat, inner],
		[Vector3(0.0, length * 0.3, 0.0), width, width * 0.4, coat, inner],
		[Vector3(0.0, length * 0.7, 0.01), width * 0.5, width * 0.22, coat, inner],
		[Vector3(0.0, length, 0.02), width * 0.08, width * 0.06, coat, coat],
	], ear, Vector3.ZERO, Vector3.ZERO, 8)


## A pair of eyes set into the head, each wet and glossy so it catches a
## point of light, in a dark rim of lid.
func _eyes(dye: Color, x: float, y: float, z: float, size: float, glow := 0.0) -> void:
	var lid := Mat.make(Color(0.05, 0.04, 0.035), 0.6)
	if MYTH_EYES[kind]:
		dye = glow_color
		glow = 1.85
	if not Mat._cache.has("beast_eye"):
		var lens := ShaderMaterial.new()
		lens.shader = preload("res://shaders/beast_eye.gdshader")
		Mat._cache["beast_eye"] = lens
	var hunter := kind in [Kind.CAT, Kind.SNOWCAT, Kind.PALE, Kind.DRAKE]
	var pupil := Vector2(4.5, 1.55) if hunter else Vector2(2.15, 2.15)
	if kind in [Kind.RAM, Kind.HORN]:
		pupil = Vector2(1.48, 4.8)
	var forward := 0.75 if hunter or kind == Kind.WOLF else 0.46
	for side in [-1.0, 1.0]:
		var at := Vector3(x * side, y, z)
		var width := size * 1.19
		Mat.add_mesh(head, Mat.sphere(), lid, at + Vector3(-side * 0.13, 0, 0.07) * width, Vector3(1.09, 1.1, 1.23) * width)
		var eye := Mat.add_mesh(head, Mat.sphere(), Mat._cache["beast_eye"], at, Vector3.ONE * width)
		eye.set_instance_shader_parameter("iris", Vector4(dye.r, dye.g, dye.b, glow))
		eye.set_instance_shader_parameter("gaze", Vector4(forward, side * sqrt(1.0 - forward * forward), pupil.x, pupil.y))
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _wet(color: Color, roughness: float = 0.12) -> StandardMaterial3D:
	var key := "wet_%s_%.2f" % [color.to_html(), roughness]
	if not Mat._cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		m.metallic_specular = 0.9
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.05
		Mat._cache[key] = m
	return Mat._cache[key]


## A damp nose at the tip of the muzzle, with two nostrils.
func _nose(pos: Vector3, size: Vector3, color: Color = Color(0.05, 0.045, 0.045)) -> void:
	Mat.add_mesh(head, Mat.sphere(), _wet(color, 0.3), pos, size)
	var hole := Mat.make(Color(0.01, 0.01, 0.01), 0.9)
	for side in [-1.0, 1.0]:
		Mat.add_mesh(head, Mat.sphere(), hole, pos + Vector3(size.x * 0.24 * side, -size.y * 0.05, -size.z * 0.42), Vector3(size.x * 0.22, size.y * 0.3, size.z * 0.2))


## A deer, or in other colours an elk, whose every one has antlers.
func _build_deer(key: String = "deer", coat: Color = Color(0.5, 0.33, 0.2), back: Color = Color(0.4, 0.26, 0.16), pale: Color = Color(0.82, 0.74, 0.62), sock: Color = Color(0.36, 0.25, 0.17), all_antlered: bool = false) -> void:
	var dark := Color(0.07, 0.06, 0.05)
	var white := Color(0.93, 0.91, 0.86)
	body = _skin(key + "_body", [
		_ring(1.0, 0.7, 0.05, 0.07, white, white),
		_ring(0.99, 0.6, 0.19, 0.22, back, white),
		_ring(0.97, 0.4, 0.25, 0.29, back, coat),
		_ring(0.95, 0.08, 0.24, 0.27, back, pale),
		_ring(0.93, -0.22, 0.26, 0.31, back, pale),
		_ring(0.97, -0.44, 0.22, 0.3, coat, pale),
		_ring(1.1, -0.58, 0.15, 0.2, coat, pale),
		_ring(1.28, -0.68, 0.105, 0.13, coat, pale),
	], model)
	# The neck's top and the head turn together.
	head = Node3D.new()
	head.position = Vector3(0.0, 1.28, -0.68)
	model.add_child(head)
	_skin(key + "_head", [
		_ring(-0.2, 0.11, 0.07, 0.08, coat, pale),
		_ring(-0.04, 0.02, 0.1, 0.125, coat, pale),
		_ring(0.16, -0.07, 0.095, 0.115, coat, pale),
		_ring(0.27, -0.13, 0.105, 0.115, coat, coat),
		_ring(0.29, -0.24, 0.1, 0.105, coat, coat),
		_ring(0.25, -0.36, 0.065, 0.07, coat, pale),
		_ring(0.23, -0.44, 0.05, 0.055, pale, pale),
		_ring(0.225, -0.475, 0.038, 0.04, dark, dark),
	], head)
	_eyes(Color("905631"), 0.092, 0.31, -0.25, 0.05)
	_nose(Vector3(0.0, 0.232, -0.472), Vector3(0.075, 0.052, 0.04))
	_ear(key + "_ear", coat, pale, Vector3(0.09, 0.36, -0.13), Vector3(-0.25, 0.0, -0.75), 0.21, 0.06)
	_ear(key + "_ear", coat, pale, Vector3(-0.09, 0.36, -0.13), Vector3(-0.25, 0.0, 0.75), 0.21, 0.06)
	var lantern: bool = key == "lantern"
	if all_antlered:
		# An elk's neck is heavy with a dark, shaggy mane that hangs below
		# the throat; a lanternstag's is a pale beard of long winter hair.
		var mane: Color = pale if lantern else sock
		_skin(key + "_mane", [
			_ring(0.98, -0.4, 0.2, 0.3, back if lantern else mane, mane),
			_ring(1.08, -0.54, 0.175, 0.28 if lantern else 0.27, back if lantern else mane, mane),
			_ring(1.24, -0.65, 0.135, 0.19, coat if lantern else mane, mane),
			_ring(1.34, -0.7, 0.085, 0.1, coat if lantern else mane, mane),
		], model)
	# Every other deer is a stag.
	if not juvenile and (all_antlered or index % 2 == 0):
		var bone := Color(0.72, 0.64, 0.5) if not lantern else Color(0.84, 0.86, 0.82)
		var tines: Array = [[0.08, -1.3, 0.2], [0.22, -0.9, 0.2], [0.38, -0.5, 0.16]]
		# A lanternstag's antlers rise tall and close like a lyre, and every
		# point ends in a bead of cold light: a herd on the moor at night is
		# seen as a drift of small lamps.
		var glow := StandardMaterial3D.new()
		if lantern:
			tines = [[0.1, -1.15, 0.17], [0.24, -0.75, 0.2], [0.4, -0.45, 0.16], [0.5, 0.55, 0.11]]
			glow.albedo_color = Color(0.7, 1.0, 0.92)
			glow.emission_enabled = true
			glow.emission = Color(0.35, 1.0, 0.85)
			glow.emission_energy_multiplier = 3.0
		else:
			# Every stag and elk carries a little of the same light.
			glow.albedo_color = glow_color.lightened(0.4)
			glow.emission_enabled = true
			glow.emission = glow_color
			glow.emission_energy_multiplier = 2.2
		for side in [-1.0, 1.0]:
			var antler := Node3D.new()
			antler.position = Vector3(0.055 * side, 0.37, -0.17)
			antler.rotation = Vector3(0.25, 0.0, -0.5 * side)
			head.add_child(antler)
			if lantern:
				antler.scale = Vector3.ONE * 1.45
				antler.rotation = Vector3(0.05, 0.0, -0.22 * side)
			elif all_antlered:
				# An elk's rack is far bigger, swept back over its shoulders.
				antler.scale = Vector3.ONE * 1.6
				antler.rotation = Vector3(0.55, 0.0, -0.45 * side)
			_skin("antler_beam", [
				[Vector3(0.0, 0.0, 0.0), 0.022, 0.022, bone],
				[Vector3(0.0, 0.2, 0.05), 0.018, 0.018, bone],
				[Vector3(0.0, 0.4, -0.02), 0.014, 0.014, bone],
				[Vector3(0.0, 0.56, -0.14), 0.005, 0.005, bone],
			], antler, Vector3.ZERO, Vector3.ZERO, 6)
			for tine in tines:
				_skin("%s_tine_%.2f" % ["lantern" if lantern else "antler", tine[2]], [
					[Vector3(0.0, 0.0, 0.0), 0.014, 0.014, bone],
					[Vector3(0.0, tine[2] * 0.6, 0.0), 0.01, 0.01, bone],
					[Vector3(0.0, tine[2], 0.02), 0.003, 0.003, bone],
				], antler, Vector3(0.0, tine[0], 0.01), Vector3(tine[1], 0.0, 0.0), 6)
				var tip: Vector3 = Vector3(0.0, tine[0], 0.01) + Basis(Vector3.RIGHT, tine[1]) * Vector3(0.0, tine[2], 0.02)
				Mat.add_mesh(antler, Mat.sphere(), glow, tip, Vector3.ONE * (0.02 if lantern else 0.016))
			Mat.add_mesh(antler, Mat.sphere(), glow, Vector3(0.0, 0.56, -0.14), Vector3.ONE * (0.024 if lantern else 0.018))
	tail = Node3D.new()
	tail.position = Vector3(0.0, 1.06, 0.66)
	model.add_child(tail)
	_skin(key + "_tail", [
		_ring(0.0, -0.02, 0.04, 0.035, coat, white),
		_ring(-0.07, 0.05, 0.05, 0.035, coat, white),
		_ring(-0.16, 0.08, 0.015, 0.012, coat, white),
	], tail, Vector3.ZERO, Vector3.ZERO, 8)
	_add_legs(key, coat, sock, dark, 0.88, 0.42, 0.46, 0.085, 0.14, -0.36, 0.42, 1.0, 0.0, back.lerp(coat, 0.35))


func _build_boar(key: String = "boar", shade: Color = Color.WHITE) -> void:
	var coat := Color(0.4, 0.3, 0.22) * shade
	var back := Color(0.24, 0.18, 0.14) * shade
	var under := Color(0.47, 0.37, 0.28) * shade
	var snout := Color(0.45, 0.33, 0.3)
	var dark := Color(0.06, 0.05, 0.04)
	var ivory := Color(0.92, 0.88, 0.76)
	body = _skin(key + "_body", [
		_ring(0.7, 0.68, 0.05, 0.06, back, coat),
		_ring(0.7, 0.58, 0.2, 0.22, back, coat),
		_ring(0.67, 0.36, 0.28, 0.3, back, under),
		_ring(0.65, 0.05, 0.3, 0.31, back, under),
		_ring(0.71, -0.26, 0.3, 0.37, back, under),
		_ring(0.7, -0.48, 0.26, 0.33, back, coat),
	], model)
	# A ridge of bristles along the back.
	_skin(key + "_ridge", [
		_ring(0.92, 0.5, 0.015, 0.03, back, back),
		_ring(0.94, 0.1, 0.025, 0.05, back, back),
		_ring(1.06, -0.28, 0.03, 0.06, back, back),
		_ring(0.97, -0.58, 0.02, 0.04, back, back),
	], model, Vector3.ZERO, Vector3.ZERO, 8)
	head = Node3D.new()
	head.position = Vector3(0.0, 0.68, -0.48)
	model.add_child(head)
	_skin(key + "_head", [
		_ring(0.02, 0.22, 0.2, 0.24, back, coat),
		_ring(0.02, 0.04, 0.255, 0.32, back, coat),
		_ring(-0.04, -0.16, 0.21, 0.25, coat, coat),
		_ring(-0.11, -0.34, 0.14, 0.16, coat, coat),
		_ring(-0.16, -0.48, 0.09, 0.095, coat, under),
		_ring(-0.17, -0.54, 0.085, 0.085, snout, snout),
		_ring(-0.17, -0.56, 0.07, 0.07, dark, dark),
	], head)
	_eyes(Color("905631"), 0.165, 0.03, -0.26, 0.04)
	_nose(Vector3(0.0, -0.17, -0.562), Vector3(0.16, 0.135, 0.03), Color(0.3, 0.22, 0.21))
	_ear(key + "_ear", coat, back, Vector3(0.15, 0.2, -0.1), Vector3(-0.3, 0.0, -0.7), 0.15, 0.065)
	_ear(key + "_ear", coat, back, Vector3(-0.15, 0.2, -0.1), Vector3(-0.3, 0.0, 0.7), 0.15, 0.065)
	for side in [-1.0, 1.0]:
		_skin(key + "_tusk", [
			[Vector3(0.0, 0.0, 0.0), 0.02, 0.02, ivory],
			[Vector3(0.0, 0.06, -0.015), 0.016, 0.016, ivory],
			[Vector3(0.0, 0.12, 0.01), 0.004, 0.004, ivory],
		], head, Vector3(0.085 * side, -0.2, -0.45), Vector3(0.2, 0.0, -0.45 * side), 6)
	tail = Node3D.new()
	tail.position = Vector3(0.0, 0.74, 0.68)
	model.add_child(tail)
	_skin(key + "_tail", [
		_ring(0.0, -0.02, 0.02, 0.02, coat, coat),
		_ring(-0.12, 0.05, 0.013, 0.013, coat, coat),
		_ring(-0.22, 0.06, 0.03, 0.025, back, back),
		_ring(-0.28, 0.06, 0.006, 0.006, back, back),
	], tail, Vector3.ZERO, Vector3.ZERO, 6)
	_add_legs(key, coat, back, dark, 0.48, 0.24, 0.24, 0.085, 0.18, -0.3, 0.42, 1.0, 0.0, back.lerp(under, 0.3))


## A shadowcat: long, low, and near black, with eyes that show in the dark.
## In other colours, a snowcat.
func _build_cat(key: String = "cat", coat: Color = Color(0.07, 0.07, 0.09), back: Color = Color(0.035, 0.035, 0.05), pale: Color = Color(0.13, 0.13, 0.16), dark: Color = Color(0.02, 0.02, 0.02), eye_color: Color = Color(0.55, 1.0, 0.45), glow: float = 1.4) -> void:
	# A snowcat is thick-furred and marked with rosettes.
	var snowy: bool = key != "cat"
	shag = 0.3 if snowy else 0.0
	spots = 1.0 if snowy else 0.0
	body = _skin(key + "_body", [
		_ring(0.66, 0.72, 0.04, 0.05, back, coat),
		_ring(0.67, 0.6, 0.13, 0.15, back, coat),
		_ring(0.66, 0.4, 0.17, 0.19, back, pale),
		_ring(0.63, 0.1, 0.155, 0.17, back, pale),
		_ring(0.62, -0.22, 0.18, 0.22, back, pale),
		_ring(0.66, -0.46, 0.18, 0.23, coat, pale),
		_ring(0.74, -0.6, 0.15, 0.17, coat, pale),
	], model, Vector3.ZERO, Vector3.ZERO, 18)
	head = Node3D.new()
	head.position = Vector3(0.0, 0.74, -0.6)
	model.add_child(head)
	# A short, broad head: round skull, wide cheeks, and a blunt muzzle
	# with a pad of whiskers on either side of the nose.
	_skin(key + "_head", [
		_ring(-0.09, 0.12, 0.11, 0.12, coat, pale),
		_ring(0.0, 0.02, 0.165, 0.175, coat, pale),
		_ring(0.055, -0.1, 0.172, 0.16, coat, pale),
		_ring(0.065, -0.19, 0.14, 0.125, coat, pale),
		_ring(0.03, -0.255, 0.1, 0.088, coat, pale),
		_ring(0.01, -0.31, 0.082, 0.07, pale, pale),
		_ring(0.005, -0.34, 0.05, 0.042, pale, pale),
	], head, Vector3.ZERO, Vector3.ZERO, 16)
	for side in [-1.0, 1.0]:
		_skin(key + "_pad", [
			[Vector3(0.0, 0.0, 0.05), 0.03, 0.03, pale],
			[Vector3(0.0, 0.0, 0.0), 0.047, 0.042, pale],
			[Vector3(0.0, -0.004, -0.035), 0.03, 0.028, pale],
		], head, Vector3(0.036 * side, -0.012, -0.31), Vector3.ZERO, 8)
	# The chin, under the pads.
	_skin(key + "_chin", [
		[Vector3(0.0, 0.0, 0.1), 0.06, 0.03, pale],
		[Vector3(0.0, -0.01, 0.0), 0.05, 0.032, pale],
		[Vector3(0.0, 0.0, -0.045), 0.025, 0.02, pale],
	], head, Vector3(0.0, -0.055, -0.27), Vector3.ZERO, 8)
	# Pale green eyes that glow: at night they are seen before the cat is.
	_eyes(eye_color, 0.086, 0.115, -0.251, 0.047, glow)
	_nose(Vector3(0.0, 0.03, -0.345), Vector3(0.05, 0.036, 0.03), dark if key == "cat" else Color(0.42, 0.27, 0.26))
	_ear(key + "_ear", coat, pale, Vector3(0.11, 0.2, -0.08), Vector3(-0.1, 0.4, -0.35), 0.09, 0.055)
	_ear(key + "_ear", coat, pale, Vector3(-0.11, 0.2, -0.08), Vector3(-0.1, -0.4, 0.35), 0.09, 0.055)
	# A long tail, carried low.
	tail = Node3D.new()
	tail.position = Vector3(0.0, 0.66, 0.7)
	model.add_child(tail)
	# A snowcat's tail is as thick as its leg, to wrap round it in the cold.
	var fat: float = 1.9 if snowy else 1.0
	_skin(key + "_tail", [
		_ring(0.0, -0.04, 0.04 * fat, 0.045 * fat, back, coat),
		_ring(-0.14, 0.16, 0.04 * fat, 0.042 * fat, back, coat),
		_ring(-0.3, 0.4, 0.036 * fat, 0.038 * fat, coat, coat),
		_ring(-0.36, 0.66, 0.034 * fat, 0.036 * fat, coat, coat),
		_ring(-0.3, 0.84, 0.012 * fat, 0.012 * fat, back, back),
	], tail, Vector3.ZERO, Vector3.ZERO, 10)
	_add_legs(key, coat, pale, coat, 0.56, 0.28, 0.28, 0.075 * (1.15 if snowy else 1.0), 0.11, -0.4, 0.5, 1.35, 0.0, back.lerp(pale, 0.3))
	shag = 0.0
	spots = 0.0


## A hare: small, round-backed, with long ears and long hind legs.
func _build_hare() -> void:
	var coat := Color(0.5, 0.4, 0.28)
	var back := Color(0.36, 0.29, 0.21)
	var pale := Color(0.85, 0.8, 0.7)
	var dark := Color(0.06, 0.05, 0.04)
	var white := Color(0.94, 0.93, 0.9)
	# Low in front and high behind: the back arches up over the haunches.
	body = _skin("hare_body", [
		_ring(0.160, 0.27, 0.04, 0.05, back, coat),
		_ring(0.185, 0.2, 0.1, 0.125, back, pale),
		_ring(0.215, 0.08, 0.118, 0.155, back, pale),
		_ring(0.205, -0.05, 0.1, 0.122, back, pale),
		_ring(0.205, -0.15, 0.082, 0.098, coat, pale),
		_ring(0.250, -0.22, 0.058, 0.068, coat, pale),
	], model, Vector3.ZERO, Vector3.ZERO, 16)
	head = Node3D.new()
	head.position = Vector3(0.0, 0.29, -0.24)
	model.add_child(head)
	_skin("hare_head", [
		_ring(-0.03, 0.05, 0.052, 0.058, coat, pale),
		_ring(0.015, -0.02, 0.068, 0.074, coat, pale),
		_ring(0.025, -0.08, 0.06, 0.064, coat, pale),
		_ring(0.01, -0.13, 0.044, 0.045, coat, pale),
		_ring(-0.005, -0.16, 0.032, 0.03, pale, pale),
		_ring(-0.008, -0.175, 0.02, 0.018, pale, pale),
	], head, Vector3.ZERO, Vector3.ZERO, 12)
	# Big eyes set on the sides of the head, each in a pale ring.
	for side in [-1.0, 1.0]:
		Mat.add_mesh(head, Mat.sphere(), Mat.make(Color(0.62, 0.53, 0.4), 0.9), Vector3(0.049 * side, 0.04, -0.068), Vector3(0.03, 0.04, 0.045))
	_eyes(Color("975134"), 0.056, 0.04, -0.07, 0.031)
	_nose(Vector3(0.0, 0.0, -0.176), Vector3(0.028, 0.02, 0.018), Color(0.4, 0.26, 0.24))
	_ear("hare_ear", coat, Color(0.74, 0.58, 0.5), Vector3(0.028, 0.09, 0.0), Vector3(-0.3, 0.0, -0.16), 0.2, 0.034)
	_ear("hare_ear", coat, Color(0.74, 0.58, 0.5), Vector3(-0.028, 0.09, 0.0), Vector3(-0.3, 0.0, 0.16), 0.2, 0.034)
	# Black tips to the ears.
	for ear in ears:
		_skin("hare_ear_tip", [
			[Vector3(0.0, 0.0, 0.0), 0.02, 0.009, dark],
			[Vector3(0.0, 0.03, 0.004), 0.012, 0.006, dark],
			[Vector3(0.0, 0.055, 0.008), 0.003, 0.003, dark],
		], ear, Vector3(0.0, 0.15, 0.011), Vector3.ZERO, 6)
	tail = Node3D.new()
	tail.position = Vector3(0.0, 0.22, 0.26)
	model.add_child(tail)
	_skin("hare_tail", [
		_ring(0.0, -0.02, 0.03, 0.03, white, white),
		_ring(0.015, 0.03, 0.042, 0.042, dark.lerp(back, 0.5), white),
		_ring(0.01, 0.07, 0.01, 0.01, white, white),
	], tail, Vector3.ZERO, Vector3.ZERO, 8)
	_add_legs("hare", coat, coat, back, 0.145, 0.07, 0.075, 0.031, 0.062, -0.15, 0.1, 1.2, 0.14, back.lerp(pale, 0.1), 1.35, back)


## A bear: heavy, high at the shoulder, with a broad head and small ears.
func _build_bear(key: String = "bear", shade: Color = Color.WHITE) -> void:
	var coat := Color(0.25, 0.16, 0.095) * shade
	var back := Color(0.17, 0.11, 0.07) * shade
	var under := Color(0.2, 0.13, 0.08) * shade
	# The hump and shoulders are grizzled: long guard hairs with pale tips.
	var grizzle := Color(0.95, 0.42, 0.08) if emberhide else Color(0.3, 0.205, 0.125) * shade
	var leg := Color(0.13, 0.085, 0.055) * shade
	var muzzle := Color(0.5, 0.38, 0.25) * shade.lerp(Color.WHITE, 0.6)
	var dark := Color(0.05, 0.04, 0.035)
	shag = 1.0
	# High at the shoulder, where a hump of muscle stands over the forelegs;
	# the back falls away from it to a round rump, and the neck comes
	# forward and down to a head carried low.
	body = _skin(key + "_body", [
		_ring(0.86, 0.94, 0.09, 0.11, back, coat),
		_ring(0.9, 0.82, 0.3, 0.33, back, coat),
		_ring(0.92, 0.56, 0.41, 0.43, back, under),
		_ring(0.88, 0.14, 0.43, 0.43, back, under),
		_ring(0.95, -0.24, 0.42, 0.5, grizzle, under),
		_ring(1.04, -0.52, 0.39, 0.52, grizzle, under),
		_ring(1.01, -0.78, 0.3, 0.37, grizzle, coat),
		_ring(0.96, -0.98, 0.23, 0.26, coat, coat),
	], model, Vector3.ZERO, Vector3.ZERO, 22)
	head = Node3D.new()
	head.position = Vector3(0.0, 0.94, -0.96)
	model.add_child(head)
	shag = 0.45
	# A broad skull with heavy cheeks, a brow that drops to a long, pale,
	# square muzzle.
	_skin(key + "_head", [
		_ring(0.02, 0.16, 0.2, 0.22, coat, coat),
		_ring(0.05, 0.0, 0.255, 0.25, coat, coat),
		_ring(0.05, -0.15, 0.235, 0.22, coat, coat),
		_ring(0.02, -0.26, 0.18, 0.165, coat, coat),
		_ring(-0.035, -0.34, 0.125, 0.115, muzzle, muzzle),
		_ring(-0.06, -0.46, 0.11, 0.1, muzzle, muzzle),
		_ring(-0.065, -0.56, 0.1, 0.09, muzzle, muzzle),
		_ring(-0.065, -0.61, 0.07, 0.06, muzzle.darkened(0.4), muzzle.darkened(0.3)),
	], head, Vector3.ZERO, Vector3.ZERO, 18)
	# The lower jaw, set a little apart so the mouth shows as a dark line.
	_skin(key + "_jaw", [
		_ring(-0.1, -0.2, 0.13, 0.07, coat, coat),
		_ring(-0.13, -0.38, 0.09, 0.045, muzzle.darkened(0.25), muzzle.darkened(0.35)),
		_ring(-0.135, -0.54, 0.07, 0.035, muzzle.darkened(0.25), muzzle.darkened(0.35)),
	], head, Vector3.ZERO, Vector3.ZERO, 10)
	Mat.add_mesh(head, Mat.sphere(), Mat.make(Color(0.03, 0.02, 0.02), 0.8), Vector3(0.0, -0.112, -0.43), Vector3(0.17, 0.02, 0.3))
	_eyes(Color("a86631"), 0.154, 0.1, -0.278, 0.047)
	_nose(Vector3(0.0, -0.035, -0.615), Vector3(0.12, 0.085, 0.07))
	_ear(key + "_ear", coat, back, Vector3(0.2, 0.2, 0.0), Vector3(-0.1, 0.0, -0.55), 0.1, 0.075, true)
	_ear(key + "_ear", coat, back, Vector3(-0.2, 0.2, 0.0), Vector3(-0.1, 0.0, 0.55), 0.1, 0.075, true)
	shag = 1.0
	# Long hair hangs from the throat and chest.
	_skin(key + "_ruff", [
		_ring(0.8, -0.3, 0.3, 0.3, coat, under),
		_ring(0.86, -0.62, 0.3, 0.34, coat, under),
		_ring(0.9, -0.86, 0.25, 0.28, coat, under),
		_ring(0.93, -1.0, 0.17, 0.18, coat, under),
	], model, Vector3.ZERO, Vector3.ZERO, 16)
	tail = Node3D.new()
	tail.position = Vector3(0.0, 0.98, 0.9)
	model.add_child(tail)
	_skin(key + "_tail", [
		_ring(0.0, -0.03, 0.06, 0.06, back, back),
		_ring(-0.04, 0.04, 0.05, 0.05, back, back),
		_ring(-0.07, 0.08, 0.01, 0.01, back, back),
	], tail, Vector3.ZERO, Vector3.ZERO, 8)
	shag = 0.7
	_add_legs(key, coat.lerp(leg, 0.35), leg, dark, 0.72, 0.36, 0.36, 0.15, 0.23, -0.52, 0.48, 1.75, 0.0, coat.lerp(grizzle, 0.25), 1.75, back.lerp(under, 0.5))
	shag = 0.0


## A ram: stocky and shaggy, with heavy horns that curl back and round.
func _build_ram(key: String = "ram", shade: Color = Color.WHITE) -> void:
	var coat := Color(0.5, 0.43, 0.33) * shade
	var back := Color(0.4, 0.33, 0.25) * shade
	var under := Color(0.74, 0.7, 0.61) * shade
	var face := Color(0.4, 0.33, 0.26) * shade
	var muzzle := Color(0.82, 0.79, 0.72)
	var dark := Color(0.06, 0.05, 0.04)
	var horn := Color(0.5, 0.42, 0.3)
	shag = 0.55
	# Deep in the chest, with a thick neck to carry the horns, and a pale
	# rump.
	body = _skin(key + "_body", [
		_ring(0.86, 0.62, 0.05, 0.06, under, under),
		_ring(0.86, 0.52, 0.2, 0.22, under, under),
		_ring(0.85, 0.3, 0.27, 0.3, back, under),
		_ring(0.83, 0.02, 0.275, 0.31, back, under),
		_ring(0.86, -0.26, 0.27, 0.34, back, under),
		_ring(0.93, -0.44, 0.22, 0.28, coat, coat),
		_ring(1.03, -0.55, 0.16, 0.2, coat, coat),
	], model, Vector3.ZERO, Vector3.ZERO, 18)
	shag = 0.0
	head = Node3D.new()
	head.position = Vector3(0.0, 1.03, -0.55)
	model.add_child(head)
	# A short, deep, wedge of a head: a broad brow between the horns, a
	# nose that curves down, and a white muzzle.
	_skin(key + "_head", [
		_ring(-0.1, 0.1, 0.11, 0.12, coat, coat),
		_ring(0.0, 0.0, 0.145, 0.155, coat, coat),
		_ring(0.015, -0.11, 0.128, 0.14, face, face),
		_ring(-0.03, -0.2, 0.098, 0.112, face, face),
		_ring(-0.09, -0.275, 0.074, 0.08, face.lerp(muzzle, 0.5), muzzle),
		_ring(-0.125, -0.32, 0.058, 0.056, muzzle, muzzle),
		_ring(-0.14, -0.345, 0.04, 0.036, muzzle, muzzle),
	], head, Vector3.ZERO, Vector3.ZERO, 16)
	# Amber eyes, set wide, with a dark bar of a pupil lying level.
	_eyes(Color("c17a2f"), 0.118, 0.045, -0.13, 0.04)
	_nose(Vector3(0.0, -0.135, -0.35), Vector3(0.06, 0.04, 0.03), Color(0.12, 0.1, 0.09))
	_ear(key + "_ear", coat, face, Vector3(0.14, 0.0, 0.03), Vector3(-0.2, 0.0, -1.35), 0.1, 0.042)
	_ear(key + "_ear", coat, face, Vector3(-0.14, 0.0, 0.03), Vector3(-0.2, 0.0, 1.35), 0.1, 0.042)
	# Each horn is thick as a fist where it leaves the brow, rises, sweeps
	# back and out, comes down behind the ear, and turns forward again
	# beside the cheek. Rings of growth ridge it all the way round.
	var path: Array = [Vector3(0.0, 0.0, 0.0), Vector3(0.035, 0.1, 0.07), Vector3(0.095, 0.13, 0.19), Vector3(0.16, 0.06, 0.28), Vector3(0.2, -0.07, 0.25), Vector3(0.215, -0.16, 0.14), Vector3(0.22, -0.17, 0.03), Vector3(0.235, -0.11, -0.05)]
	var girth: Array = [0.068, 0.066, 0.06, 0.052, 0.042, 0.032, 0.02, 0.005]
	var curl: Array = []
	for i in path.size():
		curl.append([path[i], girth[i], girth[i] * 1.12, horn.lerp(Color(0.66, 0.6, 0.47), i / 7.0)])
	var bone := StandardMaterial3D.new()
	bone.vertex_color_use_as_albedo = true
	bone.vertex_color_is_srgb = true
	bone.roughness = 0.65
	var ridge := Mat.make(horn.darkened(0.3), 0.8)
	for side in [-1.0, 1.0]:
		var at := Node3D.new()
		at.position = Vector3(0.06 * side, 0.105, -0.02)
		at.scale = Vector3(side, 1.0, 1.0)
		head.add_child(at)
		_skin(key + "_horn", curl, at, Vector3.ZERO, Vector3.ZERO, 10).material_override = bone
		# The ridges: thin dark hoops set along the curl.
		for n in 13:
			var t: float = 0.3 + n * 0.48
			var k: int = int(t)
			var f: float = t - k
			var along: Vector3 = (path[k + 1] - path[k]).normalized()
			var g: float = lerpf(girth[k], girth[k + 1], f) * 2.16
			var hoop: MeshInstance3D = Mat.add_mesh(at, Mat.sphere(), ridge, path[k].lerp(path[k + 1], f))
			hoop.basis = Basis(Quaternion(Vector3.UP, along)).scaled_local(Vector3(g, 0.012, g * 1.12))
	shag = 0.55
	# The neck's thick mane.
	_skin(key + "_mane", [
		_ring(0.84, -0.2, 0.24, 0.3, back, coat),
		_ring(0.9, -0.4, 0.23, 0.31, back, coat),
		_ring(1.0, -0.53, 0.18, 0.23, coat, coat),
		_ring(1.06, -0.6, 0.11, 0.13, coat, coat),
	], model, Vector3.ZERO, Vector3.ZERO, 16)
	tail = Node3D.new()
	tail.position = Vector3(0.0, 0.88, 0.6)
	model.add_child(tail)
	_skin(key + "_tail", [
		_ring(0.0, -0.02, 0.03, 0.03, back, back),
		_ring(-0.07, 0.03, 0.03, 0.025, back, back),
		_ring(-0.13, 0.04, 0.008, 0.008, back, back),
	], tail, Vector3.ZERO, Vector3.ZERO, 8)
	shag = 0.0
	_add_legs(key, coat, face, dark, 0.68, 0.33, 0.35, 0.08, 0.15, -0.32, 0.4, 1.0, 0.0, back.lerp(under, 0.3))


func _build_wolf() -> void:
	var coat := Color(0.46, 0.44, 0.41)
	var back := Color(0.27, 0.26, 0.26)
	var pale := Color(0.72, 0.69, 0.63)
	var dark := Color(0.06, 0.06, 0.07)
	body = _skin("wolf_body", [
		_ring(0.76, 0.62, 0.04, 0.05, back, coat),
		_ring(0.76, 0.54, 0.13, 0.15, back, coat),
		_ring(0.75, 0.38, 0.19, 0.21, back, pale),
		_ring(0.74, 0.1, 0.175, 0.19, back, pale),
		_ring(0.71, -0.2, 0.21, 0.26, back, pale),
		_ring(0.75, -0.42, 0.21, 0.28, coat, pale),
		_ring(0.86, -0.56, 0.175, 0.2, coat, pale),
	], model)
	head = Node3D.new()
	head.position = Vector3(0.0, 0.86, -0.56)
	model.add_child(head)
	_skin("wolf_head", [
		_ring(-0.11, 0.14, 0.11, 0.13, coat, pale),
		_ring(-0.02, 0.03, 0.17, 0.195, coat, pale),
		_ring(0.08, -0.12, 0.15, 0.15, coat, pale),
		_ring(0.11, -0.23, 0.145, 0.13, coat, pale),
		_ring(0.09, -0.32, 0.11, 0.1, coat, pale),
		_ring(0.055, -0.4, 0.075, 0.068, coat, pale),
		_ring(0.045, -0.5, 0.06, 0.054, coat, pale),
		_ring(0.05, -0.545, 0.04, 0.036, dark, dark),
	], head)
	# Amber eyes that catch a little light at night.
	_eyes(Color("ffb348"), 0.088, 0.15, -0.31, 0.04)
	_nose(Vector3(0.0, 0.058, -0.542), Vector3(0.078, 0.056, 0.05))
	# A thick ruff of fur round the neck and throat.
	_skin("wolf_ruff", [
		_ring(0.76, -0.3, 0.17, 0.22, back, pale),
		_ring(0.8, -0.44, 0.205, 0.265, back, pale),
		_ring(0.86, -0.56, 0.19, 0.24, coat, pale),
		_ring(0.9, -0.64, 0.12, 0.15, coat, pale),
	], model)
	_ear("wolf_ear", coat, pale, Vector3(0.095, 0.21, -0.17), Vector3(-0.15, 0.5, -0.3), 0.12, 0.05)
	_ear("wolf_ear", coat, pale, Vector3(-0.095, 0.21, -0.17), Vector3(-0.15, -0.5, 0.3), 0.12, 0.05)
	tail = Node3D.new()
	tail.position = Vector3(0.0, 0.78, 0.6)
	model.add_child(tail)
	_skin("wolf_tail", [
		_ring(0.0, -0.04, 0.045, 0.05, back, coat),
		_ring(-0.12, 0.12, 0.085, 0.09, back, coat),
		_ring(-0.3, 0.26, 0.085, 0.09, coat, pale),
		_ring(-0.4, 0.32, 0.06, 0.06, dark, dark),
		_ring(-0.46, 0.35, 0.012, 0.012, dark, dark),
	], tail, Vector3.ZERO, Vector3.ZERO, 10)
	_add_legs("wolf", coat, pale, coat, 0.66, 0.33, 0.33, 0.07, 0.115, -0.36, 0.46, 1.25, 0.0, back.lerp(pale, 0.3))


## A mossback: a great, slow, shaggy grazer of the southern woods, heavy in
## the shoulder, with a low-slung head, a beard, and a boss of horn across
## its brow that curls down and forward. It moves so little that moss grows
## along its back, and ferns and small mushrooms with it.
func _build_mossback() -> void:
	var coat := Color(0.3, 0.25, 0.17)
	var back := Color(0.2, 0.22, 0.12)
	var under := Color(0.34, 0.29, 0.21)
	var face := Color(0.19, 0.16, 0.12)
	var dark := Color(0.06, 0.05, 0.04)
	var horn := Color(0.36, 0.32, 0.26)
	var moss := Color(0.17, 0.26, 0.07)
	var rings: Array = [
		[1.05, 1.05, 0.09, 0.1],
		[1.1, 0.9, 0.42, 0.44],
		[1.12, 0.55, 0.55, 0.56],
		[1.15, 0.1, 0.56, 0.6],
		[1.28, -0.35, 0.55, 0.68],
		[1.2, -0.7, 0.45, 0.55],
		[1.05, -0.92, 0.3, 0.36],
	]
	var skin: Array = []
	var fringe: Array = []
	for r in rings:
		skin.append(_ring(r[0], r[1], r[2], r[3], back, under))
		# Long hair hangs below the body all round, like a skirt.
		fringe.append(_ring(r[0] - 0.11, r[1], r[2] * 1.04, r[3] * 1.06, back, coat.darkened(0.15)))
	body = _skin("mossback_body", skin, model)
	_skin("mossback_fringe", fringe, model)
	head = Node3D.new()
	head.position = Vector3(0.0, 1.05, -0.95)
	model.add_child(head)
	_skin("mossback_head", [
		_ring(0.05, 0.1, 0.24, 0.26, back, coat),
		_ring(0.02, -0.1, 0.27, 0.3, back, coat),
		_ring(-0.12, -0.3, 0.24, 0.26, coat, coat),
		_ring(-0.3, -0.45, 0.18, 0.2, face, face),
		_ring(-0.42, -0.52, 0.15, 0.15, face, face),
		_ring(-0.48, -0.56, 0.12, 0.11, face, face),
	], head)
	_eyes(Color("905631"), 0.2, -0.04, -0.24, 0.045)
	_nose(Vector3(0.0, -0.5, -0.6), Vector3(0.18, 0.1, 0.07), Color(0.1, 0.08, 0.07))
	# A beard of long dark hair under the chin.
	_skin("mossback_beard", [
		_ring(-0.25, -0.3, 0.12, 0.08, face, face),
		_ring(-0.45, -0.32, 0.1, 0.07, face, face),
		_ring(-0.62, -0.28, 0.05, 0.04, dark, dark),
	], head, Vector3.ZERO, Vector3.ZERO, 8)
	for side in [-1.0, 1.0]:
		_skin("mossback_horn", [
			[Vector3(0.04, 0.22, -0.04), 0.08, 0.08, horn],
			[Vector3(0.24, 0.2, 0.0), 0.065, 0.065, horn],
			[Vector3(0.36, 0.02, -0.07), 0.05, 0.05, horn],
			[Vector3(0.37, -0.13, -0.2), 0.034, 0.034, horn],
			[Vector3(0.31, -0.12, -0.32), 0.008, 0.008, horn.lightened(0.2)],
		], head, Vector3.ZERO, Vector3.ZERO, 8).scale = Vector3(side, 1.0, 1.0)
	_ear("mossback_ear", coat, face, Vector3(0.27, 0.04, 0.04), Vector3(-0.3, 0.0, -1.5), 0.13, 0.06)
	_ear("mossback_ear", coat, face, Vector3(-0.27, 0.04, 0.04), Vector3(-0.3, 0.0, 1.5), 0.13, 0.06)
	# The garden on its back: mounds of moss, with ferns and mushrooms in them.
	var garden := Node3D.new()
	model.add_child(garden)
	var mounds: Array = [[0.0, 1.9, -0.45, 0.32], [0.2, 1.8, -0.1, 0.28], [-0.18, 1.8, 0.02, 0.3], [0.04, 1.72, 0.32, 0.34], [-0.14, 1.6, 0.62, 0.26], [0.22, 1.6, 0.52, 0.22], [-0.24, 1.74, -0.32, 0.24], [0.26, 1.72, -0.5, 0.2], [0.0, 1.52, 0.82, 0.2]]
	for i in mounds.size():
		var m: Array = mounds[i]
		var r: float = m[3]
		var green: Color = moss.lerp(Color(0.25, 0.3, 0.1), float(i % 3) / 3.0)
		_skin("mossback_moss_%d" % i, [
			[Vector3(0.0, -0.06, 0.0), r, r * 0.85, green],
			[Vector3(0.0, 0.03, 0.0), r * 0.85, r * 0.75, green],
			[Vector3(0.0, 0.08, 0.0), r * 0.45, r * 0.4, green.lightened(0.08)],
			[Vector3(0.0, 0.1, 0.0), r * 0.06, r * 0.06, green.lightened(0.08)],
		], garden, Vector3(m[0], m[1], m[2]), Vector3(0.0, i * 1.3, 0.0), 10)
	var frond := Color(0.2, 0.4, 0.12)
	for i in 14:
		var at: Array = mounds[i % mounds.size()]
		var turn: float = i * 2.39
		_skin("mossback_fern", [
			[Vector3(0.0, 0.0, 0.0), 0.018, 0.006, frond],
			[Vector3(0.0, 0.12, -0.05), 0.04, 0.006, frond],
			[Vector3(0.0, 0.2, -0.15), 0.035, 0.005, frond.lightened(0.1)],
			[Vector3(0.0, 0.22, -0.25), 0.004, 0.003, frond.lightened(0.15)],
		], garden, Vector3(at[0] + cos(turn) * 0.06, at[1] + 0.04, at[2] + sin(turn) * 0.06), Vector3(0.0, turn, 0.0), 6)
	var stalk := Mat.make(Color(0.85, 0.8, 0.68), 0.7)
	var cap: StandardMaterial3D = _burning(Color(0.6, 1.0, 0.35), 1.8)
	for i in 4:
		var at: Array = mounds[(i * 2 + 1) % mounds.size()]
		var p := Vector3(at[0] - 0.08 + i * 0.03, at[1] + 0.05, at[2] + 0.08)
		Mat.add_mesh(garden, Mat.sphere(), stalk, p + Vector3(0.0, 0.05, 0.0), Vector3(0.035, 0.11, 0.035))
		Mat.add_mesh(garden, Mat.sphere(), cap, p + Vector3(0.0, 0.11, 0.0), Vector3(0.11, 0.05, 0.11))
	tail = Node3D.new()
	tail.position = Vector3(0.0, 1.15, 1.08)
	model.add_child(tail)
	_skin("mossback_tail", [
		_ring(0.0, -0.03, 0.06, 0.06, coat, coat),
		_ring(-0.15, 0.06, 0.05, 0.05, coat, coat),
		_ring(-0.3, 0.08, 0.06, 0.06, face, face),
		_ring(-0.36, 0.08, 0.01, 0.01, face, face),
	], tail, Vector3.ZERO, Vector3.ZERO, 8)
	_add_legs("mossback", coat, face, dark, 0.85, 0.4, 0.42, 0.16, 0.3, -0.6, 0.65, 1.6, 0.0, back.lerp(under, 0.3))


## An emberdrake: a ground drake of the Red Hills, long and low like a
## great lizard, in a hide of dark scales whose seams glow faintly along the
## belly. A crest of spines runs from its neck to the tip of its whip of a
## tail, two horns sweep back from its brow, and it walks with its legs
## splayed, swinging its body from side to side.
func _build_drake() -> void:
	coat = "res://shaders/scales.gdshader"
	var back := Color(0.17, 0.14, 0.13)
	var hide := Color(0.32, 0.2, 0.14)
	var belly := Color(0.58, 0.38, 0.2)
	var spine := Color(0.12, 0.1, 0.09)
	var bone := Color(0.5, 0.45, 0.37)
	var tops: Array = [[0.5, 0.75, 0.13, 0.12], [0.52, 0.55, 0.2, 0.17], [0.5, 0.2, 0.24, 0.2], [0.52, -0.2, 0.23, 0.2], [0.55, -0.48, 0.19, 0.17], [0.6, -0.68, 0.12, 0.11], [0.66, -0.82, 0.09, 0.09]]
	var skin: Array = []
	for r in tops:
		skin.append(_ring(r[0], r[1], r[2], r[3], back, belly))
	body = _skin("drake_body", skin, model)
	head = Node3D.new()
	head.position = Vector3(0.0, 0.66, -0.84)
	model.add_child(head)
	_skin("drake_head", [
		_ring(0.0, 0.08, 0.08, 0.085, back, belly),
		_ring(0.03, -0.05, 0.11, 0.1, back, hide),
		_ring(0.03, -0.2, 0.1, 0.08, back, hide),
		_ring(0.0, -0.34, 0.075, 0.055, back, hide),
		_ring(-0.01, -0.44, 0.05, 0.035, hide, hide),
	], head)
	# The lower jaw, a little apart from the upper, with teeth along it.
	_skin("drake_jaw", [
		_ring(-0.05, 0.0, 0.085, 0.05, hide, belly),
		_ring(-0.065, -0.2, 0.07, 0.035, hide, belly),
		_ring(-0.05, -0.4, 0.04, 0.022, hide, belly),
	], head)
	var tooth := Mat.make(Color(0.88, 0.84, 0.72), 0.35)
	for side in [-1.0, 1.0]:
		for t in 5:
			Mat.add_mesh(head, Mat.sphere(), tooth, Vector3(side * (0.062 - t * 0.006), -0.04, -0.16 - t * 0.055), Vector3(0.012, 0.035, 0.012))
	_eyes(Color("ff8f21"), 0.088, 0.065, -0.13, 0.034, 1.1)
	for side in [-1.0, 1.0]:
		# A heavy brow over each eye.
		_skin("drake_brow", [
			[Vector3(0.0, 0.0, 0.04), 0.03, 0.02, back],
			[Vector3(0.0, 0.0, -0.04), 0.035, 0.022, back],
			[Vector3(0.0, -0.01, -0.1), 0.012, 0.01, back],
		], head, Vector3(side * 0.08, 0.1, -0.1), Vector3.ZERO, 8)
		for pair in [[0.0, 1.0], [-0.04, 0.6]]:
			_skin("drake_horn_%.1f" % pair[1], [
				[Vector3(0.0, 0.0, 0.0), 0.028 * pair[1], 0.03 * pair[1], bone],
				[Vector3(0.03, 0.05, 0.14) * pair[1], 0.02 * pair[1], 0.022 * pair[1], bone],
				[Vector3(0.05, 0.1, 0.28) * pair[1], 0.012 * pair[1], 0.012 * pair[1], bone],
				[Vector3(0.055, 0.14, 0.38) * pair[1], 0.003, 0.003, bone.lightened(0.2)],
			], head, Vector3(side * 0.07, 0.1 + pair[0], 0.02 - pair[0]), Vector3.ZERO, 8).scale = Vector3(side, 1.0, 1.0)
	_nose(Vector3(0.0, 0.015, -0.445), Vector3(0.06, 0.03, 0.03), Color(0.1, 0.07, 0.06))
	# The crest: spines down the back, smaller towards the tail.
	for i in 9:
		var t: float = i / 8.0
		var z: float = lerpf(-0.72, 0.72, t)
		var top: float = lerpf(0.78, 0.66, t) - (0.04 if i == 0 else 0.0)
		_spine(model, Vector3(0.0, top - 0.03, z), lerpf(0.13, 0.08, t), spine)
	tail = Node3D.new()
	tail.position = Vector3(0.0, 0.5, 0.8)
	model.add_child(tail)
	_skin("drake_tail", [
		_ring(0.0, -0.08, 0.12, 0.11, back, belly),
		_ring(-0.05, 0.3, 0.09, 0.08, back, belly),
		_ring(-0.12, 0.7, 0.06, 0.055, back, belly),
		_ring(-0.18, 1.1, 0.035, 0.03, back, hide),
		_ring(-0.2, 1.4, 0.012, 0.01, back, back),
	], tail, Vector3.ZERO, Vector3.ZERO, 12)
	for i in 6:
		var z: float = 0.08 + i * 0.2
		var y: float = 0.1 - z * 0.15 - (z * z) * 0.03
		_spine(tail, Vector3(0.0, y, z), 0.07 - i * 0.01, spine)
	_add_legs("drake", hide, hide, back, 0.42, 0.2, 0.2, 0.07, 0.2, -0.45, 0.55, 1.4)
	# Its legs come out sideways and bend down at the elbow, as a lizard's do.
	for i in legs.size():
		var side: float = 1.0 if i % 2 == 0 else -1.0
		legs[i].rotation.z = 0.55 * side
		knees[i].rotation.z = -1.0 * side


## One spine of an emberdrake's crest, leaning back.
func _spine(parent: Node3D, pos: Vector3, height: float, color: Color) -> void:
	_skin("drake_spine_%.2f" % height, [
		[Vector3(0.0, 0.0, 0.0), 0.018, height * 0.35, color],
		[Vector3(0.0, height * 0.5, 0.0), 0.012, height * 0.22, color],
		[Vector3(0.0, height, 0.0), 0.002, 0.004, color.lightened(0.25)],
	], parent, pos, Vector3(0.6, 0.0, 0.0), 6)
