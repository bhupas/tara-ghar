"""The far places, at the end of a path or a climb: stupa, star telescope, mine, huts, kiln, fort, swing, bus, shrines, jetty."""
from village_kit import *
from village_homes import W, roof, farroof, gable, firewood, pot, door, window, marigold
from village_props import bushy, basket, hang
from village_bridges import block
from village_work import WATER, bell, pyramid, post
TEAL = (.02, .13, .14); RUST = (.27, .10, .045); TIN = (.24, .22, .22)
def start(seed): import village_kit as kit; kit.G = globals()['G'] = np.random.default_rng(seed)
def ribbon(m, mat, pts, w, c, z=0., ends=.25):
    """a brush stroke through the points (x, y), thin at both ends, facing +z"""
    p = np.array(pts, float); t = np.linspace(0, 1, len(p)); q = np.linspace(0, 1, len(p) * 3); p = np.stack([np.interp(q, t, p[:, i]) for i in (0, 1)], 1); g = np.gradient(p, axis=0); g /= np.linalg.norm(g, axis=1, keepdims=True) + 1e-9
    o = np.stack([-g[:, 1], g[:, 0]], 1) * (w / 2 * (ends + (1 - ends) * np.sin(q * math.pi) ** .6))[:, None]; a, b = (np.column_stack([v, np.full(len(v), z)]) for v in (p - o, p + o)); m.quads(mat, np.stack([a[:-1], a[1:], b[1:], b[:-1]], 1), c)
def disc(m, mat, x, y, r, c, z=0., n=12, top=9.):
    a = np.arange(n + 1) * 2 * math.pi / n; p = np.stack([x + np.cos(a) * r, np.minimum(y + np.sin(a) * r, top), 0 * a + z], 1); m.tris(mat, np.stack([np.broadcast_to([x, min(y, top), z], (n, 3)), p[:-1], p[1:]], 1), c)
def gear(m, r, w, n, c, mat='brass', spokes=6):
    """a toothed wheel standing in x-y, axis z"""
    a = np.arange(n + 1) * 2 * math.pi / n
    for s in (1, -1):
        for p, q in zip(a[:-1], a[1:]): f = [[math.cos(k) * R, math.sin(k) * R, s * w / 2] for k, R in ((p, r * .8), (p, r), (q, r), (q, r * .8))]; m.quads(mat, [f if s > 0 else f[::-1]], c)
    for k, R in ((1, r), (-1, r * .8)):
        P = np.stack([np.cos(a) * R, np.sin(a) * R], 1)
        for p, q in zip(P[:-1], P[1:]): f = [[*p, w / 2], [*p, -w / 2], [*q, -w / 2], [*q, w / 2]]; m.quads(mat, [f if k > 0 else f[::-1]], np.array(c) * .8)
    for k in a[:-1]: m.beam(mat, (math.cos(k) * r * .97, math.sin(k) * r * .97, 0), (math.cos(k) * r * 1.13, math.sin(k) * r * 1.13, 0), w * .9, c, h=r * 3.2 / n, w2=.7)
    for k in np.arange(spokes) * 2 * math.pi / spokes: m.beam(mat, (0, 0, 0), (math.cos(k) * r * .85, math.sin(k) * r * .85, 0), w * .55, np.array(c) * .9, h=r * .12, caps=False)
    with m.pen(0, 0, 0, 0, math.pi / 2): m.lathe(mat, [(0, -w * .7), (r * .2, -w * .7), (r * .2, w * .7), (0, w * .7)], c, 9, False)

def stupa():
    """white dome, painted eyes to four sides, thirteen golden rings. You pass it with the stupa on your right"""
    start(401); m, d, f, s = M('Stupa_to420'), M('Detail_to90_noshadow'), M('Far_from420_noshadow'), M('Flags_to300_noshadow'); white, blue, gold = (.76, .72, .64), (.03, .09, .30), (.74, .44, .06)
    for r, y0, y1 in ((5.6, -1.2, .75), (4.9, .75, 1.3), (4.3, 1.3, 1.75)): m.box('plaster', (-r, y0, -r), (r, y1 - .16, r), stain(white, 0, .5, k=.3), 1.3, 'D'); m.box('plaster', (-r - .1, y1 - .16, -r - .1), (r + .1, y1, r + .1), (.80, .76, .68), 1.6); f.box('paint', (-r, y0, -r), (r, y1, r), white, skip='D')
    P = np.array([(3.95, 1.75), (3.95, 2.02), (3.78, 2.08), (3.98, 2.6), (3.93, 3.3), (3.6, 4.15), (2.95, 4.95), (2.0, 5.5), (1.1, 5.75), (0, 5.78)]); m.lathe('plaster', P, stain(white, 1.7, .5, k=.15, top=4), 28); f.lathe('paint', P[[0, 3, 4, 5, 6, 8, 9]], white, 12)
    q = np.linspace(0, 2 * math.pi, 12 * 8 + 1)                                # saffron water, thrown in arcs over the dome
    def on(y, a): r = np.interp(y, P[:, 1], P[:, 0]) * 1.012 + .012; return np.stack([r * np.sin(a), y, r * np.cos(a)], 1)
    y = 4.85 - .95 * np.abs(np.sin(q * 6)) ** .8; A, B = on(y - .11, q), on(y + .11, q); m.quads('paint', np.stack([A[:-1], A[1:], B[1:], B[:-1]], 1), (.74, .42, .08))
    m.box('plaster', (-1.12, 5.62, -1.12), (1.12, 5.92, 1.12), (.80, .76, .68), skip='D'); m.box('plaster', (-1., 5.9, -1.), (1., 7.25, 1.), (.76, .56, .22), .5); m.box('brass', (-1.14, 7.2, -1.14), (1.14, 7.36, 1.14), gold); f.box('paint', (-1.1, 5.7, -1.1), (1.1, 7.36, 1.1), (.76, .56, .22), skip='D')
    for i in range(4):
        with m.pen(0, 6.52, 0, i * math.pi / 2), f.pen(0, 6.52, 0, i * math.pi / 2):
            z = 1.012
            for k in (1, -1):                                                 # calm, half-closed eyes
                X = np.linspace(.13, .86, 9); t = (X - .13) / .73; lid = .06 + .085 * np.sin(t * math.pi) + .05 * t; low = .06 - .15 * np.sin(t * math.pi) ** .8 + .05 * t; a, b = (np.column_stack([X * k, v, 0 * X + z]) for v in (low, lid)); Q = np.stack([a[:-1], a[1:], b[1:], b[:-1]], 1); m.quads('paint', Q if k > 0 else Q[:, ::-1], (.86, .85, .80))
                disc(m, 'paint', .48 * k, .03, .118, blue, z + .004, 12, .135); disc(m, 'paint', .48 * k, .03, .055, (.01, .01, .02), z + .008, 8, .135)
                ribbon(m, 'paint', np.column_stack([X * k, lid + .02])[::k], .075, (.42, .05, .03), z + .012); ribbon(m, 'paint', np.column_stack([X * k, low - .012])[::k], .03, blue, z + .01)
                ribbon(m, 'paint', [(.08 * k, .28), (.26 * k, .41), (.52 * k, .45), (.78 * k, .38), (.95 * k, .24)][::k], .10, blue, z + .006); f.quads('paint', [[[.5 * k - .4, .26, z], [.5 * k + .4, .26, z], [.5 * k + .4, .44, z], [.5 * k - .4, .44, z]], [[.5 * k - .3, -.08, z], [.5 * k + .3, -.08, z], [.5 * k + .3, .13, z], [.5 * k - .3, .13, z]]], blue)
            ribbon(m, 'paint', [(.0, -.02), (-.03, -.16), (-.03, -.30), (.02, -.42), (.12, -.44), (.17, -.36), (.12, -.29), (.05, -.32)], .055, blue, z + .006); disc(m, 'paint', 0, .46, .07, (.55, .05, .03), z + .006)
            m.quads('brass', [[[-.75, .84, 1.16], [.75, .84, 1.16], [.42, 1.55, 1.02], [-.42, 1.55, 1.02]]], gold); disc(m, 'paint', 0, 1.1, .16, (.55, .05, .03), 1.17)
    p = [(.92, 7.36)]
    for i in range(13): r, y = .92 - .055 * i, 7.36 + .235 * i; p += [(r, y + .15), (r - .075, y + .165), (r - .07, y + .235)]
    m.lathe('brass', p, gold, 14, False); f.lathe('paint', [(.92, 7.36), (.2, 10.4), (.62, 10.45), (.6, 10.7), (.05, 11.9)], gold, 8)
    m.lathe('brass', [(.2, 10.4), (.62, 10.38), (.66, 10.5), (.60, 10.74), (.3, 10.86), (.12, 10.9), (.17, 11.1), (.05, 11.35), (.04, 11.9), (0, 12.)], gold, 14); m.lathe('cloth', [(.62, 10.08), (.64, 10.4)], (.60, .06, .04), 14)
    for i, a in enumerate(np.arange(8) * math.pi / 4 + .39): r = 8.1; b = np.array([math.sin(a) * r, 2.5, math.cos(a) * r]); s.flags((0, 10.7, 0), b, 1.1, .42, .52, i); s.beam('wood', b * [1, 0, 1] + [0, -1.2, 0], b + [0, .5, 0], .11, W * 2.2, sides=6)
    for i in range(4):                                                        # prayer wheels under a small roof on each side; the front keeps a place for lamps and flowers
        with m.pen(0, 0, 0, i * math.pi / 2), d.pen(0, 0, 0, i * math.pi / 2):
            X = [x for x in np.arange(-4.6, 4.7, .92) if i or abs(x) > 1.3]
            for x in X:
                with d.pen(x, 0, 5.95): d.lathe('brass', [(0, .06), (.23, .06), (.25, .12), (.21, .16), (.21, .5), (.25, .54), (.23, .6), (0, .62)], (.62, .34, .07), 9, False); d.lathe('paint', [(.215, .24), (.222, .33), (.215, .42)], (.50, .05, .04), 9); d.beam('metal', (0, -.1, 0), (0, .72, 0), .04, IRON, sides=4, caps=False)
            for a, b in ((-5.2, 5.2),) if i else ((-5.2, -1.4), (1.4, 5.2)): m.quads('tile', [[[a, .72, 6.32], [b, .72, 6.32], [b, .98, 5.6], [a, .98, 5.6]]], (.34, .125, .075)); m.box('wood', (a, .66, 6.22), (b, .74, 6.32), W * 2.); m.box('stone', (a, -.9, 5.6), (b, .02, 6.3), (.36, .33, .29), 1.2, 'DB')
    m.box('stone', (-1.2, -.6, 5.6), (1.2, .5, 6.3), (.36, .33, .29), .6, 'DB')
    for x in np.linspace(-1, 1, 9): d.ball('brass', (x, .55, 6.05), (.07, .05, .07), (.62, .34, .07), 7, 4)
    for x in (-1.5, 1.5): marigold(d, x, 0, 6.6, 1.2)
    for i in range(4): c, k = math.cos(i * math.pi / 2), math.sin(i * math.pi / 2); T = lambda x, z: (x * c + z * k, 0, -x * k + z * c); m.foot(T(-5.4, 6.45), T(-1.6, 6.45), 4); m.foot(T(1.6, 6.45), T(5.4, 6.45), 4)
    write('stupa', [m, d, f, s, solid('Stupa', [((-6.3, -1, -6.3), (6.3, 1., 6.3)), ((-4.9, 0, -4.9), (4.9, 1.8, 4.9)), ((-3.9, 0, -3.9), (3.9, 5, 3.9))])], reach=4., cell=.14)

