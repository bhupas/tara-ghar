"""Small things that stand around: in yards, on the market, beside paths. Each is one file that can be used many times."""
from village_kit import *
from village_homes import firewood, pot, marigold, maize, ladder, W
def bushy(m, p, r, n, size, c, flat=.8, var=.22):
    """a small bush: a clean ball with leaves standing out of it"""
    m.clump(p, r * .82, c, 7, 4, n // 2, size, flat)
def tree(name, h, r, trunks, c, seed, roots=0, leaves=2300, size=.21, fruit=None, to=75, cut=(9, 6), limbs=0):
    """trunks: (x, z, thickness, lean x, lean z). A full crown near, a light one far."""
    import village_kit as kit; kit.G = globals()['G'] = np.random.default_rng(seed); t, l, f, B = M(f'Trunk_to{to + 120}'), M(f'Leaves_to{to}_noshadow'), M(f'Far_from{to}'), []
    bark = np.array((.20, .14, .10))
    for x, z, w, lx, lz in trunks:
        base = np.array([x, -.4, z]); top = np.array([x + lx, h * .42, z + lz]); P = [base + (top - base) * k + np.array([G.normal(0, .06), 0, G.normal(0, .06)]) * (0 < k < 1) for k in (0, .35, .7, 1)]
        for i in range(3): t.beam('wood', P[i], P[i + 1] + (P[i + 1] - P[i]) * .05, w * (1.25 - .2 * i), bark, sides=9, w2=(1.04 - .2 * i) / (1.25 - .2 * i), smooth=True, caps=False)
        for a in np.arange(0, 6.28, 1.05): t.beam('wood', base + [math.cos(a) * w * .3, .75, math.sin(a) * w * .3], base + [math.cos(a) * w * 1.25, .28, math.sin(a) * w * 1.25], w * .5, bark, sides=5 if leaves > 100 else 3, w2=.3, caps=False)
        n = limbs or (6 if len(trunks) > 1 else 9)
        for i in range(n):
            a = i * 2.4 + G.normal(0, .25); s = P[2] + (P[3] - P[2]) * G.uniform(-.2, 1); L = r * G.uniform(.45, .78); e = s + np.array([math.cos(a) * L, h * G.uniform(.12, .36), math.sin(a) * L]); mid = (s + e) / 2 + [0, G.uniform(-.1, .35), 0]
            t.beam('wood', s, mid, w * .42, bark, sides=6, w2=.7, caps=False, smooth=True); t.beam('wood', mid, e, w * .3, bark, sides=5, w2=.35, caps=False, smooth=True); B.append((e, r * G.uniform(.38, .52)))
            if roots and i % 2 == 0:
                for _ in range(roots): q = s + (e - s) * G.uniform(.25, .9); t.beam('wood', q, [q[0] + G.normal(0, .1), max(1., q[1] - G.uniform(1, 3.2)), q[2] + G.normal(0, .1)], .035, bark * 1.2, sides=3, w2=.4, caps=False)
        B.append((P[3] + [0, h * .34, 0], r * .56))
    tot = sum(q ** 2 for _, q in B)
    for e, q in B:
        l.clump(e, q, c, *cut, int(leaves * q * q / tot), size); f.clump(e, q * 1.03, c, *((7, 4) if to > 50 else (6, 3)), 0)
        if fruit: d = G.normal(size=(int(q * 5), 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); [l.ball('paint', e + v * q * [1, .82, 1] * .97, .085, fruit, 3, 2) for v in d]        # on the skin of the crown
    shade = M(f'Shade_to{to}_shadowonly'); shade.parts = f.parts; write(name, [t, l, f, shade, solid('Trunk', [((x - w * .5, -.5, z - w * .5), (x + w * .5, h * .4, z + w * .5)) for x, z, w, _, _ in trunks])], reach=3., cell=.16)

def heap(m, p, r, n, one, layers=3):
    """a pile of n round things on a basket; one(m, place) draws a single one"""
    for i in range(n): k = i / n; a = i * 2.4; q = r * (1 - k) ** .5; one(m, np.array(p) + [math.cos(a) * q, .02 + r * .5 * k ** .8, math.sin(a) * q])
def basket(m, p, r=.26, h=.2, c=BAMBOO):
    """a woven bamboo tray"""
    with m.pen(*p): m.lathe('cloth', [(0, .02), (r * .7, .02), (r * .74, 0), (r, h), (r * 1.05, h + .02), (r * .95, h), (r * .72, .05), (0, .05)], np.array(c) * 1.1, 12, False); [m.lathe('cloth', [(r * (.74 + .26 * k) + .006, h * k), (r * (.76 + .26 * k) + .012, h * k + .02), (r * (.77 + .26 * k) + .002, h * k + .035)], np.array(c) * .6, 12, False) for k in (.2, .55)]
def crop_one(kind):
    ball = lambda c, r, v=.16: (lambda m, p: m.ball('paint', p + [0, r[1] * .6, 0], np.array(r) * G.uniform(.8, 1.15), vary(c, 1, v)[0], 5, 3))
    def radish(m, p): a = G.random() * 6.28; d = np.array([math.cos(a), .05, math.sin(a)]); m.beam('paint', p + [0, .03, 0] - d * .02, p + [0, .03, 0] + d * .2, .055, (.72, .66, .60), sides=6, w2=.2); m.leaves(p + [0, .05, 0] - d * G.uniform(.03, .16, (5, 1)), .07, (.10, .22, .04))
    def chilli(m, p): a = G.random() * 6.28; m.beam('paint', p + [0, .015, 0], p + [math.cos(a) * .085, .02, math.sin(a) * .085], .02, vary((.55, .025, .015), 1, .2)[0], sides=4, w2=.2)
    def corn(m, p): a = G.random() * 6.28; d = np.array([math.cos(a), 0, math.sin(a)]); m.beam('paint', p + [0, .035, 0] - d * .1, p + [0, .035, 0] + d * .1, .065, vary((.68, .40, .05), 1)[0], sides=6, w2=.6); m.beam('cloth', p + [0, .035, 0] - d * .19, p + [0, .035, 0] - d * .02, .05, (.42, .42, .14), sides=5, w2=1.6, caps=False)
    def green(m, p): m.leaves(p + G.normal(0, .035, (14, 3)) + [0, .06, 0], .085, (.10, .24, .035)); m.beam('paint', p, p + [0, .05, 0], .045, (.45, .5, .25), sides=5)
    return dict(potato=(ball((.40, .25, .12), (.05, .036, .042)), .24, 30), mustard=(green, .24, 11), radish=(radish, .20, 13), chilli=(chilli, .22, 80), maize=(corn, .22, 16), pumpkin=(ball((.62, .25, .035), (.15, .11, .15), .1), .24, 4), orange=(ball((.70, .24, .02), (.04, .038, .04), .1), .23, 34), onion=(ball((.42, .12, .13), (.042, .04, .042)), .23, 30), cauliflower=(ball((.72, .68, .52), (.085, .07, .085), .06), .23, 8), tomato=(ball((.55, .04, .02), (.038, .034, .038)), .23, 32), ginger=(ball((.45, .33, .17), (.05, .025, .035)), .22, 26), lemon=(ball((.65, .52, .05), (.032, .03, .04)), .22, 32))[kind]
def pile(name, kind, tray=True):
    m = M('Pile_to45_noshadow'); one, r, n = crop_one(kind); tray and basket(m, (0, 0, 0), .29, .13); heap(m, (0, .05 if tray else 0, 0), r, n, one); write(name, [m], reach=.8, cell=.04)

def haystack():
    m = M('Hay_to220'); m.beam('wood', (0, 0, 0), (.05, 3.5, 0), .1, BAMBOO, sides=6); P = [(0, 3.3), (.35, 2.95), (.95, 2.1), (1.28, 1.2), (1.2, .65), (.95, .5), (0, .5)][::-1]; m.lathe('cloth', P, stain(STRAW, .4, 1.8, k=.35), 11); a = G.random(80) * 6.28; y = G.uniform(.5, 3.1, 80); r = np.interp(y, [.5, .65, 1.2, 2.1, 2.95, 3.3], [.98, 1.2, 1.28, .95, .35, 0.]) + .02; p = np.stack([np.cos(a) * r, y, np.sin(a) * r], 1); d = np.stack([np.cos(a) * .12, -.4 + 0 * a, np.sin(a) * .12], 1) * G.uniform(.8, 1.5, (80, 1)); s = np.stack([-np.sin(a), 0 * a, np.cos(a)], 1) * .08
    m.quads('leaf', np.stack([p - s, p + s, p + s + d, p - s + d], 1), vary(STRAW, 80, .25), np.repeat(np.stack([np.cos(a), .4 + 0 * a, np.sin(a)], 1)[:, None], 4, 1)); [m.beam('wood', (math.cos(k) * .8, -.2, math.sin(k) * .8), (math.cos(k) * .8, .6, math.sin(k) * .8), .1, W * 1.5, caps=False) for k in np.arange(0, 6, 1.05)]; write('haystack', [m, solid('Hay', [((-.95, 0, -.95), (.95, 3, .95))])], reach=2.)
def woodpile(): m = M('Wood_to60'); f = M('Far_from60_noshadow'); f.box('paint', (-1.15, 0, -.28), (1.15, 1.2, .28), (.22, .15, .09), skip='D'); firewood(m, -1.1, 0, 2.2, 1.05, .55); m.boxes('wood', [[-1.2, 0, -.3], [1.12, 0, -.3]], [[-1.1, 1.3, -.2], [1.22, 1.3, -.2]], W * 1.5); m.tiles('slate', (-1.35, 1.12, .5), (1.35, 1.12, .5), (-1.35, 1.42, -.45), (1.35, 1.42, -.45), SLATE); write('woodpile', [m, f, solid('Wood', [((-1.15, 0, -.3), (1.2, 1.3, .35))])], reach=2., cell=.06)
def tulsi():
    m = M('Tulsi_to70'); m.box('stone', (-.45, -.3, -.45), (.45, .15, .45), (.38, .34, .29), skip='D'); m.box('plaster', (-.3, .15, -.3), (.3, .85, .3), stain(WHITE, .1, .3), .4); m.box('plaster', (-.36, .85, -.36), (.36, .95, .36), CLAY); m.box('paint', (-.09, .4, .29), (.09, .66, .305), DARK); m.beam('paint', (0, .41, .3), (0, .47, .3), .03, (.7, .35, .05), sides=5); m.lathe('earth', [(.24, .95), (0, .97)], (.10, .06, .035), 8)
    for _ in range(7): a, k = G.random(2); m.beam('wood', (0, .95, 0), (math.cos(a * 6.28) * .2 * k, 1.35, math.sin(a * 6.28) * .2 * k), .02, (.12, .09, .05), sides=3, caps=False)
    bushy(m, (0, 1.38, 0), .3, 50, .075, (.075, .14, .045), .95); [m.ball('paint', (math.cos(a) * .3, .93, math.sin(a) * .3), .045, (.8, .35, .02), 4, 2) for a in np.arange(0, 6.28, .6)]; write('tulsi', [m, solid('Tulsi', [((-.45, -.3, -.45), (.45, 1, .45))])], reach=1.5, cell=.05)
def laundry():
    m = M('Posts_to70'); c = M('Clothes_to70')
    for x in (-2, 2): m.beam('wood', (x, -.3, 0), (x * 1.02, 1.95, .02), .07, BAMBOO, sides=5)
    P = m.rope('cloth', (-2, 1.9, 0), (2, 1.9, 0), .12, .015, (.5, .45, .38), 8); x = -1.75
    for w, h, k in ((.62, .8, (.55, .06, .09)), (.5, .5, (.62, .60, .52)), (.75, .95, (.07, .16, .34)), (.42, .55, (.70, .42, .06)), (.6, .75, (.10, .26, .13))):
        n = 5; t = np.linspace(0, 1, n + 1); X = x + t * w; Y = 1.9 - .48 * (1 - ((X) / 2) ** 2) * .25; Z = .03 * np.sin(t * 9 + x * 5); A = np.stack([X, Y, 0 * X], 1); B = np.stack([X + .02, Y - h, Z * 2.2], 1); q = np.stack([B[:-1], B[1:], A[1:], A[:-1]], 1); c.quads('flag', q, vary(k, n, .06)); x += w + .12
    write('laundry', [m, c], reach=1.)
def mat(name, kind):
    """grain and chillies drying on a straw mat"""
    m = M('Mat_to55_noshadow'); m.box('cloth', (-1.15, 0, -.8), (1.15, .03, .8), (.42, .33, .16), .5, 'D'); n = 5
    for i in range(n): m.box('cloth', (-1.15 + i * .46 + .2, .03, -.8), (-1.15 + i * .46 + .24, .034, .8), (.30, .22, .10), skip='DBF')
    if kind == 'chilli':
        for _ in range(120): x, z, a = G.uniform(-.95, .95), G.uniform(-.62, .62), G.random() * 6.28; m.beam('paint', (x, .045, z), (x + math.cos(a) * .14, .05, z + math.sin(a) * .14), .032, vary((.52, .025, .015), 1, .25)[0], sides=3, w2=.2, caps=False)
    else: P = [(G.uniform(-.55, .55), G.uniform(-.35, .35), G.uniform(.3, .55)) for _ in range(5)]; [m.slab('cloth', (x, .075, z), r * 1.1, r * .8, .045, vary((.60, .42, .13), 1, .08)[0], sides=9) for x, z, r in P]; m.beam('wood', (.3, .1, .2), (1.3, .12, .75), .03, BAMBOO, sides=5); m.box('wood', (.08, .08, .0), (.5, .1, .28), BAMBOO)
    write(name, [m], reach=.8, cell=.05)
def pots(): m = M('Pots_to50'); [pot(m, x, 0, z, r, c, k) for x, z, r, c, k in ((0, 0, .24, BRASS, 'brass'), (.5, .12, .2, BRASS, 'brass'), (-.42, .2, .22, (.36, .15, .08), 'plaster'), (.1, .5, .16, (.33, .13, .07), 'plaster'))]; write('pots', [m], reach=1., cell=.05)
def flowers(): m = M('Flowers_to50'); [marigold(m, x, 0, z, k) for x, z, k in ((0, 0, 1), (.42, .1, .85), (-.36, .16, .95))]; write('marigolds', [m], reach=1., cell=.05)
def yardwall(name='yard_wall', L=4., gap=False):
    m = M('Wall_to60'); f = M('Far_from60_noshadow'); f.box('paint', (-L / 2, -1.2, -.26), (L / 2, .88, .26), np.array(STONE) * 1.05, skip='D'); m.box('stone', (-L / 2, -1.2, -.24), (L / 2, .78, .24), stain(np.array((.27, .25, .22)) * .65, -.2, .6), 9., 'D')
    for q in (0, math.pi):
        with m.pen(-L / 2 * (1 if q == 0 else -1), -.5, .24 if q == 0 else -.24, q): m.stones(L, 1.28, STONE, size=.62)
    m.foot((-L / 2, 0, .32), (L / 2, 0, .32), 2); m.foot((L / 2, 0, -.32), (-L / 2, 0, -.32), 1)
    for x in np.arange(-L / 2, L / 2 - .1, .8): m.rock('stone', (x + .4, .8, G.normal(0, .02)), (.48, .15, .29), STONE, .35, 5, 3)
    write(name, [m, f, solid('Wall', [((-L / 2, -1.2, -.25), (L / 2, .9, .25))])], reach=2.)
def wallgate():
    """the gate in the wall of two families: two stone posts and a small roof; the leaf is its own file, seen from its hinge; and the bench for two in a niche of the same wall"""
    from village_bridges import block
    m, f = M('Gate_to140'), M('Far_from140_noshadow')
    for s in (-1, 1): block(m, (s * .87 - .21, -1.4, -.26), (s * .87 + .21, 1.9, .26), size=.42); m.foot((s * .87 - .3, 0, .34), (s * .87 + .3, 0, .34), 2)
    m.beam('wood', (-1.3, 1.98, 0), (1.3, 1.98, 0), .2, W * 1.8); [m.tiles('slate', (-1.5 * k, 2.0, .62 * k), (1.5 * k, 2.0, .62 * k), (-1.5 * k, 2.5, 0), (1.5 * k, 2.5, 0), SLATE, moss=.45, tw=.42, tl=.5, sag=.06) for k in (1, -1)]; m.beam('slate', (-1.45, 2.5, 0), (1.45, 2.5, 0), .2, np.array(SLATE) * .8, h=.14, sides=5)
    [m.clump((-.95 - .1 * i, .4 + .45 * i, -.24), (.3, .28, .2), (.085, .155, .035), 6, 3, 6, .13) for i in range(4)]; f.box('paint', (-1.1, -1, -.26), (1.1, 2.3, .26), np.array(STONE) * .9, skip='D')
    write('wall_gate', [m, f, solid('Posts', [((s * .87 - .21, -1.4, -.26), (s * .87 + .21, 1.9, .26)) for s in (-1, 1)])], reach=1.5, cell=.06)
    m = M('Leaf_to100'); k = np.arange(0, 1.27, .212); c = np.array((.10, .16, .15)); m.boxes('wood', np.stack([k + .01, 0 * k + .1, 0 * k - .03], 1), np.stack([k + .2, 1.62 + .07 * np.sin(k * 5), 0 * k + .03], 1), vary(c, len(k), .22)); m.boxes('wood', [[0, y, s * .055 - .025] for y in (.36, 1.24) for s in (-1, 1)], [[1.27, y + .13, s * .055 + .025] for y in (.36, 1.24) for s in (-1, 1)], W * 1.8)
    [m.box('metal', (-.03, y - .01, s * .085 - .006), (.42, y + .05, s * .085 + .006), (.24, .10, .045)) for y in (.40, 1.28) for s in (-1, 1)]; m.box('metal', (1.05, .78, -.07), (1.2, .92, .07), (.24, .10, .045)); write('wall_gate_leaf', [m, solid('Leaf', [((0, .05, -.05), (1.27, 1.65, .05))])], reach=.8, cell=.05)
    m = M('Bench_to90'); block(m, (-1.02, -1.7, -.42), (1.02, 0, .95), size=.5); m.box('stone', (-1.02, -.02, -.42), (1.02, .0, .95), (.33, .31, .28), .7, 'D'); block(m, (-1.02, -.2, -.42), (1.02, .98, -.16), size=.42); [m.rock('stone', (x, 1.0, -.29), (.38, .12, .2), STONE, .4, 6, 3) for x in (-.68, 0, .68)]
    m.box('wood', (-.95, .40, -.14), (.95, .46, .30), W * 2.9, .7); [m.box('stone', (x - .1, 0, -.12), (x + .1, .40, .26), (.26, .24, .21), skip='DU') for x in (-.7, .7)]; m.foot((-1.0, 0, .85), (1., 0, .85), 3, tall=.25); write('shared_bench', [m, solid('Bench', [((-1.02, -1.7, -.42), (1.02, 0, .95)), ((-1.02, 0, -.42), (1.02, 1.05, -.16)), ((-.95, 0, -.14), (.95, .46, .30))])], reach=1.2, cell=.06)
def shed():
    """open shed for a buffalo: four posts, thatch, a manger"""
    m, f = M('Shed_to140'), M('Hay_to60_noshadow'); from village_homes import roof
    for x in (-1.7, 1.7):
        for z in (-1.4, 1.4): m.beam('wood', (x, -.6, z), (x, 2.05, z), .16, W * 1.4, sides=6)
    roof(m, 'cloth', STRAW, 3.6, 3., 2., 1.05, .5, .5, thatch=True); m.boxes('wood', np.stack([np.arange(-1.7, 1.7, .14), 0 * np.arange(-1.7, 1.7, .14), 0 * np.arange(-1.7, 1.7, .14) - 1.45], 1), np.stack([np.arange(-1.7, 1.7, .14) + .11, 0 * np.arange(-1.7, 1.7, .14) + 1.35, 0 * np.arange(-1.7, 1.7, .14) - 1.38], 1), vary(BAMBOO, 25, .18)); m.box('wood', (-1.5, .25, -1.2), (.6, .7, -.7), W * 1.8); f.blades(np.stack([G.uniform(-1.4, .5, 160), 0 * G.random(160) + .6, G.uniform(-1.15, -.75, 160)], 1), .28, STRAW, .012); m.slab('earth', (0, .03, 0), 1.9, 1.6, .1, (.12, .075, .045), sides=9); m.beam('wood', (1.2, -.2, 1.2), (1.2, .7, 1.2), .09, W * 1.5, sides=6); write('buffalo_shed', [m, f, solid('Shed', [((x - .1, 0, z - .1), (x + .1, 2, z + .1)) for x in (-1.7, 1.7) for z in (-1.4, 1.4)] + [((-1.7, 0, -1.5), (1.7, 1.35, -1.35)), ((-1.5, 0, -1.2), (.6, .7, -.7))])], reach=2.5)
def maizerack():
    m, d = M('Rack_to90'), M('Corn_to60')
    for x in (-1.2, 1.2): m.beam('wood', (x, -.3, 0), (x, 3.1, 0), .11, W * 1.6, sides=6)
    m.tiles('slate', (-1.5, 2.95, .6), (1.5, 2.95, .6), (-1.5, 3.4, -.02), (1.5, 3.4, -.02), STRAW, tw=.3); m.tiles('slate', (1.5, 2.95, -.6), (-1.5, 2.95, -.6), (1.5, 3.4, .02), (-1.5, 3.4, .02), STRAW, tw=.3)
    for y in (1.25, 1.8, 2.35, 2.9): maize(d, -1.2, 1.2, y, 0, .19)
    write('maize_rack', [m, d, solid('Rack', [((-1.3, 0, -.12), (1.3, 3, .12))])], reach=1.5, cell=.07)
def doko():
    m = M('Doko_to45')
    with m.pen(0, 0, 0): m.lathe('cloth', [(0, .02), (.13, 0), (.2, .3), (.3, .58), (.31, .6), (.28, .58), (.18, .3), (.1, .06), (0, .06)], (.30, .22, .09), 12, False); [m.lathe('cloth', [(np.interp(y, [0, .3, .58], [.135, .205, .305]), y), (np.interp(y, [0, .3, .58], [.14, .21, .31]) + .008, y + .02), (np.interp(y, [0, .3, .58], [.14, .21, .31]), y + .04)], (.19, .13, .05), 12, False) for y in (.16, .42)]
    m.leaves(np.stack([G.normal(0, .12, 50), G.uniform(.5, .82, 50), G.normal(0, .12, 50)], 1), .16, (.10, .2, .04)); write('doko', [m], reach=.8, cell=.05)
def bench():
    m = M('Bench_to90'); m.box('stone', (-.85, .36, -.24), (.85, .47, .24), (.33, .31, .28), .5); [m.box('stone', (x - .13, -.3, -.2), (x + .13, .36, .2), (.26, .24, .21), skip='DU') for x in (-.6, .6)]; m.foot((-.9, 0, .22), (.9, 0, .22), 3, tall=.3); write('stone_bench', [m, solid('Bench', [((-.85, 0, -.24), (.85, .47, .24))])], reach=1., cell=.06)
def lanterns():
    m = M('Lantern_to160'); m.box('stone', (-.26, -.3, -.26), (.26, .12, .26), STONE, skip='D'); m.beam('stone', (0, .12, 0), (0, .85, 0), .2, (.31, .29, .26), sides=7, caps=False); m.box('stone', (-.23, .85, -.23), (.23, .95, .23), STONE); [m.box('stone', (x - .035, .95, z - .035), (x + .035, 1.25, z + .035), STONE, skip='DU') for x in (-.17, .17) for z in (-.17, .17)]
    m.quads('stone', [[[-.33 * a - .33 * b, 1.24, .33 * a - .33 * b], [.33 * a - .33 * b, 1.24, .33 * a + .33 * b], [.05 * a - .05 * b, 1.5, .05 * a + .05 * b], [-.05 * a - .05 * b, 1.5, .05 * a - .05 * b]] for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))], (.24, .23, .21)); m.box('stone', (-.33, 1.21, -.33), (.33, 1.245, .33), (.22, .21, .19)); m.ball('stone', (0, 1.55, 0), .07, STONE, 6, 4); m.lathe('brass', [(0, .96), (.05, .955), (.075, 1.), (0, .99)], BRASS, 8); write('lantern_stone', [m, solid('Lantern', [((-.22, 0, -.22), (.22, 1.4, .22))])], reach=1., cell=.05)
    m = M('Lantern_to160'); m.beam('wood', (0, -.4, 0), (0, 2.35, 0), .11, W * 1.6, sides=6, caps='end'); m.beam('wood', (0, 2.2, 0), (0, 2.3, .55), .07, W * 1.6, caps='end'); m.beam('wood', (0, 1.75, 0), (0, 2.22, .34), .05, W * 1.6, caps=False); hang(m, 0, 2.24, .48); m.rock('stone', (0, 0, 0), (.22, .14, .22), STONE, .3, 6, 3); write('lantern_post', [m, solid('Lantern', [((-.08, 0, -.08), (.08, 2.3, .08))])], reach=1., cell=.05)
    m = M('Lantern_to90'); hang(m, 0, 0, 0); write('lantern_hanging', [m], ground=None, reach=.6, cell=.04)
