# Decisions

| When | What | Why |
|---|---|---|
| 2026-10-03 | Lamps were lit from one small star above the house; each lit lamp warms it | explains the dark and the ending |
| 2026-10-03 | The conflict of 1996 to 2006 is only "the hard years", told quietly and never needed | respect |
| 2026-10-03 | The player is a stranger who got the letter by chance | 43 letters were sent; only you came |
| 2026-10-03 | The house stands in the forest and looks abandoned; homes are spread out; stone footpaths and one dirt road | asked for |
| 2026-10-03 | Godot Mobile renderer | the fastest one that still has good shadows and glow on integrated graphics |
| 2026-10-03 | Models are written by small Python tools as GLB files; free CC0 packs first | no Blender needed, everything can be rebuilt |
| 2026-10-03 | A closed valley: rock walls, waterfall, gorge, landslide | asked for: a natural border, no invisible walls |
| 2026-10-03 | A 4.2 km ring road joins house, village, two hamlets, mine, lake and telescope | asked for: a ring road and a fuller map |
| 2026-10-03 | A market where you sell your harvest and buy seeds and animals; villagers with visible daily lives | asked for: a living village |
| 2026-10-05 | Only four settings: sound, music, mouse speed, picture; M hides the minimap | asked for: too many settings confuse |
| 2026-10-05 | Stylised look: layers of coloured air, clean simple shapes, painted colour, chunky houses; lessons from nine games in style.md, nothing copied | asked for |
| 2026-12-25 | Updates: `tools/release.sh` makes both builds with the one signing key and puts them on GitHub under links that never change | asked for: the game can be updated; the saved game stays |
| 2026-12-26 | A complete farm: seasons, compost, tools, animals to look after, a work bench, a crate and wishes, all optional; crops out of season grow slowly instead of dying, wishes wait a week and cost nothing | asked for: a farm sim; cosy means nobody is ever late |
| 2026-12-26 | The house is broken when you come: 37 places to mend, rooms to clear and to sweep by hand, then furniture, colours and own pictures. Nothing of it is ever needed for the story except sweeping | asked for: an old house she can repair and make her own |
| 2026-12-26 | Keys are drawn as key caps, and what one holds is named in a bar at the bottom; on a phone the round buttons say what they do | asked for: the line of keys was hard to read, and it has to work on a phone |
| 2026-12-26 | Small boards with a paw print along the first ride | the first minute had nothing to read or to laugh about |
| 2026-12-26 | The farm has pages of its own in the notebook instead of more signs on the screen | asked for: not too much to set or to read |
| 2026-12-30 | The repository is public, and the game asks the release page at its start for a newer version. Nothing is fetched without a tap; Windows puts it in place by itself, a phone asks once more | asked for: public, and updates from inside the game; 120 MB on a mobile network should be her choice |
| 2026-12-30 | Walking 1.7 and 3.2 m/s, riding 3.4 and 4.7 on the flat, 65 degrees of view instead of 75; the rider's eyes hang on soft springs instead of on the saddle | asked for twice: too fast and not smooth. Measured: the pictures came evenly, but every bump swung the eyes 3 cm forwards and back (`tests/feel.gd`) |
| 2026-12-30 | The bicycle and the house are always on both maps. One tap sends the star there, a second one brings the bicycle to the road near you or takes you home. Every morning it stands beside the door | asked for: it must never be lost or hard to find. A second tap instead of one more button or setting |
| 2026-12-30 | Kanchha comes to you when he has something to say, and goes with you through the house for 25 seconds; at night he sleeps | asked for: nobody knew that the robot was talking. Measured: in 30 of 38 talks he was out of sight (`tests/robot.gd`) |
| 2026-12-31 | The valley feels smaller but is not: 43 small places along the roads, somebody now and then on every road (never more than four at once), narrower roads, and a second tap on the map takes you to any place where you have been | asked for: too big and empty. Shrinking the ground would press the houses together again (asked for: spread out) and shorten only the outer road, by a seventh |
| 2026-12-31 | Roads are even slopes. Before, every metre took the height of the nearest road point and the points lie 1.5 m apart, so each hill was a flight of stairs | the ride trembles 2 mm instead of 8, and nothing dives into a bridge any more (`tests/bridges.gd` measures eyes and wheels) |
| 2026-12-31 | The big map shows 13 things one can do, pale until the story opens them; one button (jump key, a click or a tap) hides them all and is remembered | asked for: easy to explore. One button instead of filters. Not on the small map: too crowded |
| 2026-12-31 | Bigger heads, big round eyes with two sparks, button noses and rosy cheeks for everybody, shorter legs and bigger heads for the animals; hearts when an animal is stroked or a wish fulfilled, stars over a harvest; more flowers and butterflies on warm days | asked for: cuter and more stylised. The same bodies and tools, so it costs no triangles worth naming |
| 2026-12-31 | 55 more small sounds: every person hums in a voice of their own when they speak, and what you do with your hands answers. All quieter than a cup on a table | asked for: more sounds. Earlier asked for: quieter; so nothing new is loud |
| 2026-12-31 | The game goes to another device as a file the player saves and opens, not through a server | asked for: the same progress on phone and computer. No account, nothing to keep running, nobody else has her game. Chosen once, the file is kept up to date by itself (asked for later the same day); on a computer it has to lie in a folder that is synced. A server only if this is not enough |
| 2026-12-31 | Paintings: at most 60 of at most 16 kB, as WebP | asked for: they took too much room. A full wall of them is under a megabyte |
| 2026-12-31 | A phone gets its own tone (fewer low notes, 1.5 dB more in the middle) instead of louder sounds | measured in ten places: by the stove a small speaker loses 10 dB, outside nearly nothing. Asked for earlier: quieter surroundings |
| 2026-12-31 | Sprinting is faster: 4.2 instead of 3.2 m/s on foot, 6.0 instead of 4.7 on the bicycle. Walking and riding without it stay as calm as they were. Rajan races faster too | asked for. The springs of the rider's eyes grow firmer with the speed, or they came too late for the steep ends of the south bridge |
| 2026-12-31 | The robot follows with a soft speed (faster the farther you are) along your own way, looks half a metre ahead on it, and his bones move in every picture while he goes with you | asked for: his movement was janky. Measured: 4.5 times a second faster or slower, now 0.7; 6.4 steps a second, now 3.5 (`tests/robot.gd`) |
| 2026-12-31 | A camera with one button and no mode: no zoom, no frames, no filters. The copy in the gallery is hers, so deleting in the notebook leaves it alone | asked for: nice to have features. Sending a picture is what the phone's own viewer does best |
| 2026-12-31 | Goods are small pictures instead of words in the market, the notes, the bag and the notebook | asked for several times: too much text |
| 2026-12-31 | The album keeps 24 pictures of about 0.15 MB instead of 60 of 0.4 | asked for: they took too much room. Nothing is lost: the full ones are in the gallery |
