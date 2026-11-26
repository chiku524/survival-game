extends RefCounted
## Fighting, decided by the server: who may hurt whom and where, swings that
## cost stamina, blocking, arrows, and breaking buildings in a war.

const Balance := preload("res://src/balance.gd")
const Items := preload("res://src/items.gd")
const Skills := preload("res://src/skills.gd")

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


## True if this character can swing now; takes the stamina if so.
func ready(peer: int, c: Dictionary, cost: float, seconds: float) -> bool:
	var now: int = Time.get_ticks_msec()
	if c["blocking"] or now < c["next_swing"]:
		return false
	if c["stamina"] < cost:
		world._notice(peer, "You are out of breath")
		return false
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
func hurt(id: int, amount: float, text: String, from: Variant, breaking: bool = false) -> void:
	var c = world._char(id)
	if c == null or world.town_at(c["pos"]) != "":
		return
	amount *= Items.protection(c["inventory"], "armor")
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
	c["health"] -= amount
	var armor: String = Items.best_armor(c["inventory"])
	if armor != "":
		world._wear(id, armor)
		world._push_inventory(id)
	if world._is_local(id):
		world.player.hurt(text, blocked)
	else:
		world.cl_hurt.rpc_id(id, text, blocked)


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
	hurt(target, damage, text, world.player_position(peer), breaking)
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
	_strike(peer, target, weapon["damage"] * (1.0 + Skills.level_of(c["skills"], "Combat") / 100.0), "%s hits you" % c["name"], weapon.get("tool", "") == "axe")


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
	_fly(peer, c, dir, BOW_RANGE, BOW_DAMAGE, "%s's arrow hits you" % c["name"])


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
	if whole:
		# What wear it has stays with the thrower, who most often takes it back.
		c["inventory"][item] -= 1
	world._push_inventory(peer)
	var end: Vector3 = _fly(peer, c, dir, Balance.THROW_RANGE, Items.ITEMS[item]["damage"] * Balance.THROW_FACTOR, "%s's spear hits you" % c["name"])
	if whole:
		end.y = world.terrain.height_at(end.x, end.z) + 0.3
		world._drop_bag(end, {item: 1}, "Thrown spear", world.BAG_SECONDS)


## Something loosed from a player's chest in a straight line: an arrow or a
## thrown spear. The server follows its path and returns where it ended.
func _fly(peer: int, c: Dictionary, dir: Vector3, reach: float, base: float, text: String) -> Vector3:
	var from: Vector3 = world.player_position(peer) + Vector3(0.0, 1.55, 0.0)
	# A hill stops it, whether or not its ground has been made here.
	var to: Vector3 = world.terrain.first_ground(from, from + dir.normalized() * reach)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [world.player.get_rid() if world._is_local(peer) else world.remote_players[peer].body.get_rid()]
	var found: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
	var end: Vector3 = found["position"] if not found.is_empty() else to
	world.tell_arrow(from, end)
	if found.is_empty():
		return end
	var obj: Object = found["collider"]
	var damage: float = base * (1.0 + Skills.level_of(c["skills"], "Combat") / 100.0)
	if obj.has_method("creature_name"):
		if obj.is_alive() and not obj.is_tame():
			world._hit_creature(peer, c, obj, damage)
		return end
	var target: int = 0
	if obj == world.player and not world.dedicated:
		target = 1
	elif obj.has_meta("peer"):
		target = obj.get_meta("peer")
	if target == 0:
		return end
	var problem: String = fight_problem(peer, target)
	if problem != "":
		world._notice(peer, problem)
		return end
	_strike(peer, target, damage, text)
	return end


## A blow at a building on another civilization's land. Returns "" if this
## player has no war with its owners, "hit" if the blow landed, or why not.
func siege(peer: int, c: Dictionary, node) -> String:
	var land: Dictionary = world.claim_at(node.position)
	if land.is_empty() or not world.civ.at_war(c["civ"], land["id"]):
		return ""
	var hour: float = world.cal_hour()
	if hour < world.war_hours[0] or hour >= world.war_hours[1]:
		return "Buildings can only be broken between %s%s" % [world.war_hours_text(), " by the server's clock, which says %s" % world.clock_text(hour) if world.real_days else ""]
	var ram: bool = Items.has(c["inventory"], "Battering Ram")
	if not ready(peer, c, RAM_STAMINA if ram else SWING_STAMINA, RAM_SECONDS if ram else SWING_SECONDS):
		return "hit"
	var damage: float = Items.ITEMS["Battering Ram"]["siege"]
	if ram:
		world._wear(peer, "Battering Ram")
	else:
		# An axe bites into timber; anything else barely marks it.
		var axe: String = Items.best_tool(c["inventory"], "axe")
		damage = Items.ITEMS[axe]["damage"] if axe != "" else Items.weapon(c["inventory"])["damage"] * 0.3
		world._wear(peer, axe if axe != "" else Items.weapon_name(c["inventory"]))
	world._push_inventory(peer)
	world._xp(peer, "Combat", 4.0)
	var left: float = node.health - damage
	if left > 0.0:
		world.cl_structure_hit.rpc(node.id, left)
		return "hit"
	# It comes down, and whatever was in it is there for the taking.
	var gone: Array = [node.kind, node.civ, node.position]
	if Items.weight(node.items) > 0.0:
		world._drop_bag(node.position + Vector3(0.0, 0.3, 0.0), node.items, "Spoils", world.BAG_SECONDS)
	world.cl_structure_remove.rpc(node.id)
	if gone[0] == "townhall" and world.civ.civs.has(gone[1]):
		world.civ.conquered(gone[1], c["civ"], gone[2])
	else:
		world.civ.removed(gone[0], gone[1], gone[2])
	return "hit"


## Each new day, whatever was damaged and still stands is made good.
func tick() -> void:
	if mend_day == world.cal_day():
		return
	mend_day = world.cal_day()
	for node in world.structures.values():
		if node.health < node.max_health():
			world.cl_structure_hit.rpc(node.id, node.max_health())
