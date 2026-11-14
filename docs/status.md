# Status

**Now:** the first day and chapter 2, part one (22 lamps) can be played. In work: a living village, see `docs/superpowers/plans/2026-11-02-living-village.md`. Update your row when you start and when you finish.

| Phase | Branch | State | Notes |
|---|---|---|---|
| ground rules, valley shape, state, screenshot tool | main | done | 6 logic tests pass; valley closed, every place reachable |
| world | phase/world | ground, river, falls, sky, forest, plants, rain, mist merged step by step | stopped; parked: phase/world-things (landslide, logs, walls, haystacks, birds), phase/world-cheaper (cheaper shaders, no clear gain yet); open: the ride-down picture |
| house | phase/house | in the game, faster shadows merged | walk test passes at 58 places; still to do: style, light in asleep rooms, fewer triangles |
| village and farm | phase/village | living village, section 2 finished: homes, stalls, evening fire, strings over the lane and returning families wake with the lamps (numbers in `scripts/village/shown.gd`); `tools/village_scene.gd` bakes every place into `scenes/village/places/*.scn` (run it again after changing a model; it overwrites hand edits) | 29 bed tests; with 22 lamps at most 4.6 ms (Fast) and 9.2 ms (Normal) of graphics work; sellers still stand at the old stall places until `tools/people_scene.py` has the new ones |
| people and animals | phase/people | living village, section 1 finished: `scripts/people/mind.gd` decides every quarter of an hour what everybody does (`data/people.json` says who they are); evening fire from 12 lamps, three families from 20, 40 and 60; next: looking at the families' homes and naps in the game | 32 people with a mind, Kanchha, Kitler, the dog and 26 other animals; 31 tests; a whole day of all minds 15 ms, a quarter of an hour 0.24 ms; `tests/people_speed.tscn`: 0.19 to 0.28 ms a frame with other work on the laptop, goal 0.25 |
| sound | phase/sound | in the game | 14 sound tests; nobody has listened yet |
| core: player, bike, story, market, interface, saving, title | main | chapter 2, part one done; next: talks about their day, knocking, windows that follow sleep (waits for `mind.gd`) | 15 logic tests; `tests/play.tscn` plays the first day (1) and chapter 2, part one (2); speed passes on all three Picture settings; the stutter ride had two hitches with other work running and none alone |

## Left for later
- Lamps 104, 105 and 108; the rest of chapter 2 and chapters 3 to 5 in PLAN.md.
