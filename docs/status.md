# Status

**Now:** the first day and chapter 2, part one (22 lamps) can be played. In work: a living village, see `docs/superpowers/plans/2026-11-02-living-village.md`. Update your row when you start and when you finish.

| Phase | Branch | State | Notes |
|---|---|---|---|
| ground rules, valley shape, state, screenshot tool | main | done | 6 logic tests pass; valley closed, every place reachable |
| world | phase/world | ground, river, falls, sky, forest, plants, rain, mist merged step by step | stopped; parked: phase/world-things (landslide, logs, walls, haystacks, birds), phase/world-cheaper (cheaper shaders, no clear gain yet); open: the ride-down picture |
| house | phase/house | in the game, faster shadows merged | walk test passes at 58 places; still to do: style, light in asleep rooms, fewer triangles |
| village and farm | phase/village | living village, section 2 finished: homes, stalls, evening fire, strings over the lane and returning families wake with the lamps (numbers in `scripts/village/shown.gd`); `tools/village_scene.gd` bakes every place into `scenes/village/places/*.scn` (run it again after changing a model; it overwrites hand edits) | 29 bed tests; with 22 lamps at most 4.6 ms (Fast) and 9.2 ms (Normal) of graphics work; sellers still stand at the old stall places until `tools/people_scene.py` has the new ones |
| people and animals | phase/people | market crowd, Hari, Dolma, Sarita, Nima, Pema and Kitler's visit finished; next: villagers with a mind (plan "living village", section 1) | 26 people, Kanchha, Kitler, the dog and 26 other animals; 22 tests; the robot plays chapter 2 with the five things of the house forced; `tests/people_speed.tscn`: 0.13 to 0.19 ms a frame, goal 0.25 |
| sound | phase/sound | in the game | 14 sound tests; nobody has listened yet |
| core: player, bike, story, market, interface, saving, title | main | chapter 2, part one done; next: talks about their day, knocking, windows that follow sleep (waits for `mind.gd`) | 15 logic tests; `tests/play.tscn` plays the first day (1) and chapter 2, part one (2); speed passes on all three Picture settings; the stutter ride had two hitches with other work running and none alone |

## Left for later
- Lamps 104, 105 and 108; the rest of chapter 2 and chapters 3 to 5 in PLAN.md.
