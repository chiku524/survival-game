extends RefCounted
## Friends and parties, on the server.
##
## Friends are kept on the character, by the other's key, and only when both
## have agreed. They see each other on the map wherever they are.
##
## A party is a few players who are out together. Those of it who are near
## share experience and count each other's kills towards their hunts. Parties
## are not saved: they last until the server is stopped.

const Balance := preload("res://src/balance.gd")
const Realms := preload("res://src/realms.gd")

var world
## Who has asked whom to be friends: the key asked, to the keys that asked.
var asks := {}
## Parties by number: the keys of those in each, whoever began it first.
var parties := {}
## The number of the party a key is in.
var party_of := {}
## Who has been asked into a party: the key asked, to the key that asked.
var invites := {}
var next_party := 1


## The connection a character is playing on, or 0 if they are away.
func peer_of(key: String) -> int:
	for id in world.peer_key:
		if world.peer_key[id] == key:
			return id
	return 0


## The key of a player who is here, by name, or "".
func find(peer: int, wanted: String) -> String:
	var who: String = world.clean_words(wanted, 40).to_lower()
	if who == "":
		return ""
	for id in world.peer_key:
		if id != peer and str(world.characters[world.peer_key[id]].get("name", "")).to_lower() == who:
			return world.peer_key[id]
	return ""


func friends_of(c: Dictionary) -> Array:
	if not c.has("friends"):
		c["friends"] = []
	return c["friends"]


## The keys of the party a key is in, or none.
func party(key: String) -> Array:
	return parties.get(party_of.get(key, 0), [])


## The others of a player's party who are playing now, as connections.
func mates(peer: int) -> Array:
	var out: Array = []
	var me: String = world.peer_key.get(peer, "")
	for key in party(me):
		var id: int = peer_of(key)
		if id != 0 and id != peer:
			out.append(id)
	return out


## Those of them within so many metres.
func near(peer: int, reach: float) -> Array:
	var from = world.player_position(peer)
	var out: Array = []
	if from == null:
		return out
	for id in mates(peer):
		var at = world.player_position(id)
		if at != null and from.distance_to(at) <= reach:
			out.append(id)
	return out


func tell(id: int, text: String) -> void:
	for key in parties.get(id, []):
		var peer: int = peer_of(key)
		if peer != 0:
			world._notice(peer, text)


## Somebody has come into the game or is going out of it: their friends
## who are playing are told. A party with nobody left playing is forgotten.
func passing(peer: int, coming: bool) -> void:
	var c = world._char(peer)
	if c == null:
		return
	var me: String = world.peer_key.get(peer, "")
	for key in c.get("friends", []):
		var other: int = peer_of(key)
		if other != 0 and other != peer:
			world._notice(other, "Your friend %s %s" % [c["name"], "is here" if coming else "has left"])
	var id: int = party_of.get(me, 0)
	if coming or id == 0:
		return
	for key in parties[id]:
		if key != me and peer_of(key) != 0:
			return
	for key in parties[id]:
		party_of.erase(key)
		invites.erase(key)
	parties.erase(id)
	world.commons.goals.erase(id)


# --- Friends ------------------------------------------------------------------

## Ask a player who is here to be a friend, or agree if they have asked.
func befriend(peer: int, c: Dictionary, wanted: String) -> void:
	var me: String = world.peer_key[peer]
	var key: String = find(peer, wanted)
	if key == "":
		world._notice(peer, "Nobody called %s is here" % world.clean_words(wanted, 40))
		return
	var them: Dictionary = world.characters[key]
	var mine: Array = friends_of(c)
	var who: String = them["name"]
	if key in mine:
		world._notice(peer, "%s is your friend already" % who)
	elif mine.size() >= Balance.FRIENDS_MOST:
		world._notice(peer, "You have as many friends as you can. Remove one first")
	elif friends_of(them).size() >= Balance.FRIENDS_MOST:
		world._notice(peer, "%s has as many friends as they can" % who)
	elif key in asks.get(me, []):
		asks[me].erase(key)
		mine.append(key)
		friends_of(them).append(me)
		world._notice(peer, "You and %s are now friends" % who)
		world._notice(peer_of(key), "You and %s are now friends" % c["name"])
	elif me in asks.get(key, []):
		world._notice(peer, "You have asked %s already" % who)
	else:
		world._notice(peer, "You ask %s to be your friend" % who)
		# Someone who has muted them is not told, and they are not told that.
		if me in them.get("muted", []):
			return
		if not asks.has(key):
			asks[key] = []
		if asks[key].size() < Balance.FRIENDS_MOST:
			asks[key].append(me)
		world._notice(peer_of(key), "%s asks to be your friend. /friend %s agrees" % [c["name"], c["name"]])


