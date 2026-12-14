# Roadmap 2.0

The first roadmap ([ROADMAP.md](ROADMAP.md)) took the game from a small island to a persistent world with skills, trade, civilizations, and war. All seven of its phases are built as far as code alone can take them.

That roadmap was about **breadth**: getting every system to exist. This one has two aims:

- **Large shared worlds.** The goal is a world many players live in at once, always on, in the manner of an online role-playing game. The first roadmap built for a few dozen players; this one builds for hundreds.
- **Depth and quality.** Making what exists feel good, giving each system more to do, and adding the things a player would expect to find and does not.

## Where the game stands

**What is there:** one island in five regions; eleven skills and five tiers of resources and tools; hunger, thirst, warmth, and death that costs what you carry; three market towns with a bank and an exchange; civilizations with land, levels, upkeep, alliances, and war; first and third person; and one look across every menu.

**What holds it back:**

- **It had never held a crowd.** When this was written nothing above two players had been tried, and every animal and player was sent to every player. That part is now fixed (see 2.2). Each player's own game then decided where they were, which the server now checks step by step, and the island, then 640 metres across, was one a hundred players would strip in an evening; it is now four times as wide.
- **Nothing has been played by hand.** Every rate, price, and damage number is a first guess, and no sound has been listened to.
- **Systems are wide but shallow.** There are three kinds of animal, one kind of wall, one way to fight with each weapon, and little to find by exploring.
- **Checking is slow.** The self-tests print lines that have to be read by eye, and nearly all the game's rules live in one file of 3,800 lines.
- **Parts of the screen lag behind.** The menus were restyled; the bars, inventory list, and key help in the corners were not, and nothing scales with the size of the screen.

## What 2.0 is for

1. **A world that holds a crowd.** Room for everyone, a server that decides everything, and nothing sent that a player cannot see.
2. **Feel before features.** Fix what a first hour of play shows before adding more.
3. **Depth over new systems.** Give each thing that exists a reason to choose it over the others.
4. **A world worth walking.** Something to find in every region besides a better tree.
5. **A home worth keeping.** More to build, grow, cook, and store.
6. **Cheaper to change.** Tests that say pass or fail, and numbers kept in one place.

## How large is large

One server program runs one world. With the work in 2.2, the aim is **a hundred or more players in one world**, and the honest position is that the real ceiling is unknown until it is measured with stand-in players. Thousands in one world, as the largest online games have, needs a world split across many servers, which is a different and far larger project. If a world fills up, the first answer is more worlds, each its own server.

## Phases

Each phase leaves the game playable. Sizes are relative, as before: S is about one session of work, M is several, L is many. Each item is marked **Improve** (makes something that exists better) or **New**.

### 2.1 Foundations for quality (M)

Small, unglamorous, and it makes every later phase quicker and safer.

- **Improve: a test runner.** One command runs every self-test and prints pass or fail for each, with the reason. Today each test prints numbers that someone has to read.
- **Improve: one balance sheet.** Move damage, experience, prices, upkeep, hunger, and cold rates into one file, so tuning is editing a table.
- **Improve: split the big file.** Move the self-tests out of `world.gd` into their own files, then crafting, needs, and saving.
- **Improve: the screen scales.** Menus and the display keep their size relative to the window, so they are not tiny on a large screen.
- **Improve: restyle the display.** Bars, inventory, prompts, and messages in the same look as the menus; the wall of key help replaced by a short line and a help screen.
- **New: a pause menu.** Esc opens Resume, Settings, and Quit to menu, in place of "Esc, then Q".
- **A first played hour, by you.** A short list of what felt wrong, which sets the order of what follows.

**Done when:** one command says whether the game still works, and a number can be tuned without hunting for it.

**Built:**

- `test.cmd` runs all twenty self-tests, three at a time, and prints pass or fail with the reason. About three minutes.
- `src/balance.gd` holds about ninety numbers: needs, cold, fighting, animals, gathering, skills, prices, and civilizations. The scripts read them from there.
- The self-tests moved out of `world.gd` into `src/world_tests.gd`, which took a third off the big file.
- The screen scales with the window.
- The display is restyled to match the menus, and the wall of key help is now one line, with the full list on a Controls screen.
- Esc opens a menu: back to the game, controls, settings, leave for the start menu, quit.
- A tame animal goes round water and fires to reach its owner, where before it stood still.

**Loose ends:**

- Crafting and needs are still inside `world.gd`. Saving has moved out, to `saving.gd`.
- What each item does and what things cost stay in their own tables in `items.gd` and `structure.gd`, not in the balance sheet.
- The first played hour is still to come.

### 2.2 A world for many (L)

Everything else in a shared world rests on this, so it comes straight after the foundations.

- **Improve: the server moves every player.** Each game sends what keys are held and the server decides where the player is, which closes the last large way to cheat.
- **Improve: each player is sent only what is near them.** Animals, players, buildings, and resources beyond sight are not sent at all.
- **Improve: a much larger map.** Several times the width, built and loaded in pieces as players move, with more market towns so newcomers do not all arrive in one place.
- **Improve: animals and resources by the piece.** Each piece of the map keeps its own, wakes when a player is near, and sleeps when nobody is.
- **New: stand-in players.** A program that joins as fifty or a hundred players who walk, gather, and fight, so the ceiling is measured and not guessed.
- **New: accounts.** A name and a password kept by the server, in place of an id kept on each PC that anyone could copy.
- **Improve: saving that scales.** Only what changed is written, a little at a time, with backups and a version number so an update never costs a world.
- **New: a list of worlds over the internet**, with how many are playing in each.
- **New: tools for whoever runs a world.** Kick, ban, announce, and a log.
- **Improve: war hours and upkeep on real time**, since an always-on world goes through a game day every eight minutes.

**Done when:** a hundred stand-in players share a world for an hour, the server keeps up, and none of them can be anywhere the server did not put them.

**Built so far:**

- **Stand-in players.** `crowd.cmd` starts a server and joins it as any number of stand-ins, who walk and swing, and reports frames, data sent, and processor use. `test.cmd` joins as 25 of them on every run.
- **Each player is sent only what is near.** Games tell only the server where they are; the server passes on players within 200 m and animals within 160 m, the far ones at a quarter of the rate. A second test checks that a player and animals really vanish out of view and return.
- **Animals sleep.** Wild animals with no player near stand still. An empty server fell from 44% of a processor core to 10%.
- **A server draws nothing.** No sky, display, sounds, or bodies with shapes for players nobody is watching.
- **Up to 500 players** can be asked for, where the limit was 32.

**What the measurements say** (one PC running the server and the crowd together):

- Before: players began to be thrown off at 60, and at 100 half were.
- Now: 100 use 61% of one core and 760 KB a second; 150 use 74%; 200 hold at 91%, which is the limit on this PC.
- The island is the next limit, not the server. At 640 m across almost everyone is within 200 m of dozens of others, so "only what is near" saves less than it will on a larger map.
- Animals are the largest cost per head: 62 of them awake take a third of a core. More animals on a larger map need them cheaper as well as asleep.
- Stand-ins only walk and swing. Real players gather, build, and fight, and the tests so far ran for under a minute, not an hour.

**Built next, the larger map:**

- **Four times the width.** The island is 2,560 m across, sixteen times the area, with about 23,000 trees, rocks, and bushes where there were 1,460. Woods are thick in places and open in others.
- **Loaded in pieces.** The map is cut into pieces 64 m square. Each game makes the ground and what grows on the pieces around its player and clears them away behind; a coarse sheet stands in for the land further off.
- **Resources by the piece.** What grows on a piece is worked out from its number, so no game is told. The server keeps no tree or rock, only what is left of the ones that have been cut, and tells a game about those near its player. A new test checks this with two games.
- **Nine market towns** where there were three. New characters are shared out among the three in the first region.
- **620 animals** where there were 62, and cheaper ones: an animal asks who is near by looking in the squares around it, not by asking every player, and one with nobody within sixty metres thinks a third as often. Its body is only made in a game once it is near enough to see.
- **Swings and arrows** are told to games within 120 m, not to everyone.

**What the measurements say now:** 100 stand-ins use 34% of a core (61% on the small island) and 200 use 50% (91%). 400 nearly held: 397 stayed, at 89% of a core, but the program playing the crowd had run out of processor itself, so the server's own limit is somewhere above 200 and not yet found.

**Known gaps in what was built:**

- On a server with nobody at it there are no trees or ground for an arrow or an animal to meet. Hills stop arrows, by sum; tree trunks do not, and animals walk through trees there.
- Animals are put at the height of the ground, so a tame one standing on a raised floor sinks into it a little.
- Buildings and bags are still told to every player however far away, and every building is sent to a player who joins.
- There are no new kinds of animal or resource yet, only more of them; those belong to 2.5.

**Built after that, the server's word on where everyone is:**

The plan above was for each game to send its keys and the server to do the walking. What was built instead is the server checking every step each game reports, which closes the same ways to cheat for far less. The server holds no ground, trees, or rocks to walk a player over, and making them around every player would cost more than everything else it does; and walking would wait on the network. So each game still moves its own player, and the server refuses any step that is too far for their speed and stamina, too high for a jump, under the ground, or through a wall, floor, or roof, and puts the player back. It works out falls itself. A new self-test tries each cheat with two games, and walks, sprints, jumps, and stands on a raised floor honestly to see that an honest player is left alone.

- **Not checked:** walking through trees, rocks, animals, and other players, which are solid only in each game; a dart of about five metres; and sneaking.
- **Cost:** none that could be measured. 200 stand-ins use 51% of a core, as before, and none was put back.
- **Not tried:** a real player on a poor connection. The checks allow for messages held up for about half a second; longer than that and an honest player is pulled back a few metres. Swimming was not tried by a test either.

**Built after that, accounts and saving:**

- **Accounts.** A world run by `server.cmd` gives each name to whoever first joins under it with a password, and asks for that password from then on. The password is never sent and never held by the server: the game answers a question made up afresh each time. Eight wrong guesses shut a name for five minutes. A test joins as several players in turn, and again after the server is stopped and started.
- **Saving a part at a time.** The save is a folder of small files. Once a minute the server goes round them, one a step, and writes only those that have changed. With 200 stand-ins a round wrote about 170 files and 130 KB, and no frame ran long. Over four runs the server used between 53% and 63% of a core, against 51% before, so accounts and saving together cost a little.
- **Backups and versions.** A copy of the folder is kept each time the world is loaded or erased and every two hours, the newest six. An older game leaves a newer save alone. A world kept the old way, in one file, is read once and moved over; a test starts from one.

**Known gaps in these:**

- A player can now change their own password with `/password OLD NEW`; this is checked in the accounts test. A forgotten one still needs whoever runs the world.
- The connection is not secret, so a listener could try guesses against a join they overheard, and someone able to change what is sent could take over a player who is already in.
- A server cut off in the middle of a round can leave two files a minute apart, so one side of a trade made in that minute can be lost.
- A game that connects and never says who it is is now dropped after 90 seconds; until then it hears what everyone is told. Checked in the accounts test with a wait of 5 seconds.
- The timed backup was tried by a test, but two hours of running was not.

**Built after that, tools for whoever runs a world:**

- **Typed into the server's window:** `say`, `kick`, `ban`, `unban`, `bans`, and `password` to give an account a new one. A ban covers the name, the character, and the address last joined from, and is kept with the world.
- **A log** beside the save: joins and leaves with addresses, new accounts, wrong passwords, players killed by players, everything typed above, and players the movement checks keep putting back.
- A test has a player kicked, banned, tried again under a new name, let back, and given a new password, and reads the log.

**Known gaps in these:**

- A game hosted for friends now gives its host the same commands, typed as `/admin` in the talk box; a test runs `players` and `wipe` this way, and nothing else. Nobody else inside a game has any powers.
- A ban by address catches everyone behind one router and is lost when the address changes.
- The test sends each line over the network to be run as if typed; typing into a real server's window was not tried, nor was the log growing past its limit.

**Built after that, wars and upkeep by the real clock:**

- A world run by `server.cmd` counts real days: 24 real hours' notice of a war, buildings broken only between 19:00 and 22:00 by the server's clock (`--war-hours` changes it), damage made good at midnight, three real days of truce and of protection, and upkeep every seven.
- Games learn the server's clock, and show the war hours and the server's time in the civilization window.
- A world that changes clocks has its dates moved across on loading.
- A test with two players moves the clock on and sees each of these.

**Known gaps in these:**

- One window of war hours suits one part of the world. Players far from the server's time zone get them at a bad hour, and there is no second window.
- Time goes on while a server is stopped, so a long stop can begin a war with nobody there. Nothing puts wars off for it.
- Nothing warns players as war hours draw near or open.
- The test moves the clock by hand; no real day of running was tried. Changing clocks was tried only on a world with no civilizations.

