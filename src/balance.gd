extends RefCounted
## The balance sheet: every rate, price, and limit that sets how the game
## plays, in one place. Change a number here and the whole game follows.
##
## What each thing costs to make and what each item does is a table already:
## items and recipes in items.gd, building pieces in structure.gd.
##
## Every number here is a first guess that has not been tuned by play.


# --- Time and the world ------------------------------------------------------

## Real seconds for one full in-game day.
const DAY_LENGTH := 480.0
## How many of each animal live on the island: deer, boars, wolves,
## shadowcats, hares, bears, rams, elk, and snowcats, then the four great
## beasts, of which there is one each, then mossbacks, lanternstags, and
## emberdrakes.
const CREATURE_COUNTS := [260, 180, 180, 90, 120, 50, 70, 60, 30, 1, 1, 1, 1, 45, 36, 30]
## Rare finds. One strongbox in this many holds its region's relic, for a
## given character; one catch in so many has a pearl in it, and one rock
## mined with a pickaxe in so many a gem.
const RELIC_ONE_IN := 4
const PEARL_ONE_IN := 30
const GEM_ONE_IN := 80
## What the relics do: how much further the map uncovers, and how much less
## far animals notice. A star shard is as good for breath as a dish for the
## legs (MEAL_STAMINA_BACK and MEAL_SPRINT).
const COMPASS_REACH := 2.0
const CHARM_SIGHT := 0.67
## How many of each keep together: deer, rams, elk, mossbacks, and
## lanternstags in herds, wolves in packs. The rest live alone.
const GROUP_SIZE := [5, 1, 3, 1, 1, 1, 4, 4, 1, 1, 1, 1, 1, 3, 3, 1]
## How far one of a herd strays from its leader, and the leader from the
## herd's own ground.
const HERD_SPREAD := 10.0
const HERD_RANGE := 45.0
## How far a wolf goes from its pack's den by day and by night, and a bear
## from its own.
const PACK_RANGE_DAY := 35.0
const PACK_RANGE_NIGHT := 90.0
const BEAR_RANGE := 30.0
## A bear sleeps at its den by night and all winter. Asleep it notices only
## what comes this share of its usual sight, and not what moves quietly.
const BEAR_SLEEP_SIGHT := 0.35
## Tracks lie this far out from a herd's ground or a den, each pointing to
## the one before, and are noticed from this close.
const TRACK_STEPS := [25.0, 50.0, 80.0, 115.0, 150.0]
const TRACK_NEAR := 6.0
## The regions each lives in, 1 to 5; none listed means all of them.
const CREATURE_REGIONS := [[], [], [], [], [1, 2], [2, 3], [3, 4], [4, 5], [5], [2], [3], [4], [5], [1, 2], [4, 5], [3]]
## How long a dead player's bag lies there before it rots away.
const BAG_SECONDS := 300.0
## How much weight a chest holds, and a bank box.
const CHEST_LIMIT := 300.0
const BANK_LIMIT := 1000.0
## The share of a sale the exchange keeps.
const EXCHANGE_FEE := 0.05
## How many days of what things sold for the exchange remembers.
const PRICE_DAYS := 14
const MAX_OFFERS := 10
## How much colder the last two regions are than anywhere else; then the
## three moons (see realms.gd): warm ash, a mild dusk, and ice.
const REGION_COLD := [0.0, 0.0, 0.0, 0.0, 0.15, 0.4, 0.0, 0.05, 0.45]

# --- The player --------------------------------------------------------------

