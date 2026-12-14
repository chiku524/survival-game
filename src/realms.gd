extends RefCounted
## The worlds beyond the island: three moons, each a small land of its own
## far out across the dark, reached only in a star skiff that a player
## builds (see the "skiff" piece in structure.gd).
##
## Every moon lies in the same space as the island, a long way off from it,
## so that everything the island already does (ground made a piece at a
## time, trees and rocks worked out from a piece's number, animals, saving,
## and the server's word on where a player is) works there unchanged. Only
## a skiff crosses the gap between them.
##
## Realm 0 is the island. Each moon is its own region too, numbered after
## the island's five: the Ember Moon is region 6, the Glimmer Moon 7, and
## the Rime Moon 8. So whatever goes by region (the glow of the ground, the
## colour of leaves, the cold, what grows) goes by moon as well.

const COUNT := 3
## Where each lies, the middle of it, and how far it reaches from there.
const CENTER := [Vector2.ZERO, Vector2(6144.0, 0.0), Vector2(-6144.0, 0.0), Vector2(0.0, -6144.0)]
const RADIUS := 384.0
## A moon is this many of the island's map pieces to a side.
const PIECES := 12
## The island's own regions come first.
const FIRST_REGION := 6

const NAME := ["the island", "the Ember Moon", "the Glimmer Moon", "the Rime Moon"]
const TITLE := ["The island", "The Ember Moon", "The Glimmer Moon", "The Rime Moon"]
## A line about each, for the skiff's list.
const BLURB := [
	"Home: your bed, the towns, and everything you have built",
	"Ash and fire: black ground split by veins of flame, beside a burning sea. Emberglass lies in its rocks",
	"A twilit moon of tall violet woods and glowing pools. Lumen crystals grow in its rocks and glowcaps under its trees",
	"Ice under a green sky that ripples all night. Aurorite lies in its rocks; snow never leaves it",
]
## The animals of each moon: kind (by creature.gd's Kind) and how many.
## Herds and packs keep together as they do on the island.
const CREATURES := [
	[],
	[[15, 24], [1, 18], [2, 16], [6, 12]],
	[[14, 24], [13, 15], [3, 12], [0, 15], [4, 12]],
	[[8, 15], [7, 18], [6, 15], [5, 8], [2, 16]],
]
## How tough the animals of each moon are (as a tier on the island), and so
## also the best trees and rocks that grow there.
const TIER := [0, 3, 4, 5]
## What an animal of each moon is called before its own name.
const PREFIX := ["", "Ashen", "Glimmer", "Rime"]

## What grows or lies on each moon only: a plant in place of some bushes,
## and a mineral in place of some plain rocks.
const PLANT := ["", "Cinderbloom", "Glowcap", "Rimeberry"]
const MINERAL := ["", "Emberglass", "Lumen Crystal", "Aurorite"]
## How many of a moon's bushes and plain rocks are its own kind.
const SPECIAL_SHARE := 0.55

## The colour each moon glows: ember-red, rose-violet, and aurora green.
## myth.gdshaderinc has the same.
const GLOW := [Color.WHITE, Color(1.0, 0.3, 0.1), Color(1.0, 0.36, 0.85), Color(0.4, 1.0, 0.6)]
## What its leaves lean towards: charred red, violet, and frosted teal.
const LEAF := [Color.WHITE, Color(0.42, 0.1, 0.06), Color(0.42, 0.14, 0.52), Color(0.5, 0.78, 0.76)]
## Its grass, fresh and dry.
const GRASS_FRESH := [Color.WHITE, Color(0.28, 0.16, 0.12), Color(0.22, 0.2, 0.36), Color(0.6, 0.66, 0.66)]
const GRASS_DRY := [Color.WHITE, Color(0.4, 0.22, 0.12), Color(0.36, 0.26, 0.42), Color(0.75, 0.8, 0.8)]
## How thickly grass grows there, against the island's.
const GRASS_SHARE := [1.0, 0.18, 1.0, 0.3]
## The glowing plants of a moon are shaped as those of an island region:
## ember blooms, mushrooms, and crystals.
const PLANT_SHAPE := [0, 3, 2, 5]
## How cold it is there, day and night, as the island's regions are.
const COLD := [0.0, 0.0, 0.05, 0.45]
## Whether snow lies there whatever the season, and whether rain falls.
const SNOWY := [false, false, false, true]
const WET := [true, false, true, true]
## The sea: its colour in the shallows and the deep, and how brightly it
## burns (the Ember Moon's is fire).
const SEA_SHALLOW := [Color(0.13, 0.42, 0.42), Color(1.0, 0.42, 0.06), Color(0.12, 0.2, 0.42), Color(0.36, 0.55, 0.62)]
const SEA_DEEP := [Color(0.025, 0.1, 0.14), Color(0.55, 0.08, 0.02), Color(0.04, 0.02, 0.14), Color(0.07, 0.14, 0.22)]
const SEA_FIRE := [0.0, 1.0, 0.0, 0.0]
## Health lost each second in the Ember Moon's burning sea.
const SEA_BURN := [0.0, 9.0, 0.0, 0.0]

