# Tara Ghar: the plan

Status: **draft 3, waiting for your yes.** Nothing is built yet.
The story: [STORY.md](STORY.md). House, village and nature: [HOUSE_AND_VILLAGE.md](HOUSE_AND_VILLAGE.md).

## 1. The game in one paragraph

You farm, you repair, and the valley lights up. **Farming and village repair are the core**;
everything else feeds them. Crops, wood, clay and coal become meals, tools and building parts. Those
help a neighbour or finish a repair. That lights a lamp, and the lamp brings people, paw prints and the
next piece of Kitler's story. From your roof you watch 108 lamps fill the dark.

**A normal day:** wake, see to the farm, take one request, ride out, find something odd, mend something
with a neighbour, come home to smoke and lit windows, sit by the fire, look out from the roof.

**Always three goals:** the chapter (big), today's request (small), a curiosity (paw prints, a far light,
a cat on a wall). They live in the paper notebook, not on the screen.

## 2. The year and the story

You arrive in late autumn, just after a Tihar that nobody could light. The game ends at the next one.
Seasons turn when the story moves, never by a clock.

| Chapter | Season | You mostly do | Opens at | Kitler |
|---|---|---|---|---|
| 1 Arrival | late autumn | wake the house, first field | start | a shape on a far roof |
| 2 The village | winter, spring (Holi) | meet 16 neighbours, mend lanes and school | 5 lamps | sits on your wall one evening |
| 3 The telescope | monsoon (rice planting) | bridge, mill, jungle, telescope | 40 lamps | a purr from the sky |
| 4 The high pass | early autumn (Dashain) | pasture, crater, snow, the lonely star | 75 lamps | found, but he will not leave the star |
| 5 Tihar | late autumn | light the last lamp, then five days of festival | 107 lamps | walks home, expects dinner |

**Tihar in the right order:** lamp 108 is lit on the eve. Day 1 honours crows, day 2 dogs, day 3 cows and
then Lakshmi Puja, when every home shines. **That night Kitler walks home.** Day 4 honours oxen, day 5
brothers and sisters. The village then adds a sixth day, for Kitler. You keep living there afterwards.

**The background (proposal):** the valley is recovering from the Maobadi conflict, a few years after the
peace. It explains the empty houses, the broken bridge and the neighbours who stopped visiting. No
fighting is ever shown and no side is blamed.

**No one gets stuck on lamp 107.** From lamp 90, the paper map marks every lamp still unlit and Kanchha
offers a hint for each, so every lamp can be found without a guide.

## 3. Valley map

About 2 x 2 km with 300 m of climb, one seamless scene. North is up; not to scale. Paths wind, so crossing it by
bike should take 6 to 8 minutes. Forest surrounds the house and most of the eastern side.

```
              A N N A P U R N A   R A N G E  (view only)
  /\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\/\
  |  [14] SNOWY PASS * * *            [13] METEOR CRATER     |
  |        \  * * *                      /                   |
  |         \______ [12] HIGH PASTURE __/                    |
  |                      |         \                         |
  |  [11] HONEY CLIFFS   |          \    [9] GIANT TELESCOPE |
  |       #######        |           \       (deep jungle)   |
  |           \     [10] WATERFALL    \      T T T T T       |
  |            \         CAVE          \    T T T T T        |
  |             \         ~~            \__T T T  /          |
  |  [8] STUPA   \        ~~                     /           |
  |     (hill)    \       ~~~            [7] BAMBOO FOREST   |
  |        \       \       ~~~              i i i i          |
  |         \       \       ~~               /               |
  |        [3] VILLAGE ===[4]=== BRIDGE ====+                |
  |         o o o o o       ~~               \               |
  |         | o o o o     [5] MILL            \        ARRIVAL
  |         |               ~~~            [1] TARA GHAR ___ROAD
  |   [6] RICE TERRACES      ~~~             house + farm    | (down from
  |      = = = = =            ~~                | \          |  the ridge)
  |     = = = = =       [4b] SMALL BRIDGE ======+ [2] POND   |
  |                            ~~               |            |
  |                             ~~         [15] COAL MINE    |
  |                              ~~                          |
  |____________________ river ___ ~~ ________________________|
```

