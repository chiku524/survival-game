extends RefCounted
## Server-owned wild combat. Clients request a move and aim point only.
const Balance := preload("res://src/balance.gd")
const Items := preload("res://src/items.gd")
const Skills := preload("res://src/skills.gd")
const CHARGE_MS := 850
const PARRY_MS := 190
const COOLDOWN := 6000
var charges := {}
var recovery := {}
var guards := {}
var guard_ready := {}


func clear(peer: int) -> void:
	for table in [charges, recovery, guards, guard_ready]:
		table.erase(peer)


func guard(peer: int, c: Dictionary, raised: bool) -> void:
	var now := Time.get_ticks_msec()
	if not raised:
		guards.erase(peer)
	elif not c.blocking:
		charges.erase(peer)
		if now >= guard_ready.get(peer, 0) and now >= c.next_swing:
			guards[peer] = now + PARRY_MS
			guard_ready[peer] = now + 900
	c.blocking = raised


func parry(combat, peer: int, attacker: int, source: Variant) -> bool:
	var w = combat.world
	var c = w._char(peer)
	if attacker < 0 or attacker >= w.creatures.size() or not source is Vector3 or c == null or not c.blocking:
		return false
	if Time.get_ticks_msec() > guards.get(peer, -1) or c.stamina < 6.0 or w.town_at(c.pos) != "":
		return false
	var yaw: float = combat._yaw(peer)
	var offset: Vector3 = source - c.pos
	if Vector2(-sin(yaw), -cos(yaw)).dot(Vector2(offset.x, offset.z).normalized()) <= 0.3:
		return false
	guards.erase(peer)
	c.stamina -= 2.0 if w.Gear.worn(c, "accessory") == "Choir Locket" else 6.0
	var beast = w.creatures[attacker]
	beast.pressure(60.0)
	combat.counters[peer] = {"target": attacker, "until": Time.get_ticks_msec() + Balance.COUNTER_MS}
	w._notice(peer, "Perfect parry! Release guard and counter.")
	return true


func start(w, peer: int, c: Dictionary) -> void:
	var weapon := Items.striking(c.inventory, c.get("held", ""))
	var now := Time.get_ticks_msec()
	if weapon == "" or c.blocking or c.health <= 0 or now < c.next_swing or now - charges.get(peer, {}).get("start", -1000) < 250:
		return
	charges[peer] = {"start": now, "weapon": weapon}
	w.tell_windup(peer, CHARGE_MS / 1000.0)


static func rank(hits: int) -> int:
	return mini(10, floori(sqrt(maxi(0, hits) / 5.0)))


static func aim_point(beast) -> Vector3:
	return beast.shape.global_position


func visible(w, peer: int, beast, at: Vector3, aim: Vector3) -> Dictionary:
	var eye := at + Vector3.UP * 1.45
	var end := aim + (aim - eye).normalized() * 0.65
	var query := PhysicsRayQueryParameters3D.create(eye, w.terrain.first_ground(eye, end))
	if w._is_local(peer):
		query.exclude = [w.player.get_rid()]
	elif w.remote_players.has(peer):
		query.exclude = [w.remote_players[peer].body.get_rid()]
	var result: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(query)
	return result if result.get("collider") == beast else {}