def hang(m, x, y, z):
    """a brass lantern hanging from (x, y, z); its light is 0.3 below"""
    with m.pen(x, y, z): m.beam('metal', (0, 0, 0), (0, -.1, 0), .012, IRON, sides=3, caps=False); m.lathe('brass', [(.115, -.19), (.13, -.18), (.03, -.1), (0, -.1)], BRASS, 7, False); m.lathe('brass', [(0, -.42), (.1, -.42), (.115, -.4), (.1, -.385), (0, -.385)], BRASS, 7, False); [m.beam('brass', (math.cos(a) * .1, -.4, math.sin(a) * .1), (math.cos(a) * .1, -.18, math.sin(a) * .1), .014, BRASS, sides=3, caps=False) for a in np.arange(.4, 6.5, 1.571)]
def signpost():
    """arms are separate so each junction can point its own way"""
    m = M('Post_to90'); m.beam('wood', (0, -.4, 0), (0, 2.1, 0), .12, W * 1.9, sides=6); m.rock('stone', (0, 0, 0), (.26, .16, .24), STONE, .4, 7, 4); m.beam('wood', (0, 2.1, 0), (0, 2.2, 0), .16, W * 1.4, sides=6, w2=.2); write('signpost', [m, solid('Post', [((-.08, 0, -.08), (.08, 2, .08))])], reach=1., cell=.05)
    m = M('Arm_to90'); m.tris('wood', [[[.95, -.11, .03], [1.1, .02, .03], [.95, .15, .03]], [[.95, .15, -.02], [1.1, .02, -.02], [.95, -.11, -.02]]], W * 2.6); m.box('wood', (.02, -.11, -.02), (.95, .15, .03), W * 2.6, .5); m.quads('wood', [[[.95, .15, .03], [1.1, .02, .03], [1.1, .02, -.02], [.95, .15, -.02]], [[1.1, .02, .03], [.95, -.11, .03], [.95, -.11, -.02], [1.1, .02, -.02]]], W * 2); write('signpost_arm', [m], ground=None, reach=.6, cell=.05)

