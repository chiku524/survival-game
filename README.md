# Hollowmere: Embers & Moons

**Hollowmere** is a desktop open-world survival game with a mythical, glowing look: gather, craft, build a home, and stay alive among animals that hunt you. Players work together; the danger comes from the world.

![A player-built house with a campfire](docs/house.png)

## Vision

- **Platform:** desktop (Windows first).
- **Weather and materials** — Rain beads on leaves and grass, darkens mossy trunks and stone, and gathers on level patches of soil. Drop rings spread on the water beneath moving sun glints. The tide line on sand follows the shoreline. Snow and indoor vaults keep their own lighting. Tree roots share the trunk mesh, and the gold diamond stitch on travelling collars fades at a distance.
- **Art style:** a 3D anime look over a mythical world. The opening panorama looks across moving water at a port under three moons. The navy and gold menus carry through to the corner displays, which pair each need with a distinct symbol. Soft gradients within the bands of cel shading round faces and fabric. Cool shadows, warm highlights and fine ink lines keep silhouettes clear against the landscape. The clouds have lavender undersides. The shallows catch ripples of light. Faces have layered irises, soft shadows under the fringe and streaks of light in the hair. Towns have braced walls, inset windows and stone roads. In the vaults, brass and fitted stone reflect the chamber lamps. The Bell Keeper wears a halo and the Ash Regent has swept horns. Travellers wear gold-edged mantles, leather bracers and cuffed boots. Their cloaks carry the town flag's crescent and lift as they run. People glance around, blink and narrow their eyes in combat. Townsfolk turn to watch visitors. When they speak, they nod and gesture. Chat and dialogue animate the mouth for a duration based on the text length. Some tie their hair high with a brass clasp, others wear ribbon-bound knots. Split travelling coats, hip pouches and embroidered capes follow the colours of each outfit. Swords have crescent guards and brass pommels. Striped canvas curves over the market stalls. Gold-edged arches and twin spires mark the town gates. Repeated timber and lantern fittings are drawn in groups. Bows have a wrapped grip framed by brass collars. Cloud shadows pass over the coral-blossom trees and grass. Distant grass thins out and uses simpler blades to reduce rendering work. Five-petalled wildflowers with folded petals and paired leaves bend with the island grass. They are decorative and cannot be picked. In market towns, strings of pennants hang from a crescent flag above pale paving and blue slate roofs. Two lines of foam mark the shallows, with flecks of sunlight by day and glowing surf at night. The world itself is mythical. The shapes are natural (leafy trees, weathered rock, animals with one-piece furred bodies, boarded and thatched buildings), but the island is alive with light: trees with glowing leaves, lamps in their crowns and veins of light in their bark, grass whose tips glow in drifts, veins of light in the ground, glowing mushrooms, flowers and crystals, sea-light in the surf, motes on the air, and sky-lights and a great moon at night. Each region glows its own colour: gold, sea-green, ember, violet, and ice-blue. Animals are marked with glowing stripes and dapples, and the hunters carry crests of crystal, long fangs, and burning eyes. Everything is still made in code, so shapes are simple close up.
- **Feel:** survival first, with permanent skills to level, safe market towns to trade in, and player-run civilizations that can go to war. Today's game is the co-op survival core; players cannot yet hurt each other.
- **Creatures:** wildlife is central. Some animals are prey, some hunt you, and any of them can be tamed.
- **Activities:** things to do beyond staying alive, such as fishing, farming, cooking, exploring, and building.

## Status

