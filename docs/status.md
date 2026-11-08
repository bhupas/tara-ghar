# Status

**Now:** step 2 of PLAN.md, one perfect cosy day. Update your row when you start and when you finish.

| Phase | Branch | State | Notes |
|---|---|---|---|
| ground rules, valley shape, state, screenshot tool | main | done | 6 logic tests pass; valley closed, every place reachable |
| world | phase/world | ground, river, falls, sky, forest, plants, rain, mist merged step by step | stopped; parked: phase/world-things (landslide, logs, walls, haystacks, birds), phase/world-cheaper (cheaper shaders, no clear gain yet); open: the ride-down picture |
| house | phase/house | in the game, faster shadows merged | walk test passes at 58 places; still to do: style, light in asleep rooms, fewer triangles |
| village and farm | phase/village | speed work finished: `tools/village_scene.gd` bakes every place into `scenes/village/places/*.scn` (run it again after changing a model; it overwrites hand edits); farm 33,100 triangles and 49 draws from the middle of the beds, shadows included; final pictures later | logic, bed, people, sound, first day and ring ride pass; near homes, market and gate not looked at since the models became lighter |
| people and animals | phase/people | market crowd, Hari, Dolma, Sarita, Nima, Pema and Kitler's visit finished; next: villagers with a mind (plan "living village", section 1) | 26 people, Kanchha, Kitler, the dog and 26 other animals; 22 tests; the robot plays chapter 2 with the five things of the house forced; `tests/people_speed.tscn`: 0.13 to 0.19 ms a frame, goal 0.25 |
| sound | phase/sound | in the game | 14 sound tests; nobody has listened yet |
| core: player, bike, story, market, interface, saving, title | main | done | 13 logic tests; `tests/play.tscn` plays the whole first day; the picture setting chooses itself; `tests/bridges.tscn` walks and rides over every bridge and from the house to the tea shop |

## Left for later
- Everything beyond the first day (chapters 2 to 5) in PLAN.md.
