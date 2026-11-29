# To test

Changes made since the last testing pass go here, for the next one. Clear an
entry once a pass has covered it.

## Last pass

All 61 tests passed, `raft` and `worlds` among them. `raft` failed alone in
the pass before, on old code as well as new, and passes now with nothing
changed that touches it: it depends on the machine at the time, and why is
not known.

Checks added and passing, all in `accounts`: a wrong old password changes
nothing; the right one changes it, after which the old is refused and the
new joins; a name typed in small letters works; and a connection that says
nothing is dropped (the test server waits 5 seconds, a real one 90).

Seen in a screenshot: the exchange with its search box, and carried goods
first in the list.

## Since the last pass

- **Signs, for whoever runs a world.** In the server's window `signs`
  lists every sign with writing on it (number, who put it up, the words)
  and `wipe NUMBER` or `wipe NAME` blanks one or all of a player's. Extend
  `admin`: write on a sign, list it, wipe it by number and by name, and
  see the words gone in a joined game and after a save and load. Nothing
  of this was run. On a civilization's land any member may write on a
  sign, so the name shown is whoever put it up and may not be the writer.

- **A host has the server's commands.** In a game hosted for friends the
  host types `/admin kick NAME`, `/admin ban NAME`, `/admin signs` and so
  on in the talk box; anyone else is told only the host can. Nothing of
  this was run. Check in a pair test that the host's `/admin players`
  answers, that a kick from it puts the other player out, and that a
  joined player typing `/admin` gets the refusal. Check that a long answer
  (the list of signs or players) fits the message box, and that bans made
  this way are kept when the host saves and loads.

- **The fallen do not wake among their conquerors.** When a hall is broken
  in a war, each member of the fallen civilization whose bed is on the
  land that changed hands (the hall's, or an outpost's) loses that bed and
  wakes in the nearest market town from then on; those in the game are
  told. Run `war` and `realwar` (they must still pass). Add to `war`: the
  loser builds a bed by the hall beforehand and afterwards has no bed and
  a waking place in a town. Not looked at: a member who is away when it
  happens, a bed on the outer land of a big hall that is freed and not
  taken (they lose the bed all the same), and the bed marker on the map.

- **Putting up and pulling down no longer trains Building.** Each piece a
  player takes apart (up to 20 remembered) means the next piece they build
  gives no Building experience. Run `house`, `pieces`, `skills`, `wilds`,
  `works`, and `saving`: any of them may build after taking apart and read
  the experience, and would now see less. Add a check: build, take apart,
  build again, and the second teaches nothing; a third does.
  **A choice to look at:** somebody moving a house, or taking down a
  stranger's hut in the wilds, also loses the experience of as many pieces.

## Still never run or seen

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
