# To test

Changes made since the last testing pass go here, for the next one. Clear an
entry once a pass has covered it.

## Last pass

All 61 tests passed (1002 seconds) with twelve changes in them, before
any new check was added. Checks were then added to `party` and `admin`,
and they found one fault: `/putout` was never passed on to the code that
does it, so it did nothing. That is mended, and both tests pass.

Checks added and passing:

- `party`: both games list the other ("Party / Player  122 m east"),
  and nothing once the party is over. `/hunts` says there is none for
  the one with none and "wolves for Southport, 1 of 3" for the other.
  The channel button, for somebody in no civilization, goes Near,
  World, Party, Near.
- `admin`: a member's `/putout` is refused with the leader's name; when
  the leader leaves a party of three the next is named; the new leader
  puts the third out, who is told, and the party is over. Two friends:
  one leaves and comes back and the other is told both times, and
  somebody who is no friend is told nothing.

## Since the last pass

- **Hunts in hand are listed at the top left,** under the party: "Hunts"
  and a line each ("wolves for Southport, 1 of 3"). The server tells
  the game when a hunt is taken, a kill counts, one is paid, and two
  seconds after coming in. Nothing was run and it has not been seen.
  Run `jobs`, `party`, `hunt`, `ride` and `admin` (a new message to
  every game; stand-ins have its match). Add to `jobs`:
  `hud.hunt_label.text` after taking, after a kill, done, and hidden
  once paid; and to `party` the same on the client's side. Check the
  timer in `_enter` does no harm when somebody leaves within two
  seconds, and that the host's own list is there after loading a save.

- **Talk can be reported:** `/report NAME`, where NAME has lately said
  something to the world or to the reporter's civilization, reports
  their last five such lines; whoever runs the world reads them with
  `reports` and they go in the log. Anything else after `/report` is
  still the reason for reporting a sign. Nothing was run. Run `house`
  and `admin`. Add to `admin`: Bea says two lines to the world, Ann
  reports "bea of the hill" and is answered, again and is told she has
  already, `reports` lists them after "No sign stands reported.", and
  reporting oneself or a name that has said nothing falls through to
  the sign's message. Check a `return` inside `_do` there skips nothing
  that must follow, and that words said nearby or in a tell are not
  reportable (they are not kept).

- **One's own words show over one's own head** in third person, as
  others' do. The server now sends the speaker their own words too.
  Nothing was run and it has not been seen. Run `talk` and `admin`. Add
  to `talk`: after speaking aloud `player.figure.words.text` is the
  line, and take a picture in third person. Check the height (2.3 over
  the feet, with no name under it), that it does not show in first
  person, and that the code after `_make_words()` in `setup` still
  runs for other players (the label's making was split in two).

- **Somebody standing by has no share of a party's experience:** only
  those who have earned some of their own in the last five minutes do.
  What is shared with them does not count. Nothing was run. Run `party`
  (a check is written into it: 0 of 100 while idle, then 35 after
  earning 5, and the earner 202 having had a share of the 5... which is
  1.5 and rounds to 2). If the earner shows 200 or 201 the rounding
  went the other way and the expectation is wrong, not the rule. Also
  run `hunt`, `beasts`, `pack`. Hunts are still shared with those near
  whether or not they are at work.

## Still never run or seen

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
