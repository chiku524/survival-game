extends RefCounted

const Items := preload("res://src/items.gd")
const Balance := preload("res://src/balance.gd")
const StructureScript := preload("res://src/structure.gd")
const Realms := preload("res://src/realms.gd")
## BOING wallets, on the server. Two kinds, both shown at the bank with their
## BOING balance:
##
## - The game wallet, made for every account when it is made (and for any
##   character without one when it first comes to the bank). Its key is made
##   and kept by the BOING sidecar (tools/boing-sidecar), a small service run
##   beside the server, and never comes here. Its address is kept on the
##   character as "wallet". A player can take the key out through a one-off
##   link, to hold the wallet in Boing Express themselves.
## - A wallet of their own, linked if they like. The game cannot check a
##   wallet's signature itself, and that wallet lives in the player's browser,
##   so the sidecar gives a link to sign at; this waits for the signing and
##   keeps the address on the character as "boing".
##
## A world has wallets only when it is given the sidecar's address and token,
## in BOING_SIDECAR_URL and BOING_SIDECAR_TOKEN (or --boing= and
## --boing-token=). Without them none of this shows.
##
## Coins move too, where the sidecar has the game coin's token and the
## treasury's key (see its README). At the bank a player can take coins out,
## as tokens sent from the treasury to their own linked wallet (or to their
## game wallet if they have linked none), and bring tokens in from their game
## wallet as coins. Each move is a payment with an id, kept on the character
## as "boing_pay" until the sidecar says it is done or failed, so that a
## restart of either side picks it up:
##
## - Taking out: the coins leave the character first, and come back if the
##   payment fails, or if the sidecar never heard of it.
## - Bringing in: the coins come to the character only once the tokens are
##   with the treasury on the chain.
##
## Rare finds and titles too, where the sidecar has their contracts:
##
## - A rare find (a relic, a gem, a pearl, a great beast's trophy) can be sent
##   out at the bank as an NFT, to the same wallet coins go to, and an NFT of
##   this world's in the game wallet brought back in as the find. It leaves
##   the pack first, and comes back if the NFT is not made.
## - Titles are earned in play (founding a civilization, a share in felling a
##   great beast, a skill taken as far as it goes, a relic found), in a world
##   with BOING, and kept on the character as "titles". Each is also minted to the player's wallet as
##   a soulbound item, which can never be passed on.
##
## And the world's own, where the sidecar keeps them:
##
## - A charter for each civilization, minted to its founder's wallet as an
##   NFT when it is founded.
## - A leader can claim the civilization's name as a .boing name at the bank,
##   for coins. It is registered for a year and handed to the leader's wallet.
## - House deeds: a house a player has built in the wild (their pieces that
##   touch one another, with a floor) can go out at the bank as a deed, an
##   NFT. Whoever brings that deed in, from their game wallet, has the house:
##   every piece of it still standing and still the maker's becomes theirs.
##   Until then it stays the maker's.
## - Each season's history is published, when the season ends, as a chronicle
##   kept on BOING for good, and the island's history says where.
##
## And mini planets, where the sidecar has the planets' collection: each NFT
## of it is a small world of its own (see realms.gd), and whoever holds one,
## in their game wallet or the wallet they linked, can fly a star skiff
## there (voyage.gd). What each address holds is read from the chain at most
## once a minute.
##
## No key is ever held here.

## Seconds between asking the sidecar whether a link has been signed.
const POLL_SECONDS := 3.0
## How long a balance read is trusted before it is read again.
const BALANCE_SECONDS := 60.0
## How long to wait on the sidecar before giving up on a call.
const TIMEOUT_SECONDS := 10.0
## A payment the sidecar has never heard of after this long was never made.
const UNHEARD_SECONDS := 60.0
## Polls between looks over every character for payments still on their way.
const SCAN_POLLS := 20
## What can go out to BOING as an NFT: what is only ever found, and what the
## great beasts leave.
const RARE := Items.FOUND_ONLY + ["Great Tusk", "Red Pelt", "Great Horn", "Pale Fang"]
## What a .boing name for a civilization costs, in coins (BOING's own rent
## is paid by the world's treasury).
const NAME_COINS := 300
## The fewest pieces that make a house that can have a deed.
const DEED_LEAST := 4
## Pieces this near one another are one house.
const DEED_TOUCH := 3.3
## The titles, by the name the sidecar knows them by.
const TITLES := {
	"founder": "Founder",
	"slayer": "Beast Slayer",
	"master": "Master",
	"relic": "Relic Finder",
}

var world
var url := ""
var token := ""
## Links waiting to be signed, by character key: {code, url, until}.
var waiting := {}
## Export links handed out, by character key: {url, until}.
var exporting := {}
## Game wallets being made, by character key.
var making := {}
## Balances read, by address: {boing, at, reading}. `boing` is "" until one
## has been read, or if it could not be.
var balances := {}
## How calls reach the sidecar: (method, path, body, done(code, reply)). The
## tests put a stand-in here.
var call_sidecar := Callable()
var _poll_timer: Timer
## Whether coins move here, as the sidecar says: null until it has said.
var coins_on = null
## Whether rare finds go out, and titles are minted, as the sidecar says.
var items_on := false
var titles_on := false
var chronicles_on := false
var names_on := false
var planets_on := false
## The mini planets each address holds, by address: {list, at, reading}.
var held_planets := {}
## The season last seen, and chronicles on their way: id -> {title, text, at}.
var season_seen := -1
var chronicling := {}
## This world's NFTs each game wallet holds, by address: {list, at, reading}.
var held_items := {}
## Coins each character can still take out today, by key, as last heard.
var left_today := {}
## When each character's bank terms were last asked for, by key.
var bank_read := {}
## Characters with payments on their way, by key, and those being asked about.
var paying := {}
var asking := {}
var _polls := 0


