"""Draws the layers of the title picture in art/ui/title/: our valley at dusk as a poster from yesterday's future, few and large shapes. scenes/title.tscn moves them,
shaders/title_sky.gdshader has the sky in the same measures (points of 2560 x 1440). The buttons cover the left third: what one should see stands right of x 1000.
Run: "$PY" tools/title.py, then import. Each layer begins at the row that is printed: `margin` in scenes/title.tscn, and tools/icon.py."""
import numpy as np
from PIL import Image, ImageDraw
W, H, S = 2560, 1440, 2; SUN = (1300, 668)
RED, ORANGE, GOLD, TEAL, INK = (.788, .231, .169), (.933, .478, .18), (.984, .749, .31), (.165, .58, .565), (.145, .05, .125)          # the four stripes of the tablet, and its ink
rng = np.random.default_rng(4); X = np.arange(-40, W + 41, 4.); X0 = np.arange(W * S) / S
def noise(x, y, seed):
    r = np.random.default_rng(seed).random((256, 256)); i, j = np.floor(x).astype(int), np.floor(y).astype(int); t, u = x - i, y - j; t, u = t * t * (3 - 2 * t), u * u * (3 - 2 * u); g = lambda a, b: r[(j + b) % 256, (i + a) % 256]
    return (g(0, 0) * (1 - t) + g(1, 0) * t) * (1 - u) + (g(0, 1) * (1 - t) + g(1, 1) * t) * u - .5
class Layer:
    def __init__(s): s.im = Image.new('RGBA', (W * S, H * S)); s.d = ImageDraw.Draw(s.im)
    def poly(s, p, c): s.d.polygon([(x * S, y * S) for x, y in p], fill=tuple(int(255 * v) for v in c))
    def line(s, p, c, w): s.d.line([(x * S, y * S) for x, y in p], fill=tuple(int(255 * v) for v in c), width=max(1, int(w * S)), joint='curve')
    def oval(s, x, y, a, b, c): s.d.ellipse([(x - a) * S, (y - b) * S, (x + a) * S, (y + b) * S], fill=tuple(int(255 * v) for v in c))
    def dome(s, x, y, r, c, a=180, b=360): s.d.pieslice([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], a, b, fill=tuple(int(255 * v) for v in c))
    def hill(s, y, c, rim=None):
        if rim: s.poly(list(zip(X, y)) + [(W + 40, H + 10), (-40, H + 10)], rim); y = y + 3.5
        s.poly(list(zip(X, y)) + [(W + 40, H + 10), (-40, H + 10)], c)
    def save(s, name, low=None, y0=0, y1=1, end=H):
        """low: the colour of the air that gathers at the foot of the layer, between heights y0 and y1"""
        a = np.asarray(s.im.resize((W, H), Image.LANCZOS)).astype(np.float32)
        if low is not None: t = np.clip((np.arange(H)[:, None] - y0) / (y1 - y0), 0, 1)[..., None]; a[..., :3] = a[..., :3] * (1 - t) + np.array(low) * 255 * t
        top = int(np.argmax(a[..., 3].any(1))) // 2 * 2; Image.fromarray(a[top:end].astype(np.uint8)).save(f'art/ui/title/{name}.png'); print(name, top, min(end, H) - top)
def pine(l, x, y, h, c):
    for i in range(4): t = i / 4; w = h * .21 * (1 - t * .78); b = y - h * (.10 + .66 * t); l.poly([(x - w, b), (x + w, b), (x, b - h * (.36 - .02 * i))], c)
    l.poly([(x - h * .022, y), (x + h * .022, y), (x + h * .022, y - h * .12), (x - h * .022, y - h * .12)], c)

# 1 the snow peaks round the sun: a side in the light and a side in the shade, no more. The fish tail is the highest
def peaks():
    l = Layer(); lit, shade = (1, .80, .60), (.60, .25, .39)
    for x, y, left, right, bend in ((2330, 640, 330, 300, 20), (300, 610, 340, 330, -20), (2010, 700, 260, 280, 14), (560, 720, 240, 250, -12), (840, 560, 380, 330, -26), (1690, 512, 260, 380, 18), (1590, 462, 430, 300, 24)):
        foot = 1010; n = 9; t = np.linspace(0, 1, n); ridge = [(x + bend * np.sin(v * 9 + x) * v * 1.6 + (right - left) * .1 * v, y + (foot - y) * v) for v in t]; edge = lambda side, seed: [(x + side * v + 10 * np.random.default_rng(seed + i).uniform(-1, 1) * (0 < i < n - 1), y + (foot - y) * v ** 1.06) for i, v in enumerate(t)]
        l.poly(edge(-left, int(x)) + ridge[::-1], lit if x > SUN[0] else shade); l.poly(edge(right, int(x) + 50) + ridge[::-1], shade if x > SUN[0] else lit)
    l.save('peaks', (.98, .55, .36), 640, 1120, 1010)
