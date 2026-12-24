extends RefCounted
## Fighting, decided by the server: who may hurt whom and where, swings that
## cost stamina, blocking, arrows, and breaking buildings in a war.

const Balance := preload("res://src/balance.gd")
const Gear := preload("res://src/equipment.gd")
const Items := preload("res://src/items.gd")
const Skills := preload("res://src/skills.gd")
const Wear := preload("res://src/wear.gd")

const SWING_STAMINA := Balance.SWING_STAMINA
const SWING_SECONDS := Balance.SWING_SECONDS
const BOW_STAMINA := Balance.BOW_STAMINA
const BOW_SECONDS := Balance.BOW_SECONDS
const BOW_DAMAGE := Balance.BOW_DAMAGE
const BOW_RANGE := Balance.BOW_RANGE
const RAM_STAMINA := Balance.RAM_STAMINA
const RAM_SECONDS := Balance.RAM_SECONDS
## A blocked blow does this much of its harm, and costs stamina instead.
const BLOCK_FACTOR := Balance.BLOCK_FACTOR
## Players are tougher than their weapons were made for.
const PLAYER_FACTOR := Balance.PLAYER_FACTOR
## Days a new character cannot be attacked, unless they attack someone first.
const NEW_DAYS := Balance.NEW_DAYS
## Buildings can only be broken between these hours of the day.
const WAR_HOURS := Balance.WAR_HOURS

var world
var mend_day := 0
## Arrows and spears in the air, each {id, peer, at, vel, age, damage, text,
## item, told}.
var shots: Array = []
var next_shot := 1
## Blows at players that are drawn back and have not landed yet, each
## {peer, target, at, weapon, damage}.
var blows: Array = []
# Server-only, per connection. No wall-clock timestamps in saved characters.
var dodges := {}
var chains := {}
var counters := {}
var battle := preload("res://src/battle.gd").new()
var techniques := preload("res://src/techniques.gd").new()


func clear_actions(peer: int) -> void:
	techniques.clear(peer)
	dodges.erase(peer)
	counters.erase(peer)
	chains.erase(peer)