**Built after that, the list of worlds:**

- `list.cmd` keeps a list that servers tell they are up and games at the menu ask. Listed worlds show on the start menu with their players, whether they keep accounts, and their war hours.
- A world is listed under the address its message came from. Messages are limited in size and in how often they come, and names are cut and cleaned.
- A test runs a list, a server that tells it, and a game that asks it, and tries what the list should refuse.

**Known gaps in these:**

- Nobody keeps a list for this game, so the address built into the game is empty and each player has to be given one. That needs a PC with a fixed address that is always on.
- The list does not check that a world can be joined, or that what it says of itself is true.
- It is plain HTTP: not secret, and not safe from someone standing in between.
- A world behind the same router as the list is listed under an address others cannot use.
- Tried on one PC only, never over the internet.

**Everything listed for 2.2 is now built, and its "done when" has been run:** a hundred stand-in players shared a new world for an hour (26 November 2026).

- All hundred stayed joined for the whole hour and none was put back.
- The server held 60 frames a second in every five-second count but the first, before anyone had joined. The slowest single frame with players in was 26 ms, while they were joining; after that the worst was 24 ms.
- The server used between 18% and 36% of one core, and its memory did not grow: 212 MB, then 184 MB for the second half hour.
- It sent about 500 KB a second in all, about 5 KB a second to each player, and wrote 6.4 MB to disk over the hour for a world that takes 0.7 MB.
- One fault showed, at the very end: when all hundred left in the same moment the server wrote about three thousand error lines, sending to players who had already gone. Two things did it: the news of the civilizations went out again after each leaver, and every game was told of every other game's coming and going. The news now goes out once, and games are no longer told of each other's connections, which nothing used. A hundred leaving at once now writes no errors.

**What that hour does not show:** the server and the crowd ran on one PC with 16 processor threads, over no real network. Stand-ins walk and swing; they do not gather, build, trade, fight, or found civilizations, so real players would ask more.

### 2.3 Fighting and danger (M)

- **Improve: each weapon has a job.** Spears reach further and can be thrown; swords swing faster; axes are slow but break shields and buildings. Today a sword is simply a better spear.
- **Improve: blows you can read.** Animals and players wind up before they strike, hits stagger, and other players see a raised guard.
- **Improve: arrows fly.** Travel time and drop, so range is a skill.
- **Improve: the torch burns down**, and keeps wolves back while it is lit.
- **Improve: a wolf told to stay, stays.** Today it wanders off to fight.
- **New: many more animals.** Several kinds for each region, harmless and dangerous, so the outer regions hold something other than tougher wolves.
- **New: creatures that need a group.** A few so strong that several players must fight together, each with a lair and a reward worth the trip.
- **New: night worth fearing.** Darker nights, and something that only comes out after dark.
- **New: tamed animals fight beside you** against other players in a war.

**Done when:** choosing what to carry into a fight is a real decision, and a night away from a fire is a risk you plan for.

**Built so far, each weapon has a job:**

- **Pace and breath.** A sword strikes every 0.35 s for 8 breath, a spear every 0.55 s for 10, an axe every 0.7 s for 14. The server holds each to its pace.
- **The spear** reaches 4.8 m (it was 4.3) and can be thrown with Q. A thrown spear lands a quarter harder, loses three uses, and lies where it fell to be picked up.
- **The axe** against a raised guard lets twice as much through, costs the blocker three times the breath, and wears the shield three times as fast.
- A test with two players checks all of it.

**Known gaps in these:**

- None of the numbers has been tuned by play. They are first guesses.
- A thrown spear lies on the ground as a bag like any other.
- Its wear stays with the thrower, so someone else who picks it up gets it as new.
- One that lands in deep water lies on the bottom.
- Animals do not block, so against them an axe is only slow.

**Built after that, arrows fly and blows can be read:**

- **Arrows and thrown spears take time and fall.** An arrow leaves at 60 m a second and a spear at 22; the server follows each through the air a step at a time, and every game near shows the same arc.
- **Animals draw back before they strike**, for 0.45 s, and miss a player who has stepped out of reach by then. Other games see the drawing back and the lunge, which they did not before.
- **An animal that is hit flinches** and stands still for a quarter of a second.
- **A clean blow from a player staggers**: 0.4 s of not striking back and moving slowly. A blocked one does not.
- **A raised guard shows** to the players near, as a lifted arm.
- Tests check a boar's strike, a step away from it, the flinch, the guard being seen, the staggers, and a spear thrown level falling short.

**Known gaps in these:**

- None of it has been seen by eye. The drawing back is the animal's body sliding back a little, and the guard is one arm lifted; whether either reads well in play is not known.
- Players did not wind up when this was written; they do now, see "players wind up" further down.
- Animals' bites do not stagger, so that a pack cannot hold a player still.
- A sword's pace is close to the flinch, so a sword can keep a lone animal from moving much, though it still strikes.

**Built after that, the torch and the wolf that stays:**

- **The torch burns down:** ten minutes in the hand, counted by the server a second at a time, and then it is gone. Put away, it does not burn.
- **A lit torch keeps wolves off**, unless the wolf has been hurt. Boars take no notice.
- **A tame animal told to stay guards its spot:** it fights only what comes within 7 m of where it was told, and goes back there afterwards. Before, it followed each fight further off and never came back.
- Tests check a wolf beside a lit torch, the torch burning out, the wolf attacking after, and a staying wolf going back to its spot.

**Known gaps in these:**

- Ten minutes and 7 m are first guesses.
- A wolf held off by a torch simply loses interest; it does not circle or wait at the edge of the light.
- The torch gives the same light to the end; it does not gutter before it goes out.
- Where an animal was told to stay is not written to the saved world as such: after a server is stopped and started, its spot is wherever it stood when the world was saved.

**Built after that, night worth fearing:**

- **Nights are darker.** The moon gives a little over half the light it did and the fill light at night about half. Looked at in screenshots: a town is still readable by its lanterns, open country is shapes.
- **The shadowcat**, a fourth animal, out only at night: 90 of them, alone, away from where players begin. It sees further than a wolf (24 m), outruns a sprinting player (8.4 m a second against 7.8), and bites for 20. Fire and a lit torch keep it off. At first light it is gone until dark, and it cannot be tamed.
- Its body is black and its eyes glow pale green. Looked at in screenshots by day and by night: at night the eyes are what is seen.
- A test checks that it hunts in the dark, will not be fed, is gone by day, and comes back after dark away from the player.

**Known gaps in these:**

- The numbers are first guesses. A lone new player away from light at night may simply die to one; that has not been played.
- At first light a shadowcat is gone in an instant, even one a player is looking at. It does not slink off.
- It has no sounds of its own: its charge is a wolf's growl pitched up.
- The darkness was judged from still pictures on one screen. How it looks on a dim or a bright one is not known, and there is no setting for it.

**Built after that, animals of the regions:**

- **Five more animals, 330 of them, each kept to its own regions**, so the island now holds 1,040: hares (Meadowlands and Deepwood), bears (Deepwood and Red Hills), rams (Red Hills and Ironmoor), elk (Ironmoor and Starfall Peaks), and snowcats (Starfall Peaks).
- **Each behaves in its own way.** A hare bolts and is too fast to chase. A bear is slow and strong, draws back for 0.7 s before it strikes, and takes no notice of fire. A ram minds its own business unless a player comes within 5 m or hurts it. An elk is a big deer. A snowcat is a shadowcat for the daytime: fast, far-sighted, kept off by fire.
- Each was looked at in a screenshot. A test checks that every one stands in a region it belongs to, the ram's two behaviours, the bear's slow blow, the snowcat hunting at noon, and a hare dying to one spear blow.
- That test found that striking any animal after the first three failed where its cry is chosen, which the shadowcat of the step before also did; it is fixed.

**Known gaps in these:**

- All numbers are first guesses and none has been played. In particular nobody has tried to catch a hare, or fought a bear with the time its wind-up gives.
- None has a sound of its own: each uses a deer's, boar's, or wolf's, pitched up or down. These have not been listened to.
- Taming a hare, bear, ram, or elk goes through the same code as the older animals and is not tested for these four. A tame bear is as strong as a wild one, which may be too much.
- Seen only in still pictures: how they move has not been watched. They share the walk of the deer, boar, and wolf they are drawn from.
- 330 more animals cost the server more. The hour-long run of phase 2.2 was with 710 and has not been repeated with 1,040.
- The Meadowlands still have only the hare of their own, and no region has a bird or anything in the water.

**Built after that, creatures that need a group:**

- **Four great beasts**, one each in the Deepwood, Red Hills, Ironmoor, and Starfall Peaks: Old Tusk, the Red Mother, Grey Horn, and the Pale Hunter. Each is a boar, bear, ram, or cat about twice the size, in its own colours, with 6,000 to 13,000 health.
- **A lair for each**: a ring of seven standing stones at a place fixed for the world, at least 150 m beyond the edge of any market town. The beast does not follow anyone more than 40 m from it.
- **Why one player is not enough.** A blow from in front does a quarter of its harm, and the beast faces whoever is nearest; it mends through the fight faster than one player of its region can hurt it from in front; and its blow lands on everyone within about 3 m.
- **A reward worth the trip.** A trophy for everyone who did a twentieth of the harm, and from each trophy one thing nothing else gives: a knife that skins three more hides, the warmest coat, the best shield, and the hardest-hitting spear. The island is told who killed it, and it is back in half an hour.
- Each was looked at in a screenshot, with its stones. A test checks where the lairs are, the blow, the quarter from in front and the whole from behind, both rates of mending, the death, the trophy, and the knife.
- The number that says which version of the game can join which went up, since older games do not know these animals.

**Known gaps in these:**

- **A fight with two players has been run by a test, not by hand.** Two games, each player with a copper sword and striking every 0.7 s, against Old Tusk cut to 1,000 health. Alone and in front, the first lost ground: it went from 1,000 to about 1,210 in eight seconds. With the second behind it, the 1,210 were gone in 24 seconds, both had a tusk, and both were told. Five runs gave the same figures. At that rate the whole 6,000 would take the two about two minutes. In the test the players are put in their places and kept there; whether people can hold those places against a beast that turns has not been tried.
- Every number is a first guess. Whether two are enough or it takes four, and whether a strong player from a further region can do it alone, is not known. The arithmetic says a player with the best sword can out-hit Old Tusk's mending from in front; that is left as it is.
- A lair is found only by coming on its stones, hearing the beast from within about 130 m, or being told. Nothing on the screen points to one.
- A beast that walks into its own stones stops against them, and one drawn to the edge of its 40 m simply turns for home with its back to whoever drew it there, which may make it too easy to hit and run.
- When it comes back to life it appears at the lair in an instant, even with players standing there.
- The Red Mantle, Horn Shield, and Fang Spear are entries in the same tables as the coat, shield, and spears already there, and were not each tried; only the knife was made in the test, and skinning with it was not.
- No sounds of their own, and none listened to: a growl or grunt pitched low.

**Built after that, tame animals in a war:**

- **A tame boar, wolf, or bear fights its owner's enemies.** Any player of a civilization at war with its owner's who comes within 9 m of it, or within 7 m of the spot it was told to stay at, is run down and bitten, with the same drawing back as a wild animal so the blow can be read.
- **Those enemies can strike it back**, with a blade, an arrow, or a thrown spear, and the screen offers them the attack. One that is killed is nobody's any more, its owner is told who did it, and its killer has the meat.
- **Where it does not apply:** outside a war, in a market town, against a newcomer who has fought nobody, and while the owner is out of the game. Then it is as before: tame animals hurt no player and no player hurts them.
- A test with two games checks it: before the war the boar stood 3 m from the other player for three seconds and did nothing, and their blow at it did nothing; in the war it took about 31 health from them in under six seconds, and they killed it. Four runs agreed.

**Known gaps in these:**

- Tested with one boar against one unarmoured player who stood still. A wolf, a bear, several animals at once, an animal told to stay, arrows at a tame animal, and the newcomer and market-town rules were not each tried.
- A tame bear is as strong as a wild one, so a few of them may decide a small war. Nothing limits how many animals a player brings.
- A tame animal does not mend, in a war or out of one, and cannot be fed to heal it.
- An animal whose owner has left the game takes no part and cannot be touched, even in a war on its owner's own land. That keeps it safe, and also means it does not guard a town while its owner sleeps.
- A game only knows which civilization a tame animal's owner is in while that owner is playing, which is why the rule stops when they leave.
- The great beasts are not fought by tame animals: they still will not go near one.

**Built after that, players wind up:**

