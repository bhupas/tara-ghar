"""Homes of the village: two storeys on a stone base, the front (+z) with a veranda. Real sizes, details as geometry only close up."""
from village_kit import *
UP = [('plaster', WHITE), ('stone', STONE), ('plaster', OCHRE), ('brick', BRICK)]; LOW = [('plaster', CLAY), ('stone', (.25, .23, .20)), ('plaster', WHITE), ('stone', STONE)]
SHUTTER = [(.05, .16, .20), WOOD, (.045, .15, .09), WOOD]                  # painted shutters: blue-green, bare, green, carved
W = np.array(WOOD)

def pane(m, w, h, lived):
    """the glass of a window: red says when it lights and goes out, green how bright, blue 1 = nobody lives here"""
    m.quads('window', [[[0, 0, 0], [w, 0, 0], [w, h, 0], [0, h, 0]]], (G.random(), G.uniform(.35, 1), 0. if lived else 1.))
def window(m, d, a, b, w=.8, h=1., style=0, lived=True, shut=False, far=None):
    """m: frame, d: fine detail. The pen is already on the wall, x along, z out."""
    with m.pen(a, b, .03): pane(m, w, h, lived and not shut)
    if far:
        with far.pen(a, b, .05): pane(far, w, h, lived and not shut)
    c = W * 1.6; m.boxes('wood', [[a - .12, b - .10, 0], [a - .12, b + h, 0], [a - .11, b, 0], [a + w, b, 0]], [[a + w + .12, b, .14], [a + w + .12, b + h + .12, .13], [a, b + h, .12], [a + w + .11, b + h, .12]], vary(c, 4, .1), 'B')
    if style == 3 or shut:
        if shut:
            m.boxes('wood', [[a, b, .03], [a + w / 2 + .01, b, .03]], [[a + w / 2 - .01, b + h, .075], [a + w, b + h, .075]], vary(np.array((.12, .10, .08)), 2), 'B')
            for y in (.25, .62): m.box('wood', (a - .2, b + h * y - .06, .10), (a + w + .2, b + h * y + .06, .135), np.array((.17, .14, .11)) * G.uniform(.8, 1.2), skip='B')
            return
        m.box('wood', (a - .34, b + h + .12, 0), (a + w + .34, b + h + .2, .26), c, skip='B'); m.box('wood', (a - .28, b - .19, 0), (a + w + .28, b - .10, .22), c, skip='B')          # carved lintel and sill, wider than the window
        k = np.arange(a - .3, a + w + .26, .11); d.boxes('wood', np.stack([k, 0 * k + b + h + .06, 0 * k + .19], 1), np.stack([k + .06, 0 * k + b + h + .12, 0 * k + .25], 1), W * 2.2, 'BU')
        for q in np.arange(-h + .1, w, .13):                                                                                                        # lattice
            for f in (0, 1):
                x0, x1 = max(0, q), min(w, q + h)
                if x1 - x0 < .04: continue
                y0, y1 = x0 - q, x1 - q; y0, y1 = (h - y0, h - y1) if f else (y0, y1); o = .02 if x1 > x0 else 0; g = .018 * 1.4
                d.quads('wood', [[[a + x0, b + y0 - g, .085], [a + x1, b + y1 - g, .085], [a + x1, b + y1 + g, .085], [a + x0, b + y0 + g, .085]]], W * 1.9)
    else:
        d.boxes('wood', [[a + w / 2 - .02, b, .03], [a, b + h * .62, .03]], [[a + w / 2 + .02, b + h, .07], [a + w, b + h * .62 + .035, .07]], c, 'B')
        for s in (0, 1):                                                                                                                            # open shutters, not all the same
            ang = G.uniform(.15, .8)
            with m.pen(a - .06 + s * (w + .12), b, .12, yaw=(-ang if s else ang + math.pi)): x = 1 if s else -1; m.box('wood', (0, 0, -.02), (w * .5, h, .02), np.array(SHUTTER[style]) * G.uniform(.8, 1.2)); d.boxes('wood', [[.03, .06, -.035], [.03, h - .14, -.035]], [[w * .5 - .03, .14, .035], [w * .5 - .03, h - .06, .035]], np.array(SHUTTER[style]) * .7)
