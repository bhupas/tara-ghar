# Status

**Now:** step 2 of PLAN.md, one perfect cosy day. Update your row when you start and when you finish.

| Phase | Branch | State | Notes |
|---|---|---|---|
| ground rules, valley shape, state, screenshot tool | main | done | 6 logic tests pass; valley closed, every place reachable |
| world | phase/world | starting | |
| house | phase/house | first version merged | walk test passes at 58 places; still to do: style, light in asleep rooms, 209k triangles down to 120k |
| village and farm | phase/village | village and farm playable for the first day; forge, mill, school, temple and far places next | village 76,000 triangles; farm 63,000 to 78,000 with shadows, over its 30,000 |
| people and animals | phase/people | ready to merge | 14 people, Kitler, the dog and 24 other animals; 15 tests; 10,000 to 45,000 triangles and up to 0.4 ms of graphics work on the built-in chip; scripts 0.9 to 1.3 ms in the editor build, limit 1 ms |
| sound | phase/sound | ready to merge | 14 sound tests; nobody has listened yet; core must point the autoload at `scenes/sound.tscn` |
| core: player, bike, story, market, interface, saving, title | main | done, waiting for the other parts | 10 logic tests; bot rides the whole ring road; exports to .exe |

## Left for later
- Everything beyond the first day (chapters 2 to 5) in PLAN.md.
