extends RefCounted
## BOING wallets, on the server: a player links a wallet at the bank, and the
## bank then shows its address and BOING balance.
##
## The game cannot check a wallet's signature itself, and a player's wallet
## lives in their browser, so the work is done by the BOING sidecar
## (tools/boing-sidecar), a small service run beside the server. This asks it
## for a link to show the player, waits for the player to sign at that link,
## and then keeps the address on the character as "boing".
##
## A world has wallets only when it is given the sidecar's address and token,
## in BOING_SIDECAR_URL and BOING_SIDECAR_TOKEN (or --boing= and
## --boing-token=). Without them none of this shows.
##
## Nothing here moves coins or holds a key: that is the next step.

## Seconds between asking the sidecar whether a link has been signed.
const POLL_SECONDS := 3.0
## How long a balance read is trusted before it is read again.
const BALANCE_SECONDS := 60.0
## How long to wait on the sidecar before giving up on a call.
const TIMEOUT_SECONDS := 10.0

var world
var url := ""
var token := ""
## Links waiting to be signed, by character key: {code, url, until}.
var waiting := {}
## Balances read, by address: {boing, at, reading}. `boing` is "" until one
## has been read, or if it could not be.
var balances := {}
## How calls reach the sidecar: (method, path, body, done(code, reply)). The
## tests put a stand-in here.
var call_sidecar := Callable()
var _poll_timer: Timer


func setup(given_url: String, given_token: String) -> void:
	url = given_url.strip_edges().trim_suffix("/")
	token = given_token.strip_edges()
	if not enabled():
		return
	if not call_sidecar.is_valid():
		call_sidecar = _http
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


## What the bank says about the player's wallet, for the bank box window:
## {text, button, action, url}. Empty if this world has no wallets.
func bank_words(key: String, c: Dictionary) -> Dictionary:
	if not enabled():
		return {}
	var address: String = c.get("boing", "")
	if address != "":
		var read: Dictionary = balances.get(address, {})
		var amount: String = read.get("boing", "")
		var worth: String = "%s BOING (testnet)" % amount
		if amount == "":
			worth = "reading the balance" if read.is_empty() or read.get("reading", false) else "the balance could not be read"
		return {"text": "BOING wallet %s: %s." % [short(address), worth], "button": "Unlink", "action": "boing_unlink", "url": ""}
	if waiting.has(key):
		return {"text": "Open this link in a browser with Boing Express and sign. It works once, for ten minutes:", "button": "Open link", "action": "", "url": waiting[key]["url"]}
	return {"text": "Link a BOING wallet to see it here. Coins will move between the game and BOING later.", "button": "Link wallet", "action": "boing_link", "url": ""}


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


## Server: the bank box window is about to be shown; read the balance again
## if the one held is old, and show the window again when it comes.
func freshen(peer: int, c: Dictionary) -> void:
	var address: String = c.get("boing", "")
	if not enabled() or address == "":
		return
	var read: Dictionary = balances.get(address, {})
	if not read.is_empty() and Time.get_ticks_msec() - int(read["at"]) < BALANCE_SECONDS * 1000.0:
		return
	# Marked as read now, so that a window opened twice asks once. A read
	# that fails is not tried again for a while either.
	balances[address] = {"boing": read.get("boing", ""), "at": Time.get_ticks_msec(), "reading": true}
	call_sidecar.call("GET", "/api/balance/" + address, null, func(code: int, reply) -> void:
		var amount: String = str(reply.get("boing", "")) if code == 200 and typeof(reply) == TYPE_DICTIONARY else ""
		balances[address] = {"boing": amount, "at": Time.get_ticks_msec(), "reading": false}
		_show_if_open(address)
	)


## Ask the sidecar about each link still waiting to be signed.
func _poll() -> void:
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


## Show the bank box again, if the player is still at the bank and has it
## open. Their game leaves it shut if they have shut it.
func _show(peer: int) -> void:
	var at = world.player_position(peer)
	if at != null and world._at_service(at, "bank"):
		world._show_chest(peer, -1, true)


func _show_if_open(address: String) -> void:
	for peer in world.peer_key:
		var c = world.characters.get(world.peer_key[peer])
		if c != null and c.get("boing", "") == address:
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