def door(m, d, a, w=1., h=1.85, c=WOOD, shut=True):
    c = np.array(c); m.box('wood', (a - .14, 0, 0), (a, h, .16), W * 1.7, skip='B'); m.box('wood', (a + w, 0, 0), (a + w + .14, h, .16), W * 1.7, skip='B'); m.box('wood', (a - .32, h, 0), (a + w + .32, h + .16, .2), W * 1.8, skip='B'); m.box('wood', (a - .14, 0, 0), (a + w + .14, .1, .2), W * 1.3, skip='B')
    m.boxes('wood', [[a, .1, .02], [a + w / 2 + .01, .1, .02]], [[a + w / 2 - .01, h, .07], [a + w, h, .07]], vary(c * 1.3, 2), 'B'); k = np.arange(.35, h - .1, .45)
    for s in (0, .5): d.boxes('wood', np.stack([0 * k + a + s * w + .06, k, 0 * k + .07], 1), np.stack([0 * k + a + s * w + w / 2 - .06, k + .33, 0 * k + .095], 1), c * 1.7, 'B')
    for s in (-1, 1): d.ball('brass', (a + w / 2 + s * .08, 1., .1), .035, BRASS, 6, 3)
def maize(d, x0, x1, y, z, gap=.13):
    """cobs tied by their husks along a pole, two rows"""
    d.beam('wood', (x0, y, z), (x1, y, z), .04, W * 1.5)
    for x in np.arange(x0 + .1, x1 - .05, gap):
        for r in range(2):
            p = np.array([x + G.normal(0, .02), y - .05 - r * .2, z + G.normal(0, .03)]); d.beam('paint', p, p + [G.normal(0, .015), -.21, 0], .075, vary((.68, .36, .04), 1, .16)[0], sides=5, w2=.5, caps=False); d.beam('cloth', p + [0, .05, 0], p + [0, -.04, 0], .035, (.55, .47, .28), sides=4, w2=2.2, caps=False)
def firewood(m, x, z, w=1.5, h=.95, d=.5):
    """a neat stack; the cut ends show"""
    for y in np.arange(.055, h, .1):
        for a in np.arange(.05, w, .105): r = G.uniform(.075, .11); q = G.normal(0, .012, 2); m.beam('wood', (x + a + q[0], y + q[1], z - d / 2 + G.normal(0, .03)), (x + a + q[0], y + q[1], z + d / 2 + G.normal(0, .03)), r, vary((.24, .16, .095), 1, .22)[0], sides=5)
def pot(m, x, y, z, r=.2, c=BRASS, mat='brass'): 
    with m.pen(x, y, z): m.lathe(mat, [(0, 0), (.62 * r, 0), (r, .55 * r), (r * .92, 1.05 * r), (r * .45, 1.45 * r), (r * .42, 1.7 * r), (r * .62, 1.85 * r), (r * .5, 1.8 * r), (0, 1.5 * r)], c, 10)
def marigold(m, x, y, z, k=1.):
    with m.pen(x, y, z, k=k):
        m.lathe('plaster', [(0, 0), (.13, 0), (.18, .24), (.2, .26), (.17, .27), (0, .24)], (.42, .17, .08), 9); a = G.random(26) * 6.28; r = G.random(26) ** .5 * .22; p = np.stack([np.cos(a) * r, .36 + G.uniform(-.06, .12, 26), np.sin(a) * r], 1); m.leaves(p, .09, (.07, .14, .03))
        a = G.random(9) * 6.28; r = G.random(9) ** .5 * .2
        for i in range(9): m.ball('paint', (math.cos(a[i]) * r[i], .47 + G.normal(0, .04), math.sin(a[i]) * r[i]), (.055, .035, .055), vary((.80, .30, .02) if i % 3 else (.82, .50, .03), 1, .1)[0], 6, 3)
def ladder(m, p, q, w=.4):
    p, q = np.array(p, float), np.array(q, float); s = np.cross(q - p, [0, 1, 0]); s = s / np.linalg.norm(s) * w / 2
    for k in (-1, 1): m.beam('wood', p + s * k, q + s * k, .06, BAMBOO, sides=5)
    for t in np.linspace(.08, .95, int(np.linalg.norm(q - p) / .33)): m.beam('wood', p + (q - p) * t - s * 1.15, p + (q - p) * t + s * 1.15, .04, BAMBOO, sides=5, caps=False)
