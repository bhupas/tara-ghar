# How the parts fit together

**World axes:** x east, z south, y up, metres. The map is 2048 x 2048 m, its middle is 0,0. All numbers for places are in
`data/world.json` (made by `tools/valley.py`); read them, never copy them into code.

**The valley is closed.** Rock walls all round, a waterfall in the north, a gorge in the south, a landslide where the road
came in. No invisible walls. `tools/valley.py` fails if anyone could walk out or a place cannot be reached.

## Scenes

`scenes/main.tscn` = `world.tscn` + `house.tscn` + `farm.tscn` + `village.tscn` + `people.tscn` + `player.tscn` + `ui.tscn`.
Each part must also open and run by itself. Real nodes with plain names, so a person can move them in the editor. Large
repeated things (grass, trees, stones) may be MultiMesh. Scenes may be *written* by a tool, but are saved as `.tscn`.

## Who owns what

| Phase | Owns |
|---|---|
| **core** (integrator) | `project.godot`, `scenes/{main,player,bike,ui,lamp}.tscn`, `scripts/*.gd`, `data/*.json`, `tools/{glb.py,shot.*,import_model.gd,valley.py}`, `shaders/{solid,glow}.gdshader`, `art/materials/`, `tests/`, docs |
| **world** | `scenes/world.tscn`, `scripts/world/`, `shaders/world/`, `art/nature/`, `tools/nature*.py` |
| **house** | `scenes/house.tscn`, `scenes/house/`, `scripts/house/`, `art/models/house/`, `tools/house*.py` |
| **village** | `scenes/village.tscn`, `scenes/farm.tscn`, `scenes/village/`, `scripts/village/`, `art/models/village/`, `tools/village*.py` |
| **people** | `scenes/people.tscn`, `scenes/people/`, `scripts/people/`, `art/models/people/`, `tools/people*.py`, `data/people.json` |
| **sound** | `scripts/sound.gd`, `scenes/sound.tscn`, `audio/`, `tools/sound*.py` |

Need a change in someone else's file? Do not make it. Put it in your report.

## Shared code (read these first, they are short)

- **`Game`** (autoload, `scripts/game.gd`): the only state. `hour`, `day`, `weather` ("clear", "mist", "overcast", "rain"),
  `flags`, `items`, `lamps`. Signals `flag_set`, `item_changed`, `lamp_lit`, `weather_changed`, `loaded`. On `loaded`, show the
  saved state at once, without animation. Keep your own remembered things as flags, e.g. `Game.set_flag("bed_3", {...})`.
- **`Ground`** (static): `height(x,z)`, `on(x,z)`, `normal(x,z)`, `kind(x,z)`, `water_depth(x,z)`, `surface(x,z)`, `world`.
- **`Interactable`** (`scripts/interactable.gd`): an Area3D on layer 3 with `id` and `prompt`. While it has no prompt it hides nothing that lies behind it or in the same place. The player looks at it, sees the
  prompt and calls `use()`. Things that only move themselves (a drawer, a tap) connect `used` and do it. Story things only
  need the right `id`; core listens.
- **`Joy`** (static, `scripts/joy.gd`): `Joy.rise(self, "heart" or "star", at, many)` lets a few small hearts or stars rise, `Joy.hop(model)` makes a body hop.
  For something that was kind or that has worked, never for a lamp: those have their own light.
- **`Lamp`** (`scenes/lamp.tscn`): put one inside a lamp model and give it its number from PLAN.md. `id = 0` is always on. No
  other lights without a reason: the Mobile renderer allows 8 per mesh. Shadows only on the one light that matters in a room.
- **Materials:** in Python tools, `Node.quads("brick", ...)` gets `art/materials/brick.tres` by name when imported. Ready:
  brick, stone, tile, plaster, wood, floor, slate, paving, earth, paint, cloth, metal, brass, glow, glass. **Vertex colour is
  the real colour** (linear), vertex alpha is baked soft shadow (`glb.ao_from`). Node names ending in `-col` get collision,
  `-colonly` is collision without a picture. Prefer simple `-colonly` boxes and ramps to detailed collision.
- **The look** is in [style.md](style.md). Every outdoor shader includes `shaders/air.gdshaderinc`; its globals `air_near`,
  `air_far`, `air_sun`, `sun_dir`, `air_thick` are written by world.