func dodge(peer: int, c: Dictionary, pos: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if now < int(dodges.get(peer, -Balance.DODGE_RECOVERY_MS)) + Balance.DODGE_RECOVERY_MS:
		return
	if c["health"] <= 0 or pos.y < world.terrain.water_level - 0.5 or world.afloat(c, pos) or world.hauls.has(peer) or world.fishers.has(peer):
		return
	if not ready(peer, c, Balance.DODGE_COST, Balance.DODGE_MS / 1000.0):
		return
	dodges[peer] = now
	counters.erase(peer)
	world.field_event(peer, "dodge", peer)
	for id in world._peers_near(pos, world.EVENT_VIEW):
		if id != peer:
			world.field_event(id, "dodge", peer)


func wild_hit(peer: int, damage: float, text: String, from: Variant, attacker: int = -1) -> void:
	var now := Time.get_ticks_msec()
	if battle.fallen.has(peer):
		return
	var elapsed := now - int(dodges.get(peer, -Balance.DODGE_MS))
	if elapsed < Balance.DODGE_MS:
		if attacker >= 0 and elapsed < Balance.PERFECT_MS and not counters.has(peer):
			counters[peer] = {"target": attacker, "until": now + Balance.COUNTER_MS}
			world._notice(peer, "Perfect dodge! Counter the %s" % world.creatures[attacker].creature_name().to_lower())
		elif not counters.has(peer):
			world._notice(peer, "Dodged!")
		return
	if techniques.parry(self, peer, attacker, from):
		return
	counters.erase(peer)
	chains.erase(peer)
	hurt(peer, damage, text, from)
	if attacker >= 0 and attacker < world.creatures.size() and not world.creatures[attacker].is_tame():
		battle.down(world, peer)


# Consume only after the server accepts a melee strike on the original attacker.
func take_counter(peer: int, target: int) -> bool:
	if not counters.has(peer):
		return false
	var opening: Dictionary = counters[peer]
	if Time.get_ticks_msec() >= opening["until"]:
		counters.erase(peer)
		return false
	if opening["target"] != target:
		return false
	counters.erase(peer)
	return true


# Only called for a validated melee hit. Changing target or weapon starts over.
func chain_hit(peer: int, target: int, weapon: String) -> int:
	var now := Time.get_ticks_msec()
	var last: Dictionary = chains.get(peer, {})
	var count := 1
	if last.get("target") == target and last.get("weapon") == weapon and now <= last["until"]:
		count = last["count"] + 1
	if count == 3:
		chains.erase(peer)
	else:
		chains[peer] = {"target": target, "weapon": weapon, "until": now + Balance.CHAIN_MS, "count": count}
	return count


## Check before a wild creature loses health or its windup is interrupted.
static func active_art(weapon: String, hits: int, counter: bool, winding: bool, health_fraction: float) -> bool:
	if not Balance.ARTS.has(weapon):
		return false
	match Balance.ARTS[weapon][1]:
		"full":
			return health_fraction >= 1.0
		"wind":
			return winding
		"third":
			return hits == 3
		"second":
			return hits == 2
		"low":
			return health_fraction < 0.25
		"counter":
			return counter
	return false


## True if this character can swing now; takes the stamina if so.
func ready(peer: int, c: Dictionary, cost: float, seconds: float) -> bool:
	var now: int = Time.get_ticks_msec()
	if c["blocking"] or now < c["next_swing"]:
		return false
	if c["stamina"] < cost:
		world._notice(peer, "You are out of breath")
		return false
	techniques.charges.erase(peer)
	c["stamina"] -= cost
	c["next_swing"] = now + int(seconds * 1000.0)
	return true


## The same for a blow with a weapon, each kind at its own pace and cost.
func ready_with(peer: int, c: Dictionary, weapon: Dictionary) -> bool:
	return ready(peer, c, Items.swing_stamina(weapon), Items.swing_seconds(weapon) - Balance.SWING_SLACK)


func _yaw(peer: int) -> float:
	return world.player.rotation.y if world._is_local(peer) else world.remote_players[peer].rotation.y


## Harm done to a player by an animal, a blow, or an arrow coming from `from`.
## Armor takes some of it, and a raised guard most of the rest; an axe
## (`breaking`) asks far more of a guard than anything else.
func hurt(id: int, amount: float, text: String, from: Variant, breaking: bool = false, stagger: bool = false) -> void:
	var c = world._char(id)
	if c == null or world.town_at(c["pos"]) != "":
		return
	if from is Vector3:
		world.struck[id] = [from, Time.get_ticks_msec()]
	var equipped := Gear.outfit(c)
	amount *= Gear.reduction(equipped)
	var blocked := false
	if c["blocking"] and from != null:
		var yaw: float = _yaw(id)
		var to: Vector3 = from - c["pos"]
		var facing: bool = Vector2(-sin(yaw), -cos(yaw)).dot(Vector2(to.x, to.z).normalized()) > 0.3
		var cost: float = amount * 0.5 * (Balance.AXE_GUARD_STAMINA if breaking else 1.0)
		if facing and c["stamina"] >= cost:
			c["stamina"] -= cost
			# A shield on the arm catches more of it.
			amount *= minf(BLOCK_FACTOR * (Balance.AXE_GUARD_FACTOR if breaking else 1.0) * Items.protection(c["inventory"], "block"), 1.0)
			for i in (Balance.AXE_SHIELD_WEAR if breaking else 1):
				world._wear(id, Items.carried_with(c["inventory"], "block"))
			world._push_inventory(id)
			blocked = true
		elif facing:
			c["stamina"] = 0.0
			c["blocking"] = false
			world._notice(id, "Your guard is broken")
	amount *= world.Ascension.incoming(c, world.age, equipped.has("armor"), blocked)
	c["health"] -= amount
	var damaged := false
	for slot in ["armor", "helmet", "gloves", "boots"]:
		if equipped.has(slot):
			world._wear(id, equipped[slot])
			damaged = true
	if damaged:
		world._push_inventory(id)
	# A blow that lands clean staggers: no striking back for a moment.
	stagger = stagger and not blocked
	if stagger:
		c["next_swing"] = maxi(c["next_swing"], Time.get_ticks_msec() + int(Balance.STAGGER_SECONDS * 1000.0))
		# And a blow they were drawing back never comes.
		blows = blows.filter(func(blow: Dictionary) -> bool: return blow["peer"] != id)
	if world._is_local(id):
		world.player.hurt(text, blocked, stagger)
	else:
		world.cl_hurt.rpc_id(id, text, blocked, stagger)


## Why one player may not hurt another right now, or "".
func fight_problem(peer: int, target: int) -> String:
	var c = world._char(peer)
	var t = world._char(target)
	var a = world.player_position(peer)
	var b = world.player_position(target)
	if c == null or t == null or a == null or b == null or peer == target:
		return "There is nobody there"
	if world.town_at(a) != "" or world.town_at(b) != "":
		return "Nobody can be hurt in a market town"
	if c["civ"] != 0 and c["civ"] == t["civ"]:
		return "%s is one of your own" % t["name"]
	if c["civ"] != 0 and t["civ"] != 0 and world.civ.relations.get(world.civ.pair(c["civ"], t["civ"]), "") == "ally":
		return "%s is an ally" % t["name"]
	if world.cal_day() - int(t.get("born", 0)) < NEW_DAYS and not t.get("fought", false):
		return "%s is new to the island and cannot be attacked yet" % t["name"]
	# On claimed land only the two sides of a war may fight.
	for at in [a, b]:
		var land: Dictionary = world.claim_at(at)
		if not land.is_empty() and not world.civ.at_war(c["civ"], t["civ"]):
			return "There is no fighting on the land of %s outside a war" % land["name"]
	return ""


func _strike(peer: int, target: int, damage: float, text: String, breaking: bool = false) -> void:
	var c: Dictionary = world._char(peer)
	var t: Dictionary = world._char(target)
	# Whoever starts a fight gives up a newcomer's protection.
	c["fought"] = true
	damage *= PLAYER_FACTOR
	world._xp(peer, "Combat", minf(damage, maxf(t["health"], 0.0)) * 0.5)
	hurt(target, damage, text, world.player_position(peer), breaking, true)
	if t["health"] <= 0.0:
		world._notice(peer, "You killed %s" % t["name"])
		world.admin.note("%s was killed by %s" % [world.player_names.get(target, "A player"), c["name"]])
		world._kill(target, "You were killed by %s." % c["name"])


## A swing at another player.
func hit(peer: int, target: int) -> void:
	var c = world._char(peer)
	var problem: String = fight_problem(peer, target)
	if c == null or problem == "There is nobody there":
		return
	var weapon: Dictionary = Items.striking_info(c["inventory"], c.get("held", ""))
	if world.player_position(peer).distance_to(world.player_position(target)) > weapon["reach"] + 2.0:
		return
	if problem != "":
		world._notice(peer, problem)
		return
	if not ready_with(peer, c, weapon):
		return
	world._wear(peer, Items.striking(c["inventory"], c.get("held", "")))
	world._push_inventory(peer)
	# It is drawn back first, for the other to see, and lands a moment later.
	var wait: float = Items.windup_seconds(weapon)
	blows.append({"peer": peer, "target": target, "at": Time.get_ticks_msec() + int(wait * 1000.0), "weapon": weapon, "damage": weapon["damage"] * (1.0 + Skills.level_of(c["skills"], "Combat") / 100.0)})
	world.tell_windup(peer, wait)


## Land the blows whose time has come, on whoever is still within reach.
func _land_blows() -> void:
	var now: int = Time.get_ticks_msec()
	for blow in blows.duplicate():
		if now < blow["at"]:
			continue
		blows.erase(blow)
		var peer: int = blow["peer"]
		var target: int = blow["target"]
		var c = world._char(peer)
		var a = world.player_position(peer)
		var b = world.player_position(target)
		if c == null or a == null or b == null or world._char(target) == null:
			continue
		world._tell_swing(peer)
		if a.distance_to(b) > blow["weapon"]["reach"] + Balance.WINDUP_SLACK or fight_problem(peer, target) != "":
			continue
		_strike(peer, target, blow["damage"], "%s hits you" % c["name"], blow["weapon"].get("tool", "") == "axe")


## Loose an arrow the way the player is looking. The server follows its path.
func shoot(peer: int, dir: Vector3) -> void:
	var c = world._char(peer)
	if c == null or dir.length() < 0.5:
		return
	if not Items.has(c["inventory"], "Bow") or not Items.has(c["inventory"], "Arrow"):
		world._notice(peer, "You need a bow and arrows")
		return
	if world.town_at(c["pos"]) != "":
		world._notice(peer, "Nobody can be hurt in a market town")
		return
	if not ready(peer, c, BOW_STAMINA, BOW_SECONDS):
		return
	c["inventory"]["Arrow"] -= 1
	world._wear(peer, "Bow")
	world._push_inventory(peer)
	_loose(peer, c, dir, Balance.ARROW_SPEED, BOW_DAMAGE, "%s's arrow hits you" % c["name"], "", {}, "Bow")


## Throw the spear in hand the way the player is looking. It lies where it
## lands, for whoever picks it up.
func throw(peer: int, dir: Vector3) -> void:
	var c = world._char(peer)
	if c == null or dir.length() < 0.5:
		return
	var item: String = Items.striking(c["inventory"], c.get("held", ""))
	if item == "" or Items.ITEMS[item].get("tool", "") != "spear":
		world._notice(peer, "You need a spear in your hand to throw")
		return
	if world.town_at(c["pos"]) != "":
		world._notice(peer, "Nobody can be hurt in a market town")
		return
	if not ready(peer, c, Balance.THROW_STAMINA, Balance.THROW_SECONDS):
		return
	# A throw is hard on a spear, and one that breaks is gone.
	for i in Balance.THROW_WEAR:
		world._wear(peer, item)
	var whole: bool = Items.has(c["inventory"], item)
	# The spear in use is the one thrown, and its wear goes with it, to
	# whoever picks it up.
	var worn := {}
	if whole:
		var list: Array = Wear.worn(c["wear"], item)
		if not list.is_empty():
			Wear.set_worn(worn, item, [list[0]])
			Wear.drop_in_use(c["wear"], item)
		c["inventory"][item] -= 1
	world._push_inventory(peer)
	_loose(peer, c, dir, Balance.SPEAR_SPEED, Items.ITEMS[item]["damage"] * Balance.THROW_FACTOR, "%s's spear hits you" % c["name"], item if whole else "", worn, item)


## Which way to loose something from `from` so that it comes down on `to`,
## leaving at `speed`: the flatter of the two ways, or as far as it will go.
static func aim(from: Vector3, to: Vector3, speed: float) -> Vector3:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var far: float = flat.length()
	if far < 0.01:
		return Vector3.UP if to.y > from.y else Vector3.DOWN
	var g: float = Balance.SHOT_GRAVITY
	var v2: float = speed * speed
	var under: float = v2 * v2 - g * (g * far * far + 2.0 * (to.y - from.y) * v2)
	var slope: float = 1.0 if under < 0.0 else (v2 - sqrt(under)) / (g * far)
	return (flat / far + Vector3.UP * slope).normalized()


## Something leaves a player's chest: an arrow, or a thrown spear (`item`).
## The server follows it through the air, a step at a time.
func _loose(peer: int, c: Dictionary, dir: Vector3, speed: float, base: float, text: String, item: String, worn: Dictionary = {}, weapon: String = "") -> void:
	var from: Vector3 = world.player_position(peer) + Vector3(0.0, 1.55, 0.0)
	var vel: Vector3 = dir.normalized() * speed
	shots.append({
		"id": next_shot, "peer": peer, "at": from, "vel": vel, "age": 0.0, "item": item, "wear": worn, "text": text,
		"weapon": weapon,
		"damage": base * (1.0 + Skills.level_of(c["skills"], "Combat") / 100.0),
		"told": world.tell_shot(next_shot, from, vel, item != ""),
	})
	next_shot += 1


## Move everything in the air on by one step, and land what has hit.
func step(delta: float) -> void:
	if not blows.is_empty():
		_land_blows()
	if shots.is_empty():
		return
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for shot in shots.duplicate():
		shot["vel"].y -= Balance.SHOT_GRAVITY * delta
		shot["age"] += delta
		var from: Vector3 = shot["at"]
		var to: Vector3 = from + shot["vel"] * delta
		# A hill stops it, whether or not its ground has been made here.
		var ground: Vector3 = world.terrain.first_ground(from, to)
		var query := PhysicsRayQueryParameters3D.create(from, ground)
		var peer: int = shot["peer"]
		if world._is_local(peer):
			query.exclude = [world.player.get_rid()]
		elif world.remote_players.has(peer):
			query.exclude = [world.remote_players[peer].body.get_rid()]
		var found: Dictionary = space.intersect_ray(query)
		if not found.is_empty():
			_land(shot, found["position"], found["collider"])
		elif ground != to or shot["age"] >= Balance.SHOT_SECONDS:
			_land(shot, ground, null)
		else:
			shot["at"] = to


## An arrow or a spear has come down, on the ground or on `obj`.
func _land(shot: Dictionary, at: Vector3, obj: Object) -> void:
	shots.erase(shot)
	world.tell_shot_end(shot["told"], shot["id"], at)
	if shot["item"] != "":
		# A spear lies where it fell, for whoever picks it up.
		world._drop_bag(Vector3(at.x, world.terrain.height_at(at.x, at.z) + 0.3, at.z), {shot["item"]: 1}, "Thrown spear", world.BAG_SECONDS, shot["wear"])
	var peer: int = shot["peer"]
	var c = world._char(peer)
	if obj == null or c == null:
		return
	if obj.has_method("creature_name"):
		if obj.is_alive() and (not obj.is_tame() or world._pet_foe(peer, obj)):
			world._hit_creature(peer, c, obj, shot["damage"], 18.0, "Throw" if shot.weapon != "Bow" else "", false, 0, shot.weapon)
		return
	var target: int = 0
	if obj == world.player and not world.dedicated:
		target = 1
	elif obj.has_meta("peer"):
		target = obj.get_meta("peer")
	if target == 0 or target == peer:
		return
	var problem: String = fight_problem(peer, target)
	if problem != "":
		world._notice(peer, problem)
		return
	_strike(peer, target, shot["damage"], shot["text"])


## A blow at a building on another civilization's land. Returns "" if this
## player has no war with its owners, "hit" if the blow landed, or why not.
func siege(peer: int, c: Dictionary, node) -> String:
	var problem: String = siege_problem(c, node)
	if problem != "":
		return "" if problem == "no" else problem
	if not ready(peer, c, SWING_STAMINA, SWING_SECONDS):
		return "hit"
	# An axe bites into timber; anything else barely marks it.
	var axe: String = Items.best_tool(c["inventory"], "axe")
	var damage: float = Items.ITEMS[axe]["damage"] if axe != "" else Items.weapon(c["inventory"])["damage"] * 0.3
	world._wear(peer, axe if axe != "" else Items.weapon_name(c["inventory"]))
	world._push_inventory(peer)
	batter(peer, c, node, damage)
	return "hit"


## Why this character may not break something: "no" if they have no war with
## whoever it belongs to, the reason if the hour is wrong, or "" if they may.
## A building belongs to whoever holds the land; a siege engine to whoever
## built it, wherever it stands, and can be broken at any hour.
func siege_problem(c: Dictionary, node) -> String:
	if node.kind in world.StructureScript.ENGINES:
		return "" if world.civ.at_war(c["civ"], node.civ) else "no"
	var land: Dictionary = world.claim_at(node.position)
	if land.is_empty() or not world.civ.at_war(c["civ"], land["id"]):
		return "no"
	var hour: float = world.cal_hour()
	if hour < world.war_hours[0] or hour >= world.war_hours[1]:
		return "Buildings can only be broken between %s%s" % [world.war_hours_text(), " by the server's clock, which says %s" % world.clock_text(hour) if world.real_days else ""]
	return ""


## Harm done to a building by a blow, a ram, or a stone. It comes down if
## that is the end of it.
func batter(peer: int, c: Dictionary, node, damage: float) -> void:
	world._xp(peer, "Combat", 4.0)
	# A weathered piece is only as strong as the weather has left it.
	var left: float = minf(node.health, node.sound(world.cal_day())) - damage
	if left > 0.0:
		world.cl_structure_hit.rpc(node.id, left)
		return
	# It comes down, and whatever was in it is there for the taking.
	var gone: Array = [node.kind, node.civ, node.position]
	if Items.weight(node.items) > 0.0:
		world._drop_bag(node.position + Vector3(0.0, 0.3, 0.0), node.items, "Spoils", world.BAG_SECONDS,node.wear)
	world.cl_structure_remove.rpc(node.id)
	if gone[0] == "townhall" and world.civ.civs.has(gone[1]):
		world.civ.conquered(gone[1], c["civ"], gone[2])
	else:
		world.civ.removed(gone[0], gone[1], gone[2])


## Each new day, whatever was damaged and still stands is made good.
func tick() -> void:
	if mend_day == world.cal_day():
		return
	mend_day = world.cal_day()
	for node in world.structures.values():
		if node.health < node.max_health():
			world.cl_structure_hit.rpc(node.id, node.max_health())
