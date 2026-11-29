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

- **Finding goods at the exchange.** A box above the list narrows it by
  name as letters are typed, and the list now puts what the player carries
  first, then goods somebody is offering or asking for, then the rest. Run
  `market` and `prices` (they may read the list by position, which has
  changed) and **look at the window in a screenshot.** Typing in the box
  was never done; check that the letters do not also move the player or
  open other windows, and that a name matching nothing shows the line
  saying so.
- **Changing your own password** (network version 32). `/password OLD NEW`
  in the talk box, on a world that keeps accounts. Nothing of this was run.
  Extend `accounts`: the right old password changes it and the new one
  joins next time while the old is refused; a wrong old password changes
  nothing and counts as a miss; a new one under six letters is refused in
  the game; a world with no accounts says so. Check the typed line does
  not appear in the talk shown to anyone, and that a name typed with
  capitals still works (the proof is made with the name in small letters).
- **Room left in the wilds** is now told at every tenth piece (50, 40, 30,
  20, 10 left) as well as the last few. Run `wilds`.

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
