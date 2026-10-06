"""Draws the layers of the title picture in art/ui/title/: our valley at dusk as cut paper. scenes/title.tscn moves them."""
import numpy as np
from PIL import Image, ImageDraw
W, H, S = 2560, 1440, 2; rng = np.random.default_rng(11)
def noise(x, f, seed):
    r = np.random.default_rng(seed).random(4096); u = x * f; i = np.floor(u).astype(int); t = u - i; t = t * t * (3 - 2 * t); return r[i % 4096] * (1 - t) + r[(i + 1) % 4096] * t - .5
class Layer:
    def __init__(s): s.im = Image.new('RGBA', (W * S, H * S)); s.d = ImageDraw.Draw(s.im)
    def poly(s, p, c): s.d.polygon([(x * S, y * S) for x, y in p], fill=tuple(int(255 * v) for v in c))
    def line(s, p, c, w): s.d.line([(x * S, y * S) for x, y in p], fill=tuple(int(255 * v) for v in c), width=max(1, int(w * S)), joint='curve')
    def oval(s, x, y, a, b, c): s.d.ellipse([(x - a) * S, (y - b) * S, (x + a) * S, (y + b) * S], fill=tuple(int(255 * v) for v in c))
    def save(s, name, low=None, y0=0, y1=1):
        """low: the colour of the air that gathers at the foot of the layer, between heights y0 and y1"""
        a = np.asarray(s.im.resize((W, H), Image.LANCZOS)).astype(np.float32)
        if low is not None: t = np.clip((np.arange(H)[:, None] - y0) / (y1 - y0), 0, 1) ** 1.5 * .8; a[..., :3] = a[..., :3] * (1 - t[..., None]) + np.array(low) * 255 * t[..., None]
        box = Image.fromarray(a.astype(np.uint8)); box.save(f'art/ui/title/{name}.png')
X = np.arange(-40, W + 41, 4.)
def hill(l, y, c): l.poly(list(zip(X, y)) + [(W + 40, H + 10), (-40, H + 10)], c)
def pine(l, x, y, h, c, lean=0):
    n = max(5, int(h / 26)); w = h * .19; l.poly([(x - h * .012, y), (x + h * .012, y), (x + lean, y - h)], c)
    for i in range(n):
        t = i / n; top = y - h * (.10 + .9 * t) - h * .16; bot = y - h * (.10 + .9 * t); k = w * (1 - t) ** .85 + h * .012; j = rng.uniform(.82, 1.12, 2); cx = x + lean * t
        l.poly([(cx, max(top, y - h)), (cx + k * j[0], bot + h * .018), (cx + k * .45, bot - h * .012), (cx, bot + h * .012), (cx - k * .45, bot - h * .012), (cx - k * j[1], bot + h * .018)], c)
def tree(l, x, y, r, c):
    l.poly([(x - r * .07, y), (x + r * .07, y), (x + r * .03, y - r), (x - r * .03, y - r)], c)
    for a, b, k in ((0, 1.5, .62), (-.55, 1.15, .48), (.55, 1.2, .5), (-.2, 1.9, .42), (.3, 1.85, .4)): l.oval(x + a * r, y - b * r, k * r, k * r * .86, c)
# 1 the white peaks: a sunlit side and a shaded side
l = Layer(); lit, shade = (1, .74, .56), (.80, .44, .50); P = [(-120, 900), (90, 640), (240, 735), (430, 560), (560, 700), (690, 610), (860, 760), (1050, 520), (1120, 590), (1190, 505), (1400, 760), (1560, 650), (1730, 745), (1950, 570), (2130, 700), (2330, 600), (2700, 900)]
l.poly(P + [(2700, 1100), (-120, 1100)], shade)
for i in range(1, len(P) - 1):
    (x, y), (x0, y0), (x1, y1) = P[i], P[i - 1], P[i + 1]
    if y < y0 and y < y1:                                                                       # each summit catches the sun on its left
        q = [(x, y)]; n = 7
        for k in range(1, n + 1): t = k / n; q.append((x + (rng.uniform(-.1, .30) if k < n else .25) * (x1 - x) * t * .8, y + (y1 - y + 110) * t))
        l.poly(q + [(x0 + (x - x0) * .1, y0 + 150), (x0, y0)], lit)
        for m in range(3): t = rng.uniform(.25, .7); a = x + (x1 - x) * t; b = y + (y1 - y) * t; l.poly([(a, b), (a + 26, b + 34), (a - 34, b + 120), (a - 16, b + 40)], (.90, .56, .53))
