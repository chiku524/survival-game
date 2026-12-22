extends RefCounted
## Tools for whoever runs a world: put a player out, keep one out, say
## something to everyone, give a name a new password, and a log of who came
## and went. The commands are typed into the server's window (see `help`).

const AccountsScript := preload("res://src/accounts.gd")
const Balance := preload("res://src/balance.gd")

## Put back this many times in a minute, a player is worth a line in the log.
const PUT_BACKS_WORTH_A_LINE := 15
const LOG_MOST_BYTES := 4000000

var world
## Who is kept out, by name in small letters: {name, reason, key, address}.
## Kept with the world.
var bans := {}
## Who may not talk or write on signs, by character: key -> name. Kept
## with the world.
var silenced := {}
## Words whoever runs the world will not have said or written, in small
## letters. Kept with the world. There is no list to begin with.
var unsaid: Array = []
var log_path := ""
var log_file: FileAccess
var log_second := -1
var log_stamp := ""
## Signs players have reported, oldest first: [sign id, who reported it by
## key, their name, the words then on it, why]. Not saved: the log has them.
var reports: Array = []
## What players have reported of what was said: who reported, whom, and the
## lines. Kept until the world stops.
var talk_reports: Array = []
## Times each player has been put back lately: [how many, since when in ms].
var put_backs := {}


# --- The log ------------------------------------------------------------------

func open_log(path: String) -> void:
	log_file = null
	log_path = path
	# A long log is set aside and a new one begun.
	if FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path).size() > LOG_MOST_BYTES:
		if FileAccess.file_exists(path + ".old"):
			DirAccess.remove_absolute(path + ".old")
		DirAccess.rename_absolute(path, path + ".old")


## Write a line in the log, with the time. Only a game that others can join
## keeps one.
## A player says a sign should not read as it does. Answers with what to
## tell them. One report for each player and sign.
func report(node, key: String, why: String) -> String:
	for old in reports:
		if old[0] == node.id and old[1] == key and old[3] == node.text:
			return "You have already reported that sign"
	var by: String = world._owner_name(key)
	reports.append([node.id, key, by, node.text, why])
	if reports.size() > Balance.REPORTS_KEPT:
		reports.pop_front()
	note("Report by %s of sign %d, put up by %s%s: %s" % [by, node.id, world._owner_name(node.owner_key), " (%s)" % why if why != "" else "", node.text])
	# Whoever hosts a game for friends is in it, and is told at once.
	if not world.dedicated and world.peer_key.get(1, "") != key:
		world._notice(1, "%s reports sign %d. Type /admin reports" % [by, node.id])
	return "Reported to whoever runs this world. You can also /mute whoever wrote it"


## A player reports what somebody has lately said to the world or to their
## civilization. `lines` is what the reporter could have heard of it.
func report_talk(key: String, whom: String, lines: Array) -> String:
	var by: String = world._owner_name(key)
	var words: String = " / ".join(PackedStringArray(lines))
	for old in talk_reports:
		if old[0] == by and old[1] == whom and old[2] == words:
			return "You have already reported that"
	talk_reports.append([by, whom, words])
	if talk_reports.size() > Balance.REPORTS_KEPT:
		talk_reports.pop_front()
	note("Report by %s of what %s said: %s" % [by, whom, words])
	if not world.dedicated and world.peer_key.get(1, "") != key:
		world._notice(1, "%s reports what %s said. Type /admin reports" % [by, whom])
	return "Reported to whoever runs this world. You can also /mute %s" % whom


## What somebody typed, with each word on the list struck out. A word is
## matched whole and in any mix of capitals, so "ass" does not strike
## "passage".
func hush(text: String) -> String:
	if unsaid.is_empty():
		return text
	var low: String = text.to_lower()
	var out: String = text
	for word in unsaid:
		var from: int = low.find(word)
		while from != -1:
			var to: int = from + word.length()
			var starts: bool = from == 0 or not _letter(low.unicode_at(from - 1))
			var ends: bool = to >= low.length() or not _letter(low.unicode_at(to))
			if starts and ends:
				out = out.left(from) + "*".repeat(word.length()) + out.substr(to)
			from = low.find(word, from + 1)
	return out


func _letter(code: int) -> bool:
	return (code >= 97 and code <= 122) or (code >= 48 and code <= 57) or code > 127