- **A blow at another player is drawn back before it lands**: 0.2 s for a sword, 0.3 s for a spear, 0.45 s for an axe, 0.25 s for fists. The server holds the blow for that long and then lands it only if the other is still within the weapon's reach and 1.2 m.
- **The others see it.** The arm goes up and back over the shoulder for that time, on every game near enough to see the player.
- **A stagger stops a blow that is drawn back.** So the faster weapon wins an even exchange: a sword that starts 0.05 s after an axe lands first and the axe never comes.
- A test with two games checks all three: nothing landed at once or after a quarter of a second and the axe's 14 landed after; the other player saw the arm go back before being hurt; stepping 9 m away on seeing it, they were not hurt; and struck by their sword, the first player took 31 and did none. Four runs agreed.
- Everything listed for 2.3 is now built.

**Known gaps in these:**

- **Not seen by eye.** The pose is one arm turned further back than a swing; whether 0.2 s of it can be read at all, and whether 0.45 s is enough to act on, is not known. I did not take a picture of it.
- In the test the player who stepped away did so by being moved 9 m in an instant. Whether anyone can walk out of reach in 0.45 s has not been tried; at walking speed that is about 2 m.
- The click now feels a little late to the one striking. That has not been felt by hand either.
- Blows at animals, trees, and buildings are as they were, so fighting an animal and fighting a player now feel different.
- Arrows and thrown spears are not drawn back: their time in the air is their warning.
- **The "done when" for 2.3 has not been judged**: "choosing what to carry into a fight is a real decision, and a night away from a fire is a risk you plan for" is a thing only play can say.

### 2.4 Home and craft (L)

- **New: an inventory screen** with slots for what you wear, and a row of quick slots on the number keys. Today the inventory is a list of words.
- **New: farming.** Seeds from foraging, plots, growth over days, and water.
- **Improve: cooking with a purpose.** More dishes, and meals that help for a while: warmth, stamina, carrying.
- **New: stone and metal building.** Stone walls, doors that open and lock, windows, stairs, and a second storey.
- **Improve: the Building skill unlocks something.** It trains today and gives nothing.
- **New: buildings wear and are mended**, and can be upgraded in place from wood to stone.
- **New: furniture with a use.** A table to eat better at, a rack to dry on, signs to label chests.
- **Improve: chests have owners** outside claimed land, and a limit on how much one player can build in the wilds, so a crowd does not cover the map in huts.
- **Improve: metal armor and rods** in every tier, and tools and armor sold at the exchange.

**Done when:** a player's house says something about how long they have played.

**Built so far, the inventory screen:**

- **A screen of what is carried** (I): every thing is a square with a picture, a count, and a bar for wear, in a steady order: what can be held, gear, food, dressings, raw food, materials. Choosing one says what it does.
- **Pictures without image files.** Each of the 79 things is drawn from a few flat shapes and coloured by what it is made of, so a copper axe and a star axe differ by their metal.
- **Six squares for what is in use**: hand, armor, warmth, shield, pack, knife.
- **Eight number keys**, shown along the foot of the screen in play. Tools and weapons take the first free key as they are made or found. A key holds what is on it, and pressed again puts it away. Food and dressings can be put on keys, and a key then eats or uses that very thing: the server now takes the name of the food or dressing asked for.
- The list of words in the corner is gone; the corner keeps the weight.
- A test checks the keys filling, holding and putting away, eating berries from a key while the eat key still picks stew, a bandage from a key where the game would have picked the salve, the screen showing 31 of 31 things, what is in use, real key presses for I and the numbers, and a lost sword's key going to the next one made.

**Known gaps in these:**

- **Nothing is worn by choice.** The squares show what the game is already using, the best of each kind. Carrying two armors to choose between is not a thing yet, and there is nothing to drag onto a square.
- **No dragging at all.** Things go on keys by choosing and pressing or clicking. Nothing can be dropped on the ground or thrown away from the screen.
- **The keys are kept on the PC, not with the character**, so they are the same in every world and do not follow an account to another PC.
- The number keys themselves cannot be changed in Settings, though a number given to another action there is left to that action.
- With all eight keys taken by things still carried, a new tool goes on none and nothing says so.
- The pictures were looked at in one screenshot at one size. Some are hard to tell apart at the size of the row in play: hide, leather, and pelt differ only by colour, and so do the three meats.
- The screen was not used by hand: clicking, right-clicking, and the wheel over the list were not tried, only the functions behind them and key presses fed in by the test.

**Built after that, farming:**

- **Seeds from foraging.** Every third picking of a bush gives a seed.
- **Garden plots**, a new piece to build (4 wood, 2 fiber). E plants a seed, waters from a full waterskin, or harvests, whichever the plot needs; the prompt says which.
- **Growth over days, and water.** Squash is ripe after two days of wet soil. Dry soil grows it at 0.4 of that speed, so five days. A watering lasts a day; rain wets every plot and the soil stays wet two minutes after it stops.
- **It shows.** The crop has four sizes, the last with orange squash on it, and wet earth is darker than dry. Every game near or far is told when a plot changes.
- **A ripe plot gives 4 squash and 2 seeds**, so a garden can grow. Squash is a new food: 35 hunger and 10 thirst, eaten as it is.
- Plots are saved with what is growing in them, and the saving test now checks one comes back half grown.
- A test checks the seed at the third picking, planting, a refusal with no seeds, 0.10 grown after half a day dry, 0.35 after half a day watered, the water running out, rain finishing it, and the harvest.

**Fixed on the way: animals go round what is in their way.** An animal ran straight at where it was going, and one with a tree or rock in the way ran on the spot for good. That was why the taming test failed about one run in three: the tame wolf told to stay was sometimes put behind something. An animal that gets nowhere for a third of a second now turns aside for a moment and goes on. The taming test then passed 8 runs of 8. This changes wild animals too: a wolf is no longer shaken off by putting a tree between you.

**Known gaps in these:**

- **One crop.** There is nothing to choose between. Squash is now baked and goes into a hearty roast. Cooking with a purpose is the next item and is where more crops belong.
- **Growth goes on with nobody near and nothing eats or tramples a crop.** A ripe plot waits for ever, and outside claimed land anyone can harvest anyone's plot.
- A roof over a plot does not keep the rain off it.
- Watering needs a waterskin even with the sea a step away.
- There is no farming skill: planting and harvesting train Foraging.
- A plot can be built anywhere a piece can, on sand or rock or right on top of a bush, and it sinks into sloping ground on one side.
- The going-round is a sidestep, not a path: an animal behind a long wall will try one side and then the other and may still not get round. It was checked only by the taming test passing; I did not watch one do it.
- Not played by hand: the plot was planted and tended through the same requests the E key sends, not by aiming at it.

**Built after that, cooking with a purpose:**

- **Three new dishes and a use for stew.** Fish broth, baked squash, and hearty roast are cooked in the menu beside a campfire, as stew is. Squash from a garden goes into two of them.
- **A meal helps for a while.** Stew and fish broth halve the cold (5 minutes, and 3 minutes 20). Baked squash brings breath back half as fast again and takes 30% off the cost of a sprint, for 5 minutes. A hearty roast lets you carry 25 more for 5 minutes. One at a time: a second dish replaces the first, and dying ends it.
- **The server keeps it** with the character, so it is saved and still running after leaving and coming back, and it is the server that says when it has worn off. The player's own game is told, because it shows the meal and reckons its own load and breath.
- **It shows**: a line under the bars says what the meal is doing and counts down.
- **The eat key leaves dishes alone** while any plain food is carried, so a stew is not spent by accident. This changes what F does: it used to eat the most filling thing of any kind.
- A test checks that nothing is cooked without a fire and all four are at one, that F eats a berry and leaves four dishes, that the cold in ten seconds of night is 4.0 and with stew 2.0, that breath back in two seconds is 24 and with baked squash 36, that the limit goes from 80 to 105 with a roast and the server agrees, and that it wears off and ends on dying.

**Known gaps in these:**

- **The numbers are guesses.** Whether five minutes is long enough to plan a trip round, or whether 25 more to carry is worth two cooked meat and a squash, is a thing only play can say.
- Fish broth takes only the plain cooked fish, not trout or anything better, so better fish have no dish.
- Nothing stacks and nothing is stronger for a better cook: the Cooking skill still only gives the odd extra portion at the fire.
- When a carrying meal wears off with a full load, you are slowed at once, with one line of warning at that moment and none before.
- With only dishes left, F eats one of them, the most filling first.
- Not played by hand, and the line on screen was looked at in one screenshot.

**Built after that, stone and metal building:**

- **Stone walls and stone doorways.** A stone wall is 8 stone and takes 1,200 in a war against a wooden wall's 400; a stone doorway is 6 stone and takes 1,000. They go where wooden ones go and join to them.
- **Windows**: a wooden wall with an opening at eye height (3 wood).
- **Doors that open and lock.** A wooden door (4 wood, 2 fiber) or an iron one (3 iron bars, 2 wood, takes 1,500) hangs in a doorway. E opens and shuts it and R, aimed at it, locks it. A locked door opens only for its builder, or on a civilization's land for its members. The leaf swings and is solid where it stands, open or shut. Whether a door is open and locked is saved.
- **Stairs** (6 wood) fill one square and can face four ways. What is walked on is a ramp under the steps; it runs on 1.6 metres past the floor so that it meets ground lower than the house.
- **A second storey.** Aiming high on a wall lays a floor above the room; walls stand on that floor and a roof on those. A floor up there needs a wall under an edge or an upper floor beside it, and the square the stairs come up through is kept open.
- The network version is now 6, so older games cannot join newer ones.
- A test builds a stone room with a window, a doorway, a door, stairs, a floor above, a wall and a roof up there; checks what is refused; walks the player up the stairs (3.3 metres up, ending over the room); and opens, shuts, and locks the door. The saving test now checks a door comes back open and locked.

**Known gaps in these:**

- **Nothing holds anything up.** The rule about what an upper floor or wall needs is checked when it is placed, and only by the game placing it. Take the walls out from under a floor afterwards and it stays in the air. The server checks that a door has a doorway but does not check the rule for upper floors and walls, so a tampered game could place them anywhere within reach.
- **The lock was tested by changing who the door belongs to**, not by a second player trying it, and the civilization case was not tested at all.
- **The stairs were first unclimbable** on any ground lower than the floor, which is nearly all ground: the ramp stopped at floor level and its end was a step too high. They now run down further, and the test walks up them, but on the most level ground it can find, 0.2 metres below the floor. A flight on a real slope was not tried, and ground more than about a metre below the floor will still leave a step.
- Stairs are steep, 41 degrees, close to the steepest slope a player can walk up. Whether they feel right is not known.
- The stairs' ramp sticks out about a metre and a half beyond its square at the foot, buried in level ground. A wall placed across the foot of the stairs is not refused.
- Whether an arrow passes through a window's opening, and what animals do at an open or shut door, were not tested. An open door's leaf is solid and may get in the way in a narrow room.
- There are no stone floors, stone stairs, or stone windows, and wood cannot yet be changed to stone in place; that is a later item.
- Only one storey above the ground.
- R locks a door only when no piece is being placed, since R also turns pieces.
- **Two backups made in the same second share one folder**, because copies are named by the second. This was found when the saving test, a little longer now, began to fail one run in three. The test now waits for a later second; the game itself is unchanged, so a backup made on the spot within a second of a timed one still lands in the same folder.
- Not played by hand. The house was looked at in two screenshots, from the front and the back.

**Built after that, the Building skill unlocks something:**

- **It opens pieces.** Windows and doors at 3, stairs at 5, stone walls and stone doorways at 8, iron doors at 12. The server refuses a piece above a player's level, the menu shows the level a piece needs, and the mouse wheel passes over pieces not yet opened.
- **A piece trains as much as went into it**: 2.5 experience for each thing it costs, least 10. A wooden wall still gives 10, a stone wall 20, a town hall 175. It was 10 for everything.
- **From level 10, taking a piece apart gives back three quarters** of what it cost, not half.
- The test checks one floor gives 10, a stone wall is refused at level 1 with the reason and gives 20 at level 12, the wheel goes from wall to doorway to roof at level 1, and wood back from a wall is 3 at level 12 and from a floor 2 at level 1.

**Known gaps in these:**

- **The levels are guesses.** Level 3 is one small hut, level 8 about ninety wooden pieces, level 12 about fifty stone ones on top. Whether that is a pleasant climb or a chore is for play to say.
- **Placing a wall and taking it apart, over and over, trains the skill** for one wood a time at level 10 and two before. This was so already; three quarters back makes it cheaper.
- **Everyone who built before this starts where their experience puts them.** Building was trained all along at 10 a piece, so a player with a big wooden house already has some levels.
- Pieces already standing are not affected: a low builder keeps their stone walls, and can take them apart.
- The second storey itself needs no level, only the stairs to reach it.
- Three quarters of a small cost rounds down: a window's 3 wood gives 2 back, and a roof's 2 fiber still gives 1.
- Nothing is announced when a level opens a piece, beyond the usual level-up line.
- Not played by hand.

