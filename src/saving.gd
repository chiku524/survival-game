extends RefCounted
## Keeps the world on disk, a part at a time.
##
## The save is a folder of small files, the parts:
##   world       the day, the weather, the market, civilizations, bags
##   animals     every animal
##   names-NNN   accounts: names and what the server keeps of their
##               passwords, shared out among NAME_PARTS files
##   chars-NNN   characters, shared out among CHAR_PARTS files
##   built-NN    what has been built in one area of the map
##   grown-NN    trees and rocks cut in that area, and when they grow back
##
## Once a minute a round begins. Each step of a round makes one part ready
## and compares it with what was last written; only a part that has changed
## goes to disk. So a quiet corner of the world costs nothing, nobody waits
## while the whole world is written, and nothing has to remember to say that
## it changed.
##
## Each part is written beside the old one and then swapped in, so a crash
## cannot leave half a file. A crash between two parts can leave them a
## minute apart, though: see "Saving" in the README.
##
## Copies of the whole folder are kept beside it: one made each time the
## world is loaded or erased, and one every two hours while it runs.

const VERSION := 4
const CHAR_PARTS := 512
const NAME_PARTS := 256
## An area is this many map pieces to a side (256 m).
const AREA := 4
const ROUND_SECONDS := 60.0
const BACKUP_SECONDS := 7200.0
const KEEP_BACKUPS := 6
const COPIES_A_STEP := 4

const Realms := preload("res://src/realms.gd")

var world
## Where the parts are kept, or "" for a world that is not saved.
var folder := ""
## The single file worlds used to be kept in.
var old_file := ""
## What was last written of each part: [hash, length].
var seen := {}
# One atomic replacement in flight. Only the simulation thread owns seen,
# the queues, and the live world. The worker receives serialized bytes.
var write_task := -1
var pending_part := ""
var pending_mark: Array = []
var write_result: Array = []
var backup_due := false
var queue: Array = []
var soon_parts: Array = []
## Files of a backup still to copy: [from, to].
var copying: Array = []
var checksums := {}
var blocked := false
## Reuse decoded parts during a normal load.
var decoded := {}
## Which characters are in which part.
var by_part := {}
var built_now := {}
var grown_now := {}
var round_wait := ROUND_SECONDS
var backup_wait := BACKUP_SECONDS
## Counted for `--stats` and the tests.
var parts_written := 0
var bytes_written := 0
var backups_made := 0
## The parts written lately, for a test to read.
var wrote: Array = []
## Set when the save on disk is from a newer game, and is left alone.
var newer := false


# --- Which part ---------------------------------------------------------------

func char_part(key: String) -> String:
	return "chars-%03d" % (key.hash() % CHAR_PARTS)


## The part an account is kept in, by its name in small letters.
func name_part(lower: String) -> String:
	return "names-%03d" % (lower.hash() % NAME_PARTS)


## Each moon is one area of its own, after the island's, and so is each
## mini planet, after the moons'.
func area_of(x: float, z: float) -> int:
	var realm: int = world.terrain.realm_at(x, z)
	if realm > 0:
		return _island_areas() + realm - 1
	var piece: Vector2i = world.terrain.piece_at(x, z)
	var side: int = world.terrain.PIECES
	return clampi(piece.x, 0, side - 1) / AREA + clampi(piece.y, 0, side - 1) / AREA * (side / AREA)


func area_of_id(id: int) -> int:
	var piece: int = id / world.field.SLOTS
	var side: int = world.terrain.PIECES
	if piece >= world.terrain.PLANET_FIRST_PIECE:
		return _island_areas() + Realms.COUNT + (piece - world.terrain.PLANET_FIRST_PIECE) / world.terrain.PIECES_ON_PLANET
	if piece >= world.terrain.MOON_FIRST_PIECE:
		return _island_areas() + (piece - world.terrain.MOON_FIRST_PIECE) / world.terrain.PIECES_ON_MOON
	return (piece % side) / AREA + (piece / side) / AREA * (side / AREA)


func _island_areas() -> int:
	var side: int = world.terrain.PIECES / AREA
	return side * side


func areas() -> int:
	return _island_areas() + Realms.COUNT + Realms.PLANETS


## A character the world has just made.
func note_character(key: String) -> void:
	var part: String = char_part(key)
	if not by_part.has(part):
		by_part[part] = []
	if not by_part[part].has(key):
		by_part[part].append(key)


