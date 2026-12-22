extends RefCounted
## Every item in the game, what can be crafted, and helpers for inventories.

## Materials by tier (index 0 is unused). Trees give wood, rocks give stone
## or ore, ore is smelted into bars, and the fish get bigger.
const Balance := preload("res://src/balance.gd")
const WOOD := ["", "Wood", "Hardwood", "Redwood", "Ironwood", "Elderwood"]
const ORE := ["", "Stone", "Copper Ore", "Iron Ore", "Cobalt Ore", "Star Ore"]
const BAR := ["", "", "Copper Bar", "Iron Bar", "Cobalt Bar", "Star Bar"]
const METAL := ["", "Stone", "Copper", "Iron", "Cobalt", "Star"]
const FISH := ["", "Raw Fish", "Raw Trout", "Raw Pike", "Raw Sturgeon", "Raw Deepfin"]

## What each item is and does.
##   food / water   hunger and thirst restored by eating one
##   cooks_to       what it becomes at a campfire
##   tool           "axe", "pick", "spear", or "sword"; with its tier, what it can work
##   damage / reach as a weapon (the hardest-hitting one carried is used)
##   armor          what bites and blows are multiplied by (the best one counts)
##   insulation     what cold is multiplied by (the best one counts)
##   siege          harm done to a building by one blow
##   heals          health restored by using one
##   block          what a blow caught on a raised guard is multiplied by, again
##   skinning       hides more from every body skinned
##   weight         how heavy one is, where `weight_of` cannot work it out
##   meal           a dish and its temporary effect
##   meal_seconds   and for how long
const ART_TRIGGER := {
	"full": "against an unhurt target", "wind": "during its windup",
	"third": "on the third chain hit", "second": "on the second chain hit",
	"low": "below a quarter of its health", "counter": "on a perfect dodge counter",
}
const Catalog := preload("res://src/gear_catalog.gd")
const BASE_ITEMS := {
	"Dual Daggers": {"tier": 2, "tool": "discipline", "damage": 26.0, "reach": 2.9, "tempo": 0.28, "effort": 5.0, "art": "Slipcut", "detail": "Bleed the target and evade its next strike for a moment.", "materials": {"Copper Bar": 3, "Fiber": 5}},
	"Greatsword": {"tier": 3, "tool": "discipline", "damage": 78.0, "reach": 3.9, "tempo": 0.92, "effort": 16.0, "art": "Skyfall", "detail": "Break posture with a crushing overhead cut.", "materials": {"Iron Bar": 5, "Redwood": 2}},
	"Warhammer": {"tier": 3, "tool": "discipline", "damage": 70.0, "reach": 3.6, "tempo": 0.88, "effort": 15.0, "art": "Fault Line", "detail": "Crack armor and send a shockwave through nearby beasts.", "materials": {"Iron Bar": 5, "Stone": 10, "Redwood": 2}},
	"Glaive": {"tier": 2, "tool": "discipline", "damage": 45.0, "reach": 4.7, "tempo": 0.62, "effort": 10.0, "art": "Harvest Moon", "detail": "Sweep a wide arc and stagger the pack.", "materials": {"Copper Bar": 4, "Wood": 6, "Fiber": 3}},
	"Longbow": {"tier": 3, "tool": "discipline", "damage": 52.0, "reach": 3.0, "tempo": 0.75, "effort": 10.0, "art": "Hawkeye", "detail": "Spend one arrow for a precise shot. Aim high for a critical hit.", "materials": {"Redwood": 5, "Fiber": 10, "Iron Bar": 2}},
	"Arcane Staff": {"tier": 3, "tool": "discipline", "damage": 43.0, "reach": 3.0, "tempo": 0.67, "effort": 12.0, "art": "Stormglass", "detail": "Cast fire in dry weather or chain lightning in rain and water.", "materials": {"Redwood": 4, "Glowcap": 5, "Iron Bar": 2}},
	"Chainblade": {"tier": 3, "tool": "discipline", "damage": 54.0, "reach": 3.8, "tempo": 0.62, "effort": 11.0, "art": "Undertow", "detail": "Hook a distant beast and reel it into striking range.", "materials": {"Iron Bar": 4, "Fiber": 6, "Copper Bar": 2}},
	"Flintwake Sword": {"tier": 2, "tool": "sword", "damage": Balance.FLINTWAKE_DAMAGE, "reach": 3.5},
	"Tidecall Spear": {"tier": 3, "tool": "spear", "damage": Balance.TIDECALL_DAMAGE, "reach": Balance.SPEAR_REACH},
	"Bramble Jam": {"tier": 1, "food": 24.0, "weight": 0.3, "meal": "bramble", "meal_seconds": 240.0},
	"Delver Chowder": {"tier": 2, "food": 52.0, "water": 18.0, "weight": 0.8, "meal": "delver", "meal_seconds": 360.0},
	"Moonlace Tea": {"tier": 5, "food": 12.0, "water": 45.0, "weight": 0.4, "meal": "moonlace", "meal_seconds": 480.0},
	"Wood": {"tier": 1}, "Hardwood": {"tier": 2}, "Redwood": {"tier": 3}, "Ironwood": {"tier": 4}, "Elderwood": {"tier": 5},
	"Stone": {"tier": 1, "weight": 1.5}, "Copper Ore": {"tier": 2}, "Iron Ore": {"tier": 3}, "Cobalt Ore": {"tier": 4}, "Star Ore": {"tier": 5},
	"Copper Bar": {"tier": 2}, "Iron Bar": {"tier": 3}, "Cobalt Bar": {"tier": 4}, "Star Bar": {"tier": 5},
	"Coins": {"tier": 1, "weight": 0.0},
	"Fiber": {"tier": 1, "weight": 0.2},
	"Hide": {"tier": 1, "weight": 1.0},
	"Berries": {"tier": 1, "food": 12.0, "water": 3.0, "weight": 0.1},
	"Raw Meat": {"tier": 1, "cooks_to": "Cooked Meat"},
	"Cooked Meat": {"tier": 1, "food": 40.0},
	"Raw Fish": {"tier": 1, "cooks_to": "Cooked Fish"},
	"Raw Trout": {"tier": 2, "cooks_to": "Cooked Trout"},
	"Raw Pike": {"tier": 3, "cooks_to": "Cooked Pike"},
	"Raw Sturgeon": {"tier": 4, "cooks_to": "Cooked Sturgeon"},
	"Raw Deepfin": {"tier": 5, "cooks_to": "Cooked Deepfin"},
	"Cooked Fish": {"tier": 1, "food": 30.0},
	"Cooked Trout": {"tier": 2, "food": 38.0},
	"Cooked Pike": {"tier": 3, "food": 48.0},
	"Cooked Sturgeon": {"tier": 4, "food": 60.0},
	"Cooked Deepfin": {"tier": 5, "food": 75.0},
	"Stone Axe": {"tier": 1, "tool": "axe", "damage": 18.0, "reach": 3.5},
	"Copper Axe": {"tier": 2, "tool": "axe", "damage": 24.0, "reach": 3.5},
	"Iron Axe": {"tier": 3, "tool": "axe", "damage": 30.0, "reach": 3.5},
	"Cobalt Axe": {"tier": 4, "tool": "axe", "damage": 38.0, "reach": 3.5},
	"Star Axe": {"tier": 5, "tool": "axe", "damage": 48.0, "reach": 3.5},
	"Stone Pickaxe": {"tier": 1, "tool": "pick"},
	"Copper Pickaxe": {"tier": 2, "tool": "pick"},
	"Iron Pickaxe": {"tier": 3, "tool": "pick"},
	"Cobalt Pickaxe": {"tier": 4, "tool": "pick"},
	"Star Pickaxe": {"tier": 5, "tool": "pick"},
	"Spear": {"tier": 1, "tool": "spear", "damage": 34.0, "reach": Balance.SPEAR_REACH},
	"Copper Spear": {"tier": 2, "tool": "spear", "damage": 44.0, "reach": Balance.SPEAR_REACH},
	"Iron Spear": {"tier": 3, "tool": "spear", "damage": 56.0, "reach": Balance.SPEAR_REACH},
	"Cobalt Spear": {"tier": 4, "tool": "spear", "damage": 70.0, "reach": Balance.SPEAR_REACH},
	"Star Spear": {"tier": 5, "tool": "spear", "damage": 88.0, "reach": Balance.SPEAR_REACH},
	"Fishing Rod": {"tier": 1, "weight": 1.0, "rod": true},
	"Copper Rod": {"tier": 2, "weight": 1.0, "rod": true},
	"Iron Rod": {"tier": 3, "weight": 1.0, "rod": true},
	"Cobalt Rod": {"tier": 4, "weight": 1.0, "rod": true},
	"Star Rod": {"tier": 5, "weight": 1.0, "rod": true},
	"Hide Armor": {"tier": 1, "armor": 0.6, "insulation": 0.5, "weight": 4.0},
	"Copper Armor": {"tier": 2, "armor": 0.5, "insulation": 0.8, "weight": 8.0},
	"Iron Armor": {"tier": 3, "armor": 0.42, "insulation": 0.8, "weight": 9.0},
	"Cobalt Armor": {"tier": 4, "armor": 0.34, "insulation": 0.8, "weight": 10.0},
	"Star Armor": {"tier": 5, "armor": 0.26, "insulation": 0.8, "weight": 10.0},
	"Bow": {"tier": 1, "weight": 2.0},
	"Raft": {"tier": 1, "weight": 10.0, "value": 20},
	"Arrow": {"tier": 1, "weight": 0.1},
	"Battering Ram": {"tier": 2, "weight": 45.0, "value": 60},
	"Bandage": {"tier": 1, "heals": 35.0, "weight": 0.2},
	"Leather": {"tier": 2, "weight": 0.5},
	"Leather Armor": {"tier": 1, "armor": 0.55, "insulation": 0.5, "weight": 3.0},
	"Leather Pack": {"tier": 1, "weight": 1.0},
	"Copper Sword": {"tier": 2, "tool": "sword", "damage": 52.0, "reach": 3.5},
	"Iron Sword": {"tier": 3, "tool": "sword", "damage": 66.0, "reach": 3.5},
	"Cobalt Sword": {"tier": 4, "tool": "sword", "damage": 82.0, "reach": 3.5},
	"Star Sword": {"tier": 5, "tool": "sword", "damage": 104.0, "reach": 3.5},
	"Knife": {"tier": 1, "skinning": 1, "weight": 0.5},
	"Wooden Shield": {"tier": 1, "block": 0.5, "weight": 4.0},
	"Fur Coat": {"tier": 1, "insulation": 0.3, "weight": 3.0},
	"Torch": {"tier": 1, "weight": 1.0},
	"Waterskin": {"tier": 1, "weight": 0.5},
	"Full Waterskin": {"tier": 1, "drink": 60.0, "weight": 1.5},
	"Stew": {"tier": 1, "food": 70.0, "water": 20.0, "weight": 1.0, "meal": "warm", "meal_seconds": 300.0},
	"Fish Broth": {"tier": 1, "food": 45.0, "water": 35.0, "weight": 1.0, "meal": "warm", "meal_seconds": 200.0},
	"Baked Squash": {"tier": 1, "food": 50.0, "water": 10.0, "weight": 1.0, "meal": "stamina", "meal_seconds": 300.0},
	"Hearty Roast": {"tier": 1, "food": 80.0, "weight": 1.5, "meal": "stamina", "meal_seconds": 300.0},
	"Dried Meat": {"tier": 1, "food": 30.0, "weight": 0.2},
	"Dried Fish": {"tier": 1, "food": 22.0, "weight": 0.2},
	"Salve": {"tier": 1, "heals": 70.0, "weight": 0.3},
	"Seeds": {"tier": 1, "weight": 0.05},
	"Squash": {"tier": 1, "food": 35.0, "water": 10.0, "weight": 1.0},
	# What grows or lies in one region only, and what is made of it.
	"Mushrooms": {"tier": 2, "food": 14.0, "water": 2.0, "weight": 0.1, "value": 5},
	"Fireroot": {"tier": 3, "food": 6.0, "weight": 0.1, "value": 12},
	"Moorflax": {"tier": 4, "weight": 0.1, "value": 30},
	"Frostbloom": {"tier": 5, "weight": 0.1, "value": 80},
	"Flint": {"tier": 2, "weight": 1.0, "value": 3},
	"Salt": {"tier": 3, "weight": 0.5, "value": 8},
	"Coal": {"tier": 4, "weight": 1.0, "value": 20},
	"Mushroom Soup": {"tier": 2, "food": 55.0, "water": 25.0, "weight": 1.0, "meal": "stamina", "meal_seconds": 480.0, "value": 20},
	"Fireroot Stew": {"tier": 3, "food": 75.0, "water": 15.0, "weight": 1.0, "meal": "warm", "meal_seconds": 600.0, "value": 40},
	"Bloom Tea": {"tier": 5, "food": 10.0, "water": 60.0, "weight": 0.5, "meal": "stamina", "meal_seconds": 600.0, "value": 180},
	"Salted Meat": {"tier": 3, "food": 45.0, "weight": 0.2, "value": 8},
	"Poultice": {"tier": 4, "heals": 100.0, "weight": 0.3, "value": 70},
	# Rare finds: never made, only found. A relic helps for as long as it
	# is carried; a pearl or a gem is only worth a great deal.
	"Old Compass": {"tier": 1, "weight": 0.3, "value": 150, "relic": "The map uncovers twice as far round you."},
	"Quiet Charm": {"tier": 2, "weight": 0.2, "value": 250, "relic": "Animals notice you from a third less far."},
	"Ember Stone": {"tier": 3, "weight": 0.5, "value": 400, "relic": "Falling rain and snow do not chill you."},
	"Lodestone": {"tier": 4, "weight": 1.0, "value": 600, "relic": "One more from every rock you mine."},
	"Star Shard": {"tier": 5, "weight": 0.2, "value": 900, "relic": "Your breath lasts longer and comes back faster."},
	"Pearl": {"tier": 2, "weight": 0.1, "value": 60}, "Uncut Gem": {"tier": 3, "weight": 0.2, "value": 140},
	# What the great beasts leave, and what is made of it.
	"Great Tusk": {"tier": 2, "weight": 3.0}, "Red Pelt": {"tier": 3, "weight": 4.0},
	"Great Horn": {"tier": 4, "weight": 3.0}, "Pale Fang": {"tier": 5, "weight": 1.0},
	"Tusk Knife": {"tier": 2, "skinning": 3, "weight": 0.5},
	"Red Mantle": {"tier": 3, "insulation": 0.15, "weight": 3.0},
	"Horn Shield": {"tier": 4, "block": 0.3, "weight": 4.0},
	"Fang Spear": {"tier": 5, "tool": "spear", "damage": 110.0, "reach": Balance.SPEAR_REACH},
	# What is found on the moons beyond the island (see realms.gd), and
	# what a star skiff burns to fly there.
	"Emberglass": {"tier": 4, "weight": 0.5, "value": 45},
	"Lumen Crystal": {"tier": 5, "weight": 0.3, "value": 70},
	"Aurorite": {"tier": 5, "weight": 0.4, "value": 110},
	"Cinderbloom": {"tier": 4, "weight": 0.1, "value": 30},
	"Glowcap": {"tier": 4, "food": 18.0, "water": 6.0, "weight": 0.1, "value": 35},
	"Rimeberry": {"tier": 5, "food": 10.0, "water": 18.0, "weight": 0.1, "value": 50},
	"Starfuel": {"tier": 5, "weight": 0.5, "value": 60},
	"Choir Sword": {"tier": 4, "tool": "sword", "damage": 88.0, "reach": 3.5},
	"Cinder Spear": {"tier": 5, "tool": "spear", "damage": 109.0, "reach": 4.8},
	"Aurorite Sword": {"tier": 5, "tool": "sword", "damage": 124.0, "reach": 3.5},
	# Found only on the rarest mini planets (see realms.gd).
	"Starheart": {"tier": 5, "weight": 0.3, "value": 160},
}
## Fighting with nothing in hand.
const FISTS := Balance.FISTS
## Carrying more than this, without a pack, slows you to a trudge.
## The relic found in each region's strongboxes, and everything only found.
const RELIC := ["", "Old Compass", "Quiet Charm", "Ember Stone", "Lodestone", "Star Shard"]
const FOUND_ONLY := ["Old Compass", "Quiet Charm", "Ember Stone", "Lodestone", "Star Shard", "Pearl", "Uncut Gem"]
## What the town pays for one piece of wood, stone, or ore of each tier.
const TIER_VALUE := Balance.TIER_VALUE
## How many swings, by tier, before a tool breaks.
const TOOL_USES := Balance.TOOL_USES