func setup(given_url: String, given_token: String) -> void:
	url = given_url.strip_edges().trim_suffix("/")
	token = given_token.strip_edges()
	if not enabled():
		return
	if not call_sidecar.is_valid():
		call_sidecar = _http
	# Whether coins, finds, titles, chronicles and names go on the chain here.
	_read_bank("")
	_poll_timer = Timer.new()
	_poll_timer.wait_time = POLL_SECONDS
	_poll_timer.timeout.connect(_poll)
	world.add_child(_poll_timer)
	_poll_timer.start()


func enabled() -> bool:
	return url != "" and token != ""


## A short form of an address to show: 0x1a2b…9f0e.
static func short(address: String) -> String:
	return address.substr(0, 6) + "…" + address.substr(address.length() - 4) if address.length() > 12 else address


## What the bank says about the player's wallets, for the bank box window:
## a line for each, as {text, button, action, url}. Empty if this world has
## no wallets.
func bank_words(key: String, c: Dictionary) -> Array:
	if not enabled():
		return []
	var lines: Array = []
	var game: String = c.get("wallet", "")
	var now: int = Time.get_ticks_msec()
	if game == "":
		lines.append({"text": "Your game wallet is being made.", "button": "", "action": "", "url": ""})
	elif exporting.has(key) and now < int(exporting[key]["until"]):
		lines.append({"text": "Game wallet %s: %s. To see its key, open this link. It works once, for ten minutes:" % [short(game), _worth(game)], "button": "Open link", "action": "", "url": exporting[key]["url"]})
	else:
		lines.append({"text": "Game wallet %s: %s." % [short(game), _worth(game)], "button": "Export key", "action": "boing_export", "url": ""})
	var own: String = c.get("boing", "")
	if own != "":
		lines.append({"text": "Your own wallet %s: %s." % [short(own), _worth(own)], "button": "Unlink", "action": "boing_unlink", "url": ""})
	elif waiting.has(key):
		lines.append({"text": "Open this link in a browser with Boing Express and sign. It works once, for ten minutes:", "button": "Open link", "action": "", "url": waiting[key]["url"]})
	else:
		lines.append({"text": "Have a Boing Express wallet of your own? Link it to see it here too.", "button": "Link wallet", "action": "boing_link", "url": ""})
	if coins_on == true and game != "":
		lines.append(_coins_line(key, c))
	if items_on and game != "":
		lines.append_array(_item_lines(c))
		lines.append_array(_deed_lines(key, c))
	if names_on and game != "":
		var named: Dictionary = _name_line(c)
		if not named.is_empty():
			lines.append(named)
	if planets_on:
		for n in planets_of(c):
			lines.append({"text": "Your mini planet: %s. Fly there in a star skiff, for %d starfuel." % [Realms.planet_words(n), Realms.PLANET_FUEL], "button": "", "action": "", "url": ""})
	return lines


# --- Mini planets ---------------------------------------------------------------

## The mini planets a character holds, by number, lowest first: those in
## their game wallet and in the wallet they linked, as last read.
func planets_of(c: Dictionary) -> Array:
	var out: Array = []
	if not enabled() or not planets_on:
		return out
	for address in [c.get("wallet", ""), c.get("boing", "")]:
		for n in held_planets.get(address, {}).get("list", []):
			if not n in out:
				out.append(n)
	out.sort()
	return out


## Read again which planets a character's wallets hold, if what is known is
## a minute old or more. `changed` is called if what they hold has changed.
func read_planets(c: Dictionary, changed: Callable = Callable()) -> void:
	if not enabled():
		return
	if not planets_on:
		# Not known yet whether this world has planets: ask, then read.
		_read_bank("")
		return
	for address in [c.get("wallet", ""), c.get("boing", "")]:
		if address != "":
			_read_planets(address, changed)


func _read_planets(address: String, changed: Callable) -> void:
	var read: Dictionary = held_planets.get(address, {})
	if not read.is_empty() and (read.get("reading", false) or Time.get_ticks_msec() - int(read["at"]) < BALANCE_SECONDS * 1000.0):
		return
	held_planets[address] = {"list": read.get("list", []), "at": Time.get_ticks_msec(), "reading": true}
	call_sidecar.call("GET", "/api/planets/" + address, null, func(code: int, reply) -> void:
		var list: Array = held_planets.get(address, {}).get("list", [])
		if code == 200 and typeof(reply) == TYPE_DICTIONARY and typeof(reply.get("planets")) == TYPE_ARRAY:
			list = []
			for n in reply["planets"]:
				if typeof(n) in [TYPE_INT, TYPE_FLOAT] and Realms.is_planet(Realms.realm_of_planet(int(n))) and not int(n) in list:
					list.append(int(n))
			list.sort()
		var was: Array = held_planets.get(address, {}).get("list", [])
		held_planets[address] = {"list": list, "at": Time.get_ticks_msec(), "reading": false}
		if list != was:
			if changed.is_valid():
				changed.call()
			_show_if_open(address)
	)


## A line for the skiff's list about mini planets: what the pilot holds, or
## how to come to hold one.
func planets_hint(c: Dictionary) -> String:
	if not enabled() or not planets_on:
		return ""
	if planets_of(c).is_empty():
		return "Mini planets: whoever holds one of this world's planet NFTs on BOING, in their game wallet or a wallet linked at the bank, can fly here to it, a world of their own to gather on."
	return "Your mini planets are yours alone to fly to, with your party; the rarer the planet, the richer it is."


## The bank's line about the leader's civilization's .boing name, or {}.
func _name_line(c: Dictionary) -> Dictionary:
	var civ_of = world.civ.civs.get(c.get("civ", -1))
	if civ_of == null:
		return {}
	if str(civ_of.get("boing_name", "")) != "":
		return {"text": "%s is %s.boing on BOING." % [civ_of["name"], civ_of["boing_name"]], "button": "", "action": "", "url": ""}
	if int(civ_of["members"].get(world.peer_key.get(_peer_of_char(c), ""), -1)) < 2:
		return {}
	for p in c.get("boing_pay", {}).values():
		if p["kind"] == "name":
			return {"text": "Claiming %s.boing. It takes a minute or two." % str(p.get("name", "")), "button": "", "action": "", "url": ""}
	var label: String = name_label(civ_of["name"])
	if label == "":
		return {}
	return {"text": "Claim %s.boing for %s, for a year, to your own wallet or game wallet: %d coins." % [label, civ_of["name"], NAME_COINS], "button": "Claim name", "action": "boing_name", "url": ""}


