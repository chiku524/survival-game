# To test

Changes made since the last testing pass go here, for the next one. Clear an
entry once a pass has covered it.

## Last pass

All 61 tests passed (1002 seconds), with fifteen changes in them. Nothing
needed fixing. In the run before the new checks went in, `kinds` failed
once: the player lost 19 health at night beside a sleeping bear that left
them alone. It passed twice afterwards with nothing changed; what hurt
them is not known. It joins `raft` and `worlds` as a test that has failed
once for no known reason.

Checks added and passing:

- `civs`: `/a` before any alliance is refused; once allied, a line on it
  is heard by the ally and by the speaker.
- `admin`: a filtered word is heard as stars, whole words only ("plums"
  is left), a one-letter word is refused, and taken off the list it is
  heard again. A newcomer is given the last thing said to the world.
  Somebody who has left is muted by name, and back in the game is not
  heard by the one who muted them but is by another. `coins` answers.
- `wilds`: the build menu's line reads "Wilds: 1 of 3 built" and then
  "3 of 3".
- `chart`: drawn four times nearer, the place under the pointer stays
  put and the corner stays on the map; a slide of 40 moves it 40; it
  stops at the edge; three steps back out it is whole again.
- `prices`: pointing at the chart gives "3 days ago: no sales",
  "2 days ago: 20 sold at 3", "Today: 10 sold, from 7 to 9, about 7".
- `spend`: mending, a second box, and a ride are counted as gone, and
  the command adds them up.
- `torch`: four seconds burn 4 in the calm and 8 in a storm.

Seen in screenshots: the map drawn near, clipped to its frame, the dark
lined up with the land, names apart; the chart with a day lit and its
figures under it; the words over a head in yellow, which now read well
against the sky.

## Since the last pass

- **A sleeping bear lies down.** At its den, in den time, standing still
  and wild, a bear sinks onto its belly over a second or so with its legs
  out and its head down, and gets up quickly when it stirs. It is a pose
  worked out from numbers and never seen: which way the legs fold, how
  far the body drops (half its unscaled height), and whether the head
  goes into the ground are all guesses. Add to `kinds`: at night by the
  den `bear.down` reaches 1 and at noon it is 0, and take a picture of
  each. Check the great bear (a larger scale) and that a tame bear and a
  dead one are not affected. Where it can be hit from is unchanged.

- **A ride with the carter is told to those in either town:** a Near line
  with no speaker, "Robin rides off with the carter, bound for Eastwick"
  and "Robin climbs down from the carter's wagon, come from Southport",
  to everybody within 60 m of each town's middle but the rider. Nothing
  was run. Add to `ride` (two players): the host, in the town left,
  hears the first line; move the host to the other town and ride again
  for the second. `spend` must still pass (one player: nobody to tell).

- **Hunts in hand can be asked for:** `/hunts` lists each hunt taken from
  a board, the town, and how it stands ("wolves for Southport, 1 of 3",
  or "done: go and be paid"). And each kill that counts now says so ("2 of
  3 for the board at Southport"), where only the last did. Nothing was
  run. Run `jobs`, `party`, `hunt`, `beasts`, `pack`: the message after a
  kill has changed, and tests that read `player.message` after one may
  now see the count. Add to `jobs`: `/hunts` with none, after taking one,
  after a kill, and when done. Check `Jobs` is the name world.gd knows
  jobs.gd by, and that the kinds line up with `Jobs.MANY`.

- **A tame animal's kill counts towards its owner's hunts** (not their
  party's, and it gives no Hunting experience, as before). Nothing was
  run. Add to `taming` or `pack`: give the owner a hunt for the kind
  their animal then kills, and the count goes up by one.

- **The channel button goes round all the channels:** Near, Civ, Allies,
  World, Party for somebody in a civilization; Near, World, Party
  otherwise. Before it was Near, Civ, World. Nothing was run. Run `talk`
  (it may press the button and expect the old order). Add: call
  `hud._next_channel()` five times in a civilization and three times out
  of one and read `hud.chat_channel` each time. Speaking on Party with no
  party, or Allies with none, is refused by the server with a message.

- **A friend at war with you is not on your map.** While two
  civilizations are at war, friends across them are not told where each
  other are; party members still are. Nothing was run. Add to `realwar`
  or `party`: two friends, their civilizations go to war, and
  `world.friends` no longer has the other; peace brings them back. Check
  `civ.at_war(0, n)` is false, or everybody in no civilization vanishes.

- **The party is listed at the top left,** under the day and the place:
  "Party" and a line for each member with how far and which way ("Bea
  120 m north-east", or "beside you" within 30 m), in gold, looked at
  twice a second. It is made from what the map is already told, so it
  is as fresh as the map, and has no health (the client is not told
  it). Nothing was run and it has not been seen. Add to `party`:
  `hud.party_lines()` is "" before, names the other once joined, and is
  "" again after leaving; take a picture. Check the card does not grow
  over anything with five in a party, that the host (who is not sent
  `cl_friends`) has `world.friends` filled too, and that
  `world.player_names` is keyed the same way as `world.friends`.

- **Whoever began a party leads it and can put somebody out:**
  `/putout NAME`. Anybody else is told who leads. When the leader goes,
  the one in it longest leads and the party is told. Anybody can still
  invite. Nothing was run. Run `party` (leaving was rewritten around a
  shared ending). Add: a member's `/putout` is refused, the leader's
  works and the one put out is told and can be asked back; with two in
  it the party ends; the leader leaves a party of three and the next is
  named. A member who has left the game can be put out by name.

- **Friends are told when one comes or goes:** "Your friend Bea is
  here" and "Your friend Bea has left", to those of them playing. And a
  party none of whose members is playing any more is forgotten when the
  last goes. Nothing was run. Run `party`, `admin`, `house` (every join
  and leave goes through the new lines). Add to `admin` with stand-ins:
  two friends, one leaves and comes back, and the other's `noted` has
  both lines; a party of two both leave and `social.parties` is empty,
  while one leaving and coming back is still in it. Check `world._char`
  still answers for somebody at the moment they disconnect, and that
  `social` is what world.gd calls it.

## Still never run or seen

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