func note(text: String) -> void:
	if not (world.multiplayer.multiplayer_peer is ENetMultiplayerPeer) or not world.is_host:
		return
	if world.dedicated:
		print(text)
	if log_path == "":
		return
	# Keep one handle per world. New accounts log twice during admission.
	if log_file == null:
		log_file = FileAccess.open(log_path, FileAccess.READ_WRITE if FileAccess.file_exists(log_path) else FileAccess.WRITE)
		if log_file == null:
			return
		log_file.seek_end()
	var second := int(Time.get_unix_time_from_system())
	if second != log_second:
		log_second = second
		log_stamp = Time.get_datetime_string_from_system(false, true)
	log_file.store_line("%s  %s" % [log_stamp, text])
	log_file.flush()
	if log_file.get_error() != OK:
		log_file = null


## The address a player is joining from, or "" for the host's own player.
func address_of(id: int) -> String:
	var net = world.multiplayer.multiplayer_peer
	if net is ENetMultiplayerPeer and id != 1:
		var peer: ENetPacketPeer = net.get_peer(id)
		if peer != null:
			return peer.get_remote_address()
	return ""


## A player has been put back. Often, in a short while, is worth knowing.
func put_back(id: int, why: String) -> void:
	var now: int = Time.get_ticks_msec()
	var count: Array = put_backs.get(id, [0, now])
	if now - count[1] > 60000:
		count = [0, now]
	count[0] += 1
	put_backs[id] = count
	if count[0] == PUT_BACKS_WORTH_A_LINE:
		note("%s has been put back %d times in a minute, the last for %s" % [world.player_names.get(id, "A player"), count[0], {"speed": "going too fast", "air": "being in the air", "wall": "walking through a wall", "ground": "being under the ground"}[why]])


# --- Bans ---------------------------------------------------------------------

## Why this player may not come in, or "" if they may.
func banned(name: String, key: String, address: String) -> String:
	var found: Dictionary = bans.get(name.to_lower(), {})
	for ban in bans.values():
		if found.is_empty() and ((key != "" and ban["key"] == key) or (address != "" and ban["address"] == address)):
			found = ban
	return "" if found.is_empty() else "You are banned from this world%s" % (": " + found["reason"] if found["reason"] != "" else ".")


# --- Commands -----------------------------------------------------------------

## The network id of someone playing, by name, or 0.
func _playing(name: String) -> int:
	for id in world.peer_key:
		if world.player_names.get(id, "").to_lower() == name.to_lower():
			return id
	return 0


## Names can have spaces in them, so a name at the start of what was typed is
## found by trying the ones the server knows, longest first.
func _split(rest: String) -> Array:
	var known: Array = []
	for id in world.peer_key:
		known.append(world.player_names.get(id, ""))
	for account in world.accounts.data.values():
		known.append(account["name"])
	for ban in bans.values():
		known.append(ban["name"])
	for c in world.characters.values():
		known.append(c.get("name", ""))
	known.sort_custom(func(a, b): return a.length() > b.length())
	for name in known:
		if name != "" and (rest.to_lower() == name.to_lower() or rest.to_lower().begins_with(name.to_lower() + " ")):
			return [rest.left(name.length()), rest.substr(name.length()).strip_edges()]
	var parts: PackedStringArray = rest.split(" ", false, 1)
	return [parts[0] if parts.size() > 0 else "", parts[1].strip_edges() if parts.size() > 1 else ""]


