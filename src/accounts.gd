extends RefCounted
## Accounts: a name and a password that the server keeps, so that a character
## belongs to whoever knows the password and not to whoever holds a file.
##
## The password itself never leaves the player's PC and the server never
## holds it. The way of it is the one called SCRAM:
##   - From the password and some random bytes (the salt) the player's game
##     works out a key, slowly on purpose. The server keeps only a scramble
##     of that key, from which the key cannot be got back.
##   - To join, the server sends the salt and a number used once. The game
##     answers with the key hidden by a signature over that number. The
##     server can undo the signature and check the key against its scramble,
##     but what crossed the wire is no use a second time.
## What this does not do: the connection is not secret. Someone who can
## listen to a join can try guesses against it at home, so a short or common
## password is still a weak one; and someone who can change what is sent, not
## only listen, could take over a player once they are in.

## How many times the key is stirred. Slow for a guesser, quick enough once.
const STIRS := 3000
## Wrong passwords allowed for one name before it is shut for a while.
const TRIES := 8
const SHUT_SECONDS := 300

## Server: accounts by name in small letters:
## {name, salt, stirs, stored, key (which character is theirs), made (day)}.
var data := {}
## Server: wrong tries by name: [how many, when the first was, in ms].
var wrong := {}


## What is the matter with a name, or "" if it will do.
static func name_problem(name: String) -> String:
	if name.length() < 3:
		return "A name here needs at least three letters."
	if name.length() > 20:
		return "A name here can be twenty letters at most."
	for i in name.length():
		var c: String = name[i]
		if not (c.to_lower() != c.to_upper() or c.is_valid_int() or c in [" ", "-", "_", "'"]):
			return "A name here can have letters, numbers, spaces, and - _ ' in it."
	return ""


## The key a password makes with this salt (PBKDF2 with HMAC-SHA256).
static func key_from(password: String, salt: PackedByteArray, stirs: int) -> PackedByteArray:
	var crypto := Crypto.new()
	var secret: PackedByteArray = password.to_utf8_buffer()
	var first: PackedByteArray = salt.duplicate()
	first.append_array(PackedByteArray([0, 0, 0, 1]))
	var block: PackedByteArray = crypto.hmac_digest(HashingContext.HASH_SHA256, secret, first)
	var out: PackedByteArray = block.duplicate()
	for i in stirs - 1:
		block = crypto.hmac_digest(HashingContext.HASH_SHA256, secret, block)
		for n in 32:
			out[n] ^= block[n]
	return crypto.hmac_digest(HashingContext.HASH_SHA256, out, "Client Key".to_utf8_buffer())


## What the server keeps of a key.
static func scramble(key: PackedByteArray) -> PackedByteArray:
	var hasher := HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	hasher.update(key)
	return hasher.finish()


static func _signature(stored: PackedByteArray, once: PackedByteArray, name: String) -> PackedByteArray:
	var said: PackedByteArray = once.duplicate()
	said.append_array(name.to_lower().to_utf8_buffer())
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, stored, said)


## The player's answer to the server's number: the key, hidden.
static func answer(key: PackedByteArray, once: PackedByteArray, name: String) -> PackedByteArray:
	var hidden: PackedByteArray = _signature(scramble(key), once, name)
	for n in 32:
		hidden[n] ^= key[n]
	return hidden


func find(name: String) -> Dictionary:
	return data.get(name.to_lower(), {})


## Server: is this the answer of someone who knows the password?
func right(name: String, once: PackedByteArray, reply: PackedByteArray) -> bool:
	var account: Dictionary = find(name)
	if account.is_empty() or reply.size() != 32:
		return false
	var key: PackedByteArray = _signature(account["stored"], once, name)
	for n in 32:
		key[n] ^= reply[n]
	return scramble(key) == account["stored"]


## Server: has this name had too many wrong passwords lately?
func shut(name: String) -> bool:
	var tries: Array = wrong.get(name.to_lower(), [])
	if tries.is_empty():
		return false
	if Time.get_ticks_msec() - tries[1] > SHUT_SECONDS * 1000:
		wrong.erase(name.to_lower())
		return false
	return tries[0] >= TRIES


func miss(name: String) -> void:
	var tries: Array = wrong.get(name.to_lower(), [0, Time.get_ticks_msec()])
	tries[0] += 1
	wrong[name.to_lower()] = tries


## Server: make a name somebody's. False if it is taken or what was sent is
## not what a game would send.
func make(name: String, salt: PackedByteArray, stirs: int, stored: PackedByteArray, key: String, day: int) -> bool:
	if data.has(name.to_lower()) or salt.size() != 16 or stored.size() != 32 or stirs < 1000 or stirs > 200000:
		return false
	data[name.to_lower()] = {"name": name, "salt": salt, "stirs": stirs, "stored": stored, "key": key, "made": day}
	return true


## Server: is some account's character this one?
func owns(key: String) -> bool:
	for account in data.values():
		if account["key"] == key:
			return true
	return false