## A civilization's name as a .boing name: small letters, digits and
## hyphens, 3 to 32 of them. "" if it cannot be one.
static func name_label(civ_name: String) -> String:
	var out := ""
	for ch in civ_name.to_lower():
		if "abcdefghijklmnopqrstuvwxyz0123456789".contains(ch):
			out += ch
		elif not out.ends_with("-") and out != "":
			out += "-"
	out = out.trim_suffix("-").substr(0, 32).trim_suffix("-")
	return out if out.length() >= 3 else ""


func _peer_of_char(c: Dictionary) -> int:
	for peer in world.peer_key:
		if world.characters.get(world.peer_key[peer]) == c:
			return peer
	return 0


## The bank's lines about house deeds: each house of the player's that could
## have one.
func _deed_lines(key: String, c: Dictionary) -> Array:
	var lines: Array = []
	var busy: bool = not _open_pay(c).is_empty()
	for house in houses(key, c):
		lines.append({"text": "Your house of %d pieces %s: take its deed out as an NFT. Whoever brings the deed in has the house; until then it stays yours." % [house.size(), _where_is(house)], "button": "" if busy else "Deed out", "action": "boing_deed", "arg": int(house[0]), "url": ""})
	return lines


## Where a house is, in words.
func _where_is(pieces: Array) -> String:
	var at: Vector3 = world.structures[pieces[0]].position
	return "on %s" % world.terrain.place_name(at.x, at.z) if Realms.is_planet(world.terrain.realm_at(at.x, at.z)) else "in %s" % world.terrain.place_name(at.x, at.z)


## Server: a character's houses that could have a deed: their own pieces
## outside any civilization's land, not in a deed already, that touch one
## another, with a floor and at least DEED_LEAST pieces. Each is a list of
## piece ids, lowest first.
func houses(key: String, c: Dictionary) -> Array:
	var dealt := {}
	for deed in c.get("deeds", {}).values():
		for id in deed:
			dealt[int(id)] = true
	var mine: Array = []
	for id in world.structures:
		var node = world.structures[id]
		if node.owner_key == key and not dealt.has(id) and node.kind in StructureScript.ENCLOSING and not node.kind in ["townhall", "outpost"] and world.claim_at(node.position).is_empty():
			mine.append(id)
	var found: Array = []
	var seen := {}
	for start in mine:
		if seen.has(start):
			continue
		var group: Array = [start]
		seen[start] = true
		var i := 0
		while i < group.size():
			var from: Vector3 = world.structures[group[i]].position
			for other in mine:
				if not seen.has(other) and world.structures[other].position.distance_to(from) <= DEED_TOUCH:
					seen[other] = true
					group.append(other)
			i += 1
		group.sort()
		if group.size() >= DEED_LEAST and group.any(func(id): return world.structures[id].kind in ["floor","flagstone"]):
			found.append(group)
	return found


## The bank's lines about rare finds: what is carried, to send out, and what
## the game wallet holds, to bring in.
func _item_lines(c: Dictionary) -> Array:
	var lines: Array = []
	var busy: bool = not _open_pay(c).is_empty()
	for item in RARE:
		if Items.has(c["inventory"], item):
			lines.append({"text": "%s: send one out to %s as an NFT." % [item, _where(c)], "button": "" if busy else "Send out", "action": "boing_item_out", "arg": item, "url": ""})
	var held: Dictionary = held_items.get(c.get("wallet", ""), {})
	for nft in held.get("list", []):
		lines.append({"text": "In your game wallet: %s, as an NFT. Bring it in to have it back." % str(nft["item"]), "button": "" if busy else "Bring in", "action": "boing_item_in", "arg": str(nft["token"]), "url": ""})
	if lines.is_empty():
		lines.append({"text": "Rare finds (relics, gems, pearls and great beasts' trophies) can go out to BOING as NFTs here. To bring one in, it must be in your game wallet.", "button": "", "action": "", "url": ""})
	return lines


## The first payment of a character's still on its way, titles left out, or {}.
func _open_pay(c: Dictionary) -> Dictionary:
	for id in c.get("boing_pay", {}):
		if c["boing_pay"][id]["kind"] in ["withdraw", "deposit", "item_out", "item_in"]:
			return c["boing_pay"][id]
	return {}


## The bank's line about moving coins: what is on its way, or the amount box
## with Take out and Bring in.
func _coins_line(key: String, c: Dictionary) -> Dictionary:
	var p: Dictionary = _open_pay(c)
	if not p.is_empty():
		var words: String = {
			"withdraw": "Sending %d coins to %s as tokens." % [int(p["amount"]), _where(c)],
			"deposit": "Bringing in %d coins from your game wallet." % int(p["amount"]),
			"item_out": "Sending %s out to %s as an NFT." % [str(p.get("item", "")), _where(c)],
			"item_in": "Bringing in %s from your game wallet." % str(p.get("item", "")),
		}.get(p["kind"], "Something is on its way.")
		return {"text": words + " This takes a few seconds.", "button": "", "action": "", "url": ""}
	var words := "Coins on BOING: take coins out as tokens to %s, or bring tokens in from your game wallet. To bring in tokens from another wallet, send them to your game wallet first; its address is copied with Copy address." % _where(c)
	if left_today.has(key):
		words += " You can take out %d more today." % int(left_today[key])
	return {"text": words, "button": "", "action": "", "url": "", "coins": true, "address": c.get("wallet", "")}