def paw_board():
    """two crooked planks on two sticks, nailed together by somebody without thumbs; the words are written on the front (+z)"""
    m = M('Board_to110'); m.beam('wood', (-.46, -.4, -.05), (-.41, 1.3, -.03), .075, W * 1.5, sides=5, w2=.8); m.beam('wood', (.40, -.4, -.05), (.47, 1.22, -.03), .07, W * 1.5, sides=5, w2=.8)
    for y, tilt, c, l, r in ((.62, .035, 2.5, -.72, .70), (.90, -.025, 2.9, -.66, .74)):
        m.quads('wood', [[[l, y + l * tilt, .03], [r, y + r * tilt, .03], [r - .03, y + .26 + r * tilt, .03], [l + .02, y + .26 + l * tilt, .03]]], W * c); m.quads('wood', [[[r, y + r * tilt, -.01], [l, y + l * tilt, -.01], [l + .02, y + .26 + l * tilt, -.01], [r - .03, y + .26 + r * tilt, -.01]], [[l + .02, y + .26 + l * tilt, .03], [r - .03, y + .26 + r * tilt, .03], [r - .03, y + .26 + r * tilt, -.01], [l + .02, y + .26 + l * tilt, -.01]], [[r, y + r * tilt, .03], [r, y + r * tilt, -.01], [r - .03, y + .26 + r * tilt, -.01], [r - .03, y + .26 + r * tilt, .03]], [[l, y + l * tilt, -.01], [l, y + l * tilt, .03], [l + .02, y + .26 + l * tilt, .03], [l + .02, y + .26 + l * tilt, -.01]]], W * c * .8)
    for x, y, r, s in ((.50, .73, .062, .82), (.405, .80, .026, 1.3), (.462, .845, .027, 1.3), (.53, .85, .027, 1.3), (.59, .81, .026, 1.3)):        # his name
        k = np.arange(9) * math.tau / 8; m.tris('plaster', [[[x, y, .042], [x + r * math.cos(b), y + r * s * math.sin(b), .042], [x + r * math.cos(c), y + r * s * math.sin(c), .042]] for b, c in zip(k, k[1:])], (.80, .74, .58))
    write('paw_board', [m], reach=.8, cell=.05)