l.save('peaks', (.99, .70, .50), 640, 950)
# 2, 3 the far forest ridges
for name, base, amp, c, low, trees, seed in (('far', 850, 150, (.70, .33, .43), (.96, .56, .44), 0, 5), ('middle', 930, 170, (.50, .21, .38), (.84, .40, .42), 260, 9)):
    l = Layer(); y = base + noise(X, 1 / 520, seed) * amp * 2 + noise(X, 1 / 170, seed + 1) * amp * .5 + noise(X, 1 / 40, seed + 2) * amp * .09; hill(l, y, c)
    for _ in range(trees): x = rng.uniform(0, W); pine(l, x, np.interp(x, X, y) + 8, rng.uniform(26, 62), c)
    l.save(name, low, base - 60, base + 330)
# 4 the village side: terraces, homes, a pagoda, a stupa, and the river below
l = Layer(); c = (.33, .13, .30); y = 1010 + 210 / (1 + np.exp(-(X - 900) / 170)) - 130 * np.exp(-((X - 330) / 300) ** 2) + 420 / (1 + np.exp(-(X - 1190) / 75)) + noise(X, 1 / 210, 21) * 40; g = lambda x: float(np.interp(x, X, y))
river = lambda dx: [(1190 + 190 * np.sin(t * 5.2 + .4) * t + dx * (4 + 58 * t ** 1.5) + 190 * t, 1130 + 330 * t) for t in np.linspace(0, 1, 60)]
l.poly([(x, v) for x, v in zip(X, 1118 + noise(X, 1 / 260, 33) * 34 + 16 * np.sin(X / 210))] + [(W + 40, H), (-40, H)], (.42, .18, .34)); l.poly(river(-1) + river(1)[::-1], (1, .72, .48)); l.poly([(a + 6, b) for a, b in river(-.5)] + [(a + 6, b) for a, b in river(.1)][::-1], (1, .88, .68)); hill(l, y, c)
for k in range(13):                                                                              # terrace edges follow the hill
    yy = y + 26 + k * 25 + noise(X, 1 / 130, 40 + k) * 16; a, b = 40 + k * 20 + rng.uniform(-50, 50), 930 + k * 12 + rng.uniform(-140, 40); m = (X > a) & (X < min(b, 1040)); l.line(list(zip(X[m], yy[m])), (.47, .20, .36), 5); l.line(list(zip(X[m], yy[m] + 5)), (.27, .10, .27), 4)
def home(l, x, y, s, c, roof, win=None):
    l.poly([(x - 1.5 * s, y), (x + 1.5 * s, y), (x + 1.5 * s, y - 1.7 * s), (x - 1.5 * s, y - 1.7 * s)], c); l.poly([(x - 2.0 * s, y - 1.5 * s), (x + 2.0 * s, y - 1.5 * s), (x + 1.25 * s, y - 2.75 * s), (x - 1.25 * s, y - 2.75 * s)], roof)
    for a in (-.9, 0, .9): l.poly([(x + (a - .2) * s, y - .95 * s), (x + (a + .2) * s, y - .95 * s), (x + (a + .2) * s, y - 1.4 * s), (x + (a - .2) * s, y - 1.4 * s)], win or roof)