GLASSES = ((1, -4.1, .47), (-1, -3.3, .47), (1, -2.45, .62))        # side, how far down the tube, how far from its middle: also in tools/village_scene.gd
def telescope():
    """nobody knows who built it: stone turning table, two arms, a brass tube of thirteen metres, teal glass that has gone dark"""
    start(411); m, d, f = M('Telescope_to420'), M('Detail_to80_noshadow'), M('Far_from420_noshadow'); tube = M('Tube_to170'), M('Rivets_to80_noshadow'), M('Fartube_from170'); br, old, stone = (.62, .36, .10), (.42, .27, .10), (.26, .26, .25); tilt = -math.radians(52)
    for i, (r, y) in enumerate(((4.5, .32), (3.85, .64), (3.2, .96))): m.lathe('stone', [(r, -1. if i == 0 else y - .34), (r, y - .06), (r - .07, y), (0, y)], vary(stone, 1, .06)[0], 10, False); f.lathe('paint', [(r, y - .9), (r, y), (0, y)], stone, 6)
    for r in (2.95, 2.5): m.lathe('brass', [(r - .09, .965), (r, .985), (r + .09, .965)], old, 32)
    for i in range(12): a = i * math.pi / 6; d.beam('brass', (math.sin(a) * 2.55, .97, math.cos(a) * 2.55), (math.sin(a) * 2.9, .97, math.cos(a) * 2.9), .1, old, h=.03)
    m.lathe('paint', [(2.0, .95), (2.0, 1.25), (1.85, 1.35), (0, 1.35)], br, 20, False)
    for k in np.arange(28) * 2 * math.pi / 28: m.beam('brass', (math.sin(k) * 1.95, 1.12, math.cos(k) * 1.95), (math.sin(k) * 2.16, 1.12, math.cos(k) * 2.16), .24, br, h=.2, w2=.75)
    for x in (-1.62, 1.62):                                                   # two arms, each of two stone legs
        for z in (-1.05, 1.05): m.beam('stone', (x * 1.03, 1.2, z), (x, 5.1, z * .16), .62, stone, w2=.72); f.beam('paint', (x * 1.03, 1.2, z), (x, 5.1, z * .16), .6, stone, caps=False)
        m.box('brass', (x - .3, 2.9, -.75), (x + .3, 3.12, .75), old); m.box('stone', (x - .34, 4.7, -.42), (x + .34, 5.75, .42), np.array(stone) * 1.15, .6)
        with m.pen(x + .36 * np.sign(x), 5.2, 0, math.pi / 2): gear(m, 1.15 if x > 0 else .8, .16, 22 if x > 0 else 16, br, 'paint')
    m.beam('brass', (-2.1, 5.2, 0), (2.1, 5.2, 0), .34, old, sides=8)
    with m.pen(2.1, 3.62, 0, math.pi / 2): gear(m, .46, .16, 10, old, spokes=4)
    base, (m, d, f) = (m, d, f), tube                                          # it turns a little when it finds the place, so it is a model of its own; 0 is its axle
    with m.pen(0, 0, 0, 0, tilt), d.pen(0, 0, 0, 0, tilt), f.pen(0, 0, 0, 0, tilt):        # y runs along the tube, up to the sky
        P = [(0, -5.3), (.30, -5.3), (.36, -5.1), (.30, -4.7), (.46, -4.6), (.46, -2.7), (.60, -2.6), (.60, -2.3), (.74, -2.2), (.74, -.7), (.95, -.55), (.95, .55), (.82, .7), (.96, .85), (.96, 5.3), (1.12, 5.5), (1.30, 7.1), (1.38, 7.15), (1.38, 7.45), (1.2, 7.45), (1.14, 6.9)]
        m.lathe('paint', P, lambda p: np.array(br) * (.72 + .5 * np.clip(np.sin(p[:, 1:2] * 2.1 + p[:, :1] * 3) * .5 + .5, 0, 1)), 18, True); f.lathe('paint', [P[i] for i in (0, 1, 3, 5, 7, 9, 10, 11, 12, 14, 15, 16, 18)], br, 12); [f.lathe('paint', [(r, y - .1), (r + .06, y), (r, y + .1)], old, 12) for y, r in ((-.6, .99), (2.2, 1.0), (3.9, 1.0), (5.35, 1.07))]
        for y, r in ((-2.45, .64), (-.6, .99), (.6, .99), (2.2, 1.0), (3.9, 1.0), (5.35, 1.07)):
            m.lathe('brass', [(r - .06, y - .12), (r + .05, y - .1), (r + .05, y + .1), (r - .06, y + .12)], old, 18, False); [d.ball('brass', (math.cos(a) * (r + .05), y, math.sin(a) * (r + .05)), .045, br, 5, 3) for a in np.arange(0, 6.28, .52)]
        m.lathe('glass', [(1.15, 6.95), (.85, 7.2), (.45, 7.34), (0, 7.38)], TEAL, 16); f.lathe('paint', [(1.2, 7.3), (0, 7.4)], TEAL, 8)
        for y in (1.1, 1.5, 1.9, 2.6, 3.0, 3.4):                              # a row of small windows along its back
            with m.pen(0, y, .97): m.ball('glass', (0, 0, 0), (.12, .12, .06), TEAL, 8, 4); [m.beam('brass', (math.cos(a) * .14, math.sin(a) * .14, 0), (math.cos(a + .8) * .14, math.sin(a + .8) * .14, 0), .05, old, sides=4, caps=False) for a in np.arange(0, 6.28, .785)]
        m.beam('paint', (.0, .9, 1.25), (0, 4.8, 1.25), .3, br, sides=9, smooth=True); [m.beam('brass', (0, y, .8), (0, y, 1.3), .14, old, sides=6) for y in (1.3, 4.4)] ; m.ball('glass', (0, 4.8, 1.25), (.13, .05, .13), TEAL, 8, 4)      # a small finder on top
        for x in (-.62, .62): m.beam('brass', (x, -2.6, 0), (x * 1.6, -4.3, 0), .1, old, sides=5); m.ball('metal', (x * 1.65, -4.45, 0), .34, IRON, 9, 6)
        for _ in range(16): a, y = G.normal(1.57, .55), G.uniform(-4, 6.8); r = np.interp(y, [-5, -2.6, -.6, 5.3, 7.1], [.46, .6, .95, .96, 1.3]); k = G.uniform(.18, .5); m.clump((math.cos(a) * r, y, math.sin(a) * r), (k * .9, k * 1.4, k * .5), (.10, .16, .035), 7, 4, 6, .1)
        for _ in range(9): a, y = G.uniform(.2, 2.9), G.uniform(-3, 6.5); c = np.array([math.cos(a) * 1., y, math.sin(a) * 1.]); d.leaves(c + G.normal(0, .16, (12, 3)), .12, (.09, .17, .04))
        for s, y, r in GLASSES:                                               # three glasses low on its sides, for whoever climbs up to them
            with m.pen(s * r, y, 0, s * math.pi / 2), d.pen(s * r, y, 0, s * math.pi / 2): [d.beam('brass', (math.cos(k) * .22, math.sin(k) * .22, .06), (math.cos(k + .449) * .22, math.sin(k + .449) * .22, .06), .07, br, h=.16, caps=False) for k in np.arange(0, 6.28, .449)]; m.ball('glass', (0, 0, .05), (.20, .20, .07), TEAL, 9, 4)
    m, d, f = base
    e = np.array([0, 5.2 - 5.4 * math.cos(-tilt), 5.4 * math.sin(-tilt)])      # the eye piece; below it a seat for grown-ups and one the size of a cat
    m.box('stone', (-.5, .3, e[2] + .55), (.5, .95, e[2] + 1.15), (.31, .30, .28), .5, 'D'); m.box('cloth', (-.45, .95, e[2] + .6), (.45, 1.05, e[2] + 1.1), (.16, .05, .10)); m.box('stone', (.72, .3, e[2] + .4), (1.1, 1.12, e[2] + .78), (.31, .30, .28), .5, 'D'); m.box('cloth', (.75, 1.12, e[2] + .43), (1.07, 1.2, e[2] + .75), (.44, .26, .05))
    for i in range(3): m.slab('stone', (0, .22 - .1 * i, 4.75 + .55 * i), .8, .36, .3, (.30, .30, .27), 0, 7, .1)
    for i in range(7): a = i * .9 + .4; m.foot((math.sin(a) * 4.7, 0, math.cos(a) * 4.7), (math.sin(a + .75) * 4.7, 0, math.cos(a + .75) * 4.7), 5); m.rock('stone', (math.sin(a) * 5.4, .1, math.cos(a) * 5.4), G.uniform(.2, .5, 3), stone, .4, 7, 4)
    box = solid('Telescope', [((x - .35, 1, -1.3), (x + .35, 5.7, 1.3)) for x in (-1.62, 1.62)] + [((-.5, 0, e[2] + .5), (.5, 1.05, e[2] + 1.15)), ((.7, 0, e[2] + .4), (1.12, 1.2, e[2] + .8))])
    for r, y in ((4.5, .32), (3.85, .64), (3.2, .96), (2., 1.35)): box.lathe('paint', [(r, -1.), (r, y), (0, y)], (1, 1, 1), 10, False)          # round like the stone: a square's corner would stand in front of the half steps
    for i in range(3):                                                        # half steps, so that you can walk up to the turning table
        for o in (m, box):
            with o.pen(0, 0, 0, -.75): q = 4.36 - .62 * i; o.box('stone' if o is m else 'paint', (-.75, -.8 if i == 0 else .32 * i - .1, q - .3), (.75, .32 * i + .16, q + .34), np.array(stone) * 1.1, .7, 'D')
    write('telescope', [m, d, f, box], reach=4., cell=.13); write('telescope_tube', list(tube), ground=None, reach=2., cell=.13)
    g = M('Awake_to420_noshadow')                                             # the same glass, lit; shown when lamp 106 burns
    with g.pen(0, 0, 0, 0, tilt): g.lathe('glow', [(1.16, 7.0), (.86, 7.25), (.45, 7.39), (0, 7.43)], (.10, .95, .85), 16); [g.ball('glow', (0, y, .985), (.125, .125, .065), (.10, .95, .85), 8, 4) for y in (1.1, 1.5, 1.9, 2.6, 3.0, 3.4)]; g.ball('glow', (0, 4.82, 1.25), (.135, .055, .135), (.10, .95, .85), 8, 4)
    for s, y, r in GLASSES:
        with g.pen(0, 0, 0, 0, tilt), g.pen(s * r, y, 0, s * math.pi / 2): g.ball('glow', (0, 0, .052), (.202, .202, .072), (.10, .95, .85), 12, 5)
    write('telescope_awake', [g], ao=False)