## Its sky: top and horizon by day, top and horizon by night, and the
## colour of its sun.
const SKY := [
	[],
	[Color(0.34, 0.16, 0.14), Color(0.86, 0.5, 0.32), Color(0.08, 0.015, 0.02), Color(0.3, 0.06, 0.03), Color(1.0, 0.7, 0.45)],
	[Color(0.2, 0.16, 0.42), Color(0.7, 0.52, 0.78), Color(0.03, 0.01, 0.08), Color(0.14, 0.04, 0.2), Color(0.95, 0.78, 1.0)],
	[Color(0.3, 0.5, 0.72), Color(0.78, 0.9, 0.95), Color(0.01, 0.05, 0.06), Color(0.04, 0.26, 0.18), Color(0.88, 0.95, 1.0)],
]
## How much less the sun gives there: the Glimmer Moon is always in dusk.
const DIM := [1.0, 0.85, 0.5, 1.0]

## Starfuel burned to fly from anywhere to each: home costs nothing, since
## a skiff always finds its way back to the island.
const FUEL := [0, 2, 3, 4]
## The fittings a skiff needs to reach each one.
const NEEDS_FITTED := [0, 0, 1, 2]
## What can be fitted to a skiff, in order: each opens the next moon, and
## is made of what is found on the one before.
const FITTINGS := [
	{"name": "Emberglass Keel", "cost": {"Emberglass": 16, "Star Bar": 4}, "info": "A keel of emberglass carries a skiff as far as the Glimmer Moon"},
	{"name": "Lumen Sails", "cost": {"Lumen Crystal": 16, "Glowcap": 8, "Star Bar": 4}, "info": "Sails of woven light carry a skiff as far as the Rime Moon"},
]
## How far from a skiff a player of its pilot's party may stand and still
## go along.
const ABOARD := 9.0


## Which realm a place is in: 0 for the island and the sea round it, 1 to
## 3 for a moon, or a mini planet's (see "Mini planets" below). Everywhere
## out beyond the island's sea that is neither counts as the island's.
static func realm_at(x: float, z: float) -> int:
	if absf(x) < 3000.0 and absf(z) < 3000.0:
		return 0
	for r in range(1, COUNT + 1):
		var c: Vector2 = CENTER[r]
		if absf(x - c.x) < 1200.0 and absf(z - c.y) < 1200.0:
			return r
	var n: int = planet_at(x, z)
	return realm_of_planet(n) if n > 0 else 0


## The region a realm's land is. A mini planet's is that of the moon it
## looks like.
static func region_of(realm: int) -> int:
	return FIRST_REGION + look(realm) - 1


## The realm a region is in.
static func realm_of_region(region: int) -> int:
	return region - FIRST_REGION + 1 if region >= FIRST_REGION else 0


static func centre3(realm: int) -> Vector3:
	var c: Vector2 = center(realm)
	return Vector3(c.x, 0.0, c.y)


## The middle of a realm: the island's, a moon's, or a mini planet's.
static func center(realm: int) -> Vector2:
	if realm <= COUNT:
		return CENTER[realm]
	var n: int = planet_of(realm) - 1
	return PLANET_ORIGIN + Vector2(n % PLANET_GRID, n / PLANET_GRID) * PLANET_SPACING