def gable(m, mat, x, d, y, rise, c, out):
    """the triangle under the roof; out = +1 right side, -1 left"""
    n = 5
    for i in range(n):
        a, b = -d / 2 + d * i / n, -d / 2 + d * (i + 1) / n; f = lambda z: y + rise * (1 - abs(z) / (d / 2)); z = [a, b] if out < 0 else [b, a]
        for lo, hi in ((a, b),) if (a < 0) == (b <= 0) else ((a, 0.), (0., b)): z = (lo, hi) if out < 0 else (hi, lo); m.quads(mat, [[[x, y, z[0]], [x, y, z[1]], [x, f(z[1]), z[1]], [x, f(z[0]), z[0]]]], c)
def roof(m, mat, c, w, d, y, rise, o=.72, side=.6, missing=0., moss=0., thatch=False, z=0.):
    s = rise / (d / 2); X = w / 2 + side; e = y - o * s; Z = d / 2 + o
    for k in (1, -1):
        A, B = np.array([-X * k, e, z + Z * k]), np.array([X * k, e, z + Z * k]); C, D = np.array([-X * k, y + rise, z]), np.array([X * k, y + rise, z])
        if thatch:
            n = np.array([0, d / 2, rise * k * 1.]) / math.hypot(d / 2, rise); n = np.array([0, abs(n[1]), k * abs(rise / math.hypot(d / 2, rise))]); L = 7
            for i in range(L):                                              # thick straw in steps, with a combed edge
                a, b = i / L, min(1, (i + 1.5) / L); t = .16; p, q, u, v = A + (C - A) * a + n * t, B + (D - B) * a + n * t, B + (D - B) * b + n * .06, A + (C - A) * b + n * .06; N = int(X * 5); j = np.linspace(0, 1, N + 1)[:, None]; P = p + (q - p) * j + np.stack([0 * j[:, 0], G.normal(0, .035, N + 1), G.normal(0, .03, N + 1)], 1); Q = v + (u - v) * j; kc = vary(c, N, .13)
                m.quads('cloth', np.stack([P[:-1], P[1:], Q[1:], Q[:-1]], 1), kc); m.quads('cloth', np.stack([P[:-1] - n * .17, P[1:] - n * .17, P[1:], P[:-1]], 1), kc * .62)
            m.face('wood', B, A - B, D - B, W * .8, .9)
        else: m.tiles(mat, A, B, C, D, c, missing=missing, moss=moss)
    if thatch: m.beam('cloth', (-X, y + rise + .12, z), (X, y + rise + .12, z), .34, np.array(c) * .8, sides=7); [m.beam('wood', (x, y + rise + .3, z - .02), (x + .25, y + rise - .3, z + .75 * k), .045, BAMBOO) for x in np.arange(-X + .4, X - .3, 1.3) for k in (1, -1)]
    else:
        for x in np.arange(-X, X - .1, .5): m.box(mat, (x, y + rise - .03 + G.normal(0, .008), z - .16), (x + .47, y + rise + .09, z + .16), vary(np.array(c) * .85, 1, .12)[0], skip='D')
    for k in (1, -1):                                                       # purlins, barge boards
        for x in (-X, X): m.beam('wood', (x, e - .08, z + Z * k), (x, y + rise - .08, z), .05, W * 1.3, h=.16)
def farroof(f, c, w, d, y, rise, o=.72, side=.6, z=0.):
    s = rise / (d / 2); X = w / 2 + side; e = y - o * s; Z = d / 2 + o
    for k in (1, -1): f.quads('paint', [[[-X * k, e, z + Z * k], [X * k, e, z + Z * k], [X * k, y + rise + .08, z], [-X * k, y + rise + .08, z]]], np.array(c)); f.quads('paint', [[[X * k, e, z + Z * k], [-X * k, e, z + Z * k], [-X * k, y + rise, z], [X * k, y + rise, z]]], W)