- **You arrive over the eastern ridge**, riding downhill and west into the sunset, with the dark house
  against the light.
- **The house stands in the forest, on a shoulder above the river.** Its roof rises above the trees. A small "star seat" on the roof ridge sees all round.
  Lamps hidden by a hill or cave get a tall lamp post that can be seen.
- The main bridge [4] is broken at first. The small bridge [4b] is rickety but safe to cross.
- **Shortcuts:** the mended bridge, a zip line from the cliffs, a cave behind the waterfall, a downhill
  bike trail from the pasture, and paragliding from the stupa hill.
- The ring of great peaks is scenery. Everything inside it can be reached.

## 4. The first 5 lamps (step 2, "one perfect cosy day")

1. **Living room.** Light the stove on the first night.
2. **Maya's favour.** Bring dry firewood so the tea shop can open.
3. **The first field.** Clear it, plant it and water it.
4. **The lower footpath.** Relay the stones beside Bir and Hajurba.
5. **The kitchen.** Wake it, cook dal bhat and share it by the fire while it rains.

Step 2 has 4 villagers: Maya, Bir, Hajurba and Asha. The funny first meeting is Hajurba, playing bagh-chal
against himself by the road, losing, and suspecting his opponent of cheating.
The rain is a surprise shower; late autumn is normally dry, and people say so. The whole house can be walked through, but only the
living room and kitchen are awake. The other rooms are dusty and waiting.

## 5. How it is built

- **Godot 4.8 and GDScript**, with ordinary scenes you can open, move and edit. Buildings come from a
  small kit made in Blender (free); the source files stay in the project.
- **People, lamps, requests and crops are data files.** You can change a line of dialogue or a crop
  without touching code.
- **Speed:** tested on this laptop's own integrated AMD graphics, not only on the RTX 3070. I start with
  Godot's lighter "Mobile" renderer. It has distance haze but no volumetric fog, and allows 8 lamps per
  object, so ground and lanes are built in pieces. I measure before adding any effect.
- **Lamps:** all 108 always glow visibly. Only nearby ones also cast light on their surroundings, and
  they fade in smoothly. 108 full lights at once would break 60 fps.
- **Crafts share one system.** Pottery, weaving, painting and carving are the same "shape, colour,
  display" bench with different tools and results.
- **Saving:** automatic, with the previous save kept as a backup.
- **Also in from your brief:** sitting anywhere, the dog beside the bike, evening radio, visitors when the
  house is warm, house computer, optional minimap, controller support, quality settings, CREDITS.md.
- **Culture:** place names, food, clothes and rituals are checked against sources. No jokes about faith
  or caste. A Nepali reader before any public release would be wise.

**If it gets too big, I cut in this order:** paragliding, bike races, photography, herding, fishing.
Never cut: farm, repairs, house, Kitler, the roof view.

## 6. Honest risks

- **A bigger valley is more work and heavier to draw.** If 60 fps fails on integrated graphics, I shrink the empty
  parts between places first, never the places.
- **People are the hardest part.** Free characters rarely look Nepali or realistic. I will adapt simple
  ones and keep faces plain. Expect this among the "three weakest things".
- **I cannot hear or feel the game.** I can test that sounds play and that the bike moves correctly. You
  must judge whether they are pleasant.
- **The Maobadi background is recent and painful.** Many families still have no answers. A Nepali reader who
  lived through it should check every line before anyone else plays it.
- **The name Kitler** is a pun on a dictator. Beside a real war it may feel harsher than you intend. It
  stays unless you say otherwise, and it lives in one place, so it is easy to change.

---

# The lamp list: 108

| Group | Lamps | Count |
|---|---|---|
| House rooms | 1, 5-12, 24, 56 | 11 |
| Farm | 3, 13-23 | 12 |
| Neighbours (2 each) | 2, 25-55 | 32 |
| Village repairs | 4, 57-75 | 20 |
| Valley secrets | 76-99 | 24 |
| Seasonal days | 100-103 | 4 |
| Story | 104-108 | 5 |

