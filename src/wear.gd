extends RefCounted
## How worn each of several of the same tool is.
##
## A carried thing that wears out has an entry in a `wear` dictionary only if
## some of them are worn: any not listed are new. The entry is the uses left of
## the one worn copy, as a whole number, or, where more than one is worn, a
## list of each one's uses left, most worn first. A whole number is what every
## save before this held, and still reads as it did.
##
## The one in use is always the most worn, so it breaks first and the others
## are kept as good as they are. When some are handed over (to a chest, a
## bank box, or another player) the new ones go first, then the least worn,
## and the giver keeps the one in use.
##
## Games are only ever told of the one in use (see `shown`), as before.


## Every worn copy's uses left, most worn first.
static func worn(wear: Dictionary, item: String) -> Array:
	var value = wear.get(item)
	if value == null:
		return []
	if typeof(value) == TYPE_ARRAY:
		var list: Array = []
		for each in value:
			list.append(int(each))
		list.sort()
		return list
	return [int(value)]


## Set every worn copy of `item` at once.
static func set_worn(wear: Dictionary, item: String, list: Array) -> void:
	var sorted: Array = list.duplicate()
	sorted.sort()
	if sorted.is_empty():
		wear.erase(item)
	elif sorted.size() == 1:
		wear[item] = int(sorted[0])
	else:
		wear[item] = sorted


## Uses left of the one in use, or `most` if all of them are new.
static func in_use(wear: Dictionary, item: String, most: int) -> int:
	var list: Array = worn(wear, item)
	return most if list.is_empty() else int(list[0])


## The one in use has been used: it has `left` uses now.
static func set_in_use(wear: Dictionary, item: String, left: int) -> void:
	var list: Array = worn(wear, item)
	if list.is_empty():
		list = [left]
	else:
		list[0] = left
	set_worn(wear, item, list)


## The one in use is gone (broken, or mended to new). The next most worn, if
## any, is in use now.
static func drop_in_use(wear: Dictionary, item: String) -> void:
	var list: Array = worn(wear, item)
	if not list.is_empty():
		list.remove_at(0)
	set_worn(wear, item, list)


## `count` of `item` move from one holder to another, out of `had` that the
## giver held before. New ones go first, then the least worn. Only the wear is
## moved here; the caller moves the things themselves.
static func move(item: String, count: int, had: int, from_wear: Dictionary, to_wear: Dictionary) -> void:
	var list: Array = worn(from_wear, item)
	if list.is_empty() or count <= 0:
		return
	var fresh: int = maxi(had - list.size(), 0)
	var going: int = mini(maxi(count - fresh, 0), list.size())
	if going == 0:
		return
	var moved: Array = list.slice(list.size() - going)
	set_worn(from_wear, item, list.slice(0, list.size() - going))
	set_worn(to_wear, item, worn(to_wear, item) + moved)


## How many of `item` are worn.
static func worn_count(wear: Dictionary, item: String) -> int:
	return worn(wear, item).size()


## Forget wear for anything no longer held, and never list more worn than are
## held. A safety net for anything that takes things without moving wear.
static func tidy(inventory: Dictionary, wear: Dictionary) -> void:
	for item in wear.keys():
		var held: int = int(inventory.get(item, 0))
		var list: Array = worn(wear, item)
		if list.size() > held:
			# Keep the most worn: the new ones are what went.
			set_worn(wear, item, list.slice(0, maxi(held, 0)))


## What a game is told: only the uses left of the one in use of each thing.
static func shown(wear: Dictionary) -> Dictionary:
	var view := {}
	for item in wear:
		var list: Array = worn(wear, item)
		if not list.is_empty():
			view[item] = int(list[0])
	return view
