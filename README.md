# Survival Game

A desktop open-world survival game with a cartoon-realistic look: gather, craft, build a home, and stay alive among animals that hunt you. Players work together; the danger comes from the world.

![A player-built house with a campfire](docs/house.png)

## Vision

- **Platform:** desktop (Windows first).
- **Art style:** cartoon realistic. Believable proportions, lighting, and materials, with simplified shapes and a stylized, saturated palette.
- **Feel:** pure survival against the environment, in the spirit of co-op survival games where the wilderness is the enemy. No guns, raiding, or player-versus-player combat.
- **Creatures:** wildlife is central. Some animals are prey, some hunt you, and any of them can be tamed.
- **Activities:** things to do beyond staying alive, such as fishing, farming, cooking, exploring, and building.

## Status

Playable prototype, built with [Godot 4](https://godotengine.org/) (made on 4.7).

- A procedurally generated island with grass, broadleaf and pine trees, boulders, berry bushes, and animated water
- Day/night cycle with a moving sun, drifting clouds, starry nights, and passing rain showers
- Health, hunger, thirst, stamina, and warmth; sprinting burns food and water faster, long falls hurt, and cold nights, rain, and water chill you
- Gathering wood, stone, berries, and fiber; used-up trees, rocks, and bushes grow back over time
- Crafting: stone axe, stone pickaxe, spear, fishing rod, hide armor, and bandages
- Fishing: cast into open water, then press a random run of keys before the time runs out
- Building: floors, walls, doorways, and roofs that snap together into houses, plus campfires and beds
- Deer to hunt, and boars and wolves that hunt you; wolves see further at night, and predators keep away from campfires
- Taming: feed an animal until it is yours; it follows you, and tame boars and wolves fight wild ones
- Sound: footsteps, tools, animal calls, fire, rain, wind, waves, birds, and crickets, all generated in code
- Solo play and co-op multiplayer for up to 8 players

Not done yet: music, saving the world and artist-made models (everything is generated in code).

## Surviving

Press **Tab** for the craft and build menu.

![Craft and build menu](docs/crafting.png)

- **Materials:** trees give wood, rocks give stone, and bushes give berries and fiber. Animals give raw meat and hide.
- **Tools:** the axe and pickaxe double what you gather. The spear is the best weapon; without one you fight with the axe or your fists.
- **Animals:** deer run away. Boars charge when you get close and can be outrun. Wolves are faster than you can walk, so fight, sprint, or get to a fire. Killed animals return elsewhere after a few minutes.
- **Food:** cook raw meat and fish at a campfire (E), then eat with F. Cooked meat fills the most, then cooked fish, then berries.
- **Warmth:** it drops at night, in the rain, and fastest in water. A campfire restores it quickly, a roof keeps the rain off and halves the night chill, and hide armor halves all of it. At zero you start losing health.
- **Building:** pick a piece from the menu and it follows your aim. Left click places it, R turns it, the mouse wheel changes piece, and right click stops. Start with a floor; walls snap to its edges and roofs sit on the walls. Aim at a piece and press X to take it apart for half the materials.
- **Bed:** placing a bed makes it the place you wake up after dying.

### Fishing

![Fishing: press the keys in order](docs/fishing.png)

Craft a fishing rod, aim at open water a few steps out from the shore, and press **E** to cast. After a few seconds a fish bites and a row of 4 to 7 letters appears. Press them in order before the bar runs out. A wrong key or running out of time loses the fish; a run of 6 or 7 keys is a big fish worth two. You cannot walk while the line is out; Esc, a click, or a movement key reels it in. Wolves will also take raw fish when you are taming them.

### Weather

![Rain over a player-built house](docs/rain.png)

Showers roll in every few minutes: the sky greys over, the haze thickens, and rain falls everywhere except under a roof. In multiplayer everyone gets the same weather.

### Sound

There are no audio files: every sound is built from filtered noise and simple tones when the game starts (`src/sounds.gd`).

- **Around you:** wind all the time, rain (duller under a roof), waves near the shore, birds on dry days, and crickets on dry nights.
- **In the world:** chopping, mining, falling trees, building, campfires, other players' footsteps, and animals. These come from where they happen and fade with distance.
- **Animals:** wolves growl and boars grunt as they start a charge, hurt animals cry out, boars grunt now and then, and wolves howl at night.
- **Yours alone:** your own footsteps (grass, planks, or water), swings, eating, drinking, crafting, and the fishing cues. Each right key while fishing rings a little higher than the last.

Press **M** to turn sound off and on.

### Taming

![A tamed wolf](docs/tamed-wolf.png)

Aim at a wild animal and press **E** to feed it. Deer and boars eat berries; wolves eat meat, raw or cooked. A deer needs 3 meals, a boar 4, and a wolf 3.

- An animal that is eating does not bite or run, so keep the food coming. It takes about three seconds to finish each meal.
- Deer bolt from anyone moving at walking speed. Hold **Ctrl** to sneak up on them.
- A tame animal follows its owner and shows their name. Press **E** on your own animal to make it stay or follow again.
- Tame boars and wolves attack wild boars and wolves that come close, and their owner gets the meat and hide.
- Tame animals cannot be hurt by players. If their owner leaves the game they turn wild again.

## Running it

On Windows, double-click `play.cmd`, or run it from a terminal in this folder:

```
.\play.cmd
```

Add `--editor` to open the project in the Godot editor instead. If `godot` is on your PATH, `godot --path .` also works.

## Multiplayer

One player hosts and the others join.

1. The host picks **Host a game**. The top-left corner of the screen then shows the address to share, for example `192.168.1.20:24565`.
2. Everyone else types the host's address (without the `:24565`) into the box next to **Join**.

This works as-is for players on the same home network. To play over the internet, the host needs to forward UDP port 24565 on their router to their PC and share their public IP address instead, or everyone can join a virtual network such as Tailscale or ZeroTier.

The first time you host, Windows may ask whether to allow Godot through the firewall; it needs to be allowed for others to connect.

What is shared: the island, the time of day, the weather, the animals, their health and who has tamed them, everything anyone has built, and which trees, rocks, and bushes have been used up. Each player keeps their own inventory and needs, and fishing is each player's own (others do not see your line). Players cannot hurt each other. The world is not saved when the host quits.

To try multiplayer on one PC, start the game twice, host in one window, and join `127.0.0.1` in the other.

## Controls

| Key | Action |
| --- | --- |
| W A S D | Move |
| Mouse | Look |
| Shift | Sprint |
| Ctrl | Sneak |
| Space | Jump |
| Left click | Attack an animal, gather, or place a piece |
| E | Gather, cook at a campfire, feed or command an animal, cast a fishing line, or drink at the water's edge |
| Tab | Craft and build menu |
| F | Eat (cooked meat first, then berries) |
| H | Use a bandage |
| M | Sound off / on |
| R / mouse wheel / right click | While building: turn, change piece, stop |
| X | Take apart the piece you are aiming at |
| Esc | Release the mouse |
| Q (after Esc) | Quit to the menu |

## Layout

```
assets/    art, audio, and other game content
docs/      design notes and screenshots
scenes/    Godot scenes
shaders/   ground, water, grass, leaves, clouds, and smoke
src/       game scripts
```

The world is built in code. `src/main.gd` is the menu and network setup, and `src/world.gd` builds the island and handles everything shared between players. Sounds are made in `src/sounds.gd` and background sound is run by `src/ambience.gd`. Recipes are in `src/items.gd`, building pieces in `src/structure.gd`, and animals in `src/creature.gd`.

## Command-line options

Pass these after `--`, for example `.\play.cmd -- --host --name=Sam`.

| Option | Effect |
| --- | --- |
| `--solo` | Skip the menu and play alone |
| `--host` | Skip the menu and host a game |
| `--join=ADDRESS` | Skip the menu and join a host |
| `--name=NAME` | Set your player name |
| `--time=HOUR` | Start at a given hour (0 to 24) |
| `--screenshot=PATH` | Save a screenshot and quit (`--delay=SECONDS` to wait first) |
| `--test-survival` | Self-test: craft everything, fight a wolf, and build a house |
| `--test-taming` | Self-test: tame a wolf and check that it follows and stays |
| `--test-fishing` | Self-test: craft a rod, land a fish, and lose one to a wrong key |
| `--rain` | Start with rain that does not stop |
| `--mute` | Start with sound off |
| `--dump-sounds=FOLDER` | Save every sound as a WAV file and quit |