**Built after that, buildings wear and are mended, and wood is rebuilt as stone in place:**

- **Weather.** House pieces and chests weather by the day: wood reaches its worst after 20 days, stone and iron after 100. The worst is half strength in a war. It is reckoned from the day a piece was built or last mended, so the server does no work and sends nothing as days pass; each game works it out from the day.
- **It shows.** Moss patches appear on walls, doorways, windows, doors, and floors: some from three tenths of the way, more from seven tenths. Aiming at a piece says how sound it is and what mending takes.
- **Mending** with B costs the piece's materials by how weathered it is, rounded up, and trains Building.
- **Rebuilding in place.** B on a sound wooden wall, doorway, or door makes it a stone wall, stone doorway, or iron door. It costs the new piece, gives back the take-apart share of the old, needs the new piece's Building level and the right to take the old one apart. A door keeps its lock, whether it is open, and whose it is. A piece with blows on it keeps the same share of them.
- **In a war**, a piece is only as strong as weather has left it.
- Saved with each piece. A world saved before this has every piece sound on the day it is loaded. The network version is 7.
- The test checks a wooden wall is a quarter weathered after 10 days (sound 300 of 400) and a stone wall a twentieth, that mending takes 1 wood and clears the moss, that a door after 40 days is at the worst and costs 2 wood and 1 fiber, and that mended and rebuilt it is an iron door, still locked and still its builder's, for 3 iron bars.

**Known gaps in these:**

- **Weather does not hurt a house enough to matter outside a war.** A weathered wall keeps the rain off and animals out as well as a new one. It is a look and a weakness in a siege, and nothing else. Making neglected huts fall down, which is what would clear a crowded map, was left out on purpose: losing a house while away is harsh, and the limit on building in the wilds is a later item.
- **The strength in a war was not tested**, only the number the blow is reckoned from. The war tests still pass but none of them has a weathered piece.
- **Mending:** Shift with the mend key mends everything weathered nearby. A civilization's upkeep mends its own works, not its members' houses (not yet run).
- Roofs, stairs, and chests weather and can be mended, but show no moss. Campfires, beds, benches, furnaces, racks, and plots do not weather.
- A roof does not shelter what is under it from weather, and rain does not hasten it.
- The moss is flat blocks of one colour. It was looked at in two screenshots at the worst stage; the lighter stage was counted by the test and not looked at.
- Floors, roofs, windows, and stairs have no stone kind to be rebuilt as.
- Rebuilding gives the piece a new number, so anything that remembered the old one would lose it; nothing does today.
- Days are the calendar wars go by: game days on a hosted game, real days on a dedicated server. Twenty real days for wood may be too slow to notice there and twenty game days too fast on a hosted game.
- B is a new key. The settings test passed with it but rebinding it was not tried.
- Not played by hand.

**Built after that, furniture with a use:**

- **A table to eat better at** (8 wood). Food eaten within five metres fills a quarter more, and a dish helps a quarter longer. The message says "at the table" so it is plain when it counted.
- **Signs** (2 wood): a board on a post with up to 24 letters, written from a small box that E opens. The server takes the writing only from whoever put the sign up, or from members on a civilization's land, turns anything that is not print into a space, and cuts it to length. The writing is saved, shown on both faces, and sent to players as they join. The network version is 8.
- **A rack to dry on** was half there already: the tanning rack dried meat. It now dries fish as well.
- The meals test checks cooked meat fills 40 away from a table and 50 beside one, and that a stew there lasts 375 seconds. The house test writes too long a line with a tab in it on a sign, checks it comes out as 24 clean letters on the board, and that a stranger cannot change it. The saving test checks a sign's writing comes back.

**Known gaps in these:**

- **The box for writing on a sign was never opened**, by me or by a test. The tests send the same request it sends. Whether typing in it leaks key presses to the game was not seen; the civilization name box, built the same way, was the model.
- **Nothing checks what is written.** Any words can go on a sign for everyone to read. Whoever runs the world can now list signs, wipe them, strike words out, and silence a player, and a player can report a sign.
- A sign does not belong to a chest. It labels one only by standing next to it.
- A table works through walls and floors, and for everyone, whoever built it: five metres is a plain distance. There is nothing to sit on and nobody sits.
- Drying is at once, like tanning, not over time, and dried fish is made only from the plainest fish. It was not tested beyond the game starting with the recipe in it.
- Tables and signs do not weather.
- The table was not looked at in a screenshot. The sign was, once.
- Not played by hand.

**Built after that, chests have owners and building in the wilds has a limit:**

- **A chest outside claimed land** opens for whoever built it and for the others of their civilization. Anyone else is told whose it is, and cannot take it apart either, full or empty. Its window is headed "Your chest" or with the builder's name. A chest from a world saved before chests had owners has none and opens for anyone.
- **A limit in the wilds.** One player can have 60 pieces standing outside claimed land, and 2 more for each Building level after the first (80 at level 11). Everything built counts but town halls and outposts. Taking a piece apart makes room. The last ten, five, three, two, one, and none are told as they are built. Land a civilization claims does not count, so founding one lifts the limit there.
- The count is made by the server when a piece is placed, by going through every building. Nothing new is saved or sent, so the network version is still 8.
- A new test, `--test-wilds`, checks both: the chest's builder, a stranger, and a member of the builder's civilization; and with room for two pieces, that a third is refused, and that taking one apart lets one more be built. There are 44 tests.

**Known gaps in these:**

- **Everything else in the wilds can still be taken apart by anyone**, who gets the materials. Only chests are protected. A hut in the wilds is safe only as long as nobody wants its wood. Whether that is right is a question of what the wilds are for; it does keep an abandoned camp from standing for ever.
- **Room left in the wilds** is told at every tenth piece and the last few, and `/room` asks. The build menu says too, asking the server each time it opens; nobody has seen the line on screen.
- **Nothing makes room by itself.** Pieces of a player who never comes back count against nobody else, but they stand for ever unless somebody takes them apart. Weather does not bring them down.
- A piece counts against whoever built it, even after the land under it is claimed by somebody else's civilization and then let go.
- The count goes through every building in the world each time a piece is placed. That is quick for thousands and was not timed for hundreds of thousands.
- A chest in the wilds cannot be broken open in a war. War reaches buildings only on the enemy's land.
- The two players in the test are one player with the chest's builder changed under it, as in the door and sign tests; no second game took part.
- The numbers 60 and 2 are guesses. A plain house is about 25 pieces.
- Not played by hand.

**Built after that, rods in every tier, and tools and armor at the exchange:**

- **Metal armor was already there** in all four metals. Nothing was added to it.
- **Rods.** A copper, iron, cobalt, and star rod, each made at a workbench from one bar, three of the tier's wood, and three fiber. A rod holds the fish of its tier and below: the best fish hooked is the lesser of what Fishing allows and what the best rod carried holds. A rod lasts half as many casts as a tool of its tier lasts swings: 60, 100, 160, 240, 350. The best rod carried is the one used and the one that wears.
- **This makes the plain rod worse than it was.** Before, Fishing level alone decided the fish. A player with Fishing 15 or more and only a plain rod now lands plain fish until they make a better rod.
- **The exchange** takes offers to sell and to buy anything that wears out: tools, weapons, armor, shields, rods, coats, torches. Only an unused one can be offered; the server refuses when the one sold would have to be the worn one. The town still buys none of them.
- **Two of one thing.** Buying something already carried leaves two with one count of wear between them. When that runs out one breaks and the other is new. Before this, the break emptied the slot, which could not matter when nobody could carry two.
- Nothing new is sent between games, so the network version is still 8.
- The fishing test checks that at Fishing level 35 a plain rod lands tier 1, with a copper rod tier 2, and with a star rod tier 3, and the casts each lasts. The market test checks an unused stone axe is taken as an offer, a worn one is refused with the reason, and that of two axes one breaks and the other is left unworn.

**Known gaps in these:**

- **No fish was landed with a metal rod.** The test asks the server what the best fish would be; it does not cast one. The catch in the test is still made with the plain rod.
- **The new rods were not looked at**, in the hand or as icons. They are the plain rod with a metal reel and tip in the tier's colour.
- **The exchange's list is long.** It is every item in the game in one column, now with about forty more. Each group (carried, on offer, the rest) is now in alphabetical order, not the game's own order; a column of sort buttons was not added. Not yet run or seen. The window was looked at in one screenshot, which showed the top of the list and the new note under the buttons; a tool was not picked in it.
- **Told why a better rod matters:** casting with a rod that will not hold the best fish you could land says so, and the same message comes back at most every ten minutes. Found on re-reading this list: it was already in the game, and it is not yet run by a test.
- An offer for a tool sells one at a time unless the seller carries several unused, and making a second needs the first gone, since a tool is made only by someone who has none. Ten offers at a time is the limit.
- Mending to sell costs half the materials, so a tool used once is dear to sell. Wear does not lower a price; a worn thing just cannot be sold.
- Two of one thing in a chest or a trade still share one count of wear. How trading by hand treats worn things was not looked at.
- A buyer cannot see what a tool or a suit of armor does from the exchange window.
- Prices for these were not thought about: the window starts from the town's price for the tier, which is far below what the materials cost.
- Not played by hand.

**With that, every item of 2.4 is built.** Whether it is done by its own measure, that a player's house says something about how long they have played, needs somebody to play it.

### 2.5 A world worth walking (L)

- **New: places to find.** Ruins, caves, wrecks, and old camps set by the world's seed, each with something worth the walk.
- **New: more to gather.** New kinds of plant, stone, and ore, some found in one region only, which gives trade between regions a point.
- **New: map markers.** Place your own, see your bed and your bags, and uncover the map as you travel.
- **New: boats.** A raft opens fishing spots and a faster way round, and a larger map may have more than one island.
- **New: seasons and weather.** Snow in the north, storms that put fires out, fog.
- **Improve: animals behave like their kind.** Herds, dens, and tracks to follow, which gives Hunting more than a damage bonus.
- **New: rare finds.** A few things that cannot be crafted, only found.

**Done when:** a player sets out with no errand and comes back with a story.

**Built so far, places to find:**

- **Twenty places**, one old camp, one ruin, one wreck, and one hollow under great stones in each region, each with a name of its own. They are set out by a generator with a fixed start that nothing else uses, so every game agrees and nothing that was placed before has moved. A spot is the most level of 400 tried in the region's ring: dry ground for three kinds and a shore with water within 12 m for a wreck, 70 m clear of towns and 110 m of each other.
- **A strongbox at each**, searched once by each player. It gives 30 coins for each tier of the region and goods of the region by kind, and Foraging experience. What a player has searched is kept with their character.
- **Told on arrival:** a message with the place's name and kind within 32 m, and its name in the clock while there. The map marks the places a player has searched.
- **Nothing can be built** within 14 m of one, so a strongbox cannot be walled in.
- The network version is 9.
- A new test, `--test-places`, counts them by region and kind, checks none is in the wrong region or in the water and that wrecks are on a shore, searches a strongbox by aiming and pressing E, searches it again, tries another from far away, and tries to build beside it. There are 45 tests.
- All four kinds were looked at in screenshots in the first region.

**Known gaps in these:**

- **There are no caves.** The ground is a height map and cannot be hollowed, so the fourth kind is great stones leaning together under a capstone, which a player walks into. It is plain flat-sided blocks.
- **Trees, rocks, and bushes grow through them.** Places are set out without clearing what grows; the ruin in the picture has a tree in it. Animals wander through too.
- **Twenty is few for a map 2.5 km across**, and each is one strongbox. There is nothing to fight, read, or work out at any of them, so it is a walk and a reward and not yet a story.
- **Nothing leads a player to one.** They are found by walking past within sight. The map shows only those already searched; uncovering the map is a later item.
- **The same five shapes.** A camp in the Meadowlands is the camp in the Starfall Peaks with a different name; only what is in the strongbox differs.
- The goods are ordinary ones. Things that can only be found are a later item.
- On sloping ground pieces stand at the height of the ground under each, so a wall can step. The spots are the most level found, and only the first region's were looked at.
- A wreck inland is on a lake shore, not the sea, as the one in the picture is; a small boat is what it is drawn as.
- Each player can search each once for ever. Nothing comes back, so twenty strongboxes is all there is for a character.
- The message on arrival was seen in the screenshots; the map's markers were not looked at.
- A second player's own count was not tested: one player searched one strongbox.
- Not played by hand.

**Built after that, to close some of those gaps:**