## Write this part next, without waiting for its turn.
func soon(part: String) -> void:
	if folder != "" and not soon_parts.has(part):
		soon_parts.append(part)


# --- Writing ------------------------------------------------------------------

## Called every step by the server.
func step(delta: float) -> void:
	if folder == "":
		return
	round_wait -= delta
	backup_wait -= delta
	if write_task >= 0:
		if not WorkerThreadPool.is_task_completed(write_task):
			return
		_finish_write()
	if backup_due:
		backup_due = false
		_begin_backup()
	if not copying.is_empty():
		for n in mini(COPIES_A_STEP, copying.size()):
			_copy_part()
			if copying.is_empty():
				break
		return
	if not soon_parts.is_empty():
		_write(soon_parts.pop_front(), world.dedicated)
	elif not queue.is_empty():
		_write(queue.pop_back(), world.dedicated)
		if queue.is_empty() and backup_wait <= 0.0:
			backup_wait = BACKUP_SECONDS
			backup_due = true
	elif round_wait <= 0.0:
		round_wait = ROUND_SECONDS
		_begin_round()


## Everything, now: when the server stops, or is asked to save.
func flush() -> void:
	if folder == "":
		return
	_finish_write()
	if backup_due:
		backup_due = false
		_begin_backup()
	while not copying.is_empty():
		_copy_part()
	_begin_round()
	soon_parts.clear()
	while not queue.is_empty():
		_write(queue.pop_back())


func _begin_round() -> void:
	# Sort what is on the map into its areas once, not once for each area.
	built_now = {}
	for node in world.structures.values():
		var area: int = area_of(node.position.x, node.position.z)
		if not built_now.has(area):
			built_now[area] = []
		built_now[area].append(node)
	grown_now = {}
	for id in world.stocks:
		_grown(id)
	for id in world.regrow:
		_grown(id)
	queue = ["world", "animals"]
	for part in by_part:
		queue.append(part)
	var names := {}
	for lower in world.accounts.data:
		names[name_part(lower)] = true
	queue.append_array(names.keys())
	# A mini planet's area is looked at only if something is there, or was
	# when it was last written: most are never visited.
	var first_planet: int = _island_areas() + Realms.COUNT
	for area in areas():
		for part in ["built-%02d" % area, "grown-%02d" % area]:
			if area < first_planet or built_now.has(area) or grown_now.has(area) or seen.has(part):
				queue.append(part)


func _grown(id: int) -> void:
	var area: int = area_of_id(id)
	if not grown_now.has(area):
		grown_now[area] = {}
	grown_now[area][id] = true


## What a part holds now, or null for one with nothing in it.
func _make(part: String) -> Variant:
	if part == "world":
		var dropped: Array = []
		for bag in world.bags.values():
			dropped.append([bag.position, bag.items, bag.label, bag.time_left])
		return {
			"version": VERSION, "commons": world.commons.ledger.duplicate(true), "island": world.events.snapshot(), "day": world.day, "time": world.time_of_day, "age": world.age, "real": world.real_days, "cal": world.cal_hours(),
			"raining": world.raining, "weather": world.weather, "weather_timer": world.weather_timer,
			"next_structure_id": world.next_structure_id, "bags": dropped,
			"coin_flow": world.coin_flow, "offers": world.offers, "next_offer_id": world.next_offer_id, "last_price": world.last_price, "price_log": world.price_log,
			"civs": world.civ.save(), "bans": world.admin.bans, "silenced": world.admin.silenced, "unsaid": world.admin.unsaid,
		}
	if part == "animals":
		var animals: Array = []
		for animal in world.creatures:
			animals.append([animal.position, animal.health, not animal.is_alive(), animal.respawn_timer, animal.owner_key, animal.staying, animal.feeds])
		return animals
	if part.begins_with("names-"):
		var theirs := {}
		for lower in world.accounts.data:
			if name_part(lower) == part:
				theirs[lower] = world.accounts.data[lower]
		return theirs if not theirs.is_empty() else null
	if part.begins_with("chars-"):
		var some := {}
		for key in by_part.get(part, []):
			some[key] = world.characters[key]
		return some if not some.is_empty() else null
	var area: int = int(part.substr(6))
	if part.begins_with("built-"):
		var built: Array = []
		for node in built_now.get(area, []):
			if is_instance_valid(node) and world.structures.get(node.id) == node:
				var entry: Array = [node.id, node.kind, node.position, node.rotation.y, node.owner_key, node.items, node.wear, node.civ, node.health]
				if node.kind in node.HOMES:
					entry.append(node.home.duplicate())
				elif node.kind in ["door", "irondoor", "gate", "chest"]:
					entry.append([node.open, node.locked])
				elif not node.needs.is_empty():
					entry.append([node.needs])
				elif node.kind == "outpost":
					entry.append([node.taken])
				elif node.kind == "sign":
					entry.append([node.text])
				elif node.kind == "campfire":
					entry.append([node.lit])
				elif node.kind == "skiff":
					entry.append([node.fitted, node.docks])
				elif node.kind == "plot":
					# Rounded, so that a growing plot is not written every round.
					entry.append([node.planted, roundi(node.growth * 50.0) / 50.0, ceili(node.wet / 60.0) * 60.0])
				else:
					entry.append(null)
				entry.append(node.since)
				built.append(entry)
		return built if not built.is_empty() else null
	var stocks := {}
	var regrow := {}
	for id in grown_now.get(area, {}):
		if world.stocks.has(id):
			stocks[id] = world.stocks[id]
		if world.regrow.has(id):
			regrow[id] = world.regrow[id]
	return {"stocks": stocks, "regrow": regrow} if not (stocks.is_empty() and regrow.is_empty()) else null