# 2 one ridge in the haze
def far():
    l = Layer(); l.hill(905 - 95 * np.exp(-((X - 620) / 330) ** 2) - 70 * np.exp(-((X - 1900) / 360) ** 2) + noise(X / 260, X * 0, 5) * 46, (.63, .20, .29)); l.save('far', (.86, .36, .29), 820, 1010, 1130)
# 3 the valley, and the river that carries the four stripes from the sun to you
def village():
    l = Layer(); l.hill(985 + noise(X / 300, X * 0, 8) * 22, (.46, .13, .26))
    t = np.linspace(0, 1, 240); x = 1300 + 150 * np.sin(t * 6.7) * (.2 + t) + 10 * t; y = 986 + 470 * t ** 1.25; w = 3 + 60 * t ** 1.5; dx, dy = np.gradient(x), np.gradient(y) * 1.9; n = np.hypot(dx, dy); nx, ny = dy / n, -dx / n * .5
    side = lambda k: list(zip(x + nx * w * k, y + ny * w * k)); band = lambda a, b, c: l.poly(side(a) + side(b)[::-1], c); band(-1.12, 1.12, INK)
    for i, c in enumerate((RED, ORANGE, GOLD, TEAL)): band(-1 + i * .5, -.5 + i * .5, c)
    l.hill(1000 - 120 * np.exp(-((X - 470) / 400) ** 2) + 460 / (1 + np.exp(-(X - 1075) / 68)), (.33, .085, .215), (.80, .30, .25)); l.save('village')
# 4 Tara Ghar on its shoulder, as it is in the game: stone, brick and plaster, porch, bay window, balcony and the glass dome. Dark but for one window
def seen(x, y, z, eye=np.array((29., 4.2, -27.)), at=np.array((6.6, 4.6, 3.5)), size=(1900, 950, 1450)):
    """metres (x along the front, y up, z to the back) to points of the picture"""
    f = (at - eye) / np.linalg.norm(at - eye); r = np.cross((0, 1, 0), f); r /= np.linalg.norm(r); d = np.array((x, y, z)) - eye; k = size[2] / (d @ f); return size[0] + (d @ r) * k, size[1] - (d @ np.cross(f, r)) * k