## Stop being friends, or turn down someone who has asked.
func unfriend(peer: int, c: Dictionary, wanted: String) -> void:
	var me: String = world.peer_key[peer]
	var who: String = world.clean_words(wanted, 40).to_lower()
	if who == "":
		return
	for key in friends_of(c):
		if world._owner_name(key).to_lower() == who:
			c["friends"].erase(key)
			if world.characters.has(key):
				friends_of(world.characters[key]).erase(me)
			world._notice(peer, "%s is no longer your friend" % world._owner_name(key))
			return
	for key in asks.get(me, []):
		if world._owner_name(key).to_lower() == who:
			asks[me].erase(key)
			world._notice(peer, "You turn %s down" % world._owner_name(key))
			return
	world._notice(peer, "You have no friend called %s" % world.clean_words(wanted, 40))


# --- Parties ------------------------------------------------------------------

## Ask a player who is here into the party, beginning one if need be.
func invite(peer: int, c: Dictionary, wanted: String) -> void:
	var me: String = world.peer_key[peer]
	var key: String = find(peer, wanted)
	if key == "":
		world._notice(peer, "Nobody called %s is here" % world.clean_words(wanted, 40))
		return
	var them: Dictionary = world.characters[key]
	var who: String = them["name"]
	if key in party(me):
		world._notice(peer, "%s is in your party already" % who)
	elif party_of.has(key):
		world._notice(peer, "%s is in another party" % who)
	elif party(me).size() >= Balance.PARTY_MOST:
		world._notice(peer, "Your party is full")
	else:
		world._notice(peer, "You ask %s to join your party" % who)
		if me in them.get("muted", []):
			return
		invites[key] = me
		world._notice(peer_of(key), "%s asks you to join their party. /join agrees" % c["name"])


func join(peer: int, c: Dictionary) -> void:
	var me: String = world.peer_key[peer]
	var from: String = invites.get(me, "")
	if from == "":
		world._notice(peer, "Nobody has asked you to join a party")
		return
	if party_of.has(me):
		world._notice(peer, "Leave the party you are in first")
		return
	invites.erase(me)
	if peer_of(from) == 0:
		world._notice(peer, "%s has gone" % world._owner_name(from))
		return
	var id: int = party_of.get(from, 0)
	if id == 0:
		id = next_party
		next_party += 1
		parties[id] = [from]
		party_of[from] = id
	if parties[id].size() >= Balance.PARTY_MOST:
		world._notice(peer, "That party is full")
		return
	parties[id].append(me)
	party_of[me] = id
	world.commons.queue.erase(peer)
	world.commons.queue.erase(peer_of(from))
	if world.commons.goals.has(id):
		world.commons.sync_goal(id)
	tell(id, "%s has joined the party" % c["name"])


func refuse(peer: int, c: Dictionary) -> void:
	var me: String = world.peer_key[peer]
	var from: String = invites.get(me, "")
	if from == "":
		return
	invites.erase(me)
	world._notice(peer, "You turn %s down" % world._owner_name(from))
	if peer_of(from) != 0:
		world._notice(peer_of(from), "%s will not join your party" % c["name"])


func leave(peer: int, c: Dictionary) -> void:
	var me: String = world.peer_key[peer]
	var id: int = party_of.get(me, 0)
	if id == 0:
		world._notice(peer, "You are in no party")
		return
	var led: bool = parties[id][0] == me
	parties[id].erase(me)
	party_of.erase(me)
	if world.commons.goals.has(id):
		world.commons.send(peer,{"marker":{}})
		world.commons.sync_goal(id)
	world._notice(peer, "You have left the party")
	tell(id, "%s has left the party" % c["name"])
	if not _over(id) and led:
		tell(id, "%s leads the party now" % world._owner_name(parties[id][0]))


## One alone is no party: whether this one has ended.
func _over(id: int) -> bool:
	if parties[id].size() >= 2:
		return false
	tell(id, "The party is over")
	for key in parties[id]:
		party_of.erase(key)
	if world.commons.goals.has(id):
		world.commons.goals.erase(id)
		world.commons.sync_goal(id)
	parties.erase(id)
	return true