func _write(part: String, background := false) -> void:
	var path: String = folder.path_join(part + ".dat")
	var content: Variant = _make(part)
	if content == null:
		if seen.has(part):
			seen.erase(part)
			DirAccess.remove_absolute(path)
		return
	var bytes: PackedByteArray = var_to_bytes(content)
	var mark: Array = [hash(bytes), bytes.size()]
	if seen.get(part, []) == mark:
		return
	if background:
		pending_part = part
		pending_mark = mark
		write_result = []
		write_task = WorkerThreadPool.add_task(_replace_part.bind(path, bytes, write_result))
	else:
		var result := []
		_replace_part(path, bytes, result)
		_record_write(part, mark, result)


static func _replace_part(path: String, bytes: PackedByteArray, result: Array) -> void:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return
	var success := file.store_buffer(bytes)
	file.flush()
	success = success and file.get_error() == OK and file.get_length() == bytes.size()
	file.close()
	if success and DirAccess.rename_absolute(path + ".tmp", path) == OK:
		result.append(true)


func _finish_write() -> void:
	if write_task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(write_task)
	write_task = -1
	_record_write(pending_part, pending_mark, write_result)
	pending_part = ""
	pending_mark = []


func _record_write(part: String, mark: Array, result: Array) -> void:
	if result.is_empty():
		push_warning("Could not replace saved part %s. Will retry." % part)
		return
	seen[part] = mark
	parts_written += 1
	wrote.append(part)
	if wrote.size() > 2000:
		wrote.clear()
	bytes_written += mark[1]


# --- Backups ------------------------------------------------------------------

func _backup_folder() -> String:
	return folder.trim_suffix(".d") + ".backups"


