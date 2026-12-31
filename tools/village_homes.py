"""Homes of the village: two storeys on a stone base, the front (+z) with a veranda. Real sizes, details as geometry only close up."""
from village_kit import *
UP = [('plaster', WHITE), ('stone', STONE), ('plaster', OCHRE), ('brick', BRICK)]; LOW = [('plaster', CLAY), ('stone', (.25, .23, .20)), ('plaster', WHITE), ('stone', STONE)]
SHUTTER = [(.05, .16, .20), WOOD, (.045, .15, .09), WOOD]                  # painted shutters: blue-green, bare, green, carved
W = np.array(WOOD)

def pane(m, w, h, lived):
    """the glass of a window: red says when it lights and goes out, green how bright, blue 1 = nobody lives here"""
    m.quads('window', [[[0, 0, 0], [w, 0, 0], [w, h, 0], [0, h, 0]]], (G.random(), G.uniform(.35, 1), 0. if lived else 1.))
def window(m, d, a, b, w=.8, h=1., style=0, lived=True, shut=False, far=None, paint=(.05, .17, .21)):
    """m: frame, d: fine detail, paint: the family's colour. The pen is already on the wall, x along, z out."""
    paint = np.array(paint)
    with m.pen(a, b, .03): pane(m, w, h, lived and not shut)
    if far:
        with far.pen(a, b, .05): pane(far, w, h, lived and not shut)
        if style != 3 and not shut: far.quads('paint', [[[a - w * .5, b, .06], [a, b, .06], [a, b + h, .06], [a - w * .5, b + h, .06]], [[a + w, b, .06], [a + w * 1.5, b, .06], [a + w * 1.5, b + h, .06], [a + w, b + h, .06]]], paint)
        else: far.quads('paint', [[[a - .3, b + h, .08], [a + w + .3, b + h, .08], [a + w + .3, b + h + .24, .08], [a - .3, b + h + .24, .08]]], paint if style == 3 else W)
    c = W * 1.7; m.boxes('wood', [[a - .2, b - .16, 0], [a - .22, b + h, 0], [a - .16, b, 0], [a + w, b, 0]], [[a + w + .2, b, .24], [a + w + .22, b + h + .18, .2], [a, b + h, .16], [a + w + .16, b + h, .16]], vary(c, 4, .1), 'B')
    if style == 3 or shut:
        if shut:
            m.boxes('wood', [[a, b, .03], [a + w / 2 + .01, b, .03]], [[a + w / 2 - .01, b + h, .09], [a + w, b + h, .09]], vary(np.array((.15, .125, .11)), 2), 'B')
            for y, t in ((.25, .09), (.66, -.07)): m.beam('wood', (a - .24, b + h * y - t, .13), (a + w + .24, b + h * y + t, .13), .17, np.array((.21, .17, .14)) * G.uniform(.85, 1.2), h=.05)
            return
        m.box('wood', (a - .42, b + h + .18, 0), (a + w + .42, b + h + .32, .34), paint, skip='B'); m.box('wood', (a - .36, b - .28, 0), (a + w + .36, b - .16, .28), c, skip='B')         # carved lintel and sill, wider than the window
        k = np.arange(a - .38, a + w + .3, .2); d.boxes('wood', np.stack([k, 0 * k + b + h + .09, 0 * k + .24], 1), np.stack([k + .11, 0 * k + b + h + .18, 0 * k + .33], 1), W * 2.4, 'BU')
        for q in np.arange(-h + .1, w, .2):                                 # lattice
            for f in (0, 1):
                x0, x1 = max(0, q), min(w, q + h)
                if x1 - x0 < .05: continue
                y0, y1 = x0 - q, x1 - q; y0, y1 = (h - y0, h - y1) if f else (y0, y1); g = .038
                d.quads('wood', [[[a + x0, b + y0 - g, .09], [a + x1, b + y1 - g, .09], [a + x1, b + y1 + g, .09], [a + x0, b + y0 + g, .09]]], W * 2.1)
    else:
        d.boxes('wood', [[a + w / 2 - .03, b, .03], [a, b + h * .6, .03]], [[a + w / 2 + .03, b + h, .09], [a + w, b + h * .6 + .06, .09]], c, 'B')
        for s in (0, 1):                                                    # open shutters, not all the same
            ang = G.uniform(.12, .7); T = (a - .1 + s * (w + .2), b, .16, -ang if s else ang + math.pi)
            with m.pen(*T), d.pen(*T): m.box('wood', (0, -.02, -.03), (w * .5, h + .02, .03), paint * G.uniform(.88, 1.14)); d.boxes('wood', [[.04, .1, -.05], [.04, h - .22, -.05]], [[w * .5 - .04, .22, .05], [w * .5 - .04, h - .1, .05]], paint * .72)
        if lived and G.random() < .5: m.box('wood', (a - .1, b - .12, .24), (a + w + .1, b + .06, .46), W * 2.1, skip='B'); [d.bloom((a + w * t, b + .2 + G.uniform(-.03, .06), .36), .085, c2) or d.tuft((a + w * t, b + .02, .36), .22, n=4) for c2 in (FLOWERS[G.integers(3)],) for t in (.05, .3, .55, .8, 1.)]
