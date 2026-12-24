extends RefCounted
## Short-lived combat state belongs to the server. Timers use world time,
## so pausing a solo world also pauses its openings.
const Items := preload("res://src/items.gd")
const RESCUE_SECONDS := 18
var fallen := {}


func down(w, peer: int) -> bool:
	var c = w._char(peer)
	if c == null or c.health > 0 or fallen.has(peer) or c.get("rescue_ready", 0.0) > w.age:
		return false
	var helpers: Array = w.social.near(peer, 35.0).filter(func(id): return w._char(id).health > 0)
	if helpers.is_empty():
		return false
	fallen[peer] = w.age + RESCUE_SECONDS
	c.health = 0.0
	c["rescue_interrupted"] = true
	c.blocking = false
	w.combat.clear_actions(peer)
	w.batches.erase(peer)
	w.fishers.erase(peer)
	w.field_event(peer, "down", RESCUE_SECONDS)
	for id in helpers:
		w.field_event(id, "rescue", peer)
	return true


func revive(w, peer: int) -> bool:
	if fallen.is_empty():
		return false
	var helper = w._char(peer)
	if helper == null or helper.health <= 0:
		return false
	for id in w.social.near(peer, 3.0):
		if fallen.get(id, 0.0) <= w.age or w._wall_between(w.player_position(peer), w.player_position(id)):
			continue
		if helper.blocking or helper.stamina < 20:
			w._notice(peer, "Release guard and recover 20 stamina to revive")
			return true
		helper.stamina -= 20.0
		var ally = w._char(id)
		ally.health = 35.0
		ally.erase("rescue_interrupted")
		fallen.erase(id)
		ally["rescue_ready"] = w.age + 90.0
		w.field_event(id, "down", 0)
		for mate in w.social.mates(id):
			w.field_event(mate, "rescued", id)
		w._notice(id, helper.name + " brought you back to your feet")
		w._notice(peer, "Revived " + ally.name)
		return true
	return false


# Party openings are consumed once, by another nearby party member.
# Keep the marker on the victim so this costs no per-frame scans.
static func link(w, peer: int, beast) -> bool:
	if not w.peer_key.has(peer):
		return false
	var team: int = w.social.party_of.get(w.peer_key[peer], 0)
	if team == 0:
		return false
	var first: int = beast.link_peer
	if first != peer and beast.link_until > w.age and w.peer_key.get(first) == beast.link_key and first in w.social.near(peer, 20.0) and w._char(first).health > 0:
		beast.link_until = 0.0
		w._notice(first, "Crossfire with " + w.player_names.get(peer, "a party member"))
		return true
	beast.link_key = w.peer_key[peer]
	beast.link_peer = peer
	beast.link_until = w.age + 2.0
	return false


static func airborne(w, peer: int, at: Vector3) -> bool:
	var ground: float = w.terrain.height_at(at.x, at.z)
	if at.y < maxf(ground, w.terrain.water_level) + 0.4 or w.hauls.has(peer):
		return false
	if w._is_local(peer):
		return not w.player.is_on_floor()
	return not w._stood_on(peer, at, ground)


# Third-hit bonuses shared with the practice target.
static func finisher(style: String, heavy: bool) -> Array:
	var bonus := 0.85 if heavy else 0.45
	match style:
		"Greatsword": return ["Cleave", bonus + 0.2, 25.0]
		"Warhammer": return ["Anvil", bonus, 60.0]
		"Chainblade": return ["Bind", bonus, 35.0]
		"Longbow": return ["Volley", bonus + 0.25, 0.0]
		"Glaive": return ["Crescent", bonus, 25.0]
		"Dual Daggers": return ["Rend", bonus, 0.0]
		"Arcane Staff": return ["Surge", bonus + 0.15, 15.0]
	return ["Finisher", bonus, 0.0]
