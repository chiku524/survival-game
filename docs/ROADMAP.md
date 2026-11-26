# Roadmap

This roadmap is built as far as code alone can take it. What comes next is in [roadmap 2.0](ROADMAP_2.md).

## Where the game is going

A persistent survival world with three layers that feed each other:

1. **Skills (the long game).** Everything you do trains a skill. Higher levels unlock better resources, tools, and recipes. Skill levels are permanent: they survive death.
2. **Survival (the short game).** Hunger, cold, animals, and other players can kill you. Death costs you what you were carrying, never what you have learned.
3. **Civilizations (the social game).** Players band together, claim land, build towns, trade in safe market towns, and go to war with rival civilizations.

This replaces the earlier "no warfare" direction. Fighting between players is now part of the design, with safe zones and war rules to keep it from being a free-for-all.

## Where the game is today

- One island about 600 metres across in five regions, rebuilt from the same seed every time, with everything that changes on it saved.
- Up to 8 players, with one player's PC or a stand-alone server acting as the server.
- Gathering, six craftable items, house building, three animals, taming, fishing, weather, warmth, and sound.
- Ten skills and five tiers of trees, ore, fish, and tools, with tougher animals and cold in the outer regions.
- Dying drops what you carry in a bag; chests, carry weight, and tool wear are in.
- Three safe market towns with a bank and an exchange, coins, and hand-to-hand trade.
- Civilizations with a town hall, claimed land, ranks, a treasury, levels, upkeep, alliances and declared wars, and a map.
- Fighting between players decided by the server, with stamina, blocking, bows and armor tiers.
- Declared wars with a day's notice, buildings that can be broken in war hours, and town halls that fall.
- The server holds every character's inventory and needs, and checks every request against them. Movement is still each player's own.

Phases 1 to 6 are done apart from the loose ends listed under each, and the parts of Phase 7 that code alone can do are in. What is left needs an artist, real players, or both.

## Phases

Each phase leaves the game playable and is worth releasing on its own. Sizes are relative: S is about a session of work like the ones so far, M is several, L is many.

### Phase 1: A world that lasts (M) — done

Nothing long-term is possible until progress is kept.

- Save and load the world: buildings, used-up resources, tamed animals, time, and weather.
- Save each character: inventory, needs, bed, and later skills. Characters are matched to players by an id kept on their PC.
- Move inventories, crafting, and needs to the server, so the server decides what every player has.
- A server that runs on its own with no window, so a world can stay up without the host playing.
- Rework items into one table (name, tier, weight, stack size) that later phases extend.

**Done when:** you can quit, restart, and find your house, your animals, and your backpack as you left them, and a client that lies about its inventory gains nothing.

**Left for later phases:** the item table has tiers but not yet weight or stack sizes (Phase 3 needs them); players still report their own movement and hard landings (Phase 6 moves hits and movement checks to the server); a stand-alone server has no clean stop command, so it relies on its saves each minute and whenever a player leaves.

### Phase 2: Skills and tiers (L) — done

The long-term reason to keep playing.

- **Skills:** Woodcutting, Mining, Foraging, Fishing, Hunting, Cooking, Crafting, Building, Taming, and Combat. Each runs from level 1 to 99 on a curve where early levels come quickly and late ones are an achievement.
- **Experience** comes from doing the thing: each log chopped, fish landed, meal cooked, or wall placed.
- **Tiered resources**, each needing a skill level and a good enough tool. For example:

  | Tier | Trees | Rock and ore | Fish | Needs level |
  | --- | --- | --- | --- | --- |
  | 1 | Wood | Stone | Fish | 1 |
  | 2 | Hardwood | Copper | Trout | 15 |
  | 3 | Redwood | Iron | Pike | 35 |
  | 4 | Ironwood | Cobalt | Sturgeon | 55 |
  | 5 | Elderwood | Star metal | Deepfin | 75 |