- **Nothing grows through a place.** No tree, rock, or bush is set within 8 m of the middle of one. What grows elsewhere has not moved, since every spot still draws its numbers whether or not anything comes of them.
- **Something to read.** Each of the twenty has a line or two of its own, left by whoever was there. Searching the strongbox opens it in a window, and pressing E on the strongbox afterwards opens it again.
- **One leads to the next.** A note in each strongbox tells of the nearest place the player has neither searched nor heard of, by name, kind, and compass direction, and puts it on their map. A new character begins having heard of the place nearest where they start, and is told of it in a message on arriving. So the twenty can be followed as a chain from the first town outward.
- **The map** shows places heard of or walked up to in outline and those searched filled in. Walking within 32 m of one puts it on the map; the server checks the player is really there.
- **Each region's look.** The stone and timber are tinted by region, moss lies on the stones in the second region and snow in the fifth, and each place has its own run of chances: a ruin's walls break at different heights, a wreck leans differently and has lost different ribs, a camp has a wood pile or a second stump, a hollow has different stones fallen at its mouth.
- **A second character** was tested at the same strongbox: it finds it full, and the first keeps what they had.
- **All twenty were looked at** in screenshots, as were the window with the writing and the map with one place searched and one in outline.
- The network version is 10.

**Still gaps:**

- **There are still no caves**, for the same reason.
- **Still nothing to fight or work out.** There is now something to read and somewhere to go next, which is nearer a story than a walk and a reward, but no place has a guardian, a lock, or a puzzle.
- **Still twenty**, one strongbox each, never refilled.
- **Grass still grows inside**, through a ruin's floor and round a camp's fire. Animals still wander through.
- **The differences between two of a kind are small.** A camp is still plainly the same camp. The red stone of the third region's hollow looks flat and brown.
- **On the map a place's name can lie over a town's name** when the two are close, as Oldwall does over Southport.
- The second character in the test was a second record under the same connection, not a second game joined over the network. The message to a newcomer is not shown in tests, so its wording was not seen on screen.
- A character made before this has heard of nowhere until they search a strongbox or walk up to a place.
- The chain follows nearness alone, so it can lead into a harder region before the easier one is finished.
- Not played by hand.

**Built next, more to gather:**

- **Four plants and three minerals, each in one region only.** Mushrooms and flint in the Deepwood, fireroot and salt in the Red Hills, moorflax and coal on the Ironmoor, frostbloom in the Starfall Peaks. The Meadowlands have none, so nothing near where a player begins has changed.
- **Nothing was moved to make room.** About four in ten of a region's bushes are its plant in place of berries and about four in ten of its plain rocks its mineral in place of stone, decided from each one's number alone. Every tree, rock, and bush is where it was.
- **Gathered like berries and stone:** no skill or tool is asked, a pickaxe doubles a mineral, and Foraging and Mining are trained as before.
- **Each is good for something nobody else's region gives.** Three dishes that last longer than the old ones (mushroom soup, fireroot stew, bloom tea), salted meat, a poultice that mends 100, and two that better what is already made: with coal carried, smelting burns one lump and gives two bars; with a flint carried, arrows come out ten at a time.
- **Worth carrying:** the town pays 5 to 80 for the plants and 3 to 20 for the minerals, and all of them can be offered at the exchange.
- The network version is 11.
- A new test, `--test-gather`, checks all of the above. There are 46 tests.
- Each of the seven was looked at in a screenshot.

**Known gaps in these:**

- **There is no new ore and no new metal.** The three minerals are things to use up, not a sixth tier or a second line of tools.
- **Whether it makes trade is not known.** That needs players in different regions who want each other's goods. The prices and the amounts are guesses.
- **Coal halves the ore a bar costs**, which is a large saving for anyone on the Ironmoor and may make everyone else's bars feel dear. Coal needs no Mining level, so a new character who can survive the walk can bring it home.
- **The plants are the berry bush** with different fruit, apart from mushrooms, which stand low in a ring. A fireroot is orange spikes on a bush and a frostbloom pale blue flowers. The minerals are the plain rock in another colour with lumps on it; coal is dark and mottled and could be taken for a shadowed rock.
- **Nothing tells a player these exist** until they walk into a region and aim at one, when the prompt says it is found only there. The recipes name the region.
- **Bushes of a region's plant give no berries**, so berries are scarcer outside the Meadowlands than they were by four in ten, and four dishes and the salve still need them.
- **Seeds** still come from any bush picked, and none of the new plants can be grown on a plot.
- The making window was not looked at with the new recipes in view, and the new pictures in the pack were not looked at.
- Not played by hand.

**Built next, map markers:**

- **The map uncovers as you travel.** The island is laid over with 80 by 80 squares, 32 m wide. A character begins knowing those within 220 m of where they start and uncovers those within 110 m as they go. One bit a square is kept with the character on the server, 800 bytes each. The player's game keeps its own copy and uncovers it by the same rule, so nothing is sent as they walk.
- **Under the dark** the land and anybody's claim on it are not drawn. The market towns and the places a player has heard of are drawn over it, as before.
- **Your bed** is marked once one has been built or chosen. **Your bag** is marked while it lies where you died.
- **Markers of your own:** up to twelve, named with up to twenty letters, put down by clicking the map or with a button for where you stand, and taken off with a right-click. They are kept with the character and nobody else sees them.
- The key for the map does nothing while a marker's name is being typed.
- The network version is 12.
- A new test, `--test-chart`. There are 47 tests.
- The map was looked at in one screenshot, with the start uncovered, a second patch uncovered in the next region, two markers, a bed, and a bag.

**Known gaps in these:**

- **A character from before this starts dark** apart from round where they wake and where they stand, however far they had travelled.
- **Nothing is shared.** A civilization's members do not see each other's uncovered land or markers, and a map cannot be given or sold.
- **Names crowd each other** near the first towns: the bed, the bag, a place, and a town can lie on top of one another. The wheel now draws the map nearer, up to four times, and it can be dragged with the button held; a test works both and neither was done by hand.
- **The shape of the island shows faintly through the dark**, as the picture is only dimmed. Its coast is not a secret, but the regions' colours can just be made out.
- **Clicking and right-clicking the map were not tried.** The test asks the server for markers directly; the mouse was never moved over the map.
- **Whether what is seen survives a save** was not tested on its own. Characters are saved whole, and the saving test passes, but no test reads the chart back.
- A bed that has been taken apart is still marked, since a character goes on waking where it stood.
- Only bags left by dying are marked, and only by their name: two players of one name would see each other's.
- Not played by hand.

**Built next, a raft:**

- **A raft is something carried**, made at a workbench from 24 wood and 12 fiber and weighing 10. Whoever carries one into water more than a metre deep rides it; where the bottom comes within 0.7 m of the surface they step off. There is no boat left lying in the world, so there is nothing to moor, lose, steal, or save.
- **Afloat:** 6.2 m a second whatever is carried, against about 2.7 swimming and 7.8 sprinting; standing just above the water, so the water's cold does not apply; no sprinting or jumping.
- **Fishing from one:** the wait for a bite is six tenths of the usual.
- **The server's check of movement** knows a raft: it allows the raft's pace to somebody overloaded and counts the surface of deep water as ground under somebody carrying one.
- **Seen by others:** a game draws a raft under any other player standing at the surface of deep water, since nobody can be there without one. Nothing is sent to say so.
- The network version is 13.
- A new test, `--test-raft`. There are 48 tests.
- A player on a raft was looked at in one screenshot, from behind.

**Known gaps in these:**

- **It is a raft in the pocket**, not a boat. It appears under the feet and vanishes ashore, cannot be left at a jetty, carries nobody else, and cannot be sunk, and it never wears out.
- **No second island.** The map is one island as before, so a raft crosses lakes and follows the coast and goes nowhere new. Past the coast there is only the edge of the map.
- **Nothing happens out there.** There are no waves, currents, or weather on the water, and no fish found only in deep water: fish bite sooner from a raft, not better.
- **The server's check was run on the player's own steps in one game**, not on somebody who had joined, and another player's raft was never seen: nobody else was in the test.
- **Fighting, throwing, and being attacked on a raft were not tried.** Animals do not swim after a rafter as far as is known; that was not looked at either.
- Whether swimming animals or a player in the water can push through a raft was not looked at: the raft is a picture and nothing can stand on it but its owner.
- The speed and the cost are guesses.
- Not played by hand.

**Built next, seasons and weather:**

- **Three kinds of weather** where there was one. After a clear spell the server picks rain (55 in 100), a storm (23), or fog (22), and everyone has the same.
- **A storm** is darker and colder than rain (0.7 warmth a second against 0.45), with driven rain, wind, lightning, and thunder. Every six seconds it tries each campfire, and one with nothing built over it has an even chance of going out. A dead fire is not a fire to anything: warmth, cooking, and animals' fear all ask whether one is burning. It is relit with E and one piece of wood, and in a storm only under a roof. Whether a fire burns is saved and is told to those who join.
- **Fog** thickens the air until a tree forty metres off is a shadow, and animals see half as far in it.
- **A year of four seasons,** five days each, shown beside the day. On a server that keeps real days a season is five real days.
- **Snow moves with the season.** It lies and falls in every region from a line upward: the peaks alone in spring and summer, the Ironmoor too in autumn, and the Red Hills too in winter. There the ground and the grass are white, what falls is snow, the ground costs 0.15 warmth a second more, falling snow costs 0.3 where rain costs 0.45, and a storm is a blizzard at 0.9 that is nearly as thick as fog. Snow does not water a plot.
- **Nights** are half as cold in summer and half as cold again in winter.
- The network version is 14.
- A new test, `--test-weather`. There are 49 tests.
- A storm with a dead fire, fog, winter snow in the Red Hills, and a blizzard there were each looked at in a screenshot.

**Known gaps in these:**

- **Only the ground and the grass turn white.** Trees, rocks, bushes, houses, and the old places stand as they did, with no snow on them, and the water does not freeze. The peaks' trees were made for snow; the Red Hills' are red-leaved over white ground.
- **The grass whitens by where the player stands,** not by where the grass is. Looking across a snow line, the blades on the far side are the wrong colour until it is crossed, over about four seconds.
- **The weather is one for the whole island.** A storm in the south is a storm in the north. Only what falls differs.
- **A season changes little in the Meadowlands and the Deepwood:** the nights, and nothing else. Crops grow the same all year, animals do not change with the season, and the days are the same length.
- **Lightning strikes nothing.** It is a flash and a sound. The thunder was made from noise and never listened to, like every sound here.
- **A storm does nothing to a raft or a furnace.** It burns a torch twice as fast in the open, and fish bite a fifth sooner in rain (the second never run).
- **The message when a storm or fog comes in was never seen on screen,** since tests are told nothing, and the weather turning by itself was not waited for: the test sets it.
- **Another player was never present.** That a fire going out reaches somebody who has joined, and one who joins later, was written and not run. The saving of a dead fire was not read back by a test either.
- **A fire under a floor counts as roofed; a fire beside a wall does not.** A tree is no shelter.
- **The chances and the costs are guesses,** and whether a storm that kills fires is good to play, or only an annoyance, is not known.
- Not played by hand.

**Built next, animals after their kind:**

- **Herds.** Deer are put down in fives and rams and elk in fours, each beside its herd's first animal, where before they were scattered singly. There are 52 herds of deer, 18 of rams, and 15 of elk. A herd's leader is its first animal still alive and wild; it keeps within 45 m of the herd's ground and the others within 10 m of it, turning back when they find themselves further off.
- **A herd bolts together:** one deer or elk taking fright puts the rest within 35 m on edge, and they run from the same player. One ram going for somebody brings the rest of its herd.
- **Dens.** Each of the 60 wolf packs and each of the 50 bears has a den, drawn as three boulders over a dark hollow a little behind where they live, solid to walk into, with bones about a wolves' den. Wolves keep within 35 m of it by day and 90 m by night; a bear within 30 m by day.
- **Bears sleep.** By night, and all through winter, a bear goes back to its den and stays there. Asleep it sees a third as far and does not notice a player moving at a sneak or standing still. Being hurt wakes it.
- **Coming back:** one of a herd or a pack, or a bear, that has been killed comes back with its own if no player is within 60 m of them, and otherwise somewhere out of sight as before.
- **Tracks.** Out from each herd's ground and each den, at 25, 50, 80, 115, and 150 m along a wandering line, lie nine prints: hooves, paws, or a bear's feet. Each lot points to the one nearer in. A player who comes within 6 m is told what left them and which way they lead. There are about 640 lots; those that would lie in water end the line and none lie in a market town. They come from where the animals begin, so every game has the same and nothing is sent.
- **Nothing else moved.** The herds' places are drawn from numbers of their own, so every tree, rock, place, town, and other animal is where it was. A wolf with no dry ground beside its pack's leader now starts where the leader does; before, it started somewhere else on the island entirely.
- The network version is 15.
- A new test, `--test-kinds`. There are 50 tests.
- A herd of deer, a wolves' den with its pack, and a line of wolf prints were each looked at in a screenshot.