## Where coins taken out go: the player's own wallet, else the game wallet.
func _where(c: Dictionary) -> String:
	var own: String = c.get("boing", "")
	return "your own wallet %s" % short(own) if own != "" else "your game wallet %s" % short(c.get("wallet", ""))


## What the Esc menu says about the player's wallets: a line for each, with
## no buttons (those are at the bank). Empty if this world has no wallets.
func menu_words(c: Dictionary) -> Array:
	if not enabled():
		return []
	var lines: Array = []
	var game: String = c.get("wallet", "")
	lines.append("Game wallet %s: %s" % [short(game), _worth(game)] if game != "" else "Your game wallet is being made.")
	var own: String = c.get("boing", "")
	if own != "":
		lines.append("Your own wallet %s: %s" % [short(own), _worth(own)])
	for n in planets_of(c):
		lines.append("Mini planet: " + Realms.planet_words(n))
	var titles: Dictionary = c.get("titles", {})
	if not titles.is_empty():
		var named := PackedStringArray()
		for title in TITLES:
			if titles.has(title):
				named.append(TITLES[title] + (" (on BOING)" if titles[title] == "chain" else ""))
		lines.append("Titles: " + ", ".join(named))
	return lines


## A balance as the bank says it: BOING, and the game coin where coins move.
func _worth(address: String) -> String:
	var read: Dictionary = balances.get(address, {})
	var amount: String = read.get("boing", "")
	if amount != "":
		var coins: String = read.get("coins", "")
		return ("%s BOING and %s coin%s (testnet)" % [amount, coins, "" if coins == "1" else "s"]) if coins != "" else "%s BOING (testnet)" % amount
	return "reading the balance" if read.is_empty() or read.get("reading", false) else "the balance could not be read"


## Server: make a character's game wallet, if it has none. Called when an
## account is made, and when a character without one comes to the bank.
func make_wallet(key: String) -> void:
	if not enabled() or making.has(key) or not world.characters.has(key) or world.characters[key].get("wallet", "") != "":
		return
	making[key] = true
	call_sidecar.call("POST", "/api/wallet", {"account": key}, func(code: int, reply) -> void:
		making.erase(key)
		var address: String = str(reply.get("address", "")).to_lower() if code == 200 and typeof(reply) == TYPE_DICTIONARY else ""
		if not _is_address(address) or not world.characters.has(key):
			return
		world.characters[key]["wallet"] = address
		world.saving.soon(world.saving.char_part(key))
		var peer: int = _peer_of(key)
		if peer != 0:
			freshen(peer, world.characters[key])
			_show(peer)
	)


## Server: a player at the bank asks for the key of their game wallet.
func export_key(peer: int, key: String, c: Dictionary) -> void:
	if not enabled() or c.get("wallet", "") == "":
		return
	call_sidecar.call("POST", "/api/wallet/export", {"account": key}, func(code: int, reply) -> void:
		if code != 200 or typeof(reply) != TYPE_DICTIONARY or not reply.has("url"):
			world._notice(peer, "The bank cannot reach BOING just now")
			return
		exporting[key] = {"url": str(reply["url"]), "until": Time.get_ticks_msec() + int(reply.get("seconds", 600)) * 1000}
		_show(peer)
	)


## Server: a player at the bank asks to link a wallet.
func link(peer: int, key: String, c: Dictionary) -> void:
	if not enabled():
		return
	if c.get("boing", "") != "":
		world._notice(peer, "Your BOING wallet is linked already")
		return
	if waiting.has(key) and Time.get_ticks_msec() < int(waiting[key]["until"]):
		_show(peer)
		return
	call_sidecar.call("POST", "/api/challenge", {"character": key, "label": c.get("name", "a traveller")}, func(code: int, reply) -> void:
		if code != 200 or typeof(reply) != TYPE_DICTIONARY or not reply.has("code"):
			world._notice(peer, "The bank cannot reach BOING just now")
			return
		waiting[key] = {"code": str(reply["code"]), "url": str(reply["url"]), "until": Time.get_ticks_msec() + int(reply.get("seconds", 600)) * 1000}
		_show(peer)
	)


## Server: a player unlinks their wallet.
func unlink(peer: int, c: Dictionary) -> void:
	if c.get("boing", "") == "":
		return
	c.erase("boing")
	world._notice(peer, "Your BOING wallet is no longer linked")
	_show(peer)


## Server: the bank box window is about to be shown; make the game wallet if
## there is none, read the balances again if the ones held are old, and show
## the window again when they come.
func freshen(peer: int, c: Dictionary) -> void:
	if not enabled():
		return
	if c.get("wallet", "") == "":
		make_wallet(world.peer_key.get(peer, ""))
	if coins_on != false:
		_read_bank(world.peer_key.get(peer, ""))
	for address in [c.get("wallet", ""), c.get("boing", "")]:
		if address != "":
			_read_balance(address)
	if items_on and c.get("wallet", "") != "":
		_read_items(c["wallet"])
	read_planets(c)


## Which of this world's NFTs a game wallet holds, read at most once a minute.
func _read_items(address: String) -> void:
	var read: Dictionary = held_items.get(address, {})
	if not read.is_empty() and Time.get_ticks_msec() - int(read["at"]) < BALANCE_SECONDS * 1000.0:
		return
	held_items[address] = {"list": read.get("list", []), "at": Time.get_ticks_msec(), "reading": true}
	call_sidecar.call("GET", "/api/items/" + address, null, func(code: int, reply) -> void:
		var list: Array = []
		if code == 200 and typeof(reply) == TYPE_DICTIONARY and typeof(reply.get("items")) == TYPE_ARRAY:
			for nft in reply["items"]:
				if typeof(nft) == TYPE_DICTIONARY and (str(nft.get("item", "")) in RARE or str(nft.get("item", "")).begins_with("Deed ")):
					list.append({"token": str(nft.get("token", "")), "item": str(nft["item"])})
		var changed: bool = list != held_items.get(address, {}).get("list", [])
		held_items[address] = {"list": list, "at": Time.get_ticks_msec(), "reading": false}
		if changed:
			_show_if_open(address)
	)