## What can be crafted. `station` is a building that must be close by, and
## `tier` sets the Crafting level needed and the experience earned.
static var ITEMS: Dictionary = Catalog.build(BASE_ITEMS)
static var RECIPES: Array = _recipes()


static func _recipes() -> Array:
	var list: Array = [
		{"item": "Stone Axe", "cost": {"Wood": 3, "Stone": 2, "Fiber": 2}, "once": true, "info": "Twice the wood per swing. Slow in a fight, but wears down a raised guard"},
		{"item": "Stone Pickaxe", "cost": {"Wood": 3, "Stone": 3, "Fiber": 2}, "once": true, "info": "Twice the stone per swing"},
		{"item": "Spear", "cost": {"Wood": 4, "Stone": 1, "Fiber": 2}, "once": true, "info": "Long reach, and Q throws it; slower than a sword"},
		{"item": "Fishing Rod", "cost": {"Wood": 3, "Fiber": 3}, "once": true, "info": "Aim at open water and press E to cast. Holds only the plainest fish"},
		{"item": "Hide Armor", "cost": {"Hide": 4, "Fiber": 4}, "once": true, "info": "Bites hurt 40% less, and you lose warmth half as fast"},
		{"item": "Bandage", "cost": {"Fiber": 3}, "once": false, "info": "Press H to heal"},
		{"item": "Bow", "cost": {"Wood": 4, "Fiber": 6}, "once": true, "info": "Press Q to loose an arrow. It drops as it flies, so aim high at a far mark"},
		{"item": "Arrow", "cost": {"Wood": 1, "Stone": 1, "Fiber": 1}, "once": false, "makes": 5, "boost": ["Flint", 10], "info": "Makes five, or ten with a flint carried, which is used up"},
	]
	for recipe in list:
		recipe["tier"] = 1
		recipe["station"] = ""
	for tier in range(2, 6):
		var metal: String = METAL[tier]
		var bar: String = BAR[tier]
		var wood: String = WOOD[tier]
		list.append({"item": bar, "cost": {ORE[tier]: 2, "Wood": 1}, "once": false, "tier": tier, "station": "furnace", "boost": ["Coal", 2], "info": "Smelted from ore. With coal carried, one lump is burned and two bars come out"})
		list.append({"item": metal + " Axe", "cost": {bar: 2, wood: 2, "Fiber": 2}, "once": true, "tier": tier, "station": "workbench", "info": "Twice the %s and below per swing. Wears down a guard, and breaks buildings in a war" % wood.to_lower()})
		list.append({"item": metal + " Pickaxe", "cost": {bar: 3, wood: 2, "Fiber": 2}, "once": true, "tier": tier, "station": "workbench", "info": "Twice the %s and below per swing" % ORE[tier].to_lower()})
		list.append({"item": metal + " Armor", "cost": {bar: 6, "Hide": 2}, "once": true, "tier": tier, "station": "workbench", "info": "Bites and blows hurt %d%% less" % roundi((1.0 - ITEMS[metal + " Armor"]["armor"]) * 100.0)})
		list.append({"item": metal + " Rod", "cost": {bar: 1, wood: 3, "Fiber": 3}, "once": true, "tier": tier, "station": "workbench", "info": "Holds %s and lesser fish, and lasts longer" % FISH[tier].trim_prefix("Raw ").to_lower()})
		list.append({"item": metal + " Spear", "cost": {bar: 2, wood: 3, "Fiber": 2}, "once": true, "tier": tier, "station": "workbench", "info": "Hits for %d at long reach; Q throws it" % int(ITEMS[metal + " Spear"]["damage"])})
		list.append({"item": metal + " Sword", "cost": {bar: 4, wood: 1, "Leather": 1}, "once": true, "tier": tier, "station": "workbench", "info": "Hits for %d and swings fastest, but has no more reach than an axe" % int(ITEMS[metal + " Sword"]["damage"])})
	# Leather work: its experience goes to Skinning, not Crafting.
	list.append({"item": "Leather", "cost": {"Hide": 2}, "once": false, "tier": 1, "station": "rack", "skill": "Skinning", "xp": 15.0, "info": "Tanned from hides at a tanning rack"})
	list.append({"item": "Leather Armor", "cost": {"Leather": 5, "Fiber": 4}, "once": true, "tier": 1, "station": "", "skill": "Skinning", "info": "Bites hurt 45% less; as warm as hide, and lighter"})
	list.append({"item": "Fur Coat", "cost": {"Hide": 6, "Leather": 2, "Fiber": 4}, "once": true, "tier": 1, "station": "", "skill": "Skinning", "info": "You lose warmth 70% slower. Worn over any armor"})
	list.append({"item": "Waterskin", "cost": {"Leather": 2, "Fiber": 2}, "once": false, "tier": 1, "station": "", "skill": "Skinning", "info": "Fills when you drink at water. Press E to drink from it anywhere"})
	list.append({"item": "Wooden Shield", "cost": {"Wood": 8, "Leather": 2, "Fiber": 4}, "once": true, "tier": 1, "station": "", "info": "A raised guard stops 85% of a blow instead of 70%"})
	list.append({"item": "Knife", "cost": {"Wood": 1, "Stone": 2, "Fiber": 1}, "once": true, "tier": 1, "station": "", "info": "One more hide from every body you skin"})
	list.append({"item": "Torch", "cost": {"Wood": 2, "Fiber": 2}, "once": true, "tier": 1, "station": "", "info": "Turn the mouse wheel to hold it. It lights the night and keeps wolves off, and burns for ten minutes"})
	list.append({"item": "Salve", "cost": {"Berries": 3, "Fiber": 2}, "once": false, "tier": 1, "station": "", "info": "Press H to heal. Twice as good as a bandage"})
	list.append({"item": "Stew", "cost": {"Cooked Meat": 1, "Berries": 3}, "once": false, "tier": 1, "station": "campfire", "skill": "Cooking", "xp": 10.0, "info": "Cooked at a campfire. Filling, quenches thirst, and for five minutes the cold bites half as hard"})
	list.append({"item": "Fish Broth", "cost": {"Cooked Fish": 1, "Berries": 2}, "once": false, "tier": 1, "station": "campfire", "skill": "Cooking", "xp": 10.0, "info": "Cooked at a campfire. Quenches thirst, and the cold bites half as hard for a while, though not as long as after stew"})
	list.append({"item": "Baked Squash", "cost": {"Squash": 1, "Berries": 2}, "once": false, "tier": 1, "station": "campfire", "skill": "Cooking", "xp": 10.0, "info": "Cooked at a campfire. For five minutes your breath comes back half as fast again and a sprint costs less"})
	list.append({"item": "Hearty Roast", "cost": {"Cooked Meat": 2, "Squash": 1}, "once": false, "tier": 1, "station": "campfire", "skill": "Cooking", "xp": 16.0, "info": "Cooked at a campfire. For five minutes your breath returns faster and sprinting costs less"})
	list.append({"item": "Dried Fish", "cost": {"Raw Fish": 1}, "once": false, "tier": 1, "station": "rack", "skill": "Cooking", "xp": 6.0, "info": "Dried on a tanning rack. Light food for a journey"})
	list.append({"item": "Dried Meat", "cost": {"Raw Meat": 1}, "once": false, "tier": 1, "station": "rack", "skill": "Cooking", "xp": 6.0, "info": "Dried on a tanning rack. Light food for a journey"})
	list.append({"item": "Salted Meat", "cost": {"Raw Meat": 1, "Salt": 1}, "once": false, "makes": 2, "tier": 1, "station": "", "skill": "Cooking", "xp": 8.0, "info": "Makes two. Light, and more filling than cooked meat. Salt lies only in the Red Hills"})
	list.append({"item": "Mushroom Soup", "cost": {"Mushrooms": 3, "Berries": 1}, "once": false, "tier": 1, "station": "campfire", "skill": "Cooking", "xp": 12.0, "info": "Cooked at a campfire. For eight minutes your breath comes back faster. Mushrooms grow only in the Deepwood"})
	list.append({"item": "Fireroot Stew", "cost": {"Cooked Meat": 1, "Fireroot": 2}, "once": false, "tier": 1, "station": "campfire", "skill": "Cooking", "xp": 14.0, "info": "Cooked at a campfire. For ten minutes the cold bites half as hard. Fireroot grows only in the Red Hills"})
	list.append({"item": "Bloom Tea", "cost": {"Frostbloom": 2, "Berries": 2}, "once": false, "tier": 1, "station": "campfire", "skill": "Cooking", "xp": 16.0, "info": "Brewed at a campfire. For ten minutes your breath returns faster and sprinting costs less. Frostbloom grows only in the Starfall Peaks"})
	list.append({"item": "Poultice", "cost": {"Moorflax": 2, "Berries": 2}, "once": false, "tier": 1, "station": "", "info": "Press H to heal. Mends 100, more than a salve. Moorflax grows only on the Ironmoor"})
	list.append({"item": "Raft", "cost": {"Wood": 24, "Fiber": 12}, "once": true, "tier": 1, "station": "workbench", "info": "Carry it into deep water and you ride it: faster than a run with any load, dry, and fish bite sooner. Heavy on land"})
	list.append({"item": "Tusk Knife", "cost": {"Great Tusk": 1, "Hardwood": 2, "Leather": 1}, "once": true, "tier": 2, "station": "", "info": "Three more hides from every body you skin. Made from the tusk of Old Tusk"})
	list.append({"item": "Red Mantle", "cost": {"Red Pelt": 1, "Leather": 4, "Fiber": 6}, "once": true, "tier": 3, "station": "", "info": "You lose warmth 85% slower. Worn over any armor. Made from the pelt of the Red Mother"})
	list.append({"item": "Horn Shield", "cost": {"Great Horn": 1, "Ironwood": 6, "Leather": 3}, "once": true, "tier": 4, "station": "", "info": "A raised guard stops 91% of a blow. Made from the horn of Grey Horn"})
	list.append({"item": "Fang Spear", "cost": {"Pale Fang": 1, "Elderwood": 3, "Star Bar": 1}, "once": true, "tier": 5, "station": "workbench", "info": "Hits for 110 at long reach; Q throws it. Made from the fang of the Pale Hunter"})
	# For the star skiff, and from the moons it reaches.
	list.append({"item": "Starfuel", "cost": {"Star Ore": 1, "Coal": 2}, "once": false, "makes": 2, "tier": 5, "station": "furnace", "info": "Makes two. A star skiff burns it to fly to the moons: 2 to the Ember Moon, 3 to the Glimmer Moon, 4 to the Rime Moon, 1 to a mini planet of your own. The way home costs none"})
	list.append({"item": "Starfuel", "cost": {"Emberglass": 1, "Cinderbloom": 2}, "once": false, "makes": 3, "tier": 4, "station": "furnace", "info": "Makes three, from what is found on the Ember Moon, so a skiff can be fuelled away from home"})
	list.append({"item": "Starfuel", "cost": {"Starheart": 1, "Coal": 1}, "once": false, "makes": 5, "tier": 5, "station": "furnace", "info": "Makes five, from a heart of a fallen star. Starheart is found only on Rare, Epic and Legendary mini planets"})
	list.append({"item": "Aurorite Sword", "cost": {"Aurorite": 6, "Star Bar": 2, "Leather": 1}, "once": true, "tier": 5, "station": "workbench", "info": "Hits for 124, harder than any blade of the island. Aurorite is found only on the Rime Moon"})
	# Keep old recipe positions stable for saved shortcuts and test fixtures.
	list.append({"item": "Flintwake Sword", "cost": {"Flint": 3, "Copper Bar": 2, "Hardwood": 1}, "once": true, "tier": 2, "station": "workbench", "info": "A chipped edge for the first strike."})
	list.append({"item": "Tidecall Spear", "cost": {"Salt": 3, "Iron Bar": 2, "Redwood": 2}, "once": true, "tier": 3, "station": "workbench", "info": "Q throws it. Time your thrust as a beast draws back."})
	list.append({"item": "Bramble Jam", "cost": {"Berries": 4, "Squash": 1}, "once": false, "tier": 1, "station": "campfire", "skill": "Cooking", "xp": 10.0, "info": "For four minutes the last pick of each bush gives an extra seed."})
	list.append({"item": "Delver Chowder", "cost": {"Cooked Trout": 1, "Mushrooms": 2, "Salt": 1}, "once": false, "tier": 1, "station": "campfire", "skill": "Cooking", "xp": 14.0, "info": "For six minutes the last swing on a tree or rock yields two extra pieces."})
	list.append({"item": "Moonlace Tea", "cost": {"Glowcap": 1, "Rimeberry": 2}, "once": false, "tier": 1, "station": "campfire", "skill": "Cooking", "xp": 16.0, "info": "For eight minutes melee finishers against wildlife restore ten stamina."})
	for recipe in list:
		if Balance.ARTS.has(recipe["item"]):
			recipe["info"] += " " + art_words(recipe["item"])
	# Append so existing recipe numbers stay stable.
	for item in ITEMS:
		var info: Dictionary = ITEMS[item]
		if info.has("origin"):
			continue
		if info.has("set"):
			list.append({"item": item, "cost": info.materials, "once": true, "tier": info.tier, "station": "workbench", "info": "Wear four matching pieces for the set bonus. Higher Crafting improves quality."})
		elif info.has("art"):
			list.append({"item": item, "cost": info.materials, "once": true, "tier": info.tier, "station": "workbench", "info": "Weapon art • %s. %s" % [info.art, info.detail]})
	for charm in Catalog.CHARMS:
		var info: Dictionary = ITEMS[charm]
		list.append({"item": charm, "cost": info.materials, "once": true, "tier": info.tier, "station": "workbench", "info": info.detail})
	return list