**Known gaps in these:**

- **The tracks do not move.** They are where the animals began, not where they have been, and they never fade or freshen. A herd that has been hunted out still has its tracks, and nothing an animal does leaves a mark. They lead to a place, which the animals keep to, and not to the animals.
- **Prints are small and the grass is long.** In the meadows they are mostly hidden under the blades, and it is the line of text on walking over them that a player will notice. They were looked at once, on short grass. Hooves and a bear's prints were not looked at.
- **A sleeping bear lies down,** on its belly with its head lowered. The pose has not been seen.
- **Dens can be anywhere a wolf or bear began,** including against the edge of a market town, as the one in the screenshot is, or on a slope, or beside one of the old places. They were not checked against anything.
- **The land between herds is emptier.** There are as many deer as before, but in 52 places and not 260. Whether that makes hunting better or the meadows feel bare is not known.
- **Four rams at once** is a harder fight than one, in a region where one was already a risk. It was not tried.
- **Boars, hares, and the cats are as they were.** Nothing grazes, drinks, sleeps apart from bears, or flees a predator: wolves do not hunt deer.
- **Animals far from any player still stand as they are,** so a herd strayed apart by a chase regathers only while somebody is near enough for it to be awake.
- **Taming one of a herd** leaves the rest keeping to their leader as before; a tamed leader hands the herd to the next. Neither was tried.
- **Another player was never present.** Dens and tracks are made the same in every game from the same numbers, which was not checked between two games.
- Not played by hand.

**Built next, rare finds:**

- **Seven things with no recipe.** Five relics, one for each region, and a pearl and an uncut gem.
- **Relics are in strongboxes.** A strongbox holds its region's relic for about one character in four. It is settled by the character's name and the place's name together, so it is the same whenever it is asked and different from one player to the next. A character named Player has four in twenty: one in each region but the Ironmoor.
- **Each relic does one thing while it is carried.** The old compass uncovers the map twice as far (about four times the squares); the quiet charm cuts by a third how far off animals notice its carrier; the ember stone takes away the cold of falling rain and snow, though not of the ground or the night; the lodestone gives one more from every rock; the star shard lets 20 more be carried, on top of a pack and a meal.
- **A pearl** comes with one catch in thirty and **an uncut gem** with one rock in eighty mined with a pickaxe. They do nothing but fetch 60 and 140 from the town.
- All seven have a price (150 to 900 for the relics), a picture, and a line in the carrying screen saying what they do and that they cannot be made. They can be traded and put on the exchange like anything else.
- **In tests luck never strikes** unless a test asks for it, so no older test can turn up a pearl.
- The network version is 16.
- A new test, `--test-finds`. There are 51 tests. The places test now expects the compass its character finds at Oldwall.
- The carrying screen was looked at once with the compass chosen.

**Known gaps in these:**

- **Luck by name.** Somebody who learns how it is settled could pick a name that finds all five, and two players of one name find the same. A name is asked for once and kept, so it cannot be tried over and over on one character, but a new character costs nothing.
- **Everybody named Player finds the compass at the first place they are told of.** That is the name a player has until they choose one.
- **A character who searched a strongbox before this got no relic from it** and cannot search it again.
- **The pictures are borrowed shapes:** a rock in other colours for four of them, coins for the compass, seeds for the charm and the pearl.
- **Nothing is rare enough to be the only one.** There is no thing of which the world holds one, but everybody playing is told when somebody finds a relic (never run: the test has one player).
- **The relics' sizes are guesses.** A lodestone is a quarter more stone from a pickaxe for ever; twenty more carried is a quarter of a load.
- **The charm was checked as a number,** not by walking up to an animal with and without it. The pearl was checked by handing the server a finished catch, not by fishing.
- **Not tried with a second player,** and the trade and exchange of a relic was not tried: nothing sets them apart from other goods there.
- Not played by hand.

### 2.6 Towns that live (M)

- **New: talking.** Chat nearby, to your civilization, and to the world, with a way to mute someone.
- **Improve: towns look like towns.** Walls, paths, stalls, and people, in place of a stall and a ring of lanterns.
- **New: a notice board.** Jobs from the town (bring ten iron bars, clear a wolf den) paid in coins.
- **New: things to spend on.** Coins leave the world only through a 5% fee today; add town services such as repairs, a ferry, and rented storage. With many players, an economy with no way out for coins inflates quickly.
- **Improve: the exchange shows history**, not only the last price.
- **New: friends and parties.** See where your friends are, and share experience with a party.

**Done when:** a newcomer arriving in a busy town can find work, company, and something to save up for.

**Built so far, talking:**

- **Three ways to speak.** Aloud, to everyone within 40 m; to the members of one's civilization who are playing; and to everyone playing. Enter opens a box at the lower left, Enter sends, and Esc puts it away. A line beginning `/n`, `/c`, or `/w` chooses who hears, and the choice stays; a button beside the box shows it and changes it.
- **The server passes every line on.** It cuts a line to 120 letters, turns anything that is not print into a space, lets one player send five lines in ten seconds, and sends a line only to those who should hear it. Somebody with no civilization is told so.
- **Muting.** `/mute NAME` stops a player hearing somebody who is playing, on every channel; `/unmute NAME` undoes it and `/muted` lists them. The server keeps the list with the character and does the leaving-out, so nothing a muted player's game does can get round it. It remembers the other's character, not their name. Fifty at most.
- **What was said** shows for fifteen seconds, the last eight lines, coloured by who heard, and comes back while typing.
- **The server's `say`** is now put among what has been said as well as shown across the screen.
- **A world that keeps a log** writes down every line, with who it was to.
- The key can be changed like any other. The network version is 17.
- A new test for two players, `--test-talk`. There are 52 tests.
- The box with eight lines above it was looked at in a screenshot. In the test two letters and Enter were given to the box as key presses and the line was sent, which is the nearest thing to typing that was tried.

**Known gaps in these:**

- **Whoever runs a world can strike words out** (`filter WORD`): they show as stars in talk, tells, and on signs. The list starts empty, matches whole words only, and does not cover names.
- **Whoever runs the world can silence a player** (`silence NAME`): no talking, no word to anybody, no writing on signs, kept with the world. Signs can be reported, and so can what somebody lately said to the world or one's civilization (`/report NAME`); words said nearby or in a tell cannot. There is no way to mute everybody new.
- **Muting is by name,** of somebody playing or of anybody who has played here. Two players of one name (a world without accounts allows it) cannot be told apart, and the first found is the one muted.
- **Words said aloud show over the speaker's head** for five seconds, to those near enough to hear. They are pale against a bright sky. One's own words show over one's own head in third person too (tested, and not seen).
- **The whole world is one room.** With a great many players the world channel will be a flood; there is no channel for a region or a town. `/tell NAME WORDS` is a word to one player who is here; it is written to the server's log like everything said.
- **Somebody who joins is given the last eight things said** to the world and their civilization. Nothing is kept over a restart, and the last 200 lines can be read back with Page Up while the box is open; the keys themselves were not pressed in a test.
- **Allies have a channel,** `/a`, heard by one's own civilization and every allied one. What a civilization is told (a joining, a taking from the treasury, a war) is now among what has been said as well.
- **The log holds what was said aloud and within civilizations too,** which a player might not expect. The README says so.
- **Tried with two players, both of whom were games on this PC.** A crowd talking was not tried, nor a server with nobody at it. Muting was not checked across leaving and coming back, though the list is saved with the character like everything else on it.
- **Enter to open the box was not pressed:** the test opens it and then types. The button was not clicked. Not played by hand.

**Built next, towns that look like towns:**

- **A palisade** of about 230 sharpened logs stands on the ring where the lanterns stood, solid, with a gateway seven metres wide to each quarter: two posts, a beam across, and a lantern on each post.
- **Paving.** Flagstones cover the square for nine metres round the banner and run out through each gate, thinning to nothing nine metres beyond it. Each stone lies to the slope under it. None is laid on a beach or in the water.
- **No grass** grows inside the wall or on a road. The ground asks the towns before it grows each blade; every other blade is where it was.
- **Four houses,** one in each corner, of planks on a stone footing under thatch, with a door, a lit window, and a chimney. They are solid and cannot be gone into.
- **Two more stalls** on the north side with coloured awnings and wares, a **well** under a little roof, two benches, and four lamps.
- **Six people in each town,** fifty-four in all: the keeper of the exchange, the bank's guard, two stallkeepers, and two townsfolk. Each has a name dealt from a list of twenty-four so that no two in a town share one, a body like a player's in clothes of its own, and a label. They turn to face whoever comes within seven metres. E speaks to one: they say the next of three lines, which is shown and put among what has been said. The lines are true things about the game: the exchange's fee, herds, bears, storms, rafts, strongboxes.
- **Everything is laid out from the town's name,** so every game agrees and nothing is sent. The exchange, the bank, and where newcomers arrive are where they were.
- The network version is 18, since a game of the old version would not know the wall was there.
- A new test, `--test-town`. There are 53 tests.
- Southport was looked at in three screenshots: from inside its south gate, and twice from the shore outside it.

**Known gaps in these:**

- **Nobody moves.** The people stand where they were put for ever, day and night, in any weather. They do not walk, work, sleep, or go indoors, and they say the same nine or so things in every town.
- **They buy and sell nothing.** The stallkeepers' stalls are scenery. The keeper of the exchange is beside the exchange, not part of it: the stall is still what is used.
- **Only Southport was looked at.** The other eight towns were checked by the test for a wall that stops and gates that do not, and not seen. A town on a steep slope will have houses dug into the hill on one side and a wall of uneven height.
- **Southport's south gate opens onto the beach,** a few steps from the sea, and its road stops at the sand.
- **Animals and the wall.** Wild animals already turned away from a town before they reached it. Whether a tamed animal following its owner goes round to a gate or pushes at the logs was not tried.
- **The way in to each gate is kept clear:** nothing can be built inside the ring, within three metres of it, or on a strip 11 m wide for 24 m beyond each gate. Further out a road can still be built across, where it is easy to walk round.
- **The ground inside is the same green as outside,** with the grass gone: there is no trodden earth.
- **Night was not looked at.** The lanterns and windows glow but only the one light in the middle lights anything.
- **Stand-in players and the wall:** the crowd test passed, so the server's checks do not stop them, but whether they walk through the logs or round was not looked at.
- Not played by hand.

**Built next, the notice board:**

- **A board in every town,** four metres south of the banner, facing whoever arrives. E opens a list of three jobs with what each pays.
- **Three jobs a day, from nothing kept.** They are worked out from the town's name and the day on the calendar, so the server holds no list, every day's are different, and a server that goes by real days posts new work each real day.
- **Two are things to bring:** a town asks for what its region yields, in one of three amounts, and pays one and a half times what the exchange stall gives, ten coins at least. They are handed in at the board from what is carried.
- **One is a hunt:** so many of an animal of the region. It is taken at the board, counted on the character as the animals die anywhere, and paid at that board. Its pay is four fifths of the hunting experience of the kills, more in further regions: 120 coins for three wolves at Southport, 216 for three rams at Redgate.
- **Once each.** A job is paid once to a player. A hunt taken stays good after its day; three may be in hand at once across all towns.
- **One of the townsfolk now tells of the board.**
- The network version is 19.
- A new test, `--test-jobs`. There are 54 tests.
- The board's panel was looked at in a screenshot, with one job paid, one open, and a hunt paid.

**Known gaps in these:**

- **This is new money.** Every job puts coins into the world that nobody paid, up to three jobs a town a day for every player, on top of what the town already pays at the stall. Nothing yet takes coins out but the exchange's fee; things to spend on are the next item.
- **Only two kinds of job.** Nothing asks for a place to be found, a message carried to another town, something built, or one of the great beasts killed. "Clear a wolf den" is three wolves anywhere, not the wolves of a den.
- **A hunt is counted for whoever strikes the last blow,** for their party near them, and for the owner of a tame animal that makes the kill (the last not yet run). Helping without the last blow, outside a party, does not count.
- **The kills in the test were told to the server, not fought:** the test says three wolves died and checks the count and the pay. That a real kill reaches the count is one line in the place where hunting experience is given, and was not run.
- **A hunt in hand can be asked for** with `/hunts`, and each kill that counts says how many of how many. Hunts in hand are listed at the top left as well (its words are tested; nobody has looked at it).
- **The same goods can be sold to every town's board each day,** and the cheapest jobs (fifteen fiber) are a few seconds' work.
- **A town can ask for what a newcomer cannot make,** and for bars in a town whose region's ore is far from it. The lists were written by hand and not checked against where things are found.
- **With one player and on one PC only.** That the panel reaches a player who joined was written and not run.
- Not played by hand.