func _files(of: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(of)
	if dir != null:
		for file in dir.get_files():
			if file.ends_with(".dat"):
				out.append(file)
	return out


## Start a copy of the folder as it stands. The files are copied a few a
## step, and nothing new is written until they all are, so the copy is of one
## moment.
func _begin_backup() -> void:
	var files: Array = _files(folder)
	if files.is_empty():
		return
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var to := _backup_folder().path_join(stamp)
	var serial := 0
	while DirAccess.dir_exists_absolute(to):
		serial += 1
		to = _backup_folder().path_join("%s-%04d" % [stamp, serial])
	if DirAccess.make_dir_recursive_absolute(to) != OK:
		push_warning("Could not create backup " + to)
		return
	checksums.clear()
	for file in files:
		copying.append([folder.path_join(file), to.path_join(file)])


func _copy_part() -> void:
	var pair: Array = copying.pop_back()
	var target: String = pair[1]
	var digest := FileAccess.get_sha256(pair[0])
	if digest.is_empty() or DirAccess.copy_absolute(pair[0], target) != OK or FileAccess.get_sha256(target) != digest:
		copying.clear()
		push_warning("Incomplete backup at " + target)
		return
	checksums[target.get_file()] = digest
	if not copying.is_empty():
		return
	# Publish the manifest last. An interrupted copy is never a candidate.
	var path := target.get_base_dir().path_join("snapshot.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(checksums))
	file.close()
	if FileAccess.get_file_as_string(path) != JSON.stringify(checksums):
		return
	backups_made += 1
	_thin_backups()


func backup_now() -> bool:
	_finish_write()
	backup_due = false
	while not copying.is_empty():
		_copy_part()
	if _files(folder).is_empty():
		return true
	var before := backups_made
	_begin_backup()
	while not copying.is_empty():
		_copy_part()
	return backups_made > before


## Keep the newest few copies.
func _thin_backups() -> void:
	var dir := DirAccess.open(_backup_folder())
	if dir == null:
		return
	var kept: Array = []
	for name in dir.get_directories():
		if FileAccess.file_exists(_backup_folder().path_join(name).path_join("snapshot.json")):
			kept.append(name)
	kept.sort()
	while kept.size() > KEEP_BACKUPS:
		_erase_folder(_backup_folder().path_join(kept.pop_front()))


func _erase_folder(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for file in dir.get_files():
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)


# --- Reading ------------------------------------------------------------------

## Say where the world is kept. A new world is asked for by erasing the old
## one, which is copied first.
func open(path: String, start_again: bool) -> void:
	old_file = path
	folder = path + ".d"
	if DirAccess.dir_exists_absolute(folder + ".restoring"):
		_block("Interrupted restore. Inspect " + folder + ".restoring")
		return
	if DirAccess.dir_exists_absolute(folder):
		if start_again:
			if not backup_now():
				_block("Could not back up the world before resetting")
				return
			_erase_folder(folder)
		elif not _files(folder).is_empty():
			var problem := _problem(folder)
			if problem == "unreadable":
				_block("Could not open a save file")
				return
			if problem == "newer":
				newer = true
				_block("The saved world was made by a newer version of this game")
				return
			if problem != "":
				decoded.clear()
				seen.clear()
				if not _recover():
					_block("Cannot read " + problem + ". No safe automatic restore")
					return
			else:
				backup_now()
	if start_again and FileAccess.file_exists(old_file):
		DirAccess.rename_absolute(old_file, old_file + ".old")
	DirAccess.make_dir_recursive_absolute(folder)
	# The first round comes soon, so that a new world is all on disk early.
	round_wait = 3.0


func _block(reason: String) -> void:
	blocked = true
	print("Save blocked: %s. Leaving files untouched. Path: %s" % [reason, folder])
	folder = ""


## Partial first saves can contain only accounts or characters.
func _problem(root: String) -> String:
	var files := _files(root)
	if "world.dat" in files:
		files.erase("world.dat")
		files.push_front("world.dat")
	elif "animals.dat" in files:
		return "world.dat"
	for name in files:
		var data := FileAccess.get_file_as_bytes(root.path_join(name))
		if FileAccess.get_open_error() != OK:
			return "unreadable"
		if data.size() < 4:
			return name
		var part: Variant = bytes_to_var(data)
		if name == "animals.dat" or name.begins_with("built-"):
			if not part is Array:
				return name
			for entry in part:
				if not entry is Array or entry.size() < (7 if name == "animals.dat" else 9):
					return name
		elif not part is Dictionary:
			return name
		elif name == "world.dat":
			if typeof(part.get("version")) != TYPE_INT:
				return name
			if part.version > VERSION:
				return "newer"
			if not part.has_all(["day", "time", "raining", "weather_timer", "next_structure_id"]):
				return name
		if root == folder:
			var key: String = name.trim_suffix(".dat")
			decoded[key] = part
			seen[key] = [hash(data), data.size()]
	return ""


func _verified(root: String) -> Dictionary:
	var path := root.path_join("snapshot.json")
	if not FileAccess.file_exists(path):
		return {}
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var files := _files(root)
	if not manifest is Dictionary or files.size() != manifest.size() or not "world.dat" in files or not "animals.dat" in files:
		return {}
	for name in files:
		var digest := FileAccess.get_sha256(root.path_join(name))
		if digest.is_empty() or manifest.get(name) != digest:
			return {}
		# A restore must never reinstate an old password or remove an account.
		if name.begins_with("names-") and FileAccess.get_sha256(folder.path_join(name)) != digest:
			return {}
	for name in _files(folder):
		if name.begins_with("names-") and not manifest.has(name):
			return {}
	return manifest if _problem(root) == "" else {}


func _recover() -> bool:
	if not DirAccess.dir_exists_absolute(_backup_folder()):
		return false
	var names := DirAccess.get_directories_at(_backup_folder())
	names.sort()
	names.reverse()
	for name in names:
		var source := _backup_folder().path_join(name)
		var manifest := _verified(source)
		if manifest.is_empty():
			continue
		var stage := folder + ".restoring"
		if DirAccess.make_dir_absolute(stage) != OK:
			return false
		for file in manifest:
			var target := stage.path_join(file)
			if DirAccess.copy_absolute(source.path_join(file), target) != OK or FileAccess.get_sha256(target) != manifest[file]:
				_erase_folder(stage)
				return false
		var original := folder + ".damaged-" + Time.get_datetime_string_from_system().replace(":", "-")
		if DirAccess.dir_exists_absolute(original) or DirAccess.rename_absolute(folder, original) != OK:
			_erase_folder(stage)
			return false
		if DirAccess.rename_absolute(stage, folder) != OK:
			DirAccess.rename_absolute(original, folder)
			return false
		print("Recovered saved world from %s. Original kept at %s" % [source, original])
		return true
	return false


func _read(part: String) -> Variant:
	if decoded.has(part):
		var value: Variant = decoded[part]
		decoded.erase(part)
		return value
	var path: String = folder.path_join(part + ".dat")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	var content: Variant = bytes_to_var(bytes)
	if content == null:
		push_warning("The part %s of the saved world could not be read and is left out" % part)
		return null
	seen[part] = [hash(bytes), bytes.size()]
	return content


## Bring back the saved world. Says what it found, for the server's window.
func load_world() -> String:
	if folder == "":
		return ""
	if _files(folder).is_empty():
		return _load_old_file()
	# A server stopped in its first moments may have written a character or
	# an account and not yet the rest. What there is still counts.
	var head: Variant = _read("world")
	if typeof(head) != TYPE_DICTIONARY:
		head = {}
	if head.get("version", 0) > VERSION:
		# Never write over a world this game does not understand.
		newer = true
		folder = ""
		return "The saved world was made by a newer version of this game. It is left alone, and nothing will be saved."
	var characters := {}
	var built: Array = []
	var stocks := {}
	var regrow := {}
	var accounts := {}
	for file in _files(folder):
		var part: String = file.trim_suffix(".dat")
		if part in ["world", "animals"]:
			continue
		var content: Variant = _read(part)
		if part.begins_with("names-") and typeof(content) == TYPE_DICTIONARY:
			accounts.merge(content)
		if part.begins_with("chars-") and typeof(content) == TYPE_DICTIONARY:
			characters.merge(content)
		elif part.begins_with("built-") and typeof(content) == TYPE_ARRAY:
			built.append_array(content)
		elif part.begins_with("grown-") and typeof(content) == TYPE_DICTIONARY:
			stocks.merge(content.get("stocks", {}))
			regrow.merge(content.get("regrow", {}))
	var animals: Variant = _read("animals")
	_apply(head, characters, built, stocks, regrow, animals if typeof(animals) == TYPE_ARRAY else [], accounts)
	if head.is_empty():
		return "Part of a saved world was found: %d characters and %d accounts. The rest starts anew." % [world.characters.size(), world.accounts.data.size()]
	return "Loaded the saved world: day %d, %d buildings, %d characters, %d civilizations" % [world.day, world.structures.size(), world.characters.size(), world.civ.civs.size()]


## A world from before the save was a folder: one file with everything in it.
func _load_old_file() -> String:
	if not FileAccess.file_exists(old_file):
		return ""
	var file := FileAccess.open(old_file, FileAccess.READ)
	var data: Variant = file.get_var() if file != null else null
	if file != null:
		file.close()
	if typeof(data) != TYPE_DICTIONARY or not data.has("characters"):
		return "The saved world at %s could not be read; starting a new one" % old_file
	var said := ""
	if data.get("version", 0) in [1, 2]:
		# A world from a smaller island: the land has changed, so buildings
		# and animals cannot be kept, but every character keeps what they
		# carry and all their skills.
		var characters: Dictionary = data["characters"]
		for key in characters:
			characters[key]["has_pos"] = false
			characters[key].erase("spawn")
		_apply({}, characters, [], {}, {}, [], {})
		said = "The saved world is from a smaller island. Starting a new world; %d characters keep their skills and belongings." % characters.size()
	elif data.get("version", 0) == 3:
		# Timers for regrowth were kept as seconds still to go.
		_apply(data, data["characters"], data["structures"], data["stocks"], data["regrow"], data["creatures"], {})
		said = "Loaded the saved world from its old single file: day %d, %d buildings, %d characters. It is kept in a folder from now on." % [world.day, world.structures.size(), world.characters.size()]
	else:
		return "The saved world at %s could not be read; starting a new one" % old_file
	# Write it the new way before letting go of the old file.
	flush()
	DirAccess.rename_absolute(old_file, old_file + ".old")
	return said


func _apply(head: Dictionary, characters: Dictionary, built: Array, stocks: Dictionary, regrow: Dictionary, animals: Array, accounts: Dictionary) -> void:
	world.characters = characters
	by_part = {}
	for key in characters:
		note_character(key)
	world.accounts.data = accounts
	world.stocks = stocks
	world.regrow = regrow
	if head.is_empty():
		return
	world.day = head["day"]
	world.commons.ledger = head.get("commons",{})
	world.events.restore(head.get("island", []))
	world.time_of_day = head["time"]
	world.age = head.get("age", 0.0)
	world.weather = head.get("weather", world.W_RAIN if head["raining"] else world.W_CLEAR)
	world.settle_weather()
	world.weather_timer = head["weather_timer"]
	for entry in built:
		world._add_structure(entry[0], entry[1], entry[2], entry[3], 0)
		var node = world.structures[entry[0]]
		node.owner_key = entry[4]
		node.items = entry[5]
		node.wear = entry[6]
		node.civ = entry[7]
		node.health = entry[8]
		# A world saved before pieces weathered: they are sound today.
		node.since = entry[10] if entry.size() > 10 else world.cal_day()
		if node.kind in node.HOMES and entry.size() > 9 and entry[9] is Dictionary:
			node.home = entry[9]
			world.homes.show(node.id, world.homes.appearance(node))
		elif entry.size() > 9 and entry[9] != null and node.kind in world.StructureScript.SITES:
			node.needs = entry[9][0]
			node.show_work()
		elif entry.size() > 9 and entry[9] != null and node.kind in ["door", "irondoor", "gate", "chest"]:
			node.open = entry[9][0]
			node.locked = entry[9][1]
			node.show_door()
		elif entry.size() > 9 and entry[9] != null and node.kind == "outpost":
			node.taken = entry[9][0]
		elif entry.size() > 9 and entry[9] != null and node.kind == "sign":
			node.text = entry[9][0]
			node.show_text()
		elif entry.size() > 9 and entry[9] != null and node.kind == "skiff":
			node.fitted = entry[9][0]
			node.docks = entry[9][1]
			node.show_fitted()
		elif entry.size() > 9 and entry[9] != null and node.kind == "campfire":
			if not entry[9][0]:
				node.set_lit(false)
				world.fires.erase(node.id)
		elif entry.size() > 9 and entry[9] != null:
			node.planted = entry[9][0]
			node.growth = entry[9][1]
			node.wet = entry[9][2]
			node.show_crop()
	world.next_structure_id = head["next_structure_id"]
	world.offers = head.get("offers", {})
	world.coin_flow = head.get("coin_flow", {})
	world.next_offer_id = head.get("next_offer_id", 1)
	world.last_price = head.get("last_price", {})
	world.price_log = head.get("price_log", {})
	world.civ.restore(head.get("civs", {}))
	# Wars, truces, and upkeep are kept by the game's days or by real ones.
	# A world that changes from one to the other has them all moved across.
	if head.get("real", false) != world.real_days:
		var hours: float = world.cal_hours() - head.get("cal", head["day"] * 24.0 + head["time"])
		world.civ.shift(hours)
		for c in characters.values():
			c["born"] = int(c.get("born", 0)) + roundi(hours / 24.0)
		print("Wars and upkeep now go by %s." % ("the real clock" if world.real_days else "the game's days"))
	world.admin.bans = head.get("bans", {})
	world.admin.silenced = head.get("silenced", {})
	world.admin.unsaid = head.get("unsaid", [])
	for entry in head.get("bags", []):
		world._drop_bag(entry[0], entry[1], entry[2], entry[3])
	for i in mini(animals.size(), world.creatures.size()):
		var a: Array = animals[i]
		world.creatures[i].restore(a[0], a[1], a[2], a[3], a[4], a[5], a[6], world._owner_name(a[4]))
