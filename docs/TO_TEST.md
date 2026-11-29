# To test

Changes made since the last testing pass go here, for the next one. Clear an
entry once a pass has covered it.

## Last pass

59 of 61 passed in the full run. `worlds` failed in it and alone once, then
passed alone twice; why is not known. `raft` fails alone, and fails the same
way on the commit where all 61 last passed: swimming covers 13.5 m in 4 s
where the test allows up to 12.9. **That one is open** and not from these
changes; it may be the machine.

The pass found that the site-preview change did not compile (a variable
named twice in one function), so no game could start from the two commits
before the fix.

Checks added and passing: a player killed just after a blow falls facing it
(`death`); mending everything near with too little, with plenty, and again
(`house`).

## Since the last pass

Nothing yet.

## Still never run or seen

- A site's preview as the finished work: `works` passes, but nothing takes
  a picture of a ghost, and nobody has looked at one.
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