def door(m, d, a, w=1., h=1.85, c=WOOD, shut=True):
    c = np.array(c); m.box('wood', (a - .2, 0, 0), (a, h, .2), W * 1.8, skip='B'); m.box('wood', (a + w, 0, 0), (a + w + .2, h, .2), W * 1.8, skip='B'); m.box('wood', (a - .42, h, 0), (a + w + .42, h + .24, .28), W * 1.9, skip='B'); m.box('wood', (a - .2, 0, 0), (a + w + .2, .1, .24), W * 1.4, skip='B')
    m.boxes('wood', [[a, .1, .02], [a + w / 2 + .01, .1, .02]], [[a + w / 2 - .01, h, .09], [a + w, h, .09]], vary(c * 1.05, 2, .06), 'B'); k = np.arange(.3, h - .2, .52)
    for s in (0, .5): d.boxes('wood', np.stack([0 * k + a + s * w + .08, k, 0 * k + .09], 1), np.stack([0 * k + a + s * w + w / 2 - .08, k + .36, 0 * k + .125], 1), c * 1.4, 'B')
    for s in (-1, 1): d.ball('brass', (a + w / 2 + s * .1, 1., .13), .05, BRASS, 6, 3)
    if shut: garland(d, a, w, h)
def garland(d, a, w, h):
    """marigolds and mango leaves on a string over a door, with two long ends"""
    q = np.linspace(0, 1, 15); x, y = a - .36 + q * (w + .72), h + .05 - .22 * np.sin(q * math.pi); c = ((.80, .30, .02), (.82, .52, .03)); [d.ball('paint', (x[i], y[i], .33), .062, c[i % 2], 5, 3) for i in range(15)]
    for i in range(1, 14, 2): d.quads('leaf', [[[x[i] - .045, y[i] - .04, .34], [x[i], y[i] - .22, .36], [x[i] + .045, y[i] - .04, .34], [x[i], y[i], .33]]], (.07, .15, .03))
    for s in (0, 14): [d.ball('paint', (x[s], y[s] - .1 * k, .33), .055, c[k % 2], 5, 3) for k in range(1, 7)]
def maize(d, x0, x1, y, z, gap=.18):
    """cobs tied by their husks along a pole, two rows"""
    d.beam('wood', (x0, y, z), (x1, y, z), .04, W * 1.5)
    for x in np.arange(x0 + .1, x1 - .05, gap):
        for r in range(2):
            p = np.array([x + G.normal(0, .02), y - .05 - r * .2, z + G.normal(0, .03)]); sway = G.normal(0, .015); c = np.array(vary((.68, .36, .04), 1, .16)[0]); turn = x * 9 + r * 2       # a bunch of three, the husks pulled up and tied
            for k in range(3):
                a = turn + k * 2.1; q = p + [math.cos(a) * .034, -.01 * k, math.sin(a) * .034]
                with d.pen(*q, a): d.lathe('paint', [(.004, -.215), (.021, -.195), (.032, -.13), (.034, -.055), (.02, 0)], np.stack([c * (1.12 if (i + j) % 2 else .86) for i in range(4) for j in range(6)]).astype(np.float32), 6)
                u = np.array([math.cos(a + .5), 0, math.sin(a + .5)]); v = np.array([-u[2], 0, u[0]]) * .02; d.quads('cloth', [[q + v * .6 + [0, -.05, 0] + u * .036, q - v * .6 + [0, -.05, 0] + u * .036, q - v + [0, .03, 0] + u * .012, q + v + [0, .03, 0] + u * .012], [q + v + [0, .03, 0] + u * .012, q - v + [0, .03, 0] + u * .012, q - v * .3 + [0, .085, 0] + u * .055, q + v * .3 + [0, .085, 0] + u * .055]], (.62, .54, .34))
            d.beam('cloth', p + [0, .05, 0], p + [0, -.01, 0], .03, (.50, .42, .24), sides=4, caps=False)
def firewood(m, x, z, w=1.5, h=.95, d=.5):
    """a neat stack; the cut ends show"""
    Y, A = np.arange(.12, h, .23), np.arange(.11, w, .24)
    for y in Y:
        for a in A: r = G.uniform(.19, .245); q = G.normal(0, .012, 2); m.beam('wood', (x + a + q[0], y + q[1], z - d / 2 + G.normal(0, .03)), (x + a + q[0], y + q[1], z + d / 2 + G.normal(0, .03)), r, vary((.24, .16, .095), 1, .22)[0], sides=5, ends=y < Y[-1] and A[0] < a < A[-1])