const DODGE_COST := 24.0
const DODGE_MS := 450
const PERFECT_MS := 180
const COUNTER_MS := 1800
const COUNTER_BONUS := 0.5
const DODGE_RECOVERY_MS := 2400
const CHAIN_MS := 1500
const FINISHER := 1.35
const FLINTWAKE_DAMAGE := 48.0
const TIDECALL_DAMAGE := 53.0
const LAST_CUT := 2
const MOONLACE_STAMINA := 10.0
# Added to the base wildlife melee multiplier, never to player damage.
const ARTS := {
	"Flintwake Sword": ["First Spark", "full", 0.45],
	"Tidecall Spear": ["High Tide", "wind", 0.55],
	"Choir Sword": ["Third Bell", "third", 0.60],
	"Cinder Spear": ["Afterburn", "second", 0.35],
	"Fang Spear": ["Winter Hunger", "low", 0.40],
	"Aurorite Sword": ["Northern Lights", "counter", 0.55],
}
const PLAYER_WALK_SPEED := 4.6
const PLAYER_SPRINT_SPEED := 7.8
## How fast a raft goes, whatever is carried on it. Swimming is about 2.5.
const RAFT_SPEED := 6.2
## A line cast from a raft waits this much of the usual time for a bite.
const RAFT_BITE := 0.6
## Fish rise in the rain: the wait for a bite is this share of the usual.
const RAIN_BITE := 0.8
const PLAYER_SNEAK_SPEED := 1.9
const JUMP_VELOCITY := 5.5
const REACH := 3.5
const SPEAR_REACH := 4.8
## Landing faster than this (about a 3.4 m drop) hurts.
const SAFE_FALL_SPEED := 11.0
const SWING_INTERVAL := 0.45
const FISH_BASE_SECONDS := 1.5
const FISH_SECONDS_PER_KEY := 0.8

# --- Farming -----------------------------------------------------------------

## Seconds a watered crop takes from seed to ripe: two days.
const CROP_SECONDS := DAY_LENGTH * 2.0
## How fast a dry crop grows beside a watered one.
const CROP_DRY := 0.4
## Seconds one watering lasts: a day.
const CROP_WET_SECONDS := DAY_LENGTH
## Seconds a plot stays wet after the rain stops.
const CROP_RAIN_WET := 120.0
## What a ripe plot gives.
const CROP_YIELD := 4
const CROP_SEEDS := 2
## A bush gives a seed at every so many pickings.
const SEED_EVERY := 3

# --- Meals -------------------------------------------------------------------

## A dish helps for a while after it is eaten, one dish at a time.
## A warming dish: what the cold is multiplied by.
const MEAL_WARM := 0.5
## A dish for the legs: how much faster breath comes back, and what a
## sprint's cost is multiplied by.
const MEAL_STAMINA_BACK := 1.5
const MEAL_SPRINT := 0.7

# --- Carrying, tools, and prices ---------------------------------------------

## Fighting with nothing in hand.
const FISTS := {"damage": 10.0, "reach": 3.5}
## What the town pays for one piece of wood, stone, or ore of each tier.
const TIER_VALUE := [0, 1, 4, 12, 35, 100]
## How many swings, by tier, before a tool breaks.
const TOOL_USES := [0, 120, 200, 320, 480, 700]

# --- Fighting ----------------------------------------------------------------