def mine():
    """the mouth of the old coal mine, held by timber; it goes three metres in, then boards"""
    start(421); m, d, f = M('Mine_to260'), M('Tools_to60_noshadow'), M('Far_from260_noshadow'); rk = (.20, .17, .16); T = W * 1.8
    for x, y, z, r in ((-2.7, 1., -1.6, (1.5, 2.1, 1.7)), (2.8, .9, -1.7, (1.6, 1.9, 1.8)), (-1.2, 3.6, -2., (1.9, 1.25, 1.7)), (1.4, 3.5, -2.1, (2., 1.2, 1.7)), (-4.2, .3, -2.4, (1.5, 1.3, 1.6)), (4.4, .3, -2.6, (1.6, 1.4, 1.7)), (0, 3.4, -3.6, (3.2, 1.9, 1.6)), (-3.2, 1.6, -3.6, (1.9, 2.2, 1.6)), (3.3, 1.5, -3.8, (1.9, 2.1, 1.6))): m.rock('stone', (x, y, z), r, rk, .22, 9, 6); f.rock('paint', (x, y, z), r, rk, .2, 6, 3)
    dark = lambda p: np.array((.10, .08, .07)) * np.clip(1 + p[:, 2:3] / 2.6, .02, 1); a, h, z = 1.25, 2.45, -3.1
    for q in ([[-a, 0, z], [-a, 0, .1], [-a, h, .1], [-a, h, z]][::-1], [[a, 0, z], [a, 0, .1], [a, h, .1], [a, h, z]], [[-a, h, z], [a, h, z], [a, h, .1], [-a, h, .1]], [[-a, .02, .1], [a, .02, .1], [a, .02, z], [-a, .02, z]], [[-a, 0, z], [a, 0, z], [a, h, z], [-a, h, z]]):
        q = np.array(q, float); t = np.linspace(0, 1, 5)
        for i in range(4): L = lambda k: (q[0] * (1 - k) + q[1] * k, q[3] * (1 - k) + q[2] * k); (p0, p3), (p1, p2) = L(t[i]), L(t[i + 1]); m.quads('paint', [[p0, p1, p2, p3]], dark, both=True)
    for z in (.05, -1.35, -2.6):
        for s in (-1, 1): m.beam('wood', (s * 1.12, -.3, z), (s * .98, 2.3, z), .27 if z > 0 else .22, T if z > 0 else T * .5, sides=7)
        m.beam('wood', (-1.5, 2.42, z), (1.5, 2.42, z), .3 if z > 0 else .22, T * 1.1 if z > 0 else T * .5, sides=7)
    for y, t in ((.75, .14), (1.35, -.1), (1.9, .08)): m.beam('wood', (-1.1, y - t, -2.45), (1.1, y + t, -2.45), .24, W * 1.2, h=.05)
    f.quads('paint', [[[-a, 0, .1], [a, 0, .1], [a, h, .1], [-a, h, .1]]], DARK); m.box('wood', (-.62, 2.62, .1), (.62, 2.98, .16), W * 2.8, .4)
    disc(m, 'paint', 0, 2.8, .1, (.62, .34, .04), .17); [m.beam('paint', (0, 2.8, .165), (math.cos(k) * .17, 2.8 + math.sin(k) * .17, .165), .03, (.62, .34, .04), h=.01) for k in np.arange(0, 6.28, .785)]      # a lamp painted over the door
    for z in np.arange(-2.6, 9.3, .72): m.box('wood', (-.72, -.04, z - .1), (.72, .06, z + .1), vary(W * 1.3, 1, .15)[0], skip='D')
    for s in (-1, 1): m.box('metal', (s * .45 - .035, .06, -2.9), (s * .45 + .035, .16, 9.4), RUST, 2., 'D')
    m.box('wood', (-.85, -.1, 9.3), (.85, .55, 9.55), W * 1.6)
    for p, r, n in (((-4.2, 0, 3.6), 2., 46), ((3.8, 0, 5.4), 1.3, 24)):       # heaps of coal and stone
        with m.pen(*p): m.lathe('stone', [(r, -.2), (r * .8, .3), (r * .45, .72), (0, .95)], (.075, .068, .078), 9, False)
        for _ in range(n): a, k = G.random() * 6.28, G.random() ** .6; m.rock('stone', (p[0] + math.cos(a) * r * k, .95 * (1 - k) ** .9 + .05, p[2] + math.sin(a) * r * k), G.uniform(.1, .24, 3), vary((.085, .078, .088), 1, .25)[0], 0, 5, 3)
    with d.pen(1.95, 0, .9, .3): d.beam('wood', (0, 0, 0), (.1, 1.05, -.5), .05, W * 2.6, sides=5); d.beam('metal', (-.32, .92, -.42), (.1, 1.08, -.5), .06, IRON, w2=.3); d.beam('metal', (.1, 1.08, -.5), (.5, .9, -.46), .06, IRON, w2=.3); d.beam('wood', (.35, 0, .1), (.4, 1.2, -.45), .045, W * 2.8, sides=5); d.box('metal', (.22, 0, .02), (.5, .34, .08), IRON)
    with d.pen(-1.95, 0, .8): d.lathe('wood', [(0, 0), (.3, 0), (.36, .4), (.3, .8), (0, .8)], W * 2., 10, False); [d.lathe('metal', [(r + .005, y), (r + .02, y + .03), (r + .005, y + .06)], IRON, 10) for r, y in ((.325, .12), (.32, .62))]
    m.foot((-5.2, 0, -.6), (-3.2, 0, .3), 5); m.foot((3.2, 0, .2), (5.4, 0, -.8), 5); [m.clump((G.uniform(-3, 3), 4.4 + G.normal(0, .2), -2 + G.normal(0, .6)), (G.uniform(.4, .8), .3, .5), (.09, .15, .035), 7, 4, 7, .12) for _ in range(6)]
    write('mine_mouth', [m, d, f, solid('Mine', [((-5.6, -1, -5), (-1.15, 4, .2)), ((1.15, -1, -5), (5.8, 4, .2)), ((-1.2, 2.4, -5), (1.2, 5, .1)), ((-1.2, 0, -3.2), (1.2, 2.5, -2.4)), ((-5.6, 0, 2.2), (-2.8, .7, 5)), ((2.9, 0, 4.5), (4.7, .6, 6.3)), ((-.85, 0, 9.3), (.85, .55, 9.55))])], cell=.13, reach=4.)
    start(422); m = M('Cart_to120'); q = lambda w, l, y: np.array([[-w, y, l], [w, y, l], [w, y, -l], [-w, y, -l]]); A, B = q(.42, .62, .42), q(.62, .85, 1.12)
    for i in range(4): j = (i + 1) % 4; m.quads('metal', [[A[i], A[j], B[j], B[i]]], vary(RUST, 1, .1)[0]); m.quads('metal', [[B[j] * [.9, 1, .9], B[i] * [.9, 1, .9], A[i], A[j]]], np.array(RUST) * .4); m.beam('metal', B[i], B[j], .08, np.array(RUST) * 1.3)
    m.box('wood', (-.4, .3, -.72), (.4, .42, .72), W * 1.4)
    for x in (-.45, .45):
        for z in (-.42, .42):
            with m.pen(x, .36, z, math.pi / 2): gear(m, .2, .09, 10, IRON, 'metal', 4)
    [m.rock('stone', (G.normal(0, .22), 1.02 + G.uniform(0, .18), G.normal(0, .32)), G.uniform(.1, .2, 3), (.08, .073, .083), 0, 5, 3) for _ in range(22)]; write('mine_cart', [m, solid('Cart', [((-.6, 0, -.85), (.6, 1.15, .85))])], reach=1.5, cell=.06)

def hut(name, seed, w, d, wall=STONE, planks=False, mat='slate', c=SLATE, rise=1.3, h=2.05, moss=.15, paint=(.05, .17, .21), stones=False):
    """one room for work in the hills. planks: wooden walls; mat metal: rusty sheets; stones: heavy stones hold the roof"""
    start(seed); m, n, f = M('Hut_to150'), M('Detail_to45_noshadow'), M('Far_from150_noshadow'); m.box('stone', (-w / 2 - .25, -1.6, -d / 2 - .25), (w / 2 + .25, .16, d / 2 + .8), (.25, .23, .21), 1.2, 'D'); f.box('paint', (-w / 2, -1.6, -d / 2), (w / 2, h + .1, d / 2), wall, skip='D')
    for x, z, yaw, L in ((-w / 2, d / 2, 0., w), (w / 2, d / 2, math.pi / 2, d), (w / 2, -d / 2, math.pi, w), (-w / 2, -d / 2, -math.pi / 2, d)):
        a, b = L * .3 - .5, L * .72
        with m.pen(x, .16, z, yaw), n.pen(x, .16, z, yaw):
            holes = [(a - .4, 0, a + 1.4, 2.2), (b - .7, .6, b + .7, 1.9)] if yaw == 0 else []
            if planks:
                e = 0.; m.face('wood', (0, 0, -.02), (L, 0, 0), (0, h, 0), np.array(wall) * .6, 1.2)
                while e < L: k = min(G.uniform(.2, .34), L - e); m.box('wood', (e + .012, 0, 0), (e + k - .012, h + G.uniform(-.02, .03), .05), vary(wall, 1, .15)[0], skip='BUD') if not any(p - .05 < e + k and e < q + .05 for p, _, q, _ in ((a, 0, a + 1, 0),) if yaw == 0) else None; e += k
            else: m.face('stone', (0, 0, 0), (L, 0, 0), (0, h, 0), np.array(wall) * .6, 1.2); m.stones(L, h, wall, size=.5, holes=holes)
            if yaw == 0: door(m, n, a, 1., 1.8, paint, False); window(m, n, b - .35, .85, .7, .75, 1, False, paint=paint)
    for x, o in ((w / 2, 1), (-w / 2, -1)): gable(m, 'wood' if planks else 'stone', x, d, h + .16, rise, np.array(wall) * .8, o)
    roof(m, mat, c, w, d, h + .16, rise, .55, .5, moss=moss, sag=.1); farroof(f, np.array(c), w, d, h + .16, rise, .55, .5)
    if stones: [m.rock('stone', (x, h + .16 + rise - abs(z) * rise / (d / 2) + .2, z), G.uniform(.15, .27, 3), STONE, .2, 6, 4) for z in (-d * .4, d * .4, -d * .12, d * .12) for x in np.arange(-w / 2, w / 2 + .1, .95) + G.normal(0, .1)]
    m.beam('metal', (w * .3, h + .8, -d * .22), (w * .3, h + rise + .85, -d * .22), .2, IRON, sides=7)
    m.foot((-w / 2 - .3, 0, d / 2 + .85), (w / 2 + .3, 0, d / 2 + .85), 5); m.foot((w / 2 + .3, 0, d / 2), (w / 2 + .3, 0, -d / 2), 4); m.foot((-w / 2 - .3, 0, -d / 2), (-w / 2 - .3, 0, d / 2), 4)
    write(name, [m, n, f, solid('Hut', [((-w / 2 - .25, -1.6, -d / 2 - .25), (w / 2 + .25, .16, d / 2 + .8)), ((-w / 2, .1, -d / 2), (w / 2, h + rise * .6, d / 2 + .1))])], crooked=seed, cell=.1)
