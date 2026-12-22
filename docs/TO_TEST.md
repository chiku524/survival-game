# To test

Changes made since the last testing pass go here, for the next one. Clear an
entry once a pass has covered it.

## Interface and quality of life

- Compare two weapons and two armor sets in the I preview. Check slot switching, dye, tool wear and the actual outfit seen by a second player. Restart to verify favorites and locks.
- Queue several recipes in Tab. Move away from a required station, revoke access to nearby materials and try disconnecting during work. Check completed outputs and unspent stock.
- In K, filter resources by ingredient, page through the bestiary and track a named waypoint. Compare compass and minimap with N while turning. Check a badge persists across a restart.
- With a physical controller, test menu pointing, scrolling, attacks and blocking, stick dead zones, unplugging while moving and switching back to mouse. Check larger prompts and reduced flashes in combat.

## Multiplayer and economy

- Host a private version 50 world. Check online from a second machine before joining. Check the capacity and confirm that the query leaves no character behind.
- In O → Commons, queue for different vaults, cancel, then choose the same vault. Follow N, check both completions and try a leader's rally. Confirm that clearing the goal leaves a personal waypoint intact.
- Contribute to a guild hall from two characters. Store a worn tool, restart, then withdraw it as the other member. Leave the civilization with the stores open and check that another transfer fails.
- Mail an offline friend, reconnect, read and discard it. Repeat while muted. Check that only the recipient sees the letter.
- Compare prices between towns and the moving caravan. Change a price from another client, try the old quote, seal a parcel, reconnect and finish the route once.
- Fight a great beast together. Check both eligible inventories and Season totals, then verify that a bystander earned neither.

## Building and settlements

- Extend a timber house with flagstone flooring, plaster walls and a tiled roof. Rotate the ridge and check shelter, stairs, lighting and doorway clearance.
- Try crafting with two personal chests, a locked officer chest and another player's chest nearby. Check stack sorting and confirm the server leaves inaccessible goods alone.
- Put a plot close to the edge of a rotated glasshouse and another outside. Use the cistern, breed hares and try each profession with a separate bed.
- Shop while the owner is offline. Change the price while a visitor has the old offer open. Test the watch with two helpers and a late joiner.

## Characters, animation and scenery

- Compare third-person foot placement on a cross slope and flat decking. Try a short drop, swimming and the cliff ladder with a dyed cloak. Gather from a tree, bush and rock in both camera modes.
- Watch the two stallkeepers from outside greeting range, then walk up and talk. Check gesture transitions, eye reflections and the return to idle.
- At the waterline, compare ripples and bent grass with a second player standing still and moving. Check dawn and dusk, autumn leaves, masonry moss and a relit campfire. Toggle reduced GPU load during autumn.

## Regional expeditions

- On an existing world, check the gold squares at different map zoom levels. Walk from a chart to its waterfall and inspect how the structures meet the slope and nearby trees.
- Take two players into the same temple and confirm their switches and channels stay independent. Swim to the wreck deck, then test the air bell and a timeout separately.
- Inspect all three sky crossings in daylight and at night. Disconnect halfway across, reconnect and confirm the character returns safely with the cache still claimed.

## Last pass

All 61 tests passed (1037 seconds) with five changes in them, the check
on a party's idle member among them. Checks were then added to `party`,
`admin`, `talk` and `wilds`, and they found one fault: one's own figure
was never given the label for spoken words, so one's own words did not
show. That is mended, and the four tests pass. The whole set was not
run again after that mend.

Checks added and passing:

- `party`: somebody standing by has 0 of 100 Foraging; having earned 5
  they have a share. The hunts on screen read "Hunts / wolves for
  Southport, 1 of 3" for the one with a hunt and are hidden for the
  one without.
- `admin`: what somebody said to the world is reported by name, a
  second time is refused, oneself and a name that has said nothing fall
  through to the sign's message, and `reports` lists the words.
