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