def rocks():
    for i, (r, mo) in enumerate((((.5, .35, .42), .3), ((.8, .6, .7), .4))): m = M('Rock_to120'); m.rock('stone', (0, r[1] * .4, 0), r, STONE, mo, 9, 6); write(f'rock_{i + 1}', [m, solid('Rock', [((-r[0] * .7, 0, -r[2] * .7), (r[0] * .7, r[1] * 1.2, r[2] * .7))])], reach=1.)
def banana():
    m = M('Plant_to90');
    for x, z, h in ((0, 0, 2.3), (.5, .3, 1.7), (-.35, .45, 1.3)):
        m.beam('leaf', (x, -.2, z), (x + .05, h, z), .2 * h / 2, (.22, .24, .08), sides=7, w2=.55, smooth=True, caps=False)
        for i in range(7):
            a = i * 2.4 + x; L = h * .75; t = np.linspace(0, 1, 5); X = t * L; Y = L * (1.0 * t - 1.05 * t * t); C = np.stack([x + np.cos(a) * X, h - .05 + Y, z + np.sin(a) * X], 1); w = (.16 * h * np.sin(np.clip(t * .9 + .12, 0, 1) * math.pi) ** .7)[:, None]; s = np.array([-math.sin(a), -.25, math.cos(a)]); s2 = np.array([math.sin(a), -.25, -math.cos(a)])
            for q in (s, s2): m.quads('leaf', np.stack([C[:-1], C[1:], C[1:] + q * w[1:], C[:-1] + q * w[:-1]], 1), vary((.12, .26, .045), 4, .12), np.broadcast_to([0, 1., 0], (4, 4, 3)))
    write('banana', [m], reach=2.)