**Built next, things to spend on:**

- **A smith in every town,** under a roof at the back of the square with a forge and an anvil. E lists what is carried and worn, each with a price, and a last row for all of it. The price is what the thing's materials sell for at the stall, times how worn it is, 3 coins at the least. It asks for no materials, no bench, and no skill, and gives no Crafting experience. Torches and things that have no recipe are not mended.
- **A carter in every town,** by a wagon and a signpost. E lists the eight other towns, nearest first, with how far and which way each is. For 10 coins a hundred metres, 15 at the least, the player and what they carry are set down where newcomers to that town begin.
- **The carter goes only where the player has walked.** The server marks a town on the character the first time they are inside its wall. The towns not yet walked to are listed, greyed, with their fares.
- **A second bank box for rent:** 120 coins for seven days adds 1,000 to the 1,000 the box holds, and can be paid 28 days ahead. The bank's window now says how full the box is and what the rent stands at. When the rent runs out, what is in the box stays and can be taken out, and nothing goes in until it is under 1,000 again.
- **The coins are gone.** None of the three pays anyone; what is spent leaves the world.
- **One list for three things.** The notice board, the smith, and the carter share a window: rows with a price and a button.
- **Two more townsfolk,** the smith and the carter, who say what they do. A town has eight people.
- The network version is 20.
- Two new tests, `--test-spend` and `--test-ride`. There are 56 tests.
- **With two players:** `--test-ride` has a player who joined use all three, so the lists and the bank's terms reach a joined player, and the host sees them in the other town after the ride. This also runs the window the notice board uses for a joined player.
- The carter's list and the back of the square were looked at in screenshots.

**Known gaps in these:**

- **Whether the prices are right is a guess.** A wolf hunt at the board pays 120 coins; the dearest ride is 138, a week's second box 120, a worn-out iron pickaxe 134. Nobody has played an economy with them. The numbers are in `balance.gd`.
- **The smith is dear beside mending by hand** (about twice what the half share of materials would sell for) and saves only the walk to a bench and the carrying. Whether anyone uses it is not known.
- **The carter is a way out of trouble at no risk:** it is in a town, where nothing can hurt, so it does not help anyone flee; but it does let goods cross the island with no danger on the road, which makes carrying things between towns for profit safe once each town has been walked to.
- **Tame animals are not carried.** What an animal that follows does when its owner is suddenly a kilometre off was not looked at.
- **No ferry over water and no ride to anywhere but a town.** The roadmap said "a ferry"; the towns are joined by land, so it is a wagon.
- **Nobody is seen to travel.** The player is in one town and then in the other, with a line of words. There is no ride and no wait; those in either town are told in words who went and who came (not yet run).
- **A lapsed second box is never emptied or charged for.** A player can rent for a week, fill both boxes, and leave the goods there for good; they only cannot add to them.
- **The check that stops a player moving too fast** is given the new place by the server, as it is after dying. In the test with two players the rider was not put back, but tests are let move freely, so that says less than it seems.
- **What makes coins and what takes them is counted** from now on, and `coins` shows it to whoever runs the world. Only the town's services were run in a test. Coins in a bag that rots are counted as gone.
- Not played by hand.

**Built next, the exchange shows history:**

- **The server keeps each thing's sales a day at a time:** the lowest price, the highest, the coins in all, and how many, for the last 14 days. It is saved with the world.
- **The exchange window shows them** for the thing picked: a small chart with a bar from each day's lowest to highest and a line through the averages, and two lines of words under it (how many sold in 14 days and between what prices, and the same for the last day it sold).
- **The list of goods says "rising" or "falling"** beside the last price, by the average of the last day a thing sold against the day it sold before.
- **Asked for one thing at a time.** The window asks when a thing is picked and whenever the server sends the exchange anew, so a sale just made shows at once.
- The network version is 21.
- A new test, `--test-prices`, and `--test-trade` now checks that both players see their deal in the day's prices. There are 57 tests.
- The window was looked at in a screenshot with four days of stone sales; it is the picture in the README.

**Known gaps in these:**

- **Only sales between players are counted.** What the town buys is not, so on a quiet world every chart is empty, and a thing nobody trades has no history however much of it is sold to the stall.
- **Fourteen days of the game's calendar is a few hours** on a world that does not go by real days. A fixed span of real time was not built.
- **A single small sale at a silly price moves the chart** as much as a large one moves the day's lowest or highest; only the average is weighted by how many sold.
- **"Rising" and "falling" compare two days only,** however far apart, and say nothing of how much.
- **The chart can be pointed at:** the day under the pointer is lit and its figures are written under the chart.
- **The sales in the one-player test were against offers put straight into the server's book** for a seller who is not a player. The two-player test makes one real sale.
- **The window is now about 830 pixels tall** and was looked at only at 1600 by 900. On a shorter screen it may not fit.
- Not played by hand.

**Built next, friends and parties:**

- **Friends, by agreement.** One player asks another who is here, by name; when the other agrees each is on the other's character, by key, so a change of name does not undo it. 50 at most. Either can end it, whether or not the other is playing.
- **Friends are on the map** wherever they are, in green. The server now tells each player where their civilization, their friends, and their party are, and why each is shown; before, it told only civilizations.
- **A window, on O,** lists friends with where each is (town or region, distance, and direction), those who have asked, the party, and anyone who has asked you into one. While open it asks again every two seconds.
- **Parties of up to five.** Anyone here can be asked. They are held by key in the server's memory, so someone who drops and comes back is still in theirs.
- **Shared experience:** when one of a party earns experience, each of the others within 60 m who has lately earned some of their own has 30% of it in the same skill. The earner keeps all of theirs. Crafting, Cooking, and Building are left out, so nobody is levelled by standing beside a bench.
- **Shared hunts:** a kill counts towards the notice-board hunts of those of the party within 60 m.
- **A party channel** where players talk, `/p`, and commands for all of it: `/friend`, `/unfriend`, `/party`, `/join`, `/leave`.
- **Someone who has muted you is not told** when you ask to be their friend or ask them into a party, and you are not told that they were not.
- The network version is 22.
- A new test with two players, `--test-party`. There are 58 tests.
- The window was looked at in a screenshot, with one friend who is in the party.

**Known gaps in these:**

- **Shared experience is new experience.** A full party working side by side earns 2.2 times what the same five would apart. Whether that is too much was not played.
- **Someone standing idle near a party earns nothing from it:** a share goes only to those who earned experience of their own in the last five minutes. Hunts are still shared with anyone near.
- **Players are found by name, and two players may have the same name.** Then the first one found is meant. In the test both players are called "Player".
- **A friend can only be made while both are playing.** Friends who are playing are told when one arrives or leaves.
- **Friends are of one world.** They are on the character, and a character is of one server.
- **A party is lost when the server stops,** and forgotten when the last of its members playing leaves (not yet run).
- **Whoever began a party leads it** and can put somebody out with `/putout`; the one in it longest leads after them. Anyone in it can still invite.
- **The party is listed at the top left** with how far and which way each is (its words are tested; nobody has looked at it). No health, which the others' games are not told, and no names over heads in another color.
- **A friend at war with your civilization is not shown where you are** while the war lasts, unless you are in a party together. Not yet run.
- **The button that changes channel goes round them all,** party and allies included. Not yet run.
- **The map's colors were not looked at.** The test checks that each game is told the other is friend and party; no screenshot of the map with them on it was taken.
- **The muting rule was written and not run:** no test asks someone who has muted the asker.
- **Great beasts' trophies and tame animals' kills** are as before: not shared by the party.
- Not played by hand.

### 2.7 Civilizations and war, second pass (L)

- **New: works that need many hands.** Stone walls, gates, a great forge, each filled by members over time.
- **New: siege gear.** Catapults, and a ram that is wheeled, not carried.
- **Improve: winning takes something.** The victor takes over buildings and outposts, where today the land is simply freed.
- **Improve: ranks that matter.** Officers' chests, taking coins from the treasury, and invitations that run out.
- **Improve: banners with a design**, not only a color.
- **New: a history and a standing.** Who founded what, which wars were fought, who won, and a table of the largest civilizations.

**Done when:** a war has a beginning, a siege, and an end that both sides remember.

**Built first, works that need many hands:**

- **Three works:** a rampart (120 stone, 20 wood; 4,000 to break), a gate (80 stone, 30 hardwood, 8 iron bars; 3,000), and a great forge (150 stone, 20 hardwood, 20 copper bars, 20 iron bars; 2,500).
- **Staked out, then filled.** An officer stakes a site on the civilization's land for 4 wood. Any member presses E at it to add what they carry of what it needs. The site shows what is left, and its stonework rises as it is brought. With the last of it the site becomes the work, and the civilization is told who laid it.
- **What is brought counts** towards the civilization's level, as goods given at the panel do, and gives Building experience.
- **Ramparts and gates join in a line:** one aimed within 2.6 m of where the next would go is put there, straight on or at a square corner.
- **A gate** opens and shuts for members and allies. Shut, it is a wall to the server's check of movement; open, it is not. Whether it is open is saved.
- **A great forge** counts as a furnace and a workbench for anyone standing at it. Members of its civilization smelt two bars from one lot of ore there with no coal.
- **Limits:** three unfinished sites, 12 ramparts and 2 gates per level, one forge at level 2 or above. Works do not weather.
- **Taking down** is for officers; a site gives back half of what was brought as well as part of its stakes.
- **Saved:** what a site still needs, and a gate's leaves.
- The network version is 23.
- A new test with two players, `--test-works`, and the saving test now keeps a part-filled site and an open gate. There are 59 tests.
- A rampart with a gate, a great forge, and staked sites were looked at in two screenshots.

**Known gaps in the works:**

- **One player can fill a work alone.** "Many hands" comes only from the amounts: a rampart is three full loads of stone for one player. Nothing asks for more than one giver, and who brought what is not kept.
- **A ring of ramparts is far off.** The land of a level 1 hall is 226 m round, which is 38 ramparts, and level 1 allows 12. A wall that does not close keeps nobody out.
- **Nobody can stand on a rampart.** It has teeth along the top and no walk behind them and no way up, so it cannot be defended from above.
- **Each rampart sits at the height of the ground under its middle.** On a slope a line goes up in steps, and one end of a rampart on steep ground may stand clear of the ground or be buried. A square corner leaves a notch on the outside.
- **No banner flies on a rampart.** A gate and a great forge now fly one.
- **Whether a wall can be climbed over** from a house built against it, or from higher ground beside it, was not looked at. Nor was whether animals are stopped by one.
- **Breaking a rampart or gate in a war was not run.** It is the code that breaks every other building. With the ram as it is, a rampart is 27 blows.
- **An ally opening a gate was written and not run.**
- **When a civilization ends its works stand,** belonging to nobody: the gate opens for anyone and anyone may take them apart.
- **The test asks the server directly;** nobody pressed E at a site or a gate.
- **The amounts, the limits, and the forge's two bars are guesses.**
- Not played by hand.

**Built second, siege gear:**

- **Two engines on wheels,** built from the build menu by a member of a civilization at Building level 6: a battering ram (30 hardwood, 6 iron bars, 12 fiber; 600 to break) and a catapult (40 hardwood, 8 iron bars, 20 fiber, 4 hide; 450). Two for each level of the civilization.
- **Wheeled, not carried.** E at one takes its shafts. Each tick the server puts it 2.8 m ahead of whoever has it, facing as they face, and tells the other games ten times a second, which ease it there. Whoever has it walks at 2.2 m/s, and the server's check of movement holds them to that. E again, or getting 6 m from it, lets go.
- **Where it will not go:** into water, into a market town, through anything that shuts a place in, or onto the land of a civilization its holder is neither at war with nor allied to. It turns where it stands and its holder is told why.
- **The ram:** a click strikes the nearest thing an enemy owns within 2.5 m of its head for 150, at 20 stamina and a second and a half a blow. The rules are those of breaking by hand: a war, and the hours for it.
- **The catapult:** a click throws 6 stone the way it faces, 20 to 60 m by how high the view is. It lands after 1 s and a thirtieth of a second for each metre, does 120 to every building of an enemy's within 3 m, and hits enemy players there for 45 before armor. Eight seconds between throws. Its stone flies over walls.
- **Breaking by hand is now an axe's work only.** The carried battering ram can no longer be made and does nothing; it sells for 60.
- **An engine belongs to its civilization wherever it stands.** Only its people wheel it, work it, or take it apart. Anyone at war with them can break it at any hour. Engines do not count towards what a player may build in the wilds.
- While it is held an engine does not stand in anybody's way, so that its holder does not walk into it.
- The network version is 24.
- A new test with two players, `--test-siege`. There are 60 tests.
- The ram at a hall, and the catapult with its arm up and its stone in the air, were looked at in two screenshots.