- **Tool and gear tiers** to match: stone, copper, iron, cobalt, and star metal, made at a furnace and a workbench.
- **Harder fishing for better fish:** longer key runs and shorter timers at higher tiers.
- **A bigger map with regions.** Higher tiers are found further from the starting shore, in places with tougher animals and harsher weather.
- A skills screen, level-up messages, and a sound for each level gained.

**Done when:** a new character cannot chop hardwood, a level 15 woodcutter with a stone axe can, and both facts survive a restart and a death.

**Built:** the ten skills and their experience, the level curve, tiered trees, ore, and fish, smelting, metal axes, pickaxes, and spears, harder fishing for better fish, the skills list, level-up messages and sound, and an island about six times the area in five regions with tougher animals and cold in the outer ones.

**Loose ends:**

- Armor and fishing rods in the better metals.
- Something for the Building skill to unlock.
- New kinds of animal for the outer regions; for now they are bigger, tougher deer, boars, and wolves.
- A map. The screen shows the region and a compass heading, which is enough to find the way north but not to find your house again.
- Balance: every rate is a first guess and none has been played.

### Phase 3: Death that costs something (M) — done

The survival pressure that makes the skills worth having.

- On death you keep your skills and wake at your bed, but what you carried stays in a bag where you fell for a limited time.
- Storage chests, so what you leave at home is safe from dying (though not, later, from raiders).
- Tools and armor wear out and need repairing.
- More danger: animal packs, a predator for each region, and night that is worth fearing.
- Weight limits, so you cannot carry everything you own.

**Done when:** dying far from home is a real setback and a reason to plan, but never erases hours of skill progress.

**Built:** bags on death that last five minutes, with tools and armor kept; chests; carry weight; wear, breaking, and repair for tools, rods, and armor; wolf packs.

**Loose ends:**

- A new predator for each region. Danger still comes from tougher wolves and boars, now in packs.
- Night is no more dangerous than before, beyond wolves seeing further.
- Weight is enforced by each player's own game, like the rest of movement.
- Chests have no owners or locks; that comes with civilizations in Phase 5.

### Phase 4: Market towns and trade (L) — done

Safe places to meet, and a reason for specialists to exist.

- **Market towns** at fixed points on the map. Inside the walls nobody can be hurt or robbed, and nothing can be built or destroyed.
- **Coins** as a currency, earned by selling to other players.
- **Direct trade** between two players, with both confirming.
- **The Exchange:** post an offer to buy or sell at a price and walk away; it fills when someone matches it, even if you are offline. Shows recent prices for each item.
- **A bank** in each town: personal storage that is safe from everything.
- Travel between towns is not safe, which makes carrying goods a risk worth paying for.

**Done when:** a miner who has never fished can sell ore on the Exchange and buy cooked fish with the coins, without the two players ever meeting.

**Built:** three safe towns, coins, a town buyer that sets a floor price, the bank, the exchange with waiting buy and sell offers and a collection box, and hand-to-hand trade with both confirming. New players now arrive in the first town.

**Loose ends:**

- Tools and armor cannot be sold at the exchange, because each has its own wear. They can be traded hand to hand.
- The exchange shows only the last price and the best offer each way, not a history.
- Prices the town pays are first guesses, and nothing yet takes coins out of the world except the 5% fee.
- The towns are a stall, a strongroom, and a ring of lanterns on open ground. They need walls, paths, and people to feel like towns.

### Phase 5: Civilizations (L) — done

From a group of friends to a nation.

- **Founding:** place a town hall to found a civilization; name it, pick a banner, and invite players.
- **Ranks and permissions:** who can build, open chests, invite, and declare war.
- **Territory:** the town hall and outposts claim the land around them. Only members can build there.
- **Shared works:** a treasury, shared storage, and buildings that need many hands (walls, gates, a great forge).
- **Civilization level:** grows from what members contribute, and unlocks more land, more members, and stronger defences.
- **Upkeep:** claims cost resources to hold, so abandoned towns fade away.
- **Diplomacy:** neutral, allied, or at war with each other civilization.
- A map that shows territory, towns, and borders.

