# The look and the feel

**In one line:** clean, simple mountain shapes, painted with warm light, in layers of coloured air, with chunky, crooked,
lovable houses, and every detail truly Nepali.

## What we learn from the games we love

Ideas only. We never copy art, characters, names, words or music.

| Game | What we take from it |
|---|---|
| Firewatch | ridges stacked in layers of coloured air; a small, bold palette for each hour |
| Lonely Mountains: Downhill | clean, faceted hills and rocks; a trail you can always read; shortcuts; quiet nature, no noise on the screen; a bicycle that feels good |
| Eastshade | slow, painterly light; handmade homes you want to sit in; a view worth stopping for |
| Tiny Glade | chunky, slightly crooked buildings; ivy, moss and flowers where walls meet the ground; warm windows |
| Spiritfarer | glowing dusk skies; characters who say everything with their posture; warm and sad at once |
| A Short Hike | simple, readable shapes; go anywhere; short, funny talks; small rewards everywhere |
| Stardew Valley | the calm rhythm of farm, market and seasons; neighbours with habits and wishes |
| Outer Wilds | curiosity is the only quest marker; one small light far away in the dark makes you go there; music by a fire |
| Gauley | real village life, seen by someone who knows it: tools, clothes, food, chores |

## Rules for pictures

1. **Big simple shapes, clear outlines.** Every tree, roof and hill must read as a dark cut-out. Fewer, larger, cleaner forms
   beat many small ones. Slightly exaggerated: roofs a little deeper, trees a little taller and slimmer, peaks sharper.
2. **Colour comes from paint, not photographs.** Photo textures are only a faint grain (at most a quarter strength). Use flat
   colour areas with soft gradients: lighter and warmer on top, cooler and darker below.
3. **Air in layers.** Near things have full colour; each ridge behind is flatter and closer to the colour of the air, until
   the last one is a single tone. Every shader outdoors includes `shaders/air.gdshaderinc` and writes `FOG = air(...)`.
4. **Few colours at a time.** Each hour has a small palette:

   | Hour | Sky, top to horizon | Air, near to far | Light |
   |---|---|---|---|
   | dawn | dusty blue, lilac, peach | lilac, peach | pale gold |
   | day | turquoise, pale cream | soft teal, light blue | warm white |
   | sunset | plum, coral, orange, yellow | rose, orange | deep orange |
   | dusk | indigo, magenta, a line of ember | violet, magenta | faint rose |
   | night | deep blue-teal with stars | blue-teal | cool moon; lamps gold |
   | rain | grey teal | grey green | soft, no sun |
   | mist | cream | cream, pearl | milky |

5. **Shadows have colour** (blue-violet by day, teal at night). Nothing is black, nothing is grey.
6. **One accent.** Gold means home: lamps, windows, fire. Teal glow is only for star machines. Keep both rare.
   What is left of the star years (the ropeway, the wind-wheel, dishes and orbs on the roofs, the tea capsule, the radio) is daylight design: cream enamel, brass rims,
   round panes, stripes of red, orange, gold and teal. Its panes give a breath of teal at night and nothing more: none of it may look like a lamp to light. Never beside a temple, a stupa or a shrine.
7. **Leaves and grass are shapes**, not noise: clean clumps and layered cones; grass in soft tufts whose colour melts into the ground.

## Flat things

Everything flat on the glass (tablet, start, pause, loading, subtitles, hints, buttons) looks like a home computer from around 1980, as people then dreamed of the future.
No logo, picture or letter of a real maker.

- **Colours:** cream `#F6EDDA` for pages, `#FFFAF0` for cards, ink `#3A1228` for letters and rims (3 points wide), four stripes in red, orange, gold and teal as the only decoration.
- **The line** (`Stripes`) is the sign of the game and stays rare: under the big name (start, loading, pause), beside the name of a page, in the loading bar, and as the way on both maps. Not on cards, sliders or pop-ups: tried, and too much.
- **Start page and letters** are posters: few large shapes, the sun with the four colours round it, one house, nothing small. The letters lie on a clean page inside the same ring.
- **Gold `#FFC35C` means chosen**: the lit switch, the button under the pointer, the button whose page is open. The open app of the tablet lies on a white card. Only one thing in a row is gold.
- **Letters:** Righteous for names and headings, Mukta for everything one reads.
- **The name of a page** stands once, between fine lines at the top. Never say it a second time inside.
- **Pictures before words.** An icon is one filled shape in ink on a coloured tile.
- **Thumb first:** at least 100 units to touch, 30 to read. The same place for the same thing on every page.
- At night the tablet dims to a warm grey; it never outshines a lamp.