const SWING_STAMINA := 10.0
const SWING_SECONDS := 0.25
## Each kind of weapon has its own pace and its own cost in breath. Anything
## not listed here (fists, a pickaxe) goes by SWING_INTERVAL and SWING_STAMINA.
const WEAPON_SWING := {"sword": 0.35, "spear": 0.55, "axe": 0.7}
const WEAPON_STAMINA := {"sword": 8.0, "spear": 10.0, "axe": 14.0}
## A blow at another player is drawn back for this long before it lands, by
## the kind of weapon; anything else (fists, a pickaxe) takes WINDUP. It
## lands only if the one struck at is then no further off than the weapon's
## reach and WINDUP_SLACK.
const WEAPON_WINDUP := {"sword": 0.2, "spear": 0.3, "axe": 0.45}
const WINDUP := 0.25
const WINDUP_SLACK := 1.2
## How much sooner than its pace the server lets a blow through, for lag.
const SWING_SLACK := 0.2
## A thrown spear: how far it flies, how much harder it lands than a thrust,
## and how many uses the throw takes out of it.
const THROW_RANGE := 20.0
const THROW_FACTOR := 1.25
const THROW_STAMINA := 16.0
const THROW_SECONDS := 0.9
const THROW_WEAR := 3
## An axe against a raised guard: the guard lets this many times as much
## through, costs this many times the breath, and the shield wears this fast.
const AXE_GUARD_FACTOR := 2.0
const AXE_GUARD_STAMINA := 3.0
const AXE_SHIELD_WEAR := 3
const BOW_STAMINA := 14.0
const BOW_SECONDS := 0.9
const BOW_DAMAGE := 32.0
const BOW_RANGE := 45.0
## Arrows and thrown spears fly: metres a second as they leave, how fast they
## fall, and how long one may stay in the air.
const ARROW_SPEED := 60.0
const SPEAR_SPEED := 22.0
const SHOT_GRAVITY := 9.8
const SHOT_SECONDS := 4.0
const RAM_STAMINA := 20.0
const RAM_SECONDS := 1.5
## Siege engines: a ram and a catapult, each on wheels. A member takes one by
## its shafts and it rolls ahead of them as they walk.
const ENGINES_PER_LEVEL := 2
const ENGINE_SPEED := 2.2
const ENGINE_AHEAD := 2.8
## Further from it than this, whoever had the shafts has let go.
const ENGINE_LET_GO := 6.0
## An enemy's engine at or below this share of its health can be captured.
const ENGINE_CAPTURE := 0.34
## One blow of the ram, and how near its head must be to what it strikes.
const RAM_DAMAGE := 150.0
const RAM_REACH := 2.5
## A catapult: what one stone does to a building and to a player, how wide
## it lands, what a throw takes, how long winding back takes, and how near
## and far it throws.
const CATAPULT_DAMAGE := 120.0
const CATAPULT_HURT := 45.0
const CATAPULT_BURST := 3.0
const CATAPULT_STONE := 6
const CATAPULT_SECONDS := 8.0
const CATAPULT_NEAR := 20.0
const CATAPULT_FAR := 60.0
## A blocked blow does this much of its harm, and costs stamina instead.
const BLOCK_FACTOR := 0.3
## Players are tougher than their weapons were made for.
const PLAYER_FACTOR := 0.6
## A blow from a player that is not blocked staggers: for this long the one
## hit cannot strike back and moves at this share of their speed.
const STAGGER_SECONDS := 0.4
const STAGGER_SLOW := 0.4
## Days a new character cannot be attacked, unless they attack someone first.
const NEW_DAYS := 3
## Buildings can only be broken between these hours of the day.
const WAR_HOURS := [12.0, 24.0]
## The same, in a world that goes by the real clock: an evening.
const WAR_REAL_HOURS := [19.0, 22.0]

# --- Animals: deer, boar, wolf, shadowcat ------------------------------------

