# To test

Changes made since the last testing pass go here, for the next one. Clear an
entry once a pass has covered it.

## Last pass

All 61 tests passed. After it, three checks were added and passed when run
alone (`siege`, `war`, `ranks`): capturing a beaten engine, a banner design
being one civilization's alone on its colour, and the treasury ledger. Seen
in screenshots: the pennants on a gate, a ram, and a catapult; the roll of
the fallen; the ledger and "Hold Shift to step back" in the panel; the
bands on a kept chest.

## Since the last pass

- **A site's preview is the finished work.** While placing a rampart, gate,
  or great forge site the ghost is now the work itself, not the stakes.
  Run `works` (it must still pass) and **look at the ghost by hand or in a
  screenshot**: nothing takes a picture of a ghost today. Check that the
  gate's ghost has its leaves, that the footprint check and the snapping to
  the end of a wall still use the site, and that the staked site still
  shows stakes once placed.
- **Falling away from the blow.** A player killed within three seconds of
  being struck by something with a place (a player, an arrow, an animal)
  falls backwards away from it. Run `death` and `war`; `death` checks the
  yaw of a fall, which should be unchanged for a death with no blow. Not
  checked by any test: the direction after a blow.

## Still never run or seen

- The pennant on a great forge, close up: it was only at the edge of one
  picture.
- A pennant changing when the banner is changed, when the piece is taken in
  a war, and going grey when its civilization ends.
- The roll of the fallen after a save and load, and past 40 entries.
- Refusing a banner through the panel's buttons, the buttons passing over a
  taken design, and Shift stepping back: the test calls the server's check
  directly and never clicks.
- A captured engine worked against its old owners; an engine captured out
  of nobody's hands by a real player pressing E.
- Building a further outpost after taking some in a war.
- Loading a save that holds a taken outpost.
- The catapult's landing ring, seen with eyes (only the client holds it).
- The panel line "Outposts: N of M, and K taken in war".
- Nothing was played by hand.