for x, dy, s in ((150, 60, 25), (300, 8, 23), (470, 95, 28), (600, 20, 22), (735, 120, 27), (880, 50, 21), (240, 190, 32), (640, 215, 31)): tree(l, x + 2.7 * s, g(x) + dy + 4, s * .85, (.24, .09, .25)); home(l, x, g(x) + dy, s, (.45, .19, .35), (.23, .085, .24))
px, py = 415, g(415) + 6                                                                         # pagoda with two roofs, stupa on the shoulder
for z, a, b in ((0, 46, 66), (74, 30, 46)): l.poly([(px - a * .62, py - z), (px + a * .62, py - z), (px + a * .62, py - z - 46), (px - a * .62, py - z - 46)], (.45, .19, .35)); l.poly([(px - a * 1.35, py - z - 38), (px + a * 1.35, py - z - 38), (px + a * .5, py - z - 76), (px - a * .5, py - z - 76)], (.23, .085, .24))
l.poly([(px - 4, py - 145), (px + 4, py - 145), (px, py - 185)], (1, .76, .40)); sx, sy = 60, g(60) + 8; l.poly([(sx - 70, sy), (sx + 70, sy), (sx + 60, sy - 18), (sx - 60, sy - 18)], (.52, .24, .38)); l.d.pieslice([(sx - 50) * S, (sy - 66) * S, (sx + 50) * S, (sy + 34) * S], 180, 360, fill=(224, 150, 140, 255)); l.poly([(sx - 13, sy - 64), (sx + 13, sy - 64), (sx + 13, sy - 84), (sx - 13, sy - 84)], (1, .74, .46)); l.poly([(sx - 13, sy - 84), (sx + 13, sy - 84), (sx, sy - 136)], (.86, .50, .36))
l.save('village', (.62, .27, .38), 1150, 1700)
# 5 Tara Ghar on its forest shoulder
l = Layer(); c = (.165, .068, .175); y = 1350 - 260 / (1 + np.exp(-(X - 1540) / 110)) + noise(X, 1 / 150, 61) * 22 + np.clip(X - 2150, 0, 400) * -.12; hill(l, y, c); g = lambda x: float(np.interp(x, X, y))
for x in list(rng.uniform(2230, 2560, 15)) + list(rng.uniform(1500, 1640, 5)): pine(l, x, g(x) + 12, rng.uniform(150, 330), (.215, .09, .21))
m = 27.; ox, oy = 1760, 1096; q = lambda a, z: (ox + a * m, oy - z * m); wall, brick, roof, dark, gold = (.40, .17, .29), (.47, .185, .27), (.20, .075, .19), (.125, .05, .15), (1, .80, .42)
box = lambda a, z, b, t, c: l.poly([q(a, z), q(b, z), q(b, t), q(a, t)], c)
box(-.4, -.8, 13.4, .5, (.25, .10, .22)); box(0, .4, 13, 3.4, wall); box(0, 3.3, 13, 6.3, brick); box(0, 6.2, 7, 8.3, (.56, .27, .35)); l.poly([q(0, 8.2), q(7, 8.2), q(3.5, 10.7)], (.56, .27, .35))
for a in np.arange(.2, 13, .9): box(a, 6.05, a + .35, 6.35, dark)
box(-.2, 3.2, 13.2, 3.5, dark); box(7, 6.2, 13.2, 6.5, dark); box(7.1, 6.5, 13.1, 7.15, (.33, .135, .26))
l.d.pieslice([*(v * S for v in q(8.7, 9.7)), *(v * S for v in q(12.3, 6.1))], 180, 360, fill=(122, 126, 136, 255))                                    # glass dome on the roof garden
for a in (-1.8, -.9, 0, .9, 1.8): l.line([q(10.5 + a, 7.9), q(10.5 + a * .55, 9.2), q(10.5, 9.72)], dark, 2.2)
l.line([q(8.7, 7.9), q(12.3, 7.9)], dark, 4); l.poly([q(-1.25, 7.25), q(-1.05, 7.75), q(3.5, 11.35), q(8.05, 7.75), q(8.25, 7.25), q(3.5, 10.65)], roof); l.oval(*q(3.5, 11.4), 6, 9, roof)
l.poly([q(-1.3, 2.7), q(14.3, 2.7), q(13.6, 3.75), q(-.6, 3.75)], roof)
for a in (.2, 3.1, 6, 8.9, 11.8): box(a, .4, a + .22, 2.8, dark)
def window(a, z, b, t, c=dark): box(a - .22, z - .2, b + .22, t + .22, dark); box(a, z, b, t, c); [l.line([q(a + (b - a) * k / 3, z), q(a + (b - a) * k / 3, t)], dark, 2.4) for k in (1, 2)]; l.line([q(a, (z + t) / 2), q(b, (z + t) / 2)], dark, 2.4)
window(5.0, 4.0, 8.0, 5.6); window(1.5, 4.1, 2.6, 5.4); window(10.4, 4.1, 11.5, 5.4); window(1.2, 6.9, 2.1, 7.9); window(4.9, 6.9, 5.8, 7.9); window(3.05, 8.6, 3.95, 9.4); window(1.5, 1.0, 2.7, 2.2, gold); box(6.0, .4, 7.4, 2.6, dark)
box(6.55, 8.0, 7.15, 10.7, wall); box(6.4, 10.6, 7.3, 10.95, dark)
for a, r in ((-1.6, 38), (14.6, 46), (16.2, 60)): tree(l, *q(a, -.9), r, c)
for x in (1480, 1555, 1690): pine(l, x, g(x) + 10, rng.uniform(190, 300), c)
l.save('house')
# 6 close to us: pines, grass, prayer flags
l = Layer(); c = (.075, .03, .095); y = 1392 + noise(X, 1 / 190, 71) * 46 - 70 * np.exp(-((X - 2500) / 330) ** 2) - 44 * np.exp(-((X + 40) / 300) ** 2); hill(l, y, c); g = lambda x: float(np.interp(x, X, y))
for x, h in ((2475, 1130), (2590, 900), (2360, 560), (-15, 760)): pine(l, x, g(max(0, min(W, x))) + 20, h, c, rng.uniform(-10, 10))
for x in rng.uniform(0, W, 900): k = rng.uniform(16, 52); b = rng.uniform(-14, 14); l.poly([(x - 3, g(x) + 8), (x + 3, g(x) + 8), (x + b, g(x) - k)], c)
flags = [(.20, .32, .52), (.86, .80, .74), (.72, .20, .22), (.24, .42, .32), (.90, .62, .22)]; t = np.linspace(0, 1, 30); fx = 1580 + t * 890; fy = 60 + t * 250 + 210 * t * (1 - t) * 2.1 - 60; l.line(list(zip(fx, fy)), c, 2.5)
for i in range(29): x0, y0, x1, y1 = fx[i] + 3, fy[i], fx[i + 1] - 3, fy[i + 1]; s = rng.uniform(-7, 9); l.poly([(x0, y0), (x1, y1), (x1 + s, y1 + 37), (x0 + s * .8, y0 + 35)], np.array(flags[i % 5]) * .86)
l.save('front')
# Kitler, sitting on the ridge, looking over the valley; the tail is its own picture so it can move
def small(name, w, h, draw):
    im = Image.new('RGBA', (w * 4, h * 4)); d = ImageDraw.Draw(im); draw(d, lambda *p: [v * 4 for v in p]); im.resize((w, h), Image.LANCZOS).save(f'art/ui/title/{name}.png')
