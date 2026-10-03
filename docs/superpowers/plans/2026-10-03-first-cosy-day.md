# First Cosy Day Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.
> The spec is PLAN.md, STORY.md and HOUSE_AND_VILLAGE.md. This file says what goes where and how each part is proved.

**Goal:** A playable, saved, tested first day: arrival by bicycle, abandoned house in the forest, stove, empty cat
bed, roof, sleep, tea shop, field, footpath, kitchen, rain and an evening by the fire. Lamps 1 to 5.

**Architecture:** Python tools in `tools/` make models, terrain and sound; the results are ordinary files the editor
opens. The game reads story, dialogue and lamps from `data/*.json`. One autoload (`Game`) holds all state, so saving
is writing that one state. Everything you can use is an `Interactable` that sends its id to `Story`.

**Tech stack:** Godot 4.8, GDScript, Mobile renderer. Python with numpy, numba and scikit-image for the tools only.

**Decisions:** star idea in; Maobadi years only as "the hard years"; the player is a stranger.

## Files

| File | Job |
|---|---|
| `scripts/game.gd` (autoload) | state: flags, items, lamps, hour, day, weather; signals; save, load, backup |
| `scripts/story.gd` (autoload) | runs `data/story.json`: which step is active, what each used thing does, the 3 goals |
| `scripts/terrain.gd`, `shaders/terrain.gdshader` | seamless ground around the camera from one height map; collision |
| `scripts/plants.gd`, `shaders/plant.gdshader` | grass and trees that sway and fade in without popping |
| `scripts/sky.gd`, `shaders/sky.gdshader` | sun, moon, stars, clouds, haze, rain, indoors sound muffling |
| `scripts/player.gd` | walk, look, sit, ride, use. Keyboard, mouse and controller |
| `scripts/interactable.gd`, `lamp.gd`, `door.gd`, `field.gd` | things in the world |
| `scripts/villager.gd`, `cat.gd`, `dog.gd` | living things |
| `scripts/ui.gd` | prompt, subtitles, notebook, minimap, letter, pause and settings |
| `scripts/sound.gd` (autoload) | ambience, footsteps, music |
| `tools/*.py` | make `art/`, `audio/`, `data/world.json`, `scenes/valley.tscn` |
| `tests/test_logic.gd` | headless checks: save round trip, broken save, story order, data links |
| `tests/playthrough.gd` | a bot finishes the whole day through the real game and takes screenshots |

## Tasks

- [ ] **1. State and story first.** Write `tests/test_logic.gd`, see it fail, then `game.gd`, `story.gd`, `story.json`.
      Proof: `godot --headless -s tests/test_logic.gd` prints `ALL PASS`.
- [ ] **2. Valley.** `tools/world.py` makes the height map, ground types, road and paths. Then terrain, sky, player, bike.
      Proof: screenshots; frame time on the AMD graphics chip.
- [ ] **3. House.** `tools/house.py`: walkable, 3 floors, 11 rooms, windows, working doors, abandoned look.
      Proof: the bot walks from the front door to the star seat with real collisions.
- [ ] **4. Forest, farm, pond, village homes, bridge.** Proof: screenshots by day, dusk, night and rain.
- [ ] **5. People and animals.** Kanchha, Hajurba, Maya, Bir, Asha, Kitler, dog, farm animals.
- [ ] **6. The day.** All steps, dialogue, field, cooking, footpath, evening visitors.
- [ ] **7. Sound and music.** Proof: every action in `story.json` has a sound file that exists and is not silent.
- [ ] **8. Interface.** Notebook, minimap, settings, controller, autosave.
- [ ] **9. Play it.** The bot finishes the day; screenshots; name the three weakest things; fix them; export the .exe.