def huts():
    hut('hut_miner_1', 431, 4.6, 3.6, mat='metal', c=(.30, .15, .09), rise=.95, paint=(.05, .22, .42)); hut('hut_miner_2', 432, 4.0, 3.3, wall=W * 2.3, planks=True, mat='metal', c=(.20, .22, .23), rise=.9, paint=(.42, .05, .04)); hut('hut_honey', 433, 4.4, 3.6, wall=W * 2.6, planks=True, mat='wood', c=(.24, .17, .11), rise=1.6, paint=(.62, .34, .04), moss=.25)
    hut('hut_yak', 434, 5.2, 3.8, wall=(.33, .30, .27), mat='wood', c=(.25, .20, .15), rise=1.0, h=1.9, paint=(.40, .13, .04), stones=True, moss=.1); hut('hut_wood', 435, 4.2, 3.4, wall=W * 2., planks=True, mat='wood', c=(.20, .14, .09), rise=1.5, paint=(.07, .22, .06), moss=.35)

def kiln():
    """a dome of earth where wood becomes charcoal"""
    start(441); m, d = M('Kiln_to200'), M('Coal_to60_noshadow'); m.lathe('earth', [(2.3, -.4), (2.2, .4), (1.9, 1.1), (1.35, 1.7), (.6, 2.05), (.32, 2.1), (.3, 2.3), (.2, 2.3), (.18, 1.9)], stain((.33, .19, .11), 0, .9, dirt=(.08, .06, .055), k=.7), 13); [m.rock('stone', (math.sin(a) * 2.25, .1, math.cos(a) * 2.25), G.uniform(.2, .38, 3), STONE, .15, 6, 4) for a in np.arange(.5, 5.9, .42)]
    with m.pen(0, 0, 2.0): m.box('stone', (-.75, -.2, -.5), (-.42, 1.1, .3), (.2, .17, .15), .4); m.box('stone', (.42, -.2, -.5), (.75, 1.1, .3), (.2, .17, .15), .4); m.box('stone', (-.85, 1.05, -.5), (.85, 1.38, .34), (.22, .19, .17), .4); m.quads('paint', [[[-.42, 0, .05], [.42, 0, .05], [.42, 1.06, .05], [-.42, 1.06, .05]]], DARK)
    firewood(m, 2.6, -.6, 1.7, 1.1, .8); firewood(m, -4.4, .3, 1.7, .8, .8)
    with m.pen(-1.9, 0, 2.7): m.lathe('stone', [(.95, -.1), (.6, .28), (0, .5)], (.05, .045, .05), 9, False); [d.beam('paint', (a, .5 * (1 - b) + .03, c), (a + G.normal(0, .15), .5 * (1 - b) + .06, c + G.normal(0, .15)), .09, vary((.05, .045, .05), 1, .3)[0], sides=5) for b in G.random(24) ** .6 for a, c in ((lambda t: (math.cos(t) * .9 * b, math.sin(t) * .9 * b))(G.random() * 6.28),)]
    for x, z in ((1.7, 2.7), (2.15, 2.4), (1.95, 3.1)):
        with m.pen(x, 0, z, G.random() * 6): m.lathe('cloth', [(0, 0), (.27, 0), (.32, .3), (.26, .58), (.1, .66), (.15, .74), (0, .72)], vary((.26, .21, .14), 1, .1)[0], 9)
    d.beam('wood', (.95, .02, 2.2), (.6, 1.7, 1.6), .05, W * 2.6, sides=5); m.foot((-2.4, 0, -1.6), (2.4, 0, -1.8), 5); write('charcoal_kiln', [m, d, solid('Kiln', [((-1.9, 0, -1.9), (1.9, 2, 1.9)), ((2.5, 0, -1.1), (4.4, 1.1, -.1)), ((-4.5, 0, -.2), (-2.6, .8, .8))])], cell=.1)

def fort():
    """walls that nobody has mended for two hundred years. Local -x is the gate side"""
    start(451); m, f = M('Fort_to170'), M('Far_from170_noshadow'); c = (.31, .27, .23); B = []; R = 6.6
    def wall(p, q, tops, t=.55):
        p, q = np.array(p, float), np.array(q, float); L = np.linalg.norm(q - p); u = (q - p) / L; yaw = math.atan2(-u[1], u[0]); n = len(tops); k = L / n
        with m.pen(p[0], 0, p[1], yaw), f.pen(p[0], 0, p[1], yaw):
            for i, h in enumerate(tops):
                if h > .1: block(m, (i * k, -1.2, -t), ((i + 1) * k + .02, h, t), vary(c, 1, .06)[0], .78); f.box('paint', (i * k, -1, -t), ((i + 1) * k, h, t), c, skip='D'); a, b = p + u * i * k, p + u * (i + 1) * k; B.append(((min(a[0], b[0]) - t * abs(u[1]), -1, min(a[1], b[1]) - t * abs(u[0])), (max(a[0], b[0]) + t * abs(u[1]), h, max(a[1], b[1]) + t * abs(u[0]))))
                if h > 1 and G.random() < .6: m.clump(((i + .5) * k, h + .05, 0), (.55, .22, .5), (.09, .15, .035), 7, 4, 7, .12)
    wall((-R, -R), (-R, -1.6), (4.6, 4.2, 3.9, 3.6)); wall((-R, 1.6), (-R, R), (3.4, 3.2, 1.9, .9)); wall((-R, R), (R, R), (.7, .4, 0, .6, 1.4, 2.1, 1.3, .5)); wall((R, R), (R, -R), (.5, .3, .9, 0, 0, 1.2, 2.4, 3.)); wall((R, -R), (-R, -R), (2.9, 2.2, 2.7, 1.6, 2.3, 3.1, 3.9, 4.4))
    for s in (-1, 1): block(m, (-R - .8, -1, s * 1.6 - .55), (-R + .8, 3.6, s * 1.6 + .55), np.array(c) * 1.12, .7); B.append(((-R - .8, -1, s * 1.6 - .55), (-R + .8, 3.6, s * 1.6 + .55)))
    a = np.linspace(0, math.pi, 8)                                            # the arch still stands
    for p, q in zip(a[:-1], a[1:]): g = lambda k, r: (3.1 + math.sin(k) * r, math.cos(k) * r); O = [(-R + .75, *g(p, 1.1)), (-R + .75, *g(q, 1.1)), (-R + .75, *g(q, 2.)), (-R + .75, *g(p, 2.))]; I = [(-x - 2 * R, y, z) for x, y, z in O]; K = vary(np.array(c) * 1.2, 1, .1)[0]; m.quads('stone', [O[::-1], I, [O[0], O[1], I[1], I[0]], [O[2], O[3], I[3], I[2]], [O[0], O[3], I[3], I[0]][::-1], [O[1], O[2], I[2], I[1]]], K, both=True)
    for i, k in enumerate(np.arange(10) * math.pi / 5):                       # a round tower in one corner, open to the sky
        h = (6.4, 6.1, 5.2, 4.1, 3.3, 3.6, 4.6, 5.4, 6.2, 6.6)[i]; x, z = -R + math.cos(k) * 2.1, -R + math.sin(k) * 2.1
        with m.pen(x, 0, z, -k + math.pi / 2), f.pen(x, 0, z, -k + math.pi / 2): block(m, (-.72, -1.2, -.3), (.72, h, .3), vary(c, 1, .08)[0], .8); f.box('paint', (-.72, -1, -.3), (.72, h, .3), c, skip='D')
    B.append(((-R - 2.3, -1, -R - 2.3), (-R + 2.3, 6, -R + 2.3)))
    for _ in range(46): a, r = G.random() * 6.28, G.uniform(3, 9); w = G.uniform(.18, .55); m.rock('stone', (math.cos(a) * r, w * .3, math.sin(a) * r), (w, w * .7, w * .9), vary(c, 1, .12)[0], .35, 6, 4)
    for x, z in ((-R, -4), (3, -R), (-R - 1.6, -R + 1), (R, -5)):
        for i in range(8): r = G.uniform(.3, .6); m.clump((x + G.normal(0, .5), .2 + i * .38, z + G.normal(0, .5)), (r, r, r), (.075, .14, .035), 7, 4, 7, .14)
    for a, b in (((-R - .7, 0, -4), (-R - .7, 0, -2)), ((-R - .7, 0, 2.4), (-R - .7, 0, 6)), ((-5, 0, R + .7), (5, 0, R + .7))): m.foot(a, b, 6)
    m.rock('stone', (1.4, .25, .6), (.7, .32, .55), (.30, .28, .25), .2, 8, 4); write('old_fort', [m, f, solid('Fort', B)], cell=.16, reach=4.)

def mani():
    """a long wall of prayer stones, wide enough to walk round, always with the wall on your right"""
    start(461); m, d, f = M('Mani_to220'), M('Slates_to70_noshadow'), M('Far_from220_noshadow'); L = 5.; block(m, (-L, -.7, -.75), (L, 1.25, .75), (.33, .30, .27), .55); m.box('stone', (-L - .12, 1.25, -.87), (L + .12, 1.36, .87), (.36, .33, .30), 1.3); f.box('paint', (-L, -.7, -.8), (L, 1.4, .8), (.33, .30, .27), skip='D')
    for s in (0, 1):
        with m.pen(0, 0, 0, s * math.pi), d.pen(0, 0, 0, s * math.pi):
            m.box('stone', (-L, -.5, .7), (L, .16, 1.15), (.30, .28, .26), 1.2, 'D')
            for i in range(6): x = -4.05 + i * 1.62; q = [[x - .58, .16, 1.04], [x + .58, .16, 1.04], [x + .52, 1.2, .82], [x - .52, 1.2, .82]]; m.quads('slate', [q], vary((.16, .17, .19), 1, .08)[0]); m.quads('slate', [[q[1], [x + .58, .16, .9], [x + .52, 1.2, .7], q[2]], [[x - .58, .16, .9], q[0], q[3], [x - .52, 1.2, .7]], [q[3], q[2], [x + .52, 1.2, .7], [x - .52, 1.2, .7]]], (.12, .125, .14))
            m.foot((-L, 0, 1.2), (L, 0, 1.2), 9)
    for i in range(24): x = -L + .3 + i * .41; d.slab('slate', (x, 1.42 + G.uniform(0, .1), G.normal(0, .3)), .3, .22, .06, vary((.20, .20, .21), 1, .15)[0], G.random() * 6, 6, .2)
    for x in (-3.4, .2, 3.1): m.rock('stone', (x, 1.5, 0), (.3, .22, .28), (.4, .38, .34), 0, 7, 4); m.rock('stone', (x + .03, 1.78, 0), (.2, .14, .19), (.36, .34, .31), 0, 7, 4)
    for x in (-L - .9, L + .9): m.beam('wood', (x, -.4, 0), (x, 4.4, 0), .1, BAMBOO, sides=6, w2=.6)
    n = M('Flags_to220_noshadow'); n.flags((-L - .9, 4.3, 0), (L + .9, 4.3, 0), .7, .42, .5); write('mani_wall', [m, d, n, f, solid('Mani', [((-L - .1, -.7, -1.15), (L + .1, 1.5, 1.15))])], cell=.1)

