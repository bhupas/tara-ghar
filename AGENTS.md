# AGENTS.md: working on Tara Ghar

A cosy, first-person, story-driven game in a Nepali mountain valley. Godot 4.8, GDScript, Windows.
These rules apply to people and agents alike. The workflow is copied from LCA+.

## Read first

1. [docs/status.md](docs/status.md): what is happening now. Update your row when you start and when you finish.
2. [docs/architecture.md](docs/architecture.md): how the parts fit together, coordinates, names and contracts.
3. [docs/style.md](docs/style.md): **the look**, layers of coloured air. [HOUSE_AND_VILLAGE.md](HOUSE_AND_VILLAGE.md) and the pictures in `design/`: the shapes to
   match.
4. [STORY.md](STORY.md), [PLAN.md](PLAN.md), [docs/decisions.md](docs/decisions.md).

## Commands (Git Bash, from the project or worktree root)

`GODOT` is the console exe: `/c/Users/bhupa/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe`
`PY` is `/c/Users/bhupa/AppData/Roaming/orca/chat-scratch/ebce196769c6d5df546cdf3c1b2722d8/venv/Scripts/python.exe` (numpy, numba, pillow, scikit-image)

| Command | Does |
|---|---|
| `"$GODOT" --headless --path . --import` | import new art (needed once in a fresh worktree) |
| `bash tools/test.sh` | all quick tests, side by side (about 15 s). `bash tools/test.sh play ride bridges` runs the slow ones: a robot that plays the whole story in six parts side by side, the ride home, and every bridge on foot and by bicycle. After a change to the story, play the parts one after the other with `keep` (top of `tests/play.gd`) |
| `bash tools/shot.sh run=res://tests/phone_test.tscn size=1600x720 shots` | pictures of every screen as a phone shows it (`short` for an old phone), and what is too small to read or to touch. `menus`: only title and pause; `1`, `2` or `3`: one part, two side by side take a minute |
| `bash tools/shot.sh run=res://tests/speed.tscn gpu=amd size=1920x1080` | frame times from nine places on each Picture setting; `quality=0 views=yard strip=1` shows what each part costs, `phone=1 quality=0` draws what a phone draws |
| `bash tools/shot.sh run=res://tests/smooth_speed.tscn gpu=amd size=1920x1080` | rides along the roads and names every stutter and its cause |
| `bash tools/shot.sh run=res://tests/appear.tscn size=1920x1080 quality=0` | how much of the picture changes only because you come one metre nearer: fails when you would see things appear |
| `bash tools/test.sh feel` | how fast you walk and ride, how gently you set off, and how much the picture trembles meanwhile, in millimetres and points. Run it after any change to `player.gd` or `bike.gd` |
| `bash tools/test.sh find robot` | nothing gets lost: bicycle, house, you; and the house robot is there when he speaks. `tools/shot.sh run=res://tests/find.tscn shots phone` (or `robot.tscn shots cat_bed`) makes the pictures |
| `"$GODOT" --path . res://tests/start.tscn` | plays the real start: title, loading, letter, riding off |
| `bash tools/shot.sh scene=res://scenes/x.tscn cam=x,y,z look=x,y,z hour=18 weather=rain out=name.png` | one screenshot to `build/shots/` (add `gpu=amd` for the integrated chip, `fps=1` to print frame times) |
| `bash tools/export.sh windows` or `android` | the finished game: `build/TaraGhar/TaraGhar.exe` or `build/TaraGhar.apk` |
| `bash tools/release.sh 1.1 "What is new"` | publishes an update: tests, builds both, puts them on the release page. Every installed game offers it at its next start (`scripts/update.gd`): keep the names of the two files. The repository is public: nothing private in files, commit messages or release words |
| `"$PY" tools/valley.py` | rebuild height map, ground types and `data/world.json`. Then, in this order: `res://tools/village_scene.tscn`, `tools/nature.py place maps`, `tools/people_scene.py` |
| `data/roadside.json` | the farms, pens, gardens, shrines and resting trees along the roads: move or add one by hand, then the same three |

## How we work

- **Ponytail: the smallest complete change.** Reuse before writing. No options or "for later" code. A shortcut with a
  known limit gets a `ponytail:` comment naming the limit.
- **Free assets first.** Use CC0 (or CC-BY) art and sound before making your own. Poly Haven, ambientCG, Quaternius,
  Kenney, OpenGameArt, Poly Pizza. Check each file's licence and add it to `CREDITS.md`. Never use anything unclear.
- **Test-first** for logic. For anything visible, a screenshot you have looked at. Never say it works untested.
- **Words live in `data/`**, not in code.
- **The scene must open in the editor** and be movable by hand: real nodes with clear names, no scenes built only in code.
- **Performance is a feature:** 60 fps on cheap computers. On this laptop's built-in chip Fast takes at most 7 ms of graphics work, Normal 11 ms
  (`tests/speed.tscn`), at most 1.2 million triangles in view on Fast, shadows included (until 0.11 the count left out most of the forest and said 500,000), and no frame over 20 ms while riding (`tests/smooth_speed.tscn`).
  A script that runs every frame does nothing it could do ten times a second or once per metre; never walk through a long list in one frame.
  Use Godot's own tools (MultiMesh, visibility ranges, light distance fade) before inventing one.
- **No popping, no flicker.** Things fade or shrink in.
- **Culture:** accurate and respectful. No jokes about faith or caste.

## Working in parallel

- One phase = one branch = one git worktree in `.claude/worktrees/<phase>`, off `main`. Commit there with conventional
  prefixes (`feat:`, `fix:`, `docs:`, `test:`, `chore:`). No AI attribution lines.
- Touch only the files your phase owns (table in docs/architecture.md). Need a change elsewhere? Say so in your report.
- The integrator merges one branch at a time and runs the full tests between merges.
- **Keep the laptop usable.** At most two Godot windows across all agents. `tools/shot.sh` takes a slot by itself. Check
  free memory before heavy Python: `(Get-Counter '\Memory\Available MBytes').CounterSamples[0].CookedValue` above 2500.
  Never leave a Godot, server or watcher running.
- Keep single commands to about a minute; split long work and run independent parts together.

## Don't

- Don't copy art, characters, names, text or music from any other game.
- Don't edit generated files by hand (`art/ground/*`, `data/world.json`): change the tool that makes them.
- Don't add plugins or dependencies for a few lines of code.