## A shadowcat is out only at night, and outruns a sprinting player.
## In the same order as CREATURE_COUNTS. A hare is quick and frail, a bear
## slow and strong, a ram stands its ground, an elk is a great deer, and a
## snowcat is a shadowcat of the peaks that hunts by day. A mossback is a
## great slow grazer with a garden on its back, a lanternstag a pale stag of
## the cold uplands whose antlers glow, and an emberdrake a scaled hunter of
## the Red Hills.
const CREATURE_HEALTH := [30.0, 50.0, 60.0, 70.0, 12.0, 110.0, 60.0, 80.0, 65.0, 6000.0, 8000.0, 10000.0, 13000.0, 140.0, 75.0, 95.0]
const CREATURE_WALK_SPEED := [1.6, 1.3, 2.0, 1.8, 1.5, 1.2, 1.4, 1.5, 1.8, 1.4, 1.4, 1.4, 1.6, 1.0, 1.6, 1.4]
const CREATURE_RUN_SPEED := [6.5, 5.4, 7.2, 8.4, 8.6, 6.0, 6.2, 6.8, 8.0, 5.2, 5.0, 5.6, 6.4, 5.2, 8.0, 7.6]
## How close a player must be for a deer to bolt, or a predator to attack.
## A ram's is short: it leaves alone anyone who keeps their distance.
const CREATURE_SIGHT := [7.0, 9.0, 15.0, 24.0, 11.0, 12.0, 5.0, 9.0, 18.0, 18.0, 18.0, 18.0, 18.0, 6.0, 12.0, 13.0]
const CREATURE_BITE := [0.0, 9.0, 13.0, 20.0, 0.0, 18.0, 16.0, 0.0, 18.0, 30.0, 38.0, 46.0, 55.0, 0.0, 0.0, 17.0]
const CREATURE_DROPS := [{"Raw Meat": 2, "Hide": 1}, {"Raw Meat": 3, "Hide": 1}, {"Raw Meat": 1, "Hide": 2}, {"Raw Meat": 2, "Hide": 3}, {"Raw Meat": 1, "Hide": 1}, {"Raw Meat": 5, "Hide": 3}, {"Raw Meat": 3, "Hide": 2}, {"Raw Meat": 5, "Hide": 2}, {"Raw Meat": 2, "Hide": 3}, {"Raw Meat": 12, "Hide": 8}, {"Raw Meat": 12, "Hide": 8}, {"Raw Meat": 12, "Hide": 8}, {"Raw Meat": 12, "Hide": 8}, {"Raw Meat": 6, "Hide": 3}, {"Raw Meat": 3, "Hide": 2}, {"Raw Meat": 3, "Hide": 2}]
## A shadowcat or a snowcat will not eat from a hand, so it cannot be tamed.
const FEEDS_TO_TAME := [3, 4, 3, 99, 2, 6, 4, 4, 99, 99, 99, 99, 99, 5, 5, 7]
## Experience for a kill and for a skinning, by kind.
const HUNT_XP := [25.0, 40.0, 50.0, 80.0, 10.0, 120.0, 45.0, 45.0, 80.0, 300.0, 300.0, 300.0, 300.0, 60.0, 55.0, 90.0]
const SKIN_XP := [20.0, 30.0, 35.0, 50.0, 8.0, 60.0, 30.0, 35.0, 50.0, 100.0, 100.0, 100.0, 100.0, 40.0, 35.0, 55.0]
## Seconds an animal spends eating; it neither bites nor bolts meanwhile.
const CHEW_SECONDS := 3.0
## Deer only bolt from players moving faster than this, so sneaking works.
const QUIET_SPEED := 2.5
const CREATURE_ATTACK_RANGE := 1.7
const CREATURE_ATTACK_INTERVAL := 1.3
## An animal draws back for this long before it strikes, and then only hits
## a player no further off than its reach and this much more.
const CREATURE_WINDUP := 0.45
## A bear's blow is heavier and slower to come.
const BEAR_WINDUP := 0.7
const CREATURE_STRIKE_SLACK := 0.5
## How long an animal that has been hit stands flinching.
const CREATURE_REEL := 0.25
## A tame animal told to stay fights only what comes this close to its spot.
const STAY_GUARD := 7.0
## How near one of its owner's enemies must come, in a war, for a tame
## animal that is following to go for them.
const PET_WAR_SIGHT := 9.0
## Seconds a torch burns while it is the thing in the hand.
const TORCH_SECONDS := 600
## How many times as fast a torch burns in a storm with no roof over it.
const TORCH_STORM := 2.0
const CREATURE_RESPAWN_SECONDS := 150.0
## How long a body lies before it is gone, if nobody skins it.
const BODY_SECONDS := 100.0
## Predators leave players alone this close to a campfire.
const FIRE_FEAR := 6.5

# --- The great beasts ---------------------------------------------------------