func _read_balance(address: String) -> void:
	var read: Dictionary = balances.get(address, {})
	if not read.is_empty() and Time.get_ticks_msec() - int(read["at"]) < BALANCE_SECONDS * 1000.0:
		return
	# Marked as read now, so that a window opened twice asks once. A read
	# that fails is not tried again for a while either.
	balances[address] = {"boing": read.get("boing", ""), "at": Time.get_ticks_msec(), "reading": true}
	call_sidecar.call("GET", "/api/balance/" + address, null, func(code: int, reply) -> void:
		var good: bool = code == 200 and typeof(reply) == TYPE_DICTIONARY
		var amount: String = str(reply.get("boing", "")) if good else ""
		var coins: String = str(reply.get("coins", "")) if good and reply.has("coins") else ""
		balances[address] = {"boing": amount, "coins": coins, "at": Time.get_ticks_msec(), "reading": false}
		_show_if_open(address)
	)


## Ask the sidecar whether coins move here, and how many a character can
## still take out today; show the bank again when it says.
## Read at most once a minute for a character, like a balance.
func _read_bank(key: String) -> void:
	var now: int = Time.get_ticks_msec()
	if bank_read.has(key) and now - int(bank_read[key]) < BALANCE_SECONDS * 1000.0:
		return
	bank_read[key] = now
	call_sidecar.call("GET", "/api/bank?account=" + key.uri_encode(), null, func(code: int, reply) -> void:
		if code != 200 or typeof(reply) != TYPE_DICTIONARY:
			return
		var was = coins_on
		var had = left_today.get(key)
		coins_on = bool(reply.get("coins", false))
		var had_kinds: Array = [items_on, titles_on]
		items_on = bool(reply.get("items", false))
		titles_on = bool(reply.get("titles", false))
		chronicles_on = bool(reply.get("chronicles", false))
		names_on = bool(reply.get("names", false))
		planets_on = bool(reply.get("planets", false))
		if titles_on:
			_send_titles(key)
		if reply.get("left") != null:
			left_today[key] = int(reply["left"])
		var peer: int = _peer_of(key)
		# Shown again only if it says something new, or this would go round for ever.
		if peer != 0 and (was != coins_on or had != left_today.get(key) or had_kinds != [items_on, titles_on]):
			_show(peer)
	)


# --- Coins in and out ----------------------------------------------------------


## Server: a player at the bank takes `amount` coins out to BOING.
func withdraw(peer: int, key: String, c: Dictionary, amount: int) -> void:
	if not _can_pay(peer, c, amount):
		return
	var have: int = int(c["inventory"].get("Coins", 0))
	if have < amount:
		world._notice(peer, "You have %d coins" % have)
		return
	if left_today.has(key) and amount > int(left_today[key]):
		world._notice(peer, "You can take out %d more coins today" % int(left_today[key]))
		return
	var to: String = c.get("boing", "") if c.get("boing", "") != "" else c.get("wallet", "")
	# The coins leave first, so they cannot be spent while they are on their way.
	c["inventory"]["Coins"] = have - amount
	world.count_coins("Taken out to BOING", -amount)
	world._push_inventory(peer)
	var id: String = _start(key, c, "withdraw", amount)
	call_sidecar.call("POST", "/api/withdraw", {"id": id, "account": key, "to": to, "amount": amount}, _on_payment.bind(key, id))


## Server: a player at the bank brings `amount` coins in from their game wallet.
func deposit(peer: int, key: String, c: Dictionary, amount: int) -> void:
	if not _can_pay(peer, c, amount):
		return
	var id: String = _start(key, c, "deposit", amount)
	call_sidecar.call("POST", "/api/deposit", {"id": id, "account": key, "amount": amount}, _on_payment.bind(key, id))


## Server: a player at the bank sends a rare find out to BOING as an NFT.
func item_out(peer: int, key: String, c: Dictionary, item: String) -> void:
	if not items_on or not item in RARE or not _can_pay(peer, c, 1):
		return
	if not Items.has(c["inventory"], item):
		world._notice(peer, "You carry no %s" % item.to_lower())
		return
	var to: String = c.get("boing", "") if c.get("boing", "") != "" else c.get("wallet", "")
	# It leaves first, so it cannot be used or sold while it is on its way.
	c["inventory"][item] = int(c["inventory"][item]) - 1
	world._push_inventory(peer)
	var id: String = _start(key, c, "item_out", 1, {"item": item})
	call_sidecar.call("POST", "/api/item/out", {"id": id, "account": key, "to": to, "item": item}, _on_payment.bind(key, id))


## Server: a player at the bank brings in an NFT from their game wallet.
func item_in(peer: int, key: String, c: Dictionary, token: String) -> void:
	if not items_on or not _can_pay(peer, c, 1):
		return
	var item := ""
	for nft in held_items.get(c.get("wallet", ""), {}).get("list", []):
		if nft["token"] == token:
			item = nft["item"]
	if item == "":
		return
	var id: String = _start(key, c, "item_in", 1, {"item": item, "token": token})
	call_sidecar.call("POST", "/api/item/in", {"id": id, "account": key, "token": token}, _on_payment.bind(key, id))


## Server: a player at the bank takes the deed of one of their houses out,
## as an NFT. `anchor` is the lowest piece id of the house.
func deed_out(peer: int, key: String, c: Dictionary, anchor: int) -> void:
	if not items_on or not _can_pay(peer, c, 1):
		return
	var house: Array = []
	for found in houses(key, c):
		if found[0] == anchor:
			house = found
	if house.is_empty():
		return
	var deed: String = "%d%04d" % [int(Time.get_unix_time_from_system()), randi() % 10000]
	if not c.has("deeds"):
		c["deeds"] = {}
	c["deeds"][deed] = house
	var item: String = "Deed %s: a house of %d pieces %s" % [deed, house.size(), _where_is(house)]
	var to: String = c.get("boing", "") if c.get("boing", "") != "" else c.get("wallet", "")
	var id: String = _start(key, c, "item_out", 1, {"item": item, "deed": deed})
	call_sidecar.call("POST", "/api/item/out", {"id": id, "account": key, "to": to, "item": item}, _on_payment.bind(key, id))


