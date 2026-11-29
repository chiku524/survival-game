# To test

Changes made since the last testing pass. Nothing here has been run, not even
to see that the game starts. Clear an entry once a pass has covered it.

## Pennants on gates, great forges, and siege engines (network version 30)

- The game starts and the existing tests still pass, above all `works`,
  `siege`, `war`, `civ`, and `saving`: these build the pieces that changed.
- A gate has a pole and a small flag on its left pier; a great forge has a
  pole by its front corner; a ram and a catapult have a pennant at the back.
  **Look at each in a screenshot:** the places were chosen from the numbers
  in the code and never seen. The pole may stand inside a beam or a roof.
- Each flies its civilization's colour and banner design, on the host's
  screen and on a client's.
- The flag changes when the leader changes the banner, when the piece is
  taken in a war, and goes grey when its civilization ends.
- The ghost shown while placing a gate site or an engine still draws.
- A dedicated server makes no banner pictures and does not fail.

## The roll of the fallen in "History and standing"

- When a civilization ends (hall broken, surrender does not end one, last
  member leaves, upkeep lapses), it is listed under "Fallen" below the
  standing, faded, with its banner, the level it reached, how many days it
  stood, and the day it ended.
- The roll is saved and loaded, and a save from before it loads with an
  empty roll.
- More than 40 fallen: the oldest drop off.
- **Look at the panel in a screenshot** (`war` saves one as
  `war-host-annals.png`): the row may be too long for the column.

## Carried over, never run

- Building a further outpost after taking some in a war.
- Loading a save that holds a taken outpost.
- The catapult's landing ring, seen with eyes (only the client holds it).
- The panel line "Outposts: N of M, and K taken in war".