def pot(m, x, y, z, r=.2, c=BRASS, mat='brass'): 
    with m.pen(x, y, z): m.lathe(mat, [(0, 0), (.62 * r, 0), (r, .55 * r), (r * .92, 1.05 * r), (r * .42, 1.55 * r), (r * .62, 1.85 * r), (0, 1.6 * r)], c, 9)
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
def ridge(m, mat, c, X, y, z, sag):
    for x in np.arange(-X, X - .1, .72): t = [(q + X) / (2 * X) for q in (x, x + .68)]; m.beam(mat, (x, y - sag * 1.0 * math.sin(t[0] * math.pi), z), (x + .68, y - sag * 1.0 * math.sin(t[1] * math.pi), z), .36, vary(np.array(c) * .8, 1, .1)[0], h=.24, sides=6)
def roof(m, mat, c, w, d, y, rise, o=.95, side=.8, missing=0., moss=0., thatch=False, z=0., hip=0., sag=.2):
    s = rise / (d / 2); X = w / 2 + side; e = y - o * s; Z = d / 2 + o; H = hip * (d / 2 + .3)
    for k in (1, -1):
        A, B = np.array([-X * k, e, z + Z * k]), np.array([X * k, e, z + Z * k]); C, D = np.array([-(X - H) * k, y + rise, z]), np.array([(X - H) * k, y + rise, z])
        if thatch:
            n = np.array([0, d / 2, k * rise]) / math.hypot(d / 2, rise); L = 5
            for i in range(L):                                              # thick straw in steps, with a combed edge
                a, b = i / L, min(1, (i + 1.5) / L); t = .24; p, q, u, v = A + (C - A) * a + n * t, B + (D - B) * a + n * t, B + (D - B) * b + n * .09, A + (C - A) * b + n * .09; N = int(X * 1.8); j = np.linspace(0, 1, N + 1)[:, None]; low = lambda f: np.outer(sag * np.sin(j[:, 0] * math.pi) * (.3 + .7 * f), [0, 1, 0]); P = p + (q - p) * j + np.stack([0 * j[:, 0], G.normal(0, .05, N + 1), G.normal(0, .04, N + 1)], 1) - low(a); Q = v + (u - v) * j - low(b); kc = vary(c, N, .10)
                m.quads('cloth', np.stack([P[:-1], P[1:], Q[1:], Q[:-1]], 1), kc); m.quads('cloth', np.stack([P[:-1] - n * .26, P[1:] - n * .26, P[1:], P[:-1]], 1), kc * .62)
            m.face('wood', B, A - B, D - B, W * .8, .9)
        else: m.tiles(mat, A, B, C, D, c, missing=missing, moss=moss, sag=sag)
        if hip:
            E, F_ = np.array([X * k, e, z + Z * k]), np.array([X * k, e, z - Z * k]); T = np.array([(X - H) * k, y + rise, z]); m.tiles(mat, E, F_, T, T, c, missing=missing, moss=moss, sag=.02); [m.beam(mat, T + (q - T) * .02, q + [0, .1, 0], .26, np.array(c) * .8, h=.2, sides=5) for q in (E, F_)]
    if thatch: m.beam('cloth', (-X, y + rise + .1, z), (0, y + rise + .14 - sag, z), .5, np.array(c) * .85, sides=7); m.beam('cloth', (0, y + rise + .14 - sag, z), (X, y + rise + .1, z), .5, np.array(c) * .85, sides=7); [m.beam('wood', (x, y + rise + .34 - sag * math.sin((x + X) / (2 * X) * 3.14), z - .02), (x + .25, y + rise - .35, z + .8 * k), .07, BAMBOO) for x in np.arange(-X + .5, X - .3, 1.5) for k in (1, -1)]
    else: ridge(m, mat, c, X - H, y + rise + .05, z, sag)
    for k in (1, -1):                                                       # thick barge boards
        for x in (-X, X) if not hip else (): m.beam('wood', (x, e - .1, z + Z * k), (x, y + rise - .1, z), .09, W * 1.6, h=.26)
def farroof(f, c, w, d, y, rise, o=.95, side=.8, z=0., hip=0.):
    s = rise / (d / 2); X = w / 2 + side; e = y - o * s; Z = d / 2 + o; H = hip * (d / 2 + .3); c = np.array(c)
    for k in (1, -1):
        A, B, C, D = [-X * k, e, z + Z * k], [X * k, e, z + Z * k], [(X - H) * k, y + rise + .1, z], [-(X - H) * k, y + rise + .1, z]; g = [[c * .92, c * .92, c * 1.12, c * 1.12]]; f.quads('paint', [[A, B, C, D]], np.array(g)); f.quads('paint', [[B, A, D, C]], W * 1.3)
        if hip: f.quads('paint', [[[X * k, e, z + Z * k], [X * k, e, z - Z * k], C, C]], c * .85)