## Server: a deed has been brought in by `key`: the house is theirs. Gives
## what they are told.
func _deed_in(key: String, item: String) -> String:
	var deed: String = item.trim_prefix("Deed ").get_slice(":", 0)
	for maker in world.characters:
		var deeds: Dictionary = world.characters[maker].get("deeds", {})
		if not deeds.has(deed):
			continue
		var moved := 0
		for id in deeds[deed]:
			var node = world.structures.get(int(id))
			if node != null and node.owner_key == maker:
				node.owner_key = key
				moved += 1
				world.saving.soon("built-%02d" % world.saving.area_of(node.position.x, node.position.z))
		deeds.erase(deed)
		world.saving.soon(world.saving.char_part(maker))
		if maker == key:
			return "The deed is back with your house"
		var made_by: String = world.characters[maker].get("name", "someone")
		world.admin.note("A deed passed a house of %d pieces from %s to %s" % [moved, made_by, world.characters[key].get("name", "someone")])
		return "The house is yours: %d piece%s, from %s" % [moved, "" if moved == 1 else "s", made_by] if moved > 0 else "The deed is in, but nothing of the house is standing"
	return "The deed is in, but its house is gone"


## Server: a civilization's leader at the bank claims its name as a .boing name.
func claim_name(peer: int, key: String, c: Dictionary) -> void:
	if not names_on or c.get("wallet", "") == "":
		return
	var civ_of = world.civ.civs.get(c.get("civ", -1))
	if civ_of == null or int(civ_of["members"].get(key, -1)) < 2 or str(civ_of.get("boing_name", "")) != "":
		return
	for p in c.get("boing_pay", {}).values():
		if p["kind"] == "name":
			return
	var label: String = name_label(civ_of["name"])
	if label == "" or not world._charge(peer, c, NAME_COINS, "A .boing name"):
		return
	world.count_coins("Names on BOING", -NAME_COINS)
	world._push_inventory(peer)
	var to: String = c.get("boing", "") if c.get("boing", "") != "" else c.get("wallet", "")
	var id: String = _start(key, c, "name", NAME_COINS, {"name": label, "civ_id": int(c["civ"])})
	call_sidecar.call("POST", "/api/name", {"id": id, "account": key, "name": label, "to": to}, _on_payment.bind(key, id))


## Server: a civilization has been founded: its charter goes to the founder.
func charter(key: String, civ_name: String) -> void:
	var c = world.characters.get(key)
	if not enabled() or not items_on or c == null or c.get("wallet", "") == "":
		return
	var to: String = c.get("boing", "") if c.get("boing", "") != "" else c.get("wallet", "")
	var id: String = _start(key, c, "charter", 0, {"civ": civ_name})
	call_sidecar.call("POST", "/api/charter", {"id": id, "account": key, "to": to, "civ": civ_name}, _on_payment.bind(key, id))


## When a season ends, its history goes to BOING as a chronicle.
func _poll_chronicles() -> void:
	var now_season: int = floori(world.cal_day() / float(Balance.SEASON_DAYS))
	if season_seen < 0:
		season_seen = now_season
	if chronicles_on and now_season > season_seen:
		for ended in range(season_seen, now_season):
			_chronicle(ended)
		season_seen = now_season
	for id in chronicling.keys():
		var waiting: Dictionary = chronicling[id]
		if waiting.get("asking", false):
			continue
		waiting["asking"] = true
		# The first time it is sent; after that it is asked about (sending
		# it again with the same id is the same chronicle).
		var path: String = "/api/chronicle" if not waiting.get("sent", false) else "/api/payment/" + id
		var body = {"id": id, "title": waiting["title"], "text": waiting["text"]} if path == "/api/chronicle" else null
		call_sidecar.call("POST" if body != null else "GET", path, body, func(code: int, reply) -> void:
			waiting["asking"] = false
			if code == 200 and typeof(reply) == TYPE_DICTIONARY:
				waiting["sent"] = true
				match str(reply.get("state", "")):
					"done":
						chronicling.erase(id)
						world.civ.record("The chronicle of %s is kept on BOING for good: %s" % [waiting["title"], str(reply.get("uri", ""))])
					"failed":
						chronicling.erase(id)
						world.admin.note("The chronicle of %s could not be published: %s" % [waiting["title"], str(reply.get("error", ""))])
			elif code == 404 and waiting.get("sent", false):
				waiting["sent"] = false
		)


## A season's history, written out, and sent on its way. Nothing is sent for
## a season in which nothing was written down.
func _chronicle(season_index: int) -> void:
	var entries: Array = []
	for entry in world.civ.annals:
		if floori(int(entry[0]) / float(Balance.SEASON_DAYS)) == season_index:
			entries.append(entry)
	if entries.is_empty():
		return
	var title: String = "%s of year %d" % [Balance.SEASONS[season_index % 4], season_index / 4 + 1]
	var text: String = "# %s\n\nThe history of the island, as the world kept it.\n\n" % title
	for entry in entries:
		text += "- Day %d: %s\n" % [int(entry[0]) + 1, str(entry[1])]
	var civs_now: Array = world.civ.civs.values()
	if not civs_now.is_empty():
		text += "\n## Civilizations at the season's end\n\n"
		for civ_of in civs_now:
			text += "- %s: %d member%s, %d points%s\n" % [civ_of["name"], civ_of["members"].size(), "" if civ_of["members"].size() == 1 else "s", int(civ_of.get("points", 0)), (", " + str(civ_of["boing_name"]) + ".boing") if str(civ_of.get("boing_name", "")) != "" else ""]
	chronicling["season-%04d" % season_index] = {"title": title, "text": text.substr(0, 60000)}