def smoke():
    m = M('Smoke_to140_noshadow'); n = 7
    for i in range(n): m.tris('smoke', [[[-1, 0, 0], [1, 0, 0], [1, 7, 0]], [[-1, 0, 0], [1, 7, 0], [-1, 7, 0]]], (i / n, 0, 0), uv=[[[0, 0], [1, 0], [1, 1]], [[0, 0], [1, 1], [0, 1]]])
    write('kitchen_smoke', [m], ao=False)
def cairn(): m = M('Cairn_to160'); y = 0.; [m.rock('stone', (G.normal(0, .06), i * .24 + .1, G.normal(0, .06)), (.62 - i * .1, .17, .55 - i * .09), vary(STONE, 1, .2)[0], .2, 8, 5) for i in range(6)]; write('cairn', [m, solid('Cairn', [((-.45, 0, -.4), (.45, 1.2, .4))])], reach=1.)
def flagpole():
    """a tall prayer flag on a pole (lungdar)"""
    m, c = M('Pole_to250'), M('Flag_to250_noshadow'); m.beam('wood', (0, -.5, 0), (0, 6.2, 0), .11, BAMBOO, sides=6, w2=.5); m.rock('stone', (0, 0, 0), (.4, .25, .4), STONE, .2, 7, 4); m.ball('brass', (0, 6.25, 0), .08, BRASS, 6, 4)
    for i in range(5): y0, y1 = 5.9 - i, 4.95 - i; c.quads('flag', [[[.05, y1, 0], [.62, y1 - .04, .03], [.62, y0 - .04, .03], [.05, y0, 0]]], np.array(FLAGS[i]))
    write('flag_pole', [m, c], reach=1.)