## How far a moon's or a mini planet's land reaches from its middle.
static func radius(realm: int) -> float:
	return PLANET_RADIUS if is_planet(realm) else RADIUS


## How many map pieces a moon or a mini planet is to a side.
static func pieces(realm: int) -> int:
	return PLANET_PIECES if is_planet(realm) else PIECES


## Which moon a realm looks like (1 to 3): a moon is itself, and a mini
## planet looks like one of the three (see planet_look). Everything that
## goes by a moon's look (its sky, sea, grass, glow and cold) goes by this.
static func look(realm: int) -> int:
	return planet_look(planet_of(realm)) if is_planet(realm) else realm


## What a realm is called, as "the Ember Moon" or "Velmere".
static func name_of(realm: int) -> String:
	return planet_name(planet_of(realm)) if is_planet(realm) else NAME[realm]


static func title_of(realm: int) -> String:
	return planet_name(planet_of(realm)) if is_planet(realm) else TITLE[realm]


# --- Mini planets ---------------------------------------------------------------
#
# A mini planet belongs to whoever holds its NFT, one of the world's own
# collection on BOING (see boing.gd and tools/boing-sidecar/planets.mjs).
# Planet number N is the NFT whose token id is N, from 1 to PLANETS. Only
# its holder can fly a star skiff there, with their party; nobody else can
# reach it.
#
# Everything about a planet is worked out from its number alone, the same
# here, in every game, and in the sidecar: its rarity, which moon it looks
# like, its name, and the lie of its land. So nothing about a planet needs
# to be sent or kept, and anyone can check on the chain what a planet is.
#
# Each lies in a grid of its own, far to the south of the island, in the
# same space as the island and the moons, so that ground, trees, rocks,
# building and saving all work there unchanged.

## How many planets there are, and so how many NFTs the collection holds.
const PLANETS := 256
## The realm of planet 1; planet N is realm N + COUNT.
const PLANET_FIRST := COUNT + 1
const PLANET_RADIUS := 160.0
const PLANET_PIECES := 5
const PLANET_GRID := 16
const PLANET_SPACING := 512.0
## The middle of planet 1. Each middle is 160 m (two and a half pieces) in
## from a corner of the map's pieces, so that each planet is whole pieces.
const PLANET_ORIGIN := Vector2(-3808.0, 8032.0)

## The rarities, from the most common to the rarest, and how many planets
## of every thousand are of each.
const RARITY := ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
const RARITY_ODDS := [400, 300, 180, 90, 30]
## The colour each rarity is named in.
const RARITY_COLOR := [Color(0.82, 0.84, 0.86), Color(0.45, 0.9, 0.45), Color(0.4, 0.7, 1.0), Color(0.8, 0.5, 1.0), Color(1.0, 0.75, 0.25)]
## The best trees and rocks that grow on a planet of each rarity (tiers as
## on the island), and how many in a hundred are the best.
const PLANET_TIER := [3, 4, 5, 5, 5]
const PLANET_BEST := [45, 50, 55, 70, 85]
## How much more each swing yields there, and how much sooner what is cut
## grows back.
const PLANET_YIELD := [1.0, 1.25, 1.5, 2.0, 3.0]
const PLANET_REGROW := [1.0, 0.8, 0.6, 0.45, 0.3]
## How many of a planet's bushes and plain rocks are something special.
const PLANET_SPECIAL := [0.35, 0.45, 0.55, 0.65, 0.75]
## Planets that are this rare or rarer have every moon's minerals and
## plants, not only the moon's they look like.
const PLANET_ALL_MOONS := 3
## Starheart, found only on planets this rare or rarer, and how many of
## every hundred special rocks there are Starheart.
const PLANET_STARHEART := 2
const STARHEART_SHARE := [0, 0, 8, 14, 25]
const STARHEART := "Starheart"
## The island's minerals that every planet has some of.
const PLANET_PLAIN_MINERALS := ["Flint", "Coal", "Salt"]
## Starfuel burned to fly a skiff to a planet of one's own; it needs no
## fitting.
const PLANET_FUEL := 1
## The parts of a planet's name.
const NAME_START := ["Vel", "Or", "Sel", "Thal", "Ny", "Ar", "Ish", "Mor", "Zan", "Eo", "Lu", "Kae", "Ser", "Ul", "Tor", "Ves"]
const NAME_END := ["mere", "dis", "vos", "ith", "ane", "ora", "yx", "ell", "una", "ost", "ari", "en", "oth", "ia", "ux", "ae"]