def open_roof(m, tiles, first, hole, top, s, seed):
    """a hole in the front slope with the dark loft in it; the slates that lay there become school_slates.glb, to be put back by the story"""
    x0, x1, z0, z1 = hole; new = M('Slates_to130'); new.parts['slate'] = []; at = tiles[first][0].reshape(-1, 6, 3).mean(1); out = np.repeat((at[:, 0] > x0) & (at[:, 0] < x1) & (at[:, 2] > z0) & (at[:, 2] < z1), 2)
    for i in (first, first + 1): new.parts['slate'].append(tuple(None if a is None else a[out].copy() for a in tiles[i])); tiles[i] = tuple(None if a is None else a[~out] for a in tiles[i])
    a, b, c, d = x0 - .35, x1 + .35, z0 - .35, z1 + .35; n = np.array([0, 1, s]) / math.hypot(1, s); P = lambda x, z, down=0.: np.array([x, top - s * z, z]) - n * down; E = [(a, d), (b, d), (b, c), (a, c)]; dark = (.035, .028, .035)
    m.quads('paint', [[P(*e, .55) for e in E]], dark); m.quads('paint', [[P(*E[i], .55), P(*E[i], .0), P(*E[i - 1], .0), P(*E[i - 1], .55)] for i in range(4)], dark, both=True)
    for x in np.linspace(x0 + .1, x1 - .1, 3): m.beam('wood', P(x, d, .16), P(x, c, .16), .11, W * 1.9)
    m.beam('wood', P(a, z0 + .55, .06), P(x0 + .75, z0 + .62, .1), .07, W * 2.4); m.beam('wood', P(x1 - .5, z0 + .95, .08), P(b, z0 + .9, .04), .07, W * 2.4)        # laths that broke
    for x, z, t in ((x0 + .15, z1 - .3, .5), (x1 - .25, z1 - .1, -.7), (x1 - .45, z0 + .3, 1.2)):                                                                       # slates that hang on, crooked
        with m.pen(*P(x, z, -.03), yaw=t, pitch=math.atan(s) + .16): m.box('slate', (-.21, -.02, -.27), (.2, .02, .24), np.array(SLATE) * .9)
    crook([new], seed); mid = np.array(MENDED)
    for v, *_ in new.parts['slate']: v -= mid.astype(np.float32)
    write('school_slates', [new], ground=-4., ao=False)
MENDED = (2.4, 3.85, 1.4)        # the middle of the hole; village_scene.gd puts the slates back there