def flagline(): m = M('Flags_to250_noshadow'); m.flags((-5, 0, 0), (5, 0, 0), .8, .42, .5); [m.beam('wood', (x * 1.02, -4.6, 0), (x, .15, 0), .1, BAMBOO, sides=6) for x in (-5, 5)]; write('flag_line_10m', [m], ao=False)
def unswept():
    """a yard that nobody has swept for a long time: dry leaves, weeds, a broken pot"""
    m = M('Leaves_to55_noshadow'); n = 90; m.litter(np.stack([G.uniform(-3.6, 3.6, n), 0 * G.random(n) + .02, G.normal(0, .8, n)], 1), .10, (.30, .17, .06)); [m.tuft((G.uniform(-3.4, 3.4), -.02, G.normal(0, .9)), G.uniform(.2, .45), (.20, .20, .07)) for _ in range(16)]
    [m.slab('plaster', (1.9 + G.normal(0, .25), .06, .3 + G.normal(0, .2)), .12, .09, .05, (.36, .14, .07), G.random() * 6, 5) for _ in range(5)]; write('yard_unswept', [m], ao=False)
def lane():
    """poles beside the lane, and a string from one to the next, 12 m, drawn from its middle: paper flags and small lights"""
    m = M('Pole_to160'); m.beam('wood', (0, -.6, 0), (0, 5.3, 0), .13, BAMBOO, sides=6, w2=.6); [m.beam('wood', (0, y, 0), (0, y + .05, 0), .15, np.array(BAMBOO) * .5, sides=6) for y in (1.1, 2.3, 3.4, 4.5)]; m.rock('stone', (.05, 0, 0), (.3, .2, .28), STONE, .2, 7, 4); write('lane_pole', [m, solid('Pole', [((-.1, 0, -.1), (.1, 3, .1))])], reach=1.)
    m, g = M('String_to170_noshadow'), M('Lights_to260_noshadow'); y = lambda x: -.95 * (1 - (x / 6) ** 2); x = np.linspace(-6, 6, 13); [m.beam('flag', (a, y(a), 0), (b, y(b), 0), .025, (.45, .38, .28), sides=3, caps=False) for a, b in zip(x[:-1], x[1:])]
    for i, a in enumerate(np.linspace(-5.6, 5.6, 25)):
        if i % 3 == 2: g.ball('glow', (a, y(a) - .13, 0), (.055, .085, .055), (1, .36, .06), 5, 3)
        else: c = FLAGS[i % 5]; m.tris('flag', [[[a - .16, y(a - .16), 0], [a, y(a) - .42, .02], [a + .16, y(a + .16), 0]], [[a + .16, y(a + .16), 0], [a, y(a) - .42, .02], [a - .16, y(a - .16), 0]]], np.array([c, np.array(c) * .8]))
    write('lane_string', [m, g], ao=False)