## Server: a character has earned a title. It is theirs in the game at once,
## and goes to BOING as a soulbound item where titles are kept there.
func award(key: String, title: String) -> void:
	var c = world.characters.get(key)
	# Only in a world with BOING, where the Esc menu shows them.
	if not enabled() or c == null or not TITLES.has(title) or c.get("titles", {}).has(title):
		return
	if not c.has("titles"):
		c["titles"] = {}
	c["titles"][title] = "earned"
	world.saving.soon(world.saving.char_part(key))
	var peer: int = _peer_of(key)
	if peer != 0:
		world._notice(peer, "A new title: %s" % TITLES[title])
	_send_titles(key)


## Titles a character has earned that are not on BOING yet go there now.
var titles_tried := {}


func _send_titles(key: String) -> void:
	var c = world.characters.get(key)
	if not enabled() or not titles_on or c == null or c.get("wallet", "") == "":
		return
	var to: String = c.get("boing", "") if c.get("boing", "") != "" else c.get("wallet", "")
	for title in c.get("titles", {}):
		if c["titles"][title] != "earned" or titles_tried.has(key + "/" + title):
			continue
		titles_tried[key + "/" + title] = true
		c["titles"][title] = "sending"
		var id: String = _start(key, c, "title", 0, {"title": title})
		call_sidecar.call("POST", "/api/title", {"id": id, "account": key, "to": to, "title": title}, _on_payment.bind(key, id))


func _can_pay(peer: int, c: Dictionary, amount: int) -> bool:
	if not enabled() or coins_on != true or c.get("wallet", "") == "":
		return false
	if not _open_pay(c).is_empty():
		world._notice(peer, "Wait for what is already on its way")
		return false
	if amount < 1:
		world._notice(peer, "Say how many coins")
		return false
	return true


## Keep a new payment on the character, and say so at the bank.
func _start(key: String, c: Dictionary, kind: String, amount: int, more := {}) -> String:
	var id: String = "%s-%d-%08x" % [kind.replace("_", "").substr(0, 4), int(Time.get_unix_time_from_system()), randi()]
	if not c.has("boing_pay"):
		c["boing_pay"] = {}
	c["boing_pay"][id] = {"kind": kind, "amount": amount, "at": int(Time.get_unix_time_from_system())}
	c["boing_pay"][id].merge(more)
	paying[key] = true
	world.saving.soon(world.saving.char_part(key))
	var peer: int = _peer_of(key)
	if peer != 0:
		_show(peer)
	return id


## What the sidecar says about a payment, when it is started or asked about.
func _on_payment(code: int, reply, key: String, id: String) -> void:
	asking.erase(id)
	var c = world.characters.get(key)
	if c == null or not c.get("boing_pay", {}).has(id):
		return
	var p: Dictionary = c["boing_pay"][id]
	var state: String = str(reply.get("state", "")) if typeof(reply) == TYPE_DICTIONARY else ""
	var peer: int = _peer_of(key)
	var said := ""
	if code == 200 and state == "done":
		match str(p["kind"]):
			"withdraw":
				said = "%d coins are in %s as tokens" % [int(p["amount"]), _where(c)]
			"deposit":
				c["inventory"]["Coins"] = int(c["inventory"].get("Coins", 0)) + int(p["amount"])
				world.count_coins("Brought in from BOING", int(p["amount"]))
				said = "%d coins are brought in from BOING" % int(p["amount"])
			"item_out":
				said = "%s is in %s as an NFT" % [str(p["item"]), _where(c)]
			"item_in":
				if str(p["item"]).begins_with("Deed "):
					said = _deed_in(key, str(p["item"]))
				else:
					c["inventory"][str(p["item"])] = int(c["inventory"].get(str(p["item"]), 0)) + 1
					said = "%s is brought in from BOING" % str(p["item"])
			"charter":
				said = "The charter of %s is in %s as an NFT" % [str(p.get("civ", "")), _where(c)]
			"name":
				var named = world.civ.civs.get(int(p.get("civ_id", -1)))
				if named != null:
					named["boing_name"] = str(p["name"])
					world.civ.record("%s is %s.boing on BOING" % [named["name"], str(p["name"])])
				said = "%s.boing is yours" % str(p["name"])
			"title":
				c["titles"][str(p["title"])] = "chain"
				said = "Your title %s is on BOING, bound to your wallet for good" % TITLES.get(str(p["title"]), "")
	elif (code == 200 and state == "failed") or code == 400 or code == 409 or (code == 404 and typeof(reply) == TYPE_DICTIONARY and not reply.has("state")):
		said = _failed_words(p, reply)
		if typeof(reply) == TYPE_DICTIONARY and reply.has("left"):
			left_today[key] = int(reply["left"])
	elif code == 404 and int(Time.get_unix_time_from_system()) - int(p["at"]) > UNHEARD_SECONDS:
		# The sidecar never had it, so nothing was sent.
		said = _failed_words(p, null)
	else:
		# On its way, or the sidecar could not be reached: asked again later.
		return
	if said.begins_with("!"):
		said = said.substr(1)
		if p["kind"] == "withdraw":
			c["inventory"]["Coins"] = int(c["inventory"].get("Coins", 0)) + int(p["amount"])
			world.count_coins("Taken out to BOING", int(p["amount"]))
		elif p["kind"] == "item_out" and p.has("deed"):
			c.get("deeds", {}).erase(str(p["deed"]))
		elif p["kind"] == "item_out":
			c["inventory"][str(p["item"])] = int(c["inventory"].get(str(p["item"]), 0)) + 1
		elif p["kind"] == "name":
			c["inventory"]["Coins"] = int(c["inventory"].get("Coins", 0)) + NAME_COINS
			world.count_coins("Names on BOING", NAME_COINS)
		elif p["kind"] == "charter":
			said = ""
		elif p["kind"] == "title":
			# Earned all the same; tried again at the next visit to the bank.
			c["titles"][str(p["title"])] = "earned"
			said = ""
			titles_tried.erase(key + "/" + str(p["title"]))
	c["boing_pay"].erase(id)
	if c["boing_pay"].is_empty():
		c.erase("boing_pay")
		paying.erase(key)
	world.saving.soon(world.saving.char_part(key))
	# The wallets hold something else now: read them again.
	for address in [c.get("wallet", ""), c.get("boing", "")]:
		balances.erase(address)
		held_items.erase(address)
	if p["kind"] == "withdraw":
		bank_read.erase(key)
		_read_bank(key)
	if peer != 0:
		world._push_inventory(peer)
		if said != "":
			world._notice(peer, said)
		freshen(peer, c)
		_show(peer)