def home(name, style, floors=2, w=8.4, d=5.2, front='veranda', wing=0, empty=False, seed=1, thatch=False, moss=.12, paint=(.05, .17, .21), wall=None, hip=0., rise=2.0, roofc=None, hole=None):
    """paint is the family's own colour (door, shutters, band), wall the colour of the upper wall"""
    import village_kit as kit; global G; G = kit.G = np.random.default_rng(seed); m, n, f = M('House_to130'), M('Detail_to45_noshadow'), M('Far_from130_noshadow'); care = M('Care_to60'); by = .4; H = [2.35, 2.2][:floors]; h = sum(H); rise = 2.3 if thatch else rise; lived = not empty; paint = np.array(paint); O = .95
    rc, rm = (STRAW, 'cloth') if thatch else (roofc or TILE, 'tile') if style == 3 else (roofc or SLATE, 'slate'); (um, uc), (lm, lc) = UP[style], LOW[style]; uc = wall or uc; F = d / 2 + 1.9
    if empty: uc, lc, paint, moss = np.array(uc) * .74, np.array(lc) * .78, paint * .5 + .04, .35
    # a stone base with a clay floor and steps
    for x, z, yaw, L in ((-w / 2 - .7, F, 0, w + 1.4), (w / 2 + .7, F, math.pi / 2, F + d / 2 + .45), (w / 2 + .7, -d / 2 - .45, math.pi, w + 1.4), (-w / 2 - .7, -d / 2 - .45, -math.pi / 2, F + d / 2 + .45)):
        with m.pen(x, -.6, z, yaw), n.pen(x, 0, z, yaw): m.face('stone', (0, -1.6, 0), (L, 0, 0), (0, 2.5, 0), (.15, .135, .14), 1.4); m.stones(L, .94, (.30, .27, .24), size=.5); n.foot((0, 0, .12), (L, 0, .12), int(L * 1.1))
    m.box('earth' if not empty else 'stone', (-w / 2 - .8, by - .1, -d / 2 - .55), (w / 2 + .8, by, F + .1), (.36, .185, .105) if style != 1 else (.33, .26, .20), .9, 'D'); m.box('stone', (-1., -.3, F), (1., by - .18, F + .5), (.33, .30, .27), 1., 'DB'); m.slab('stone', (.05, .03, F + 1.05), 1.05, .5, .3, (.30, .28, .26)); f.box('paint', (-w / 2 - .7, -2.2, -d / 2 - .45), (w / 2 + .7, by, F), (.27, .24, .22), skip='D')
    for x, z, yaw, L in ((-w / 2, d / 2, 0., w), (w / 2, d / 2, math.pi / 2, d), (w / 2, -d / 2, math.pi, w), (-w / 2, -d / 2, -math.pi / 2, d)):
        fr = yaw == 0; side = abs(abs(yaw) - math.pi / 2) < .1; holes = []
        with m.pen(x, by, z, yaw), n.pen(x, by, z, yaw), f.pen(x, by, z, yaw), care.pen(x, by, z, yaw):
            split = 1.05 if style in (0, 2) else H[0] if style == 3 else 0.; jobs = []
            for j in range(floors):
                Y = sum(H[:j])
                if fr:
                    dx = L * (.5 if front != 'wide' else .36)
                    if j == 0: jobs.append(('door', dx - .5, 0, 1., 1.85))
                    spots = [L * .17, L * .5, L * .83] if j else [L * .16, L * .84] if front != 'wide' else [L * .10, L * .66, L * .88]
                    if j == 1 and front == 'bay': spots = [L * .13, L * .87]
                    for q in spots: jobs.append(('door', q - .45, Y, .9, 1.8) if j == 1 and front == 'balcony' and abs(q - L / 2) < .3 else ('win', q - .42, Y + (.75 if style != 3 or not j else .45), .84, 1.02))
                elif side and (j or (G.random() < .5 and not wing)): jobs.append(('win', L * (.5 if j else .35) - .36, Y + (.8 if style != 3 or not j else .6), .72, .9))
                elif not side and j: jobs += [('win', q - .35, Y + (.85 if style != 3 else .6), .7, .75) for q in (L * .3, L * .7)]
            holes = [(a - .45, b - .3, a + ww + .45, b + hh + .36) for _, a, b, ww, hh in jobs]
            if style == 1: m.face('stone', (0, 0, 0), (L, 0, 0), (0, h, 0), stain(np.array(uc) * .62, 0, .5), 1.); m.stones(L, h, uc, size=.5, holes=holes); f.quads('paint', [[[0, 0, 0], [L, 0, 0], [L, h, 0], [0, h, 0]]], np.array(uc) * .95)
            else:
                m.face(um, (0, split, 0), (L, 0, 0), (0, h - split, 0), stain(uc, -.1, .5, k=.0), .75); f.quads('paint', [[[0, split, 0], [L, split, 0], [L, h, 0], [0, h, 0]]], np.array(uc)); f.quads('paint', [[[0, 0, 0], [L, 0, 0], [L, split, 0], [0, split, 0]]], np.array(lc) * .9)
                if lm == 'stone': m.face('stone', (0, 0, 0), (L, 0, 0), (0, split, 0), np.array(lc) * .6, 1.2); m.stones(L, split, lc, size=.5, holes=holes)
                else: m.face(lm, (0, 0, 0), (L, 0, 0), (0, split, 0), stain(lc, 0, .8, k=.3, top=3), .75); m.stones(L, split, STONE, size=.36, holes=holes + [(.7, .0, L - .7, 9)], full=.8)     # corner stones show
                if style == 3:
                    with m.pen(0, split, 0): m.stones(L, h - split, np.array(uc) * 1.15, 'brick', .24, [(a, b - split, c_, e_ - split) for a, b, c_, e_ in holes], .16, .03, .16)                                   # a few bricks stand out of the paint
                    m.box('wood', (-.1, split - .13, -.05), (L + .1, split + .09, .14), W * 1.7, 1.5, skip='B'); k = np.arange(.05, L, .36); n.boxes('wood', np.stack([k, 0 * k + split - .25, 0 * k + .02], 1), np.stack([k + .18, 0 * k + split - .13, 0 * k + .19], 1), W * 2., 'BU')
                else:
                    with m.pen(0, split, 0): m.stones(L, h - split, STONE, size=.3, holes=[(a, b - split, c_, e_ - split) for a, b, c_, e_ in holes], full=.045)                                                     # where the plaster fell off
                    m.box(um, (-.04, split - .05, -.03), (L + .04, split + .06, .06), paint if not empty else np.array(uc) * .7, 1.5, skip='B')
            for kind, a, b, ww, hh in jobs:
                if kind == 'door':
                    with m.pen(0, b, 0), n.pen(0, b, 0), care.pen(0, b, 0): door(m, n, a, ww, hh, paint, False); garland(care, a, ww, hh)
                    f.quads('paint', [[[a, b + .1, .04], [a + ww, b + .1, .04], [a + ww, b + hh, .04], [a, b + hh, .04]]], paint)
                else: window(m, n, a, b, ww, hh, style, lived, empty and (not fr or G.random() < .85), f if fr or side else None, paint)
    if not hip:
        for x, o in ((w / 2, 1), (-w / 2, -1)):
            gable(m, um, x, d, by + h, rise, stain(uc, 0, .1, k=0), o); z = (d / 2, -d / 2) if o > 0 else (-d / 2, d / 2); f.tris('paint', [[[x, by + h, z[0]], [x, by + h, z[1]], [x, by + h + rise, 0]]], np.array(uc) * .95)
            with m.pen(x, by + h + .5, .28 * o, math.pi / 2 * o): m.box('wood', (0, 0, 0), (.56, .56, .12), paint, skip='B'); m.quads('paint', [[[.1, .1, .125], [.46, .1, .125], [.46, .46, .125], [.1, .46, .125]]], (.03, .03, .045))   # smoke hole
    first = len(m.parts.get(rm, []))
    roof(m, rm, rc, w, d, by + h, rise, O, missing=.05 if empty else 0., moss=moss, thatch=thatch, hip=hip); farroof(f, rc, w, d, by + h, rise, O, hip=hip); s = rise / (d / 2)
    if hole: open_roof(m, m.parts[rm], first, hole, by + h + rise, s, seed)
    for x in np.arange(-w / 2 - .2, w / 2 + .3, .8):                        # rafter ends and, on brick homes, slanted struts
        for q in (1, -1): n.beam('wood', (x, by + h - .13, q * d / 2 * .98), (x, by + h - (O - .05) * s - .14, q * (d / 2 + O - .05)), .12, W * 1.7)
    if style == 3: [m.beam('wood', (x, by + h - 1.3, q * (d / 2 + .02)), (x, by + h - .82, q * (d / 2 + .72)), .15, W * 2.1) for x in np.linspace(-w / 2 + .2, w / 2 - .2, 5) for q in (1, -1)]
    # the front: a veranda with its own roof, a balcony, or a carved bay window
    cols = np.linspace(-w / 2 + .1, w / 2 - .1, 5 if w > 7.8 else 4)
    if front in ('veranda', 'bay', 'wide'):
        Y, z0, vc = by + 1.98, d / 2 + 1.6, rc; m.tiles(rm if not thatch else 'cloth', (-w / 2 - .55, Y - .16, z0 + .55), (w / 2 + .55, Y - .16, z0 + .55), (-w / 2 - .55, by + 2.62, d / 2), (w / 2 + .55, by + 2.62, d / 2), vc, moss=moss, missing=.12 if empty else 0, sag=.1)
        f.quads('paint', [[[-w / 2 - .55, Y - .1, z0 + .55], [w / 2 + .55, Y - .1, z0 + .55], [w / 2 + .55, by + 2.64, d / 2], [-w / 2 - .55, by + 2.64, d / 2]]], np.array(vc)); m.beam('wood', (-w / 2 - .4, Y, z0), (w / 2 + .4, Y, z0), .2, W * 1.8)
        for x in cols:
            m.box('stone', (x - .2, by, z0 - .2), (x + .2, by + .22, z0 + .2), (.33, .30, .27), skip='D'); m.beam('wood', (x, by + .2, z0), (x, Y, z0), .21, W * 1.9, w2=.86); m.boxes('wood', [[x - .46, Y - .26, z0 - .08], [x - .28, Y - .4, z0 - .07]], [[x + .46, Y - .08, z0 + .08], [x + .28, Y - .26, z0 + .07]], W * 2.1); f.beam('paint', (x, by, z0), (x, Y, z0), .2, W * 1.6, caps=False)
        if lived: maize(n, cols[0] + .2, cols[1] - .2, Y - .1, z0 - .2); G.random() < .6 and maize(n, cols[-2] + .2, cols[-1] - .2, Y - .1, z0 - .2)
    if front == 'balcony':
        Y, z0 = by + H[0], d / 2 + 1.35; m.box('floor', (-w / 2, Y - .16, d / 2), (w / 2, Y, z0), W * 2., .9, 'B'); m.beam('wood', (-w / 2 - .1, Y - .26, z0 - .1), (w / 2 + .1, Y - .26, z0 - .1), .24, W * 1.8); f.box('paint', (-w / 2, Y - .2, d / 2), (w / 2, Y, z0), W * 1.3, skip='B'); f.box('paint', (-w / 2, Y + .1, z0 - .06), (w / 2, Y + .85, z0 - .02), paint)
        for x in cols: m.box('stone', (x - .2, by, z0 - .3), (x + .2, by + .22, z0 + .1), (.33, .30, .27), skip='D'); m.beam('wood', (x, by + .2, z0 - .1), (x, by + h - .55, z0 - .1), .19, W * 1.9, w2=.85); m.boxes('wood', [[x - .4, Y - .48, z0 - .18]], [[x + .4, Y - .36, z0 - .02]], W * 2.1)
        for q in (.14, .9): m.beam('wood', (-w / 2, Y + q, z0 - .1), (w / 2, Y + q, z0 - .1), .11, W * 2.1)
        for sx in (-1, 1): [m.beam('wood', (sx * w / 2, Y + q, d / 2), (sx * w / 2, Y + q, z0 - .1), .11, W * 2.1) for q in (.14, .9)]
        k = np.arange(-w / 2 + .2, w / 2 - .05, .3); m.boxes('wood', np.stack([k - .06, 0 * k + Y + .14, 0 * k + z0 - .13], 1), np.stack([k + .06, 0 * k + Y + .9, 0 * k + z0 - .07], 1), vary(paint, len(k), .08), 'DU'); lived and maize(n, -w / 2 + .4, w / 2 - .4, by + h - .6, z0 - .35)
        if lived: q = w * .18; X = np.linspace(q, q + 1., 5); n.quads('flag', np.stack([np.stack([X[:-1], 0 * X[:-1] + Y + .3, z0 + .02 + .03 * np.sin(X[:-1] * 9)], 1), np.stack([X[1:], 0 * X[1:] + Y + .3, z0 + .02 + .03 * np.sin(X[1:] * 9)], 1), np.stack([X[1:], 0 * X[1:] + Y + .98, 0 * X[1:] + z0 - .04], 1), np.stack([X[:-1], 0 * X[:-1] + Y + .98, 0 * X[:-1] + z0 - .04], 1)], 1), (.55, .07, .09))
    if front == 'bay':
        T = (0, by + H[0] + .5, d / 2 + .02)
        with m.pen(*T), n.pen(*T), f.pen(*T):
            b = 1.45; m.box('wood', (-b, -.26, 0), (b, 0, .72), W * 1.8, skip='B'); m.box('wood', (-b - .16, 1.24, 0), (b + .16, 1.5, .86), paint, skip='B'); m.box('wood', (-b + .14, -.46, 0), (b - .14, -.26, .5), W * 1.5, skip='B'); f.box('paint', (-b, -.4, 0), (b, 1.4, .68), W * 1.7, skip='B')
            for i in range(3):
                U = (-b + .22 + i * .87, .06, .52)
                with m.pen(*U), n.pen(*U), f.pen(*U): window(m, n, .1, .08, .6, .98, 3, lived, empty, f, paint)
            for x in (-b, b - .06): m.box('wood', (x, 0, 0), (x + .06, 1.24, .62), W * 1.7)
    X0, X1 = (w / 2, w / 2 + 2.6) if wing > 0 else (-w / 2 - 2.6, -w / 2)
    if wing:                                                                # low shed at the side for the buffalo and tools
        xo = X1 if wing > 0 else X0; m.box('stone', (X0, -2., -d / 2 + .4), (X1, by, d / 2 - .2), (.27, .25, .23), 1.1, 'D')
        for x, z, yaw, L in ((X1, -d / 2 + .4, math.pi, 2.6),) + (((X1, d / 2 - .4, math.pi / 2, d - .8),) if wing > 0 else ((X0, -d / 2 + .4, -math.pi / 2, d - .8),)):
            with m.pen(x, by, z, yaw): m.box('stone', (0, 0, -.3), (L, 1.62, 0), (.18, .165, .16), 1.2); m.stones(L, 1.6, STONE, size=.5)
        f.box('paint', (X0, -2, -d / 2 + .4), (X1, by + 1.6, d / 2 - .4), (.18, .165, .16), skip='D'); a, b = ((X0, by + 2.4), (X1 + .5, by + 1.6)) if wing > 0 else ((X1, by + 2.4), (X0 - .5, by + 1.6)); q = np.array([[a[0], a[1], -d / 2], [b[0], b[1], -d / 2], [b[0], b[1], d / 2 + .4], [a[0], a[1], d / 2 + .4]], float)
        E = (q[2], q[1], q[3], q[0]) if wing > 0 else (q[1], q[2], q[0], q[3]); m.tiles('slate', *E, SLATE, moss=.3); f.quads('paint', [[E[0], E[1], E[3], E[2]]], SLATE); m.beam('wood', (xo, by, d / 2 - .1), (xo, by + 1.6, d / 2 - .1), .2, W * 1.7); m.boxes('wood', [[min(X0, X1) + .2, by + q, d / 2 - .2] for q in (.4, .8)], [[max(X0, X1) - .1, by + q + .14, d / 2 - .1] for q in (.4, .8)], W * 2.1)
    if lived:
        with care.pen(0, by, d / 2 + .3): [marigold(care, x, 0, z, k) for x, z, k in ((-1.15, 1.4, 1.25), (1.2, 1.42, 1.1), (w * .44, 1.36, 1.0))]
        write('care_' + name[5:], [care], ground=None, reach=1., crooked=seed)          # what a family puts out once its lamp burns
        with n.pen(0, by, d / 2 + .3): firewood(n, w * .28, .12, 1.2, .8, .45); pot(n, -w * .33, 0, 1.0, .25); pot(n, -w * .33 + .5, 0, 1.1, .2); pot(n, -w * .33 - .44, 0, .9, .21, (.40, .165, .09), 'plaster');  n.box('wood', (-w * .27, .0, .02), (-w * .27 + 1.4, .4, .48), W * 2., skip='D')
        for k in range(9): x, y0 = -w / 2 - .02 + G.normal(0, .1), by + k * .30; r = .34 * (1 - k * .06); m.clump((x - .04, y0 + .1, d / 2 - .1 - G.uniform(0, .5)), (r * .6, r, r), (.085, .155, .035), 7, 4, 7, .13) if seed % 3 else None           # a climber on one corner of most homes
    else:                                                                   # nobody sweeps here: creepers and weeds
        for x, z in ((-w / 2, d / 2), (w * .3, d / 2), (w / 2, -.4)):
            for k in range(13): t = (k / 13) ** 1.2; r = G.uniform(.26, .46) * (1.1 - t * .5); m.clump((x + G.normal(0, .3 * (1 - t) + .08), by + t * h * .98, z + G.normal(0, .08)), (r, r, r * .5), (.075, .135, .04), 7, 4, 8, .15)
        for _ in range(50): n.tuft((G.uniform(-w / 2, w / 2), by - .02 if G.random() < .4 else 0, G.normal(F, .4)), G.uniform(.35, .7), (.16, .18, .06))
    write(name, [m, n, f, solid('House', [((-w / 2 - .7, -2.2, -d / 2 - .45), (w / 2 + .7, by, F)), ((-w / 2, by, -d / 2), (w / 2, by + h + .8, d / 2)), ((-1, -.4, F), (1, by - .18, F + .5))] + ([((min(X0, X1), by, -d / 2 + .4), (max(X0, X1), by + 2, d / 2 - .4))] if wing else []) + [((x - .13, by, z0 - .1 * (front == 'balcony') - .13), (x + .13, by + 2, z0 - .1 * (front == 'balcony') + .13)) for x in cols])], crooked=seed)

