# To test

Changes made since the last testing pass go here, for the next one. Clear an
entry once a pass has covered it.

## Last pass

All 61 tests passed (1048 seconds), with the eight changes below in them.
One fix was made after that run and only `talk` was run again (it passed):
the words over a speaker's head sat on top of the name of anybody in a
civilization, whose name is two lines, and now sit above it.

Checks added and passing:

- `talk`: a tell reaches the other player and shows the teller "to Bryn";
  a tell to a name nobody has is refused. A page up shows lines 5 to 12 of
  20 with "7 newer below"; a new line does not move the place; two pages
  down return to the latest. Words said nearby are over the speaker's head
  in both games, and gone five seconds later; a civilization and a world
  line said after them do not replace them. A civilization's news (a
  joining, a new name) is among what was said.
- `admin`: a silenced player's world line reaches nobody and they are told
  why, so does their tell; the list names them; unsilenced, they are
  heard. A tell between two stand-ins, one with spaces in the name.
- `wilds`: `/room` answers "1 of your 3 ... can build 2 more" and, when
  full, "can build no more there".
- `house`: `/report` beside a sign; again (already reported); `reports`
  lists it with who and why; once wiped the list is empty; with nothing
  written, told to stand beside one.

Seen in screenshots: the Controls page with "Y: history", which fits; the
talk box paged back, with its "7 newer below. Page Down" line; the words
"On my way" above a player's name and civilization. They are pale and
hard to read against a bright sky, as the names are.

## Since the last pass

- **A channel for allies:** `/a` (or `/allies`) and then the words reaches
  the speaker's civilization and every allied one; somebody in no
  civilization, or one with no allies, is told so. The network version is
  34. Nothing was run. Add to `civs` (it makes an alliance): a line on
  `/a` reaches the ally and the speaker and not a third party; before the
  alliance it is refused; after it ends it is refused again. Check the
  channel button shows "Allies" after `/a`, and what clicking it then
  does (it cycles Near, Civ, World only). Check `civ.civs` is keyed by
  the same numbers `civ.allied` takes.

- **A relic found is told to everybody else playing,** as a Server line in
  what has been said: who, what, and where. Nothing was run. Add to
  `finds` (if it has a second player; otherwise a stand-in): the other
  hears the line and the finder does not get a second one.

- **Somebody who has left can be muted by name.** `/mute NAME` looks
  among those playing first and then among every character the world
  knows. Nothing was run. Add to `talk` or `admin`: one player leaves, the
  other mutes them by name, they come back, and their line is not heard.
  `talk` must still say "Nobody called Nobody is here".

- **Words over a head are a stronger yellow with a heavier dark edge.**
  Look at the `talk` screenshot: they should now read against the sky.

- **The build menu says how much room is left in the wilds.** Opening the
  menu asks the server, and the line over the pieces becomes "Click the
  ground to place. Wilds: 12 of 60 built", orange with five or fewer
  left. The network version is 35. Nothing was run. Every test that opens
  the menu now sends one more request: run them all. Add to `wilds`: open
  the menu and read `hud.build_hint.text` before and when full. Look at a
  screenshot of the menu: the line must fit on one row (390 wide), and
  check `Ui.hint` gives back a Label whose colour override takes. From a
  joined game too (`cl_room`).

- **Coins made and gone are counted.** `coins` in the server's window (or
  `/admin coins`) lists what has made coins (town work, selling to a
  town, strongboxes) and what has taken them for good (rides, the
  smith's mending, a second box, the exchange's fee, upkeep, declaring
  war), with the balance. Kept with the world. Nothing was run. Add to
  `spend`, `jobs`, `market`: do one of each and read `coin_flow`; and to
  `saving`: it is read back. Not counted, and worth a look: coins left in
  a bag that rots away, a treasury dropped when a civilization ends and
  never picked up, the pay for kills if the board pays through another
  path than `_job_paid`, and anything a test grants.

- **Coins left in a bag that rots are counted as gone.** Not run.

- **The map can be drawn nearer.** The wheel over the map doubles it up to
  four times, keeping what is under the pointer where it is, and halves
  it back; it cannot be pushed off its edge. Clicks and markers follow.
  Nothing was run. Run `chart`, `civ`, `war` (they take pictures of the
  map or click it). Add to `chart`: `hud.civ.map_view.zoom_at(point,
  true)` twice, then `spot()` of the place under the pointer is still the
  pointer, `part_at` of a corner is inside 0 to 1, and a marker put with
  a click lands where it would. Take a picture at four times: names
  should be apart, nothing drawn outside the frame (it is clipped), and
  the fog should line up with the land. Rings of claimed land grow with
  the map; flags, beds, and the arrow stay the same size. The wheel was
  not turned by hand, and the panel's own scrolling may take it first.

- **The map can be dragged.** With the button held, moving more than six
  pixels slides a map drawn near; a marker is now placed when the button
  is let go without a drag, not when it goes down. Nothing was run. Run
  `chart` (it may click the map: a press with no release now does
  nothing). Add: `map_view.slide(Vector2(100, 0))` at twice moves `centre`
  by 100 / size / 2 and stops at the edge; at once it does not move.
  By hand: that a small shake of the hand while clicking still marks.

- **The price chart can be pointed at.** The day under the pointer is lit
  and its figures replace the words under the chart: "3 days ago: 40
  sold, from 12 to 18, about 15", or "no sales". Nothing was run. Add to
  `prices`: `chart.point_at(x)` for a day with sales and one without, and
  read `chart.words_for(chart.pointed)`. Take a picture with a day
  pointed at: the strip the words are on (drawn in the panel's colour)
  must cover "14 days ago" and "today" and nothing else. Check the chart
  still gets the pointer inside its window (it now passes it on), and
  that `_ready` runs (the chart is made with `new()`).

- **A list of words struck out.** `filter WORD` adds one, `unfilter WORD`
  takes it off, `filter` alone lists them; up to 300, kept with the
  world. A listed word, matched whole and in any capitals, shows as
  stars in what is said on every channel, in a tell, and on a sign
  written from then on. The list starts empty. Nothing was run. Add to
  `admin`: filter "plum"; a stand-in says "Plum pudding, plums, PLUM!"
  and the other hears "**** pudding, plums, ****!"; unfilter and it is
  heard whole; a one-letter word is refused. Add to `house`: a sign
  written with the word shows stars. Check the list after a save and
  load, a word with an accent, and two listed words in one line.
  Not covered by design: names of players and civilizations, marker
  names, and words already on signs.

- **Somebody who joins is given the last eight things said** to the world
  and to their own civilization (of the last 40 the server holds), less
  anything from somebody they have muted. Not kept over a restart. Nothing
  was run. Add to `admin` (stand-ins come and go there): one says two
  world lines, another joins and its `said` is the second line. Run every
  pair test: a client that joins after the host has spoken to the world
  now hears it, which may add lines to what `talk` and others print. The
  lines arrive as if just said, with nothing to mark them as old.

- **Upkeep mends a civilization's own works.** When upkeep is paid, every
  weathered piece that is the civilization's (hall, outposts, ramparts,
  gates, forge, engines) is as new, quietly, and the message says so.
  Members' houses are not touched. The network version is 36. Nothing was
  run. Check first that those kinds weather at all (`weathered()` above
  0 after some days) and that `node.civ` is set on a hall and an outpost;
  if not this does nothing. Add to `works` or `civ`: age a rampart, let
  upkeep be paid, and it is unweathered in both games. Run `civ`, `civs`,
  `ranks`, `works`: the upkeep message may have grown.

## Still never run or seen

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
