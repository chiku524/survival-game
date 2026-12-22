extends Node
## The list of worlds: a small program that servers tell they are running,
## and that games ask which worlds there are. Run with `list.cmd`.
##
## It speaks plain HTTP so that anything can stand in for it:
##   POST /worlds   a server says it is up, about once a minute
##   GET  /worlds   every world heard from lately
## A world is listed under the address its message came from, so nobody can
## put another's address on the list.
##
## `--main-address=HOST[:PORT]` names the main world: a server on this same PC
## that tells the list straight, not through a proxy, is listed under that
## address and marked as the main one.
## `--trust-proxy` is for a list behind a proxy on this PC or this network
## (Caddy, a Cloudflare tunnel): a message that comes from such a proxy is
## taken as coming from the address the proxy says, in CF-Connecting-IP or the
## last X-Forwarded-For. Without it those are ignored, since anyone can send them.

const PORT := 24567
## A world not heard from for this long is dropped.
const FORGET_SECONDS := 150.0
## One address may speak this often, and no faster.
const WAIT_SECONDS := 10.0
const MOST_WORLDS := 2000
const MOST_CALLERS := 64
const MOST_BYTES := 4096
const CALL_SECONDS := 5.0

var port := PORT
var bind_address := "*"
var main_address := ""
var trust_proxy := false
var server := TCPServer.new()
## Whoever is connected now: {peer, buf, since, done}.
var callers: Array = []
## Address to what that world last said, with "heard" in ms.
var worlds := {}
var shown := -1


func _ready() -> void:
	if server.listen(port, bind_address) != OK:
		print("Could not keep the list on port %d. Is another one running on this PC?" % port)
		get_tree().quit(1)
		return
	print("Keeping the list of worlds on port %d. Servers reach it with --list=http://THIS-PC'S-ADDRESS:%d" % [port, port])


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	while server.is_connection_available():
		var peer: StreamPeerTCP = server.take_connection()
		if callers.size() >= MOST_CALLERS:
			peer.disconnect_from_host()
		else:
			callers.append({"peer": peer, "buf": PackedByteArray(), "since": now, "done": false})
	for caller in callers.duplicate():
		var peer: StreamPeerTCP = caller["peer"]
		peer.poll()
		var age: float = (now - caller["since"]) / 1000.0
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED or age > CALL_SECONDS or (caller["done"] and age > 0.5):
			peer.disconnect_from_host()
			callers.erase(caller)
			continue
		if caller["done"]:
			continue
		var waiting: int = peer.get_available_bytes()
		if waiting > 0:
			caller["buf"].append_array(peer.get_data(mini(waiting, MOST_BYTES + 1))[1])
		_hear(caller)
	for address in worlds.keys():
		if now - worlds[address]["heard"] > FORGET_SECONDS * 1000.0:
			worlds.erase(address)
	if worlds.size() != shown:
		shown = worlds.size()
		print("Listing %d worlds" % shown)


## Read what a caller has sent so far, and answer once it is all there.
func _hear(caller: Dictionary) -> void:
	var buf: PackedByteArray = caller["buf"]
	if buf.size() > MOST_BYTES:
		_answer(caller, 413, {"error": "Too long"})
		return
	var head_end: int = buf.get_string_from_ascii().find("\r\n\r\n")
	if head_end < 0:
		return
	var lines: PackedStringArray = buf.slice(0, head_end).get_string_from_ascii().split("\r\n")
	var first: PackedStringArray = lines[0].split(" ")
	if first.size() < 2:
		_answer(caller, 400, {"error": "Not understood"})
		return
	var length := 0
	for line in lines:
		if line.to_lower().begins_with("content-length:"):
			length = int(line.substr(15).strip_edges())
	if length < 0 or length > MOST_BYTES:
		_answer(caller, 413, {"error": "Too long"})
		return
	if buf.size() < head_end + 4 + length:
		return
	var path: String = first[1].split("?")[0]
	if path != "/worlds":
		_answer(caller, 404, {"error": "There is only /worlds here"})
	elif first[0] == "GET":
		_answer(caller, 200, {"worlds": listed()})
	elif first[0] == "POST":
		var reader := JSON.new()
		var said = reader.data if reader.parse(buf.slice(head_end + 4, head_end + 4 + length).get_string_from_utf8()) == OK else null
		var result: Array = heard(caller_address(caller["peer"].get_connected_host(), lines), said)
		_answer(caller, result[0], {"error": result[1]} if result[0] != 200 else {"listed": result[1]})
	else:
		_answer(caller, 405, {"error": "GET or POST"})


