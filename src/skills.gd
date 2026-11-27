extends RefCounted
## Skills, levels, and experience. A character's skills are a dictionary of
## skill name to total experience; everything else is worked out from that.

const Balance := preload("res://src/balance.gd")
const NAMES := ["Woodcutting", "Mining", "Foraging", "Fishing", "Hunting", "Cooking", "Crafting", "Building", "Taming", "Combat", "Skinning"]
const MAX_LEVEL := Balance.SKILL_MAX_LEVEL
const TIERS := 5
## The skill level that opens each tier of resource (index 0 is unused).
const TIER_LEVEL := Balance.TIER_LEVEL
## How much more experience a higher tier is worth.
const TIER_XP := Balance.TIER_XP
## The Crafting level needed to make things of each tier.
const CRAFT_LEVEL := Balance.CRAFT_LEVEL
const TIER_NAME := ["", "stone", "copper", "iron", "cobalt", "star metal"]
## What each skill does, shown on the skills list.
const INFO := {
	"Woodcutting": "Opens better trees at 15, 35, 55, and 75",
	"Mining": "Opens better ore at 15, 35, 55, and 75",
	"Foraging": "One more berry per bush every 20 levels",
	"Fishing": "Opens bigger fish at 15, 35, 55, and 75",
	"Hunting": "More meat from a kill at 20 and 50",
	"Cooking": "A growing chance of an extra portion",
	"Crafting": "Opens better tools at 5, 12, 25, and 40",
	"Building": "Opens windows and doors at 3, stairs at 5, stone at 8, iron doors at 12. From 10, three quarters back from taking apart",
	"Taming": "Animals need one meal fewer from 20",
	"Combat": "1% more damage per level",
	"Skinning": "Skin dead animals and tan hides; one more hide at 20 and 50",
}

## Total experience needed to reach each level; index 1 is level 1 (zero).
static var totals := PackedInt32Array()


static func _build() -> void:
	if not totals.is_empty():
		return
	totals.resize(MAX_LEVEL + 1)
	for l in range(1, MAX_LEVEL + 1):
		# Early levels come quickly; each later one costs about 10% more.
		totals[l] = roundi(500.0 * (pow(1.1, l - 1) - 1.0) + 7.5 * (l - 1) * l)


## Total experience needed to be at `lvl`.
static func xp_for(lvl: int) -> int:
	_build()
	return totals[clampi(lvl, 1, MAX_LEVEL)]


static func level(xp: int) -> int:
	_build()
	var lvl: int = 1
	while lvl < MAX_LEVEL and xp >= totals[lvl + 1]:
		lvl += 1
	return lvl


## The level a character has in a skill.
static func level_of(skills: Dictionary, skill: String) -> int:
	return level(int(skills.get(skill, 0)))


## How far through the current level, from 0 to 1.
static func progress(xp: int) -> float:
	var lvl: int = level(xp)
	if lvl >= MAX_LEVEL:
		return 1.0
	return float(xp - totals[lvl]) / float(totals[lvl + 1] - totals[lvl])


## The best tier of resource a level opens.
static func tier_for(lvl: int) -> int:
	var tier: int = 1
	while tier < TIERS and lvl >= TIER_LEVEL[tier + 1]:
		tier += 1
	return tier