## Old Tusk, the Red Mother, Grey Horn, and the Pale Hunter: one each, in the
## Deepwood, the Red Hills, Ironmoor, and the Starfall Peaks. Their numbers
## are the last four of each list above.
##
## A blow from in front of one does only this share of its harm, and "in
## front" is anywhere within about seventy degrees of where it faces. It
## faces whoever is nearest, so one player alone is always in front.
const GREAT_FRONT := 0.25
const GREAT_FRONT_DOT := 0.3
## Health each wins back every second, even in a fight: more than one player
## of its region can take off from in front. Left alone it mends this many
## times faster.
const GREAT_MEND := [45.0, 60.0, 75.0, 95.0]
const GREAT_REST_MEND := 5.0
## It draws back this long, and then hits everyone this much beyond its reach.
const GREAT_WINDUP := 0.9
const GREAT_SWEEP := 1.1
## It follows nobody further than this from its lair.
const GREAT_LEASH := 40.0
## Seconds before one that was killed is back at its lair.
const GREAT_RESPAWN := 1800.0
## What each leaves to everyone who did at least this share of the harm.
const GREAT_SHARE := 0.05
const GREAT_TROPHY := ["Great Tusk", "Red Pelt", "Great Horn", "Pale Fang"]

# --- Gathering: tree, rock, bush ---------------------------------------------

const RESOURCE_STOCK := [4, 4, 1]
const REGROW_SECONDS := [300.0, 420.0, 45.0]
const GATHER_AMOUNT := [2, 2, 3]
## Experience for one swing at tier 1.
const GATHER_XP := [12.0, 12.0, 10.0]

# --- Skills ------------------------------------------------------------------