func _answer(caller: Dictionary, code: int, body: Dictionary) -> void:
	var text: PackedByteArray = JSON.stringify(body).to_utf8_buffer()
	var words := {200: "OK", 400: "Bad Request", 404: "Not Found", 405: "Method Not Allowed", 413: "Content Too Large", 429: "Too Many Requests", 503: "Service Unavailable"}
	var head: String = "HTTP/1.1 %d %s\r\nContent-Type: application/json\r\nContent-Length: %d\r\nAccess-Control-Allow-Origin: *\r\nConnection: close\r\n\r\n" % [code, words[code], text.size()]
	caller["peer"].put_data(head.to_ascii_buffer() + text)
	caller["done"] = true
	caller["since"] = Time.get_ticks_msec()


## The address a message is taken as coming from: where it came from, what a
## trusted proxy says it came from, or the main world's address.
func caller_address(from: String, head: PackedStringArray) -> String:
	from = from.trim_prefix("::ffff:")
	var forwarded := ""
	for line in head:
		var lower: String = line.to_lower()
		if lower.begins_with("cf-connecting-ip:"):
			forwarded = line.substr(17).strip_edges()
			break
		if lower.begins_with("x-forwarded-for:"):
			forwarded = line.substr(16).split(",")[-1].strip_edges()
	var near: bool = from == "127.0.0.1" or from == "::1" or from.begins_with("10.") or from.begins_with("192.168.") \
			or (from.begins_with("172.") and from.get_slice(".", 1).to_int() >= 16 and from.get_slice(".", 1).to_int() <= 31)
	if forwarded != "":
		return forwarded if trust_proxy and near and forwarded.is_valid_ip_address() else from
	if main_address != "" and (from == "127.0.0.1" or from == "::1"):
		return main_address
	return from


## A server at `address` says it is up. Returns [status, the name it is
## listed under or what is wrong].
func heard(address: String, said: Variant) -> Array:
	if typeof(said) != TYPE_DICTIONARY or said.get("game", "") != "survival-game":
		return [400, "Not understood"]
	var now: int = Time.get_ticks_msec()
	if worlds.has(address) and now - worlds[address]["heard"] < WAIT_SECONDS * 1000.0:
		return [429, "Wait a little"]
	if said.get("closing", false) == true:
		worlds.erase(address)
		return [200, ""]
	if not worlds.has(address) and worlds.size() >= MOST_WORLDS:
		return [503, "The list is full"]
	# Nothing a server says is passed on as it came: only these, cut to size.
	var title := ""
	for ch in str(said.get("name", "")).strip_edges().left(40):
		if ch.unicode_at(0) >= 32 and ch not in ["<", ">", "&"]:
			title += ch
	var hours: Array = [0.0, 24.0]
	var given = said.get("hours", [])
	if typeof(given) == TYPE_ARRAY and given.size() == 2 and typeof(given[0]) == TYPE_FLOAT and typeof(given[1]) == TYPE_FLOAT:
		hours = [clampf(given[0], 0.0, 24.0), clampf(given[1], 0.0, 24.0)]
	worlds[address] = {
		"name": title if title != "" else "A world", "players": clampi(int(_number(said.get("players"))), 0, 500),
		"max": clampi(int(_number(said.get("max"))), 2, 500), "version": int(_number(said.get("version"))),
		"accounts": said.get("accounts", false) == true, "real": said.get("real", false) == true,
		"hours": hours, "heard": now, "main": main_address != "" and address == main_address,
	}
	return [200, worlds[address]["name"]]


func _number(value: Variant) -> float:
	return value if typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT else 0.0


## The worlds heard from lately: the main one, then the fullest first.
func listed() -> Array:
	var list: Array = []
	for address in worlds:
		var w: Dictionary = worlds[address].duplicate()
		w.erase("heard")
		w["address"] = address
		list.append(w)
	list.sort_custom(func(a, b): return a["main"] if a["main"] != b["main"] else a["players"] > b["players"])
	return list