These are catalogue numbers, not the order you light them in. Only the first five (section 4) are numbered in order, 1 to 5; the
library, bathroom and art room took the numbers those left free: 12, 24 and 56.

**House:** 1 living room, 5 kitchen, 6 your bedroom, 7 guest bedroom, 8 reading nook, 9 balcony,
10 prayer room, 11 roof terrace and garden dome, 12 library, 24 bathroom, 56 art room.

**Farm:** 3 first field, 13 well, 14 chicken coop, 15 goat pen, 16 cow shed, 17 duck pond,
18 tool shed, 19 orchard, 20 beehives, 21 terrace wall, 22 farm gate, 23 first harvest shared.

**Neighbours:** the first lamp is a favour, the second is their worry solved.

| Lamps | Who | Calls Kitler | Worry |
|---|---|---|---|
| 2, 25 | Maya, tea shop | Chiya (tea) | sets one extra cup, for a brother who never came home * |
| 26-27 | Hari, potter | Kalo (black) | shaky hands, and has not spoken to Dolma for years * |
| 28-29 | Dolma, weaver | Dhago (thread) | their two sons, best friends, joined opposite sides * |
| 30-31 | Bir, blacksmith | Phalam (iron) | a cold forge; will never again make a blade, only lamps * |
| 32-33 | Sarita, teacher | Sir | half the desks are empty and the school may close |
| 34-35 | Asha, 7 | Raja (king) | sure that Kitler left because of her |
| 36-37 | Pema, 9 | Momo | afraid of the dark; learned early to put lamps out * |
| 38-39 | Nima, 11 | Goalkeeper | does not want to move to the city |
| 40-41 | Lal, honey hunter | Mauri (bee) | too old for the cliffs, tells no one |
| 42-43 | Tashi, shepherd | Bhedo (sheep) | lonely, and once hid people from both sides, told no one * |
| 44-45 | Gopal, bus driver | Passenger | his bus takes people away and comes back empty * |
| 46-47 | Ram, priest | Maharaj | the bell has lost its voice |
| 48-49 | Hajurba, grandfather | Bagh (tiger) | suspects people let him win |
| 50-51 | Anju, astronomer | Comet | nobody believes she saw the star fall |
| 52-53 | Rajan, rival cyclist | Turbo | was gone two years as a teenager; no one asks where * |
| 54-55 | Kamala, miller | Pitho (flour) | the wheel stopped, and Gopal gets the blame |

\* touched by the background story. The other eight are purely everyday and mostly funny.
The children live with grown-ups (Asha with Hajurba, Pema with Dolma, Nima with Gopal), so there are 13
homes but 16 dinners. In three houses Kitler was fed twice, and nobody knew.

**Village repairs:** 4 lower footpath, 57 upper footpath, 58 the shared yard, 59 stone steps,
60 bridge posts, 61 bridge ropes, 62 bridge deck, 63 mill channel, 64 mill wheel, 65 mill stones,
66 school roof, 67 school classroom, 68 school yard, 69 water spouts, 70 memory chautari, 71 forge,
72 bus stop, 73 temple bell, 74 festival ground, 75 small bridge.

**Valley secrets (76-99), two in each of 12 places:** 76-77 pond, 78-79 river, 80-81 rice terraces,
82-83 bamboo forest, 84-85 coal mine, 86-87 jungle, 88-89 stupa, 90-91 honey cliffs,
92-93 waterfall cave, 94-95 crater, 96-97 high pasture, 98-99 snowy pass. In each place, one is found by
following paw prints and one by solving a small star-machine puzzle.

**Seasonal days (100-103):** 100 Holi colours, 101 rice planting, 102 Dashain kites, 103 Dashain swing.

**Story (104-108):** 104 the robot's logbook mended, 105 the 16 dinner bowls brought together,
106 the telescope awake, 107 the lonely star kept warm, **108 the lamp beside the empty cat bed, lit by
the whole village on the eve of Tihar.**
