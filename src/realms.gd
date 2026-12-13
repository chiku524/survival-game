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


## Which realm a place is in: 0 for the island and the sea round it, or 1
## to 3 for a moon. Everywhere out beyond the island's sea that is not a
## moon counts as the island's.
static func realm_at(x: float, z: float) -> int:
	if absf(x) < 3000.0 and absf(z) < 3000.0:
		return 0
	for r in range(1, COUNT + 1):
		var c: Vector2 = CENTER[r]
		if absf(x - c.x) < 1200.0 and absf(z - c.y) < 1200.0:
			return r
	return 0


## The region a realm's land is.
static func region_of(realm: int) -> int:
	return FIRST_REGION + realm - 1


## The realm a region is in.
static func realm_of_region(region: int) -> int:
	return region - FIRST_REGION + 1 if region >= FIRST_REGION else 0


static func centre3(realm: int) -> Vector3:
	return Vector3(CENTER[realm].x, 0.0, CENTER[realm].y)
