# Slippery Slope: design notes

An original game. Its town, characters, jokes, art, levels and music were made for it. It takes
broad genre ideas (open-sea trading and raiding, party adventure, crude small-town satire) and
no material from any existing show or game.

## Five approaches considered

1. **Open sea plus on-foot islands (chosen).** Sail, trade, fight and spy between hand-laid
   islands, then walk around each one. Covers every idea in the brief. Most work.
2. **Turn-based party RPG.** Easier to balance, but sailing and island capture become menus.
3. **2D cut-out side-scroller.** Fastest to draw, but little room for weather and lighting.
4. *Unconventional:* **a courtroom game.** Every adventure is a flashback given as evidence, and
   you choose which version is true. Funny, but it hides the sandbox. The trial in chapter four and
   the "Objection" meter come from this idea.
5. *Unconventional:* **you play the paperwork.** The player approves, stamps and denies incident
   reports while the plot happens elsewhere. Too thin for hours of play, but it gave us the
   incident reports, the notary pelican and the ending of chapter four.

## Shape of the game

- **15 main quests in five chapters**, 16 side quests, 8 treasure maps, 11 places, 6 endings.
- **Two employers.** You work for the pirates and the ninjas at once. Flags, lies and who you sink
  change reputation and suspicion. High suspicion makes a faction hostile even under its own flag.
- **Islands change hands** from chapter three, by your raids and by the factions' own.
- **Lucky** dies at set spots on each island, at random, and on request (ability 3). Seven seconds
  or more later he walks back in from behind the camera and nobody mentions it. Chapter four is
  the one time that stops.

## How it is built

Godot 4.8, GDScript. Nothing is a downloaded model, texture or recording: meshes are built in code
(`src/world/mesh_kit.gd`), looks come from the shaders in `shaders/`, and `tools/make_audio.py`
synthesises all music, effects and gibberish voices. Only the fonts come from elsewhere; their
licences are in `fonts/`.

| Folder | What is there |
|---|---|
| `src/core` | game state and saves, quests, dialogue parser, sound, mode switching |
| `src/world` | islands, buildings, sky and weather, ocean, effects, the on-foot scene |
| `src/actors` | characters, player, party, enemies, townspeople |
| `src/sea` | ships and the sailing scene |
| `src/minigames` | duel, press junket, wall siege |
| `src/content` | quests, dialogue, cast, places, jokes. See [WRITING.md](WRITING.md) |
| `tools` | tests and capture scripts; not needed to play |

## Tests

- `tools/check.sh` parses every script.
- `tools/test.sh` plays every quest in seven parallel parts. It skips the skill: enemies are
  defeated outright and minigames are won.
- `testbot=fight|sea|duel|fps` (see `tools/driver.gd`) plays or measures with the normal controls.
- `tools/real_input.py` starts a new game with real key presses.

All of them use a private headless compositor (`tools/headless.sh`), not the desktop.
