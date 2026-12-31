"""The icon of the game: the star house of our own title picture before the sun with its four colours. Run after tools/title.py: "$PY" tools/icon.py"""
import sys; sys.path.insert(0, 'tools')
import numpy as np
from PIL import Image, ImageDraw
from title import RED, ORANGE, GOLD, TEAL, INK
S = 1024          # phones show only a round piece from the middle, two thirds as wide: everything that matters is inside it
FROM = (1270, 262, 1220)          # the piece of the title picture: left, top, side
ink = lambda c: tuple(round(255 * v) for v in c) + (255,)
t = np.linspace(0, 1, S * 2)[:, None]; whole = Image.fromarray(np.repeat((((1 - t) * (.20, .06, .20) + t * (.62, .17, .27)) * 255).astype(np.uint8)[:, None], S * 2, 1)).convert('RGBA'); d = ImageDraw.Draw(whole)
for r, c in ((760, TEAL), (650, RED), (540, ORANGE), (430, GOLD), (320, (1, .95, .80))): d.ellipse([S - r, S - 110 - r, S + r, S - 110 + r], fill=ink(c))
house = Image.open('art/ui/title/house.png').convert('RGBA'); top = 1440 - house.height; left, up, side = FROM
piece = house.crop((left, up - top, left + side, up - top + side)).resize((S * 2, S * 2), Image.LANCZOS); whole.alpha_composite(piece)
d.rectangle([0, (1440 - up - 2) * 2 * S // side, 2 * S, 2 * S], fill=ink(INK)); whole = whole.resize((S, S), Image.LANCZOS)
whole.convert('RGB').resize((432, 432), Image.LANCZOS).save('art/ui/icon_phone.png')
near = whole.crop((132, 132, 892, 892)).resize((S, S), Image.LANCZOS)
mask = Image.new('L', (S, S)); ImageDraw.Draw(mask).rounded_rectangle((0, 0, S - 1, S - 1), 220, fill=255); near.putalpha(mask)
near.resize((256, 256), Image.LANCZOS).save('art/ui/icon.png')