## Whoever leads a party is the first in it: the one who began it, and after
## them whoever has been in it longest. They alone can put somebody out.
func put_out(peer: int, c: Dictionary, wanted: String) -> void:
	var me: String = world.peer_key[peer]
	var id: int = party_of.get(me, 0)
	if id == 0:
		world._notice(peer, "You are in no party")
		return
	if parties[id][0] != me:
		world._notice(peer, "Only %s, who leads the party, can put somebody out" % world._owner_name(parties[id][0]))
		return
	var called: String = str(world.clean_words(wanted, 40)).strip_edges()
	var gone: String = ""
	for key in parties[id]:
		if key != me and str(world._owner_name(key)).to_lower() == called.to_lower():
			gone = key
	if gone == "":
		world._notice(peer, "Nobody called %s is in your party" % called)
		return
	parties[id].erase(gone)
	party_of.erase(gone)
	if world.commons.goals.has(id):
		if peer_of(gone):
			world.commons.send(peer_of(gone),{"marker":{}})
		world.commons.sync_goal(id)
	if peer_of(gone) != 0:
		world._notice(peer_of(gone), "%s has put you out of the party" % c["name"])
		show(peer_of(gone), false)
	tell(id, "%s has been put out of the party" % world._owner_name(gone))
	_over(id)


# --- What a player is shown -----------------------------------------------------

## Where a character is, in words, as seen from a spot: "" if they are away.
func where(from, key: String) -> String:
	var peer: int = peer_of(key)
	var at = world.player_position(peer) if peer != 0 else null
	if at == null:
		return ""
	var town: String = world.town_at(at)
	var place: String = town if town != "" else ("%s" if Realms.is_planet(world.terrain.realm_at(at.x, at.z)) else "the %s") % world.terrain.place_name(at.x, at.z)
	if from == null:
		return "in %s" % place
	var far: float = Vector2(at.x - from.x, at.z - from.z).length()
	return "in %s, %s" % [place, "beside you" if far < 30.0 else "%d m %s" % [roundi(far), world.compass(from, at)]]


func state(peer: int) -> Dictionary:
	var c: Dictionary = world._char(peer)
	var me: String = world.peer_key[peer]
	var from = world.player_position(peer)
	var mine: Array = party(me)
	var here: Array = []
	var away: Array = []
	for key in friends_of(c):
		var spot: String = where(from, key)
		var row: Array = [world._owner_name(key), spot != "", spot, key in mine, party_of.has(key)]
		if spot != "":
			here.append(row)
		else:
			away.append(row)
	var with: Array = []
	for key in mine:
		if key != me:
			var spot: String = where(from, key)
			with.append([world._owner_name(key), spot != "", spot])
	return {
		"friends": here + away,
		"asks": asks.get(me, []).map(func(key): return world._owner_name(key)),
		"party": with,
		"invite": world._owner_name(invites[me]) if invites.has(me) else "",
		"room": mine.size() < Balance.PARTY_MOST,
	}


func show(peer: int, open: bool) -> void:
	if world._is_local(peer):
		world.hud.social.show_state(state(peer), open)
	else:
		world.cl_social.rpc_id(peer, state(peer), open)


## What a player asks of all this.
func do(peer: int, c: Dictionary, action: String, arg) -> void:
	match action:
		"social_open":
			show(peer, true)
			return
		"social_look":
			pass
		"friend_ask":
			if typeof(arg) == TYPE_STRING:
				befriend(peer, c, arg)
		"friend_drop":
			if typeof(arg) == TYPE_STRING:
				unfriend(peer, c, arg)
		"party_ask":
			if typeof(arg) == TYPE_STRING:
				invite(peer, c, arg)
		"party_join":
			join(peer, c)
		"party_no":
			refuse(peer, c)
		"party_leave":
			leave(peer, c)
		"party_out":
			if typeof(arg) == TYPE_STRING:
				put_out(peer, c, arg)
	show(peer, false)


## For the map: whom a player is shown, and why. Each is a connection to
## 1 for their civilization, 2 for a friend, 4 for their party, added up.
## `by_key` is every key that is playing to its connection.
func seen_by(peer: int, by_key: Dictionary) -> Dictionary:
	var seen := {}
	var c = world._char(peer)
	if c == null:
		return seen
	for key in c.get("friends", []):
		if by_key.has(key):
			seen[by_key[key]] = 2
	for key in party(world.peer_key[peer]):
		if by_key.has(key) and by_key[key] != peer:
			seen[by_key[key]] = int(seen.get(by_key[key], 0)) | 4
	return seen
