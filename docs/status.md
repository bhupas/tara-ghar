# Status

**Now:** the first day and chapter 2 as far as the bell and the board (26 lamps) can be played. The village lives: minds, evening fire, a village that changes with the lamps (`docs/superpowers/plans/2026-11-02-living-village.md`). Update your row when you start and when you finish.

| Phase | Branch | State | Notes |
|---|---|---|---|
| ground rules, valley shape, state, screenshot tool | main | done | 6 logic tests pass; valley closed, every place reachable |
| world | phase/world | seasons, kite and swing done; next: speed near the house, the high places in winter and dashain | `scripts/village/kite.gd` and `swing.gd` (robot: `tests/small_games.tscn`); six seasons in `data/seasons.json` and `scripts/world/season.gd`: the maps are painted once at the change (`shaders/world/season.gdshader`), so a season costs nothing afterwards; `tests/seasons.tscn` takes five views in all six; parked: phase/world-things (landslide, logs, walls, haystacks, birds), phase/world-cheaper (cheaper shaders, no clear gain yet); open: the ride-down picture |
| house | phase/house | in the game, faster shadows merged | walk test passes at 58 places; still to do: style, light in asleep rooms, fewer triangles |
| village and farm | phase/village | the things to do at 70 lamps (docs/superpowers/plans/2026-11-21-complete-game.md): star machines finished (`data/stars.json`, `tools/village_stars.py`, `scripts/village/star_machine.gd`), a stone way down to the honey cliffs; next: jobs, then paw trails. `tools/village_scene.gd` bakes every place into `scenes/village/places/*.scn` (run it again after changing a model; it overwrites hand edits) | 32 bed tests, among them: every machine can be solved in at most 9 presses, everything can be reached on foot |
| people and animals | phase/people | living village, section 1 finished: `scripts/people/mind.gd` decides every quarter of an hour what everybody does (`data/people.json` says who they are); evening fire from 12 lamps, three families from 20, 40 and 60; tea time from half past three at the tables outside, somebody always walks on the lane past the tea shop; the six of the families can be talked to; Ram, the old priest, keeps the temple, waits at `bell_side` between `saw_clapper` and `bell_rung`, and once you have met him comes down every third day; Gopal, the bus driver, fishes at `river_bench` until noon, waits at the lane for passengers and is home with Nima in the evening; `Person.reach(point)` lets a hand take and carry things | 34 people with a mind, Kanchha, Kitler, the dog and 26 other animals; 39 tests; each quarter from 6.5 to 19 h at least 5 people outdoors near the tea shop and 2 walking, 10 at 16 h; a whole day of all minds 17 ms, a quarter of an hour 0.24 ms; `tests/people_speed.tscn`: 0.17 to 0.52 ms a frame with other work on the laptop, the same with and without Ram, goal 0.25 |
| sound | phase/sound | in the game | 14 sound tests; nobody has listened yet |
| core: player, bike, story, market, interface, saving, title | main | chapter 2, part one done; talks about their day, knocking, windows that follow sleep and news on the board, doors and talks for the families that come back and tables outside the tea shop done; next: chapter 2, part two | 17 logic tests; `tests/play.tscn` plays the first day (1) and chapter 2, part one (2); speed passes on all three Picture settings; the stutter ride had two hitches with other work running and none alone |

## Known
- `smooth_speed` on the built-in chip may show one frame of about 30 ms a minute. It is this laptop, not the game: an empty scene beside it skips in the same second, and the NVIDIA chip has none. Fails count when they come more often or twice at the same spot.

## Left for later
- Mini-games: bagh-chal is there; fishing, kites, momo, pottery and weaving are not. Neighbours who do not exist yet: Rajan, Anju, Kamala, Lal, Tashi. Lamp 47 (Ram).
- Lamps 104, 105 and 108; the rest of chapter 2 and chapters 3 to 5 in PLAN.md.