def cat(d, k):
    b = (22, 12, 26, 255); w = (236, 214, 200, 255); d.ellipse(k(14, 40, 58, 98), fill=b); d.ellipse(k(14, 60, 66, 100), fill=b); d.ellipse(k(14, 34, 44, 74), fill=b); d.ellipse(k(6, 12, 44, 46), fill=b)
    d.polygon(k(9, 24, 10, 1, 24, 14), fill=b); d.polygon(k(26, 13, 39, 1, 42, 24), fill=b); d.ellipse(k(13, 46, 27, 78), fill=w); d.ellipse(k(8, 29, 25, 43), fill=w); d.polygon(k(11, 34, 22, 34, 24, 39, 17, 36.5, 9, 39), fill=b); d.ellipse(k(14, 31, 18, 34), fill=(190, 110, 110, 255)); d.ellipse(k(11, 22, 16, 28), fill=(255, 205, 96, 255)); d.ellipse(k(23, 22, 28, 28), fill=(255, 205, 96, 255)); d.rectangle(k(13, 22, 14.4, 28), fill=b); d.rectangle(k(25, 22, 26.4, 28), fill=b); d.ellipse(k(12, 90, 30, 100), fill=w)
small('cat', 70, 101, cat)
def tail(d, k): t = np.linspace(0, 1, 40); [d.ellipse(k(10 + 16 * np.sin(a * 3.6) - (6.5 - 2 * a), 8 + 72 * a - (6.5 - 2 * a), 10 + 16 * np.sin(a * 3.6) + (6.5 - 2 * a), 8 + 72 * a + (6.5 - 2 * a)), fill=(22, 12, 26, 255)) for a in t]
small('tail', 40, 92, tail)
def lamp(d, k): d.pieslice(k(4, -8, 60, 40), 0, 180, fill=(150, 66, 40, 255)); d.ellipse(k(4, 11, 60, 21), fill=(94, 38, 30, 255)); d.polygon(k(50, 13, 66, 9, 58, 24), fill=(150, 66, 40, 255)); d.ellipse(k(20, 35, 44, 42), fill=(110, 46, 32, 255))
small('lamp', 70, 44, lamp)
def flame(d, k): t = np.linspace(0, np.pi * 2, 60); f = lambda s, c, dy: d.polygon([v * 4 for a in t for v in (20 + s * 12 * np.sin(a) * (1 - .55 * (np.cos(a) * .5 + .5)), 34 - dy - s * 22 * np.cos(a))], fill=c); f(1.25, (255, 150, 50, 255), 0); f(.85, (255, 206, 96, 255), -6); f(.45, (255, 246, 210, 255), -12)
small('flame', 40, 68, flame)
# all together, to look at
if __name__ == '__main__':
    t = np.linspace(0, 1, H)[:, None]; stops = [0, .30, .48, .60, .68]; cols = np.array([(.17, .10, .27), (.46, .17, .37), (.86, .36, .38), (.99, .62, .40), (1, .82, .52)]); sky = np.stack([np.interp(t[:, 0], stops, cols[:, i]) for i in range(3)], 1)[:, None].repeat(W, 1); im = Image.fromarray((sky * 255).astype(np.uint8)).convert('RGBA')
    for n in ('peaks', 'far', 'middle', 'village', 'house', 'front'): p = Image.open(f'art/ui/title/{n}.png'); im.alpha_composite(p)
    c = Image.open('art/ui/title/cat.png'); im.alpha_composite(c, (1760 + int(2.15 * m), 1096 - int(10.35 * m) - 88)); im.convert('RGB').resize((1600, 900), Image.LANCZOS).save('build/shots/title.png')