## Do what was typed, and say what came of it.
func command(line: String) -> String:
	var parts: PackedStringArray = line.strip_edges().split(" ", false, 1)
	if parts.is_empty():
		return ""
	var rest: String = parts[1].strip_edges() if parts.size() > 1 else ""
	match parts[0].to_lower():
		"players":
			var lines: Array = []
			for id in world.peer_key:
				lines.append("%s (%s)" % [world.player_names.get(id, "?"), address_of(id) if id != 1 else "here"])
			return "%d playing: %s" % [lines.size(), ", ".join(PackedStringArray(lines))]
		"save":
			world.save_world()
			return "Saved."
		"coins":
			# What has made coins and what has taken them out, since counting began.
			var made: Array = []
			var gone: Array = []
			var net := 0
			var names: Array = world.coin_flow.keys()
			names.sort()
			for what in names:
				var n: int = int(world.coin_flow[what])
				net += n
				if n > 0:
					made.append("%s %d" % [what, n])
				else:
					gone.append("%s %d" % [what, -n])
			if names.is_empty():
				return "No coins have been made or spent since counting began."
			return "Made: %s. Gone for good: %s. On balance the world has %s %d coins. Coins players pay each other are not counted." % [", ".join(PackedStringArray(made)) if not made.is_empty() else "none", ", ".join(PackedStringArray(gone)) if not gone.is_empty() else "none", "gained" if net >= 0 else "lost", absi(net)]
		"say":
			if rest == "":
				return "Say what? For example: say The server stops in five minutes"
			world.announce(rest)
			note("Said to everyone: %s" % rest)
			return "Told %d players." % world.peer_key.size()
		"kick":
			var who: Array = _split(rest)
			var id: int = _playing(who[0])
			if id <= 1:
				return "Nobody called %s is playing." % who[0] if id == 0 else "That is the host."
			var name: String = world.player_names[id]
			world.kick(id, "You were put out of this world%s" % (": " + who[1] if who[1] != "" else "."))
			note("Kicked %s%s" % [name, ": " + who[1] if who[1] != "" else ""])
			return "%s was put out. They can join again." % name
		"ban":
			var who: Array = _split(rest)
			if who[0] == "":
				return "Ban whom? For example: ban Robin breaking into houses"
			var id: int = _playing(who[0])
			if id == 1:
				return "That is the host."
			# Their character and where they last joined from are barred too,
			# so that a new name does not let them straight back in.
			var key: String = world.peer_key.get(id, world.accounts.find(who[0]).get("key", ""))
			if key == "":
				for other in world.characters:
					if world.characters[other].get("name", "").to_lower() == who[0].to_lower():
						key = other
			if key == "":
				return "Nobody called %s has played here." % who[0]
			var name: String = world.characters[key].get("name", who[0]) if world.characters.has(key) else who[0]
			bans[name.to_lower()] = {"name": name, "reason": who[1], "key": key, "address": world.characters.get(key, {}).get("address", "")}
			note("Banned %s%s" % [name, ": " + who[1] if who[1] != "" else ""])
			if id > 1:
				world.kick(id, banned(name, key, ""))
			return "%s is banned, with the address they last joined from. To let them back: unban %s" % [name, name]
		"unban":
			var who: Array = _split(rest)
			if not bans.has(who[0].to_lower()):
				return "%s is not banned. Type bans to see who is." % who[0]
			bans.erase(who[0].to_lower())
			note("Unbanned %s" % who[0])
			return "%s may join again." % who[0]
		"silence", "unsilence":
			var who: Array = _split(rest)
			var key := ""
			for id in world.peer_key:
				if world.player_names.get(id, "").to_lower() == who[0].to_lower():
					key = world.peer_key[id]
			if key == "":
				for known in world.characters:
					if str(world.characters[known].get("name", "")).to_lower() == who[0].to_lower():
						key = known
			if parts[0].to_lower() == "unsilence":
				for held in silenced:
					if held == key or str(silenced[held]).to_lower() == who[0].to_lower():
						var freed: String = silenced[held]
						silenced.erase(held)
						world.saving.soon("world")
						note("Unsilenced %s" % freed)
						return "%s may talk again." % freed
				return "%s is not silenced. Type silenced to see who is." % who[0]
			if key == "":
				return "Nobody called %s has played here." % who[0] if who[0] != "" else "Silence whom? For example: silence Robin"
			if key == world.peer_key.get(1, "") and not world.dedicated:
				return "That is the host."
			silenced[key] = world._owner_name(key)
			world.saving.soon("world")
			note("Silenced %s%s" % [silenced[key], ": " + who[1] if who[1] != "" else ""])
			return "%s can no longer talk, send a word to anybody, or write on signs. To undo it: unsilence %s" % [silenced[key], silenced[key]]
		"filter", "unfilter":
			var word: String = rest.to_lower().strip_edges()
			if word == "":
				return "No words are struck out. To add one: filter WORD" if unsaid.is_empty() else "%d struck out of what is said and written: %s. To add one: filter WORD. To take one off: unfilter WORD" % [unsaid.size(), ", ".join(PackedStringArray(unsaid))]
			if parts[0].to_lower() == "unfilter":
				if not word in unsaid:
					return "%s is not on the list. Type filter to see it." % word
				unsaid.erase(word)
				world.saving.soon("world")
				note("Unfiltered a word")
				return "%s may be said again." % word
			if word.length() < 2 or word.length() > 30 or word.contains("*"):
				return "A word to strike out is 2 to 30 letters."
			if word in unsaid:
				return "%s is already struck out." % word
			if unsaid.size() >= Balance.FILTER_MOST:
				return "The list is full at %d words. Take one off first: unfilter WORD" % Balance.FILTER_MOST
			unsaid.append(word)
			world.saving.soon("world")
			note("Filtered a word")
			return "%s will show as %s in what is said, told, and written on signs from now on. What is already on a sign stays: see signs." % [word, "*".repeat(word.length())]
		"silenced":
			return "Nobody is silenced." if silenced.is_empty() else "%d silenced: %s" % [silenced.size(), ", ".join(PackedStringArray(silenced.values()))]
		"bans":
			var lines: Array = []
			for ban in bans.values():
				lines.append("%s%s" % [ban["name"], " (%s)" % ban["reason"] if ban["reason"] != "" else ""])
			return "%d banned: %s" % [lines.size(), ", ".join(PackedStringArray(lines))]
		"reports":
			# What players have reported and is still written.
			var open: Array = []
			for one in reports:
				if world.structures.has(one[0]) and world.structures[one[0]].text == one[3]:
					open.append("%d by %s, reported by %s%s: %s" % [one[0], world._owner_name(world.structures[one[0]].owner_key), one[2], " (%s)" % one[4] if one[4] != "" else "", one[3]])
			var said: String = ""
			for one in talk_reports:
				said += " %s reports %s saying: %s." % [one[0], one[1], one[2]]
			return ("No sign stands reported." if open.is_empty() else "%d reported. %s. To blank one: wipe NUMBER" % [open.size(), "; ".join(PackedStringArray(open))]) + said
		"signs":
			# Every sign with writing on it: its number, who put it up, the words.
			var lines: Array = []
			for node in world.structures.values():
				if node.kind == "sign" and node.text != "":
					lines.append("%d by %s: %s" % [node.id, world._owner_name(node.owner_key), node.text])
			if lines.size() > 40:
				lines = lines.slice(lines.size() - 40)
			return "No sign has anything written on it." if lines.is_empty() else "%d written, the latest last. %s. To blank one: wipe NUMBER. All of one player's: wipe NAME" % [lines.size(), "; ".join(PackedStringArray(lines))]
		"wipe":
			if rest == "":
				return "Wipe which? For example: wipe 412, or wipe Robin for every sign Robin put up. Type signs to see them."
			var wiped := 0
			for node in world.structures.values():
				if node.kind != "sign" or node.text == "":
					continue
				if (rest.is_valid_int() and node.id == int(rest)) or (not rest.is_valid_int() and world._owner_name(node.owner_key).to_lower() == rest.to_lower()):
					world.cl_sign.rpc(node.id, "")
					wiped += 1
			if wiped == 0:
				return "No written sign has the number %s." % rest if rest.is_valid_int() else "%s has put up no sign with writing on it." % rest
			note("Wiped %d sign%s: %s" % [wiped, "" if wiped == 1 else "s", rest])
			return "%d sign%s blanked. The board stands; ban whoever wrote it if they do it again." % [wiped, "" if wiped == 1 else "s"]
		"password":
			# The new password is the last word; the name is what comes before.
			var cut: int = rest.rfind(" ")
			var name: String = rest.left(cut).strip_edges() if cut > 0 else ""
			var word: String = rest.substr(cut + 1) if cut > 0 else ""
			var account: Dictionary = world.accounts.find(name)
			if account.is_empty():
				return "There is no account called %s. For example: password Robin a-new-password" % (name if name != "" else rest)
			if word.length() < 6:
				return "A password needs at least six letters."
			account["salt"] = Crypto.new().generate_random_bytes(16)
			account["stirs"] = AccountsScript.STIRS
			account["stored"] = AccountsScript.scramble(AccountsScript.key_from(word, account["salt"], AccountsScript.STIRS))
			world.accounts.wrong.erase(name.to_lower())
			world.saving.soon(world.saving.name_part(name.to_lower()))
			note("Gave %s a new password" % account["name"])
			return "%s has a new password. Tell them it, and only them." % account["name"]
		"stop", "quit", "exit":
			return ""
	return "Commands: players, coins, say WORDS, kick NAME [WHY], ban NAME [WHY], unban NAME, bans, silence NAME, unsilence NAME, silenced, filter [WORD], unfilter WORD, signs, reports, wipe NUMBER-OR-NAME, password NAME NEW-PASSWORD, save, stop"