**Done when:** two groups can each found a town, see each other's borders on the map, and choose to ally.

**Built:** town halls that found a civilization, three ranks, invitations, land claimed by the hall and by outposts where only members build and open chests, a treasury filled by members, five levels, upkeep that lets unpaid land lapse and abandoned civilizations fade, alliances and wars between leaders, and a map.

**Loose ends:**

- No buildings that need many hands yet: no walls, gates, or great forge. Members build with the ordinary pieces.
- The banner is a colour, not a design.
- War and alliance change nothing but the map and the panel until Phase 6.
- Shared storage is any chest on the land, open to every member alike. Nothing is reserved for officers, and nobody can take coins back out of the treasury.
- Land grows with level, so a hall could in time reach land where someone built just outside it. Halls are kept far enough apart that two halls never overlap.
- An invitation never runs out, and there is no chat between members.
- Upkeep, level thresholds, and sizes are first guesses. A server that is always on goes through a day every eight minutes, so upkeep falls due about every 48 minutes.

### Phase 6: Combat and war (L) — done

- **Combat rework first:** stamina-based swings, blocking, bows and thrown spears, armor tiers, and hits decided by the server. The current click-to-hit will not hold up between players.
- **Where fighting is allowed:** never in market towns; in the wilds between any players; inside claimed land only during a war.
- **Declaring war:** costs resources and gives the defender a day's notice.
- **Sieges:** walls and gates can be damaged only during set war hours, so nobody loses their town while asleep. Siege gear (rams, catapults) is crafted and hauled.
- **Winning:** capture or destroy the enemy town hall to take land and a share of the treasury. Wars end by victory, surrender, or treaty.
- **Protection for newcomers:** new characters and newly founded towns cannot be attacked for a time.

**Done when:** one civilization can declare war on another, breach a wall during war hours, and take territory, while a solo player in a market town is untouched throughout.

**Built:** server-decided blows and arrows, stamina kept by the server, blocking, a bow, four tiers of metal armor, rules for where players may fight, protection for new characters and new towns, declaring war for coins with a day's notice, breaking buildings during war hours with axes or a battering ram, town halls that fall and give up half their treasury, yielding with a truce, and peace by agreement.

**Loose ends:**

- No thrown spears and no catapults. The ram is carried, not wheeled.
- Arrows fly straight and land at once; there is no drop or travel time, and other players do not see you raise your guard.
- War hours follow the game's clock, where a day lasts eight minutes, so they do not yet keep a town safe while its people sleep. A real server needs them tied to real time.
- A fallen town's land is simply freed. The winner does not take over its buildings or outposts.
- Buildings outside claimed land can still be taken apart by anyone, as before.
- No gates or stone walls; a siege breaks the same wooden pieces houses are made of.
- Tamed animals do not join fights between players.
- Movement is still each player's own, so a tampered game could dodge or close distance unfairly.
- Every number here is a first guess and nothing has been fought by hand.

### Phase 7: Polish and scale (ongoing)

- Artist-made models, animation, and music.
- More players per world, and steps against cheating.
- Balance: experience rates, prices, upkeep, and war costs all need tuning with real players.
- Quality of life: key rebinding, settings, a tutorial, and a server browser.

**Built so far:**

