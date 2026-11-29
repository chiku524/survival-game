# To test

Changes made since the last testing pass go here, for the next one. Clear an
entry once a pass has covered it.

## Last pass

All 61 tests passed (984 seconds), with the five changes below in them.

Checks added and passing:

- `house`: the list of signs names the sign and its words; the host's
  `/admin wipe NUMBER` in the talk box blanks it and a second wipe finds
  nothing; `/admin players` answers. A sign built teaches 10 Building, the
  one built after taking it apart teaches 0, and the one after that 10.
  The history window opens, is filled by the new request, and shuts.
- `war`: the loser, with a bed 4 m from the hall, has no bed once the hall
  falls and wakes in a market town.

Seen in a screenshot: the settings screen with the row "History and
standing: Y", and it still fits (the two columns are now full to the
bottom; one more key will need room made).

**Found:** the Controls page reached from the pause menu does not name the
history key. It is a list written by hand in `src/hud.gd`.

## Since the last pass

- **The Controls page names the history key.** Look at the
  `settings-controls` screenshot: the line with "civilization" now has
  "Y: history" in it and must still fit the panel.

- **`/room`** in the talk box says how many pieces a player has standing in
  the wilds, of how many, and how many more they can build. Nothing was
  run. Add to `wilds`: ask before building, after some pieces, and at the
  limit, and read the three answers.

- **`/report`** beside a written sign (within 6 m) reports it. The server
  writes it to its log, a host in the game is told, and `reports` (or
  `/admin reports`) lists reported signs that still read the same. Nothing
  was run. Add to `house` or `admin`: report with nothing near (refused),
  report a sign, report it again (already reported), list it, wipe it, and
  see the list empty. Not kept over a restart, by choice: check the log
  line is written on a server.

- **`/tell NAME WORDS`** (or `/t`) says something to one player who is
  here; only the two see it, in pink, as "[Tell] to Robin: ..." and
  "[Tell] Ann: ...". Nothing was run. Add to `talk` (a pair): a tell
  reaches the other and nobody else's channel, a name nobody has is
  refused, a tell with no words is refused, a name with a space in it
  works, a muted speaker's tell does not arrive though the speaker sees
  their own line, and the talking-too-fast limit counts tells. Look at the
  colour in a screenshot. The network version went from 32 to 33.

- **Silencing.** `silence NAME`, `unsilence NAME`, and `silenced` in the
  server's window or after `/admin`. A silenced character cannot talk on
  any channel, tell, or write on a sign, and is told so each time; it is
  kept with the world. Nothing was run. Add to `admin`: silence a bot, its
  line does not reach another bot, it is told why, unsilence and it does;
  silence somebody who is away by name; the host cannot be silenced; and
  the list survives a save and load.

## Still never run or seen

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