TEAL, SKY, RED_, PLUM, LEAF, SUN, RUST, ROSE = (.03, .20, .22), (.06, .22, .42), (.42, .05, .04), (.24, .06, .20), (.07, .22, .06), (.62, .34, .04), (.40, .13, .04), (.52, .14, .16)
# every family has its own shape and colour, so you can tell the homes apart from across the valley
HOMES = dict(hajurba=dict(paint=SUN, front='balcony', hip=0., rise=2.2), hari=dict(w=7.4, d=5.0, paint=RUST, wing=-1), dolma=dict(front='balcony', w=8.6, paint=PLUM, wall=(.62, .36, .16)), gopal=dict(paint=SKY, w=7.8, hip=1., front='veranda'), sarita=dict(paint=LEAF, wall=(.62, .62, .52), w=8.6, front='wide'),
    rajan=dict(paint=RED_, w=6.8, d=4.9, front='wide', rise=2.3), ram=dict(paint=RED_, wall=(.64, .40, .12), hip=1., w=8.0), anju=dict(paint=SKY, wing=1, w=7.4, rise=2.4), empty1=dict(empty=True, w=7.6, paint=TEAL), empty2=dict(empty=True, w=7.0, paint=RUST, front='balcony'), empty3=dict(empty=True, w=8.0, paint=PLUM, hip=1.),
    n1=dict(paint=TEAL, w=7.6, wing=-1, wall=(.60, .30, .12)), n2=dict(front='bay', paint=TEAL, w=8.4), n3=dict(front='balcony', paint=RUST, w=7.4), low1=dict(paint=LEAF, w=7.2, front='balcony'), low2=dict(paint=ROSE, w=7.8, hip=1.), low3=dict(paint=SKY, thatch=True, w=7.4, d=4.7), low4=dict(paint=SUN, w=7.2, d=5.0),
    high1=dict(paint=SUN, wing=1, w=7.2), high2=dict(paint=RED_, thatch=True, w=6.8, d=4.6), high3=dict(paint=SKY, w=7.6, wing=-1, rise=2.4), high4=dict(paint=PLUM, w=7.0, hip=1.), n4=dict(paint=LEAF, w=8.2, front='wide', wall=(.62, .42, .20)), n5=dict(paint=RUST, front='balcony', w=8.4), n6=dict(paint=TEAL, thatch=True, w=7.0, d=4.6),
    n7=dict(paint=ROSE, w=7.8, wing=1), n8=dict(front='bay', paint=LEAF, w=8.0, d=5.0), n9=dict(paint=SUN, thatch=True, w=6.6, d=4.6),
    forge=dict(paint=RUST, w=6.4, d=4.8), mill=dict(paint=LEAF, w=7.4, d=5.0), school=dict(paint=SKY, w=11., d=5.6, front='wide', rise=2.2, hole=(1.6, 3.2, .7, 2.1)))
def build():
    import json; world = json.load(open(os.path.join(os.path.dirname(__file__), '..', 'data', 'world.json')))
    jobs = {'home_' + o['id']: dict(style=o['style'], floors=o['floors'], seed=101 + i, **HOMES[o['id']]) for i, o in enumerate(world['homes']) if o['id'] in HOMES}
    return jobs | {k + '_back': dict(v, empty=False) for k, v in jobs.items() if 'empty' in k}          # the same house when a family lives there again