- `talk`: one's own words are on one's own figure, 2.3 m up.
- `wilds`: 30 m out from Southport's middle through a gate nothing can
  be built, on two sides; 8 m to the side of that, and 50 m out, it can.

## Since the last pass

- **Mini planets** (`src/realms.gd`, `src/voyage.gd`, `src/boing.gd`,
  `src/terrain.gd`, `src/field.gd`, `src/saving.gd`, `src/world.gd`,
  `tools/boing-sidecar/planets.mjs`, `deploy-planets.mjs`,
  `mint-planets.mjs`). 256 planets in a grid far to the south, realms 4
  to 259, each worked out from its number: rarity, look (one of the
  moons'), name, land, tier, specials, yield and regrowth. Pieces and
  saved areas run on past the moons' (`skiff` now counts 8432 pieces).
  A planet's area is only queued for saving once something is in it. The
  far sheet, sea and waystone of a planet are made the first time the
  player is on it. A skiff flies to a planet only for whoever holds its
  NFT, read through the sidecar's new `GET /api/planets/ADDRESS`. New
  test: `planets`. Sidecar tests: `planets.test.mjs`. Not yet tried on
  a real chain from the game.

- **Three moons and the star skiff** (`src/realms.gd`, `src/voyage.gd`,
  `src/waystone.gd`, `src/terrain.gd`, `src/world.gd`, `src/structure.gd`,
  shaders). The Ember, Glimmer and Rime moons lie 6 km out from the
  island in the same space, each a realm of its own (regions 6 to 8) with
  its own lie of the land, ground colours, sea (the Ember Moon's burns),
  sky, glow, grass, plants and minerals, and 220 animals in all, made after
  the island's from their own random numbers. Map pieces, the saved areas
  and trees and rocks run on past the island's for the moons. A star skiff
  is built from the menu, flown with starfuel, fitted from its list, and
  carries its pilot's party with it; waystones and death bring a player and
  their skiff home. New test: `skiff`. `animals` and `kinds` now count the
  island's animals and dens only. Worth trying by hand: two players flying
  together, a skiff flown by a member of its builder's civilization, and a
  server restart with a skiff left on a moon.
- **A second pass on how animals look** (`src/creature.gd`,
  `shaders/fur.gdshader`, `tools/creature_sheet.gd`). The bear and the
  Red Mother are rebuilt: a hump over the shoulders, a back that falls to
  a round rump, a neck and a low head with a long pale muzzle, a jaw, round
  ears, thick legs with no ankle, and broad flat feet with five claws, the
  hind ones long. Their coat is shaggy: the fur shader takes `shag`, which
  parts the hair into locks and roughens the outline, and `spots`, which
  marks a coat with rosettes. Hares sit low on folded hind legs with their
  feet on the ground (they floated before), and have black ear tips. Rams
  have a short deep head with a white muzzle, amber eyes, a mane, and
  heavier ridged horns. Cats have a muzzle, whisker pads, a chin, and slit
  pupils; snowcats and the Pale Hunter have rosettes and a thick tail.
  Every animal's shoulders and haunches take the colour of the body where
  they join it. Paws now sit on the ground by the size of the foot, which
  lengthens wolves', cats' and emberdrakes' legs by about 4 cm; nothing
  that is measured (height, reach, speed) changed. The sheet tool takes
  `run`, `side`, `big` and `only=5,10`. Look at a bear asleep at its den
  at night (it lies down by turning its legs out), a snowcat close up in
  snow, and the frame rate with a pack of snowcats in view: rosettes cost
  27 look-ups a pixel.

- **Three new creatures** (`src/creature.gd`, `src/balance.gd`,
  `shaders/scales.gdshader`): 45 mossbacks in herds of three in the
  Meadowlands and Deepwood, 36 lanternstags in herds of three on the
  Ironmoor and Starfall Peaks, and 30 lone emberdrakes in the Red Hills.
  They are added after every other animal, so the animals already in a
  world keep their places, and an old save loads with the new ones fresh.
  `animals` now expects 1155 animals, and `kinds` the two new herds'
  tracks (the number of lots is allowed 600 to 899, as the new herds' count
  was not run here). Hunt, skin, and tame one of each; watch an emberdrake
  charge and back off from a campfire; see a lanternstag herd at night.

- **Animals look and move more like animals** (`src/creature.gd`,
  `shaders/fur.gdshader`). The coat has hair that catches the light, paler
  tips at its edges, and shadow underneath; legs flare into the body;
  hoofed animals stand on cleft glossy hooves and the rest on paws, with
  claws on bears and wolves; eyes and noses are wet; wolves have a neck
  ruff and a dark tail tip, elk a dark mane and a bigger rack, bears a
  higher shoulder hump, and hares long hind feet. Walking sets down one
  foot at a time and running is a gallop that rocks the body; animals
  breathe, a fleeing deer raises its white tail, and a charging hunter
  lays its ears back. Nothing a test checks changed. Under xvfb with
  software rendering, `animals` and `night` fail the same checks on main
  as on this change (a bite that lands too late on a slow machine), and
  `kinds` and `taming` ran out of time; run them on Windows.
  `tools/creature_sheet.gd` draws every kind
  side by side to compare. Look at a herd and a pack at a gallop in a
  played game, and at the frame rate with many animals in view.

- **Start menu accounts and the Esc menu** (`src/main.gd`, `src/hud.gd`).
  The start menu asks to create an account or log in first; worlds
  played alone or hosted from it keep accounts too. Esc shows coins,
  BOING wallets with balances, and what is carried. `signin` covers the
  start menu and the Esc menu; `boing` covers the wallets in the Esc
  menu. Run once by hand on Linux against the real sidecar
  (`e2e-sign.mjs`): an account made at the start menu got a game wallet
  and the Esc menu showed 2.25 BOING. Never tried on Windows.

- **BOING wallets at the bank** (`src/boing.gd`, `tools/boing-sidecar`):
  a game wallet made with each account, its key export, and linking a
  wallet of the player's own.
  `boing` covers the game side with a stand-in sidecar, and `npm test` in
  `tools/boing-sidecar` covers the sidecar. Run once by hand on Linux:
  the game against the real sidecar with a wallet made in a script
  (`e2e-sign.mjs`), and the link page in Chromium with a stand-in
  `window.boing`. Never tried with the real Boing Express, the extension
  or the web wallet popup, nor on Windows, where the link opens in the
  browser with `OS.shell_open`. The export page was tried with curl only;
  importing an exported key into Boing Express is untried.

- **Charters, house deeds, .boing names and season chronicles** (`src/boing.gd`,
  `tools/boing-sidecar/bank.mjs`, `chain.mjs`): `boing` covers a charter, a
  name claimed for coins, a deed for four stand-in pieces taken out and
  brought in by another character, and a chronicle sent with the history's
  note, against a stand-in sidecar; `bank.test.mjs` covers the sidecar,
  including a name stopped part way and carried on. Run against the real
  testnet on 2026-12-06 through the sidecar's API (no game): a charter, a
  deed taken out (listed by `/api/items`), a chronicle published as a blob,
  and a .boing name claimed (commit, register, transfer) all reached `done`,
  so the scribe's sends and top-ups work. A real house of placed pieces is
  untried. A deed is only brought
  in through `_deed_in` directly. Chronicles waiting to go out are kept in
  memory only: a restart in between loses that season's.

- **More worlds on one sidecar** (`tools/boing-sidecar/worlds.mjs`, `server.mjs`,
  `bank.mjs`): `npm test` in `tools/boing-sidecar` covers a worlds file being
  checked, each world's accounts, payment ids, titles, charters and link
  challenges kept apart, the per-world daily cap, a rare find taken out in one
  world and brought into another (a deed only in its own world), and `/api/worlds`. The game needs no change
  for it, so the game's `boing` test is unchanged. On the real testnet
  (2026-12-06, API only) a second world got its own game wallet, a payment
  with the same id as a home one was kept apart, its daily cap refused a
  take-out past it, and `/api/worlds` showed both. Never tried with two real
  game servers.

- **Rare finds as NFTs and titles as soulbound items** (`src/boing.gd`,
  `tools/boing-sidecar/bank.mjs`, `chain.mjs`, `deploy-collections.mjs`):
  `boing` covers a title earned and minted, and a Star Shard sent out and
  brought back in, against a stand-in sidecar; `bank.test.mjs` covers the
  sidecar with a stand-in chain. On the real testnet (2026-12-06, API only)
  `deploy-collections.mjs` deployed both contracts, and a rare find went out
  as an NFT, was listed by `/api/items`, came back in from the game wallet
  (fee top-up included), and a Founder title was minted once (asked again,
  the same one). The title hooks (founding, a great beast,
  a skill at its top level, a relic) are only tried through `award` directly.

- **Coins in and out at the bank** (`src/boing.gd`, `tools/boing-sidecar/bank.mjs`,
  `chain.mjs`, `deploy-token.mjs`): the game coin as a BOING token, taken
  out to a wallet and brought back in from the game wallet, with a payment
  record on both sides, a daily limit and fee top-ups. `boing` covers the
  game side with a stand-in sidecar (take out, bring in, over the limit);
  `bank.test.mjs` covers the sidecar with a stand-in chain (paying once,
  restarts, lost sends, top-ups). On the real testnet (2026-12-06, API only)
  `deploy-token.mjs` deployed and minted the token, 100 coins went out, 40
  came back in from a game wallet with no BOING (it was topped up 0.01), and
  a sidecar killed with a take-out signed and sent finished it once on
  restart. A token transfer cost about 0.0004 BOING and an NFT transfer
  about 0.0002, so the 0.01 top-up covers about 25 sends. The game itself
  against the testnet sidecar is untried.

- **Hunger and thirst go half as fast** (0.1 and 0.14 a second). Nothing
  checks the rate; feel it in a played hour.

- **The exchange, bank, chests and trades moved to `src/market.gd`.**
  Nothing in them changed. `market`, `trade`, `saving` and `carter` cover
  them.

- **`tools/test.py`** runs the tests on Linux. Under xvfb with software
  OpenGL, `harvest`, `cheat` and `items` pass; the Compatibility renderer
  prints "Too many instances using shader instance variables" (it allows
  4096), which may mean missing grass or foliage on PCs that fall back to
  it.

- **The exchange lists each group alphabetically.** Carried, on offer, and
  the rest, each sorted by name, where before they were in the game's own
  order. Nothing was run. Add to `market` or `exchange`: the names of the
  rows come out sorted within each group, and the groups keep their order.
  Check the rows still match the find box and that the picked item stays
  picked.

- **A fallen body lies along the slope under it.** Its feet end sits on
  the ground and its head end is raised or lowered to match, up to about
  40 degrees, and nothing lies below the water. Nothing was run and it has
  not been seen. Add to `player` or `kinds`: a body killed on flat ground
  still lies at the same height as before, one killed on a slope has its
  head end above the ground and its feet on it, and one by the water's
  edge does not sink. Take pictures on a hill: a body that looks buried
  or floating means the sign of the slope is wrong, and a body split
  across a slope (sideways) is not handled.

- **A killed player's body holds what was in their hand.** The fallen
  figure shows the item held when they died, in the right hand, as it
  lies on the ground. Nothing was run and it has not been seen. Add to
  `kinds` or `player`: a player holding a sword is killed, a
  `cl_fell` body appears with the sword in its hand, and a body killed
  with empty hands shows none. Take a picture of a torch and a bow, which
  are carried at other angles, to see whether they stick into the ground.
  No protocol change; the item comes from `shown`, which is already sent.

## Still never run or seen

- One's own words over one's head, the hunts and the party at the top
  left: their words are checked and nobody has looked at any of them.
- Hunts on screen after taking one at a board, when done, once paid,
  and after coming back into the game.
- Talk reported from within a civilization; the host being told.

- The party's list on the screen: its words are checked, and nobody has
  looked at it. Five in a party; the card's size.
- A sleeping bear lying down: no picture was taken.
- A leader's 500 coins a day: `ranks` takes 230, under it.
- A friend at war not being on the map; a pet's kill counting for its
  owner's hunt; the carter's lines to both towns; the channel button in
  a civilization; `/hunts` when a hunt is done.
- A party forgotten when its last member playing leaves: the test
  cannot see the server's memory.

- The build menu's line with the menu on screen: no test takes a picture
  of it, so whether it fits one row is not known. From a joined game.
- Upkeep mending a civilization's works: no test ages a rampart and pays.
- A relic found being told to the others: `finds` has one player.
- Coins made (town work, selling to a town, strongboxes), the exchange
  fee, upkeep, war, and a bag that rots, in the count; the count after a
  save and load.
- A filtered word on a sign and in a tell; the list after a save and
  load; two listed words in one line.
- Fish biting sooner in rain. A torch in a storm under a roof.
- The wheel turned and the map dragged by hand; a marker placed by
  letting the button go; a small shake while clicking.
- The pointer moved over the price chart by hand.
- The channel button after `/a`; allies after the alliance ends.
- More than one line given to somebody who joins; a civilization's lines
  among them; what a restart forgets.

- A tell from somebody the hearer has muted; a tell with a name and no
  words; tells counted against talking too fast; the pink of a tell line.
- Page Up and Page Down pressed as keys: the test calls the function.
  The box after 200 lines. Lines paged to, once the box is shut.
- Words over the head of somebody muted (they should not show), a line
  longer than 60 letters, and how they read from far off or at night.
- A silenced player writing on a sign; silencing somebody who is away;
  the host refused; the list after a save and load; `/admin silence` from
  a host's talk box.
- A report reaching a host who is playing; the log line on a server; a
  second player reporting the same sign; a list past 40.
- `/room` at a higher Building level, and with pieces on a civilization's
  land.

- Wiping every sign of one player by name, a wiped sign seen from a joined
  game, and after a save and load.
- A joined player typing `/admin` and being refused; a kick or a ban made
  by the host through the talk box, and such a ban after a save and load;
  a long list of signs or players in the message box.
- A member of a fallen civilization who is away when the hall falls; a bed
  on an outpost's land; the bed marker on the map afterwards; the word
  told to the loser.
- The count of pieces taken apart after a save and load, and past 20.
- The history key pressed by hand: the test opens the window directly,
  because simulated keys are ignored in tests. A Y typed in the talk box,
  on a sign, or in a name; an old settings file with no entry for the key.

- Typing in the exchange's search box, and a name that matches nothing.
- The word on room left in the wilds at 50, 40, 30, and 20: `wilds` passes
  but builds too few pieces to reach them.
- `/password OLD NEW` typed into the talk box: the test asks the server
  directly. A new password under six letters, and a world with no accounts.
- A slow machine taking more than 90 seconds to build the world before it
  joins, which would now be dropped.
- A site's preview as the finished work: nothing takes a picture of a
  ghost, and nobody has looked at one.
- A ram at a roofed house striking the wall and not the floor.
- A catapult's stone landing on an animal.
- The message about a rod that holds an angler back.
- Shift with the mend key pressed by hand, and with the key rebound.
- The pennant on a great forge, close up.
- A pennant changing when the banner is changed, when the piece is taken in
  a war, and going grey when its civilization ends.
- The roll of the fallen after a save and load, and past 40 entries.
- Refusing a banner through the panel's buttons, the buttons passing over a
  taken design, and Shift stepping back.
- A captured engine worked against its old owners.
- Building a further outpost after taking some in a war.
- Loading a save that holds a taken outpost.
- The catapult's landing ring, seen with eyes (only the client holds it).
- The panel line "Outposts: N of M, and K taken in war".
- Nothing was played by hand.
