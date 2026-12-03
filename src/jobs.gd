extends RefCounted
## The jobs on a town's notice board. Each town has three a day, settled by
## its name and the day, so the server and every test agree without anything
## being kept: two of things to bring and one of animals to kill.

const Items := preload("res://src/items.gd")
const Balance := preload("res://src/balance.gd")

## What a town of each region asks for, as [thing, how many].
const BRING := [
	[],
	[["Wood", 20], ["Stone", 20], ["Fiber", 15], ["Cooked Meat", 4], ["Hide", 4], ["Berries", 12]],
	[["Hardwood", 15], ["Copper Bar", 6], ["Leather", 4], ["Mushrooms", 10], ["Flint", 8], ["Cooked Meat", 8]],
	[["Redwood", 15], ["Iron Bar", 6], ["Fireroot", 8], ["Salt", 8], ["Leather", 8]],
	[["Ironwood", 12], ["Cobalt Bar", 5], ["Moorflax", 6], ["Coal", 10], ["Iron Bar", 10]],
	[["Elderwood", 10], ["Star Bar", 4], ["Frostbloom", 5], ["Cobalt Bar", 8]],
]
## What it wants killed, as [kind of animal, how many]. The kinds are the
## numbers in creature.gd: 1 boar, 2 wolf, 3 shadowcat, 5 bear, 6 ram, 7 elk,
## 8 snowcat, 15 emberdrake.
const HUNT := [
	[],
	[[2, 3], [1, 3]],
	[[2, 4], [3, 2], [5, 1]],
	[[6, 3], [5, 2], [15, 2]],
	[[7, 3], [5, 2]],
	[[8, 2], [5, 3]],
]
const MANY := ["deer", "boars", "wolves", "shadowcats", "hares", "bears", "rams", "elk", "snowcats", "", "", "", "", "mossbacks", "lanternstags", "emberdrakes"]
const ONE := ["deer", "boar", "wolf", "shadowcat", "hare", "bear", "ram", "elk", "snowcat", "", "", "", "", "mossback", "lanternstag", "emberdrake"]


## The three jobs a town offers on a day. Each is {key, kind, what, need,
## pay, text}; `key` names it among everything a board has ever offered.
static func today(town: String, tier: int, day: int) -> Array:
	tier = clampi(tier, 1, 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s jobs %d" % [town, day])
	var wanted: Array = BRING[tier].duplicate()
	var jobs: Array = []
	for slot in 2:
		var pick: Array = wanted.pop_at(rng.randi_range(0, wanted.size() - 1))
		# Some days it is a little, some days a lot.
		var need: int = roundi(pick[1] * [1.0, 1.5, 2.0][rng.randi_range(0, 2)])
		var pay: int = maxi(ceili(Items.value_of(pick[0]) * need * Balance.JOB_PREMIUM), Balance.JOB_LEAST)
		jobs.append({"key": "%d/%d" % [day, slot], "kind": "bring", "what": pick[0], "need": need, "pay": pay, "text": "Bring %d %s" % [need, pick[0].to_lower()]})
	var prey: Array = HUNT[tier][rng.randi_range(0, HUNT[tier].size() - 1)]
	var bounty: int = roundi(Balance.HUNT_XP[prey[0]] * prey[1] * Balance.JOB_BOUNTY * (1.0 + 0.5 * (tier - 1)))
	jobs.append({"key": "%d/2" % day, "kind": "hunt", "what": prey[0], "need": prey[1], "pay": bounty, "text": "Kill %d %s" % [prey[1], MANY[prey[0]] if prey[1] > 1 else ONE[prey[0]]]})
	return jobs
