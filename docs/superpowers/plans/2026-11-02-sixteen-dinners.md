# Sixteen dinners, part one: plan

**Goal:** after the first day the game goes on: about 15 new lamps (5 to 20 of 108), a market with people in it, and a roof view that shows every lamp you lit.
**The loop:** help a neighbour → a lamp → they give you something → it wakes a room in your house → a lamp. Nothing else is new: story and talk are data (`data/story.json`, `data/talk.json`), run by `scripts/story.gd`.
**Limits as always:** AGENTS.md. Fast 7 ms, Normal 11 ms on the built-in chip, 500,000 triangles, no frame over 20 ms while riding.

## What happens (the integrator writes steps, words and tests)

| Step | You do | Flag at the end | Lamps |
|---|---|---|---|
| names | ask six people whose cat he is; everybody has another name for him | `cat_name>=6` | |
| forge | bring Bir 3 logs; his forge has been cold for years | `forge_lit` | 71 |
| door | Bir's hinges: hang the front door that fell on the first evening | `door_hung` | 30 |
| upper path | lay 6 stones on the upper footpath | `upper_done` | 57 |
| asha | follow five paw prints with Asha's question in your head | `paw_5` | 34 |
| nook | her cushion goes into the reading nook | `room_nook` | 8 |
| school | carry 4 slates from the pile up to the school roof | `school_roof` | 66 |
| library | Sarita's box of books | `room_library` | 12 |
| wall | carry messages between Hari and Dolma, who do not speak; then open the gate in their wall | `wall_open` | 26, 28, 58 |
| guest room, art room | Dolma's blanket, Hari's paints | `room_guest`, `room_art` | 7, 56 |
| the visit | Kitler sits on your garden wall for one evening | `saw_cat_wall` | |

## Agreements: names other parts rely on

Every *thing* is an `Interactable` with this id and a box you can hit from where you naturally stand; what it does and when it can be used comes from `data/story.json` (`things`). Do not edit story.json, talk.json or tests/play.gd: say in your report what you need there.

**people** (`phase/people`): new villagers `hari`, `dolma`, `sarita` with bodies in the same style, `talk_hari`, `talk_dolma`, `talk_sarita`, and also `talk_nima`, `talk_pema`. Timetable in `data/people.json`: Hari at his potter's wheel and Dolma at her loom in front of their homes, Sarita at the school in the morning, on the road or at the tea shop later. Story places: `when ["wall_open"]` in the evening (17 to 20) Hari and Dolma sit side by side on the bench at their wall (marker `shared_bench` under Places). The market looks alive between 7 and 18: somebody behind every stall, two or three buyers, a child, the dog now and then. Reuse bodies with other clothes. Kitler: `when ["cat_on_wall", "!saw_cat_wall"]` he sits on the garden wall of Tara Ghar facing the valley (marker `garden_wall`), and does not run away while you are more than 5 m off.
**house** (`phase/house`): things `wake_nook`, `wake_library`, `wake_guest`, `wake_art`, `wake_bathroom`, `wake_prayer`, `wake_balcony`, `wake_terrace`, each on something you notice in the sleeping room; the rooms already wake by their flags, look at each one waking. Thing `hang_door` on the fallen front door; with flag `door_hung` it stands in its frame again and opens and shuts like the other doors, and it has a small cat flap that nobody comments on. Daylight shows around the back door: close the gap. Sleeping rooms at 22:00 are too black to walk in: a little moonlight.
**village** (`phase/village`): forge cold and dusty until `forge_lit`, then fire, smoke and glow; thing `forge_fire`. Things `upper_stone_1..6` on the upper footpath beside lamp 57, laid like the first six (`path_stone.gd`; the count of the flags is in story.gd, `count_stones`). Things `slate_1..4` on a pile at the school, `school_ladder` where you hand them up, and a hole in the school roof that is gone with `school_roof`. Things `paw_1..5`: a trail of small paw prints from the chautari past the water spout to a flat warm stone with a view (`paw_5`), each 25 to 50 m from the last and in sight of it, visible only while `paw_trail` is set. Thing `wall_gate`: the gate in the wall of Hari and Dolma, shut, open with `wall_open`; a bench beside it for two. The market is a wide bare circle: draw it in, more goods, baskets, mats, shade, so it feels full with ten people in it.
**integrator** (`main`): the star seat and how lamps look from far away, night haze, story, words, notebook, tests.

## Tests
`tests/play.gd` plays all of it from the first letter to the last lamp above. Each phase tests its own names. Pictures you have looked at for everything visible.