const SKILL_MAX_LEVEL := 99
## Building experience for each wood, stone, or other thing a piece costs,
## and the least any piece gives.
const BUILD_XP_EACH := 2.5
const BUILD_XP_LEAST := 10.0
## The share of its cost a piece gives back when taken apart, and the share
## from the Building level where a builder wastes less.
const BUILD_BACK := 0.5
const BUILD_BACK_SKILLED := 0.75
const BUILD_BACK_LEVEL := 10
## Weather: how many days it takes wood, and stone or iron, to weather as far
## as it goes; how much of a piece's strength that takes; and how weathered a
## piece must be before it can be mended.
const WEATHER_WOOD_DAYS := 20.0
const WEATHER_STONE_DAYS := 100.0
const WEATHER_MOST := 0.5
const WEATHER_MEND_FROM := 0.05
## How far round a player mending everything at once reaches.
const MEND_ALL_REACH := 12.0
## How near a sign a player must stand to report what is written on it.
const REPORT_REACH := 6.0
## How far from a town's middle others are told of somebody riding off
## with the carter, or arriving.
const CARTER_SEEN := 60.0
## How many reports of signs are remembered, the oldest dropped first.
const REPORTS_KEPT := 40
## How many words whoever runs a world can have struck out.
const FILTER_MOST := 300
## How many pieces taken apart are remembered against the next ones built:
## each of those teaches no Building.
const UNBUILT_MOST := 20
## How long a game that has connected has to say who it is and be let in.
const JOIN_SECONDS := 90.0
## A table: how close counts as eating at it, how much more food fills
## there, and how much longer a dish helps.
const TABLE_REACH := 5.0
const TABLE_FOOD := 1.25
const TABLE_MEAL := 1.25
## How many markers of their own a player can have on the map, and the most
## letters in the name of one.
const MAP_MARKS := 12
const MARK_LETTERS := 20
## The most letters a sign holds.
const SIGN_LETTERS := 24
## Talking: how far words said aloud carry, how long a line may be, how many
## lines one player may send in so many seconds, and how many others one
## player may stop hearing.
const CHAT_NEAR := 40.0
const CHAT_LETTERS := 120
const CHAT_BURST := 5
const CHAT_WINDOW := 10.0
const MUTE_MOST := 50
## How many friends a player may have, and how many may be in a party.
const FRIENDS_MOST := 50
const PARTY_MOST := 5
## Those of a party within this many metres of whoever earns experience have
## this share of it as well, in every skill but these.
const PARTY_REACH := 60.0
## Only those who have earned experience of their own within this many
## seconds have a share: standing by is not taking part.
const PARTY_IDLE_SECONDS := 300.0
const PARTY_SHARE := 0.3
const PARTY_NOT_SHARED := ["Crafting", "Cooking", "Building"]
## Jobs on a town's notice board: what the town pays over the exchange's
## price for things brought, the least it pays, the coins for a kill as a
## share of the hunting experience it gives, and how many hunts one player
## may have taken at once.
const JOB_PREMIUM := 1.5
const JOB_LEAST := 10
const JOB_BOUNTY := 0.8
const JOBS_HELD := 3
## What the smith charges to mend something worn right through, as a share of
## what its materials sell for at the stall, and the least for any mending.
const SMITH_SHARE := 1.0
const SMITH_LEAST := 3
## What the carter charges for each hundred metres, and the least fare.
const CARTER_PER_100 := 10
const CARTER_LEAST := 15
## A second bank box: the weight it adds, what it costs, for how many days,
## and how far ahead it may be paid.
const BANK_RENT_ROOM := 1000.0
const BANK_RENT_COINS := 120
const BANK_RENT_DAYS := 7
const BANK_RENT_AHEAD := 28
## How long a line stays on screen, and how many are shown at once.
const CHAT_SHOWN_SECONDS := 15.0
const CHAT_SHOWN := 8
## How many lines are kept to read back.
const CHAT_KEPT := 200
## How many lines said to the world or a civilization the server keeps for
## whoever joins next, and how many of them one player is given.
const SAID_KEPT := 40
const SAID_GIVEN := 8
## How long words said nearby stay over the speaker's head, and how many
## letters of them.
const SPOKEN_SECONDS := 5.0
const SPOKEN_LETTERS := 60
## What a place's strongbox holds in coins, for each tier of its region, and
## the Foraging experience for searching one in the first region.
const PLACE_COINS := 30
const PLACE_XP := 60.0
## How many pieces one player can have standing outside claimed land, and how
## many more each Building level after the first allows.
const WILD_PIECES := 60
const WILD_PIECES_PER_LEVEL := 2
## The skill level that opens each tier of resource (index 0 is unused).
const TIER_LEVEL := [1, 1, 15, 35, 55, 75]
## How much more experience a higher tier is worth.
const TIER_XP := [0.0, 1.0, 2.5, 6.0, 14.0, 32.0]
## The Crafting level needed to make things of each tier.
const CRAFT_LEVEL := [1, 1, 5, 12, 25, 40]

# --- Civilizations and war ---------------------------------------------------

