# Status

**Now:** step 2 of PLAN.md, one perfect cosy day. Update your row when you start and when you finish.

| Phase | Branch | State | Notes |
|---|---|---|---|
| ground rules, valley shape, state, screenshot tool | main | done | 6 logic tests pass; valley closed, every place reachable |
| world | phase/world | ground, river, falls, sky, forest, plants, rain, mist merged step by step | next: landslide, logs, walls, haystacks, birds; the ride-down picture |
| house | phase/house | in the game, faster shadows merged | walk test passes at 58 places; still to do: style, light in asleep rooms, fewer triangles |
| village and farm | phase/village | speed work finished: `tools/village_scene.gd` bakes every place into `scenes/village/places/*.scn` (run it again after changing a model; it overwrites hand edits); farm 33,100 triangles and 49 draws from the middle of the beds, shadows included; final pictures later | logic, bed, people, sound, first day and ring ride pass; near homes, market and gate not looked at since the models became lighter |
| people and animals | phase/people | in the game | 12 people, Kanchha, Kitler, the dog and 24 other animals; 15 tests; 8,000 to 45,000 triangles and up to 0.4 ms of graphics work on the built-in chip; scripts 0.9 to 1.3 ms in the editor build, limit 1 ms |
| sound | phase/sound | in the game | 14 sound tests; nobody has listened yet |
| core: player, bike, story, market, interface, saving, title | main | done | 13 logic tests; `tests/play.tscn` plays the whole first day; the picture setting chooses itself |

## Left for later
- Everything beyond the first day (chapters 2 to 5) in PLAN.md.