**Known gaps in these:**

- **Nobody walked one anywhere by hand.** The test moves its player in steps of 0.8 m with the movement check off, so how wheeling feels, how the engine looks as it follows, and whether the 2.2 m/s limit ever puts a player back were not seen.
- **An engine sits flat** at the height of the ground under its middle, whatever the slope, and goes up any slope its holder can walk.
- **A catapult throws the way the engine faces,** which lags the view a little as it turns. A ring on the ground now marks where the stone will come down; it is drawn at the height of the ground and does not show on a roof.
- **A stone is not stopped by anything in its way,** a roof or a cliff included: only where it lands counts.
- **An engine whose civilization has ended** can be wheeled or taken apart by anyone.
- **Against ramparts neither was run:** the test breaks a hall. Nor was a stone hitting a player, an engine broken to nothing, an ally's land, or water in the way.
- **An engine can be left across a doorway or a gate.** Its own people can move it; anyone else has to be at war with them to break it.
- **Held engines pass through everything but walls,** players and animals included.
- **The numbers are guesses.** A catapult takes a hall in 21 stones and about three minutes from outside its walls, which may make ramparts matter too little.
- The sounds were not listened to. Not played by hand.

**Built third, winning takes something:**

- **When a hall is broken in a war,** every outpost, rampart, gate, great forge, unfinished site, and siege engine of the fallen civilization becomes the victor's, and an outpost of the victor's goes up where the hall stood. The land round the hall and round each outpost is then the victor's, and with it what stands there, by the rules that already go by whose land a thing is on.
- The victor's people are told how much was taken. Half the treasury still goes to the victor and the rest is left in a bag.
- The war test now gives the loser an outpost and checks that both it and the hall's ground are on the victor's land afterwards.

**Known gaps in these:**

- **The land held shrinks.** A hall's land reaches 36 m from it at level 1 and up to 60 m at higher levels; the outpost that replaces it reaches 22 m, so the outer houses of a big town are freed and not taken.
- **Taken outposts still add to the victor's upkeep.** They no longer count towards how many outposts it may build.
- **Taken works may be more than the victor's level allows.** They stand; no more can be staked until the count is under the limit.
- **A taken outpost need not be beside the victor's land,** as one it builds must be.
- **The losers keep nothing and get no warning beyond the war itself.** A bed on the land that was taken is lost, and they wake in the nearest market town; a test covers a bed by the hall.
- **Yielding and peace are unchanged:** only a broken hall hands anything over.
- **Only outposts were run in the test.** Works and engines changing hands go through the same lines and were not run. Nobody looked at the banner on a taken outpost.
- Not played by hand.

**Built fourth, ranks that matter:**

- **Officers' chests.** R at a chest on the civilization's land, by an officer or the leader, keeps it for them; members are told so and cannot open it. It is saved.
- **Taking coins from the treasury.** The leader takes up to 500 coins a day and an officer up to 50, neither of them what the next upkeep needs. The civilization is told each time. What is taken is remembered as owed, and coins given later earn no points until that is made up, so giving and taking in turn cannot raise the level.
- **Invitations run out** after 72 hours, real hours on a server. The panel shows what is left. One from an older save lasts 72 hours from when it is first looked at.
- The network version is 25.
- A new test with two players, `--test-ranks`. There are 61 tests. The panel with its new row was looked at in a screenshot.

**Known gaps in these:**

- **An officer's 50 a day is by the game day** off a server, which is eight minutes.
- **A leader can take 500 coins a day** and no more (not yet run), so a treasury cannot be emptied at a stroke. Off a server a day is eight minutes, and there it guards little.
- **Pressing R at a chest was not done by hand;** the test asks the server directly. A kept chest broken in a war spills like any other.
- Not played by hand.

**Built fifth, banners with a design:**

- **A design is a pattern, a second colour, and an emblem:** ten patterns, the eight colours, and five emblems or none, so 480 banners for each field colour. An emblem is drawn pale on a dark colour and dark on a pale one.
- The leader steps through each part with three buttons in the panel, beside a picture of the banner as it is. The server keeps the design; a request that is not a design is ignored.
- The picture is made in code, 60 by 38, once for each design, and put on the flags of the town hall and outposts, which are now a sheet and not a slab.
- The network version is 26. The civilization test sets a banner, sends two that are not designs, and checks three pixels of the result. The flag and the panel were looked at in screenshots.

**Known gaps in these:**

- **The banner is on flags only:** not on the map and not beside names.
- **Two civilizations can both fly a plain banner of one colour,** since every civilization begins with one.
- **From behind, a flag shows its design mirrored.** Flags do not move in the wind.
- Nobody pressed the buttons by hand; the test asks the server directly.

**Built sixth, a history and a standing:**

- **The island's history** is a list the server keeps, each entry a day and a sentence: a founding and by whom, a name taken, a level reached, an alliance made or ended, a war declared, a surrender and what it cost, a peace, and a civilization falling, fading for want of upkeep, taken down, or left by its last member. The last 300 are kept and saved; the last 60 are sent to every player, in a civilization or not.
- **The standing** is the civilizations in order of the points put into them, with banner, level, members, holdings, age, and wars won. A war is won by breaking a hall or by being surrendered to.
- Both are in a second window, "The island so far", opened from the foot of the civilization panel.
- The network version is 27. The war test checks the history both games end with and the victor's count of wars won. The window was looked at in a screenshot.

**Known gaps in these:**

- **History begins now.** Civilizations and wars from before this was built are not in it.
- **Peace by agreement counts as nobody's win.**
- **The order is by points only:** land, members, and wars won are shown and do not move a civilization up.
- **The history says what, not where,** and names players and civilizations as they were called at the time.
- Nobody clicked the button by hand; the test calls it. Only three kinds of entry were seen in a test: a founding, a declared war, and a fall.

**2.7 is built** as far as its six items go. Its "done when" is met in the tests: a war has a beginning, a siege with engines, and an end both sides can read afterwards. None of it has been played by hand.

**Gaps closed afterwards:**

- **Whose a work is.** Aiming at a gate, a rampart, a great forge, or a staked site says "of" and the civilization's name. Every game is told when one is staked, finished, or changes hands in a war, and on joining. Checked from the second game in the works test.
- **Taken outposts are outside the limit.** An outpost taken in a war, and the one raised where a hall stood, are marked as taken, saved as such, and not counted against one outpost for each level. The war test checks the mark and the count; building a further outpost afterwards was not run, nor was loading a save with a taken outpost.
- **A ring where a catapult's stone will land,** three metres across like the burst, moving as the view is raised. The siege test checks that it is shown and how far off; nobody has seen it, since only the host's game takes screenshots and the client holds the catapult.
- **Every member sees the banner in the panel;** only the leader has the buttons that change it. Checked for an officer in the ranks test.
- **A chest kept for officers wears two iron bands and a padlock.** Looked at in a screenshot.
- The network version is 29.

**Closed after that, and not yet tested** (see `docs/TO_TEST.md`):

- **Pennants.** A gate, a great forge, a battering ram, and a catapult each fly a small flag with their civilization's banner, grey when they are nobody's. Where each pole stands was worked out from numbers and has not been seen.
- **A roll of the fallen.** A civilization that ends is kept, the last forty of them, and listed faded under the standing with its banner, the level it reached, how long it stood, and the day it ended.
- The network version is 30.
- **A ledger of the treasury.** The last twelve takings are kept with the day and the name, and the panel shows the latest three to every member.
- **Banners differ.** A design another civilization flies on the same colour is refused, as is a change of colour into such a clash. The buttons pass over designs that are taken, and go back with Shift held.
- The network version is 31.
- **Signs can be dealt with by whoever runs the world:** `signs` lists what is written and `wipe` blanks one sign or all of a player's. A player standing by a sign can report it with `/report`, and `reports` lists those; reports are in the log and are not kept over a restart. There is still no filter.
- **Putting a wall up and pulling it down no longer trains Building:** a piece built after one was taken apart teaches nothing, one for one. A test covers it.
- **History and standing has a key of its own,** Y. The window is tested and the key was never pressed; the Controls page names it.
- **Finding goods at the exchange:** a box narrows the list by name, and what the player carries, then what is on offer, comes first. Not yet run.
- **Room left in the wilds** is told at every tenth piece as well as the last few, and `/room` in the talk box asks.
- **Mending everything near:** Shift with the mend key mends every weathered piece within 12 m that the player can pay for. Not yet run.
- **An angler is told when the rod holds them back,** at most once in ten minutes. Not yet run.
- **A ram goes for the wall:** a floor, roof, or stair within reach is struck only when nothing else is. Not yet run.
- **A catapult's stone hurts animals** where it lands, wild ones and an enemy's tame ones. Not yet run.
- **A site's preview is the finished work,** so a wall or gate can be lined up before it is staked. Not yet run.
- **A player killed by a blow falls away from it.** Not yet run.
- **Engines can be captured.** In a war, an enemy's engine beaten to a third of its strength or less, with nobody at its shafts, becomes the civilization's of whoever takes them. Both sides are told and the history says so. A captured engine may be more than the taker's level allows.

### Throughout: art and sound

Still the largest gap, and still not something code can close.

- Models, animation, and music need an artist or a pack of free assets.
- Until then: running, turning, and dying animations made in code; a pass on the sounds once someone has listened to them; and music made the way the sounds are.

**Built first, a fall for the dead:**

- **A player who is killed is seen to fall.** Every game within 120 m is told, and shows that player's figure buckling and going over onto its back in a little over half a second, where they stood and facing as they faced. It lies there eight seconds beside the bag of what they carried, then sinks away. It cannot be aimed at, searched, or bumped into.
- Animals already fell over when killed; players used to vanish.
- The network version is 28. The death test counts the fall and checks the body is flat and on the ground, and the body was looked at in a screenshot.

**Known gaps in these:**

- **The one who died does not see it:** they are already waking at home.
- **Every death falls backwards,** away from the blow if there was one. Whatever was in the hand now goes down with the body (not yet run or seen). Falling away from a blow was already done by the server, which sends the facing.
- **In water the body lies on the surface.** On a slope it now lies along the ground under its length, with its head kept above it (not yet run or seen). A slope across the body is not taken into account, and a steep one is capped at about 40 degrees.
- **Running and walking** already have a stride for others to see; **turning** has none, and none was added.
- **There is still no music,** and nobody has listened to the sounds. Music made in code could not be checked by ear here, so it was not started.

## Suggested order

1. **2.1 first.** It is small and makes everything after it cheaper.
2. **2.2 next.** A shared world needs a server that decides everything and a map with room; every later feature is built differently once those exist, so building them first avoids doing the rest twice.
3. **2.3 and 2.4.** They improve the first hours every player has.
4. **2.5 and 2.6.** They give a reason to stay, and a busy world its meeting places.
5. **2.7 last.** It should follow real play between real groups.

## Decisions

1. **Who the game is for first.** *Decided:* large shared worlds. Playing alone stays as an offline world on the same rules, because it is how the game is tested.
2. **Whether to use made assets.** Keep everything made in code, or bring in free models and sounds?
   *Recommended:* keep the world in code through 2.2, and decide again before 2.3 adds many new animals. A crowd of players makes plain shapes more noticeable, not less.
3. **How much the game explains.** Leave things to be found out, or guide the player?
   *Recommended:* guide the first hour (the guide exists; extend it as features land) and leave the rest to be found.
4. **What it is called.** *Decided:* **Hollowmere: Embers & Moons** ("Hollowmere" for short). Show the subtitle beside the name in prominent places, since a Steam RPG is called HOLLOW MIRE. A lava region to go with "Embers" is an idea for later.
5. **Where worlds run.** A world that is always on needs a machine that is always on.
   *Recommended:* run the first shared world on a rented server once 2.2 passes its test, and keep hosting from a home PC for small groups.

## Risks

- **Scope.** This is more work than the first roadmap, and 2.2 alone is a rebuild of how the game talks over the network. Each phase is useful alone; stop after any of them.
- **The ceiling is unknown.** The engine's networking has not been pushed here. The stand-in players in 2.2 exist to find the limit early, before features are built on a guess.
- **A crowd is hard on a world.** More players means stripped forests, crowded towns, griefing, and inflation. Regrowth, building limits, muting, and coin sinks are in the phases above for that reason.
- **Running a world costs money and time.** Hosting, backups, and someone to deal with cheats and quarrels.
- **Tuning without players.** The balance sheet in 2.1 makes tuning cheap, but only play shows what to tune.
- **Depth costs upkeep.** Every new animal, building piece, and dish is one more thing to save, test, and balance, which is why the test runner comes first.
- **Art.** Places to find, towns that live, and a crowd of players will show the limits of shapes made in code sooner than anything so far.