func strike(combat, peer: int, c: Dictionary, at: Vector3, args: Variant) -> void:
	if not args is Array or args.size() != 3 or not args[0] is int or not args[1] is String or not args[2] is Vector3:
		return
	var w = combat.world
	var index: int = args[0]
	var move: String = args[1]
	var aim: Vector3 = args[2]
	var now := Time.get_ticks_msec()
	var weapon := Items.striking(c.inventory, c.get("held", ""))
	var info: Dictionary = Items.ITEMS.get(weapon, {})
	var style := Items.discipline(weapon)
	var heavy := move == "heavy"
	var art := move == "art"
	var leap := move == "leap"
	var charge: Dictionary = charges.get(peer, {})
	charges.erase(peer)
	if weapon == "" or (not heavy and not leap and not info.has("art")) or move not in ["light", "heavy", "art", "leap"]:
		return
	if heavy and (charge.get("weapon") != weapon or now - charge.start < 200 or now - charge.start > 4000):
		return
	if art and now < recovery.get(peer, 0):
		w._notice(peer, "Ability ready in %d s" % ceili((recovery[peer] - now) / 1000.0))
		return
	if index < 0 or index >= w.creatures.size() or not aim.is_finite() or c.health <= 0 or c.blocking or now < c.next_swing:
		return
	var beast = w.creatures[index]
	if not beast.is_alive() or beast.is_tame() or w.town_at(at) != "" or w.town_at(beast.global_position) != "":
		return
	var reach: float = info.reach + 0.8
	if leap:
		if style in ["Longbow", "Arcane Staff"] or not combat.battle.airborne(w, peer, at):
			return
		reach += 1.25
	elif style == "Longbow":
		reach = 48.0
	elif style == "Arcane Staff":
		reach = 26.0
	elif art and style == "Chainblade":
		reach = 11.0
	if at.distance_to(beast.global_position) > reach or aim.distance_to(aim_point(beast)) > 4.0:
		return
	var contact := visible(w, peer, beast, at, aim)
	if contact.is_empty():
		return
	if style == "Longbow" and not Items.has(c.inventory, "Arrow"):
		w._notice(peer, "You need arrows")
		return
	var cost := Items.swing_stamina(info) + (12.0 if art or leap else (8.0 if heavy else 0.0))
	if not combat.ready(peer, c, cost, Items.swing_seconds(info) - 0.06):
		return
	if style == "Longbow":
		c.inventory.Arrow -= 1
	if art:
		recovery[peer] = now + COOLDOWN
		w.field_event(peer, "art_ready", COOLDOWN)
	var charged: bool = heavy and now - charge.start >= CHARGE_MS
	# Preserve a chain begun in time while the player draws back.
	if heavy and combat.chains.has(peer):
		var previous: Dictionary = combat.chains[peer]
		if previous.until >= charge.start:
			previous.until += mini(CHARGE_MS, now - int(charge.start))
	var hits: int = combat.chain_hit(peer, index, weapon)
	var counter: bool = combat.take_counter(peer, index)
	var crit: bool = counter or beast.stagger_left > 0 or (style == "Longbow" and contact.position.y > aim_point(beast).y + beast.shape.position.y * 0.35)
	var power := 2.15 if charged else (1.45 if heavy or art else 1.0)
	var finish: Array = combat.battle.finisher(style, heavy)
	if hits == 3:
		power += finish[1]
	if leap:
		power += 0.55
	if crit:
		power += 0.65
	var mastery := 0
	if info.has("art"):
		if not c.has("mastery"):
			c.mastery = {}
		var total := int(c.mastery.get(style, 0)) + 1
		c.mastery[style] = total
		mastery = rank(total)
		if mastery > rank(total - 1):
			w._notice(peer, "%s mastery %d  •  +%d%%" % [weapon, mastery, mastery * 3])
	var base: float = info.damage * (1.0 + Skills.level_of(c.skills, "Combat") / 100.0) * (1.0 + mastery * 0.03)
	var force := 62.0 if charged else (38.0 if heavy else 15.0)
	if info.has("art") and w.Gear.worn(c, "accessory") == "Tempest Knot":
		c.stamina = minf(100.0, c.stamina + 3.0)
	if info.get("socket") == 1:
		base *= 1.10
	elif info.get("socket") == 2:
		c.stamina = minf(100.0, c.stamina + 2.0)
	var tag: String = info.art if art else ("Charged" if charged else ("Heavy" if heavy else ""))
	if hits == 3:
		force += finish[2]
		if not art:
			tag = finish[0]
			if style == "Glaive":
				_sweep(w, peer, c, beast, at, base * 0.55, true)
	if leap:
		tag = "Plunge" if hits != 3 else "Sky " + str(finish[0])
		force += 40.0
	var wet: bool = Items.original(weapon) == "Raincaller" or w.rain_amount > 0.3 or beast.global_position.y < w.terrain.water_level
	if style == "Arcane Staff":
		tag = "Lightning" if wet else "Fire"
		power += 0.35 if wet else 0.15
	if art:
		match style:
			"Dual Daggers":
				combat.dodges[peer] = now
				beast.bleed(peer, w.peer_key[peer])
			"Greatsword":
				force = 150.0
			"Warhammer":
				beast.fracture = 6.0
				_sweep(w, peer, c, beast, at, base, false)
			"Glaive":
				_sweep(w, peer, c, beast, at, base, true)
				force = 105.0
			"Chainblade":
				if not beast.kind in beast.GREAT and not beast.guardian():
					var pull: Vector3 = at - beast.global_position
					pull.y = 0
					beast.move_and_collide(pull.limit_length(clampf(pull.length() - 2.0, 0.0, 5.0)))
					beast.global_position.y = w.terrain.height_at(beast.global_position.x, beast.global_position.z)
				force = 65.0
			"Longbow":
				power += 1.0 if crit else 0.45
			"Arcane Staff":
				if wet:
					_sweep(w, peer, c, beast, at, base, false)
				else:
					power += 0.7
	elif style == "Dual Daggers" and hits == 3:
		beast.bleed(peer, w.peer_key[peer])
	w._wear(peer, weapon)
	w._push_inventory(peer)
	w._tell_swing(peer)
	w.field_event(peer, "hit", hits)
	if info.get("socket") == 2:
		force += 15.0
	w._hit_creature(peer, c, beast, base * power, force, tag, crit, mastery, weapon)
	if not beast.is_alive():
		combat.chains.erase(peer)
	elif style == "Arcane Staff":
		beast.element = "Lightning" if wet else "Fire"
		beast.elemental_until = w.age + 4.0


func _sweep(w, peer: int, c: Dictionary, primary, at: Vector3, base: float, arc: bool) -> void:
	var centre: Vector3 = at if arc else primary.global_position
	var forward: Vector3 = at.direction_to(primary.global_position)
	var count := 0
	for other in w.nearby_herds(centre, 5.0):
		if other == primary or not other.is_alive() or other.is_tame() or centre.distance_squared_to(other.global_position) > (25.0 if arc else 12.25):
			continue
		if arc and at.direction_to(other.global_position).dot(forward) < 0.1:
			continue
		if w.town_at(other.global_position) != "" or visible(w, peer, other, at, aim_point(other)).is_empty():
			continue
		w._hit_creature(peer, c, other, base * 0.75, 100.0 if arc else 45.0, "Sweep" if arc else "Shock")
		count += 1
		if count == 4:
			break