PROPS = dict(yard_unswept=unswept, lane_pole=lane, haystack=haystack, woodpile=woodpile, tulsi=tulsi, laundry=laundry, mat_grain=lambda: mat('mat_grain', 'grain'), mat_chilli=lambda: mat('mat_chilli', 'chilli'), pots=pots, marigolds=flowers, yard_wall=yardwall, wall_gate=wallgate, buffalo_shed=shed, maize_rack=maizerack, doko=doko, stone_bench=bench,
             lanterns=lanterns, signpost=signpost, paw_board=paw_board, rocks=rocks, banana=banana, kitchen_smoke=smoke, cairn=cairn, flag_pole=flagpole, flag_line=flagline,
             tree_pipal=lambda: tree('tree_pipal', 11.5, 6.4, [(-.75, 0, .95, -.5, -.2), (.8, .15, .8, .6, .3)], (.142, .254, .051), 5, roots=3, leaves=900, size=.26), tree_shade=lambda: tree('tree_shade', 9.5, 6., [(0, 0, .95, .2, .1)], (.123, .219, .048), 6, leaves=700, size=.26), tree_walnut=lambda: tree('tree_walnut', 10.5, 5.6, [(0, 0, .8, -.2, .2)], (.17, .26, .055), 8, leaves=700, size=.24),
             tree_orange=lambda: tree('tree_orange', 3.1, 1.7, [(0, 0, .2, .05, .05)], (.104, .210, .048), 9, leaves=70, size=.17, fruit=(.90, .33, .02), to=30, cut=(7, 4), limbs=4), **{'pile_' + k: (lambda k=k: pile('pile_' + k, k)) for k in ('potato', 'mustard', 'radish', 'chilli', 'maize', 'pumpkin', 'orange', 'onion', 'cauliflower', 'tomato', 'ginger', 'lemon')})