def ping():
    """the swing of Dashain: four long bamboos tied at the top, cut together and taken down again after the feast"""
    start(471); m, d = M('Swing_to200'), M('Leaves_to90_noshadow'); H = 8.4
    for s in (-1, 1):
        for z in (-1, 1): a, b = np.array([s * 2.5, -.5, z * 2.3]), np.array([s * 1.05, H, 0]); u = (b - a); m.beam('wood', a, b + u * .13, .17, (.36, .33, .10), sides=7, w2=.55, smooth=True); [m.beam('wood', a + u * t, a + u * (t + .008), .2 - .07 * t, (.24, .22, .07), sides=7, caps=False) for t in np.arange(.12, .95, .11)]; e = b + u * .13; d.leaves(e + G.normal(0, .3, (16, 3)), .24, (.16, .25, .05), slim=.18)
        m.beam('cloth', (s * 1.05, H - .22, 0), (s * 1.05, H + .24, 0), .3, (.50, .42, .26), sides=7)
    m.beam('wood', (-1.6, H, 0), (1.6, H, 0), .17, (.34, .30, .10), sides=7)
    for s in (-1, 1): m.beam('cloth', (s * .34, H - .1, 0), (s * .34, H + .12, 0), .22, (.50, .42, .26), sides=6)
    for i, t in enumerate(np.linspace(0, 1, 13)): d.ball('paint', (-1.0 + 2. * t, H - .05 - .55 * math.sin(t * math.pi), .1), .09, FLOWERS[i % 2], 6, 3)
    m.slab('earth', (0, .03, 0), 1.3, 1.9, .05, (.33, .21, .13), 0, 10, .15); write('swing', [m, d, solid('Swing', [((s * 2.2 - .25, 0, z * 1.95 - .25), (s * 2.2 + .25, 2.2, z * 1.95 + .25)) for s in (-1, 1) for z in (-1, 1)])], cell=.09)
    start(472); m = M('Hangs_to200'); [m.beam('cloth', (s * .34, 0, 0), (s * .3, .62 - H, 0), .05, (.55, .45, .28), sides=5, caps=False) for s in (-1, 1)]; m.box('wood', (-.42, .55 - H, -.14), (.42, .62 - H, .14), W * 2.8); write('swing_ropes', [m], ground=None, cell=.06)          # it hangs from 0 0 0, scenes/swing.tscn moves it