## Points needed for each level; points come from what members give.
const CIV_LEVEL_POINTS := [0, 0, 300, 1200, 4000, 12000]
const CIV_MAX_LEVEL := 5
const OUTPOST_RADIUS := 22.0
const MAX_HALL_RADIUS := 60.0
## Upkeep is taken from the treasury every this many days.
const UPKEEP_DAYS := 6
## The same, in a world that goes by the real clock.
const UPKEEP_REAL_DAYS := 7
## Missed payments before the land is no longer protected, and before the
## civilization is gone.
const LAPSE_AFTER := 2
const FADE_AFTER := 6
## Declaring war costs this from the treasury, and fighting begins this many
## hours later.
const WAR_COST := 100
## An invitation to join a civilization lasts this many hours.
const INVITE_HOURS := 72.0
## What an officer may take from the treasury in a day, and what the leader
## may: neither can take what the next upkeep needs.
const OFFICER_DRAW := 50
const LEADER_DRAW := 500
## How long somebody killed takes to fall, and how long the body is seen
## lying there before it is gone.
const FALL_SECONDS := 0.55
const FALLEN_SECONDS := 8.0
## How much of the island's history is kept, and how much of it is sent to
## a game to read.
const ANNALS_KEPT := 300
const ANNALS_SHOWN := 60
## How many takings from its treasury a civilization remembers.
const LEDGER_KEPT := 12
## How many fallen civilizations the roll of them keeps.
const FALLEN_KEPT := 40
## Works raised together. A civilization may have this many sites unfinished
## at once, and this many ramparts and gates for each of its levels; a great
## forge needs this level, and there is one.
const WORK_SITES_MOST := 3
const RAMPARTS_PER_LEVEL := 12
const GATES_PER_LEVEL := 2
const FORGE_LEVEL := 2
## How many bars the people of a great forge smelt at it from one lot of ore.
const FORGE_BARS := 2
## How far from a great forge it serves as a furnace and a workbench.
const FORGE_REACH := 6.0
const WAR_NOTICE_HOURS := 24.0
## A town this young cannot have war declared on it.
const NEW_TOWN_DAYS := 3
## After a surrender the two cannot go to war again for this long.
const TRUCE_DAYS := 3
const SURRENDER_SHARE := 0.3
const CONQUER_SHARE := 0.5

# --- Hunger, thirst, stamina, and health -------------------------------------

## Lost each second, out of 100. A full belly lasts about 17 minutes of
## walking and a full drink about 12, a day and a half of game time, so that
## a trip across the island is not spent eating. (They were 0.2 and 0.28,
## which emptied the thirst bar in six minutes.)
const HUNGER_PER_SECOND := 0.1
const THIRST_PER_SECOND := 0.14
## How many times faster both go while running.
const RUNNING_EFFORT := 2.2
## Stamina spent each second of sprinting, and won back each second of rest.
const SPRINT_STAMINA := 18.0
const STAMINA_BACK := 12.0
## Health lost each second with nothing to eat or drink, or frozen through.
const STARVING_DAMAGE := 2.0
const FREEZING_DAMAGE := 1.5
## Health mends this fast while hunger and thirst are over the first number
## and warmth is over the second.
const HEALING := 1.0
const HEALING_NEEDS_FOOD := 40.0
const HEALING_NEEDS_WARMTH := 20.0
## Health lost for each metre a second of a landing harder than is safe.
const FALL_DAMAGE := 6.0

# --- Cold and warmth ----------------------------------------------------------

## Warmth lost each second, out of 100, from each of these; they add up.
const COLD_NIGHT := 0.4
const COLD_NIGHT_SHELTERED := 0.2
const COLD_RAIN := 0.45
const COLD_WATER := 0.7
## Falling snow, a storm of rain, and a storm of snow, in place of rain's.
const COLD_SNOW := 0.3
const COLD_STORM := 0.7
const COLD_BLIZZARD := 0.9
## Added where snow lies only for the season.
const COLD_SNOW_GROUND := 0.15
## The year: four seasons of this many days each. Snow falls, and lies, in
## every region from the season's number upward. The night's cold is
## multiplied by the season's.
const SEASON_DAYS := 5
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const SNOW_LINE := [5, 5, 4, 3]
const SEASON_NIGHT := [1.0, 0.5, 1.0, 1.5]
## How far animals see in fog, as a share of what they see on a clear day.
const FOG_SIGHT := 0.5
## Seconds between a storm's tries at each fire in the open, and its chance.
const STORM_DOUSE := 6.0
const STORM_DOUSE_CHANCE := 0.5
## How much of a region's own cold a roof keeps off.
const SHELTER_FROM_REGION := 0.5
## Warmth won back each second by a fire, how near the fire must be, and how
## fast warmth comes back by itself when nothing is cold.
const FIRE_WARMTH := 7.0
const FIRE_REACH := 7.0
const WARMING_UP := 1.2
