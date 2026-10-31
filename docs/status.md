# Status

**Now:** step 2 of PLAN.md, one perfect cosy day. Update your row when you start and when you finish.

| Phase | Branch | State | Notes |
|---|---|---|---|
| ground rules, valley shape, state, screenshot tool | main | done | 6 logic tests pass; valley closed, every place reachable |
| world | phase/world | ground, river, falls, sky, forest, plants, rain, mist merged step by step | next: landslide, logs, walls, haystacks, birds; the ride-down picture |
| house | phase/house | in the game, faster shadows merged | walk test passes at 58 places; still to do: style, light in asleep rooms, fewer triangles |
| village and farm | phase/village | every place of world.json is built, all 94 of its lamps hang; polish next | 13 tests, first day and ring ride pass; numbers in the report |
| people and animals | phase/people | in the game | 12 people, Kanchha, Kitler, the dog and 24 other animals; 17 tests; `tests/people_speed.tscn`: 0.11 to 0.35 ms a frame, goal 0.25; loops are recorded while loading (about 0.5 s) |
| sound | phase/sound | in the game | 14 sound tests; nobody has listened yet |
| core: player, bike, story, market, interface, saving, title | main | done | 13 logic tests; `tests/play.tscn` plays the whole first day; the picture setting chooses itself |

## Left for later
- Everything beyond the first day (chapters 2 to 5) in PLAN.md.