- A settings screen: mouse speed, sound level, field of view, full screen, and every key rebindable, with prompts that follow.
- A first steps guide for new players that ticks itself off.
- A list of games on the same network on the start menu, and of addresses joined before.
- The server refuses movement faster than a sprint and puts the player back.
- Up to 32 players with `--max-players`, and a stand-alone server that can be told to save and stop.
- Self-tests no longer take the mouse or react to clicks on their windows.
- A pass on how real it looks, all still made in code: animals with smooth one-piece bodies, fur, jointed legs, ears, tails, and antlers, that graze, look about, and flick their ears; trees with leaves and needles in place of blobs; weathered boulders; finer grass; rougher ground with bare earth; water that shows the bed through its ripples; boards, thatch, and dressed stone on buildings; other players with a human shape; and softer, more natural light with mist.
- The mouse wheel changes what is held, and scrolls the open menu.
- Skinning as an eleventh skill: bodies stay to be skinned, hides tan into leather on a rack, and leather makes armor and a pack.
- More to make: swords, a knife, a wooden shield, a fur coat, a torch, a waterskin, salve, stew, and dried meat.
- A third-person view (V), with the player's own body and what they hold shown from behind the shoulder.
- Other players are seen holding what they hold, swinging it, and lit by their torches.
- One look for every menu (`src/ui.gd`): the game dims behind a window, each has a title and a Close button, recipes are sorted into kinds with a word on each saying whether it can be made, and the start menu is laid out in steps.

**Still to do:**

- **Needs an artist:** proper models, animation, and music. The look is as real as code alone has got it: animals and people are smooth but simple, with seams where limbs join, they walk on a plain cycle with no running, turning, or dying animation, and the sound is synthesized and nobody has listened to it.
- **Needs real players:** experience rates, prices, upkeep, damage, and war costs are all first guesses, and nothing has been played by hand. War hours need tying to real time on a real server.
- **A browser for games over the internet.** That needs a list kept on a server somewhere; the list here only hears the local network.
- **Movement is only loosely checked.** The server stops speeding and teleporting as it sees them, but other players' games are sent a cheat's claimed position directly, and walls are not checked. Proper prevention means the server moving every player itself.
- **More than a few dozen players** would need the server to send each player only what is near them. Nothing above eight has been tried.
- A few messages still name the usual keys ("Press C to run it") whatever the player has chosen.

## Why this order

- **Saving before skills,** because a skill level that vanishes on quit is not an achievement.
- **Server-held inventories before trade and loss on death,** because both are trivially cheated otherwise.
- **Skills before death penalties,** so there is something worth protecting and something you always keep.
- **Trade before civilizations,** so towns have an economy to plug into and safe zones exist before fighting does.
- **Civilizations before war,** because wars need sides, borders, and something to win.

## Decisions to make

These change how later phases are built. Each has a recommendation, used above unless you say otherwise.

1. **How worlds are run.** Friends hosting small private worlds, or always-on public worlds with many players?
   *Recommended:* build for an always-on server that a group can run themselves, sized for 30 to 50 players. Civilizations and wars need more than 8 players and a world that does not stop when the host logs off. Large public worlds need paid hosting and much more work against cheating.
2. **Where players can fight.** Everywhere outside towns, or only during declared wars?
   *Recommended:* open fighting in the wilds, protected market towns, and claimed land that is safe except in wartime.
3. **What death costs.** Everything carried, or only part?
   *Recommended:* everything carried drops into a bag that lasts a few minutes; equipped tools stay with you. Skills are never lost.
4. **How long levels take.** A weekend to max a skill, or months?
   *Recommended:* tier 2 within the first evening, tier 5 after weeks of play.
5. **Whether solo play stays.** Skills and survival work alone; the Exchange, civilizations, and war do not.
   *Recommended:* keep solo as an offline world with the same skills and tiers.

## Risks

- **Scope.** This is a much larger game than the one that exists. Phases 1 to 3 make a complete game on their own; treat 4 to 6 as a second project built on top.
- **Networking.** The current design sends all 62 animals to every player ten times a second and has one PC as the server. It works for 8 players and will need reworking for 50.
- **Balance.** Economies and wars are easy to build and hard to make fair. Expect several rounds of tuning with real players.
- **Art.** Everything is generated in code. That will carry skills and tiers, but towns and armies will look plain without real models.