def home(name, style, floors=2, w=8.4, d=5.2, front='veranda', wing=0, empty=False, seed=1, thatch=False, moss=.12):
    global G; import village_kit as kit; G = kit.G = np.random.default_rng(seed); m, n, f = M('House_to130'), M('Detail_to45_noshadow'), M('Far_from130_noshadow'); by = .4; H = [2.35, 2.25][:floors]; h = sum(H); rise = 1.55 if not thatch else 1.9; lived = not empty
    rc, rm = (STRAW, 'cloth') if thatch else (TILE, 'tile') if style == 3 else (SLATE, 'slate'); (um, uc), (lm, lc) = UP[style], LOW[style]; F = d / 2 + (1.8 if front != 'plain' else .5)
    if empty: uc, lc = np.array(uc) * .72, np.array(lc) * .75; moss = .35
    # base with steps
    m.box('stone', (-w / 2 - .7, -2.2, -d / 2 - .45), (w / 2 + .7, by - .06, F), stain((.29, .27, .24), -.3, .7), 1.1, 'D'); m.box('earth' if not empty else 'stone', (-w / 2 - .74, by - .07, -d / 2 - .49), (w / 2 + .74, by, F + .04), (.33, .17, .095) if style != 1 else (.30, .24, .18), .9, 'D'); m.box('stone', (-.95, -.3, F), (.95, by - .18, F + .45), (.30, .28, .25), 1., 'DB')
    m.slab('stone', (0, .02, F + .95), 1., .42, .3, (.27, .25, .23)); f.box('paint', (-w / 2 - .7, -2.2, -d / 2 - .45), (w / 2 + .7, by, F), (.25, .22, .18), skip='D')
    y = by; walls = [(-w / 2, d / 2, 0., w), (w / 2, d / 2, math.pi / 2, d), (w / 2, -d / 2, math.pi, w), (-w / 2, -d / 2, -math.pi / 2, d)]
    for x, z, yaw, L in walls:
        fr = yaw == 0; side = abs(abs(yaw) - math.pi / 2) < .1
        with m.pen(x, by, z, yaw), n.pen(x, by, z, yaw), f.pen(x, by, z, yaw):
            split = 1.05 if style in (0, 2) else H[0]                       # the coloured band at the bottom, or the change from stone to brick
            cu, cl = stain(uc, -.1, .5, k=.0), stain(lc, 0, .7, k=.5)
            if h > split: m.face(um, (0, split, 0), (L, 0, 0), (0, h - split, 0), cu, .75); f.quads('paint', [[[0, split, 0], [L, split, 0], [L, h, 0], [0, h, 0]]], np.array(uc) * .92)
            m.face(lm, (0, 0, 0), (L, 0, 0), (0, min(split, h), 0), cl, .75); f.quads('paint', [[[0, 0, 0], [L, 0, 0], [L, min(split, h), 0], [0, min(split, h), 0]]], np.array(lc) * .85)
            if style == 3: m.box('wood', (-.08, H[0] - .1, -.05), (L + .08, H[0] + .08, .09), W * 1.4, skip='B'); k = np.arange(0, L, .24); n.boxes('wood', np.stack([k, 0 * k + H[0] - .2, 0 * k + .02], 1), np.stack([k + .11, 0 * k + H[0] - .1, 0 * k + .13], 1), W * 1.8, 'BU')
            if style in (0, 2): m.box(um, (-.03, split - .03, -.03), (L + .03, split + .04, .035), np.array(uc) * .8, skip='B')
            for j in range(floors):
                Y = sum(H[:j])
                if fr:
                    dx = L * (.5 if front != 'wide' else .36)
                    if j == 0: door(m, n, dx - .5, c=SHUTTER[style] if style != 1 else W * 1.2); f.quads('paint', [[[dx - .5, .1, .04], [dx + .5, .1, .04], [dx + .5, 1.85, .04], [dx - .5, 1.85, .04]]], W * .6)
                    spots = [L * .16, L * .84] if j == 0 else [L * .17, L * .5, L * .83]
                    if j == 0 and front == 'wide': spots = [L * .13, L * .68, L * .88]
                    if j == 1 and front == 'bay': spots = [L * .14, L * .86]
                    for q in spots:
                        if j == 1 and front == 'balcony' and abs(q - L / 2) < .3:
                            with m.pen(0, Y, 0), n.pen(0, Y, 0): door(m, n, q - .45, .9, 1.8, c=SHUTTER[style])
                            continue
                        window(m, n, q - .42, Y + .8, .84, 1.02, style, lived, empty and G.random() < .85, f)
                elif side and (j or G.random() < .5): window(m, n, L * (.5 if j else .3) - .36, Y + .85, .72, .9, style, lived, empty, f)
                elif not side and j: [window(m, n, q - .35, Y + .95, .7, .75, style, lived, empty) for q in (L * .3, L * .7)]
    for x, o in ((w / 2, 1), (-w / 2, -1)):
        gable(m, um, x, d, by + h, rise, stain(uc, 0, .1, k=0), o); z = (d / 2, -d / 2) if o > 0 else (-d / 2, d / 2); f.tris('paint', [[[x, by + h, z[0]], [x, by + h, z[1]], [x, by + h + rise, 0]]], np.array(uc) * .85)
        with m.pen(x, by + h + .45, .22 * o, math.pi / 2 * o): m.box('wood', (0, 0, 0), (.44, .44, .08), W * 1.5, skip='B'); m.quads('paint', [[[.07, .07, .085], [.37, .07, .085], [.37, .37, .085], [.07, .37, .085]]], DARK)   # smoke hole
    roof(m, rm, rc, w, d, by + h, rise, missing=.05 if empty else 0., moss=moss, thatch=thatch); farroof(f, rc, w, d, by + h, rise)
    k = np.arange(-w / 2 - .3, w / 2 + .3, .62); s = rise / (d / 2)
    for x in k:                                                             # rafter ends and, on brick homes, slanted struts
        for q in (1, -1): n.beam('wood', (x, by + h - .02, q * d / 2 * .98), (x, by + h - .70 * s - .03, q * (d / 2 + .7)), .075, W * 1.5)
    if style == 3: [m.beam('wood', (x, by + h - .95, q * (d / 2 + .02)), (x, by + h - .38, q * (d / 2 + .62)), .09, W * 1.9) for x in np.linspace(-w / 2 + .2, w / 2 - .2, 5) for q in (1, -1)]
    # the front: a veranda with its own small roof, a balcony, or a carved bay window
    cols = np.linspace(-w / 2 + .1, w / 2 - .1, 5 if w > 7.8 else 4)
    if front in ('veranda', 'bay', 'wide'):
        Y, z0 = by + 1.98, d / 2 + 1.55; m.tiles(rm if not thatch else 'slate', (-w / 2 - .45, Y - .12, z0 + .42), (w / 2 + .45, Y - .12, z0 + .42), (-w / 2 - .45, by + 2.52, d / 2), (w / 2 + .45, by + 2.52, d / 2), rc if not thatch else SLATE, moss=moss, missing=.12 if empty else 0)
        for a, b in (((-w / 2 - .45, Y - .1, z0 + .42), (w / 2 + .45, by + 2.55, d / 2)),): f.quads('paint', [[[a[0], a[1], a[2]], [b[0], a[1], a[2]], [b[0], b[1], b[2]], [a[0], b[1], b[2]]]], np.array(rc if not thatch else SLATE))
        m.beam('wood', (-w / 2 - .3, Y, z0), (w / 2 + .3, Y, z0), .13, W * 1.6)
        for x in cols:
            m.box('stone', (x - .14, by, z0 - .14), (x + .14, by + .16, z0 + .14), STONE, skip='D'); m.beam('wood', (x, by + .16, z0), (x, Y, z0), .13, W * 1.7); m.boxes('wood', [[x - .34, Y - .2, z0 - .05]], [[x + .34, Y - .06, z0 + .05]], W * 1.9); n.beam('wood', (x, by + 1.45, z0), (x, by + 1.6, z0), .17, W * 2.1); f.beam('paint', (x, by, z0), (x, Y, z0), .13, W * 1.4, caps=False)
        if lived: maize(n, cols[0] + .15, cols[1] - .15, Y - .05, z0 - .16); G.random() < .6 and maize(n, cols[-2] + .15, cols[-1] - .15, Y - .05, z0 - .16)
    if front == 'balcony':
        Y, z0 = by + H[0], d / 2 + 1.25; m.box('floor', (-w / 2, Y - .1, d / 2), (w / 2, Y, z0), W * 2., .9, 'B'); m.beam('wood', (-w / 2, Y - .18, z0 - .1), (w / 2, Y - .18, z0 - .1), .16, W * 1.6); f.box('paint', (-w / 2, Y - .16, d / 2), (w / 2, Y, z0), W, skip='B'); f.box('paint', (-w / 2, Y + .1, z0 - .06), (w / 2, Y + .8, z0 - .02), W * 1.4)
        for x in cols: m.box('stone', (x - .14, by, z0 - .24), (x + .14, by + .16, z0 + .04), STONE, skip='D'); m.beam('wood', (x, by + .16, z0 - .1), (x, by + h - .34, z0 - .1), .12, W * 1.7); m.boxes('wood', [[x - .3, Y - .34, z0 - .15]], [[x + .3, Y - .24, z0 - .05]], W * 1.9)
        for q in (.12, .86): m.beam('wood', (-w / 2, Y + q, z0 - .1), (w / 2, Y + q, z0 - .1), .07, W * 1.9)
        for sx in (-1, 1): [m.beam('wood', (sx * w / 2, Y + q, d / 2), (sx * w / 2, Y + q, z0 - .1), .07, W * 1.9) for q in (.12, .86)]
        k = np.arange(-w / 2 + .12, w / 2, .15); n.boxes('wood', np.stack([k - .025, 0 * k + Y + .12, 0 * k + z0 - .125], 1), np.stack([k + .025, 0 * k + Y + .86, 0 * k + z0 - .075], 1), vary(W * 2.1, len(k), .1), 'DU'); lived and maize(n, -w / 2 + .3, w / 2 - .3, by + h - .32, z0 - .3)
        lived and n.quads('cloth', [[[w * .2, Y + .45, z0 - .02], [w * .2 + .9, Y + .42, z0 - .02], [w * .2 + .9, Y + .92, z0 - .08], [w * .2, Y + .92, z0 - .08]]], (.45, .06, .08))
    if front == 'bay':
        with m.pen(0, by + H[0] + .55, d / 2 + .02), n.pen(0, by + H[0] + .55, d / 2 + .02), f.pen(0, by + H[0] + .55, d / 2 + .02):
            b = 1.35; m.box('wood', (-b, -.2, 0), (b, 0, .62), W * 1.6, skip='B'); m.box('wood', (-b - .1, 1.22, 0), (b + .1, 1.42, .7), W * 1.6, skip='B'); m.box('wood', (-b + .1, -.36, 0), (b - .1, -.2, .45), W * 1.3, skip='B'); f.box('paint', (-b, -.3, 0), (b, 1.4, .6), W * 1.4, skip='B')
            for i in range(3):
                with m.pen(-b + .12 + i * .84, .06, .5), n.pen(-b + .12 + i * .84, .06, .5), f.pen(-b + .12 + i * .84, .06, .55): window(m, n, .04, .02, .68, 1.04, 3, lived, empty, f)
            for x in (-b, b - .02): m.box('wood', (x, 0, 0), (x + .02, 1.22, .55), W * 1.5)
    if wing:                                                                # low shed at the side for the buffalo and tools
        X0, X1 = (w / 2, w / 2 + 2.6) if wing > 0 else (-w / 2 - 2.6, -w / 2); m.box('stone', (X0, -2., -d / 2 + .4), (X1, by, d / 2 - .2), STONE, 1.1, 'D'); m.face('stone', (X1, by, -d / 2 + .4) if wing < 0 else (X0, by, -d / 2 + .4), (0, 0, 0.001), (0, .001, 0), STONE)
        m.box('stone', (X0, by, -d / 2 + .4), (X1, by + 1.7, -d / 2 + .7), stain((.25, .23, .20)), .8); xo = X1 if wing > 0 else X0; m.box('stone', (min(xo, xo - .3 * wing), by, -d / 2 + .7), (max(xo, xo - .3 * wing), by + 1.5, d / 2 - .4), stain((.25, .23, .20)), .8); f.box('paint', (X0, -2, -d / 2 + .4), (X1, by + 1.6, d / 2 - .4), (.13, .115, .10), skip='D')
        a, b = ((X0, by + 2.3), (X1 + .4, by + 1.6)) if wing > 0 else ((X1, by + 2.3), (X0 - .4, by + 1.6)); q = [[a[0], a[1], -d / 2], [b[0], b[1], -d / 2], [b[0], b[1], d / 2 + .3], [a[0], a[1], d / 2 + .3]]; q = np.array(q, float)
        E = (q[2], q[1], q[3], q[0]) if wing > 0 else (q[1], q[2], q[0], q[3]); m.tiles('slate', *E, SLATE, moss=.3); f.quads('paint', [[E[0], E[1], E[3], E[2]]], SLATE); m.beam('wood', (xo, by, d / 2 - .1), (xo, by + 1.6, d / 2 - .1), .14, W * 1.4); m.box('wood', (min(X0, X1) + .2, by + .75, d / 2 - .2), (max(X0, X1) - .1, by + .87, d / 2 - .12), W * 1.8); firewood_at = (X0 + .35, by)
    if lived:
        with n.pen(0, by, d / 2 + .3): firewood(n, w * .30, .1, 1.1, .75, .4); pot(n, -w * .33, 0, 1.0, .2); pot(n, -w * .33 + .42, 0, 1.1, .16); pot(n, -w * .33 - .36, 0, .9, .17, (.36, .15, .08), 'plaster'); marigold(n, -1.0, 0, 1.35); marigold(n, 1.05, 0, 1.38, .9); n.box('wood', (-w * .27, .0, .02), (-w * .27 + 1.3, .36, .42), W * 1.8, skip='D')
    else:                                                                   # creepers and weeds where nobody sweeps
        for x, z, ln in ((-w / 2, d / 2 + .05, 1), (w * .3, d / 2 + .05, 1), (w / 2 + .05, 0, 0)): k = 90; t = G.random(k) ** 1.4; q = G.normal(0, .16 + .5 * (1 - t), k); n.leaves(np.stack([x + (q if ln else 0 * q + .04), by + t * h * .95, z + (0 * q if ln else q)], 1), .13, (.075, .12, .03), slim=.7)
        a = np.stack([G.uniform(-w / 2, w / 2, 130), 0 * G.random(130) + .3, G.normal(F, .4, 130)], 1); n.blades(a, .6, (.13, .16, .05), .03)
    c = solid('House', [((-w / 2 - .7, -2.2, -d / 2 - .45), (w / 2 + .7, by, F)), ((-w / 2, by, -d / 2), (w / 2, by + h + .8, d / 2)), ((-.95, -.4, F), (.95, by - .18, F + .45))] + ([((min(X0, X1), by, -d / 2 + .4), (max(X0, X1), by + 2, d / 2 - .4))] if wing else []) + ([((x - .1, by, z0 - .1), (x + .1, by + 2, z0 + .1)) for x in cols] if front != 'plain' else []))
    write(name, [m, n, f, c], ground=0.)

HOMES = dict(home_white_veranda=dict(style=0, seed=11), home_white_balcony=dict(style=0, w=7.6, front='balcony', seed=12), home_stone_shed=dict(style=1, w=7.8, wing=1, seed=13), home_stone_small=dict(style=1, w=6.8, d=4.9, front='wide', seed=14),
             home_ochre_balcony=dict(style=2, w=8.6, front='balcony', seed=15), home_ochre_veranda=dict(style=2, w=7.8, wing=-1, seed=16), home_brick_bay=dict(style=3, w=8.4, front='bay', seed=17), home_brick_small=dict(style=3, w=7.2, d=5.0, seed=18),
             cottage_stone=dict(style=1, floors=1, w=7.0, d=4.6, thatch=True, seed=19), cottage_ochre=dict(style=2, floors=1, w=7.4, d=4.6, thatch=True, seed=20), home_empty_stone=dict(style=1, w=7.8, empty=True, seed=21), home_empty_white=dict(style=0, w=8.0, empty=True, seed=22))