def wing():
    """the wing of Flying hill, fifteen cells of cloth and its lines; your eyes are at 0 0 0 and you fly to -z. And a cheel, the brown kite that circles where warm air goes up. scenes/paraglider.tscn moves both"""
    start(473); m, l = M('Cloth'), M('Lines_noshadow'); N = 15; T = 1.12; steps = np.array([0, .03, .12, .28, .5, .75, 1.])
    def P(t, s, side):
        a = t * T; c = 2.7 * math.sqrt(1 - .72 * t * t); puff = abs(math.sin((t + 1) / 2 * N * math.pi)); h = c * (.40 * math.sqrt(s) * (1 - s) + .035 * (1 - s)) if side > 0 else -c * .02 * (1 - s); r = h + side * .07 * puff * math.sqrt(s) * (1 - s) * 2
        return [math.sin(a) * (5.0 + r), 2.3 + math.cos(a) * (4.5 + r), (s - .32) * c - .15]
    ts = np.linspace(-1, 1, 2 * N + 1)
    for side in (1, -1):
        q, uv, c = [], [], []
        for i in range(2 * N):
            for a, b in zip(steps[:-1], steps[1:]):
                w = [(ts[i], a), (ts[i], b), (ts[i + 1], b), (ts[i + 1], a)][::side]; q.append([P(*k, side) for k in w]); uv.append([[(k[0] + 1) / 2 * N, k[1]] for k in w]); c.append(FLAGS[(i // 2) % 5])
        k = [0, 1, 2, 0, 2, 3]; q, uv = np.array(q), np.array(uv); m.tris('wing', q[:, k].reshape(-1, 3, 3), np.repeat(np.array(c, np.float32), 2, 0), uv[:, k].reshape(-1, 3, 2))
    mouth = [t for u, v in zip(ts[:-1], ts[1:]) for t in ((u, -1), (u, 1), (v, 1), (u, -1), (v, 1), (v, -1))]; m.tris('wing', np.array([P(t, 0, side) for t, side in mouth]).reshape(-1, 3, 3), DARK, np.array([[(t + 1) / 2 * N, 0] for t, _ in mouth]).reshape(-1, 3, 2)); cord = (.42, .36, .27)
    for s in (-1, 1):
        r = (s * .42, .62, -.46); l.beam('wing', (s * .34, -.75, -.40), r, .008, (.13, .13, .16), h=.005)
        for t in (.10, .27, .44, .61, .78, .95):
            for z in (.06, .62): l.beam('wing', r, P(s * t, z, -1), .011, cord, sides=3, caps=False)
    write('wing', [m, l], ground=None, ao=False)
    b = M('Cheel'); brown, dark, pale = (.17, .095, .045), (.07, .04, .025), (.36, .25, .14)
    b.ball('cheel', (0, 0, 0), (.07, .06, .24), brown, 6, 4, False); b.ball('cheel', (0, .015, -.25), (.045, .04, .07), pale, 5, 3, False); b.quads('cheel', [[[-.04, 0, .2], [.04, 0, .2], [.13, 0, .5], [0, 0, .42]], [[-.04, 0, .2], [0, 0, .42], [-.13, 0, .5], [-.13, 0, .5]]], dark)
    for s in (-1, 1): w = [[s * .05, .02, -.13], [s * .05, .02, .12], [s * .38, .09, -.18], [s * .36, .08, .13], [s * .80, .10, -.05], [s * .66, .09, .16]]; b.quads('cheel', [[w[0], w[1], w[3], w[2]], [w[2], w[3], w[5], w[4]]], np.array([brown, dark])); b.tris('cheel', [[[s * .74 - s * .05 * i, .10, .0 + .05 * i], [s * .70 - s * .05 * i, .10, .07 + .04 * i], [s * (.94 - .06 * i), .13 - .01 * i, .06 + .08 * i]] for i in range(4)], dark)
    write('cheel', [b], ground=None, ao=False)

def luggage(m, y):
    """what four families bring home: trunks, a doko, a rolled mattress, a bicycle nobody could leave behind"""
    for x, z, a, b, h, c in ((-.9, -.35, .75, .5, .34, (.10, .24, .30)), (-.05, .3, .8, .55, .4, (.44, .08, .05)), (-.1, -.42, .6, .42, .3, (.40, .24, .08)), (.95, -.1, .7, .6, .42, (.12, .20, .08))): m.box('cloth', (x - a / 2, y, z - b / 2), (x + a / 2, y + h, z + b / 2), c, .5, 'D'); m.box('metal', (x - a / 2 - .01, y + h * .55, z - b / 2 - .01), (x + a / 2 + .01, y + h * .63, z + b / 2 + .01), np.array(c) * .5, skip='UD')
    m.beam('cloth', (-.95, y + .2, .35), (-2.2, y + .2, .5), .36, (.62, .55, .42), sides=8); m.beam('cloth', (-1.5, y + .2, .42), (-1.55, y + .2, .425), .39, (.44, .08, .05), sides=8)
    with m.pen(1.35, y, .5): m.lathe('cloth', [(.16, 0), (.30, .5), (.27, .5), (.14, .06)], (.46, .32, .13), 9, False)
    with m.pen(-3.0, y + .36, 0, math.pi / 2):
        for x in (-.42, .42): k = np.arange(0, 6.28, .628); [m.beam('metal', (x + math.cos(q) * .33, math.sin(q) * .33, 0), (x + math.cos(q + .628) * .33, math.sin(q + .628) * .33, 0), .035, (.05, .05, .05), caps=False) for q in k]
        for p, q in (((-.42, 0), (-.12, .42)), ((-.12, .42), (.36, .40)), ((.42, 0), (.34, .56)), ((-.12, .42), (.02, 0)), ((.02, 0), (.36, .4)), ((-.42, 0), (.02, 0))): m.beam('metal', (*p, 0), (*q, 0), .04, (.62, .08, .05))
def bus(new=False):
    """Gopal's first bus. It came round the last bend thirty years ago and stayed. Front is +x. new: the one of today, mended and full of luggage; front +z, 0 on the road between its wheels, which can turn"""
    start(481); m, d, f = M('Bus_to240'), M('Paint_to90_noshadow'), M('Far_from240_noshadow'); blue, cream, red = (.05, .24, .30), (.62, .52, .34), (.42, .10, .05); w = 1.18; y = [.5, 1.35, 2.15, 2.62]; wheels = []; rust = (.46, .45, .42) if new else RUST; pane = ('glow', (.36, .20, .07)) if new else ('glass', (.05, .08, .09))
    if new: m, d, f, blue, cream, red = M('Bus_to400'), M('Paint_to90_noshadow'), M('Far_from400_noshadow'), (.03, .15, .42), (.82, .50, .05), (.80, .50, .05)
    lean = (0, .06, 0) if new else (0, -.1, 0, 0, .0, .035)
    with m.pen(*lean), d.pen(*lean), f.pen(*lean):        # it leans a little
        worn = (lambda c: (lambda p: np.array(c) * (.86 + .12 * p[:, 1:2]))) if new else lambda c: (lambda p: np.where((np.sin(p[:, :1] * 2.3 + p[:, 1:2] * 5) * np.sin(p[:, :1] * 5.1 - p[:, 2:3] * 3) > .55), np.array(RUST), np.array(c)) * (.8 + .12 * p[:, 1:2]))
        m.box('paint', (-3.6, y[0], -w), (2.7, y[1], w), worn(blue), .32, 'U'); m.box('paint', (-3.62, y[1], -w - .02), (2.72, y[1] + .16, w + .02), worn(red), .4, 'UD'); m.box('paint', (-3.6, y[2], -w), (2.7, y[3] - .22, w), worn(cream), .4, 'UD')
        m.quads('paint', [[[-3.6, y[3] - .22, w], [2.7, y[3] - .22, w], [2.6, y[3], w - .4], [-3.5, y[3], w - .4]], [[2.7, y[3] - .22, -w], [-3.6, y[3] - .22, -w], [-3.5, y[3], -w + .4], [2.6, y[3], -w + .4]], [[-3.5, y[3], w - .4], [2.6, y[3], w - .4], [2.6, y[3], -w + .4], [-3.5, y[3], -w + .4]], [[2.7, y[3] - .22, w], [2.7, y[3] - .22, -w], [2.6, y[3], -w + .4], [2.6, y[3], w - .4]], [[-3.6, y[3] - .22, -w], [-3.6, y[3] - .22, w], [-3.5, y[3], w - .4], [-3.5, y[3], -w + .4]]], worn(cream))
        m.box('paint', (-3.5, y[1], -w + .1), (2.6, y[1] + .02, w - .1), DARK); m.box('paint', (-3.5, y[2] - .02, -w + .1), (2.6, y[2], w - .1), DARK)
        for s in (-1, 1):
            for x in np.linspace(-3.55, 2.62, 8): m.box('paint', (x - .05, y[1], s * w - .06), (x + .05, y[2], s * w + .02), worn(cream), 9, 'UD')
            for i, x in enumerate(np.linspace(-3.55, 2.62, 8)[:-1]): (new or (i * 3 + s) % 4) and m.quads(pane[0], [[[x + .05, y[1] + .16, s * (w - .04)], [x + .83, y[1] + .16, s * (w - .04)], [x + .83, y[2], s * (w - .04)], [x + .05, y[2], s * (w - .04)]][::s]], pane[1], both=True)
        for x in range(5): [m.box('cloth', (-3.1 + x * 1.05, 1.0, s * .62 - .4), (-2.95 + x * 1.05, 1.95, s * .62 + .4), (.22, .06, .05)) for s in (-1, 1)]
        m.box('paint', (-3.62, y[1], -w), (-3.55, y[2], w), worn(cream), .5); m.quads(pane[0], [[[2.72, y[1] + .16, w - .08], [2.72, y[1] + .16, -w + .08], [2.70, y[2], -w + .08], [2.70, y[2], w - .08]]], pane[1]); m.box('paint', (2.66, y[1], -.05), (2.75, y[2], .05), worn(cream))
        # the long nose
        N = [(2.7, 1.42), (3.6, 1.36), (3.95, 1.16), (4.0, .55)]; b = .72
        for (x0, y0), (x1, y1) in zip(N[:-1], N[1:]): m.quads('paint', [[[x0, y0, b], [x1, y1, b], [x1, y1, -b], [x0, y0, -b]]], worn(blue)); [m.quads('paint', [[[x0, .55, s * b], [x1, .55, s * b], [x1, y1, s * b], [x0, y0, s * b]][::s]], worn(blue)) for s in (-1, 1)]
        for yy in np.arange(.62, 1.1, .1): d.box('metal', (3.97, yy, -.5), (4.05, yy + .045, .5), (.40, .38, .34))
        m.box('metal', (4.02, .42, -1.15), (4.16, .6, 1.15), (.34, .32, .29))
        for s in (-1, 1): m.ball('brass', (3.92, 1.0, s * .92), (.13, .16, .16), (.45, .40, .32), 9, 5); m.ball(*(('glow', (3.99, 1.0, s * .92), (.09, .13, .13), (.95, .75, .42)) if new else ('glass', (3.99, 1.0, s * .92), (.09, .13, .13), (.40, .42, .36))), 8, 4); a = np.linspace(.15, 2.99, 8); g = [(3.35 + math.cos(k) * .62, .42 + math.sin(k) * .62) for k in a]; [m.quads('paint', [[[p[0], p[1], s * 1.12], [q[0], q[1], s * 1.12], [q[0], q[1], s * .66], [p[0], p[1], s * .66]]], worn(red), both=True) for p, q in zip(g[:-1], g[1:])]
        for x, s in ((3.35, 1), (3.35, -1), (-2.3, 1), (-2.3, -1)):
            o, r, at = (M('Wheel_%d_to400' % (len(wheels) + 1)), .48, (0, 0, 0)) if new else (m, .42, (x, .36 if x > 0 else .40, s * .98))
            if new: o.at = (-s * .98, .48, x - .525); wheels.append(o)
            with o.pen(*at, 0 if not new else -math.pi / 2, math.pi / 2): o.lathe('paint', [(0, -.13), (r - .06, -.13), (r, -.07), (r, .07), (r - .06, .13), (0, .13)], (.035, .032, .035), 14 if new else 12, False); o.lathe('metal', [(.2, .135 * s), (0, .16 * s)][::s], (.80, .50, .05) if new else (.42, .10, .05), 9)
            if x < 0: m.quads('paint', [[[x - .62, .5, s * (w + .012)], [x + .62, .5, s * (w + .012)], [x + .45, .98, s * (w + .012)], [x - .45, .98, s * (w + .012)]][::s]], DARK)
        for s in (-1, 1):                                                      # flowers and eyes painted by hand
            with d.pen(0, 0, s * (w + .03), 0 if s > 0 else math.pi):
                for x in (-1.3, .2, 1.7): [disc(d, 'paint', x * s + math.cos(k) * .13, .98 + math.sin(k) * .13, .075, (.72, .40, .05), 0, 7) for k in np.arange(0, 6.28, 1.05)]; disc(d, 'paint', x * s, .98, .07, (.55, .07, .05), .004, 8)
                d.quads('paint', [[[-3.4, .66, 0], [2.5, .66, 0], [2.5, .72, 0], [-3.4, .72, 0]]] if s > 0 else [[[-2.5, .66, 0], [3.4, .66, 0], [3.4, .72, 0], [-2.5, .72, 0]]], (.70, .44, .08))
        for x in (-3.2, -1.6, 0, 1.6): m.beam('metal', (x, y[3] + .02, -.85), (x, y[3] + .02, .85), .05, rust)
        for s in (-1, 1): m.beam('metal', (-3.3, y[3] + .28, s * .85), (1.7, y[3] + .28, s * .85), .05, rust); [m.beam('metal', (x, y[3], s * .85), (x, y[3] + .28, s * .85), .045, rust, caps=False) for x in (-3.2, -1.6, 0, 1.6)]
        m.box('cloth', (-2.6, y[3] + .05, -.5), (-1.7, y[3] + .5, .2), (.20, .12, .06), .5); new and luggage(m, y[3] + .04); f.box('paint', (-3.6, .5, -w), (2.7, 1.4, w), blue); f.box('paint', (-3.6, 1.4, -w), (2.7, 2.1, w), (.12, .12, .12)); f.box('paint', (-3.6, 2.1, -w), (2.7, 2.6, w), cream); f.box('paint', (2.7, .5, -.75), (4, 1.35, .75), blue)
    if new:
        for o in (m, d, f): o.parts = {k: [(np.stack([-p[0][..., 2], p[0][..., 1], p[0][..., 0] - .525], -1), p[1], p[2], None if p[3] is None else np.stack([-p[3][..., 2], p[3][..., 1], p[3][..., 0]], -1)) for p in ps] for k, ps in o.parts.items()}
        return write('bus', [m, d, f, *wheels], ground=None, cell=.09)
    for _ in range(26): x = G.uniform(-3.7, 3.2); s = G.choice((-1, 1)); m.clump((x, G.uniform(.05, .5), s * 1.32), (G.uniform(.25, .5), G.uniform(.2, .45), .25), (.085, .15, .035), 7, 4, 8, .14)
    for i in range(16): t = i / 15; m.clump((-3.7 + t * 2.2, .3 + 2.5 * min(1, t * 1.5), 1.2 - max(0, t - .6) * 2), (G.uniform(.22, .42),) * 3, (.09, .16, .035), 7, 4, 8, .14)
    write('old_bus', [m, d, f, solid('Bus', [((-3.65, 0, -1.25), (2.75, 2.7, 1.25)), ((2.7, 0, -1.1), (4.15, 1.4, 1.1))])], cell=.09)

def shrines():
    """a small red shrine under forest trees, and the great boulder where people leave flowers"""
    start(491); m, d = M('Shrine_to180'), M('Gifts_to60_noshadow'); s = (.34, .31, .28); block(m, (-1.7, -.8, -1.5), (1.7, .35, 1.6), s, .5); m.box('stone', (-1.8, .35, -1.6), (1.8, .47, 1.7), np.array(s) * 1.15, .9); m.box('stone', (-.7, -.4, 1.7), (.7, .18, 2.15), s, .6); r = .85; y = .47
    m.box('brick', (-r, y, -r), (r, y + 1.7, r), stain((.36, .10, .06), .3, .3), .5, 'D'); m.box('wood', (-.62, y, r), (-.42, y + 1.35, r + .12), W * 2.2); m.box('wood', (.42, y, r), (.62, y + 1.35, r + .12), W * 2.2); m.box('wood', (-.85, y + 1.35, r), (.85, y + 1.58, r + .18), (.42, .05, .04)); m.quads('paint', [[[-.42, y, r + .01], [.42, y, r + .01], [.42, y + 1.35, r + .01], [-.42, y + 1.35, r + .01]]], DARK); m.rock('stone', (0, y + .3, r - .02), (.24, .34, .1), (.50, .06, .03), 0, 8, 5)
    n = M('Far_from900'); pyramid(m, n, 'tile', (.34, .125, .075), 1.75, y + 1.72, .28, 1.15, .12, .5, .12); m.lathe('brass', [(.24, y + 2.86), (.28, y + 2.94), (.14, y + 3.02), (.2, y + 3.12), (.08, y + 3.3), (0, y + 3.6)], GOLD, 10); [bell(d, x, y + 1.62, 1.55, .3) for x in (-1.1, -.55, .55, 1.1)]; d.box('cloth', (-.42, y + 1.1, r + .13), (.42, y + 1.34, r + .15), (.62, .05, .04)); d.box('cloth', (-.42, y + 1.06, r + .135), (.42, y + 1.1, r + .16), (.74, .46, .06))
    with m.pen(1.25, .47, 1.15): m.beam('metal', (0, 0, 0), (0, 2.1, 0), .05, (.30, .28, .27), sides=6); m.beam('metal', (-.22, 1.72, 0), (.22, 1.72, 0), .05, (.30, .28, .27)); [m.beam('metal', (x, 1.72, 0), (x * 1.15, 2.1, 0), .05, (.30, .28, .27), w2=.2) for x in (-.21, .21)]; m.beam('metal', (0, 2.05, 0), (0, 2.35, 0), .06, (.30, .28, .27), w2=.1); m.beam('cloth', (0, 1.5, 0), (0, 1.62, 0), .09, (.62, .05, .04), sides=6)      # a trident with a red ribbon
    [d.ball('brass', (x, .52, 1.45), (.07, .045, .07), BRASS, 7, 4) for x in np.linspace(-.9, .6, 6)]; marigold(d, -1.3, .47, 1.3, .9); m.foot((-1.9, 0, 1.8), (-.8, 0, 1.8), 4); m.foot((.8, 0, 1.8), (1.9, 0, 1.8), 4); m.foot((1.9, 0, 1.4), (1.9, 0, -1.5), 5); m.foot((-1.9, 0, -1.5), (-1.9, 0, 1.4), 5)
    write('forest_shrine', [m, d, solid('Shrine', [((-1.8, -.8, -1.6), (1.8, .47, 1.7)), ((-.7, -.4, 1.7), (.7, .18, 2.15)), ((-.9, .4, -.9), (.9, 2.3, 1.05))])], cell=.07, reach=3.)
    start(495); m, d, n = M('Boulder_to420'), M('Gifts_to60_noshadow'), M('Flags_to250_noshadow'); m.rock('stone', (0, 2.2, -1.2), (5., 4.3, 3.9), (.30, .27, .26), .3, 14, 9); m.rock('stone', (4.6, .5, 1.), (1.6, 1.3, 1.4), (.28, .26, .25), .3, 9, 6); m.rock('stone', (-4.9, .3, .4), (1.2, .9, 1.1), (.28, .26, .25), .35, 8, 5)
    m.box('stone', (-1.3, -.4, 2.3), (1.3, .5, 4.), s, .6, 'D'); m.box('stone', (-.95, .5, 2.4), (-.65, 1.75, 3.5), s, .5); m.box('stone', (.65, .5, 2.4), (.95, 1.75, 3.5), s, .5); m.box('paint', (-.66, .5, 2.4), (.66, 1.75, 2.75), (.10, .03, .025)); m.box('stone', (-1.2, 1.75, 2.3), (1.2, 2.02, 3.8), np.array(s) * 1.15, .6); m.quads('stone', [[[-1.2, 2.02, 3.8], [1.2, 2.02, 3.8], [.2, 2.7, 3.1], [-.2, 2.7, 3.1]]], np.array(s) * 1.05); [m.quads('stone', [[[1.2 * k, 2.02, 3.8], [1.2 * k, 2.02, 2.3], [.2 * k, 2.7, 3.], [.2 * k, 2.7, 3.1]][::k]], np.array(s) * .95) for k in (1, -1)]
    m.rock('stone', (0, .85, 2.95), (.32, .45, .22), (.52, .07, .03), 0, 9, 6); [d.ball('brass', (x, .55, 3.75), (.08, .05, .08), BRASS, 7, 4) for x in np.linspace(-.9, .9, 7)]; marigold(d, -1.05, .5, 3.7, .9); marigold(d, 1.1, .5, 3.7, .9); [bell(d, x, 1.78, 3.72, .28) for x in (-.4, 0, .4)]
    for a, b in (((-4.2, 4.4, 1.6), (0, 6.6, -1)), ((0, 6.6, -1), (4.6, 3.8, 1.9)), ((-4.2, 4.4, 1.6), (4.6, 3.8, 1.9))): n.flags(a, b, .5, .4, .5)
    for a, b in ((-4.2, 1.6), (4.6, 1.9)): m.beam('wood', (a, -.4, b), (a, 4.5 if a < 0 else 3.9, b), .1, BAMBOO, sides=6)
    m.foot((-4, 0, 2.6), (-1.5, 0, 3.1), 6); m.foot((1.5, 0, 3.1), (4, 0, 2.7), 6); write('great_boulder', [m, d, n, solid('Boulder', [((-3.6, -1, -4), (3.6, 5, 1.4)), ((-4.5, -1, -2.6), (4.5, 3, .4)), ((-1.3, -.4, 1), (1.3, 2.4, 4)), ((3.4, 0, 0), (6, 1.4, 2.2)), ((-5.9, 0, -.5), (-4, 1, 1.3))])], cell=.14, reach=4.)

def tea():
    """four metres of tea bush, cut flat at the height of a hand"""
    start(501); m, f = M('Row_to65_noshadow'), M('Far_from65_noshadow'); L = np.linspace(-2.05, 2.05, 9); sec = np.array([(-.62, -.3), (-.66, .32), (-.42, .74), (.42, .74), (.66, .32), (.62, -.3)]); P = np.stack([np.stack([np.full(6, x), sec[:, 1] * G.uniform(.92, 1.08, 6), sec[:, 0] * G.uniform(.9, 1.1, 6)], 1) for x in L]); c = np.array([(.07, .15, .04), (.11, .23, .05), (.22, .38, .08), (.22, .38, .08), (.11, .23, .05), (.07, .15, .04)]) 
    N = np.array([(0, .2, -1), (0, .5, -.8), (0, 1, -.3), (0, 1, .3), (0, .5, .8), (0, .2, 1)], float); F = lambda X: np.stack([X[:-1, :-1], X[1:, :-1], X[1:, 1:], X[:-1, 1:]], 2)[:, :, ::-1].reshape(-1, 4, X.shape[-1]); B = lambda q: np.broadcast_to(q, (9, 6, 3)); m.quads('leaf', F(P), F(B(c)), F(B(N))); k = 40; q = np.stack([G.uniform(-2, 2, k), G.uniform(.6, .82, k), G.uniform(-.55, .55, k)], 1); m.leaves(q, .13, (.30, .46, .09), n=np.broadcast_to([0, 1., 0], (k, 3)))
    f.box('paint', (-2.05, -.3, -.6), (2.05, .7, .6), (.17, .31, .065), skip='DLR'); write('tea_row', [m, f], ao=False)
def busstop(name='bus_stop', roof=True):
    """a tin roof, a bench and a round sign: here the bus turns; without its roof it is the one that you mend with planks"""
    start(511); m = M('Stop_to220'); blue = (.04, .17, .42)
    for x in (-1.6, 1.6): post(m, x, -.7, 0, 2.35, .2); post(m, x, .7, 0, 2.1, .2)
    if roof: m.tiles('metal', (-2., 2.05, 1.2), (2., 2.05, 1.2), (-2., 2.6, -1.1), (2., 2.6, -1.1), (.30, .15, .09), tw=.7, tl=1.1, sag=.04); m.quads('metal', [[[2., 2.02, 1.2], [-2., 2.02, 1.2], [-2., 2.57, -1.1], [2., 2.57, -1.1]]], TIN)
    else: [m.beam('wood', (x, 1.98, 1.2), (x, 2.53, -1.1), .1, W * 1.9) for x in (-1.6, 0, 1.6)]
    m.boxes('wood', [[-1.5, y, -.78] for y in (.5, .85, 1.2)], [[1.5, y + .26, -.72] for y in (.5, .85, 1.2)], vary(W * 2.6, 3, .1)); m.box('wood', (-1.4, .42, -.68), (1.4, .5, -.2), W * 3., .7); [m.box('wood', (x - .05, -.2, -.6), (x + .05, .42, -.28), W * 2) for x in (-1.2, 0, 1.2)]
    with m.pen(2.6, 0, .9): m.beam('wood', (0, -.4, 0), (0, 2.5, 0), .1, (.60, .55, .48), sides=7); disc(m, 'paint', 0, 2.65, .42, (.66, .62, .54), .06, 16); disc(m, 'paint', 0, 2.65, .36, blue, .066, 16); w = (.75, .72, .64); m.box('paint', (-.22, 2.52, .067), (.22, 2.80, .075), w); m.box('paint', (-.18, 2.65, .076), (.18, 2.76, .08), blue); [disc(m, 'paint', x, 2.51, .055, w, .075, 8) for x in (-.12, .12)]
    with m.pen(2.6, 0, .9, math.pi): disc(m, 'paint', 0, 2.65, .42, (.66, .62, .54), .06, 16)
    write(name, [m, solid('Stop', [((x - .15, 0, z - .15), (x + .15, 2.3, z + .15)) for x in (-1.6, 1.6) for z in (-.7, .7)] + [((-1.5, 0, -.8), (1.5, .5, -.2)), ((-1.5, .5, -.8), (1.5, 1.5, -.7)), ((2.5, 0, .8), (2.7, 2.4, 1.))])], cell=.08)
def jetty():
    """planks on posts, out over the lake; the origin is the shore, it runs to +x"""
    start(521); m = M('Jetty_to260'); L = 11.; x = 0.
    while x < L: w = G.uniform(.24, .36); m.box('floor', (x + .012, -.09, -.85 + G.normal(0, .03)), (x + w - .012, G.normal(0, .008), .85 + G.normal(0, .03)), vary(W * 3., 1, .14)[0], .9); x += w
    for z in (-.62, .62): m.beam('wood', (0, -.2, z), (L, -.2, z), .18, W * 1.8)
    for i, x in enumerate(np.linspace(.4, L - .3, 6)):
        for s in (-1, 1): m.beam('wood', (x, -3.2, s * .86), (x + G.normal(0, .03), .95 if i % 2 else .3, s * .86), .19, W * 1.7, sides=7)
    for s in (-1, 1): m.rope('cloth', (.4 + 2.12, .8, s * .86), (.4 + 6.36, .8, s * .86), .16, .045, (.55, .47, .32), 8, 4)
    write('jetty', [m, solid('Jetty', [((0, -.3, -.88), (L, 0, .88))])], ground=None, reach=2.)
    start(522); m = M('Boat_to200'); t = np.linspace(-1, 1, 11); wide = .62 * (1 - np.abs(t) ** 2.6) + .04; keel = .02 + .42 * np.abs(t) ** 3; rim = .46 + .22 * np.abs(t) ** 2.4; X = t * 2.1; S = [np.stack([np.stack([X, keel, 0 * X], 1), np.stack([X, keel + .06, s * wide * .62], 1), np.stack([X, rim, s * wide], 1)], 1) for s in (1, -1)]
    for k, s in ((0, 1), (1, -1)):
        for j in range(2): q = np.stack([S[k][:-1, j], S[k][1:, j], S[k][1:, j + 1], S[k][:-1, j + 1]], 1); m.quads('wood', q[:, ::s], vary(np.array((.05, .20, .24)) if j else W * 1.6, 10, .06)); m.quads('wood', (q * [.97, 1, .93] + [0, .035, 0])[:, ::-s], W * 2.2)
        e = S[k][:, 2]; [m.beam('wood', a, b, .07, (.62, .34, .05), caps=False) for a, b in zip(e[:-1], e[1:])]
    for x in (-.9, .5): m.box('wood', (x - .14, .34, -.56), (x + .14, .39, .56), W * 3.)
    m.beam('wood', (-1.4, .42, -.2), (1.1, .5, .3), .05, W * 3., sides=6); m.box('wood', (1.05, .46, .2), (1.6, .5, .42), W * 3.); write('boat', [m, solid('Boat', [((-1.9, 0, -.55), (1.9, .5, .55))])], ground=None, reach=1., cell=.06)
def small():
    """things for the smallest places: the shell of the fallen star, a basin for hot water, honeycombs, a pole of the spring feast"""
    start(531); m = M('Star_to260'); br = (.50, .29, .09); [m.rock('stone', (math.cos(a) * r, .1, math.sin(a) * r), G.uniform(.18, .48, 3), (.10, .095, .12), 0, 7, 4) for a, r in zip(np.arange(0, 6.28, .42), G.uniform(2.3, 3.4, 15))]; m.lathe('stone', [(3., .05), (1.6, -.12), (0, -.2)][::-1], (.08, .075, .09), 14, False)
    with m.pen(0, .95, 0, .4, .5, .3):                                       # a broken cage of brass round a core of teal glass
        for i in range(5):
            a = i * math.pi / 5; t = np.linspace(-1.2, 1.35 if i % 2 else .7, 10)
            for p, q in zip(t[:-1], t[1:]): g = lambda k: (math.cos(k) * math.cos(a) * 1.25, math.sin(k) * 1.25, math.cos(k) * math.sin(a) * 1.25); m.beam('brass', g(p), g(q), .13, br, h=.09, caps=False)
        m.lathe('brass', [(1.3, -.09), (1.36, 0), (1.3, .09), (1.22, 0), (1.3, -.09)], br, 20, False); k = np.linspace(-math.pi / 2, .12, 6); cup = [(math.cos(q) * .74, math.sin(q) * .74) for q in k]; m.lathe('glass', cup, TEAL, 11, False); m.lathe('glass', [(r * .90, y * .90 + .02) for r, y in cup][::-1], np.array(TEAL) * 1.6, 11, False)
    write('star_shell', [m, solid('Star', [((-1.2, 0, -1.2), (1.2, 1.7, 1.2))])], cell=.07); g = M('Core_to400_noshadow'); g.ball('glow', (0, .95, 0), .75, (.10, .95, .85), 10, 6); write('star_core', [g], ao=False)
    start(532); m = M('Basin_to140'); [m.rock('stone', (math.cos(a) * 2.2, .12, math.sin(a) * 1.8), (G.uniform(.35, .6), G.uniform(.25, .42), G.uniform(.35, .55)), (.31, .28, .25), .3, 8, 4) for a in np.arange(0, 6.28, .4)]; m.quads('water', [[[math.cos(a) * 2.1, .2, math.sin(a) * 1.75], [math.cos(a + .52) * 2.1, .2, math.sin(a + .52) * 1.75], [0, .2, 0], [0, .2, 0]][::-1] for a in np.arange(12) * .5236], (.09, .34, .34)); write('hot_basin', [m, solid('Basin', [((-2.6, 0, 1.4), (2.6, .45, 2.1)), ((-2.6, 0, -2.1), (2.6, .45, -1.4)), ((-2.7, 0, -1.4), (-1.9, .45, 1.4)), ((1.9, 0, -1.4), (2.7, .45, 1.4))])], cell=.08)
    start(533); m = M('Combs_to300'); m.rock('stone', (0, 5.6, -1.6), (3.6, 1.5, 2.4), (.34, .28, .25), .2, 11, 6); m.rock('stone', (0, 2., -2.6), (3.2, 3.6, 1.7), (.32, .27, .25), .1, 11, 6)
    for x, y, r in ((-1.7, 4.45, .8), (-.4, 4.35, 1.05), (1., 4.4, .9), (2.1, 4.6, .6)): a = np.linspace(0, math.pi, 9); P = np.stack([x - np.cos(a) * r, y - np.sin(a) * r * 1.05, 0 * a], 1); [m.tris('cloth', np.stack([np.broadcast_to([x, y, z], (8, 3)), P[:-1] + [0, 0, z], P[1:] + [0, 0, z]], 1)[:, ::k], lambda p: np.array((.52, .27, .05)) * (.6 + .5 * np.clip((p[:, 1:2] - y + r) / r, 0, 1))) for z, k in ((.1, 1), (-.1, -1))]; m.quads('cloth', np.stack([P[:-1] + [0, 0, -.1], P[1:] + [0, 0, -.1], P[1:] + [0, 0, .1], P[:-1] + [0, 0, .1]], 1), (.34, .17, .04), both=True)
    for s in (-.17, .17): m.beam('cloth', (3. + s, 5.4, .3), (3.2 + s, 0, 1.2), .05, (.50, .42, .26), sides=5)      # the rope ladder of the honey hunters
    for t in np.arange(.05, 1, .075): m.beam('wood', (3. - .2 + .2 * t, 5.4 * (1 - t), .3 + .9 * t), (3. + .2 + .2 * t, 5.4 * (1 - t), .3 + .9 * t), .045, BAMBOO, sides=5)
    write('cliff_combs', [m, solid('Combs', [((-3., 0, -4), (3., 6, -1))])], cell=.12)
    start(534); m = M('Pole_to250'); m.beam('wood', (0, -.6, 0), (.1, 8.2, 0), .16, BAMBOO, sides=7, w2=.5); m.lathe('stone', [(.9, -.2), (.85, .3), (.6, .36), (0, .4)], STONE, 9, False)
    for i in range(46): y = 7.9 - i * .085; a = i * 2.4; r = .25 + (7.9 - y) * .16; m.quads('flag', [[[.1 + math.cos(a) * r - .05, y - .75, math.sin(a) * r], [.1 + math.cos(a) * r + .07, y - .75, math.sin(a) * r], [.1 + math.cos(a) * r * .3 + .07, y, math.sin(a) * r * .3], [.1 + math.cos(a) * r * .3 - .05, y, math.sin(a) * r * .3]]], np.array(((.62, .06, .10), (.74, .42, .04), (.06, .30, .12), (.05, .20, .50), (.55, .12, .42))[i % 5]))
    write('festival_pole', [m, solid('Pole', [((-.8, 0, -.8), (.8, .4, .8)), ((-.12, 0, -.12), (.12, 5, .12))])], reach=2.)
def cave():
    """two great stones carry a third; in the dark behind them grow teal crystals"""
    start(541); m = M('Cave_to260'); rk = (.27, .24, .25)
    for p, r, k in (((-3.3, 1.3, -1.8), (1.9, 2.7, 2.9), .3), ((3.4, 1.2, -2.0), (2.0, 2.5, 2.8), .25), ((0, 4.5, -2.5), (4.3, 1.5, 3.4), .4), ((0, 2., -5.6), (3.9, 3.4, 1.7), .2), ((-5.4, .3, -.6), (1.4, 1.2, 1.5), .35), ((5.3, .2, 0), (1.2, .9, 1.1), .35)): m.rock('paint', p, r, rk, k, 11, 7)
    for x, z, h in ((-1.1, -3.6, 1.1), (-.7, -3.9, 1.6), (-.3, -3.5, .8), (1.1, -3.7, 1.3), (1.4, -3.3, .7)): m.beam('glass', (x, -.2, z), (x + G.normal(0, .15), h, z + G.normal(0, .15)), .3, (.05, .32, .34), sides=6, w2=.15)
    m.foot((-5, 0, .8), (-2.4, 0, 1.), 5); m.foot((2.4, 0, .9), (5, 0, .9), 5); write('cave', [m, solid('Cave', [((-5.2, -1, -4.6), (-1.7, 4, .8)), ((1.7, -1, -4.6), (5.2, 4, .6)), ((-4, 3.1, -5.6), (4, 5.8, .6)), ((-4, -1, -7), (4, 5, -4.2))])], cell=.13, reach=5.)

def cliff_way():
    """a stone way from the wood above the honey cliffs down to a ledge in front of the combs, past both lanterns. Points in the valley, origin at the place `cliffs`"""
    start(431); m, t = M('Way_to140'), M('Grass_to50_noshadow'); O = np.array([-330., land(-330, -640), -640.]); ramps = []
    P = [(-330.6, -654.9, 1.5), (-336.5, -651.7, 1.5), (-341.5, -646.7, 1.5), (-347.2, -640.9, 1.5), (-347.6, -638.7, 1.7), (-341.5, -638.8, 1.8), (-336., -638.9, 2.6), (-328., -639.9, 2.6), (-321.5, -639.9, 2.6)]      # x, z, width
    Y = [land(-330.6, -654.9) + .06, None, None, None, None, 299.14, 299.14, 296.65, 296.65]; top = lambda x, z, w: max(land(x, z - w / 2 * k) for k in (0, .5, 1)) + .05
    for i in (1, 2, 3): Y[i] = top(*P[i])
    Y[4] = Y[3] - .1
    for i, (a, b) in enumerate(zip(P[:-1], P[1:])):
        A, B = np.array([a[0], Y[i], a[1]]), np.array([b[0], Y[i + 1], b[1]]); d = (B - A) * [1, 0, 1]; L = np.linalg.norm(d); d /= L; o = np.array([-d[2], 0, d[0]]); o = o * (1 if o[2] > 0 or i == 3 and o[0] < 0 else -1)          # o: away from the hill
        wide = lambda q: a[2] + (b[2] - a[2]) * q; n = max(round(abs(B[1] - A[1]) / .19), round(L / 1.1)); print('   ', i, 'length %.1f' % L, 'slope %.2f' % ((A[1] - B[1]) / L), n)
        for k in range(n):
            q0, q1 = k / n - (.12 / L if k == 0 else 0), (k + 1) / n + .02 / L; q = (k + .5) / n; y = A[1] + (B[1] - A[1]) * q; w = wide(q) / 2; j = G.normal(0, .035, 4); p, r = A + d * L * q0, A + d * L * q1
            c = [p - o * w, r - o * w, r + o * (w + .06 + j[0]), p + o * (w + .06 + j[1])]; c = [np.array([v[0], y + G.normal(0, .006), v[2]]) - O for v in c]; low = [np.array([v[0], min(land(v[0] + O[0], v[2] + O[2]) - O[1], y - O[1]) - .5, v[2]]) for v in c]; tone = vary((.31, .29, .26), 1, .11)[0]
            up = np.cross(c[1] - c[0], c[3] - c[0])[1] > 0; f = lambda *v: list(v) if up else list(v)[::-1]
            m.quads('stone', [f(c[0], c[1], c[2], c[3])], tone * 1.12); m.quads('stone', [f(c[3], c[2], low[2], low[3]), f(c[1], c[0], low[0], low[1])[::1], f(c[2], c[1], low[1], low[2]), f(c[0], c[3], low[3], low[0])], tone * .78)
            if k % 2 == 0 and not (i == 7 and k > n - 2):           # a stone on the outer edge, so that nobody walks over it
                e = (c[2] + c[3]) / 2 - o * .16; h = G.uniform(.26, .36); m.rock('stone', e + [0, h * .35, 0], (.24, h, .20), (.27, .25, .23), .3, 6, 3)
            if G.random() < .4: t.tuft((c[2] + c[3]) / 2 + o * .02 - [0, .06, 0], G.uniform(.2, .4))
        z = -.3 if i else -.9; s0, s1 = A + d * z - O, B + d * .3 - O; w0, w1 = a[2] / 2, b[2] / 2; hi = np.array([0, .55, 0]); ramps.append(solid(f'Way_{i + 1}', [], [[s0 - o * w0, s1 - o * w1, s1 + o * w1, s0 + o * w0], [s0 + d * .5 + o * (w0 - .1), s1 - d * .5 + o * (w1 - .1), s1 - d * .5 + o * (w1 - .1) + hi, s0 + d * .5 + o * (w0 - .1) + hi]]))
    write('cliff_way', [m, t] + ramps, ground=None, reach=1.5, cell=.12)

FAR = dict(cliff_way=cliff_way, stupa=stupa, telescope=telescope, mine_mouth=mine, hut_=huts, charcoal_kiln=kiln, old_fort=fort, mani_wall=mani, swing=ping, wing=wing, old_bus=bus, bus=lambda: bus(True), shrines=shrines, tea_row=tea, bus_stop=busstop, bus_stop_frame=lambda: busstop('bus_stop_frame', False), jetty=jetty, small=small, cave=cave)