## What a player is told when a payment fails, marked with ! so the caller
## knows to give coins taken out back.
func _failed_words(p: Dictionary, reply) -> String:
	var why: String = ""
	if typeof(reply) == TYPE_DICTIONARY:
		why = str(reply.get("words", reply.get("error", "")))
	var because: String = (": " + why) if why != "" else ""
	match str(p["kind"]):
		"withdraw":
			return "!The %d coins could not be sent, and are back with you%s" % [int(p["amount"]), because]
		"deposit":
			return "!The %d coins could not be brought in%s" % [int(p["amount"]), because]
		"item_out":
			if p.has("deed"):
				return "!The deed could not be made, and the house is as it was%s" % because
			return "!%s could not be sent out, and is back with you%s" % [str(p.get("item", "")), because]
		"name":
			return "!%s.boing could not be claimed, and the %d coins are back with you%s" % [str(p.get("name", "")), NAME_COINS, because]
		"item_in":
			return "!%s could not be brought in%s" % [str(p.get("item", "")), because]
	return "!" + why


## Ask the sidecar about each link still waiting to be signed, and each
## payment still on its way.
func _poll() -> void:
	_poll_payments()
	_poll_chronicles()
	var now: int = Time.get_ticks_msec()
	for key in waiting.keys():
		var link_of: Dictionary = waiting[key]
		if now > int(link_of["until"]) + int(POLL_SECONDS * 2000.0):
			waiting.erase(key)
			var gone_peer: int = _peer_of(key)
			if gone_peer != 0:
				world._notice(gone_peer, "The link to BOING ran out. Ask the bank for a new one")
				_show(gone_peer)
			continue
		call_sidecar.call("GET", "/api/link/" + str(link_of["code"]), null, _on_link.bind(key, str(link_of["code"])))


func _poll_payments() -> void:
	# Now and then (and first of all, after a restart) every character is
	# looked over, so that none with a payment on its way is missed.
	if _polls % SCAN_POLLS == 0:
		for key in world.characters:
			if not world.characters[key].get("boing_pay", {}).is_empty():
				paying[key] = true
	_polls += 1
	for key in paying.keys():
		var c = world.characters.get(key)
		if c == null or c.get("boing_pay", {}).is_empty():
			paying.erase(key)
			continue
		for id in c["boing_pay"].keys():
			if not asking.has(id):
				asking[id] = true
				call_sidecar.call("GET", "/api/payment/" + id, null, _on_payment.bind(key, id))


func _on_link(code: int, reply, key: String, link_code: String) -> void:
	if code != 200 or typeof(reply) != TYPE_DICTIONARY or not waiting.has(key) or waiting[key]["code"] != link_code:
		return
	match str(reply.get("state", "")):
		"linked":
			waiting.erase(key)
			var address: String = str(reply.get("address", "")).to_lower()
			if str(reply.get("character", "")) != key or not _is_address(address) or not world.characters.has(key):
				return
			world.characters[key]["boing"] = address
			var peer: int = _peer_of(key)
			if peer != 0:
				world._notice(peer, "Your BOING wallet %s is linked" % short(address))
				freshen(peer, world.characters[key])
				_show(peer)
		"gone":
			waiting.erase(key)


static func _is_address(text: String) -> bool:
	if text.length() != 66 or not text.begins_with("0x"):
		return false
	for ch in text.substr(2):
		if not "0123456789abcdef".contains(ch):
			return false
	return true


func _peer_of(key: String) -> int:
	for peer in world.peer_key:
		if world.peer_key[peer] == key:
			return peer
	return 0


## Show the wallets again: in the Esc menu, and in the bank box if the
## player is still at the bank and has it open. Their game leaves it shut if
## they have shut it.
func _show(peer: int) -> void:
	# The Esc menu shows them too; a game with it shut keeps the lines for later.
	world.send_wallets(peer)
	var at = world.player_position(peer)
	if at != null and world._at_service(at, "bank"):
		world._show_chest(peer, -1, true)


func _show_if_open(address: String) -> void:
	for peer in world.peer_key:
		var c = world.characters.get(world.peer_key[peer])
		if c != null and (c.get("boing", "") == address or c.get("wallet", "") == address):
			_show(peer)


## A call to the sidecar over HTTP. `done` gets the status code (0 if it
## could not be reached) and the reply as parsed JSON.
func _http(method: String, path: String, body, done: Callable) -> void:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT_SECONDS
	# On its own thread, so that a slow frame does not slow the call.
	http.use_threads = true
	world.add_child(http)
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, data: PackedByteArray) -> void:
		http.queue_free()
		var reply = JSON.parse_string(data.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
		done.call(code if result == HTTPRequest.RESULT_SUCCESS else 0, reply)
	)
	var headers := ["Authorization: Bearer " + token, "Content-Type: application/json"]
	var sent: int = http.request(url + path, headers, HTTPClient.METHOD_POST if method == "POST" else HTTPClient.METHOD_GET, JSON.stringify(body) if body != null else "")
	if sent != OK:
		http.queue_free()
		done.call(0, null)
