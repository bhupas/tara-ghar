# From 26 lamps to 108: the complete game

**Goal:** the story plays from the letter to Kitler's walk home at Tihar, every one of the 108 lamps can be lit, and it stays at 60 fps.
**Rule:** the game on `main` can always be played. Every part: build, test, look, fix the three weakest things, merge.
**How:** the valley, its places and its lamps stand already. What is missing is things to do. A few small systems carry all of it; the rest is data and words.

## The systems

| System | What | Files | Who |
|---|---|---|---|
| asks | requests beside the main story: open when their conditions hold, done when `until` holds, then `then` runs. Same form as a step. The notebook lists the open ones, the map shows them | `scripts/story.gd`, `data/story.json` `asks`, `scripts/ui.gd` | core |
| jobs | village and farm repairs: a few small pieces of work at one place, done with your own hands. Things `job_<lamp>_1..n`; the last one lights the lamp | `data/jobs.json`, `scripts/story.gd`; places and before/after: `tools/village_scene.gd` | core, village |
| trails | Kitler's paw prints lead to a secret; thing `trail_<lamp>` at the end | `data/trails.json`, `scripts/village/trails.gd` | village |
| star machines | twelve old machines, one puzzle that grows: turn the rings until the stars make their picture; solved: soft teal light, its lamp | `scripts/village/star_machine.gd`, `scenes/star_machine.tscn`, `data/stars.json` | village |
| fishing | rod, float, rest and run | `scripts/village/angling.gd`, `fishing.gd`, `scenes/fishing.tscn` | core |
| seasons | autumn, winter, spring, monsoon, dashain, tihar: colours, snow, flowers, rice, weather. The story turns them, over night | `scripts/world/season.gd`, `shaders/world/*` | world |
| kite and swing | two small games at Kite hill and the swing tree | `scripts/village/kite.gd`, `swing.gd` | world |
| crafts | pottery with Hari, weaving with Dolma, momo with Pema: one bench, three tools | `scripts/house/craft.gd` | house |
| race | Rajan against you on the ring road | `scripts/village/race.gd` | core; Rajan on his bicycle: people |
| scenes | bus comes home, Kitler in the snow, the last lamp, his walk home | `scripts/moments.gd` | core, people |

Contracts: anything that is *there only before or after* uses `Shown` (`flag` or `lamps`). Work lights lamp N through `Story`, never by itself. Every string is in `data/`.

## The year

| Season | From | Weather |
|---|---|---|
| autumn | start | clear, one surprise rain |
| winter | step `bell` done | clear and cold, morning mist, snow down to about y 300, bare fields, some flakes over y 200 |
| spring | step `holi` | clear, rhododendrons red, fresh green |
| monsoon | step `monsoon` | rain every day at some time, thunder, everything deep green, rice under water |
| dashain | step `dashain` | clear and golden, rice yellow, high clouds |
| tihar | step `eve` | clear, marigolds everywhere, a light on every step |

## The main story (steps after `tiger`)

Chapter 2: `rod` meet Gopal at the river → `fish` the first asala for the "passenger" (44, 78) → `race` Rajan (52) → `winter_dinners` 36 lamps →
`holi` colours at the festival ground (100), season spring.
Chapter 3: `monsoon` → `rice` planting (101) → `mill` channel, wheel, stones (63, 64, 65) → `flour` Kamala (54, 55) → `bridge` posts, ropes, deck (60, 61, 62) →
`jungle` Anju leads to the telescope (50) → `lens` clean it and turn it to the empty place (106, 51) → `storm` Kitler sleeps in the nook → 64 lamps.
Chapter 4: `dashain` kites (102) and swing (103) → `stop` mend the bus stop (72) → `bus` it comes home full (45, 39) → `sheep` Tashi (42) → `crater` the empty shell of the star →
`blanket` Tashi tells (43) → `pass` Kitler and the star (107).
Chapter 5: `rest` 100 lamps; whatever is still dark the village lights itself: "You cannot do everything alone." → `eve` lamp 108 → `crows`, `dogs`, `home` Lakshmi Puja, he walks home →
`sixth` a day for Kitler and Kanchha's forty-three letters → `live`.

## Every lamp that cannot be lit yet

**House** 6 hang the bedroom curtain and lamp (ask, winter).
**Farm** (jobs and asks, any time from chapter 2 on; each gives something back every morning) 13 well: rope and bucket, 3 pieces, beds are watered with less walking · 14 coop: buy a hen, 3 nails-and-boards · 15 goat pen: buy a goat, 3 rails ·
16 cow shed: Tek lends you a cow for the winter, 4 bundles of straw · 17 duck pond: 4 reeds cut, ducks come back · 18 tool shed: 3 roof slates · 19 orchard: plant 3 orange saplings ·
20 beehives: from Lal, 2 hives set up · 21 terrace wall: 6 stones · 22 gate: 2 hinges from Bir, 1 oil.
**Neighbours** 25 Maya: drink the second cup with her · 27 Hari: your hands, his eyes (pottery) · 29 Dolma: the two sons, with 70 · 31 Bir: 5 pieces of coal from the old mine, the first new lamp ·
32 Sarita: 4 borrowed books back from four houses · 33 the desks are full again (from 60 lamps, first family back) · 35 Asha: her letter to Kitler goes to the star seat, an answer comes ·
36 Pema: walk home together after dark, 3 little lamps · 37 Pema lights one alone; momo · 38 Nima: the football is in the river, fish it out · 39 with the bus · 40 Lal: smoke and rope for the last climb ·
41 you climb, he tells you how · 42 four lost sheep · 43 the blanket · 45 with the bus · 47 Ram: ring at dusk and wait for the answer · 50 Anju: the star map in three pieces · 51 with the telescope ·
52 the race · 53 Rajan: sit beside him and do not ask · 54 three maize cobs to grind · 55 why the wheel stopped (not Gopal).
**Village repairs** (jobs) 59 stone steps 5 · 60 bridge posts 4 wedges · 61 ropes 4 knots · 62 deck 5 planks · 63 channel 4 stones · 64 wheel 3 paddles · 65 mill stones 2 levers · 67 classroom 4 benches ·
68 school yard 4 · 69 water spouts 3 · 70 memory chautari: a bar and a pipal planted side by side, 2 · 72 bus stop 4 · 74 festival ground 4 · 75 small bridge 4 planks.
**Secrets** paw trails 76, 78, 80, 82, 84, 86, 88, 90, 92, 94, 96, 98; star machines 77, 79, 81, 83, 85, 87, 89, 91, 93, 95, 97, 99.
**Days** 100 Holi · 101 rice · 102 kites · 103 swing. **Story** 104 Kanchha's logbook, 6 torn pages · 105 the 16 bowls on the kitchen shelf · 106, 107, 108 as above.

Nobody gets stuck: from 90 lamps on the paper map marks every dark lamp, and Kanchha gives a hint for one of them each day.

## Order of work

1. now: fishing, Gopal, Hajurba's hand (core, people) · jobs, trails, star machines (village) · seasons, kite, swing (world)
2. asks, jobs engine, notebook and map; the words of chapter 2 part two · Rajan, Anju, Kamala, Lal, Tashi (people) · crafts (house) · sounds and music of the new things (sound)
3. chapter 3 · 4. chapter 4 · 5. chapter 5, the walk home, the days after · 6. one robot that lights all 108 lamps by the rules of the story; the whole game on the built-in chip; the exe