- **Shader globals:** `wet` 0..1, `snow` 0..1, `wind` 0..1, `night` 0..1 (written by world), `player_pos` (written by player).
- **Collision layers:** 1 ground and walls, 2 people and animals, 3 things to use, 4 player. The player is a capsule 1.7 m
  tall, 0.3 m wide, climbs steps up to 0.3 m and slopes up to 45 degrees. Doors at least 0.9 x 1.95 m.
- **Groups:** `indoors` (Area3D boxes inside houses; world keeps rain out of them, sound gets muffled), `seats` (Interactable;
  the player's eyes go to a child Marker3D called `Eyes`), `villagers`, `animals`, `kitler`.

- **Keys in words:** `KeyLine` (`scripts/key_line.gd`) draws a line of words with keys in it: `"{use} Put down   {jump} Back"`. It shows
  caps for a keyboard, round buttons for a controller and the names of the buttons on the glass, whichever was touched last
  (`data/keys.json`). Never write a letter of a key into a text.
  `{use:Keep} keep it` also names the round button on the glass: there the button says "Keep" and the line leaves it out. In the mode `game` only the buttons a line names are shown.
  On the glass a thumb is a small picture: `*stick`, `*up`, `*down`, `*sides`, `*look`, `*tap` in `data/keys.json`.
- **Few words.** A goal has at most 45 letters, a hint one or two keys and a word each: the star shows the way and the picture says the rest. `test_few_words` watches the goals. Stories and letters may take their time.
- **Lists:** an answer with a `price` in a talk makes the whole list a shop: a number stands at the right with a coin, words ("3 / 8") without one. The market, the crate and the wishes use it (`UI._show_line`).
- **Things to do on the map:** the rows under `things` in `data/map.json`: `at` a place (or `spot` [x, z]), `icon` in `art/ui/icons`, `when` as in `data/story.json`, `words`. A new row is all it takes (`UI.things()`); test: `tests/find.gd`.
- **The star** (`scripts/guide.gd`) flies ahead along `Ways.route` to your own mark on the map, or else to the goal of the story. At the edge of the picture it waits with an arrow. Tapping it turns you to it, tapping a thing walks there and uses it (`Player.go_to`).
- **Round buttons on the glass** (`Touch._buttons`) are only there while they do something: what you look at names the big one (Talk, Light, Take), Sprint, Jump or Hop and Bell come
  while the stick is pushed and fade out after it. Each has its own place, so none changes under a thumb. Sprint counts only together with the stick and ends with it: nothing on the glass moves you by itself. Only its button sprints: pushing the stick far did too until 0.28, and then a tap could not end it.
- **Bridges.** Nobody may end up below a deck by following the star. `Ways.first` says where the star has to lead before the deck: to the mouth, or in a
  bow around the wall when you come from the side or from the bank; `Ways.helps` turns the handlebar a little onto the middle. Stone walls or rails (`mouths()` in
  `tools/village_bridges.py`) open like a funnel for ten metres before every deck: their shape must stay the same as `Ways._between`. The bicycle feels the ground under each
  wheel (`_floor` in `scripts/bike.gd`), so none sinks into the planks. After building a bridge model run `res://tools/village_scene.tscn` too: the game shows the
  baked copy in `scenes/village/places/`. Test: `tests/bridges.gd` (2 and 3 ride and walk by the star alone, from beside, from the bank and from below).
- **The star years** (`tools/village_retro.py`, colours at its top): `ropeway()`, `wind_wheel()` and `roofs()` in `tools/village_scene.gd` put them in the valley, `ROPEWAY` and `ROOFS` say where.
  What turns or glides evenly needs no script: `for_ever` makes an AnimationPlayer. `Ropeway` and `Wind_wheel` are not baked, because parts of them move. After moving a pylon run
  `world_test`: no cabin may come near the ground, a tree, a house or the road. The wheel must not hide a lamp from the roof.
- **Saving:** `Main` saves 3 s after a step, a lamp or anything finished (`_keep_soon`), when you pause, and every minute. A small "Saved" shows it. The button Save is only for peace of mind.
- **Another device:** Settings has "Save a copy" and, on the title only, "Open a copy" (`Options._devices`). The copy is the saved story itself in one `.taraghar` file; the system's own
  window asks where (on Android that includes Google Drive). From then on both devices know the file (`Game.twin`, kept beside the save as `.copy`): it is written again when you pause, go to the title,
  close the game or leave it with the Home button, and at most every five minutes in between; the title reads it (`Game.look`) and `Game.weigh` says whether the story went on elsewhere: then Continue goes on
  there, and only when both went on it asks. `Game.read` lets only a real story in; one that is replaced is kept as `tara_ghar.before`. Settings stay with each device. The game itself sends nothing.
- **Paintings** (`scripts/house/canvas.gd`) are WebP of at most 16 kB, and 60 of them (`ROOM`, `MOST`): a save stays under a megabyte.
- **The picture of the start** (`tools/title.py`, four layers and `shaders/title_sky.gdshader`, both in points of 2560 x 1440): the star house is drawn from its real measures. After a change put the printed rows into `scenes/title.tscn` (`margin`, `region`) and run `tools/icon.py`: the icon is the same house.
- **The start:** the loading page (`scenes/waking.tscn`) stays until the valley has drawn its first picture; `title.gd` adds the valley before it goes and hands its last picture on (`Main.view`), because `change_scene` would show an empty picture between them.
  How people and animals move is read from `art/models/people/loops.bin`. After changing a model of a person or an animal write it anew: `"$GODOT" --headless --path . res://tests/people_test.tscn -- write 1`
  (`people_test` fails when it is out of date).
- **Android, fingers:** a finger that rests for half a second is reported a second time (`long_press`), and one the system takes away as `canceled`: `scripts/touch.gd` ignores the first and does not count the second as a tap.
- **Updates** (`scripts/update.gd`): what an update has downloaded is thrown away at the next start and before a new one is fetched (`Update.tidy`).
- **Small speakers:** on a phone the bus Master has an equalizer in front of its limiter (`default_bus_layout.tres`, switched on in `Settings.apply`): fewer low notes, which it cannot play, and a little more above them.
- **Menus:** looks are type variations in `art/theme.tres` (`Card`, `Gold`, `GoldBig`, `Part`, `Sheet`, `Plain`, `Head`); buttons with `scripts/lamp_button.gd` slide forward with a flame. Title and pause share `scenes/options.tscn`.
- **Your hands:** `get_tree().call_group("hands", "act", "hammer")` shows one stroke (`scripts/hands.gd`, `scenes/hands.tscn`).

## The house is cleaned, mended and furnished by hand

Everything is written down in `data/home.json`; the rules are `Home` (`scripts/house/home.gd`, static, as `Farm` is for the farm).

| What | Node in `scenes/house.tscn` | Script | State |
|---|---|---|---|
| something to take off (sheet, web, creeper, boards) | `<Room>/Clear/<Name>`, id `home_clear_<Name>` | `clear.gd` | `off_<Name>` |
| a dusty floor: hold Use and walk with the broom | `<Room>/Floor`, id `home_floor_<floor>` | `floor.gd`: a picture of 40 x 40 dots, done at two thirds | `sweep_<floor>`, then `swept_<floor>` |
| a broken place | `<Room>/Mends/<id>` with `Broken` and `Whole/1..n`, id `home_mend_<id>` | `mend.gd` | `mend_<id>` counts pieces, `mended_<id>` |
| things she puts down or hangs up | none: made from `data/home.json`, `things`, below `Decor` in `main.tscn` | `decor.gd` | `decor`, a list of what stands where |
| the colour of a wall | the meshes in `Walls` and `*_wall/Whole` | `room.gd`, `_paint()` | `walls` |
| pictures from the easel | `art/`: `Easel_` | `canvas.gd` | `pictures`, `draft` (PNG) |

A room wakes only when nothing is left to clear and to sweep. A room with nothing left to mend is `whole_<room>` and leaves a present in
the chest (`home_chest`). The first evening is an exception: living room, bedroom and kitchen wake with the story.
`tests/things_test.gd` checks that every name in `data/home.json` is in the scene; `tests/home_day.tscn` lives one day in the house.

## Names the first day needs

| Phase | Things to use (`id`) | Lamps |
|---|---|---|
| house | `front_door` (falls flat inwards when flag `door_fell` is set), `stove` (burns when `stove_lit`), `cat_bed`, `dusted_chair` (seat), `house_computer`, `my_bed`, `star_seat` (seat, roof terrace, looks west over the valley), `kitchen_hearth` (steams when `cooking`), `doorstep` (Kitler's gift; shown when `gift_1`) | 1 living room, 5 kitchen, 6 to 11 other rooms, 12 library, 24 bathroom, 56 art room |
| the farm around the soil | `farm_crate`, `farm_board`, `farm_jars` ...: no script of their own, `Farm.rule(id)` in `scripts/farm.gd` says what they offer; words, recipes, wishes in `data/farm.json`, prices in `data/market.json` | |
| village (farm) | `log_1` to `log_3` near the wall, `seed_sack`, `watering_can`, `bed_1` to `bed_8`, `pond_edge` (seat), `cow_rail` | 3 at the first field |
| village | `maya_wood` (dry wood under her roof), `tea_seat` (seat), `path_stone_1` to `path_stone_6`, `chautari_seat` (seat) | 2 Maya's tea shop, 4 lower footpath |
| people | `talk_<person>`: `kanchha`, `hajurba`, `maya`, `bir`, `asha`; `pet_dog`, `kitler` | |

Rooms wake with flags: `room_living`, `room_kitchen`, `room_bedroom`, and so on. Awake means: dust and webs gone, colour
warmer, things in their place. People: `scripts/people/person.gd` offers `go_to(place)`, `talk(on)`, `look_at_player(on)`;
routines come from `data/people.json`. `Sound.play(name, at, db)`, `Sound.step(surface)`, `Sound.mood(name)`. `Sound.speak(who)` hums a few syllables for whoever
says something (`VOICES` in `scripts/sound.gd`: a new person needs a row, a test checks it).

## A living village and its market

- The **market** (`world.places.market`, beside the road below the tea shop) is open from 7 to 11 and 15 to 18 h, in dry weather
  or under its roofs in rain. Village phase builds the ground: 6 to 8 stalls with cloth or thatch roofs, scales, baskets,
  a big tree, a weighing post, a noticeboard. People phase fills it: sellers, buyers, children, a dog, someone always arguing
  kindly about onions. Core does buying and selling.
- Things to use there: `market_sell` (the scales: sell your harvest), `market_seeds`, `market_animals`, `market_board` (what
  people want today). Money is the item `rupees`. Prices and wishes live in `data/market.json` (core).
- What you sell shows: the stall fills with it, and that evening somebody is seen cooking it.
- **Living** means: smoke from kitchens at 6 and 18 h, people in the fields in the morning, water carried from the spout,
  children walking to school, the forge ringing, lights out one by one at night.
- **Minds** (`scripts/people/mind.gd`): every quarter of an hour everybody weighs food, rest, company and duty and takes the
  best offer. `data/people.json` says who they are (home, job, friends, likes, hours). Nothing is saved: the same day always
  gives the same people in the same places. Ask with `Mind.doing(who)` (work, eat, company, rest, sleep, shelter, play),
  `Mind.at_home(who)` and `Mind.up(home id)`. The story comes first: a `"story"` row in people.json overrules the mind.
- **Their talks**: the action `life:x` says what they are doing (`"life"` in talk.json) and, asked again, the talk `x`.
  `knock` answers at `door_<who>`. Windows of a home are lit while its lamp burns and `Mind.up` is true.
- **Bagh-chal**: the rules and Hajurba's thinking are in `scripts/baghchal.gd` (no pictures, tested alone), the board you see is `scenes/baghchal.tscn` with
  `scripts/village/board_game.gd`, his words are `bagh` in `data/talk.json`. While you play the screen is in the mode `game` and the clock stands still.
  With fingers you look down from the seat `Above`: the points are at least 150 units (9 mm on a phone) apart, a finger slides the pieces, and `ui.speak_aside()` puts the words beside the board.
- **The tablet** (`scenes/tablet.tscn`, `scripts/tablet/tablet.gd`; Tab, M, Y on a controller or the button at the top right) is the only place for everything you want to know: today, map, camera, pictures, farm, house, settings. `Tablet.APPS` lists them and says what must have happened before a key is there; opening one also ends the hint about it.
  **Radio** (`scripts/radio.gd`, the node `Sound/Radio`, stations in `data/radio.json`): live stations over the net, heard and decoded in a thread of its own, so it goes on when the tablet is away. `tune(n)`, `off()`, `state`, `beat()`. The valley's music rests meanwhile; a big moment of the story silences the radio. Nothing is stored. The old set in the reading nook glows with it (`scripts/house/radio_light.gd`).
  Each app is a page under `Room/Body/Screen` with its own script beside it; `fill()` writes it anew each time it opens. `open(app)` and `away()` are all others need. Pages are drawn, not written: a new thing gets a picture first and words only if the picture is not enough. The words are in `data/tablet.json`.
  The map (`map_app.gd`) looks at a `MapSheet` (`scripts/map_sheet.gd`: a metre is a unit; land, water, roads, roofs), and so does the small map in play. Settings are `scenes/options.tscn`, the same scene as on the title.
- **The camera** (`scripts/photos.gd`, action `camera`: C, R1) is an app whose glass is clear: you walk and look on meanwhile, `ui.mode` stays `play`. It goes down by itself whenever `can()` is false. `shoot()` draws one frame in which only things with visibility layer 2 are flat on the glass (`canvas_cull_mask`): the shell. So whatever belongs to the shell needs `visibility_layer = 3`, or it blinks. On the swing and under the wing only the camera works.
  A worker thread writes the picture to `user://photos/`, a small one to `small/` beside it and a copy to Pictures/Tara Ghar, which is the gallery of a phone. `take("words")` keeps the whole view without sound: the big scenes in `moments.gd` keep three pictures by themselves. The file name is the date and what stands below the picture. The tablet keeps the newest 24, at most 1600 wide (about 4 MB; the gallery gets the full size); what is deleted there stays in the gallery and the other way round. Pictures are not in the saved game and do not go to another device with it. A test sets `Photos.album` and `Photos.gallery` first, or it writes into the real ones.
- **One look for everything flat:** `art/theme.tres` has the cards, buttons and letters; `KeyLine` (`scripts/key_line.gd`) every line of keys, hints and subtitles, `art/ui/ribbon.tres`, `words.tres`, `heading.tres` what they lie on and are written with. Never give a page a colour or a font of its own (docs/style.md, "Flat things").
- Pictures of goods: `UI.picture(item)` is `art/ui/items/<item>.png`. A new thing to carry, buy or make needs one: `"$PY" tools/items.py`, `bash tools/shot.sh run=res://tools/items.tscn`, `"$PY" tools/items.py pictures`, import (`farm_test` says which are missing).
- Touch: `scripts/touch.gd` (in main.tscn) presses the same actions as keys and pads do, and turns the right thumb into `InputEventMouseMotion`. A mini-game that uses only `use`, `jump`,
  the four directions and mouse motion works on a phone by itself; skip motion from `InputEvent.DEVICE_ID_EMULATION`. `Touch.on` says whether somebody plays with fingers; `ui._key()` then gives words instead of keys.
  **Vibration:** `Sound.play()` also shakes a phone when the sound is in `Touch.FELT` (sounds of your own hands) and nearer than 5 m; `Touch.buzz(ms, strength)` for anything else (a lit lamp, a biting fish, his purr). The player can switch it off (`Settings.values.vibration`).
  A phone is about 68 mm high and 1080 units: letters at least 30 units, things to touch at least 100. `tests/phone_test.tscn` opens every screen and measures both, and that no words lie over others: add a new screen there.
- **The village changes** with the number of lamps lit: numbers only in `scripts/village/shown.gd` (7 fruit, 9 cloth, 12 pots
  and the evening fire, 16 lights over the lane, 20, 40 and 60 a family comes home). The notice board tells each as news
  (`"news"` in `data/market.json`); a new number needs a new line there, a test checks it.

## Phones

`Settings.level()` is 0 Fast, 1 Normal, 2 Beautiful, and -1 for Fast on a phone: lists with one value for each level carry the value of a phone at their END. A phone draws nearer trees in simpler shapes, fewer
small plants and smaller shadows, starts on Fast, and holds a steady 30 when it cannot hold 60. `phone=1` shows it on a computer in `tests/speed.tscn` (limit 5.5 ms on this laptop) and `tests/appear.tscn`.

## Budgets (1080p, AMD Radeon integrated chip, whole frame 16 ms)

| Part | Triangles in view | GPU time |
|---|---|---|
| world | 400,000 | 7 ms |
| house and farm | 150,000 | 2 ms |
| village | 120,000 | 2 ms |
| people and animals | 50,000 | 1 ms |

Measure with `tools/shot.sh ... gpu=amd fps=1 size=1920x1080`. Things far away use visibility ranges with fade, or shrink.
Trees, stones and small plants come in levels (`tools/nature_models.py`, up to five for a tree). **Every level knows the next simpler one**: `CUSTOM0` and `CUSTOM1`
hold where each corner, its normal and its colour go, and `plant.gdshader` / `carpet.gdshader` bend slowly from one into the other, so both look the same when they are
swapped. Small plants start in the colour, light and shade of the ground under them. A new shape needs its levels from `Shape.nodes()`, or it pops.
The models are imported without Godot's own mesh levels: they saved no time, and with them Godot counts a whole forest as one tree.