Playable prototype, built with [Godot 4](https://godotengine.org/) (made on 4.7).

- A procedurally generated island with grass, broadleaf and pine trees, boulders, berry bushes, and animated water
- Day/night cycle with a moving sun, drifting clouds, starry nights, and passing rain showers
- Health, hunger, thirst, stamina, and warmth; sprinting burns food and water faster, long falls hurt, and cold nights, rain, and water chill you
- Gathering wood, stone, berries, and fiber; used-up trees, rocks, and bushes grow back over time
- Eleven skills that level up as you use them and are never lost, and five tiers of trees, ore, fish, and tools that they open up
- Crafting: axes, pickaxes, and spears in stone and four metals, swords in the four metals, fishing rods in wood and the four metals, plus hide and leather armor, a fur coat, a shield, a knife, a torch, a waterskin, a leather pack, bandages, salve, stew, and dried meat
- A view through the eyes or from behind the shoulder: press V to change
- Fishing: cast into open water, then press a random run of keys before the time runs out
- Building: floors, walls of wood or stone, windows, doors that open and lock, stairs, a second storey, and roofs that snap together into houses, plus campfires, beds, furnaces, workbenches, and chests
- Fighting decided by the server: stamina, blocking, bows, armor tiers, and rules for who may fight where
- Wars between civilizations: a day's notice, buildings broken in war hours, and town halls that fall
- Civilizations: a town hall, claimed land, ranks, a treasury, levels, upkeep, alliances, and a map
- Works a civilization raises together: ramparts, gates, and a great forge, staked out by an officer and filled by its people
- Siege engines on wheels: a battering ram to bring up to a wall, and a catapult that throws stone over it
- Nine safe market towns with a bank, an exchange for buy and sell offers, coins, and hand-to-hand trade
- Death that costs what you carry but never your skills, storage chests, carry weight, and tools that wear out
- Deer to hunt, and boars and wolves that hunt you; wolves see further at night, and predators keep away from campfires
- Dark nights, and shadowcats that are out only after dark
- Animals of their own in each region: hares, shaggy humped bears, heavy-horned rams, elk, and snowcats marked with rosettes
- Three creatures found nowhere else: mossbacks with gardens on their backs, lanternstags whose antlers glow, and scaled emberdrakes
- Four great beasts, each at its own lair, that take more than one player to kill
- Three moons beyond the island, each a world of its own with its own ground, sky, sea, animals and things to find, reached in a star skiff built from the island's best wood and metals and flown on starfuel
- Taming: feed an animal until it is yours; it follows you, and tame boars and wolves fight wild ones
- Sound: footsteps, tools, animal calls, fire, rain, wind, waves, birds, and crickets, all generated in code
- Solo play and co-op multiplayer for up to 8 players
- Saving: the world and every player's character are kept between sessions
- A server that can run on its own with nobody playing on it

Not done yet: music and artist-made models (everything is generated in code).

How the game got here is in the first [roadmap](docs/ROADMAP.md): saving, skills and tiered resources, trade, civilizations, and war. What comes next is in [roadmap 2.0](docs/ROADMAP_2.md): making what exists feel good, and giving each part more depth.

## Surviving

Press **Tab** for the craft and build menu. Search by item, ingredient or station. For example, `flint sword` finds the Flintwake Sword and `campfire jam` finds Bramble Jam. A cost of `2/3 Flint` means you have two of the three needed. The ready filter includes items you can repair. Press **I** to search your pack by item name. Search words can be in any order. Use the dropdown to put the heaviest stacks or largest quantities first, sort alphabetically, or return to the default gear order. Sorting keeps your selected item and quick keys. Enter leaves the text field, and reopening either panel clears its search.

![Craft and build menu](docs/crafting.png)

- **What you carry:** press **I** for a screen of everything you carry, each thing a small picture with how many there are and how worn it is. The nine squares on the left show your held item, five equipped pieces, warmth, shield and knife. Select a piece and open **Equipment & forge** to change your outfit. Click a thing to read what it does; right-click it to hold, eat, or use it.

  ![Everything carried, what is in use, and the number keys](docs/inventory.png)

- **Number keys:** keys 1 to 8 are shown along the foot of the screen. A tool or weapon you make or pick up goes on the first free key by itself. Pressing its key holds it, and pressing again hands the choice back to the game. Food and dressings can go on keys too: choose one on the screen and press the key, or click the key's square. That key then eats or uses that very thing, where F and H pick for you. Right-click a key's square to clear it. Something that has run out stays on its key, faded, until something new needs the room. The keys are remembered on this PC.
- **Materials:** trees give wood, rocks give stone, and bushes give berries and fiber. Animals give raw meat when they fall, and the body lies where it fell for a while: aim at it and press E to skin it for its hide. Two hides tan into one leather at a tanning rack (Tab, Build), and leather makes leather armor. A knife (1 wood, 2 stone, 1 fiber) gets one more hide from every body.
- **Tools:** the axe and pickaxe double what you gather. Each weapon has its own job in a fight (see the next point); without one you fight with your fists. The game shows and uses whatever suits the job unless you turn the mouse wheel, which goes round everything you can hold: swords, spears, axes, pickaxes, the bow, and the torch. A blow is then struck with what you hold (a pickaxe, bow or torch is worth no more than fists), a click with the bow in hand looses an arrow, and trees and rocks are still worked with the right tool whatever you hold. One stop on the wheel hands the choice back to the game.
- **Animals:** deer run away. Boars charge when you get close and can be outrun. Wolves are faster than you can walk, so fight, sprint, or get to a fire. Killed animals return elsewhere after a few minutes.
- **Food:** cook raw meat and fish at a campfire (E), then eat with F. Cooked meat fills the most, then cooked fish, then berries. Stew (1 cooked meat and 3 berries, made in the menu beside a campfire) fills more than anything and quenches thirst too. Raw meat dries on a tanning rack into dried meat, which weighs next to nothing.
- **Farming:** every third picking of a bush gives a seed. A garden plot (4 wood, 2 fiber; Tab, Build) is a bed of earth: aim at it and press E to plant a seed. Squash grows there in two days if the soil is kept wet, and in five if it is left dry. Rain wets every plot. Otherwise press E on the plot with a full waterskin, which empties it and keeps the soil wet for a day; wet earth is dark and dry earth is pale. When the squash is ripe, E gathers four of them and two seeds, and the plot is bare again. A squash fills a little less than cooked meat, quenches some thirst, and needs no cooking. On a civilization's land only its members can tend a plot.

  ![A ripe plot beside a bare one, after rain](docs/farm.png)

- **Dishes:** four things cooked in the menu beside a campfire help for a while after they are eaten, and the corner of the screen says which and for how long. Only one helps at a time: a second dish takes the place of the first, and dying ends it.

  | Dish | Made of | Fills | For a while after |
  |---|---|---|---|
  | Stew | 1 cooked meat, 3 berries | 70, and 20 thirst | 5 minutes: the cold bites half as hard |
  | Fish broth | 1 cooked fish, 2 berries | 45, and 35 thirst | 3 minutes 20: the cold bites half as hard |
  | Baked squash | 1 squash, 2 berries | 50, and 10 thirst | 5 minutes: breath comes back half as fast again, and a sprint costs 30% less |
  | Hearty roast | 2 cooked meat, 1 squash | 80 | 5 minutes: breath comes back half as fast again, and sprinting costs 30% less |

  F eats plain food and leaves the dishes alone while there is any plain food left. Eat a dish when you want it from a number key, or by right-clicking it on the screen of what you carry.
- **Water:** drink at any water's edge with E. With a waterskin (2 leather, 2 fiber) the same drink fills it, and pressing E away from water, aimed at nothing, drinks from it.
- **Light:** a torch (2 wood, 2 fiber) lights the ground around you while it is the thing you hold. It burns for ten minutes in the hand and is then gone; put away, it does not burn. In a storm, out from under a roof, it burns twice as fast. While it is lit, wolves and shadowcats will not come at you unless you have hurt them. Boars take no notice of it, and with a torch in your hand you strike only with your fists.
- **Wounds:** H uses a bandage or a salve (3 berries, 2 fiber). A salve heals twice as much, and is kept for wounds a bandage would not cover.
- **Warmth:** it drops at night, in the rain, and fastest in water. A campfire restores it quickly, a roof keeps the rain off and halves the night chill, and hide armor halves all of it. A fur coat (6 hides, 2 leather, 4 fiber) cuts it by 70%, and is worn over any armor. At zero you start losing health.
- **Building:** pick a piece from the menu and it follows your aim. Left click places it, R turns it, the mouse wheel changes piece, and right click stops. Start with a floor; walls snap to its edges and roofs sit on the walls. Aim at a piece and press X to take it apart for half the materials, or three quarters once your Building skill is 10.

  | Piece | Made of | Takes in a war | Building level |
  |---|---|---|---|
  | Wall | 4 wood | 400 | 1 |
  | Doorway | 3 wood | 350 | 1 |
  | Window | 3 wood | 300 | 3 |
  | Door | 4 wood, 2 fiber | 300 | 3 |
  | Stairs | 6 wood | 300 | 5 |
  | Stone wall | 8 stone | 1,200 | 8 |
  | Stone doorway | 6 stone | 1,000 | 8 |
  | Iron door | 3 iron bars, 2 wood | 1,500 | 12 |

  - **The Building skill** opens the pieces in the last column. Every piece placed trains it: 2.5 experience for each wood, stone, or other thing the piece costs, and never less than 10. A first hut of four floors, eight walls, and four roofs is about 170, which is level 3. Level 5 takes 382, level 8 takes 894, and level 12 takes 1,917. A piece not yet opened says the level it needs in the menu, and the mouse wheel passes over it. Everything else in the menu, from campfires to town halls, needs no level.

  - **Doors** hang in a doorway, one to a doorway, wood or stone. E opens and shuts one. Aim at it and press R to lock or unlock it: a locked door opens only for whoever built it, or on a civilization's land for its members. A doorway cannot be taken apart while its door is in it.
  - **Windows** are a wall with an opening at eye height.
  - **Stairs** fill one square and rise to the floor above; R turns them to face any of four ways. Where the ground is lower than the house they run on down to meet it.
  - **The floor above:** aim high on a wall, from inside the room, and a floor goes on above it. It needs a wall under one of its edges or another upper floor beside it, and it cannot go over the square the stairs come up through. Aim at the upper floor to stand walls on it, and aim at the top of those for the roof. There is one storey above the ground and no more.

  ![A stone room with a window, stairs up the side, and a wooden room above](docs/stone-house.png)

  - **Weather:** house pieces and chests weather as the days pass, and moss shows on walls, doors, and floors that have. Wood is as weathered as it gets after 20 days and stone or iron after 100. A fully weathered piece is half as strong in a war. Nothing ever falls down from weather alone. Town halls, outposts, and a civilization's works do not weather.
  - **Mending:** aim at a weathered piece and press **B**. It costs the piece's materials in proportion: a wooden wall ten days old takes 1 wood, and one left for twenty days or more takes 2. The prompt says what it will take.
  - **Rebuilding in stone:** aim at a sound wooden wall, doorway, or door and press **B** to rebuild it where it stands as a stone wall, a stone doorway, or an iron door. It costs the new piece and gives back what taking the old one apart would. It needs the Building level of the new piece. The door keeps its lock and its builder.

  ![A house forty days old: moss on the stone and the door, and the prompt to mend it](docs/weathered.png)

- **Furniture:**
  - **A table** (8 wood). Anything eaten within five metres of one fills a quarter more, hunger and thirst both, and a dish's help lasts a quarter longer: a stew's five minutes become six and a quarter.
  - **A sign** (2 wood) is a board on a post. Aim at it and press E to write up to 24 letters on it, which everyone can read from both sides. Only whoever put it up can write on it, or on a civilization's land its members. Stand one by a chest to say what is in it.
  - **The tanning rack** also dries food: raw meat into dried meat and raw fish into dried fish, in the menu beside it. Dried food needs no fire and weighs very little.

  ![A sign beside a house](docs/sign.png)

- **Bed:** placing a bed makes it the place you wake up after dying.

### Market towns and trade

![Southport, the first market town](docs/town.png)

There are nine market towns, each a ring of lanterns around a tall banner. New characters begin in one of the three in the Meadowlands, **Southport**, **Westmere**, and **Eastwick**, shared out in turn so that a crowd does not all arrive in one place. Further out are **Oakhollow** and **Fernway** in the Deepwood, **Redgate** and **Rustford** in the Red Hills, **Moorhold** in Ironmoor, and **Highwatch** in the Starfall Peaks.

- **Safe:** inside the ring nothing can hurt you, animals turn away, and nothing can be built. The road between towns is as dangerous as anywhere else.
- **Coins:** the exchange stall buys any goods for a low fixed price, which is how coins come into the world. Coins weigh nothing but are dropped like anything else when you die.
- **The bank:** your own box, the same one at every town, safe from everything. It holds 1,000 weight.

![The exchange](docs/exchange.png)

- **The exchange:** press **E** at the stall. Pick an item, set how many and a price, and offer to sell or to buy. If someone has a matching offer the deal is done at once, at the price of the offer that was waiting; otherwise yours waits, even while you are away, and is filled when someone matches it. Goods or coins you are owed wait at any exchange for you to collect. Sellers pay a 5% fee. You can have ten offers at a time.
- **What things have sold for:** beside each thing in the list is the last price paid between players, and whether it is rising or falling. Picking a thing shows the last 14 days: for each day it sold, a bar from the lowest price to the highest and a line through the averages, with how many were sold in all and on the last day. Only sales between players are counted, not what the town buys. On a world that goes by the game's days, 14 days is a few hours of play.
- **Tools, weapons, and armor at the exchange:** anything that wears out can be offered to other players, but only unused. One that has been used has to be mended first. The town itself does not buy them. If you buy one of something you already carry, the worn one breaks first and the other is then new.
- **Hand to hand:** stand beside another player and both press **T**. Each puts goods or coins into the deal, and it happens only when both have confirmed; changing an offer clears both confirmations. This works anywhere and includes tools, with their wear.

### What a town looks like

![Inside the south gate of Southport](docs/town.png)

- **A wall:** a ring of sharpened logs, twenty metres out from the banner, that cannot be walked through. There is a gateway to the north, south, east, and west, each with a beam across and a lantern on either post.
- **Roads:** flagstones cover the square and run out through each gate for a few metres before they give out. No grass grows inside the wall or on a road.
- **On the square:** the exchange stall, the bank, a well, two benches, and four lamps. Along the north side are two more stalls, which are only for show. In each corner is a plank house under thatch.
- **Eight people** live in each town, every one with a name: the keeper of the exchange, the bank's guard, two stallkeepers, two townsfolk, the smith, and the carter. They turn to look at you when you come near. **E** speaks to one, and each has three things to say, in turn, about how the world works.
- The wall keeps nothing safe by itself: it is still the ring that it stands on that decides where nothing can be hurt.

### The notice board

![The notice board of Southport](docs/board.png)

By the banner in every town stands a notice board. **E** reads it. Each town posts three jobs a day, paid in coins:

- **Two of things to bring,** such as forty stone or six iron bars. Carry them to the board and hand them in. The town pays half as much again as the exchange stall would.
- **One hunt,** such as three wolves. Take it at the board, kill them anywhere, and come back to the same board to be paid. Animals killed before you took it do not count.
- A town asks for what its region has: wood, stone, and wolves in the Meadowlands; star bars, frostbloom, and snowcats in the Starfall Peaks. The further out, the more it pays.
- Each job is paid once to each player, and the board is new the next day. A hunt already taken is still paid on a later day. You may have three hunts in hand at once, across all towns.

### Friends and parties

![The friends and party window](docs/party.png)

**O** opens the window for both. The original friend and party commands also work in chat. Choose **Commons** for dungeon parties, mail, regional trade and standings.

- **Friends:** write the name of a player who is here and press **Befriend**, or type `/friend NAME`. They are asked, and you are friends when they agree. Friends are shown on each other's map in green wherever they are, and the window says where each one is: the town or region, how far, and which way. A friend is kept, on this world, until one of you removes the other (`/unfriend NAME`). You may have 50.
- **A party** is up to five players who are out together. Anyone here can be asked, friend or not: **Invite** beside a friend, or `/party NAME`; they answer in the window or with `/join`. `/leave` leaves it. Whoever began it leads, and can put somebody out with `/putout NAME`. A party is shown on the map in gold, and listed at the top left with how far and which way each is.
- **What a party shares:** those of it within 60 m of each other. When one earns experience, each of the others who has earned some of their own in the last five minutes has 30% of it as well, in the same skill, and the one who earned it loses nothing. Crafting, Cooking, and Building are not shared. A kill by one counts towards the hunts the others have taken at a notice board.
- **`/p`** speaks to the party alone.
- A party is not kept when the server is stopped. Friends are.

### Things to spend coins on

![The carter's list at Southport](docs/carter.png)

Three things in every town take coins and give nothing back to sell. What is paid is gone from the world.

- **The smith,** under a roof at the back of the square. **E** lists what you carry that is worn, and mends it for coins alone: no materials and no bench. The price is what the thing's materials would fetch at the stall, in proportion to how worn it is, and 3 coins at the least: 4 for a stone axe half worn, 134 for an iron pickaxe on its last swing. Mending it yourself still costs half its materials and nothing else. A torch cannot be mended, and nor can anything that is found and not made.
- **The carter,** beside a wagon across the square from the smith. **E** lists the other towns, nearest first. For 10 coins a hundred metres, 15 at the least, you and what you carry are set down in any town you have walked into before: 26 coins from Southport to Westmere, 138 to Highwatch. The carter goes nowhere you have not been.
- **A second bank box.** Your box holds 1,000 by weight. At the bank, 120 coins rent a second for seven days, which doubles that; it can be paid up to four weeks ahead. When the rent runs out nothing is lost: what is in the boxes can be taken out, but nothing more goes in until it fits in one.

### Civilizations

![A town hall flying its civilization's banner](docs/town-hall.png)

Build a **Town Hall** (Tab, then Build; 40 wood and 30 stone) to found a civilization. It must stand well away from a market town and from anyone else's land. Press **C**, or **E** at the hall, to run it.

![The civilization panel](docs/civilization.png)

- **Land:** the hall claims the ground around it, from 36 m at level 1 to 60 m at level 5. Only members can build there, take buildings apart, or open its chests. Outposts (20 wood, 10 stone) claim 22 m more each; they must stand beside land you already hold, and you may have one per level.
- **What rank is for:**
  - **Officers' chests:** on the civilization's land an officer or the leader aims at a chest and presses **R** to keep it for officers and the leader. Members cannot open it, and it wears iron bands and a padlock so that they can see why. **R** again opens it to everyone.

    ![A chest kept for officers, with iron bands and a padlock](docs/kept-chest.png)

  - **Coins out of the treasury:** in the panel (**C**), the leader can take up to 500 coins a day and an officer up to 50, and neither what the next upkeep needs. Everyone in the civilization is told who took how much. Coins given back only make up what was taken: they raise the level only once that is repaid.
  - **Invitations run out** after three days, and the panel says how long each has left.
- **History and standing:** **Y**, or the button at the foot of the panel (**C**), opens "The island so far". On the left are the civilizations, greatest first, each with its banner, level, members, holdings, age, and wars won. On the right is what has happened, latest first: who founded what, names taken, levels reached, alliances, wars declared, surrenders, peace, and which civilizations fell and to whom. It is kept after the civilizations it tells of are gone, and anyone can read it. Under them are the civilizations that have fallen, with how long each stood.

  ![The island so far: one civilization standing, and the war that ended the other](docs/history.png)
- **A banner of its own:** the leader picks a colour, and under **Banner** in the panel a pattern over it in a second colour (plain, split down or across, a band across or down, a cross, a saltire, a border, quarters, or a chevron) and an emblem in the middle (a disc, diamond, ring, tower, or star). Each button moves on to the next choice. The banner flies over the town hall and every outpost. It flies on the town hall and outposts, and smaller on gates, the great forge, and siege engines.
- **Ranks:** the leader renames the civilization, picks its colour and banner, promotes and removes people, hands over the leadership, and deals with other civilizations. Officers invite players, remove members, and build outposts. Members build and use the chests. If the leader leaves, the most senior member takes over.
- **Level:** members give coins and goods at the panel. Coins go into the treasury; goods are used up. Both count towards the level, at what the town would have paid for them. Levels come at 300, 1,200, 4,000 and 12,000 points, and each brings more land, four more members (8 at level 1), and another outpost.
- **Upkeep:** every six days the treasury pays 10 coins per level and 10 per outpost. After two missed payments the land stops being protected until the debt is paid; after six the civilization is gone. Its buildings stay where they are.
- **Others:** a leader can offer another civilization an alliance, which the other leader must accept, or declare war, which needs no agreement. Peace after a war needs both. What a war allows is under Fighting and war below.
- **Ending it:** when the leader takes the town hall down the civilization ends, and its treasury is left in a bag where the hall stood.

![The map with two civilizations](docs/borders.png)

Press **N** for the map; the mouse wheel draws it nearer, up to four times, and it slides when dragged. It shows the regions, the market towns, every civilization's land in its colour, and the members of your own civilization. Other players are not shown.

### Works raised together

![A rampart with a gate on its end, and a great forge](docs/works.png)

Three things are too big for one backpack. An officer or the leader stakes one out on the civilization's own land (Tab, then Build; 4 wood), and then anyone of the civilization brings what it needs: press **E** at the site to add whatever you carry of that. Its stonework rises as it is brought, and when the last of it is laid the work stands.

| Work | Needs | What it does |
|---|---|---|
| **Rampart** | 120 stone, 20 wood | A wall 6 m long and 4.2 m high. Takes 4,000 to break, ten times a wooden wall |
| **Gate** | 80 stone, 30 hardwood, 8 iron bars | A way through a line of ramparts. **E** opens and shuts it for the civilization's people and its allies, and for nobody else. Takes 3,000 to break |
| **Great Forge** | 150 stone, 20 hardwood, 20 copper bars, 20 iron bars | A furnace and a workbench in one. The civilization's own people smelt two bars from each lot of ore there without burning coal. Needs level 2; one for each civilization |

- **In a line:** a rampart or gate aimed near the end of another goes on the end of it, straight on or turning a square corner.
- **How many:** 12 ramparts and 2 gates for each level of the civilization, and three sites unfinished at once.
- **It all counts:** what is brought counts towards the civilization's level, at what a town would have paid for it, and gives Building experience.
- **Taking one down** is for officers. A finished work gives back half of what went into it, as other buildings do; a site gives back half of what had been brought.
- A stone load is about 53, so a rampart is three full loads for one player, or one each for three.

### The Living World • Phase 2 combat

In the wild, **left click** for a quick attack. Hold **middle mouse** or **J** for at least 0.2 seconds and release for a heavy strike. A full gold ring at 0.85 seconds means the strike is charged. Release within four seconds. Mix light and heavy hits against the same creature with the same weapon. A heavy third hit gains a larger finishing bonus. Damage numbers show the actual damage after defenses.

Aim at a wild creature and press **L** to lock on. Press it again to release. Free aim is best for high shots. Watch the incoming attack arc. When a second mint arc appears, face the blow and raise **right mouse** for a perfect parry. The server checks the first 190 ms of your guard and spends six stamina on a successful parry. Release guard to counter the same creature. Repeated taps cannot renew the timing window for 0.9 seconds.

Pressure builds with hits and parries and fades between blows. At 100% posture, a beast loses its windup and staggers. New weapon hits and heavy strikes during the opening are critical. Great beasts resist posture damage and recover sooner.

Craft the following weapons at a workbench and equip one with the wheel or a quick slot. **Q** activates its art against wildlife. The seven arts share a six-second cooldown. They respect town protection and cannot target another player or a tame animal. Existing PvP rules still govern normal player attacks.

| Weapon | Art | How to use it |
|---|---|---|
| Dual Daggers | Slipcut | Evade briefly and cause three bleeding ticks. A third ordinary hit also causes bleeding. |
| Greatsword | Skyfall | Break posture with one overhead strike, even against a great beast. |
| Warhammer | Fault Line | Fracture armor for six seconds and shock nearby enemies. Follow up for 20% extra damage. |
| Glaive | Harvest Moon | Sweep the forward arc and interrupt a pack. |
| Longbow | Hawkeye | Aim high on a creature for a critical hit. Each shot takes one arrow and reaches up to 48 metres. |
| Arcane Staff | Stormglass | Cast fire at up to 26 metres. Rain or a target standing in water turns the spell into lightning that can jump to nearby beasts. |
| Chainblade | Undertow | Pull an ordinary enemy up to five metres toward you from within eleven metres. Great beasts hold their ground. |

Each new class earns its own mastery from successful primary hits on wild creatures. Rank 1 takes five hits and rank 10 takes 500. Each rank adds 3% damage. Inspect a weapon in your pack to see progress. Old characters begin with zero mastery and keep their existing inventory.

### The Living World • Phase 3 equipment, crafting and loot

Open **I**, select gear and choose **Equipment & forge**. Equip a helmet, chest piece, gloves, boots and one accessory. Existing saves keep their inventory and wear. The strongest chest piece is worn automatically until you select or remove one. Choose **Auto-select armor** to restore that behavior. Cycle the trim through Ivory, Ruby, Lagoon and Iris. Other players see your outfit and held weapon.

- **Dawnwatch** uses copper and leather. Four pieces together reduce incoming damage by another 10%.
- **Nightglass** uses cobalt and leather. Four pieces together add 10% damage against wild creatures.
- **Heartfire** heals 8 health when Phoenix Cut breaks posture. **Raincaller** calls chain lightning even in dry weather. These weapons share mastery with Greatsword and Arcane Staff respectively.
- **Vault loot** includes a Star Filament and a gem on each daily victory. The first reward for each vault also includes a charm. Wear the Choir Locket to recover 4 stamina on a parry or the Ashen Seal for 6% more damage against wild creatures. Hunt Emberhides for Sun Rubies and great beasts for Tide Opals and Star Filament.

At a workbench, **Tab** previews the quality of the seven discipline weapons, the two legendary weapons and both armor sets. Add four times the recipe's material tier to your Crafting level. A score of 30 makes Fine gear and 58 makes Master gear. Each grade adds 6% base weapon damage, reduces chest damage taken by 4% of its original factor or adds one percentage point of protection on another armor piece.

Use **Equipment & forge** near the bench to work on the most worn copy. Reforge one grade for two Iron Bars and one Star Filament. Enchant a discipline or legendary weapon with a Sun Ruby for 10% extra technique damage or a Tide Opal for 15 extra posture pressure and 2 stamina back on hit. Replacing a gem destroys it. Reforging and enchanting preserve wear. Select the resulting weapon to hold it. Salvaging eligible gear recovers some materials and the socketed gem. Review the return before confirming.

Rarity runs from Common (white), Uncommon (green), Rare (blue), Epic (purple) and Legendary (gold) to Mythical (red) and Celestial (iridescent). The item description explains its effects.

### The Living World • Phase 4 island events

Look under the clock for the current event. Press **N** and **Shift-click** the gold ring to track it, including moving targets. **Shift-right-click** clears the guide. Face the beacon and press **E** to interact. Use **left click** for the two combat encounters. Events rotate at midnight on the island clock. Each lasts one game day (eight minutes at normal speed), even on servers using real days for wars.

| Day of cycle | Event | What to do |
| --- | --- | --- |
| 1 | Falling Stars | Bring a pickaxe to a glowing impact site. Mine three Star Ore and one Aurorite. |
| 2 | Wandering Caravan | Follow the merchant across a regional boundary. The bundle and price change every six game hours. Buy once per day. |
| 3 | Ancient Awakening | Follow the beacon around a ruin and light three seals in sequence for two Lumen Crystals. |
| 4 | Great Migration | Follow the twelve deer and elk. Record three sightings, letting the herd move at least 20 metres between each. |
| 5 | Corrupted Forest | Bring two Fiber to each of three infected roots. Cleanse the grove for Glowcaps and Star Filament. |
| 6 | Pirate Landing | Fight three raiders in succession at a coastal wreck for coins and a Sun Ruby. |
| 7 | Celestial Eclipse | Defeat Nacre, the Hollow Sun, to restore daylight and recover Star Filament, a Tide Opal and Aurorite. |

The seals, roots, raiders and eclipse boss share progress across players. Anyone who reaches a completed site can claim the reward once before midnight. A red ring warns of an incoming shockwave. Dodge or move more than six metres from the beacon. Mining, trade and sightings are personal. These events leave Moonfall and its rewards intact.

**Blood Moon** runs independently every fourth night, starting on day two. Island predators see farther. Each character earns a bonus Star Filament on their first wild predator kill of the night. Midnight does not reset this bonus.

### The Living World • Phase 5 mythical hunts

Open **N** and **Shift-click** a colored lair marker to set a guide. The markers show home territory even when a guardian has fallen. Aetherwing lives on the Glimmer Moon. Once you land, the compass hint under the clock points toward its lair.

Six new guardians fight in three phases. During the armored phase, ordinary attacks deal 55% damage. Below 66% health the outer plates break and ordinary hits deal 78%. Below 33% health the last plates fall away. Powerful attacks with at least 60 posture pressure and hits against fractured armor bypass the protection. Each phase adds another attack zone and shortens the time between volleys. Watch the inner ring expand. Leave the circle or dodge before it reaches the edge.

| Guardian | Habitat and attack | Exclusive material | Crafted accessory |
| --- | --- | --- | --- |
| Sylvaris | A flowering elk near a woodland camp. Briars spread sideways. | Bloomheart | Spring Reliquary restores 4 health on a wild kill. |
| Vaelthra | A storm serpent descends near a ruin during thunderstorms. Lightning advances in a line. | Storm Pearl | Tempest Knot restores 3 stamina per weapon technique hit. |
| Cindermaw | An armored beast near a Red Hills camp. It leaves a molten trail as it closes in. | Furnace Scale | Coalheart adds 12% damage against wildlife. |
| Thalorion | An aquatic guardian patrols submerged pillars near a wreck. Riptides sweep across the shallows. | Abyssal Shell | Deepwater Ward reduces damage from blows by 9%. |
| Aetherwing | A Glimmer Moon dragon surrounds its target with lunar strikes. | Moon Prism | Lunar Astrolabe adds 18% wildlife damage on moons and 5% elsewhere. |
| Gravemoss | A wandering stone giant carries a small grove on its back. Rockslides spread toward it. | Living Granite | Grove Sentinel reduces blows by 6% and adds 5% wildlife damage. |

The hunter who lands the final blow and each connected hunter who dealt at least 5% of the guardian's maximum health receive one material each. Bring it to a workbench with two Cobalt Bars and four Fiber at Crafting level 25. Guardians return after 30 minutes of active world time. Vaelthra also requires a storm.

**Nymbra** is a luminous fox. Approach within 11 metres and follow it to a hidden strongbox. Feed it three Glowcaps to bond, or two at Taming level 20. When your bonded fox is following within 15 metres, it points out the nearest unsearched cache within 160 metres. Tell it to stay to silence the hint.

Some herds and packs include smaller **Young** animals. They stay close to their family, alert relatives when hit and usually need one fewer feeding. Rare **Opaline** animals have pale coats with luminous markings. These traits are stable per spawn and do not change existing pet ownership.

### Regional expeditions

Open **N** and hover over a gold square to read the next objective. **Shift-click** it for a bearing, then use **E** at the marker. Start at an abandoned settlement and bring a pickaxe. Each of the five island regions has a different story and sluice pattern. The settlements, waterfalls and caches follow the world's existing landmarks, so you can explore them on an existing save.

1. Read the settlement chart and follow the next gold square behind the waterfall. Explore the side tunnels and watch the streams change as you turn the sluices. The west wheel toggles channels 1 and 2, the east wheel toggles 2 and 3, and the temple wheel toggles 3. Match the pattern on the HUD and read the altar. Each visitor controls their own puzzle.
2. Leave through the south passage. Dive from the coastal bell with **40 seconds of air**. Use **Jump** to rise and **Sneak** to dive. Refill at the air bell, swim up to the wreck deck for the captain's bearings and return to the surface. Running out of air returns you to shore.
3. Dig at the marked cache for local materials, coins and the flight route. At the settlement, climb the cliff (30 stamina), glide to the first floating island (12) and ride a sky ray to the shrine (18). Each leg follows a fixed route. Use the return marker to descend.
4. Claim the shrine for coins, Star Filament and Lumen Crystal. Completed charts turn green. Each character keeps their progress and can claim each cache and shrine once. Rejoining during an expedition returns you to safe ground.

### The Living World • Phase 8 building and settlements

Press **Tab** and use the search field under Build to find a piece by name, material or purpose. Flagstone Foundations, Reed Court Walls and Moon Tile Roofs share the original 3 m floor, wall and roof slots. Mix them with timber pieces and turn a ridge with **R**. Moon Lanterns light rooms and a Cushioned Settle gives the table meal bonus.

- **Crafting.** A Hearth Kitchen counts as a campfire for recipes. Press **E** there to roast up to five portions of meat or bake up to five squash. The Joinery Workshop combines a workbench and drying rack. A Village Smithy combines a workbench and furnace.
- **Storage.** Chest and bank listings sort by name or largest stack. In the craft menu turn off **Ready only**, then enable **Use my chests within 7 m**. Click **Check chests** to try a recipe that needs more materials. The server uses your bag first and checks only personal chests you can open. Shared chests belonging to others, bank funds, repairs, optional boosts and equipment with durability stay out of the automatic draw. If supplies run short nothing is taken.
- **Gardens.** Press **E** at an Irrigation Cistern with one Full Waterskin to refill plots within 7 m for a day. You keep the empty skin. Centre a Glasshouse over plots to speed growth by 50%. The glasshouse does not supply water.
- **Hares.** A breeding pair costs 30 Coins at a Hare Warren. Feed two Squash and return the next game day to welcome up to two young. A pen holds six. Harvest a spare hare for two Raw Meat and one Leather. The original pair stays in the pen.
- **Residents.** Build a Hearth Lodge and a personal bed within 8 m. Use **E** at the lodge to spend 25 Coins and three Cooked Meat inviting one resident. Each needs a separate bed. Starting the next game day collect daily goods at the lodge. Mira supplies two Squash and two Seeds, Corin brings four Wood and two Fiber, and Tavi delivers three Stone and one Copper Ore.
- **Shops.** Use **E** at a Market Awning to cycle through nine goods and six prices from 1 to 50 Coins. Stock up to 100 units of one good. Visitors buy one unit at the displayed price even while the owner is offline. Return to collect the proceeds or withdraw unsold stock. Empty the stall before dismantling it.
- **Settlement watch.** Once per game day the owner of a staffed lodge can start a 75-second watch with three other homestead stations of their own within 24 m. Look for the purple shade and press **E** at its station with one Wood. Defend three stations in succession. Each connected helper earns 25 Coins and a Glowcap once per game day. A timeout costs the opportunity for that day and leaves buildings intact. A restart ends an active watch.

### The Living World • Multiplayer and economy

Press **O** and choose **Commons**. These activities use ordinary items and Coins. No wallet is required.

- **Party** pairs two explorers looking for the same vault on this server. Travel to the cyan marker on **N** together. Each player searches the strongbox and clears their own puzzle and guardian. The goal tracks both completions. Existing party leaders can choose a vault or call a rally on the island. Come within 8 m to count towards the rally. Personal compass waypoints take priority.
- **Post** sends a short letter to an online player or an existing friend, including offline friends. Inboxes hold 20 letters of up to 160 characters. Discard old letters to make room.
- **Trade** near a town centre (26 m) or the Wandering Caravan (7 m). Each market has its own supply of Wood, Stone, Fiber, Squash and Leather. Buying depletes stock and selling replenishes it. Scarce goods fetch more. Stock resets daily. Refresh trade if a price changes.
- **Seal parcel** commits three of your goods to a delivery. Choose **Guide me** for directions and **Deliver** at the destination for Coins and six renown. You can finish one contract per game day. Parcels and mail survive a restart.
- **Season** lists the world's ten leading contributors. Earn renown for materials contributed to community works, deliveries and great or mythical boss victories. When at least two players qualify for a boss kill, each receives a bonus Lumen Crystal and Star Filament. The standings start over each season.

A civilization is also its members' guild. An officer can stake one **Guild Hall Site** on claimed land for 6 Wood. Members press **E** to contribute 80 Wood, 50 Stone and 6 Copper Bars between them. Use **E** at the finished hall for shared stores with four times a chest's capacity. Every member can deposit and withdraw.

On the start menu, **Check online** queries the entered game address, or the Main server if blank. It asks for the player count, capacity and game version over the game UDP port without logging in. A full, unreachable or older server may give no answer. This works independently of the HTTP world directory, which still needs its own public endpoint to list other internet worlds.

### The Living World • Phase 10 interface and quality of life

**I — Pack.** Choose **Try on in 3D** to preview an item on a separate character model. Select another piece to compare it with what you actually wear. The preview never equips anything. Defense changes are percentage points of damage prevented. Weapon comparisons show the change in damage per blow. Matching items already stack automatically and each tool keeps its wear.

Use **Favorite** or **Protect**, then select **Favorites** or **Protected** in the sort list to see just those items. A lock applies to every copy of the item by name on this PC. It catches accidental salvage, town and regional sales, sell offers, courier parcels, direct trade offers and manual chest deposits. You can still use, upgrade, craft with or lose the item. This is a local convenience, separate from ownership rules.

**Tab — Crafting.** Search by product, ingredient or station. Combine categories and **Ready only** with name, tier or favorites-first sorting. Choose **Make now** or **Queue × 1–10** before clicking a recipe. The number counts recipe runs. For example, two runs of the arrow recipe normally make ten arrows. Repairs and single-ownership recipes still run immediately. The server accepts up to five queued batches, checks your location, skills and materials for each run, and only spends supplies as it crafts. The queue continues with the window closed and stops on failure, death or disconnect. **Cancel queue** clears pending work.

**K — Field journal.** Also available from the pause menu. Search quests, saved waypoints, 23 bestiary entries and the resource index. Choose **Track** to guide the compass and minimap. Use **N** to name and place markers, or Shift-right-click to clear navigation. The north-up minimap shows towns in gold, custom markers in pink and party members in cyan. Rings indicate tracked goals. Six achievements record milestones locally across worlds. Favorites, locks and display settings also follow this PC.

**K → Display** toggles the minimap, quick slots, chat history, XP notices, larger prompts, high-contrast prompts, reduced damage flashes, inverted vertical look and gamepad input. Rebind the journal shortcut in Settings.

| Gamepad | Action |
| --- | --- |
| Left stick, click | Move, sprint while held |
| Right stick, click | Look, lock target |
| A / B / X / Y | Jump / dodge / interact / inventory |
| Left / right bumper | Block / attack |
| D-pad up / right / down / left | Map / journal / crafting / party |
| Start | Pause |
| In menus | Left stick moves the pointer, A clicks, right stick scrolls and B backs out of gameplay panels |

Keep a keyboard and mouse handy for text entry, specialized actions and dialogs.

### Fighting and war

Every blow is decided by the server, which knows where everyone is, what they carry, and whether they may fight at all.

- **Swings and stamina:** a swing costs 10 stamina and a bow shot 14. Sprinting spends the same stamina, so arriving out of breath matters. With too little you cannot swing.
- **Blocking:** hold the **right mouse button**. A blow or bite from the front does 30% of its harm and costs you stamina instead; with none left your guard breaks. You walk slowly and cannot swing while blocking, and stamina does not come back. Other players see your arm raised.
- **Perfect dodge** — If a wild strike lands during the first 0.18 seconds of your roll on the server, you have 1.8 seconds to hit that same attacker in melee. One counterstrike adds 50% of normal damage, on top of any combo bonus. Taking a wild hit closes the opening.
- **Emberhide bears** — Follow the glowing orange paw prints outside the starting region to find these copper-red bears. Their wild bites hit 25% harder. A wild kill pays 5 coins per region tier. Taming one keeps its coat and returns its bite to normal strength.
- **Attack warnings** — A curved mark points toward a nearby wild creature drawing back to strike. The mark contracts and turns red in the final 0.45 seconds of the animation. Step away or roll. The warning is an estimate, especially on a slow connection.
- **Dodge** — Press **Z** just before a wild animal or great beast strikes. The roll costs 24 stamina, protects for 0.45 seconds from server acceptance and has a 2.4-second cooldown. The mint ring around the crosshair counts down to readiness. Hold a direction to roll at sprint speed for the first 0.33 seconds. The roll offers no protection from players or their pets. Release your guard first and finish any swing, fishing or hauling. You cannot dodge while wading or rafting.
- **Melee combinations** — Land three melee blows on the same wild creature with the same weapon, at most 1.5 seconds apart. The third hit flashes gold and deals 35% extra damage before hide protection. A wild hit that you fail to dodge breaks the chain. The crosshair flashes and shows one pip per confirmed strike. This bonus does not apply to ranged attacks, pets or players.
- **Reading a blow:** a boar or wolf draws back for a little under half a second before it strikes. Step out of its reach in that time and it misses. An animal that is hit flinches and stands still for a moment. A blow, arrow, or spear from another player that you do not block staggers you: for 0.4 seconds you cannot strike and move at less than half speed.
- **A player's blow is drawn back too.** A blow at another player lands a moment after the click: 0.2 s with a sword, 0.3 s with a spear, 0.45 s with an axe, a quarter of a second with fists. The other player sees the arm go up and back over the shoulder for that time, which is when to raise a guard or step away: it lands only on someone still within reach. And a blow that staggers you while yours is drawn back stops yours from coming, so a sword gets in ahead of an axe. Blows at animals, trees, and buildings land at once, as before.
- **Bows:** craft a Bow and Arrows (five at a time), and press **Q** to loose one where you are looking. An arrow takes time to arrive and drops as it flies: about 30 cm at 15 m and over a metre at 30 m, so aim above a far mark and ahead of a moving one. Arrows work on animals too.
- **Weapons:** each kind is good at one thing.

  | | Time between blows | Breath a blow takes | Reach | What it is for |
  |---|---|---|---|---|
  | Sword (copper up) | 0.35 s | 8 | 3.5 m | The fastest, and the hardest hitting |
  | Spear | 0.55 s | 10 | 4.8 m | Reaches furthest, and can be thrown |
  | Axe | 0.7 s | 14 | 3.5 m | Wears down a raised guard, and breaks buildings in a war |
  | Fists | 0.45 s | 10 | 3.5 m | |

  **Hunting arts** apply to melee hits against wild creatures, including great beasts. Select a weapon on the wheel to use its technique even when carrying a stronger weapon. A successful technique displays its name. Percentages add to the usual chain and counter bonuses as a share of the base blow. Thrown weapons, players, pets and vault guardians use their usual rules.

  | Weapon | Technique | When it works | Extra damage |
  |---|---|---|---|
  | Flintwake Sword | First Spark | The creature has full health | 45% |
  | Tidecall Spear | High Tide | The creature is winding up an attack | 55% |
  | Choir Sword | Third Bell | Third consecutive hit | 60% |
  | Cinder Spear | Afterburn | Second consecutive hit | 35% |
  | Fang Spear | Winter Hunger | The creature has less than 25% health left | 40% |
  | Aurorite Sword | Northern Lights | Counter after a perfect dodge | 55% |

  Make the **Flintwake Sword** (48 damage) at a workbench with Crafting 5, 3 Flint, 2 Copper Bars and 1 Hardwood. The **Tidecall Spear** (53 damage) needs Crafting 12, 3 Salt, 2 Iron Bars and 2 Redwood. Both use the normal wear and repair rules. Select an ingredient in the pack to see what it helps make.

  **Campfire provisions** share the usual single meal effect. Eating another dish replaces it. Sitting at a table extends its duration.

  | Dish | Ingredients | Benefit |
  |---|---|---|
  | Bramble Jam | 4 Berries and 1 Squash | For 4 minutes each depleted bush gives one extra seed, even on a normal seed drop |
  | Delver Chowder | 1 Cooked Trout, 2 Mushrooms and 1 Salt | For 6 minutes the final swing on a tree or rock gives two extra pieces |
  | Moonlace Tea | 1 Glowcap and 2 Rimeberries | For 8 minutes each third consecutive weapon strike against wildlife restores 10 stamina |

  **Throwing a spear:** Q throws the spear in your hand. It is much slower than an arrow and drops a metre in the first 10 m, so it is for close marks unless you throw high. It lands a quarter harder than a thrust, takes three uses out of the spear, and then lies where it fell for five minutes; walk to it and press E to take it back. Anyone else can take it too. If you also carry a bow and arrows, Q looses an arrow unless you chose the spear with the mouse wheel.

  **An axe against a guard:** a blocked axe blow lets twice as much through as any other, costs the one blocking three times the breath, and wears their shield three times as fast.
- **Armor:** copper, iron, cobalt and star armor take 50%, 58%, 66% and 74% off blows and bites, against 40% for hide and 45% for leather. Chest armor starts on automatic selection. Hide and leather are the warmest chest pieces. A wooden shield (8 wood, 2 leather, 4 fiber) makes a raised guard stop 85% of a blow instead of 70%.
- **Against players** weapons do 60% of what they do to animals. A player killed by another drops a bag like anyone else.

Where you may fight another player:

- **Never** in a market town, never your own civilization's members, and never allies.
- **In the wilds,** anyone, except a newcomer: for their first three days a character cannot be attacked unless they attack someone first.
- **On claimed land,** only the two sides of a war that has begun.

War between civilizations:

- **Declaring** costs 100 coins from the treasury, and fighting begins a full day later. A town less than three days old cannot have war declared on it.
- **Breaking buildings:** once the war has begun, and only between 12:00 and 24:00, press **X** at a building on the enemy's land to strike it. An axe does its full damage and anything else barely marks it; for more than that, bring a siege engine. A wall takes 400, an outpost 800, a town hall 2,500, a gate 3,000, and a rampart 4,000. Damage that does not finish a building is made good at the start of each day. A broken chest spills what it held.
- **Siege engines** are built by a civilization's people (Tab, then Build; Building level 6), in the wilds or on their own land, and wheeled to where they are wanted. Each civilization may have two for each of its levels.

  ![A battering ram brought up to a town hall](docs/ram.png)

  ![A catapult as it throws: the arm is up and the stone is in the air](docs/catapult.png)

  | Engine | Costs | What it does |
  |---|---|---|
  | **Battering Ram** | 30 hardwood, 6 iron bars, 12 fiber | **Click** strikes the enemy building at its head for 150, once every second and a half, for 20 stamina. Takes 600 to break |
  | **Catapult** | 40 hardwood, 8 iron bars, 20 fiber, 4 hide | **Click** throws 6 stone the way it faces, 20 to 60 m: look higher to throw further, the prompt says how far, and a ring on the ground marks where the stone will come down. The stone goes over walls and does 120 to every enemy building within 3 m of where it lands, and hurts enemy players there. Eight seconds to wind back. Takes 450 to break |

  - **Wheeling one:** press **E** at it to take its shafts. It rolls ahead of you as you walk, at a slow walk, and turns as you turn. **E** again lets go, and so does walking away from it.
  - **Where it will go:** not into water, not into a market town, not through a wall, and not onto the land of a civilization you are neither at war with nor allied to.
  - **Whose it is:** only its civilization's people can wheel it, work it, or take it apart. Anyone at war with them can break it with **X**, at any hour and wherever it stands. In a war, an enemy's engine beaten below a third of its strength and left with nobody at its shafts can be captured: press **E** at it and it is your civilization's.
  - An engine weathers like a wooden wall. The battering ram that used to be carried can no longer be made; one left over from before does nothing, and sells for 60.
- **Winning:** break the enemy's town hall and their civilization is ended. Half its treasury goes to yours and the rest is left where the hall stood. What it held becomes yours: its outposts and the land round them, its ramparts, gates, and great forge, and its siege engines. Outposts taken this way do not count against how many you may build, though they add to your upkeep. An outpost of yours goes up where the hall stood, so the town round it is on your land: its doors and chests open for your people, and its houses are yours to keep or take apart. The people who lived there belong to no civilization and can found another elsewhere.
- **Ending it otherwise:** both leaders can agree to peace, or one can yield, which pays 30% of their treasury to the other and brings a three-day truce.
- **On a server, all of this goes by the real clock.** A game day lasts eight minutes, which is no use to a world that never stops: nobody should lose a town while asleep. So in a world run by `server.cmd` a day is a real day. War begins 24 real hours after it is declared, buildings can be broken only between 19:00 and 22:00 by the server's clock, damage is made good at the server's midnight, a truce and a new town's and a newcomer's protection last three real days, and upkeep falls due every seven. The civilization window (**C**) shows the war hours and what the server's clock says now, since players may be in other time zones. The sun and the day counter still go by the game's days.

### Dying, chests, and wear

![A chest beside what you carry](docs/chest.png)

- **Dying:** anyone near sees you fall where you stood, and your body lies there for a few seconds. You keep your skills, your tools, and your armor, and wake at your bed or the starting shore. Everything else you carried is left in a bag where you fell. The bag lasts five minutes and anyone can pick it up.
- **Chests:** build a chest and press **E** on it to move things in and out. What is in a chest stays there when you die. A chest holds 300 weight and cannot be taken apart until it is empty.
- **Whose chest:** a chest outside claimed land opens only for whoever built it and for the others of their civilization. Nobody else can open it or take it apart. On a civilization's land a chest is for its members.
- **Building in the wilds:** one player can have 60 pieces standing outside claimed land, and 2 more for each Building level after the first. Taking a piece apart makes room for another, and a message counts down the last few. There is no limit on a civilization's own land.
- **Weight:** everything has a weight, shown under your inventory. There is no limit on what you carry: a full pack never slows you. Weight still matters for what fits in a chest or the bank.
- **Wear:** tools, the fishing rod, and armor wear out with use and then break. A stone tool lasts 120 swings and a star one 700; the inventory shows what is left once something is worn. Open the menu to repair anything worn for half its materials, at a workbench for metal tools.
- **Night:** it is dark from about seven in the evening to five in the morning, dark enough that away from a fire, a town's lanterns, or a torch you see little but shapes.
- **Shadowcats:** a big black cat that is out only at night. It sees you from 24 m, further than a wolf, and runs faster than you can sprint, so it cannot be outrun; it bites for 20, against a wolf's 13. Its pale green eyes glow, and are seen before the rest of it. Like a wolf it will not come at a campfire or a lit torch unless you have hurt it. It hunts alone, makes no sound until it charges, cannot be tamed, and at first light is gone until the next night. It is found away from where new players begin, like wolves, and gives 2 meat and 3 hides.

  ![A shadowcat by day, as it is never seen in play](docs/shadowcat.png)

  ![The same shadowcat at midnight: two green eyes](docs/shadowcat-night.png)

- **Animals of the regions:** deer, boars, wolves, and shadowcats are found everywhere. Eight more each keep to two regions, or one:

  | Animal | Where | What it does |
  | --- | --- | --- |
  | Hare | Meadowlands, Deepwood | Harmless. Bolts from 11 m and runs faster than you sprint; one blow kills it. 1 meat, 1 hide. Eats berries; tame after 2 |
  | Bear | Deepwood, Red Hills | Slow, and takes a great deal of killing. Its blow is for 18 and takes 0.7 s to come, longer than any other animal's, so there is time to step back or raise a shield. Fire and torches do not keep it off. 5 meat, 3 hides. Eats meat or fish; tame after 6 |
  | Ram | Red Hills, Ironmoor | Leaves you alone unless you come within 5 m or hurt it; then it butts for 16. 3 meat, 2 hides. Eats berries; tame after 4 |
  | Elk | Ironmoor, Starfall Peaks | A deer a third bigger, always antlered, and harmless. 5 meat, 2 hides. Eats berries; tame after 4 |
  | Snowcat | Starfall Peaks | A white cat that hunts by day as well as night. Sees you from 18 m, runs faster than you sprint, bites for 18. A fire or a lit torch keeps it off. 2 meat, 3 hides. Cannot be tamed |
  | Mossback | Meadowlands, Deepwood | A great, slow, shaggy grazer in herds of three, with a beard, a boss of curled horn, and moss, ferns, and mushrooms growing on its back. Harmless, and slow to take alarm; it takes some killing. 6 meat, 3 hides. Eats berries; tame after 5 |
  | Lanternstag | Ironmoor, Starfall Peaks | A pale stag in herds of three, with tall antlers whose every point ends in a bead of cold light, so a herd is seen at night as a drift of small lamps. Harmless and quick to bolt. 3 meat, 2 hides. Eats berries; tame after 5 |
  | Emberdrake | Red Hills | A ground drake with ember-red wing sails that flex as it runs, long and low, in dark scales that glow like embers along the belly, with a crest of spines and swept-back horns. Lives alone, sees you from 13 m, bites for 17. A fire keeps it off. 3 meat, 2 hides. Eats meat or fish; tame after 7 |

  Like the others, each is tougher the further out its region is, so these figures are the least each can be.

  ![A ram](docs/ram.png)

- **Sky visitors** — Look up at the shipwrecks to see pairs of Sunfins, orange rays with glowing tails. Four turquoise Veilwings circle each ruin and hollow. Try The Heron, Oldwall and Fox Hollow in the Meadowlands. These ambient creatures have no collision, combat or loot. Each flock shares a mesh and follows a local flight path without adding network or save records.
- **Identifying the guardians** — Old Tusk has tall hooked tusks, the Red Mother has a fiery mane, Grey Horn has a second pair of horns and the Pale Hunter has a fan of icy cheek blades. In the vaults, brass chimes flank the Bell Keeper and volcanic spires rise behind the Ash Regent.

- **The great beasts:** there are four, one each in the Deepwood, the Red Hills, Ironmoor, and the Starfall Peaks. Each keeps to a lair marked by a ring of seven tall stones, well away from any town, and follows nobody more than 40 m from it.

  | Beast | Where | Health | Its blow | What it leaves | What is made of it |
  | --- | --- | --- | --- | --- | --- |
  | Old Tusk, a boar | Deepwood | 6,000 | 30 | Great Tusk | Tusk Knife: three more hides from every body skinned |
  | The Red Mother, a bear | Red Hills | 8,000 | 38 | Red Pelt | Red Mantle: warmth lost 85% slower |
  | Grey Horn, a ram | Ironmoor | 10,000 | 46 | Great Horn | Horn Shield: a raised guard stops 91% of a blow |
  | The Pale Hunter, a cat | Starfall Peaks | 13,000 | 55 | Pale Fang | Fang Spear: hits for 110, the hardest-hitting weapon there is |

  What makes one a fight for several players:

  - **Its hide turns a blow from in front.** Anything that lands from within about seventy degrees of where it is facing, an arrow or a thrown spear as much as a sword, does a quarter of its harm. It faces whoever is nearest, so a player alone is always in front of it. With two or more, one holds its eye while the others strike its sides and back.
  - **It mends as it fights**, by 45 health a second for Old Tusk up to 95 for the Pale Hunter, which is more than one player of its region takes off from in front. Left alone it mends five times as fast, and with nobody anywhere near it is whole again at once.
  - **It hits everyone near it at once.** It draws back for 0.9 s, longer than any animal, and then strikes every player within about 3 m, whichever way they stand. That is time to step back or raise a guard. A spear reaches it from outside that.
  - Fire and torches mean nothing to it, it cannot be fed, and tame animals will not go near it.

  When one dies the whole island is told who killed it. Whoever struck the last blow gets the meat, and they and everyone who did at least a twentieth of the harm get its trophy. It is back at its lair half an hour later. Mending something made from a trophy never asks for another trophy.

  ![The Red Mother, with one of the stones of her lair behind her](docs/red-mother.png)

  ![The Pale Hunter in the ring of stones](docs/pale-hunter.png)


- **Wolf packs:** wolves live in threes round a den, and when one starts a hunt the others near it join in. While you feed one, the rest hold back and watch.

### Regions

![The Red Hills](docs/red-hills.png)

The island is about two and a half kilometres across, sixteen times the area it used to be, and split into five regions. It holds about 23,000 trees, rocks, and bushes and 1,150 animals, 90 of them out only at night. Sprinting from the first town to the far north takes about four minutes. You start in the south, and each region further from there is hillier, richer, and more dangerous. Woods are thick in some places and open in others, and thickest in the Deepwood. The top-left corner of the screen shows the region you are in and the way you are facing; north is always towards the better regions.

| Region | Found there | Animals | Cold |
| --- | --- | --- | --- |
| Meadowlands | Wood, stone | Ordinary | No |
| Deepwood | Hardwood, copper ore | Hardy | No |
| Red Hills | Redwood, iron ore | Fierce | No |
| Ironmoor | Ironwood, cobalt ore | Dire | Chilly day and night |
| Starfall Peaks | Elderwood, star ore | Elder | Freezing day and night |

![Starfall Peaks](docs/starfall-peaks.png)

- **Resources:** four in ten trees and rocks everywhere are ordinary. Most of the rest are the region's own tier, and a few are from the regions before it.
- **Animals:** each region's animals have more health, bite harder, and are a little bigger than the last. An elder wolf has nearly four times the health of an ordinary one and bites three times as hard. They give more meat, hide, and Hunting and Skinning experience, and they come back in their own region.
- **Cold:** in Ironmoor and Starfall Peaks you lose warmth all the time, on top of night, rain, and water. A roof halves it, hide armor halves it again, and a campfire still warms you.

### The moons, and the star skiff

![A star skiff built outside Southport](docs/skiff.png)

Far out across the dark lie three moons, each a world of its own about 770 metres across. Nothing walks or sails there: the only way is a **star skiff**, a ship with a sail of light and a star caught at its stern, built from the menu (Tab, Build) like a campfire or a chest.

| Moon | What it is like | Found there | Animals | Cold |
| --- | --- | --- | --- | --- |
| **The Ember Moon** | Black ash split by veins of fire, a great burnt cone with a crater, and a sea of fire that burns whoever wades into it. No rain ever falls there, and its nights are as warm as its days | **Emberglass** in its rocks, **Cinderbloom** among its bushes | Ashen emberdrakes, boars, wolves, rams (as tough as the Red Hills') | None |
| **The Glimmer Moon** | Always in dusk under a violet sky: thick violet woods, still glowing pools, and rose-lit mushrooms everywhere | **Lumen crystal** in its rocks, **glowcaps** among its bushes (they can be eaten) | Glimmer lanternstags, mossbacks, shadowcats, deer, hares (as tough as Ironmoor's) | Barely |
| **The Rime Moon** | Snow that never leaves, ridges of ice, and curtains of green light across the sky all night | **Aurorite** in its rocks, **rimeberries** among its bushes | Rime snowcats, elk, rams, bears, wolves (as tough as the Starfall Peaks') | Freezing day and night |

Over half of each moon's bushes and plain rocks are its own kind, and its trees and ore are of the best tiers. Everything there glows in the moon's own colour: ember-red, rose-violet, and aurora green.

- **Building a skiff:** 30 ironwood, 12 cobalt bars, 4 star bars, 6 leather and 20 fiber, with Building level 10. It goes anywhere a campfire could.
- **Flying:** aim at it and press **E**. The list shows each world it can reach, what the trip burns, and what it still needs. **Fly** carries you, and anyone of your party within 9 metres of it, to the moon; the skiff sets down there with you, by the moon's waystone the first time and where it last stood after that. Fly it again to come home. Only whoever built it, or the people of their civilization, can fly it. Tamed animals stay behind.
- **Starfuel:** a trip out burns 2 starfuel to the Ember Moon, 3 to the Glimmer Moon, and 4 to the Rime Moon. The way home to the island costs none. Starfuel is made at a furnace from 1 star ore and 2 coal (makes two), or, on the far side, from 1 emberglass and 2 cinderbloom (makes three).
- **Fittings:** each lets a skiff fly one moon further, and is made of what is found on the moon before it. Fit them from the skiff's list.

  | Fitting | Made of | Opens |
  | --- | --- | --- |
  | None | | The Ember Moon |
  | Emberglass keel | 16 emberglass, 4 star bars | The Glimmer Moon |
  | Lumen sails | 16 lumen crystal, 8 glowcaps, 4 star bars | The Rime Moon |

- **Waystones:** each moon has one, a ring of standing stones round a pillar of light. Press **E** at the pillar to go home at once to your bed or your town, and your skiff comes home after you. If you die on a moon you wake in your bed or your town as always, and your skiff comes home after you too. So nobody is ever stranded.
- **Aurorite sword:** 6 aurorite, 2 star bars and a leather at a workbench make a blade that hits for 124, harder than anything made on the island.
- Building, chests, beds and civilizations work on the moons as they do at home. The map is of the island only.

| The Ember Moon at night | The Glimmer Moon | The Rime Moon |
| --- | --- | --- |
| ![The Ember Moon](docs/ember-moon.png) | ![The Glimmer Moon](docs/glimmer-moon.png) | ![The Rime Moon](docs/rime-moon.png) |

### Mini planets

![Thalane, a Legendary rime world, at night](docs/planet-night.png)

Beyond the moons lie 256 mini planets, each about 320 metres across, and each belongs to whoever holds its NFT. The planets are this world's own collection on BOING (see "BOING wallets"). Planet No. 7 is the NFT whose token id is 7. Whoever holds it, in their game wallet or in a wallet they linked at the bank, can fly a star skiff there. Nobody else can.

- **Getting there:** the skiff's list shows **Your planet** for each one you hold. A trip there burns 1 starfuel and needs no fitting. Your party comes with you as it does to a moon. The way home is free, and the planet's waystone takes you home as a moon's does. What you hold is read from BOING at most once a minute, so a planet bought or sold shows up in the skiff's list within a minute.
- **Rarity:** each planet has a rarity, and a rarer planet is richer. Each planet also looks like one of the three moons (ember, glimmer or rime) and has a name of its own. All of this comes from the planet's number alone, so it is the same in every game and anyone can check it on the chain. `node mint-planets.mjs --list` in `tools/boing-sidecar` lists every planet.

  | Rarity | Planets | Best trees and rocks | Yield per swing | Grows back | What its bushes and rocks give |
  | --- | --- | --- | --- | --- | --- |
  | Common | 111 | Tier 3 | ×1 | As on the island | Its moon's mineral and plant now and then, flint, coal, salt, mushrooms |
  | Uncommon | 79 | Tier 4 | ×1.25 | 20% sooner | More of its moon's mineral |
  | Rare | 41 | Tier 5 | ×1.5 | 40% sooner | Mostly its moon's mineral, and some **Starheart** |
  | Epic | 19 | Tier 5, most of them | ×2 | 55% sooner | Every moon's minerals and plants, and more Starheart |
  | Legendary | 6 | Tier 5, nearly all | ×3 | 70% sooner | Every moon's minerals and plants, and the most Starheart |

- **Starheart** is found only on Rare, Epic and Legendary planets. At a furnace, 1 Starheart and 1 coal make 5 starfuel.
- **Safe to farm:** no animals live on the planets. Building, chests, beds and campfires work there as they do on a moon, and what you build stays with the planet. If the NFT changes hands, the new holder can fly there, and anything you built there is still yours.
- **Getting one:** planets are sold on the site's [mint page](site/mint.html). The buyer pays in BOING with Boing Express, and a planet nobody holds yet is drawn at random and minted to the wallet that paid, so its rarity is a surprise. Whoever runs the world can also give planets away. Nothing is sold in the game itself. See the sidecar's [README](tools/boing-sidecar/README.md#mini-planets).

| Luux, an Epic ember world | Ulvos, a Rare glimmer world | Thalane by day |
| --- | --- | --- |
| ![Luux](docs/planet-ember.png) | ![Ulvos](docs/planet-glimmer.png) | ![Thalane by day](docs/planet-day.png) |

### Found in one region only

![Mushrooms in the Deepwood](docs/mushrooms.png)

Four regions each have a plant of their own, and three a mineral. About four in ten of a region's bushes are its plant in place of berries, and about four in ten of its plain rocks are its mineral in place of stone. The Meadowlands have neither. They are picked and mined like berries and stone, with no skill or tool needed, and a pickaxe doubles the mineral.

| Region | Plant | Good for | Mineral | Good for |
| --- | --- | --- | --- | --- |
| Deepwood | Mushrooms | Eaten as they are; **Mushroom Soup** (3 and a berry, at a campfire): breath comes back faster for eight minutes | Flint | Carried when making arrows, one is used up and ten arrows come out, not five |
| Red Hills | Fireroot | **Fireroot Stew** (2 and a cooked meat, at a campfire): the cold bites half as hard for ten minutes, twice as long as stew | Salt | **Salted Meat** (1 and a raw meat, anywhere): makes two, light, and more filling than cooked meat |
| Ironmoor | Moorflax | **Poultice** (2 and 2 berries): mends 100, more than a salve | Coal | Carried when smelting, one lump is burned and two bars come out, not one |
| Starfall Peaks | Frostbloom | **Bloom Tea** (2 and 2 berries, at a campfire): breath comes back faster and sprinting costs less for ten minutes, twice as long as a roast | None | |

The town pays more for them than for berries or stone: 5 for mushrooms, up to 80 for frostbloom. Since nobody can gather all of them near home, they are things to carry between regions and to offer at the exchange.

![Salt in the Red Hills](docs/salt.png)

### Skills and tiers

![Skills beside the craft and build lists](docs/skills.png)

Everything you do trains one of eleven skills, each from level 1 to 99. Early levels come quickly and each later one costs about a tenth more than the last. Skills are saved with your character and are never lost. Press **Tab** to see them; the skill you are training shows at the top of the screen as you earn experience.

| Skill | Trained by | What it does |
| --- | --- | --- |
| Woodcutting | Chopping trees | Opens better trees at 15, 35, 55, and 75 |
| Mining | Mining rock and ore | Opens better ore at 15, 35, 55, and 75 |
| Foraging | Picking bushes | One more berry per bush every 20 levels |
| Fishing | Landing fish | Opens bigger fish at 15, 35, 55, and 75 |
| Hunting | Killing animals | More meat from a kill at 20 and 50 |
| Cooking | Cooking at a campfire | A growing chance of an extra portion |
| Crafting | Crafting and smelting | Opens better tools at 5, 12, 25, and 40 |
| Building | Placing pieces, more for dearer ones | Windows and doors at 3, stairs at 5, stone walls at 8, iron doors at 12; three quarters back from taking apart at 10 |
| Taming | Feeding animals | Animals need one meal fewer from 20 |
| Combat | Hitting animals | 1% more damage per level |
| Skinning | Skinning bodies, tanning hides, and leather work | One more hide from a body at 20 and 50 |

![A furnace, a workbench, and a copper axe](docs/tiers.png)

There are five tiers of material:

| Tier | Tree gives | Rock gives | Fish | Tools | Level |
| --- | --- | --- | --- | --- | --- |
| 1 | Wood | Stone | Fish | Stone | 1 |
| 2 | Hardwood | Copper ore | Trout | Copper | 15 |
| 3 | Redwood | Iron ore | Pike | Iron | 35 |
| 4 | Ironwood | Cobalt ore | Sturgeon | Cobalt | 55 |
| 5 | Elderwood | Star ore | Deepfin | Star | 75 |

- **Where:** each tier belongs to a region; see Regions above. Better trees have differently coloured leaves, and ore shows as coloured nuggets in the rock.
- **What you need:** the skill level, and an axe or pickaxe at most one tier below. A stone axe chops hardwood; a copper axe chops redwood. A tool of the same tier or better doubles what you get.
- **Metal tools:** build a **furnace** to smelt two ore and one wood into a bar, and a **workbench** to make an axe, pickaxe, or spear from bars and that tier's wood. You must be standing close to them.
- **Fish:** half the time you hook the best fish your Fishing level allows and your rod will hold. Better fish ask for more keys with less time for each.
- **Rods:** the plain fishing rod holds only the plainest fish. A copper, iron, cobalt, or star rod, made at a workbench from one bar, three of that tier's wood, and three fiber, holds the fish of its tier and below, and lasts longer: 60 casts for the plain rod, 100 for copper, up to 350 for star.

### Places to find

![A wreck on a lake shore, with its strongbox](docs/wreck.png)

Twenty places are set out across the island, the same in every game: an old camp, a ruin, a wreck, and a hollow under great stones in each of the five regions. Walking into one shows its name, and the clock shows it while you are there.

- **The strongbox:** each place has one. Aim at it and press **E** to search it. It holds coins, 30 for each tier of its region, and goods of that region: dried meat and leather at a camp, stone or metal bars at a ruin, wood and fiber at a wreck, ore and hides in a hollow. Searching also trains Foraging.
- **Once each:** every player can search every strongbox once. Nobody can empty one before you.
- **Hidden vaults** — Search the strongbox at the Meadowlands or Red Hills hollow, then press **E** at the glowing pillar to the left of the box. This works independently of Moonfall. Each vault has three connected rooms. In the Hall of Seals, touch the three seals with **E** in ascending order of the diamonds on one face. A wrong choice resets the sequence. Follow the arrows north through the gate. You can always backtrack to the south pillar in the first room and press **E** to leave.
- **The Sunken Choir** — In the Resonant Hall, ring all three bells with **E** within seven seconds. Each has a different note and a glowing ring when active. If time runs out, retry the bells without repeating the seals. Enter the final room to wake the guardian. Strike the Bell Keeper with a melee weapon using left click. When the red ring contracts, roll through the impact or step outside the gold boundary. The first victory awards the Choir Sword (88 damage).
- **The Cinder Court** — In the Linked Forge, press **E** at a brazier to switch it and every brazier connected to it by a glowing line. Light all three at once to open the arena. The Ash Regent strikes harder. Below half health it alternates full blasts with attacks that spare the inner circle. Watch the top of the screen for the safe area. The first victory awards the Cinder Spear (109 damage).
- **Vault rewards and recovery** — Each character fights independently. The first win in each dungeon also grants glowcaps, which can be earned again once each game day. A town smith can mend the weapons before they break. Leaving or disconnecting resets the encounter. Rejoining starts outside the entrance. If you die below, your bag appears outside that hollow.
- **Moonfall** — Each game day, one of the five hollows sprouts blue and green crystals. Press **N** for a regional clue. Once you know the hollow, its map symbol gets a mint ring. Shift-click the symbol to follow your guide. Within 100 metres, the compass automatically points to the Moonfall strongbox if you have no other destination. It changes from a search prompt to a claim prompt near the box and disappears after collection. Search its strongbox normally, close the note, then press **E** on the box to claim the floating shard. If you searched it earlier, you can claim it straight away. Each character can collect one glowcap and 8 coins per region tier once per game day. The event moves at midnight on the island clock, including in worlds that use real days for wars.
- **Something to read:** searching opens what is written at the place, a line or two left by whoever was there. Press **E** on the strongbox afterwards to read it again.
- **One leads to the next:** a note in each strongbox tells of the nearest place you have not heard of, and which way it lies. A new character begins having heard of the one nearest their town, and is told so on arriving.
- **The map** shows the places you have heard of or walked up to in outline, and those you have searched filled in, each by name.
- **Each region's look:** mossed in the Deepwood, red stone in the Red Hills, cold grey on the Ironmoor, and pale under snow in the Starfall Peaks. No two of a kind are quite the same shape.
- Nothing can be built within 14 m of a place, and no tree, rock, or bush grows within 8 m of its middle.

![A ruin in the Meadowlands](docs/ruin.png)

![The Star Chapel, a ruin under snow in the furthest region](docs/chapel.png)

### Rare finds

![An old compass, found in a strongbox](docs/compass.png)

Seven things cannot be made by anybody. They are only found.

| Thing | Found | What it does while you carry it | The town pays |
| --- | --- | --- | --- |
| Old Compass | Strongboxes in the Meadowlands | The map uncovers twice as far round you | 150 |
| Quiet Charm | Strongboxes in the Deepwood | Animals notice you from a third less far | 250 |
| Ember Stone | Strongboxes in the Red Hills | Falling rain and snow do not chill you | 400 |
| Lodestone | Strongboxes on the Ironmoor | One more from every rock you mine | 600 |
| Star Shard | Strongboxes in the Starfall Peaks | Your breath lasts longer and comes back faster, as after a dish for the legs | 900 |
| Pearl | About one catch in thirty, fishing anywhere | Nothing: it is worth money | 60 |
| Uncut Gem | About one rock in eighty, mined with a pickaxe | Nothing: it is worth money | 140 |

- **Not every strongbox has a relic.** About one in four does, and which ones depends on your character's name, so two players searching the same places come away with different things. Some characters will find two of one relic and none of another.
- Since a strongbox can be searched once, the only other way to a relic you did not find is another player: all seven can be traded and offered at the exchange.

### The map

![The map early on: most of the island not yet seen](docs/map.png)

The map (**N**) begins dark. A new character knows the country about 220 m round where they start, and the rest is uncovered as they travel, about 110 m to every side. What a character has seen is kept with them.

- **Always shown:** the market towns, since everybody knows where they are, and the places you have heard of.
- **Hidden until you have been there:** the land itself, and whose land it is. Claimed land under the dark is not drawn.
- **Your bed** is marked once you have built or chosen one.
- **Your bag:** if you die, the bag you dropped is marked until it is picked up or rots.
- **Navigation** — Shift-click the map to follow a temporary destination. Click near a visible town, landmark, bed, dropped bag or marker to use its exact location. Close the map to see a turning arrow and distance. The line shows a straight bearing across the island, so you still need to find a safe way around obstacles. The guide pauses on moons and clears within six metres, when you Shift-right-click the map, or when you leave the world. Saved markers stay in place.
- **Your own markers:** type a name and click the map, or press **Mark where I stand**. Right-click a marker to take it off. You can have twelve, with names up to twenty letters. Only you see them.

### Rafts

![On a raft on a lake in the Deepwood](docs/raft.png)

A raft is made at a workbench from 24 wood and 12 fiber, and carried like anything else. It weighs 10, so it is a load on land. Walk into water more than about a metre deep with one and you are riding it.

- **Fast:** a raft goes at 6.2 m a second, between a walk and a sprint and more than twice as fast as swimming.
- **It bears the load:** whatever you carry, the raft goes at the same pace. It is the way to move more than you can walk with.
- **Dry:** you are out of the water, so it does not chill you.
- **Fishing:** a line cast from a raft waits about six tenths as long for a bite.
- Where the water shallows you step off and are carrying it again. Others see a raft under anybody standing on deep water.

### Fishing

![Fishing: press the keys in order](docs/fishing.png)

Craft a fishing rod, aim at open water a few steps out from the shore, and press **E** to cast. After a few seconds a fish bites and a row of 4 to 7 letters appears. Press them in order before the bar runs out. A wrong key or running out of time loses the fish; a run of 6 or 7 keys is a big fish worth two. You cannot walk while the line is out; Esc, a click, or a movement key reels it in. Wolves will also take raw fish when you are taming them.

### Weather

![Rain over a player-built house](docs/rain.png)

The weather turns every few minutes, and in multiplayer everyone gets the same. After a clear spell comes one of three:

- **Rain** (about half the time): the sky greys over, the haze thickens, and rain falls everywhere except under a roof. It chills you and waters garden plots.
- **A storm** (about a quarter): darker, with driven rain, wind, lightning, and thunder, and colder than rain. **It puts out campfires that have no roof over them.** A dead fire gives no warmth, cooks nothing, and keeps no animal away. Relight it with **E** and one piece of wood; in a storm it will only catch under a roof.
- **Fog** (about a quarter): you cannot see far, and neither can the animals, which notice you from half as far.

### Seasons

![Winter in the Red Hills, with snow falling](docs/snow.png)

A year is twenty days: five each of spring, summer, autumn, and winter. The season is shown beside the day.

| Season | Snow lies and falls in | Nights |
| --- | --- | --- |
| Spring | Starfall Peaks | As usual |
| Summer | Starfall Peaks | Half as cold |
| Autumn | Ironmoor and beyond | As usual |
| Winter | Red Hills and beyond | Half as cold again |

- **Where snow lies,** the ground is white, what falls is snow, not rain, and the ground itself chills you a little day and night. Snow does not water a plot.
- **A storm there is a blizzard:** the coldest weather there is, and nearly as blinding to you as fog.
- The Meadowlands and the Deepwood never see snow.

![Fog in the Meadowlands](docs/fog.png)

### Animals after their kind

![A herd of deer in the Deepwood](docs/herd.png)

- **Herds:** deer go in fives, and rams and elk in fours. Each herd has ground of its own and stays within about 45 m of it, and each animal keeps within about 10 m of the herd's leader. Startle one deer or elk and the whole herd bolts. Come too close to one ram and the rest of its herd turns on you as well.
- **Wolf dens:** each pack of three has a den: three boulders over a dark hollow, with bones lying about. By day the pack keeps within 35 m of it. By night it ranges 90 m.
- **Bear dens:** every bear has a den of its own and keeps within 30 m of it by day. **By night, and all winter, it goes home and sleeps.** A sleeping bear notices only what comes within about four metres and is not sneaking, so it can be crept past. Hurt it and it is awake.
- **Tracks:** hoof prints, paw prints, and a bear's broad prints lie on the ground up to 150 m out from each herd's ground and each den. Walk over some and you are told what left them and which way they lead; each lot points to the next one nearer in, and the last points home.
- Boars, hares, shadowcats, and snowcats live alone and go where they like, as before.

![Wolf tracks](docs/tracks.png)

### Sound

There are no audio files: every sound is built from filtered noise and simple tones when the game starts (`src/sounds.gd`).

- **Around you:** wind all the time, rain (duller under a roof), waves near the shore, birds on dry days, and crickets on dry nights.
- **In the world:** chopping, mining, falling trees, building, campfires, other players' footsteps, and animals. These come from where they happen and fade with distance.
- **Animals:** wolves growl and boars grunt as they start a charge, hurt animals cry out, boars grunt now and then, and wolves howl at night.
- **Yours alone:** your own footsteps (grass, planks, or water), swings, eating, drinking, crafting, and the fishing cues. Each right key while fishing rings a little higher than the last.

Press **M** to turn sound off and on.

### Taming

![A tamed wolf](docs/tamed-wolf.png)

Aim at a wild animal and press **E** to feed it. Deer and boars eat berries; wolves eat meat, raw or cooked. A deer needs 3 meals, a boar 4, and a wolf 3.

- An animal that is eating does not bite or run, so keep the food coming. It takes about three seconds to finish each meal.
- Deer bolt from anyone moving at walking speed. Hold **Ctrl** to sneak up on them.
- A tame animal follows its owner and shows their name. Press **E** on your own animal to make it stay or follow again. One told to stay guards that spot: it fights only what comes within 7 m of it, and walks back there afterwards.
- Tame boars and wolves attack wild boars and wolves that come close, and their owner gets the meat. The body is left for anyone to skin.
- **In a war, a tame boar, wolf, or bear fights beside you.** It goes for any player of a civilization yours is at war with who comes within 9 m of it (7 m of its spot, if it was told to stay), draws back, and bites as hard as a wild one. Those enemies can strike it in turn, and one that is killed is nobody's any more: its owner is told who killed it. It does this only while its owner is in the game, never in a market town, and never to a newcomer who has fought nobody.
- Outside a war, tame animals cannot be hurt by players and hurt no player. An animal whose owner is out of the game is still theirs, and stands where it is until they come back.

## Running it

On Windows, double-click `play.cmd`, or run it from a terminal in this folder:

```
.\play.cmd
```

Add `--editor` to open the project in the Godot editor instead. If `godot` is on your PATH, `godot --path .` also works.

On Windows the game draws with Direct3D 12. With Vulkan, on the PC it is made on (an NVIDIA RTX 5060 Ti), the graphics driver froze or crashed the game after some tens of seconds in an ordinary stretch of forest, about six times in ten in the test that found it; with Direct3D 12 it did not in ten runs. To use Vulkan anyway, start Godot with `--rendering-driver vulkan` before the `--`.

### The desktop app

Players do not need Godot.

**About the name.** The game was called "Survival Game" until it was named Hollowmere: Embers & Moons. Players see the new name; a few things behind the scenes keep the old one on purpose, so that existing installs keep updating and keep their saves: the download file names (`SurvivalGame-...`, which the updater asks for), `SurvivalGame.exe`, the save folder (`Survival Game`, set by `config/custom_user_dir_name` in `project.godot`), the installer's registry keys, the macOS bundle id, the LAN and server-list tag `survival-game`, the repository, and the website's address. An installed copy from before the rename is updated in place and its Start and desktop shortcuts are swapped for ones named Hollowmere. The BOING sidecar still says "Survival Game" unless `BOING_GAME_NAME` is set (see `tools/boing-sidecar/README.md`), because collections already deployed and planets already minted carry that name. `.github/workflows/release.yml` exports the game on GitHub and packs it four ways:

| File | For |
|---|---|
| `SurvivalGame-Windows-Setup.exe` | Windows: installs for this user (no administrator rights), adds the game to Start and, if chosen, the desktop, and can be removed from Settings, Apps |
| `SurvivalGame-Windows.zip` | Windows without installing: unzip and run `SurvivalGame.exe` |
| `SurvivalGame-Linux.tar.gz` | Linux (x86-64): unpack and run `SurvivalGame.x86_64` |
| `SurvivalGame-macOS.zip` | macOS 11 or later, Intel and Apple Silicon: unzip and open `Hollowmere.app` |

Every pull request and push to main builds them; they are under "Artifacts" on the run in the Actions tab. To make a release, push a tag (`git tag v0.2.0` then `git push origin v0.2.0`), or on GitHub open Releases, "Draft a new release", type a new tag such as `v0.2.0`, and publish it; the files are added to it a few minutes later. The release is named after the tag, which also sets the version the game and installer report. A tag with a dash, such as `v0.2.0-beta`, makes a pre-release.

The newest release is always at `https://github.com/chiku524/survival-game/releases/latest/download/` followed by the file name, for example [SurvivalGame-Windows-Setup.exe](https://github.com/chiku524/survival-game/releases/latest/download/SurvivalGame-Windows-Setup.exe). The website links there.

**Updates:** each time the installed game starts, it asks GitHub for the newest release's version (`version.txt` beside the downloads). If that is newer, it says so, downloads it, puts it in place of itself, and starts the new one; this takes a minute or so. The installer is run quietly for a copy that was installed, and for the zip, Linux, and macOS builds the files are replaced directly. With no internet, or if anything goes wrong, the game starts as it is. Running from `play.cmd`, a server, and the self-tests never update; `-- --no-update` turns it off for one start, and `-- --update-from=URL` takes the version and files from somewhere else, for trying an update out.

**Closing:** closing the window, or Quit, saves the world and ends the game. If something still holds it open 20 seconds later, it is ended anyway, so it never lingers without a window.

The builds are not signed with a paid certificate, so Windows SmartScreen says "Windows protected your PC" the first time (click "More info", then "Run anyway"), and macOS says the app is from an unidentified developer (right-click it, choose Open, then Open again).

The installed game keeps its worlds, characters, and settings in the same place `play.cmd` does (`%APPDATA%\Godot\app_userdata\Survival Game` on Windows), so both see the same saves, and uninstalling or updating never deletes them. Command-line options work the same way: `SurvivalGame.exe -- --host --name=Sam`. `Start server.cmd`, next to the game and in Start, runs a server with nobody playing on it, as `server.cmd` does.

To export by hand, install Godot's export templates (Editor, Manage Export Templates) and use Project, Export; the three presets are in `export_presets.cfg`. The installer script is `installer/windows.nsi` (NSIS).

### Checking that it still works

`test.cmd` runs every self-test and prints PASS or FAIL for each, with the reason for a failure. It takes about fifteen minutes and opens no windows you need to touch.

```
.\test.cmd
.\test.cmd items,war
```

The runners select loopback ports for the test game and its list of worlds so you can keep hosting on the regular ports. On Windows the two-player tests wait for the host to load before starting the client.

Run `python tools/check_shutdown.py PATH_TO_GODOT` to test scheduled shutdown without touching a real save. It keeps stdin open, asks the server to stop by file, reloads its temporary world, then checks a second stop. Use the regular Windows executable for this test.

The second form runs only the tests named. One of the tests, `crowd`, joins a server as 25 stand-in players. What each test must print is listed at the top of `tools/test.ps1`.

On Linux or macOS, `tools/test.py` does the same, reading the same list from `tools/test.ps1`. Set `GODOT` to where Godot is if it is not on the path as `godot`. On a machine without a screen, use Xvfb and software OpenGL. The optional on-demand mode draws screenshots at the requested capture points while the simulation runs in real time.

```
python3 tools/test.py
python3 tools/test.py items war
GODOT=~/godot/godot TEST_RENDERING_DRIVER=opengl3 xvfb-run -a python3 tools/test.py --render-on-demand --jobs 1 --limit-scale 3
```

Main pushes and pull requests run a quick selection including the menu wheel, party and construction regressions. Nightly and blank manual runs divide the full registry across four parallel GitHub runners. Each runner processes one case at a time with a 150-minute job limit. A failure in one group leaves the others running. Use **Run workflow** with specific test names for a single targeted group.

To reproduce the first group locally, run `python3 tools/test.py --shard 1/4 --jobs 1 --render-on-demand`. Add `--list` to inspect the group. Each group takes every fourth test from its position in registry order. Omit on-demand rendering for continuous visual testing.

## Character and landscape detail

A gear dye also colours the travel cloak. Clearing the dye restores the character's original cloth colour. In third person the traveller settles into a walk, adjusts foot height across a slope and bends on landing. Swimming and the expedition climb use alternating strokes. Gathering uses a cross-body chop for trees, an overhead strike for stone and a short reach for bushes. These poses leave tool selection, stamina and server hit timing unchanged.

Island vegetation changes with the season. Look for spring pollen, copper autumn leaves, pale winter crowns and fireflies at dusk. Grass parts around you and the nearest visible traveller within 22 metres, and moving through the shallows leaves rings in the foam. Dawn has a peach haze and sunset a deeper coral glow. Reduced GPU load disables falling leaves along with volumetric mist.

## Settings and first steps

![The settings screen](docs/settings.png)

**Gameplay FPS limit** in Settings defaults to 120. Choose 60, 90, 120, 144, 165, 240 or Unlimited. A lower cap can leave capacity for other programs without reducing image quality. The main menu runs at up to 60 FPS. A lower engine launch limit still applies. Dedicated servers keep their own simulation rate.

**Settings → Graphics** controls the 3D world. High is the default. The FPS limit stays independent. Pick **Effects** to change anti-aliasing, soft shadows, contact shading, indirect light, volumetric fog, fireflies and petals, or footprints and splashes. An asterisk marks custom choices. Selecting a preset resets them.

| Preset | 3D resolution | Shadow reach | Main differences |
| --- | --- | --- | --- |
| Low | Up to 80% | 85 m | Simpler lighting, no trails or drifting particles |
| Medium | Up to 90% | 110 m | Contact shading, particles, tracks, ripples and droplets |
| High | Native | 150 m | Soft shadows, indirect lighting, volumetric fog and splash crowns |
| Ultra | Native | 185 m | 4× multisampling |
| Cinematic | Native | 225 m | 8× multisampling on supported devices |

Shadow reach can shorten temporarily under pressure. **Reduce GPU load** temporarily overrides the preset and individual effects while keeping your choices saved.

If frames hitch when sharing the PC with a busy server or another graphics application, try **Reduce GPU load (60 FPS cap)** in Settings. It caps gameplay at 60 frames per second and renders the 3D world at up to 80% of each screen dimension (1280 × 720 in the usual 1600 × 900 window). It thins distant grass, simplifies sun shadows and disables multisample anti-aliasing, screen-space ambient occlusion, indirect screen-space lighting and volumetric mist. Regular fog, screen-space anti-aliasing, and full-resolution menus and HUD remain. The world may look softer. If another application is using most of the GPU, the game can still hitch. Turn it off to restore the usual effects and frame limit.

**Settings** is on the start menu, and in the game at the bottom of the Tab menu. It has mouse speed, sound level, field of view, full screen, and every key. To change a key, click it and press the one you want; if another action had that key, the two swap. Prompts and the list of keys in the corner follow your choices. The settings are kept in `settings.cfg` beside the saved world.

![The first steps guide](docs/first-steps.png)

A new player gets a short guide at the left of the screen: gather wood, fiber and stone, craft an axe and a spear, build a campfire, eat, and sell something in town. Each step is ticked off as you do it, steps you have already done are skipped, and it turns itself off at the end. It can be switched off or back on in Settings.

## Saving

The world is saved as the game runs, and when the host quits. Starting **Play alone** or **Host for friends** carries on from where the world was left; solo and hosted play share the one world. Tick **Start a new world** on the menu to erase it and begin again.

- **What is kept:** civilizations with their members, land, treasuries and dealings, offers at the exchange, bank boxes, buildings and what is in chests, bags left by the dead, used-up trees and rocks, the animals and who has tamed them, the day, time and weather, and for every player what they carry, their health and other needs, where they were standing, and their bed.
- **Whose character is whose:** in a game hosted for friends each PC keeps a private random id, so the host recognises you when you come back, even under a different name. A world run by `server.cmd` keeps accounts instead: see "Accounts" below. If your animals' owner is away they wait where they are.
- **Older saves:** a world saved on an earlier, smaller island cannot be kept, but its characters keep what they carry and their skills. They begin again in a town. A world kept the old way, in the single file `world.sav`, is read once and kept the new way from then on; the old file is left beside it as `world.sav.old`.
- **Where:** the save is the folder `world.sav.d` in Godot's user data folder for this game (on Windows, `%APPDATA%\Godot\app_userdata\Survival Game\`).

### How it is written

The save is a folder of small files, each a part of the world: one for the day, weather, market, and civilizations, one for the animals, and the rest shared out, so that characters are spread over 512 files, accounts over 256, and buildings and cut trees are kept by the 256 m square of the map they stand in.

Once a minute the server goes round every part, one each step, and writes a part only if it differs from what is already on disk. Nobody waits while the whole world is written, a quiet corner of the map costs nothing, and a server with thousands of characters writes only those who are playing. A character who leaves is written at once. With 200 stand-in players a round wrote about 170 files and 130 KB.

- **Backups:** a copy of the whole folder is made each time the world is loaded, before it is erased for a new one, and every two hours while it runs. The newest six completed snapshots are kept in `world.sav.backups` beside the save. Each new snapshot ends with a `snapshot.json` file listing the SHA-256 checksum of every copied part. Older backups without a manifest remain available for manual recovery.
- **Automatic recovery.** On startup, if an existing part fails decoding or basic shape checks, or the world header is missing while animal data exists, the game checks completed snapshots newest first. It verifies the file list, checksums and save version, and requires identical account files. It stages a full copy and keeps the damaged folder at `world.sav.d.damaged-DATE`. Progress and world settings since the snapshot may be lost. Check the startup log for the snapshot and original paths.
- **If recovery stops.** A newer save, unreadable file, interrupted restore (`world.sav.d.restoring`) or lack of a safe matching backup blocks loading. Stop the server runner before manual recovery. Preserve all folders, inspect the log, and restore a complete matching set of `.dat` files to a fresh `world.sav.d` directory. Check accounts and world state before restarting the runner. Never mix parts from separate snapshots.
- **Updates:** the save carries a version number. A newer game reads an older save; an older game that meets a newer save leaves it alone and saves nothing.
- **What can go wrong:** each file is written whole or not at all, but a server that is cut off (not stopped) in the middle of a round can leave two files a minute apart. If two players traded in that minute, one side of the trade may be kept and not the other.

## Accounts

Every world keeps accounts: every name belongs to whoever chose its password. The start menu asks for an account before anything else.

- **Create account** or **Log in**: type a name and a password (six letters or more; twice, to create one). Then play alone, host, or join.
- **Create account** makes it in the first world you go into, with a BOING game wallet if that world has BOING (see "BOING wallets"). If the name already has an account there, the menu says so. From then on the menu has you logged in.
- **Log in** needs an account with that name in the world you go into. The menu says so if there is none, or if the password is wrong.
- **Playing alone or hosting** keeps your account in your own world, the same way.
- **After that** the name needs that password. Capital and small letters in a name count as the same name. Nobody else can join under your name, and you cannot be in the same world twice.
- **The password is never sent** and the server never holds it. Your game proves it knows the password by answering a question the server makes up afresh each time, and the server keeps only something the password cannot be got back from.
- **Guessing:** after eight wrong passwords a name is shut for five minutes.
- **Each world keeps its own accounts.** A name in one world is nothing in another.

What accounts do not do, yet:

- **Changing yours:** in the talk box type `/password OLD NEW` (in a world you joined). The server asks your game a question only the old password answers; neither is sent. Type the new one on the start menu from then on.
- **A forgotten password cannot be got back.** Whoever runs the world can give the name a new one (see "Running a world").
- **The connection is not secret.** Someone able to listen in on you joining could try guesses against what they heard, so a short or common password is a weak one. Do not use a password you use anywhere else.
- **A character from before a world kept accounts** goes with the first name made from the PC that played it.

A game started from the command line (`--solo`, `--host`) keeps no accounts unless started with `--accounts`, and there a name is made the first time it is used. A server with `--no-accounts` keeps none.

## Multiplayer

This build uses network version 52. Use matching clients and servers for aerial strikes, rescue, specializations, saved equipment sets, crafting queues, the Commons, guild halls, settlements, regional expeditions, mythical creatures, island events, equipment, crafted variants, combat feedback, Moonfall rewards and underground vaults.

One player hosts and the others join.

1. The host picks **Host for friends**. The top-left corner of the screen then shows the address to share, for example `192.168.1.20:24565`.
2. Everyone else on the same network sees the game listed on the start menu under **Games on your network**, with its host's name and how many are playing, and clicks it. Typing the host's address (without the `:24565`) into the box next to **Join** also works, and addresses you have joined before are listed too.

The list only hears games on the same network, and only one game on a PC can listen at a time. Everything here works as-is for players on the same home network. To play over the internet, the host needs to forward UDP port 24565 on their router to their PC and share their public IP address instead, or everyone can join a virtual network such as Tailscale or ZeroTier.

The first time you host, Windows may ask whether to allow Godot through the firewall; it needs to be allowed for others to connect.

What is shared: the island, the time of day, the weather, the animals, their health and who has tamed them, everything anyone has built, and which trees, rocks, and bushes have been used up. Other players do not see your fishing line or your raised guard.

To try multiplayer on one PC, start the game twice, host in one window, and join `127.0.0.1` in the other. Both windows share this PC's player id, so the second one is given a separate character.

### Talking

![Lines said near, to a civilization, and to the world](docs/talk.png)

Press **Enter**, type, and press **Enter** again. **Esc** puts the box away without saying anything. What is said shows at the lower left for fifteen seconds, and comes back while you type.

| Who hears | How | Colour |
| --- | --- | --- |
| **Near:** everyone within 40 m of you | Begin the line with `/n` | White |
| **Civ:** every member of your civilization who is playing | Begin it with `/c` | Green |
| **World:** everyone playing | Begin it with `/w` | Amber |

- The choice stays until you change it, and the button beside the box shows it; clicking the button changes it too.
- **`/report`**, typed while standing beside a sign, tells whoever runs the world what is written on it; **`/report NAME`** reports what that player has lately said to the world or your civilization. **`/hunts`** lists the hunts you have taken from notice boards and how each stands; they are also listed at the top left of the screen. **`/room`** says how many more pieces you can build in the wilds; the build menu shows the same over its list.
- **`/a`** speaks to your civilization and its allies together.
- **Reading back:** with the box open, **Page Up** and **Page Down** go through the last 200 lines. Words said nearby also show over the speaker's head for a few seconds.
- **`/tell NAME WORDS`** says something to one player who is here, and only the two of you see it. Whoever runs the world has it in the server's log, as with everything said.
- **`/mute NAME`** stops you hearing a player, on every channel, whether they are playing now or have left. **`/unmute NAME`** undoes it, and **`/muted`** lists whom you have muted. It is their character that is remembered, with yours, so it holds after either of you leaves and comes back, and after they change their name.
- A line is at most 120 letters, and a player may send five in ten seconds.
- Word from whoever runs the world is shown in red, and a world that keeps a log writes down everything said.

### A server on its own

`server.cmd` runs the world with no window and nobody playing on it, so it can stay up while players come and go. It uses the same saved world and the same port. It keeps accounts, so every player needs a password (see "Accounts"). Type `stop` into its window and press Enter to save the world and end the server. Closing the window instead loses anything from the last minute that was not yet saved. What else can be typed there is under "Running a world". A server holds 100 players, and a game hosted from the menu 32, unless started with `--max-players=N` (up to 500). A hundred is what a server has been seen to hold for an hour with room to spare (see "Trying a crowd"); the PC hosting from the menu also draws the world for its own player, so it is given fewer. `--stop-file=PATH` makes a server save and stop when that file appears, for a server with no window to type `stop` into. Add `--stats` and the server says every five seconds how many are playing, how many frames a second it manages (fewer than sixty means it cannot keep up), and how much it sends.

### Who is told what

Each game tells only the server where its player is. The server tells each game about the players within 200 m of its own and the animals within 130 m, and nothing about anyone further off; those within 70 m are sent fifteen times a second and the rest about four. A player or animal that goes out of view disappears and comes back when it is near again. Members of a civilization are still told where the others are every two seconds, for the map. Wild animals with no player anywhere near stand still until someone comes, and those with nobody within sixty metres or so think a third as often.

The island is cut into pieces 64 m square. Each game makes the ground, trees, rocks, and bushes of the pieces around its own player (ground to about 320 m, the rest to 250 m) and clears them away behind; one coarse sheet stands in for the land further off. Where everything grows is worked out from each piece's number, so no game has to be told. The server keeps no tree or rock at all, only what is left of each one that has been cut, and tells a game about those in the pieces near its player. A swing or an arrow is told to the games within 120 m. Buildings and bags are still told to everyone.

### Age of Ascension • Phase 1 performance

Terrain, grass and resource loading resume in nearest-first order each frame. Moving into another tile reprioritizes the surrounding tiles. The game can pause partway through a distant resource tile when its streaming budget runs out. It finishes each inner tile in one pass so nearby collision shapes arrive together.

On multiplayer clients, other players start with simpler models. Within 30 m the game builds detailed models, closest first. Those models stay detailed until the player moves beyond 48 m or leaves view. The gap prevents constant switching near the boundary. Each frame can change one model while keeping the same collision body and weapons.

At launch, sound generation overlaps menu setup and the deterministic night sky is built off the main thread. Re-entering the world reuses the sky texture. On a rendering device such as D3D12 the game draws a small isolated scene once, using real character, foliage, bark and building materials. This prepares common shader variants before play. Dedicated servers, headless bots and software-rendered tests skip the prepass. New equipment, weather and terrain can still trigger additional compilation.

On a dedicated server, calm ordinary wildlife within 60 m of the nearest player updates every physics step. Farther animals accumulate time between staggered updates, every third step out to 130 m and every sixth step beyond that or when the nearby grid is empty. Pets, combat and boss encounters retain their separate behavior. In a server trace, `wildlife_us` is the simulated-creature portion of `other_physics_us`.

### Age of Ascension • Phase 2 characters and landscape

In third person, watch a traveller turn. Their eyes lead, the head follows, and the loose hair and cloak swing back into place. Pupils widen after sunset. Swimmers alternate wide pulls with bent elbows, and climbers look up and extend a hand before pulling themselves higher. Picking plants and mining bring the gaze down toward the work. The free arm balances each strike unless it is guarding or holding equipment.

Some travellers now wear a long woven braid or a layered bob. At close range you can see the folded lapels, double piping, sculpted ears and curled thumbs. The character seed determines the hairstyle, so some existing travellers have a new look.

In the Meadowlands and Deepwood, spring petals take the place of autumn leaves. Reduce GPU load turns off both effects. Watch a gust travel from the grass to the trees, or visit a lake at sunset to see the horizon tint on the water. The raft test saves portrait, footprint, splash, sunset and moonlight views when run with screenshots and continuous rendering.

Follow a trail from the beach into the water. Boots leave alternating heel and toe marks on sand, earth and snow. Snow holds them longest, and rain speeds up fading. Wading, swimming and landing in water throw up rings and droplets. On the Ember Moon, the burning sea throws sparks. You can see your own trail and the nearest visible player's within 22 metres. Marks are temporary and local to your screen. They never change the wildlife tracks that lead to dens.

At dusk, look for brighter fireflies and luminous mushroom rims. Each region has its own roof and banner colours. The Deepwood gates have tiered eaves, Red Hills towers have kiln caps, Ironmoor gates have faceted domes, and Starfall Peaks gates rise to tall spires.

These changes use the existing detailed character rig and materials. Distant silhouettes and the dedicated server skip facial animation. The hold test checks the poses at 30, 60 and 120 simulated frames per second.

### Age of Ascension • Phase 3 specializations

Press **U** to choose a path and **P** to use its signature ability. Both keys can be rebound. Train all six paths together, including before choosing one. Existing skill XP counts immediately. Each hit recorded for one of the weapons listed in the panel adds ten points toward its path.

| Path | Skills | Signature ability |
| --- | --- | --- |
| Vanguard | Combat and Building | Ironwall reduces incoming attack damage by 28%. |
| Bladedancer | Combat and Skinning | Petal Rush adds 25% melee damage against wildlife. |
| Ranger | Hunting and Fishing | Sky Snare boosts bow damage against wildlife by 30% and sets a snare at your feet. The first ordinary wild predator within three metres staggers. |
| Arcanist | Combat and Mining | Aether Surge boosts staff damage against wildlife by 30%. |
| Warden | Taming and Foraging | Greenheart heals you for 22 and your companions within 16 metres for 30. It also reduces incoming attack damage by 15%. |
| Artificer | Crafting and Building | Overclock processes up to two items from the current batch per tick, paying for each. Catapults deal 25% more damage to wildlife. |

Ranks start at 0, 120, 360, 900, 2,000 and 4,500 points. Choose one passive at rank 2. At rank 4, extend the ability from 12 to 18 seconds or reduce the shared cooldown from 60 to 45 seconds. You can change paths and choices freely once the effect ends. Switching keeps the cooldown and each path remembers its choices. At rank 6 you can wear that path's title above your character even while training another path.

Direct hits on wild creatures train ordinary weapons as well as weapon arts. Each mastery level adds 3% damage against wildlife, up to level 10. Check your journal for Weapon Adept, Ascendant and Sixfold.

Save up to three equipment sets per character in this world. Each stores your current gear, hand choice and dye. Hover over Equip to see the items. If any are missing, the whole swap waits until you have them. Choose a hairstyle and color separately. You can wear the appearance of another armor piece you carry while keeping your equipped armor's stats.

### Age of Ascension • Phase 4 Combat 3.0

- Hold a movement direction and press **Z** to roll that way. With no movement input you evade in place. Press **L** while aiming at wildlife for a lock with health and your latest posture reading. Watch the countdown above a winding-up enemy. Face the attacker and raise your guard during the final 190 ms to parry. The server judges timing, so allow for network delay.
- Jump toward a wild enemy and click with a melee weapon near the apex. **Plunge** adds 1.25 m of reach, 55% base damage and 40 posture pressure for 12 extra stamina. It can finish a combo. The server still checks sight, height, range and cooldown.
- The third strike of a discipline combo depends on your weapon. Greatswords and longbows add damage, warhammers and chainblades build extra posture pressure, glaives sweep nearby enemies and daggers cause bleeding. Staves add both pressure and damage. After a staff hit, the next direct weapon hit within four seconds consumes the mark. Fire grants 15% extra damage. Lightning in rain or water adds 35 posture pressure.
- For **Crossfire**, two party members within 20 m of each other hit the same wild enemy within two seconds. The second hit deals 20% more damage and adds 30 posture pressure. The next pair can start immediately.
- A lethal wild creature strike with a living party member within 35 m gives you 18 seconds to be rescued. Stand within 3 m of the downed ally with a clear path, release guard and press **H** to spend 20 stamina and restore 35 health. That ally must wait 90 seconds for another rescue. Timeout or disconnect means normal death. This does not cover player attacks, pets or environmental hazards.
- Face open ground in town and press **G** to place or remove a personal practice target. Click for light attacks with a melee weapon, longbow or staff. Compare hit count, last hit, best hit, total and damage per second. This local estimate includes skill, mastery and combo scaling. It excludes enemy defenses, situational bonuses and party effects. Practice grants no XP or loot and uses no ammunition or durability.

### Trying a crowd

On Windows, run `python tools/check_shared_pc.py Godot_v4.7.2-stable_win64.exe` to measure hosting and playing on one PC. Use the full path if Godot is outside PATH. The test uses a temporary loopback world, 99 walking stand-ins and one D3D12 client walking, sprinting and swinging. It reports two consecutive 20-second intervals starting at admission. Each must include at least 10 metres of movement and eight swings. The last three server samples must show all 100 connections. Close other benchmarks first. Append `--reduced-gpu` to exercise the lower GPU setting without changing saved preferences.

The default run uses the 120 FPS limit. Append `--uncapped` to compare the same build at full resolution without the gameplay cap. Choose one mode per run. The viewport measurement sums Godot GPU timestamps per second of wall time. It estimates rendering work, excludes other processes and can include delayed samples. The host reports how many frames exceeded 50 ms in the sampling intervals overlapping play. In each longest-frame breakdown, report_us measures statistics collection and logging, and post_report_us covers the rest of the frame up to the deferred marker. Together these make up tail_us.

For a longer private run, use `python tools/check_shared_pc.py Godot_v4.7.2-stable_win64.exe --soak-minutes 20`. Durations from 1 through 1440 minutes are supported. Allow extra time for admission and restart. The test repeats the walks and reports the game day, corrections, pipeline compilation counts and private memory for the host, bots and player. It checks population, movement, swings, progress for the least-served bot and errors. At the end it requests a managed save, restarts the temporary server and checks for all 100 saved characters. The temporary folder is removed on exit. A passing connectivity run can still contain slow frames. Check the frame counts, peak and memory trend separately.

Append `--skip-warmup` for a comparison without the offscreen draw. This leaves the driver cache intact. Compare the time to the ready message and compilation counts during the first walk. Different routes, background workloads and cached pipelines can change the results.

Compare the first and second intervals separately. Each budget line reports average FPS, counts of frames longer than 25 and 50 ms, detailed remote players, loaded resource nodes and progress through the current tile sweep. These measurements depend on hardware, camera position and background GPU use. Repeat runs under comparable conditions before drawing conclusions.

Before starting the server, the benchmark samples the busiest process on a single GPU engine using Windows performance counters, when available. This one sample identifies potential background load. It does not measure total GPU utilization.

Each interval prints a `TEST render` line with peak viewport CPU and GPU render times in milliseconds, peak frame draw calls and primitives, the count and total duration of draws lasting at least 100 ms, and Godot’s video memory estimate in MiB at the end of the interval. These peaks can come from different frames. GPU timings arrive late, and the elapsed time between pre-draw and post-draw can include waits. Compare repeated runs under similar system load.

The longest client interval and each dedicated server `LONGEST` line include `end_ms` in Unix milliseconds. Compare the intervals using their end times and lengths. The server splits `remaining_us` into work until the previous deferred callback (`tail_us`), the gap until the next physics or process signal (`between_us`), time from the first physics signal to the process signal outside the measured world physics callback (`other_physics_us`), and time from the process signal to the server tick (`before_tick_us`). These are wall-clock intervals. Frame pacing, engine work and time waiting to be scheduled can all contribute.

With `--stats`, compare `BOOT ready_ms` and `first_frame_ms` from engine startup. The difference includes the work before the first world update. The engine's first delta can be capped. Each `FRAMES` line shows the 99th percentile and longest wall time between updates in microseconds. Compare these with peak server update time (`tick_us`) and its save and resource subscription work (`save_us` and `watch_us`). These peaks may occur in different frames. The server update excludes engine processing, physics and time waiting for the next frame. The peak nearby broadcast time is `send_us`. The world's own physics callback is timed separately as `physics_us`. The benchmark reports server intervals overlapping D3D12 startup, including partial intervals on either end.

For the slowest interval in each sample, `LONGEST` reports the world update and the sum of its physics callbacks in that same interval. The remainder includes other nodes, engine work and waiting. The shared-PC test includes the server report covering the end of play. It checks the least-served stand-in for at least 100 survival updates over the run. The normal rate is five per second per player, spread across six groups on dedicated servers.

The client prints a breakdown of the longest frame in each walk. The draw interval spans Godot’s pre-draw and post-draw signals and can include waiting. Pipeline counters show compilations recorded during that frame. A timing spike on its own does not establish a cause.

Clients use the original terrain vertices to build collision shapes. Near ground and resources always progress. After 6 ms of streaming work, the client can defer additional resources, distant character details and grass until later frames. Dedicated servers spread player updates across three groups and creature updates across four, keeping the same target rate for each recipient.

Dedicated servers process one admission at a time in arrival order. The next frame runs the save step before another admission can begin. This keeps snapshot construction and saving new accounts on separate frames. Shutdown still flushes pending saves. Disconnected players leave the queue. A joining game waits for its character position before reporting movement, then the server checks movement as usual.

With `--stats`, the `JOIN` line shows the peak number waiting, the longest batch of admissions and the longest frame containing that work (both in microseconds) over each reporting interval. Correction counts by reason accumulate since startup. Compare the first full sample with later samples to distinguish join spikes from persistent movement issues.

On Windows, run `test.cmd crowd -Stress -Keep` to simulate 100 players for 40 seconds on a temporary loopback server. Add `-Together` to start everyone in the first town, or `-AssignedSpawn` to exercise ordinary server spawn positions and first-step checks. A connection counts only after the player receives the world snapshot. The stress test requires traffic, at least one 55-60 FPS server sample at capacity, and all 100 players connected for the last three client samples. Inspect `crowd-host.out` for slow frames during the join surge. These tests do not measure internet latency or the public tunnel. Run `test.cmd pieces,moves -HeadlessMoves` for the spawn, resource sync and movement checks without drawing two worlds.

`crowd.cmd` finds out how many players a server can hold without gathering them. It starts a server with nobody at it and one more program that joins as a hundred stand-in players, who walk about and swing their arms, then prints what the server said.

```
.\crowd.cmd
.\crowd.cmd 200
.\crowd.cmd 100 -Together
```

The stand-ins begin as a real crowd would, around the three towns of the first region. The last form starts everyone in the first town, which is the hardest case: everybody can see everybody. The stand-ins do not gather, build, or fight, so a crowd of real players would ask more of the server than they do.

Measured on one PC that ran the server and the crowd together, each run under a minute. The middle column is the old island, 640 m across, once each player was sent only what is near; the last is the island as it is now.

| Players | Small island | Now |
|---|---|---|
| 100 | 61% of one processor core, 760 KB a second sent | 34% of a core, 510 KB a second |
| 200 | 91% of a core, 2.5 MB a second: the limit | 50% of a core, 1.8 MB a second |
| 400 | Not tried | 397 stayed joined; 89% of a core, 6.5 MB a second, and a frame now and then ran long |
| 100 in one town | 3 MB a second | 27% of a core, 2 MB a second |

At 400 the program playing the crowd was itself using a whole core, so that run says less about the server than the others. Checking every step, which came after these were measured, made no difference that could be measured: 100 stand-ins used 34 to 37% of a core and 200 used 51%, and none was put back. A server with nobody on it uses about 8% of a core. Before any of this work, half of a crowd of 100 was thrown off.

### Who decides what

The server holds every character: what they carry, their health, hunger, thirst and warmth, and where they wake up. Crafting, building, eating, cooking, feeding animals, and fishing are all requests that the server checks against what it knows, so a tampered game cannot give itself items. Blows between players, arrows, and damage to buildings are worked out by the server from where it knows everyone to be, and it keeps each player's stamina.

Each game moves its own player, so that walking answers the keys at once, but the server checks every step it is told of and keeps its own word on where everyone is. It refuses a step that is:

- further than the player's speed allows. Sprinting stops when the server's count of their stamina runs out, and wading and a raised guard slow them as they should;
- higher than a jump could have carried them, or a climb faster than any slope can be walked. Hanging in the air ends after the length of a jump;
- under the ground;
- through a wall, floor, roof, town hall, outpost, rampart, or shut gate.

A player whose step is refused is put back where they last stood, and other players never see the refused step. The server also works out how far each player fell and takes the cost from their health, where before their own game reported it. A character who joins, dies, or wakes at a bed is where the server put them, not where their game says.

What this does not check: trees, rocks, animals, and other players are solid only in each player's own game, so a tampered game could walk through those. It could also dart about five metres at once, since that much is allowed for messages that arrive in a bunch, and it need never sneak slowly.

## BOING wallets

A world can give each account a [BOING](https://boing.network/) wallet, and let players link a wallet of their own as well. Both show at the bank in any town, with their BOING balance on the testnet. Where the world runs the game coin as a BOING token, coins also move between the game and BOING at the bank.

- **The game wallet.** Made when an account is made, or the first time a character without one comes to the bank. Its key is made and kept by the BOING sidecar, never by the game. *Export key* gives a one-off link to a page that shows the key, to import it into Boing Express.
- **A wallet of their own.** At the bank they press *Link wallet*. The game opens a link in their browser and copies it, for a browser on another PC. On that page Boing Express (the extension, or the web wallet in a popup) gives the wallet's address and signs a message naming the character and a one-off code. Signing costs nothing. Back in the game the bank shows the wallet a few seconds later. A link works once, for ten minutes. *Unlink* forgets the wallet.
- **What runs it.** A small service, the BOING sidecar (`tools/boing-sidecar`, Node 20 or later), runs beside the server. It keeps the game wallets' keys, serves the link and export pages, checks signatures, and reads balances from the BOING node. See its [README](tools/boing-sidecar/README.md), above all on keeping `BOING_WALLET_SECRET` and the wallet file safe.
- **Turning it on.** Start the sidecar, then give the server its address and token: `BOING_SIDECAR_URL` and `BOING_SIDECAR_TOKEN` in the environment, or `--boing=http://127.0.0.1:8787 --boing-token=...`. Without them the bank says nothing about wallets.
- **What is kept.** The addresses are kept with the character, as `wallet` (the game wallet) and `boing` (their own). Balances are read again at most once a minute.

### Coins in and out

The game coin can be a BOING token: a fixed supply, made once, all of it held by the world's treasury. One coin in the game is one token. Coins only move between the treasury and players, so no more can ever be made than the supply.

- **Take out.** At the bank, choose how many and press *Take out*. The coins leave your pack at once, and the treasury sends the same number of tokens to your own linked wallet, or to your game wallet if you have not linked one. It takes a few seconds. If it fails, the coins come back.
- **Bring in.** Press *Bring in* to turn tokens in your game wallet back into coins. They come to your pack once the tokens are with the treasury on the chain. To bring in tokens from another wallet, send them to your game wallet first (*Copy address* copies its address). Every sender pays a small fee in BOING, so a game wallet with too little gets a top-up from the treasury, up to three times a day.
- **Limits.** One payment at a time for each player, and at most 5,000 coins taken out in a day (`BOING_DAILY_LIMIT` on the sidecar). The bank says how many are left today.
- **Nothing paid twice.** Each payment has an id and is kept with the character as `boing_pay` until it is done. The sidecar keeps its own record and the signed payment before it is sent, so a restart of either side sees it through.
- **Turning it on.** Deploy the token once with `node deploy-token.mjs` in `tools/boing-sidecar`, then give the sidecar `BOING_TREASURY_SECRET` and `BOING_TOKEN`. See the sidecar's [README](tools/boing-sidecar/README.md#coins-in-and-out). Without them the bank shows wallets but no coins.
- **Whoever runs the world** sees the coins in the coin-flow report as *Taken out to BOING* and *Brought in from BOING*.

### Rare finds and titles

- **Rare finds as NFTs.** What is only ever found (the relics, pearls and uncut gems) and what the great beasts leave (Great Tusk, Red Pelt, Great Horn, Pale Fang) can be sent out at the bank, one at a time, as an NFT to the same wallet coins go to. The find leaves your pack at once and comes back if the NFT is not made. An NFT of this world's in your game wallet shows at the bank with *Bring in*, which sends it back to the treasury and gives you the find. It can be traded on BOING in between; to bring one in from another wallet, send it to your game wallet first.
- **Titles.** *Founder* (founding a civilization), *Beast Slayer* (a share in felling a great beast), *Master* (a skill taken as far as it goes) and *Relic Finder* (a relic found in a strongbox) are earned in play in a world with BOING, shown in the Esc menu, and minted to your wallet as soulbound items, which can never be passed on. A title not minted yet (no wallet yet, or BOING out of reach) is tried again at the next visit to the bank.
- **Turning it on.** `node deploy-collections.mjs` in `tools/boing-sidecar` deploys both, with the treasury as admin, and prints `BOING_ITEMS_NFT` and `BOING_TITLES` for the sidecar. Without them, finds stay in the game and titles are not minted.

### Charters, deeds, names and chronicles

- **Charters.** Founding a civilization mints its charter, an NFT in the rare finds' collection, to the founder's wallet. It is a keepsake: it never comes into the game.
- **House deeds.** At the bank, each house you have built in the wild (your own pieces outside any civilization's land that touch one another, with a floor and at least four pieces) can have its deed taken out as an NFT. The house stays yours until somebody brings the deed in at a bank from their game wallet: then every piece of it still standing and still yours becomes theirs. Bringing your own deed back in just puts it away. The deed's name says how many pieces and which region; a buyer should go and look before buying, because pieces taken down in between are not in it any more.
- **.boing names.** A civilization's leader can claim its name (small letters, digits and hyphens, from 3 to 32) as a .boing name at the bank for 300 coins. The world's scribe commits to it, registers it for a year once the commit is old enough (a minute or two), and hands it to the leader's own wallet or game wallet. The island's history says so. If it fails, the coins come back. Names are on the testnet only for now.
- **Chronicles.** When a season ends, everything the island's history wrote down in it, with the civilizations as they stand, is published as a media blob kept on BOING for good, and the history says at which `boing://blob/...` address. A season in which nothing was written down has none. Media blobs are on the testnet only for now.
- **Turning it on.** Charters and deeds need `BOING_ITEMS_NFT`; names and chronicles need only the treasury key, from which the sidecar works out its scribe and keeps it topped up with BOING.
- **Mini planets.** `node deploy-planets.mjs` deploys the planets' collection and prints `BOING_PLANETS` for the sidecar. See "Mini planets" above.

### More worlds

More than one official world can share the game coin, the rare finds and the treasury. Every world's server talks to the one BOING sidecar that holds the treasury, each with its own token (listed in the sidecar's `worlds.json`; see its [README](tools/boing-sidecar/README.md#more-worlds)).

- **Each world's players are its own.** An account in one world is not the same-named account in another: its game wallet, titles and payments are separate. A player linking a wallet signs a message that names the world.
- **What is on BOING goes anywhere.** Coins taken out in one world can be brought in at the bank of another, and so can rare finds. A house deed comes in only in the world its house is in.
- **A cap for each world.** On top of each player's daily limit, each world other than the first can take out only so many coins a day in all (50,000 unless set).

## The list of worlds

Worlds on the internet can be found from the start menu without knowing an address, once a list is open to the internet. None is yet: the main world's tunnel carries the game and not the list, so for now the list is something you run yourself.

- **Keeping a list:** `list.cmd` runs it, on port 24567 (TCP) of that PC. It has no window to type into; close it to end it. It holds nothing on disk: worlds tell it they are up about once a minute, and one not heard from for two and a half minutes is dropped.
- **Putting a world on it:** start the server with `server.cmd --world-name="Some Name"` for the usual list, or add `--list=http://ADDRESS:24567` for another. A server started without either stays off every list. A game hosted from the menu is listed only if started with `--public` as well.
- **Seeing it:** start the game with `play.cmd -- --list=http://ADDRESS:24567`. Listed worlds appear on the start menu marked "On the internet", with how many are playing, whether a password is needed, and the war hours. Click one to join.
- **For everyone to see it without typing that,** the address goes in `LIST_ADDRESS` at the top of `src/main.gd`.
- **Behind a proxy.** A list reached through Caddy or a Cloudflare tunnel would see every message as coming from the proxy. Start it with `--trust-proxy` and it takes the address from `CF-Connecting-IP`, or the last `X-Forwarded-For`, when the message came from this PC or the local network. Without the switch those headers are ignored.
- **The main world.** Start the list with `--main-address=HOST[:PORT]`, and a server on the same PC that tells it at `http://127.0.0.1:24567` is listed under that address, marked as the main one, and put first. A message that came through a proxy is never taken for it.

### The main world

The preview client can join a v0.1.8 world to gather, craft and play with existing characters. Vaults, Moonfall and dodge rolls need an updated host. Once the host updates, older clients receive an update notice when they join. Multiplayer changes should preserve the released Godot RPC method list where possible. Adding a method can renumber unrelated calls such as harvesting. The two-player `pieces` test checks that a remote swing adds wood and reduces the stock of the same tree.

One world can be kept always running for everyone. Its address, `cheerleader-expedited.tun.ply.gg:11805` (a [playit.gg](https://playit.gg/) tunnel to UDP 24565 on the PC, so no router change is needed and the PC's own address stays private), is `MAIN_ADDRESS` at the top of `src/main.gd` (`--main=ADDRESS` says otherwise), and every start menu shows it first, marked "Main server", with how many are playing once the list has heard from it, and "Always running" before.

`tools/main-server.ps1` keeps it running on a Windows PC, and `tools/install-main-server.ps1`, run once as administrator, makes it start with the PC whether or not anyone signs in. Together they:

- download the newest release into `C:\SurvivalGameServer\game`, so the server is always the same game players have, and look for a newer one every half hour; on finding one they ask the server to save and stop, put it in place, and start again;
- run the list of worlds and the server side by side, and start either again if it ends, waiting longer each time one keeps failing at once;
- keep the world in `C:\SurvivalGameServer\world.sav.d`, outside any folder OneDrive syncs, and write what they do to `main-server.log` there;
- read the world's name, its public address, the number of players, and anything else for the server from `settings.json` in that folder.
- keep a free [DuckDNS](https://www.duckdns.org/) name pointed at the PC's address every five minutes, when `DuckDnsDomain` and `DuckDnsToken` are set there, so the address in the game survives the internet provider changing it;
- ask the router by UPnP to pass UDP 24565 and TCP 24567 to the PC, every half hour, unless `OpenPorts` is false. Where the router does not allow it, `main-server.log` says so and the ports are forwarded by hand.

The Windows runner starts the engine directly and waits up to 60 seconds for a managed stop. If the engine fails to consume the request or exit cleanly, the runner defers the update. It leaves a slow save running. Check the server log and available disk space if this repeats. The next version check retries. The scheduled task uses its own copy of the runner. Updating game binaries alone does not refresh that script. During maintenance, replace the installed main-server.ps1 with the repository copy and start the runner again after a clean stop. Preserve settings.json and the world folder.

Run **pwsh -File tools/check_runner.ps1** to test the update decision without starting a server. On Windows, add **-GameFolder C:\SurvivalGameServer\game** to start and reload a disposable world on loopback using the installed v0.2.0 or newer executable. The **pieces** test also sends a clock update to a player-count connection before its reply and checks for scene errors.

For players outside the PC's own network, the router must pass UDP 24565 to the PC (the game speaks UDP, which a Cloudflare tunnel does not carry), and the list's port, 24567, must be reachable over HTTP, directly or through a proxy. `install-main-server.ps1 -Separate` runs the server as its own Windows account, `hollowmere-server`, which has no admin rights and can reach only the server's folder. `install-main-server.ps1 -Remove` takes the task, the firewall rules and that account away again and leaves the world.

What it does and does not guard against:

- A world is listed under the address its message came from, so nobody can put somebody else's address on the list. The game still needs UDP port 24565 open on the world's side, as for any joining over the internet.
- The list does not check that a world can really be joined, or that its name and player count are true.
- One address may speak once in ten seconds and holds one place on the list; names are cut to 40 letters; a message over 4 KB is refused; the list holds 2,000 worlds.
- It speaks plain HTTP: `POST /worlds` and `GET /worlds`, both JSON. Nothing is secret in it, and nothing stops someone who can stand between a game and the list from changing what the game is shown.

## Running a world

Whoever runs a world with `server.cmd` types into its window and presses Enter:

| Typed | What it does |
|---|---|
| `players` | Who is playing, and the address each joined from |
| `say WORDS` | Shows the words to everyone playing, for eight seconds, and puts them among what has been said |
| `kick NAME [WHY]` | Puts a player out, telling them why. They can join again |
| `ban NAME [WHY]` | Keeps a player out: the name, the character, and the address they last joined from. Puts them out if they are playing |
| `unban NAME` | Lets them back |
| `bans` | Who is banned, and why |
| `coins` | How many coins the towns, boards, and strongboxes have made, and how many rides, mending, rent, fees, upkeep, and wars have taken for good |
| `silence NAME [WHY]` | Stops a character talking on any channel, sending a word to anybody, and writing on signs. They can still play. Kept with the world |
| `filter WORD`, `unfilter WORD`, `filter` | Strikes a word out of everything said, told, and written on signs from then on (it shows as stars); takes one off; lists them. Whole words only, and the list starts empty |
| `unsilence NAME`, `silenced` | Lets them talk again; who is silenced |
| `signs` | Every sign with writing on it: its number, who put it up, and the words |
| `reports` | The signs players have reported with `/report` that still read the same, and what was said that players have reported |
| `wipe NUMBER` or `wipe NAME` | Blanks that sign, or every sign that player put up. The boards stand |
| `password NAME NEW-PASSWORD` | Gives an account a new password, for a player who has forgotten theirs. Tell them it some other way |
| `save` | Writes everything now |
| `stop` | Saves and ends the server |
| `help` | Lists these |

Whoever hosts a game for friends from the menu has the same commands, apart from `stop`: type `/admin` and the command in the talk box, as in `/admin kick Robin`. Nobody else in the game can.

Names are matched without regard to capitals, and may have spaces in them.

- **The log:** the server keeps `world.sav.log` beside the save, a line each with the time: who joined and from what address, who left, new accounts, wrong passwords, who was turned away, players killed by players, and every kick, ban, announcement, and new password. A player put back by the movement checks fifteen times in a minute gets a line too. At 4 MB the log is set aside as `world.sav.log.old` and a new one begun.
- **A ban by address is blunt.** Everyone behind the same router has the same address, and a player whose address changes is no longer caught by it; the name and the character stay banned either way.
- **Only the server's window can do these.** There are no players with these powers inside the game, and someone hosting for friends from the menu cannot kick or ban.

### The clock a world goes by

- `server.cmd` goes by the real clock; a game hosted from the menu goes by the game's days. `--real-time` and `--game-time` choose otherwise.
- `--war-hours=19-22` sets the hours when buildings can be broken, on either clock. Halves are allowed: `--war-hours=18.5-21`.
- The real clock is the clock of the PC the server runs on, in its own time zone.
- A world that changes from one clock to the other has its wars, truces, upkeep, and protections moved across when it is loaded, so that what was three days off is still three days off.
- Time goes on while a server is stopped: a war declared before it stopped may have begun when it starts again. Upkeep is taken once, however long it was stopped.

## Controls

| Key | Action |
| --- | --- |
| W A S D | Move |
| Mouse | Look |
| Shift | Sprint |
| Ctrl | Sneak |
| Z | Dodge a wild creature's attack |
| Space | Jump |
| Left click | Attack an animal, gather, or place a piece |
| E | Gather, cook at a campfire, feed or command an animal, cast a fishing line, or drink at the water's edge |
| Tab | Craft, build, and skills menu |
| I | What you carry |
| 1 to 8 | Hold, eat, or use what is on that key |
| F | Eat the most filling plain food; dishes are kept until nothing else is left |
| H | Use a bandage |
| T | Trade with the player beside you |
| C | Your civilization |
| N | Map |
| Right mouse (hold) | Block |
| Q | Loose an arrow, or throw the spear in your hand |
| M | Sound off / on |
| Enter | Talk |
| V | First or third person |

Every key except Esc and the mouse buttons can be changed in Settings.
| R / mouse wheel / right click | While building: turn, change piece, stop |
| B | Mend the weathered piece you aim at, or rebuild a sound wooden one in stone |
| Mouse wheel | Otherwise: change what you hold. With the menu open it scrolls the list |
| X | Take apart the piece you are aiming at |
| Esc | Open the menu (controls, settings, leave, quit), or close whatever is open |

## Layout

```
assets/    art, audio, and other game content
docs/      design notes and screenshots
installer/ the Windows installer script and icon
scenes/    Godot scenes
shaders/   ground, water, grass, leaves, clouds, and smoke
site/      the marketing web page (see site/README.md)
src/       game scripts
```

The world is built in code. `src/main.gd` is the menu and network setup, and `src/world.gd` builds the island and handles everything shared between players. Sounds are made in `src/sounds.gd` and background sound is run by `src/ambience.gd`. Items and recipes are in `src/items.gd`, skills and the level curve in `src/skills.gd`, building pieces in `src/structure.gd`, settings in `src/settings.gd`, civilizations in `src/civs.gd`, fighting in `src/combat.gd`, and animals in `src/creature.gd`. The look shared by every menu is in `src/ui.gd`. The pictures of things carried are drawn from shapes in `src/item_icon.gd`, and `src/item_slot.gd` is one square of them.

The numbers that set how the game plays (how fast hunger falls, how hard a wolf bites, what war costs) are gathered in `src/balance.gd`. The self-tests are in `src/world_tests.gd`, which is only loaded when a test is asked for. The stand-in players are `src/stand_in.gd`, and `src/crowd.gd` makes a crowd of them. `src/terrain.gd` is the shape of the land and makes its ground a piece at a time; `src/field.gd` says what grows on each piece. `src/saving.gd` keeps the world on disk and `src/accounts.gd` is names and passwords, `src/admin.gd` is what whoever runs a world can type, and the log, and `src/listing.gd` keeps the list of worlds.

## Armory preview and catalog

From the project root on Windows, run `godot --path . --rendering-driver d3d12 -s tools/armory.gd -- armory.png catalog.json` with your Godot executable. This checks the inventory icons, meal descriptions and recipe references, then renders the six hunting weapons with a selection of resources. Omit the second output path to skip the JSON export. The catalog includes costs, alternative recipes, uses, stats and durability.

The added items use multiplayer protocol 42. Test with a matching client and host. The skills, gather and beasts tests cover smithing costs, harvesting bonuses and hunting arts.

## Command-line options

Pass these after `--`, for example `.\play.cmd -- --host --name=Sam`.

| Option | Effect |
| --- | --- |
| `--solo` | Skip the menu and play alone |
| `--host` | Skip the menu and host a game |
| `--join=ADDRESS` | Skip the menu and join a host, as `HOST` or `HOST:PORT` |
| `--name=NAME` | Set your player name |
| `--time=HOUR` | Start at a given hour (0 to 24) |
| `--screenshot=PATH` | Save a screenshot and quit (`--delay=SECONDS` to wait first) |
| `--test-survival` | Self-test: craft everything, fight a wolf, and build a house |
| `--test-taming` | Self-test: tame a wolf and check that it follows, stays, and goes back to its spot when pushed off it |
| `--test-fishing` | Self-test: craft a rod, land a fish, and lose one to a wrong key; at Fishing level 35 a plain rod still lands only the plainest fish, a copper rod the second kind, and a star rod the third |
| `--rain`, `--storm`, `--fog` | Start with rain, a storm, or fog that does not stop |
| `--season=2` | Hold the season: 0 spring, 1 summer, 2 autumn, 3 winter |
| `--server` | Host with nobody playing (use with Godot's `--headless`; `server.cmd` does both) |
| `--new-world` | Erase the saved world and start again |
| `--save=PATH` | Keep the world somewhere else: the folder `PATH.d`, with backups in `PATH.backups` |
| `--profile=NAME` | Use a separate player id, to be a second person on one PC |
| `--password=WORD` | With `--join`: the password to give a world that keeps accounts |
| `--accounts` | With `--host`: keep accounts, as a server does |
| `--list=ADDRESS` | Where the list of worlds is kept, like `http://203.0.113.7:24567`. A server tells it; a game at the menu asks it |
| `--world-name=NAME` | With `--server`: the name on the list of worlds |
| `--public` | With `--host`: put this game on the list of worlds too |
| `--list-server` | Keep the list of worlds and nothing else (`list.cmd` does this). `--list-port=N` uses another port, `--main-address=HOST[:PORT]` names the main world, and `--trust-proxy` reads players' addresses from a proxy on this PC or network |
| `--real-time` | With `--host`: wars and upkeep go by the real clock, as on a server |
| `--game-time` | With `--server`: wars and upkeep go by the game's days |
| `--war-hours=A-B` | The hours of the day when buildings can be broken in a war, like `19-22` |
| `--no-accounts` | With `--server`: keep no accounts, and know players by their PC's id |
| `--sample-frames` | With `--screenshot`, warm up for 150 rendered frames, then log the median and 95th percentile frame times and median draw calls over 120 frames. Use a graphical renderer. |
| `--view-gate` | With `--screenshot`, show the starting town's north gate in third person |
| `--region=N` | With `--screenshot`: stand in region 1 to 5 |
| `--look=deer` | With `--screenshot`: stand beside the first deer, boar, wolf, or any other kind (`--look=emberdrake`), which holds still for it. Add `--walking` to see it stride |
| `--test-market` | Checks remote and stale quotes, caravan stock, delivery payouts and season rollover. Self-test: the safe zone, selling to the town, offers, and the bank; an unused axe can be offered and a worn one cannot; and of two axes only the worn one breaks |
| `--test-trade` | Self-test for a host and a client together: an exchange deal, which both then see in the day's prices, and a hand-to-hand trade |
| `--test-works` | Self-test with two players: works cannot be staked out off the civilization's land or by a member who is no officer; an officer stakes out a rampart, one player brings part of what it needs and the other the rest, and it stands; a gate aimed near its end joins the line, and one aimed on top of it is refused; the gate blocks the way when shut and not when open; a great forge is refused at level 1, raised at level 2, and smelts two bars without coal; a fourth unfinished site is refused; a site taken apart gives back half of what was brought; and someone who has left the civilization can neither open the gate nor add to a site |
| `--test-ranks` | Self-test with two players: an invitation is gone after four days and joining on it is refused; a second one is taken up; the leader keeps a chest for officers and a member can neither open it nor open it up, nor take coins; made an officer, the same player opens it and takes 50 coins in a day and no more; the leader takes all but the next upkeep, and coins given back raise the level only past what was taken |
| `--test-siege` | Self-test with two players: a ram is refused to a player with no civilization; one builds a ram and a catapult and the other cannot take the ram's shafts; with no war the ram stops at the edge of the other's land; once there is a war it is wheeled up to their hall and two blows take 300 from it; a stone thrown from 44 m takes 120 more, costs 6 stone, and a second throw at once is refused; the defender takes an axe to the ram; and the catapult taken apart gives materials back |
| `--test-party` | Checks remote crafting queue progress, matching, mail, vault progress and individual cooperative rewards. Self-test with two players: a name nobody has is refused; one asks the other to be a friend, who sees it in the window and agrees, and each is then told where the other is; one asks the other into a party, who joins; experience earned by one is shared at 30% in Hunting and not at all in Crafting or when too little, and a kill counts towards the other's hunt; with the two 120 m apart neither is shared, and each sees the other on the map as friend and party; words to the party are heard; leaving ends the party, after which the party cannot be spoken to; and removing a friend removes it for both and from the map |
| `--test-prices` | Self-test: nothing has sold at first; sales are made over six days and the window's days, words, chart, and rising and falling marks are read back; picking another thing shows its own days; days older than 14 are forgotten while the last price is kept; nothing is told from across the square or about coins; and what is kept survives being saved |
| `--test-civ` | Checks guild construction and membership restrictions on shared storage. Self-test: founding a civilization, giving, an outpost, upkeep, and taking the hall down |
| `--max-players=N` | With `--host` or `--server`: how many can play, from 2 to 500 (100 on a server and 32 hosted from the menu if not given) |
| `--stop-file=PATH` | Managed server mode. Save and exit when this file appears. Omit this option for interactive console commands. |
| `--test-port=N` | Local multiplayer tests only. Use a private UDP port on loopback and suppress host announcements. |
| `--main=ADDRESS` | The main world, shown first on the start menu, as `HOST` or `HOST:PORT` |
| `--stats` | With `--host` or `--server`: print every five seconds how hard the server is working, and how many times it has put a player back |
| `--crowd=N` | With `--join=ADDRESS`: join as N stand-in players and no real one. `--crowd-seconds=S` leaves after S seconds; `--crowd-together` starts them all in the first town. Use `--crowd-assigned` for normal server spawns without `--crowd-start`. `crowd.cmd` does all of it |
| `--test-far` | Self-test for a host and a client together: going out of view of each other and of animals, and coming back |
| `--test-pieces` | Checks server population before joining. Checks a remote stall purchase and repeated requests. Self-test for a host and a client together: trees are made and cleared as a player moves, and one cut by one player is cut for the other, also when they arrive later |
| `--test-settings` | Self-test: the first steps guide, changing keys, and the settings screen |
| `--test-lan` | Self-test: sit at the menu for five seconds and report the games heard on the network |
| `--test-speed` | Self-test for a client of a server that is not taking test requests: claim to jump 70 m and see whether the server puts you back |
| `--test-moves` | Self-test for a host and a client together: the client walks, runs, jumps, and stands on a floor honestly and is left alone; it tries to walk through a wall, go three times too fast, and rise into the air, and is put back; and it falls nine metres and is hurt. It also follows a chart into a grotto and walks there under movement validation |
| `--test-saving` | Checks letters, cargo and the Commons ledger. Checks restoration of stall ownership, stock, price and proceeds. Self-test: only the parts of the world that changed are written, and backups are made. Run again with `--test-saving-again` on the same `--save` to verify the world and regional chart progress are restored |
| `--test-oldsave` | Self-test: start from a world kept the old way, in one file |
| `--test-accounts` | Self-test for a server that keeps accounts: a new name, a wrong password, the same name twice, and eight wrong guesses. Run again with `--test-accounts-again` after the server has been stopped and started |
| `--test-weapons` | Self-test with two players: a sword swings faster than an axe, an axe is harder on a guard, a spear reaches further and can be thrown and taken back, a raised guard is seen, and clean blows stagger |
| `--test-house` | Self-test: a stone wall, a window, and a stone doorway go on a floor; a door fits only in a doorway and only one to a doorway; a floor is laid above the room, but not with nothing under it and not over the stairs; a wall and roof go up there; the player walks up the stairs; the door opens, shuts, and locks, and stays shut to anyone else; the doorway cannot be taken out from round its door; a new builder is refused stone until Building 8; a practised one gets three of a wall's four wood back; a sign takes 24 letters from its builder and nothing from a stranger; and a wall weathers over ten days, is mended for 1 wood, and a door forty days old is mended and then rebuilt in iron still locked |
| `--test-meals` | Self-test: cooked meat fills 40 and at a table 50, and a stew eaten there lasts 375 seconds; the four dishes are cooked only at a fire, the eat key leaves them alone, stew halves the cold, baked squash brings breath back faster, a hearty roast helps your breath too, and the help wears off and ends on dying |
| `--test-farm` | Checks settlement building search, grid compatibility, stations, storage payment, glasshouse growth, watering, breeding, residents, stalls and defense. Self-test: a bush gives a seed at the third picking, and a plot is planted, grows slowly dry and faster watered or rained on, and is harvested |
| `--test-pack` | Checks 3D previews, protection, favorites, recipe sorting, queue limits and cancellation, journal pages, display options, gamepad bindings, cloak dyes, slope placement, swimming, climbing and tool poses. Self-test: tools go on the number keys by themselves, a key holds and puts away, a key eats or uses the very thing on it, and the screen of what is carried shows every thing and what is in use |
| `--test-windup` | Self-test for two games: dodge acceptance, client feedback and round-trip vault travel and per-player gates. An axe blow is seen drawn back before it lands, stepping away in that time avoids it, and a sword landing first stops it |
| `--test-warpets` | Self-test for two games: a tame boar leaves the other player alone and cannot be hurt until their civilizations are at war; then it attacks them and they kill it |
| `--test-hunt` | Self-test for two games: one player alone, in front of Old Tusk, loses ground to its mending; with a second striking from behind it dies, and both have a tusk |
| `--test-beasts` | Self-test: six guardian fights, warning zones, armor breaks, Nymbra, mythical charms, juvenile and rare coats, dodge stamina, cooldown and expiry, melee finishers and chain resets. Each great beast is in its own region away from the towns, Old Tusk strikes, turns three quarters of a blow from in front and none from behind, mends, and leaves a tusk that a knife is made of |
| `--test-animals` | Self-test: the animals of the regions are all in their own regions, a ram ignores a player who keeps away and butts one who does not, a bear's blow is slow to come, a snowcat hunts at noon, a hare dies to one blow |
| `--test-night` | Self-test: a shadowcat hunts in the dark, cannot be fed, is gone at first light, and is back after dark |
| `--test-torch` | Self-test: a wolf leaves a lit torch alone, the torch burns out, and then the wolf attacks |
| `--test-blows` | Self-test: a boar draws back before it strikes, misses a player who steps away, and flinches when hit |
| `--test-realwar` | Self-test with two players for a war by the real clock: notice, war hours, mending, upkeep, and a truce, with the clock moved on by the test |
| `--test-worlds` | Self-test at the menu: what the list given by `--list` shows, and that the list refuses what it should |
| `--test-admin` | Self-test for a server's window: an announcement, a kick, a ban and its lifting, a new password, and the log. Needs `--save=PATH`, the server's |
| `--crowd-start` | With `--server`: let a new character begin wherever its game says. For trying a crowd, whose stand-ins start spread out; `crowd.cmd` uses it |
| `--test-items` | Self-test: the knife, waterskin, salve, stew, dried meat, fur coat, shield, sword, torch, and the third-person view |
| `--third` | Start in third person |
| `--test-skin` | Self-test: killing a deer, skinning the body, tanning, that a pack is no longer made, and the wheel in the open menu |
| `--test-hold` | Self-test: speech gestures, guard and recovery, blinking, cloak movement, walking and swinging through a slow frame, indexed grass and flower geometry, distant grass density, cycling held items and striking with them |
| `--test-bow` | Self-test: making arrows and shooting a deer |
| `--test-seen` | Self-test for a host and a client together: each sees what the other holds, their swings, and their torch's light |
| `--shot-menu=PATH` | Save pictures of the start menu, settings and a sample world list, then quit |
| `--test-war` | Self-test for a host and a client together: blows, blocking, arrows, where fighting is refused, a declared war, and a town hall broken down |
| `--test-civs` | Self-test for a host and a client together: inviting, ranks, land that keeps others out, a second town, and an alliance |
| `--test-death` | Self-test: use a chest, wear out and mend a tool, die, and fetch the bag |
| `--test-places` | Self-test: twenty places, one of each kind in each region, all on dry land in the right region, wrecks on a shore, none within 110 m of another or 70 m of a town; nothing grows through one; a newcomer has heard of the nearest; a strongbox is searched once, not twice, and not from afar, opens what is written there, and leads to the nearest place not yet heard of; a second character finds the same strongbox full; walking up to a place puts it on the map; and nothing is built beside one |
| `--test-spend` | Self-test: the smith's prices rise with wear and are nothing for a new tool, a torch, or a thing not made; the smithy is walked up to and its list read; mending is refused with too few coins, done for one thing and for all, and not done from across the square; one bank box fills, a second is rented and fills, the rent runs out so that nothing goes in but things come out, and it cannot be paid more than four weeks ahead; the wagon is walked up to and its list read; the carter refuses a town not walked to and a purse too light, then sets the player down in the other town for the fare shown; and walking into a third town adds it to where the carter goes |
| `--test-ride` | Self-test with two players: the one who joined has the smith mend an axe, rents a second box, and rides to another town without being put back, and the host sees them there with the coins gone |
| `--test-jobs` | Self-test: a town's board has three jobs that are the same whenever asked and different the next day, and every town's are sound for twenty days; the board is walked up to and read; a job of things to bring is refused with none, paid with enough, and not paid twice; a hunt is taken, not paid early, not helped by a hare, counted to its end, not paid from across the square, and paid at the board; no more than three hunts are held; and the next day's board is new, with earlier hunts still on it |
| `--test-town` | Self-test: in every town a walker is stopped by the wall between the gateways and not in them; nothing stands where newcomers arrive or where the exchange and the bank are used from; there are eight people with eight names; grass is kept off the square, the wall, and the roads and nowhere else; and the keeper of the exchange can be walked up to and spoken to twice, saying two different things, which go among what has been said |
| `--test-talk` | Self-test for two players: a line said aloud is heard by both, cleaned of tabs and spaces; a line to a civilization is refused to somebody with none and heard by its members; a line to the world is heard by all; one who mutes the other hears nothing from them on any channel until they undo it; at 180 m a line said aloud is not heard and a line to the world is; of eight lines sent at once five are passed on; a line of 300 letters is cut to 120; a line typed key by key into the box is sent and the box closes; and the server's word is shown |
| `--test-finds` | Self-test: the seven things only found have no recipe, a picture, and a price; which strongboxes hold a relic is settled by the character's name and differs for another; one that holds a relic gives it and one that does not gives none; a compass uncovers four times the map, an ember stone keeps the rain's cold off, a star shard carries 20 more, a charm shortens what animals notice, a lodestone gives one more stone; and a gem and a pearl come only when the luck is there |
| `--test-kinds` | Self-test: deer, rams, and elk are in herds and wolves in packs, each sharing its ground; a deer carried off thirty metres walks back to its herd; running at one deer makes the herd bolt; a bear is awake by day and asleep at its den by night and in winter, leaves alone a player standing beside it in the dark, and goes for them at noon; wolves range further by night; and every lot of tracks points nearer home |
| `--test-weather` | Self-test: the seasons fall on the right days and move the snow; rain, storm, snow, and blizzard each cost the warmth they should, in the meadows and the red hills, in spring and winter; nights are colder in winter and milder in summer; a storm puts out a fire in the open and not one under a floor; a dead fire is not a fire, cannot be lit in the storm or without wood, and is lit with one piece; and fog halves what animals see |
| `--test-raft` | Self-test: a raft needs a workbench and is made; the same stretch of deep water is swum, and then crossed with a raft and 80 stone at about twice the speed, standing above the water, without losing warmth, and without a step the server's check would refuse; and ashore it is only a load |
| `--test-chart` | Self-test covering five expedition routes, sluices, dive recovery, sky travel, reward limits, map targeting, island events, daily claims, moving guides, vault travel, gates, seals, bell timing, linked braziers, shockwaves, first and repeat rewards, Moonfall eligibility, range, duplicate claims and daily rotation, guiding to a bag and a town, turning, clearing and arriving. The map starts with the country round the start seen and a far spot not; going there uncovers it for the game and the server alike; markers are named, trimmed to twenty letters, limited to twelve, refused off the island, and taken off; a bed built is marked as where you wake; and the bag left by dying is counted as yours |
| `--test-gather` | Self-test: each region's own plant and mineral is found in that region and nowhere else; each is picked or mined bare handed and a pickaxe doubles a mineral; coal gives two bars for one, a flint ten arrows for five; the five new things are made; a poultice mends 90 and fireroot stew warms for ten minutes; and every item has a picture |
| `--test-wilds` | Self-test: a chest in the wilds opens for its builder and their civilization and for nobody else, who cannot take it apart either; and with room for two more pieces a third is refused until one is taken apart |
| `--test-skills` | Self-test: check that better trees and ore are locked, then smelt a bar and make a copper axe |
| `--test-cheat` | Self-test: ask the server for things the character cannot pay for |
| `--allow-test-requests` | On a server: let joining games run the self-tests against it |
| `--mute` | Start with sound off |
| `--dump-sounds=FOLDER` | Save every sound as a WAV file and quit |