static func original(item: String) -> String:
	return ITEMS.get(item, {}).get("origin", item)


static func discipline(item: String) -> String:
	return ITEMS.get(item, {}).get("class", original(item))


static func art_words(item: String) -> String:
	var art: Array = Balance.ARTS[item]
	return "%s grants +%d%% base melee damage %s (wildlife)." % [art[0], roundi(art[2] * 100.0), ART_TRIGGER[art[1]]]


## Show uses even for raw materials with no recipe of their own.
static func uses(item: String) -> String:
	var products := PackedStringArray()
	for recipe in RECIPES:
		if recipe["cost"].has(item) or (recipe.has("boost") and recipe["boost"][0] == item):
			if not products.has(recipe["item"]):
				products.append(recipe["item"])
	if products.size() > 3:
		return "Used for %s and %d more." % [", ".join(products.slice(0, 3)), products.size() - 3]
	return "" if products.is_empty() else "Used for %s." % ", ".join(products)


static func cost_text(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for item in cost:
		parts.append("%d %s" % [cost[item], item])
	return ", ".join(parts)


static func can_afford(inventory: Dictionary, cost: Dictionary) -> bool:
	for item in cost:
		if int(inventory.get(item, 0)) < int(cost[item]):
			return false
	return true


static func pay(inventory: Dictionary, cost: Dictionary) -> void:
	for item in cost:
		inventory[item] = int(inventory.get(item, 0)) - int(cost[item])


static func has(inventory: Dictionary, item: String) -> bool:
	return int(inventory.get(item, 0)) > 0


## The hardest-hitting weapon carried, as its entry in ITEMS (or FISTS).
static func weapon(inventory: Dictionary) -> Dictionary:
	var best: Dictionary = FISTS
	for item in inventory:
		var info: Dictionary = ITEMS.get(item, {})
		if has(inventory, item) and not info.has("art") and info.get("damage", 0.0) > best["damage"]:
			best = info
	return best


## Everything carried that can be held in the hand, in a steady order:
## swords, spears, axes, pickaxes, each from the best down, then the bow and
## the torch.
static func _hand_order() -> Array:
	var out: Array = []
	for kind in ["sword", "spear", "axe", "pick", "discipline"]:
		for tier in range(5, 0, -1):
			for item in ITEMS:
				if ITEMS[item].get("tool", "") == kind and ITEMS[item]["tier"] == tier:
					out.append(item)
	return out + ["Bow", "Torch"]


# Stable order for the wheel and hotbar, computed once for the entire catalog.
static var HAND_ORDER := _hand_order()


static func holdable(inventory: Dictionary) -> Array:
	var out: Array = []
	for item in HAND_ORDER:
		if has(inventory, item):
			out.append(item)
	return out


## What a blow is struck with: the thing held if the player has chosen one,
## otherwise the hardest-hitting thing carried. "" means bare hands, which
## is also all that a pickaxe or a bow is worth in a fight.
static func striking(inventory: Dictionary, held: String) -> String:
	if held == "" or not has(inventory, held):
		return weapon_name(inventory)
	return held if ITEMS[held].has("damage") else ""


static func striking_info(inventory: Dictionary, held: String) -> Dictionary:
	var item: String = striking(inventory, held)
	return FISTS if item == "" else ITEMS[item]


## Seconds between blows with a weapon, given its entry in ITEMS (or FISTS).
static func swing_seconds(info: Dictionary) -> float:
	if info.has("tempo"):
		return info.tempo
	return Balance.WEAPON_SWING.get(info.get("tool", ""), Balance.SWING_INTERVAL)


## Seconds a blow with it at another player is drawn back before it lands.
static func windup_seconds(info: Dictionary) -> float:
	return Balance.WEAPON_WINDUP.get(info.get("tool", ""), Balance.WINDUP)


## The breath one blow with it takes.
static func swing_stamina(info: Dictionary) -> float:
	if info.has("effort"):
		return info.effort
	return Balance.WEAPON_STAMINA.get(info.get("tool", ""), Balance.SWING_STAMINA)


## The best tool of a kind carried ("axe", "pick", or "spear"), or "".
static func best_tool(inventory: Dictionary, kind: String) -> String:
	var best := ""
	for item in inventory:
		var info: Dictionary = ITEMS.get(item, {})
		if has(inventory, item) and info.get("tool", "") == kind:
			if best == "" or info["tier"] > ITEMS[best]["tier"]:
				best = item
	return best


## The tier of the best tool of a kind carried, or 0 with none.
static func tool_tier(inventory: Dictionary, kind: String) -> int:
	var best: String = best_tool(inventory, kind)
	return 0 if best == "" else ITEMS[best]["tier"]


## The most filling plain food carried that can be eaten as it is, or "".
## A dish is kept for when it is wanted: it is picked only when nothing
## plain is left.
static func best_food(inventory: Dictionary) -> String:
	var best := ""
	var most := 0.0
	for item in inventory:
		var info: Dictionary = ITEMS.get(item, {})
		var filling: float = info.get("food", 0.0) - (1000.0 if info.has("meal") else 0.0)
		if has(inventory, item) and info.has("food") and (best == "" or filling > most):
			most = filling
			best = item
	return best


## What a dish does, in a few words.
static func meal_words(kind: String) -> String:
	match kind:
		"bramble":
			return "last bush pick gives +1 seed"
		"delver":
			return "last tree or rock hit gives +%d" % Balance.LAST_CUT
		"moonlace":
			return "wild finishers restore %d stamina" % Balance.MOONLACE_STAMINA
		"warm":
			return "the cold bites half as hard"
		"stamina":
			return "your breath comes back faster"
	return ""


## True if anything carried needs cooking.
static func has_raw(inventory: Dictionary) -> bool:
	for item in inventory:
		if has(inventory, item) and ITEMS.get(item, {}).has("cooks_to"):
			return true
	return false


## The best protection carried: 1 is none. `field` is "armor" or
## "insulation". Only the best piece counts; two coats are no warmer.
static func protection(inventory: Dictionary, field: String) -> float:
	var factor := 1.0
	for item in inventory:
		if has(inventory, item):
			factor = minf(factor, ITEMS.get(item, {}).get(field, 1.0))
	return factor


## What to dress a wound with: the strongest thing carried if the wound is
## bad enough to need it, otherwise the weakest. "" with nothing.
static func best_heal(inventory: Dictionary, missing: float) -> String:
	var best := ""
	for item in inventory:
		var heals: float = ITEMS.get(item, {}).get("heals", 0.0)
		if not has(inventory, item) or heals <= 0.0:
			continue
		if best == "":
			best = item
			continue
		var now: float = ITEMS[best]["heals"]
		# Prefer the smallest that covers the wound, else the biggest there is.
		if (heals >= missing and (now < missing or heals < now)) or (now < missing and heals > now):
			best = item
	return best


## The first thing carried that has this field, or "".
static func carried_with(inventory: Dictionary, field: String) -> String:
	for item in inventory:
		if has(inventory, item) and ITEMS.get(item, {}).has(field):
			return item
	return ""


## The thing carried with the lowest value of a field (or the highest), or
## "": the coat that is keeping the cold out, the shield that is raised.
static func best_with(inventory: Dictionary, field: String, lowest: bool = true) -> String:
	var best := ""
	for item in inventory:
		var info: Dictionary = ITEMS.get(item, {})
		if not has(inventory, item) or not info.has(field):
			continue
		if best == "" or (info[field] < ITEMS[best][field]) == lowest and info[field] != ITEMS[best][field]:
			best = item
	return best


## What using a thing straight from the inventory does: "Hold", "Eat",
## "Use", "Drink", or "" for something that is only carried.
static func use_word(item: String) -> String:
	var info: Dictionary = ITEMS.get(item, {})
	if info.has("tool") or item in ["Bow", "Torch"]:
		return "Hold"
	if info.has("food"):
		return "Eat"
	if info.has("heals"):
		return "Use"
	if info.has("drink"):
		return "Drink"
	return ""


## Everything carried, in a steady order for the inventory screen: what is
## held, what is worn, food, dressings, raw food, then materials.
static func sorted(inventory: Dictionary) -> Array:
	var first: Array = holdable(inventory)
	var out: Array = []
	for item in inventory:
		if has(inventory, item) and not item in first:
			out.append(item)
	var rank := func(item: String) -> int:
		var info: Dictionary = ITEMS.get(item, {})
		if use_word(item) == "Hold":
			return 0
		if max_uses(item) > 0 or item == "Arrow":
			return 1
		if info.has("food"):
			return 2
		if info.has("heals") or info.has("drink") or item == "Waterskin":
			return 3
		if info.has("cooks_to"):
			return 4
		return 5
	out.sort_custom(func(a: String, b: String) -> bool:
		var ra: int = rank.call(a)
		var rb: int = rank.call(b)
		if ra != rb:
			return ra < rb
		var ta: int = ITEMS.get(a, {}).get("tier", 1)
		var tb: int = ITEMS.get(b, {}).get("tier", 1)
		return ta > tb if ta != tb else a < b)
	return first + out


## The armor that is taking the blows: the most protective carried, or "".
static func best_armor(inventory: Dictionary) -> String:
	var best := ""
	for item in inventory:
		var info: Dictionary = ITEMS.get(item, {})
		if has(inventory, item) and info.has("armor") and (best == "" or info["armor"] < ITEMS[best]["armor"]):
			best = item
	return best


## True when breath lasts longer and comes back faster: after a dish for the
## legs, or while carrying a star shard.
static func strong_legs(inventory: Dictionary, meal: String = "") -> bool:
	return meal == "stamina" or has(inventory, "Star Shard")


## How much faster than plain breath comes back.
static func breath_back(inventory: Dictionary, meal: String = "") -> float:
	return Balance.MEAL_STAMINA_BACK if strong_legs(inventory, meal) else 1.0


## What a sprint's cost is multiplied by.
static func sprint_cost(inventory: Dictionary, meal: String = "") -> float:
	return Balance.MEAL_SPRINT if strong_legs(inventory, meal) else 1.0


## How heavy one of an item is.
static func weight_of(item: String) -> float:
	var info: Dictionary = ITEMS.get(item, {})
	if info.has("weight"):
		return info["weight"]
	if info.has("tool"):
		return 2.0 if info["tool"] == "spear" else 3.0
	if item in ORE or item in BAR:
		return 2.0
	if item in WOOD:
		return 1.0
	return 0.5


## How heavy everything in an inventory is together.
static func weight(inventory: Dictionary) -> float:
	var total := 0.0
	for item in inventory:
		total += weight_of(item) * int(inventory[item])
	return total


## How many uses a new one of these has before it breaks; 0 if it never does.
static func max_uses(item: String) -> int:
	var info: Dictionary = ITEMS.get(item, {})
	if info.has("tool"):
		return TOOL_USES[info["tier"]]
	if info.has("rod"):
		return TOOL_USES[info["tier"]] / 2
	if item == "Battering Ram":
		return 60
	if item == "Torch":
		return Balance.TORCH_SECONDS
	if item == "Bow":
		return 100
	if info.has("slot") or info.has("insulation") or info.has("block"):
		return 150
	if item == "Knife":
		return 80
	if info.has("skinning"):
		return 240
	return 0


## Tools and gear stay with you when you die; everything else is dropped.
static func kept_on_death(item: String) -> bool:
	return max_uses(item) > 0


## The name of the hardest-hitting weapon carried, or "" for fists.
static func weapon_name(inventory: Dictionary) -> String:
	var best := ""
	var most: float = FISTS["damage"]
	for item in inventory:
		var damage: float = ITEMS.get(item, {}).get("damage", 0.0)
		if has(inventory, item) and not ITEMS.get(item, {}).has("art") and damage > most:
			most = damage
			best = item
	return best


## What it costs to mend something made from this recipe: half, rounded up.
static func repair_cost(recipe: Dictionary) -> Dictionary:
	var cost := {}
	for item in recipe["cost"]:
		# Mending never asks for another trophy.
		if not item in Balance.GREAT_TROPHY:
			cost[item] = (int(recipe["cost"][item]) + 1) / 2
	return cost


## The recipe that makes something, or {} if nothing does.
static func recipe_of(item: String) -> Dictionary:
	var original: String = ITEMS.get(item, {}).get("origin", item)
	for recipe in RECIPES:
		if recipe["item"] == original:
			return recipe
	return {}


## What a town's smith asks to mend something with `left` uses in it, or 0 if
## it is not worn or is not a thing a smith can mend. The more worn, the more.
static func mend_price(item: String, left: int) -> int:
	var most: int = max_uses(item)
	if item in ["Choir Sword", "Cinder Spear"] and left < most:
		return maxi(Balance.SMITH_LEAST, ceili(60.0 * (most - left) / most))
	var recipe: Dictionary = recipe_of(item)
	if most == 0 or left >= most or recipe.is_empty() or item == "Torch":
		return 0
	var worth := 0
	for part in recipe["cost"]:
		worth += value_of(part) * int(recipe["cost"][part])
	return maxi(ceili(worth * Balance.SMITH_SHARE * (most - left) / most), Balance.SMITH_LEAST)


## True for goods that can be sold at the exchange: anything but coins and
## things that wear out.
static func tradeable(item: String) -> bool:
	return ITEMS.has(item) and item != "Coins" and max_uses(item) == 0


## Whether players can offer this to each other at the exchange. Things that
## wear out can be, but only unused ones.
static func on_exchange(item: String) -> bool:
	return ITEMS.has(item) and item != "Coins"


## The best fishing rod carried, or "".
static func best_rod(inventory: Dictionary) -> String:
	var best := ""
	for item in inventory:
		var info: Dictionary = ITEMS.get(item, {})
		if has(inventory, item) and info.has("rod") and (best == "" or info["tier"] > ITEMS[best]["tier"]):
			best = item
	return best


## What the town pays for one of these, in coins. This is the least anything
## is ever worth; players may pay each other more.
static func value_of(item: String) -> int:
	var info: Dictionary = ITEMS.get(item, {})
	if info.has("value"):
		return info["value"]
	var base: int = TIER_VALUE[info.get("tier", 1)]
	if item in BAR:
		return base * 3
	if info.has("food"):
		return maxi(int(info["food"] / 8.0), 1)
	if info.has("cooks_to"):
		return base * 2
	if item == "Hide":
		return 3
	return base