def house():
    l = Layer(); y = 1300 - 168 / (1 + np.exp(-(X - 1452) / 42)) - 50 / (1 + np.exp(-(X - 1900) / 110)) + 30 * np.exp(-((X - 1270) / 150) ** 2) - 30 * np.exp(-((X - 700) / 480) ** 2); g = lambda at: float(np.interp(at, X, y))
    for at, h in ((1478, 210), (2286, 262), (2370, 372), (2462, 290)): pine(l, at, g(at) + 10, h, (.25, .07, .19))
    def face(points, c, rim=3.): q = [seen(*v) for v in points]; l.poly(q, c); rim and l.line(q + q[:2], INK, rim)          # flat colour with the ink line of the cards
    front = lambda x0, y0, x1, y1, c, z=0., rim=3.: face([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], c, rim)
    right = lambda z0, y0, z1, y1, c, x=13., rim=3.: face([(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)], c, rim)
    stone, brick, cream, wood, tiles = (.74, .44, .40), (.89, .40, .25), (1, .88, .71), (.36, .10, .16), (.62, .17, .19); dim = lambda c: tuple(v * k for v, k in zip(c, (.62, .52, .66)))
    x, y1 = seen(10., 7.1, 5.6); r = 72                                                                 # the glass dome
    l.dome(x, y1, r + 3, INK); l.dome(x, y1, r, TEAL); l.dome(x, y1, r, (.42, .80, .74), 180, 250)
    for k in (-.55, 0, .55): t = np.linspace(0, np.pi / 2, 20); l.line(list(zip(x + k * r * np.cos(t), y1 - r * np.sin(t))), INK, 2.4)
    l.line([(x - r * .87, y1 - r * .5), (x + r * .87, y1 - r * .5)], INK, 2.4); l.line([(x, y1 - r), (x, y1 - r - 26)], INK, 4)
    s = [(x + (17 if k % 2 == 0 else 6) * np.sin(k * np.pi / 4), y1 - r - 36 - (17 if k % 2 == 0 else 6) * np.cos(k * np.pi / 4)) for k in range(8)]; l.line(s + s[:2], INK, 7); l.poly(s, GOLD)
    right(0, 0, 9, 3.2, dim(stone)); right(0, 3.2, 9, 6.3, dim(brick)); right(0, 6.3, 9, 7.2, dim(cream)); front(0, 0, 13, 3.2, stone); front(0, 3.2, 13, 6.3, brick); front(6.4, 6.3, 13, 7.2, cream)
    face([(0, 6.3, 0), (6.6, 6.3, 0), (6.6, 7.6, 0), (3.3, 10.5, 0), (0, 7.6, 0)], cream)
    for x0, h0, x1, h1 in ((1.3, 4.1, 2.5, 5.7), (9.7, 4.1, 11.1, 5.7), (1.3, 6.8, 2.3, 8.), (4.3, 6.8, 5.3, 8.), (2.85, 8.6, 3.75, 9.5)): front(x0, h0, x1, h1, wood)
    face([(8.1, 3.8, 0), (8.1, 5.9, 0), (8.1, 5.9, -.9), (8.1, 3.8, -.9)], dim(wood)); front(4., 3.8, 8.1, 5.9, wood, -.9)
    for k in (5.35, 6.75): l.line([seen(k, 3.8, -.9), seen(k, 5.9, -.9)], INK, 3)
    right(1., 3.5, 2.1, 5.7, dim(wood)); right(4., 4.1, 5., 5.6, dim(wood)); right(6.6, 4.1, 7.6, 5.6, dim(wood)); right(5.4, 1.1, 6.6, 2.4, dim(wood))
    face([(13, 3.3, .3), (14.2, 3.3, .3), (14.2, 4.3, .3), (13, 4.3, .3)], wood); right(.3, 3.3, 8.2, 4.3, dim(tiles), 14.2)          # the balcony
    face([(3.3, 10.9, -1), (3.3, 10.9, 9.6), (7.5, 7.1, 9.6), (7.5, 7.1, -1)], tiles)                               # the roof
    for k in (.33, .66): l.line([seen(3.3 + 4.2 * k, 10.9 - 3.8 * k, -1), seen(3.3 + 4.2 * k, 10.9 - 3.8 * k, 9.6)], dim(tiles), 3)
    face([(-.9, 6.75, -1), (-.9, 7.2, -1), (3.3, 10.95, -1), (7.5, 7.2, -1), (7.5, 6.75, -1), (3.3, 10.4, -1)], INK, 0)
    right(5., 8.9, 5.9, 11.6, dim(brick), 5.5); face([(4.6, 9.8, 5), (5.5, 9.0, 5), (5.5, 11.6, 5), (4.6, 11.6, 5)], brick); face([(4.4, 11.6, 4.8), (5.7, 11.6, 4.8), (5.7, 11.95, 4.8), (4.4, 11.95, 4.8)], INK)
    front(0, .5, 10.6, 3., dim(stone), 0, 0); front(5.6, .5, 7., 2.7, INK, 0, 0); front(1.5, .9, 3.9, 2.6, GOLD); l.line([seen(2.7, .9, 0), seen(2.7, 2.6, 0)], INK, 3); l.line([seen(1.5, 1.75, 0), seen(3.9, 1.75, 0)], INK, 3)          # under the porch, with the one light
    face([(10.6, 0, -2.6), (10.6, 0, 0), (10.6, .5, 0), (10.6, .5, -2.6)], dim(stone)); front(-.2, -.4, 10.6, .5, stone, -2.6)
    for k in (.1, 4.4, 7.4, 10.3): front(k, .5, k + .28, 2.6, wood, -2.4, 2.)
    face([(11., 2.4, -2.9), (11., 3.75, 0), (11., 3.4, 0)], INK, 0); face([(-.6, 2.4, -2.9), (11., 2.4, -2.9), (11., 3.75, 0), (-.6, 3.75, 0)], tiles)
    for k in (.36, .7): l.line([seen(-.6, 2.4 + 1.35 * k, -2.9 + 2.9 * k), seen(11., 2.4 + 1.35 * k, -2.9 + 2.9 * k)], dim(tiles), 3)
    l.hill(y, INK, (.55, .17, .22)); l.save('house')
if __name__ == '__main__':
    for one in (peaks, far, village, house): one()
