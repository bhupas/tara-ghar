# A living village: plan

**Goal:** the villagers decide for themselves what to do next (work, eat, meet friends, rest, sleep), and the village itself changes as you light lamps and help.
**How:** one small script gives every villager needs and lets them choose; the village shows things from a number of lamps on. No chatbot, no internet: it runs on any laptop.
**Comes after** `2026-11-02-sixteen-dinners.md`. Its names and story places stay as they are. Limits as always: AGENTS.md (Fast 7 ms, Normal 11 ms on the built-in chip, 500,000 triangles, no frame over 20 ms while riding, nothing pops while you look).

## 1. Villagers with a mind (`phase/people`)

New file `scripts/people/mind.gd`, `class_name Mind`, all static, no nodes, so it can be tested without a window. `Day.plan(who)` asks in this order: story row, then rain, then `Mind`. The hour rows in `data/people.json` go away; `day_1` of Hajurba becomes a story row.

**Each person in `data/people.json`:** `home`, `job` (places and poses, from, to), `friends` (2 or 3 names), `up` and `bed` (hours), `likes` (places). Everybody has all of these, children have school and play for a job.

**Needs, 0 to 1:** food, rest, company, duty. They grow with time and shrink while they are being met. Every quarter of a game hour each person takes the best offer: how much it helps now, minus the way there, plus a little for staying with what they do.

| Offer | Where | Looks like |
|---|---|---|
| work | the job | the poses there are now, with what they carry |
| eat | dal bhat at home about 10 and 19, tea at Maya's, snacks at the market | sits with a plate, eats with the right hand |
| company | a friend who also wants company goes to the same place: chautari, tea shop, water spout, market tree, the evening fire | they face each other and take turns talking |
| rest | a nap after midday in the shade | sits with the chin on the chest, or lies with the topi over the face |
| sleep | own home, own hour | goes in at the door |
| shelter | nearest roof when it rains | as now |

**Rules**
- One seat, one person. A full place is no offer.
- Chance comes from `hash([who, day, quarter])`. After sleeping, loading or a jump in time the day is worked out again from 4 h: the same day gives the same people in the same places, so nothing is saved.
- Nobody appears or disappears in view (the rules in `person.gd` and `people.gd` stay). The place "road" stays an offer of the jobs that use it.
- Whoever knows you (`met_<who>`) greets you once a day when you come near: a wave or a namaste.
- When a lamp is lit within 60 m, up to four people who are awake come and look at it for a quarter of an hour.

**What others may ask:** `Mind.doing(who)` gives `work`, `eat`, `company`, `rest`, `sleep`, `shelter` or `play`. `Mind.where(who)` gives the place. `Mind.up(home)` is true while anybody who lives there is awake.

**Tests (`tests/people_test.gd`), over five days in a row:** everybody sleeps 7 to 10 hours in their own home; eats twice or more; works 4 hours or more (children: school); is with a friend once a day or more; no seat holds two; two days are not the same; the same day worked out twice is the same; a story row wins; in the rain nobody naps outside; at 11 h at least 8 people are at the market; working out a whole night takes under 30 ms.

## 2. A village that wakes up (`phase/village`)

`shown.gd` learns two more things: `from_lamps` (there once this many lamps are lit) and `until_lamps` (gone from then on). Things change where you cannot see it, or grow in as now.

| When | What changes |
|---|---|
| a home's own lamp is lit | marigold garland over the door, flower pots, swept yard, washing out |
| 5 stalls from the start | sell, greens, seeds, animals, snacks |
| 7, 9, 12 lamps | fruit, cloth and pots stalls arrive; before that a bare frame stands there |
| 12 lamps | an evening fire at the market tree from 17.5 to 20.5 h, seats for eight (`evening_fire_1..8`), and people come to it |
| 16 lamps | flags and small lights across the lane from the tea shop to the market |
| 20, 40, 60 lamps | a family comes back to `empty1`, `empty2`, `empty3`: open shutters, mended roof, garden instead of weeds, smoke, light |
| every day | stalls open about 6 h and are covered about 18.5 h |

New things: `door_maya`, `door_bir`, `door_hajurba`, `door_hari`, `door_dolma`, `door_sarita`, `door_gopal` on the front doors, to knock on.

**Test:** at 5, 12, 20 and 60 lamps exactly the right things are there, and nothing solid stands on a path.

## 3. The integrator (`main`)

- Windows are lit when the home has its lamp and `Mind.up(home)`: you see each house go to bed.
- `data/talk.json`: what each of them says about what they are doing right now, so you can hear their day. A knock tells you that somebody snores, or where to find them.
- Tests, speed on all three Picture settings, pictures of one place at 5, 12 and 20 lamps.

## Order

People first finishes and commits the market crowd and the new neighbours, village its things from part one. Those are merged. Then sections 1 and 2 are built side by side, then 3.

## Left out on purpose

Fields that change with the seasons, a weekly market day, festivals. They come with the seasons.