static func is_planet(realm: int) -> bool:
	return realm >= PLANET_FIRST and realm < PLANET_FIRST + PLANETS


## A planet's number (1 to PLANETS) from its realm, or 0 if the realm is
## no planet.
static func planet_of(realm: int) -> int:
	return realm - COUNT if is_planet(realm) else 0


static func realm_of_planet(n: int) -> int:
	return n + COUNT if n >= 1 and n <= PLANETS else 0


## The planet whose waters a place is in, or 0.
static func planet_at(x: float, z: float) -> int:
	var col: int = floori((x - PLANET_ORIGIN.x) / PLANET_SPACING + 0.5)
	var row: int = floori((z - PLANET_ORIGIN.y) / PLANET_SPACING + 0.5)
	if col < 0 or row < 0 or col >= PLANET_GRID or row >= PLANET_GRID:
		return 0
	var n: int = row * PLANET_GRID + col + 1
	return n if n <= PLANETS else 0


## A number drawn from a planet's number and a salt, from 0 to 99999. The
## sidecar (tools/boing-sidecar/planets.mjs) draws the same.
static func planet_roll(n: int, salt: int) -> int:
	var x: int = (n * 40503 + salt) & 0xFFFFFFFF
	for i in 2:
		x = (((x >> 16) ^ x) * 0x45D9F3B) & 0xFFFFFFFF
	return ((x >> 16) ^ x) % 100000


## A planet's rarity, 0 (Common) to 4 (Legendary).
static func planet_rarity(n: int) -> int:
	var roll: int = planet_roll(n, 104729) % 1000
	for r in RARITY_ODDS.size():
		roll -= RARITY_ODDS[r]
		if roll < 0:
			return r
	return 0


## Which moon a planet looks like: 1 (ember), 2 (glimmer) or 3 (rime).
static func planet_look(n: int) -> int:
	return 1 + (planet_roll(n, 52361) / 7) % 3


## A planet's name, of two parts. Every planet's is its own: the parts are
## dealt out so that no two numbers have the same pair.
static func planet_name(n: int) -> String:
	if n < 1 or n > PLANETS:
		return ""
	var deal: int = ((n - 1) * 167 + 89) % 256
	return "%s%s" % [NAME_START[deal % 16], NAME_END[deal / 16]]


## How a planet is described: "Velmere, a Rare ember world (No. 42)".
static func planet_words(n: int) -> String:
	return "%s, %s %s %s world (No. %d)" % [planet_name(n), "an" if planet_rarity(n) in [1, 3] else "a", RARITY[planet_rarity(n)], ["", "ember", "glimmer", "rime"][planet_look(n)], n]


## What a bush or plain rock on a planet is, beyond the ordinary: worked out
## from its id alone, as the moons' are. "" for an ordinary one.
static func planet_special(n: int, kind_is_bush: bool, number: int) -> String:
	var rarity: int = planet_rarity(n)
	var roll: int = (number * 40503 + 977 + n * 131) % 1000
	if roll >= int(PLANET_SPECIAL[rarity] * 1000.0):
		return ""
	var pick: int = (number * 2971 + n * 17) % 100
	var own: int = planet_look(n)
	if kind_is_bush:
		if rarity >= PLANET_ALL_MOONS:
			return PLANT[1 + pick % 3]
		return PLANT[own] if pick < 70 else "Mushrooms"
	if rarity >= PLANET_STARHEART and pick < STARHEART_SHARE[rarity]:
		return STARHEART
	if rarity >= PLANET_ALL_MOONS:
		return MINERAL[1 + pick % 3]
	if pick < 25 + rarity * 15:
		return MINERAL[own]
	return PLANET_PLAIN_MINERALS[pick % PLANET_PLAIN_MINERALS.size()]
