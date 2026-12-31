"""The farm of Tara Ghar: beds and crops, sheds, fence, pond edge."""
from village_kit import *
from village_homes import W, roof, farroof, firewood, pot
from village_props import leafy, gourd, star, sun, crop_one, basket, hang, heap
from village_bridges import block
import village_props as props
BX, BZ = 2.1, .62                                                           # half size of a bed
def re(seed): import village_kit as kit; kit.G = globals()['G'] = props.G = np.random.default_rng(seed)
def spots(n, rows=2): k = n // rows; return [(-BX + .28 + (i + .5) * (2 * BX - .56) / k + G.normal(0, .04), (r - (rows - 1) / 2) * (.62 if rows == 2 else 0) + G.normal(0, .03)) for r in range(rows) for i in range(k)]
def crop(kind, n, rows, draw):
    """Stage1 to Stage4: draw(mesh, place, stage) puts one plant"""
    re(sum(map(ord, kind))); S = [M(f'Stage{i}') for i in (1, 2, 3, 4)]
    for x, z in spots(n, rows):
        for i, m in enumerate(S): draw(m, np.array([x, .15, z]), i + 1)
    write('crop_' + kind, S, ground=.1, reach=.8, cell=.06)
def rosette(m, p, r, n, size, c, up=.7):
    """leaves growing out of one point"""
    a = G.random(n) * 6.28; d = np.stack([np.cos(a), 0 * a + up * G.uniform(.5, 1.6, n), np.sin(a)], 1); s = np.stack([-np.sin(a), 0 * a, np.cos(a)], 1) * size * .42; L = (r * G.uniform(.7, 1.15, n))[:, None]; mid = p + d * L * .6; tip = p + d * L * [1, .72, 1]
    m.quads('leaf', np.stack([np.broadcast_to(p, mid.shape), mid + s, tip, mid - s], 1), vary(c, n, .18), np.broadcast_to([0., 1, 0], (n, 4, 3)))
def potato(m, p, i): k = (.3, .6, .9, 1.)[i - 1]; leafy(m, p + [0, .2 * k, 0], .22 * k, (9, 16, 26, 28)[i - 1], .17 * k + .03, (.075, .17, .04), .9); i == 4 and [m.ball('paint', p + [math.cos(a) * .22, .025, math.sin(a) * .22], (.055, .038, .044), sun((.50, .32, .15)), 6, 3) for a in G.uniform(0, 6) + np.array([0, 1.1, 3.4])]; i == 3 and [(m.bloom(q, .040, (.74, .66, .80)), m.ball('paint', q + [0, .012, 0], .010, (.85, .62, .06), 4, 2)) for q in p + G.normal(0, .09, (4, 3)) * [1, .2, 1] + [0, .43, 0]]
def mustard(m, p, i): k = (.3, .6, .9, 1.05)[i - 1]; rosette(m, p, .32 * k, (6, 12, 20, 24)[i - 1], .24 * k, (.10, .25, .035), 1.); i == 4 and m.leaves(p + G.normal(0, .07, (9, 3)) * [1, .6, 1] + [0, .44, 0], .035, (.75, .58, .04))
def radish(m, p, i): k = (.3, .6, .85, 1.)[i - 1]; rosette(m, p, .26 * k, (5, 9, 13, 15)[i - 1], .15 * k, (.085, .20, .04), 1.6); i > 2 and m.beam('paint', p + [0, -.05, 0], p + [0, .06 if i == 4 else .025, 0], .085 if i == 4 else .06, (.70, .62, .58), sides=7, w2=.75)
def chilli(m, p, i):
    k = (.25, .55, .85, 1.)[i - 1]; m.beam('wood', p, p + [0, .4 * k, 0], .025, (.12, .13, .05), sides=4, caps=False); leafy(m, p + [0, .42 * k, 0], .20 * k, (8, 16, 26, 28)[i - 1], .15 * k + .02, (.065, .165, .035), 1.2)
    if i > 2:
        for j in range(8): a = j * 2.4; r = .20 + .02 * (j % 2); q = p + [math.cos(a) * r, .33 + .035 * j, math.sin(a) * r]; o = np.array([math.cos(a), 0, math.sin(a)]); m.beam('paint', q, q + o * .012 - [0, .11, 0], .030, vary((.66, .03, .015) if i == 4 else (.16, .34, .05), 1, .1)[0], sides=5, w2=.15, smooth=True, caps=False)
def maize_plant(m, p, i):
    h = (.25, .8, 1.5, 1.85)[i - 1]; m.beam('leaf', p, p + [.03, h, 0], .04 + .012 * i, (.16, .27, .06), sides=5, w2=.4, caps=False)
    for j in range((3, 5, 7, 8)[i - 1]):
        a = j * 2.5 + p[0] * 9; L = h * .42 + .08; t = np.linspace(0, 1, 5); C = p + np.stack([np.cos(a) * t * L, h * (.18 + .1 * j) + L * (.75 * t - .95 * t * t), np.sin(a) * t * L], 1); w = (.05 * min(1, h) * np.sin(np.clip(t + .18, 0, 1) * math.pi) ** .6)[:, None] * np.array([-math.sin(a), 0, math.cos(a)]); m.quads('leaf', np.stack([C[:-1] - w[:-1], C[:-1] + w[:-1], C[1:] + w[1:], C[1:] - w[1:]], 1), vary((.10, .22, .04) if i < 4 else (.17, .24, .055), 4, .1), np.broadcast_to([0., 1, 0], (4, 4, 3)))
    if i > 2: m.blades(np.repeat([p + [.03, h - .04, 0]], 6, 0), .3, (.45, .36, .13), .008, bend=.5)
    if i == 4: [m.beam('paint', p + [s * .03, h * q, .02], p + [s * .10, h * q + .2, .05], .062, (.68, .42, .05), sides=6, w2=.6) or m.beam('leaf', p + [s * .02, h * q - .04, .015], p + [s * .075, h * q + .1, .035], .07, (.22, .32, .09), sides=5, w2=1.25, caps=False) for s, q in ((1, .42), (-1, .54))]
def pumpkin(m, p, i):
    k = (.25, .6, .9, 1.)[i - 1]; n = (4, 9, 14, 15)[i - 1]
    for _ in range(n): c = p + [G.normal(0, .3 * k), .10 + G.uniform(0, .16) * k, G.normal(0, .2 * k)]; r = .13 * (.5 + .6 * k); a = np.arange(11) * 2 * math.pi / 10 + G.random() * 6; q = r * np.array([.45, .95, .80, 1.12, .84, 1.22, .84, 1.12, .80, .95, .45]); R = np.stack([np.cos(a) * q, .030 * np.cos(a * 5) + G.normal(0, .01), np.sin(a) * q], 1) + c; w = vary((.09, .21, .04), 1, .2)[0]; m.tris('leaf', np.stack([np.broadcast_to(c - [0, .03, 0], (10, 3)), R[1:], R[:-1]], 1), np.broadcast_to([w * 1.7, w, w], (10, 3, 3)), n=np.broadcast_to([0., 1, 0], (10, 3, 3)))
    i == 3 and [m.leaves(p + G.normal(0, .05, (6, 3)) + [G.normal(0, .25), .28, G.normal(0, .15)], .06, (.75, .42, .03)) for _ in range(2)]
    if i > 2:
        r = .11 if i == 3 else .23; gourd(m, p + [G.normal(0, .1), .0, .12], r, (.70, .27, .03) if i == 4 else (.25, .32, .06))
def straps(m, p, h, n, w, c, droop=.25):
    """long flat leaves that stand up in a fan and bend over at the tip"""
    a = np.arange(n) * 2.4 + G.random() * 6; o = np.stack([np.cos(a), 0 * a, np.sin(a)], 1); s = np.stack([-np.sin(a), 0 * a, np.cos(a)], 1) * w; L = (h * G.uniform(.75, 1.1, n))[:, None]; up = np.array([0, 1., 0]); mid = p + up * L * .62 + o * L * .16; tip = p + up * L * (.98 - droop) + o * L * (.34 + droop); N = np.broadcast_to([0., 1, 0], (n, 4, 3))
    m.quads('leaf', np.stack([p - s, p + s, mid + s * .9, mid - s * .9], 1), vary(np.array(c) * .85, n, .12), N); m.quads('leaf', np.stack([mid - s * .9, mid + s * .9, tip + s * .1, tip - s * .1], 1), vary(np.array(c) * (1.15 if droop < .4 else (2.3, 1.45, .7)), n, .12), N)
def garlic(m, p, i): k = (.16, .32, .46, .46)[i - 1]; straps(m, p, k, (3, 4, 6, 6)[i - 1], .010 + .012 * k, (.10, .225, .135), .52 if i == 4 else .12); i == 4 and m.ball('paint', p + [0, .035, 0], (.052, .055, .052), vary((.78, .70, .68), 1, .06)[0], 6, 3)
def cauliflower(m, p, i):
    k = (.26, .55, .85, 1.)[i - 1]
    for j in range((4, 7, 10, 10)[i - 1]):                                        # broad leaves with a pale rib, the inner ones upright
        a = j * 2.4 + p[0] * 5; o, s, inner = np.array([math.cos(a), 0, math.sin(a)]), np.array([-math.sin(a), 0, math.cos(a)]), j > 6; L = k * (.30 if inner else .40) * G.uniform(.9, 1.1); rise = 1.0 if inner else .55; w = L * .36
        A, B, C, D = p + [0, .03, 0], p + o * L * .42 + [0, L * rise * .6, 0], p + o * L * .82 + [0, L * rise * .92, 0], p + o * L * 1.05 + [0, L * rise * .80, 0]; c = vary((.10, .215, .10), 1, .12)[0]; N = np.broadcast_to([0., 1, 0], (3, 4, 3))
        for q in (1, -1): m.quads('leaf', [[A, A + s * q * w * .25, B + s * q * w + [0, .03, 0], B], [B, B + s * q * w + [0, .03, 0], C + s * q * w * .8 + [0, .02, 0], C], [C, C + s * q * w * .8 + [0, .02, 0], D, D]], c * (1.12 if q > 0 else .92), N)
        m.quads('leaf', [[A - s * .012 * k + [0, .006, 0], A + s * .012 * k + [0, .006, 0], B + s * .009 * k + [0, .008, 0], B - s * .009 * k + [0, .008, 0]]], (.42, .50, .32), N[:1])
    if i > 2: r = .07 if i == 3 else .135; white = np.array((.86, .82, .68)); m.ball('paint', p + [0, .10 + r * .5, 0], (r, r * .72, r), white, 8, 4); [m.ball('paint', p + [math.cos(t) * r * .62, .10 + r * .92, math.sin(t) * r * .62], r * .42, white * G.uniform(.93, 1.05), 5, 3) for t in np.arange(5) * 1.2566]
def buckwheat(m, p, i):
    """phapar: red stems, heart leaves, a cloud of white and pink"""
    h = (.14, .38, .66, .74)[i - 1] * G.uniform(.88, 1.12); lean = G.normal(0, .07, 2); top = p + [lean[0], h, lean[1]]; red = (.36, .09, .06); m.beam('leaf', p, top, .014 + .003 * i, red, sides=3, w2=.5, caps=False); n = (2, 3, 4, 4)[i - 1]; t = np.linspace(.35, .8, n)[:, None]; m.leaves(p + (top - p) * t + G.normal(0, .05, (n, 3)) * [1, .3, 1], .055 + .03 * min(h, .5), (.10, .22, .05), n=np.broadcast_to([0., 1, 0], (n, 3)), slim=.8)
    if i > 2:
        E = [top] + [top + [math.cos(a) * .12, -.10 * h - .02, math.sin(a) * .12] for a in G.uniform(0, 6.28) + np.array([0, 2.6])]; [m.beam('leaf', p + (top - p) * .62, e, .010, red, sides=3, caps=False) for e in E[1:]]
        for e in E: c = np.array([(.90, .80, .80), (.88, .56, .64), (.92, .86, .84), (.80, .34, .46)])[G.integers(4 if i == 4 else 3, size=4)]; m.leaves(e + G.normal(0, .036, (4, 3)) + [0, .02, 0], .050 if i == 4 else .034, c, n=np.broadcast_to([0., 1, 0], (4, 3)), slim=.8)
        i == 4 and m.leaves(E[0] + G.normal(0, .04, (3, 3)) - [0, .05, 0], .024, (.13, .055, .03), slim=.8)          # the first dark grains
def tomato(m, p, i):
    k = (.22, .5, .85, 1.)[i - 1]; m.beam('wood', p - [0, .05, 0], p + [.02, 1.12, .01], .034, (.46, .36, .16), sides=5, w2=.8, caps='end'); leafy(m, p + [0, .10 + .40 * k, 0], .19 * k + .02, (9, 18, 28, 28)[i - 1], .18 * k + .03, (.07, .17, .04), 1.95); i > 1 and m.beam('cloth', p + [-.03, .75 * k, .02], p + [.05, .76 * k, .02], .05, (.62, .52, .34), h=.018, sides=4)
    if i > 2:
        for j in range(6): a = j * 2.4; y = .22 + .11 * j; r = .225 * math.sqrt(max(.1, 1 - ((y - .5) / .50) ** 2)); q = p + [math.cos(a) * r, y, math.sin(a) * r]; w = .056 if i == 4 else .036; m.ball('paint', q, (w, w * .88, w), sun(vary((.78, .045, .018) if i == 4 else (.26, .42, .07), 1, .1)[0]), 6, 3); star(m, q + [0, w * .8, 0], w * .75)
def bean(m, p, i):
    """three sticks tied at the top; it climbs a little further at every stage"""
    top = p + [0, 1.32, 0]; k = (.16, .5, .9, 1.)[i - 1]
    for j in range(3):
        a = j * 2.094 + p[0]; foot = p + [math.cos(a) * .30, -.04, math.sin(a) * .30]; m.beam('wood', foot, foot + (top - foot) * 1.10, .026, (.40, .30, .14), sides=4, caps='end'); at = lambda q: foot + (top - foot) * q
        for q in ((.10,), (.16, .40), (.16, .42, .68), (.18, .46, .74))[i - 1]: leafy(m, at(q), .07 + .04 * k, 9, .14 + .05 * k, (.10, .22, .045), 1.9)
        if i == 3: m.leaves(np.array([at(q) + [math.cos(a + d) * .14, .04, math.sin(a + d) * .14] for q, d in ((.3, .5), (.42, -.6), (.6, .2), (.72, -.3))]), .055, np.array([(.88, .84, .90), (.52, .28, .66), (.88, .84, .90), (.52, .28, .66)]), slim=.8)
        if i == 4: [m.beam('paint', at(q) + [math.cos(a + d) * .17, .05, math.sin(a + d) * .17], at(q) + [math.cos(a + d) * .20, -.20, math.sin(a + d) * .20], .034, vary((.46, .58, .15), 1, .08)[0], sides=5, w2=.35, smooth=True, caps=False) for q, d in ((.30, .8), (.44, -.7), (.58, .3), (.72, -.5))]
    m.beam('cloth', top - [0, .03, 0], top + [0, .03, 0], .07, (.62, .52, .34), sides=5)
def marigold(m, p, i):
    k = (.28, .6, .9, 1.)[i - 1]; leafy(m, p + [0, .18 * k, 0], .18 * k, (8, 14, 22, 24)[i - 1], .14 * k + .02, (.065, .165, .04), .95)
    for j in range((0, 0, 4, 6)[i - 1]):                                          # a pompom: a crimped edge, full and lighter towards the outside
        a = j * 2.4 + p[0] * 7; r = (.04, .12, .13, .15, .16, .17)[j]; q = p + [math.cos(a) * r, .40 * k - r * .55 + .03 * (j % 2), math.sin(a) * r]; c = np.array(((.88, .32, .01), (.92, .60, .02))[(j + int(p[0] * 50)) % 2])
        with m.pen(*q, k=.066 if i == 4 else .042): m.lathe('paint', [(.25, -.45), (1, 0), (.62, .50), (0, .46)], lambda v: np.clip(c * (.62 + .5 * np.hypot(v[:, :1], v[:, 2:])), 0, 1).astype(np.float32), 8, shape=lambda t: 1 - .16 * (np.arange(9) % 2))
def square(kind, places, draw):
    """one square metre of the field, Stage1 to Stage4 (scripts/village/field.gd)"""
    re(sum(map(ord, kind)) + 1); S = [M(f'Stage{i}') for i in (1, 2, 3, 4)]
    for x, z in places:
        for i, m in enumerate(S): draw(m, np.array([x + G.normal(0, .02), .12, z]), i + 1)
    write('square_' + kind, S, ground=.08, reach=.8, cell=.06)
def square_soil():
    re(93); m = M('Soil'); u, v = np.linspace(-1, 1, 7), np.linspace(-1, 1, 13); U, V = np.meshgrid(u, v); X, Z = U * .56, V * .56; e = np.maximum(abs(U) ** 16, abs(V) ** 16)
    Y = (.07 - .05 * np.cos(4 * math.pi * Z)) * (1 - e) - .01 * e + G.normal(0, .012, X.shape); P = np.stack([X + G.normal(0, .012, X.shape), Y, Z], -1); q = np.stack([P[1:, :-1], P[1:, 1:], P[:-1, 1:], P[:-1, :-1]], 2).reshape(-1, 4, 3)
    m.quads('soil', q, vary((.13, .072, .040), len(q), .1)); write('square_soil', [m], reach=.6, cell=.05)
def beds():
    re(90); m = M('Soil_to130_noshadow'); n, k = 12, 5; u, v = np.linspace(-1, 1, n + 1), np.linspace(-1, 1, k + 1)
    for name, f in (('bed_bare', lambda X, Z: .06 + .03 * np.sin(X * 5 + Z * 3) * np.sin(Z * 7 - X)), ('bed_dug', lambda X, Z: .09 + .06 * np.cos(Z / .31 * math.pi))):
        re(91); m = M('Soil_to130_noshadow'); U, V = np.meshgrid(u, v); X, Z = U * BX, V * BZ; e = np.maximum(abs(U) ** 8, abs(V) ** 6); Y = f(X, Z) * (1 - e) - .10 * e + G.normal(0, .016, X.shape); P = np.stack([X + G.normal(0, .02, X.shape), Y, Z + G.normal(0, .015, X.shape)], -1); q = np.stack([P[1:, :-1], P[1:, 1:], P[:-1, 1:], P[:-1, :-1]], 2).reshape(-1, 4, 3); m.quads('soil', q, vary((.13, .072, .040) if name == 'bed_dug' else (.17, .105, .062), len(q), .1))
        [m.rock('stone', (G.uniform(-BX, BX), .0, s * (BZ + .06)), (.15, .09, .10), STONE, .2, 5, 3) for s in (-1, 1) for _ in range(2)]; write(name, [m], reach=.6, cell=.05)
    re(92); m = M('Weeds_to90_noshadow'); p = lambda n: np.stack([G.uniform(-BX, BX, n), 0 * G.random(n) + .02, G.uniform(-BZ, BZ, n)], 1); m.blades(p(44), .68, (.13, .19, .045), .06); m.blades(p(12), .8, (.30, .27, .10), .045); [rosette(m, q, .38, 5, .24, (.075, .15, .035), .6) for q in p(6)]; [m.clump(q + [0, .22, 0], .27, (.085, .16, .04), 6, 3, 5, .1) for q in p(4)]; m.leaves(p(10) + [0, .55, 0], .05, (.62, .55, .58)); write('bed_weeds', [m], reach=.8, cell=.07)
def fence():
    """bamboo fence, 2.4 m; and one that fell over"""
    for name, broken in (('fence_panel', False), ('fence_broken', True)):
        re(110 + broken); m, f = M('Fence_to45_noshadow'), M('Far_from45_noshadow'); f.quads('paint', [[[x - .035, 0, .03], [x + .035, 0, .03], [x + .035, 1.18, .03], [x - .035, 1.18, .03]] for x in np.arange(-1.05, 1.1, .235)] + [[[-1.2, y - .045, .05], [1.2, y - .045, .05], [1.2, y + .045, .05], [-1.2, y + .045, .05]] for y in (.42, .98)] + [[[-1.27, 0, .04], [-1.13, 0, .04], [-1.13, 1.28, .04], [-1.27, 1.28, .04]]], BAMBOO, both=True)
        for x in (-1.2, 1.2): m.beam('wood', (x, -.5, 0), (x + G.normal(0, .03), 1.28 if not broken or x < 0 else .7, G.normal(0, .03) + (.1 if broken else 0)), .15, W * 2., sides=5, caps='end' if broken else False); m.beam('wood', (x, 1.25, 0), (x, 1.36, 0), .19, W * 1.5, sides=5, w2=.01, caps=False) if not broken else None
        for y in (.42, .98): m.beam('wood', (-1.25, y, .07), (1.25, y + G.normal(0, .03) - (.55 if broken and y > .5 else .3 if broken else 0), .07 + (.25 if broken else 0)), .085, BAMBOO, sides=4, caps=broken)
        for i, x in enumerate(np.arange(-1.05, 1.1, .235)):
            if broken and i in (3, 4, 5, 7): m.beam('wood', (x, .06, .25 + .2 * (i % 2)), (x + .5 * (-1) ** i, .1, 1.15), .075, BAMBOO); continue
            l = G.normal(0, .02) + (.18 if broken else 0); m.beam('wood', (x, -.1, .01), (x + l, 1.18 + G.uniform(-.1, .1) - (.3 if broken else 0), .02 + l), .085, vary(np.array(BAMBOO) * .9, 1, .14)[0], sides=3, w2=.6, caps=False)
        [m.tuft((x, 0, .14), G.uniform(.3, .55)) for x in (-.7, .5)]; write(name, [m] + ([f] if not broken else []) + ([solid('Fence', [((-1.2, -.3, -.08), (1.2, 1.3, .12))])] if not broken else []), reach=1.2, cell=.07)
def gate():
    """old stone gate posts with a small roof; the left leaf hangs, the right one leans open. The path goes along z"""
    re(120); m, f = M('Gate_to200'), M('Far_from200_noshadow')
    for s in (-1, 1): block(m, (s * 1.55 - .36, -.8, -.36), (s * 1.55 + .36, 2.55, .36), size=.6); f.box('paint', (s * 1.55 - .36, -.5, -.36), (s * 1.55 + .36, 2.6, .36), STONE); m.foot((s * 1.55 - .5, 0, .42), (s * 1.55 + .5, 0, .42), 2, tall=.55); m.foot((s * 1.55 + .5, 0, -.42), (s * 1.55 - .5, 0, -.42), 2, tall=.55); [m.clump((s * 1.75, .3 + i * .42, .3 - .05 * i), (.34, .3, .2), (.08, .16, .035), 6, 3, 6, .15) for i in range(4 if s < 0 else 2)]
    m.beam('wood', (-2.2, 2.68, 0), (2.2, 2.68, 0), .3, W * 1.9); m.beam('wood', (-1.9, 2.95, 0), (1.9, 2.95, 0), .2, W * 1.7)
    for k in (1, -1): A, B, C, D = [-2.55 * k, 2.72, k * .95], [2.55 * k, 2.72, k * .95], [-2.55 * k, 3.42, 0], [2.55 * k, 3.42, 0]; m.tiles('tile', A, B, C, D, TILE, moss=.3, sag=.1); f.quads('paint', [[A, B, D, C]], TILE)
    for x in np.arange(-2.5, 2.4, 1.): m.beam('tile', (x, 3.46 - .1 * math.cos(x * .62), 0), (x + .96, 3.46 - .1 * math.cos((x + .96) * .62), 0), .3, vary(np.array(TILE) * .8, 1, .1)[0], h=.2, sides=6)
    for s, yaw in ((-1, 1.15), (1, 1.85)):
        with m.pen(s * 1.18, 0, 0, yaw if s < 0 else math.pi - yaw, 0, -.05 * s): k = np.arange(0, 1.1, .19); m.boxes('wood', np.stack([k, 0 * k + .12, 0 * k - .03], 1), np.stack([k + .175, 1.75 + .08 * np.sin(k * 3), 0 * k + .03], 1), vary(np.array((.17, .12, .08)), len(k), .16)); m.boxes('wood', [[0, .4, .03], [0, 1.35, .03]], [[1.13, .54, .08], [1.13, 1.49, .08]], W * 1.8)
    m.box('wood', (-.8, 2.0, .06), (.8, 2.42, .13), W * 2.9); [m.beam('metal', (x, 2.4, .1), (x, 2.6, .1), .03, IRON, sides=4) for x in (-.6, .6)]; write('farm_gate', [m, f, solid('Posts', [((s * 1.55 - .36, -.8, -.36), (s * 1.55 + .36, 2.6, .36)) for s in (-1, 1)])], reach=2., cell=.08)
def sheds():
    def base(name, w, d, h, rise, thatch, c, o=.55, seed=0): re(seed); m, n, f = M('Shed_to160'), M('Detail_to55_noshadow'), M('Far_from160_noshadow'); roof(m, 'cloth' if thatch else 'slate', c, w, d, h, rise, o, .5, thatch=thatch, moss=.2); farroof(f, c, w, d, h, rise, o, .5); f.box('paint', (-w / 2, 0, -d / 2), (w / 2, h, d / 2), W * 1.6, skip='UD'); return m, n, f
    # cow shed: stone back and sides, open front with a rail and a manger
    w, d, h = 5.2, 3.6, 2.35; m, n, f = base('cowshed', w, d, h, 1.7, True, STRAW, .7, 131)
    for x, z, yaw, L in ((w / 2, -d / 2, math.pi, w), (-w / 2, -d / 2, -math.pi / 2, d), (w / 2, d / 2, math.pi / 2, d)):
        with m.pen(x, 0, z, yaw): m.box('stone', (0, -.5, -.32), (L, 1.5, 0), np.array(STONE) * .6, 9., 'D'); m.stones(L, 1.5, STONE, size=.7); m.box('stone', (0, 1.5, -.36), (L, 1.6, .04), np.array(STONE) * 1.15, 1.2); m.foot((0, 0, .1), (L, 0, .1), int(L * .8))
    for x in (-w / 2 + .15, 0, w / 2 - .15): m.box('stone', (x - .2, -.3, d / 2 - .35), (x + .2, .2, d / 2 + .05), STONE); m.beam('wood', (x, .2, d / 2 - .15), (x, h, d / 2 - .15), .22, W * 1.9, w2=.88); m.beam('wood', (x, 1.6, -d / 2 + .15), (x, h, -d / 2 + .15), .2, W * 1.7)
    m.beam('wood', (-w / 2 - .3, h, d / 2 - .15), (w / 2 + .3, h, d / 2 - .15), .22, W * 1.8); m.beam('wood', (-w / 2 - .3, h, -d / 2 + .15), (w / 2 + .3, h, -d / 2 + .15), .22, W * 1.8); [m.beam('wood', (.1, y, d / 2 - .02), (w / 2 - .1, y, d / 2 - .02), .13, BAMBOO, sides=6) for y in (.62, 1.1)]
    m.slab('earth', (0, .05, 0), w * .56, d * .56, .2, (.14, .085, .05), sides=10, rough=.05); m.box('wood', (-w / 2 + .5, .1, -d / 2 + .45), (w / 2 - .5, .62, -d / 2 + 1.05), W * 2.1, 1.); n.blades(np.stack([G.uniform(-w / 2 + .6, w / 2 - .6, 45), 0 * G.random(45) + .55, G.uniform(-d / 2 + .5, -d / 2 + 1., 45)], 1), .34, STRAW, .035); n.blades(np.stack([G.uniform(-2, 2, 45), 0 * G.random(45) + .05, G.uniform(-.6, 1.4, 45)], 1), .17, STRAW, .035, bend=1.4)
    write('cowshed', [m, n, f, solid('Shed', [((-w / 2, -.5, -d / 2), (w / 2, 1.6, -d / 2 + .32)), ((-w / 2, -.5, -d / 2), (-w / 2 + .32, 1.6, d / 2)), ((w / 2 - .32, -.5, -d / 2), (w / 2, 1.6, d / 2)), ((0, 0, d / 2 - .1), (w / 2, 1.15, d / 2 + .05)), ((-w / 2 + .5, 0, -d / 2 + .3), (w / 2 - .5, .62, -d / 2 + 1.05))])], cell=.09, reach=2.5, crooked=132)
    # chicken coop: a plank house on legs with a ladder
    w, d, h = 1.9, 1.5, 1.75; m, n, f = base('coop', w, d, h, .85, True, STRAW, .4, 133); f.parts.clear(); f.quads('paint', [[[-1.4, 1.5, 1.1], [1.4, 1.5, 1.1], [1.4, 2.65, 0], [-1.4, 2.65, 0]], [[1.4, 1.5, -1.1], [-1.4, 1.5, -1.1], [-1.4, 2.65, 0], [1.4, 2.65, 0]]], STRAW); f.box('paint', (-w / 2, .6, -d / 2), (w / 2, h, d / 2), W * 2.4)
    for x, z, yaw, L in ((-w / 2, d / 2, 0, w), (w / 2, d / 2, math.pi / 2, d), (w / 2, -d / 2, math.pi, w), (-w / 2, -d / 2, -math.pi / 2, d)):
        with m.pen(x, .6, z, yaw): k = np.linspace(0, L, max(5, round(L / .24)) + 1); m.boxes('wood', np.stack([k[:-1] + .008, 0 * k[1:], 0 * k[1:] - .06], 1), np.stack([k[1:] - .008, 0 * k[1:] + h - .6, 0 * k[1:]], 1), vary(W * 2.9, len(k) - 1, .12)); (m.box('paint', (.35, .08, .0), (.8, .72, .02), DARK), m.box('wood', (.28, .72, 0), (.87, .82, .06), (.40, .10, .05)), m.box('wood', (1.05, .35, 0), (1.6, .8, .03), DARK), [m.beam('wood', (q, .33, .04), (q, .82, .04), .04, BAMBOO, sides=3, caps=False) for q in np.arange(1.1, 1.6, .11)]) if yaw == 0 else None
    [m.beam('wood', (x, -.4, z), (x, .65, z), .15, W * 1.8, sides=5, caps=False) for x in (-w / 2 + .1, w / 2 - .1) for z in (-d / 2 + .1, d / 2 - .1)]
    with m.pen(-.37, 0, d / 2, 0, .62): pass
    m.quads('wood', [[[-.57, 0, d / 2 + .95], [-.17, 0, d / 2 + .95], [-.17, .66, d / 2], [-.57, .66, d / 2]]], W * 2.6, both=True); [m.beam('wood', (-.6, .66 * t + .02, d / 2 + .95 * (1 - t)), (-.14, .66 * t + .02, d / 2 + .95 * (1 - t)), .045, W * 1.8, sides=4) for t in np.linspace(.1, .9, 5)]; n.blades(np.stack([G.normal(.2, .5, 30), 0 * G.random(30), G.normal(1.3, .3, 30)], 1), .12, STRAW, .03, bend=1.4)
    with n.pen(.75, 0, 1.45): n.lathe('plaster', [(0, .02), (.16, 0), (.2, .1), (.18, .1), (.14, .04), (0, .04)], (.40, .16, .09), 9, False)
    write('coop', [m, n, f, solid('Coop', [((-w / 2, 0, -d / 2), (w / 2, 2.2, d / 2))])], cell=.06, reach=1.5, crooked=134)
    # goat pen: a low roof in one corner of a ring of stakes
    re(135); m, n = M('Pen_to140'), M('Hay_to50_noshadow'); R = 2.5; a = np.linspace(.32, 5.96, 25); P = np.stack([np.sin(a) * R, 0 * a, np.cos(a) * R], 1)
    for i, p in enumerate(P): m.beam('wood', p - [0, .5, 0], p + [0, 1.1 + .1 * (i % 3), 0], .115, vary(np.array(BAMBOO), 1, .12)[0], sides=4, caps='end')
    for y in (.4, .85): [m.beam('wood', p + [0, y, 0], q + [0, y + .02, 0], .075, W * 2.2, sides=3, caps=False) for i, (p, q) in enumerate(zip(P[:-1], P[1:])) if i not in (2, 6, 21)]        # three are missing until they are mended
    with m.pen(0, 0, -1.2): roof(m, 'cloth', STRAW, 2.2, 1.5, 1.35, .75, .35, .35, thatch=True); [m.beam('wood', (x, -.3, z), (x, 1.4, z), .13, W * 1.9, sides=6) for x in (-1, 1) for z in (-.65, .65)]
    m.rock('stone', (1.1, .2, .9), (.6, .4, .5), STONE, .2, 7, 4); n.blades(np.stack([G.normal(0, .8, 50), 0 * G.random(50), G.normal(-.4, .8, 50)], 1), .16, STRAW, .035, bend=1.3); write('goat_pen', [m, n, solid('Pen', [((min(p[0], q[0]) - .05, 0, min(p[2], q[2]) - .05), (max(p[0], q[0]) + .05, 1.1, max(p[2], q[2]) + .05)) for p, q in zip(P[:-1], P[1:])] + [((x - .08, 0, -1.2 + z - .08), (x + .08, 1.4, -1.2 + z + .08)) for x in (-1, 1) for z in (-.65, .65)])], cell=.08, reach=1.5)
    # tool shed: crooked planks, rusty tin, a spade against the wall
    from village_places import tin
    re(136); w, d, h = 2.8, 2.2, 2.15; m, n = M('Shed_to200'), M('Tools_to50_noshadow')
    for x, z, yaw, L in ((-w / 2, d / 2, 0, w), (w / 2, d / 2, math.pi / 2, d), (w / 2, -d / 2, math.pi, w), (-w / 2, -d / 2, -math.pi / 2, d)):
        with m.pen(x, 0, z, yaw): k = np.linspace(0, L, round(L / .3) + 1); m.box('stone', (-.05, -.6, -.2), (L + .05, .2, .06), STONE, 1.); m.boxes('wood', np.stack([k[:-1] + .01, 0 * k[1:] + .15, 0 * k[1:] - .06], 1), np.stack([k[1:] - .01, 0 * k[1:] + h + (.55 if yaw == 0 else .3 if abs(yaw) < 2 else .05), 0 * k[1:]], 1), vary(np.array((.20, .15, .11)), len(k) - 1, .16)); m.foot((0, 0, .14), (L, 0, .14), int(L)); (m.box('wood', (.9, .15, 0), (1.95, 1.95, .05), (.05, .16, .17)), m.boxes('wood', [[.9, .5, .05], [.9, 1.5, .05]], [[1.95, .64, .09], [1.95, 1.64, .09]], W * 2.4), m.ball('metal', (1.8, 1.05, .1), .04, IRON, 6, 4)) if yaw == 0 else None
    tin(m, (-w / 2 - .4, h + .62, d / 2 + .5), (w / 2 + .4, h + .62, d / 2 + .5), (w / 2 + .4, h + .02, -d / 2 - .4), (-w / 2 - .4, h + .02, -d / 2 - .4), 11); tin(m, (w / 2 + .4, h + .0, -d / 2 - .4), (-w / 2 - .4, h + .0, -d / 2 - .4), (-w / 2 - .4, h + .6, d / 2 + .5), (w / 2 + .4, h + .6, d / 2 + .5), 6) if False else None
    for x, L in ((-1.15, 1.5), (-.9, 1.35)): n.beam('wood', (x, .05, d / 2 + .5), (x + .05, L, d / 2 + .08), .045, W * 2.8, sides=5); n.box('metal', (x - .11, .02, d / 2 + .46), (x + .11, .3, d / 2 + .5), IRON)
    write('tool_shed', [m, n, solid('Shed', [((-w / 2, -.5, -d / 2), (w / 2, h + .5, d / 2))])], cell=.07, reach=1.8, crooked=137)
def yard():
    re(140); m, n = M('Well_to150'), M('Bucket_to50_noshadow'); k = np.arange(9) * 2 * math.pi / 8
    for j in range(3):
        for a, b in zip(k[:-1], k[1:]):
            a, b = a + j * .3, b + j * .3; q = lambda t, r, y: [math.sin(t) * r, y, math.cos(t) * r]; y0, y1 = -.4 + j * .42, -.4 + (j + 1) * .42 - .02; c = vary(STONE, 1, .14)[0]; m.quads('stone', [[q(a + .02, .92, y0), q(b - .02, .92, y0), q(b - .02, .9, y1), q(a + .02, .9, y1)], [q(b, .62, y0), q(a, .62, y0), q(a, .62, y1), q(b, .62, y1)]], c); j == 2 and m.quads('stone', [[q(a + .02, .98, y1), q(b - .02, .98, y1), q(b - .02, .56, y1), q(a + .02, .56, y1)], [q(a + .02, .98, y1 - .12), q(b - .02, .98, y1 - .12), q(b - .02, .98, y1), q(a + .02, .98, y1)]], c * 1.2)
    m.lathe('paint', [(.62, .35), (0, .35)], (.03, .09, .11), 10); [m.beam('wood', (x, -.4, 0), (x, 2.25, 0), .19, W * 2., w2=.9) for x in (-.98, .98)]; m.beam('wood', (-1.15, 1.75, 0), (1.15, 1.75, 0), .17, W * 2.4, sides=8); roof(m, 'slate', SLATE, 1.9, 1.5, 2.2, .85, .3, .3, moss=.3); m.beam('cloth', (.1, 1.75, .06), (.1, .95, .06), .035, (.55, .45, .28), sides=5)
    with n.pen(.1, .62, .06): n.lathe('wood', [(0, 0), (.13, 0), (.17, .3), (.15, .3), (.12, .05), (0, .05)], W * 2.6, 9, False); n.lathe('metal', [(.15, .1), (.162, .13), (.155, .15)], IRON, 9)
    with n.pen(.72, .84, .35): pass
    m.foot((-1, 0, .95), (1, 0, .95), 5); m.foot((1, 0, -.95), (-1, 0, -.95), 5); write('well', [m, n, solid('Well', [((-.7, -.4, -.92), (.7, .86, .92)), ((-.95, -.4, -.65), (.95, .86, .65))] + [((x - .1, 0, -.1), (x + .1, 2.2, .1)) for x in (-.98, .98)])], cell=.06, reach=1.5, crooked=141)
    re(142); m = M('Compost_to90')                                          # compost between three low walls
    for x, z, yaw, L in ((-1.1, -.9, math.pi / 2, 0), ): pass
    for lo, hi in (((-1.2, -.4, -1.), (1.2, .75, -.75)), ((-1.2, -.4, -.75), (-.95, .68, .8)), ((.95, -.4, -.75), (1.2, .68, .8))): block(m, lo, hi, size=.55)
    m.rock('soil', (0, .05, 0), (1., .62, .8), (.10, .06, .035), .0, 9, 5); [m.leaves(np.stack([G.normal(0, .5, 22), G.uniform(.35, .7, 22) - .1, G.normal(.05, .35, 22)], 1), .14, c) for c in ((.12, .20, .04), (.42, .30, .07))]; m.beam('wood', (.5, .5, .3), (1.0, 1.6, .6), .05, W * 2.6, sides=5); m.foot((-1.3, 0, .9), (1.3, 0, .9), 4); write('compost', [m, solid('Compost', [((-1.2, 0, -1.), (1.2, .7, .75))])], cell=.06, reach=1.2)
    re(143); m = M('Hives_to110')                                           # log hives lying on a stand under a slate, as in the hills
    for i, x in enumerate((-1.05, 0, 1.05)):
        c = vary((.24, .15, .08), 1, .1)[0]; m.beam('wood', (x, .95, -.5), (x, .92, .5), .5, c, sides=8, smooth=True); m.beam('wood', (x, .92, .5), (x, .92, .53), .46, W * 3., sides=8, caps='end'); m.ball('paint', (x, .84, .53), (.05, .03, .02), DARK, 6, 4); m.tiles('slate', (x - .48, 1.17, .68), (x + .48, 1.17, .68), (x - .48, 1.3, -.62), (x + .48, 1.3, -.62), SLATE, moss=.3, sag=0.)
    for z in (-.32, .32): m.beam('wood', (-1.6, .62, z), (1.6, .62, z), .13, W * 2., sides=6)
    [m.beam('wood', (x, -.4, z), (x, .62, z), .15, W * 1.8, sides=5, caps=False) for x in (-1.45, 0, 1.45) for z in (-.32, .32)]; m.foot((-1.6, 0, .5), (1.6, 0, .5), 4, tall=.6); write('beehives', [m, solid('Hives', [((-1.6, 0, -.5), (1.6, 1.3, .55))])], cell=.06, reach=1.5)
def scarecrow():
    """an old shirt and a dhaka cap on two sticks; its lamp hangs from the left hand"""
    re(150); m = M('Scarecrow_to120'); m.beam('wood', (0, -.5, 0), (.03, 1.95, 0), .12, W * 2.2, sides=6); m.beam('wood', (-.95, 1.5, 0), (.95, 1.42, 0), .1, W * 2.2, sides=6); c = np.array((.50, .46, .36))
    for s in (1, -1): m.quads('cloth', [[[-.32, .72, .2 * s], [.34, .70, .2 * s], [.24, 1.6, .13 * s], [-.22, 1.62, .13 * s]][::s], [[-.8, 1.30, .11 * s], [-.22, 1.24, .13 * s], [-.22, 1.62, .11 * s], [-.8, 1.6, .09 * s]][::s], [[.22, 1.22, .13 * s], [.78, 1.24, .11 * s], [.78, 1.54, .09 * s], [.24, 1.6, .11 * s]][::s]], c * G.uniform(.92, 1.08, (3, 1)))
    m.quads('cloth', [[[.34, .70, .2], [.34, .70, -.2], [.24, 1.6, -.13], [.24, 1.6, .13]], [[-.32, .72, -.2], [-.32, .72, .2], [-.22, 1.62, .13], [-.22, 1.62, -.13]]], c * .85); m.quads('cloth', [[[.02, .74, .212], [.3, .73, .206], [.2, 1.5, .142], [.04, 1.55, .142]]], (.10, .13, .20)); m.quads('cloth', [[[-.3, .75, .206], [-.06, .74, .212], [-.06, 1.55, .142], [-.18, 1.55, .142]]], (.10, .13, .20))       # a waistcoat over the shirt
    m.ball('cloth', (.02, 1.86, 0), (.19, .22, .19), (.52, .40, .22), 10, 7); m.ball('paint', (-.05, 1.9, .175), .026, DARK, 6, 4); m.ball('paint', (.09, 1.9, .175), .026, DARK, 6, 4); m.beam('paint', (-.04, 1.79, .18), (.08, 1.78, .18), .016, (.35, .06, .04), sides=3)
    with m.pen(.02, 1.98, 0, .1, -.08, .1): m.lathe('cloth', [(.205, 0), (.215, .03), (.17, .23), (.05, .25), (0, .24)], (.52, .08, .07), 10, False); [m.quads('cloth', [[[math.sin(a) * .206, .06, math.cos(a) * .206], [math.sin(a + .3) * .206, .06, math.cos(a + .3) * .206], [math.sin(a + .15) * .185, .17, math.cos(a + .15) * .185], [math.sin(a + .15) * .185, .17, math.cos(a + .15) * .185]]], ((.70, .55, .12), (.10, .13, .20), (.12, .28, .10))[i % 3]) for i, a in enumerate(np.arange(0, 6.2, .52))]
    for p in ((-.8, 1.45, 0), (.8, 1.38, 0), (0, .72, 0)): a = G.random(9) * 6.28; m.leaves(np.array(p) + np.stack([G.normal(0, .05, 9), G.normal(-.05, .05, 9), G.normal(0, .06, 9)], 1), .13, STRAW, slim=.25)
    hang(m, -.93, 1.47, .02); m.foot((-.3, 0, .1), (.3, 0, .1), 3); write('scarecrow', [m, solid('Pole', [((-.12, 0, -.12), (.12, 1.9, .12))])], reach=1., cell=.05)
def pond():
    """stones laid round the water, a flat seat at the east end, lotus and reeds. Origin: the middle of the water, y = its surface"""
    re(160); import json; world = json.load(open(os.path.join(os.path.dirname(__file__), '..', 'data', 'world.json'))); px, py, pz, rx, rz = world['pond']; H = np.fromfile(os.path.join(os.path.dirname(__file__), '..', 'art', 'ground', 'height.bin'), np.float32).reshape(2048, 2048); g = lambda x, z: float(H[int(round(z + pz)) + 1024, int(round(x + px)) + 1024]) - py
    m, r = M('Stones_to170'), M('Reeds_to90_noshadow'); t = 0.
    while t < 6.2:
        L = G.uniform(.85, 1.35); a = t + L / 14; t += L / 6.6; x, z = math.cos(a) * rx * 1.0, math.sin(a) * rz * 1.0
        if abs(a) < .13 or abs(a - 6.283) < .13: continue
        m.slab('stone', (x, max(.16, min(g(x, z), g(x * 1.08, z * 1.08)) + .1) + G.normal(0, .02), z), L * .62, .5, .7, vary((.32, .30, .26), 1, .12)[0], a + math.pi / 2, 7, .12); G.random() < .4 and m.slab('stone', (x * .9, .04, z * .9), L * .4, .32, .5, vary((.25, .25, .23), 1, .1)[0], a, 6)
        G.random() < .35 and m.tuft((x * 1.07, max(.3, g(x * 1.08, z * 1.08)), z * 1.07), .5)
    m.slab('stone', (rx + .1, .62, 0), .75, 1.25, .75, (.36, .34, .30), 0., 9, .06); m.slab('stone', (rx + .95, .5, .2), .5, .7, .4, (.30, .28, .25), .4, 7)
    for a0, n in ((2.3, 30), (3.3, 26), (4.2, 20), (1.2, 14)):
        a = a0 + G.normal(0, .16, n); q = G.uniform(.84, 1.0, n); p = np.stack([np.cos(a) * rx * q, 0 * a - .1, np.sin(a) * rz * q], 1); r.blades(p, 1.25, (.13, .22, .06), .035, bend=.12); [r.beam('cloth', k + [0, 1.05, 0], k + [0, 1.36, 0], .075, (.20, .10, .045), sides=5, caps='end') or r.beam('leaf', k, k + [0, 1.5, 0], .025, (.2, .27, .08), sides=3, caps=False) for k in p[::5]]
    write('pond_edge', [m, r, solid('Seat', [((rx - .55, -.1, -1.15), (rx + .8, .62, 1.15)), ((rx + .5, -.1, -.4), (rx + 1.4, .5, .8))])], ground=None, reach=1.2, cell=.07)
    re(161); m, d = M('Leaves_to110_noshadow'), M('Flowers_to110_noshadow')
    for x, z, k in ((0, 0, 1.), (.75, .3, .8), (-.6, .55, .9), (.2, -.7, .75), (-.85, -.35, .65), (1.05, -.5, .6), (.35, .95, .7)):
        a = np.linspace(.35, 6.1, 13) + G.random() * 6; R = .42 * k; P = np.stack([x + np.cos(a) * R, .02 + .035 * np.cos(a * 4) * k, z + np.sin(a) * R], 1); m.tris('leaf', np.stack([np.broadcast_to([x, .005, z], (12, 3)), P[1:], P[:-1]], 1), np.stack([np.tile(np.array((.06, .15, .06)), (12, 1)), np.tile(np.array((.11, .24, .08)), (12, 1)), np.tile(np.array((.11, .24, .08)), (12, 1))], 1) if False else (.10, .23, .075), n=np.broadcast_to([0., 1, 0], (12, 3, 3)))
    for x, z, k in ((.32, .12, 1.), (-.35, -.15, .7)):
        d.beam('leaf', (x, -.1, z), (x, .22, z), .03, (.2, .3, .1), sides=4, caps=False)
        for ring, (n, up, l) in enumerate(((9, .35, .26), (7, .9, .22), (5, 1.8, .17))):
            for a in np.arange(n) * 6.283 / n + ring * .3: o = np.array([math.cos(a), 0, math.sin(a)]); s_ = np.array([-math.sin(a), 0, math.cos(a)]) * .07 * k; b = np.array([x, .22, z]); mid = b + (o * .55 + [0, up * .45, 0]) * l * k; tip = b + (o + [0, up, 0]) * l * k * (1.0 if ring else 1.05); d.quads('leaf', [[b, mid + s_, tip, mid - s_]], (.74, .30 + .1 * ring, .42 + .07 * ring), np.broadcast_to([0., 1, 0], (1, 4, 3)))
        d.ball('leaf', (x, .27, z), (.045, .04, .045), (.72, .55, .10), 7, 4)
    write('lotus', [m, d], ao=False)
def things():
    re(170); m = M('Log_to60'); m.beam('wood', (-.42, .1, 0), (.42, .1, .02), .2, (.26, .17, .10), sides=8); [m.beam('wood', (s * .42, .1, .01), (s * .424, .1, .01), .15, (.44, .31, .18), sides=8) for s in (-1, 1)]; m.beam('wood', (.1, .16, .03), (.16, .27, .1), .06, (.24, .15, .09), sides=5); write('log', [m], reach=.5, cell=.04)
    m = M('Sack_to60'); m.lathe('cloth', [(0, 0), (.24, 0), (.28, .26), (.23, .46), (.25, .5), (.27, .56), (.22, .55), (.19, .47)], (.50, .40, .24), 11); m.lathe('cloth', [(.22, .45), (.1, .5), (0, .51)], (.56, .42, .16), 11); m.box('paint', (-.1, .16, .262), (.1, .36, .285), (.10, .26, .12)); m.tris('paint', [[[-.05, .2, .29], [.05, .2, .29], [0, .32, .29]]], (.70, .58, .2)); write('seed_sack', [m], reach=.6, cell=.04)
    m = M('Can_to60'); c = (.42, .19, .10); m.lathe('metal', [(0, 0), (.15, 0), (.16, .03), (.15, .26), (.13, .3), (.09, .31)], c, 12); m.beam('metal', (.13, .08, 0), (.4, .33, 0), .05, c, sides=7, w2=.75); m.beam('metal', (.38, .32, 0), (.45, .38, 0), .05, c, sides=8, w2=2.2); a = np.linspace(0, math.pi, 8); H = [(-.13 + .12 * math.cos(t) + .05, .3 + .16 * math.sin(t), 0) for t in a]; [m.beam('metal', p, q, .028, np.array(c) * .8, sides=5, caps=False) for p, q in zip(H[:-1], H[1:])]; write('watering_can', [m], reach=.5, cell=.03)
    m = M('Steps_to90_noshadow'); [m.slab('stone', (x, .02 + G.normal(0, .008), z), .46, .36, .16, vary((.31, .29, .26), 1, .1)[0], G.random() * 6, 6) for x in np.arange(-1.2, 1.3, .82) for z in np.arange(-.8, .9, .72)]; m.foot((-1.5, 0, 1.2), (1.5, 0, 1.2), 2, tall=.3); write('paving_patch', [m], reach=.6, cell=.06)
RUST = (.30, .13, .06); WOOLS = ((.70, .65, .55), (.52, .05, .04), (.30, .255, .22), (.66, .42, .08), (.10, .22, .30))
def works():
    """the work bench by the tool shed: a slate roof on four posts, open to the south, a table, and a rack beside it in the sun. The four things that stand here come one by one; +z is the front"""
    re(150); m, n, f = M('Bench_to130'), M('Detail_to45_noshadow'), M('Far_from130_noshadow'); a, b = -1.95, 1.3; L = b - a
    for x in (a + .1, b - .1): m.beam('wood', (x, -.5, .72), (x, 2.12, .72), .16, W * 1.9, w2=.88); m.beam('wood', (x, -.5, -.80), (x, 2.74, -.80), .16, W * 1.8); m.slab('stone', (x, .10, .72), .20, .19, .4, STONE, 0, 7, .1)
    for y, z in ((2.14, .72), (2.74, -.80)): m.beam('wood', (a - .2, y, z), (b + .2, y, z), .15, W * 1.8)
    for x in np.linspace(a, b, 5): m.beam('wood', (x, 2.02, 1.02), (x, 2.90, -1.05), .09, W * 1.6)
    m.tiles('slate', (a - .25, 2.09, 1.08), (b + .25, 2.09, 1.08), (a - .25, 2.98, -1.10), (b + .25, 2.98, -1.10), SLATE, tw=.52, tl=.58, moss=.25, sag=.06)
    for z, yaw in ((-.70, 0), (-.98, math.pi)):
        with m.pen(a if yaw == 0 else b, 0, z, yaw): m.stones(L, 1.05, STONE, size=.5)
    m.box('stone', (a, -.5, -.97), (b, 1.05, -.71), np.array(STONE) * .6, 9., 'D'); m.box('stone', (a - .04, 1.05, -1.0), (b + .04, 1.14, -.68), np.array(STONE) * 1.15, 1.2)
    for i in range(6): y = 1.18 + .245 * i; m.box('wood', (a - G.uniform(0, .06), y, -.84 + G.normal(0, .006)), (b + G.uniform(0, .06), y + .225, -.80), vary(W * 2.7, 1, .13)[0], .8)
    for i in range(3): z = -.60 + .245 * i; m.box('wood', (-.98 - G.uniform(0, .03), .74, z), (1.12 + G.uniform(0, .03), .80, z + .235), vary(W * 3.1, 1, .1)[0], .6)
    for x in (-.86, 1.0): m.beam('wood', (x, -.2, -.02), (x, .75, -.02), .10, W * 2.0); m.beam('wood', (x, -.2, -.52), (x, .75, -.52), .10, W * 2.0); m.beam('wood', (x, .26, -.54), (x, .26, .0), .06, W * 2.0)
    m.box('wood', (-.96, .29, -.52), (1.10, .33, -.06), W * 2.4, .6); basket(n, (.55, .33, -.28), .20, .16); pot(n, -.55, .33, -.28, .15, (.42, .17, .08), 'plaster'); pot(n, -.18, .33, -.30, .12, (.36, .15, .08), 'plaster')
    for x in (1.68, 2.42): m.beam('wood', (x, -.3, .52), (x, .50, .52), .055, BAMBOO, sides=6); m.beam('wood', (x, -.3, -.22), (x, .78, -.22), .055, BAMBOO, sides=6); m.beam('wood', (x, .79, -.32), (x, .43, .66), .05, BAMBOO, sides=6)
    for q in (.12, .5, .88): m.beam('wood', (1.56, .80 - .34 * q, -.28 + .92 * q), (2.54, .80 - .34 * q, -.28 + .92 * q), .045, np.array(BAMBOO) * .85, sides=6)
    m.foot((b, 0, -1.05), (a, 0, -1.05), 5); m.foot((a - .05, 0, .3), (a - .05, 0, -.9), 2, tall=.3); f.quads('paint', [[[a - .25, 2.09, 1.08], [b + .25, 2.09, 1.08], [b + .25, 2.98, -1.10], [a - .25, 2.98, -1.10]]], SLATE, both=True); f.box('paint', (a, 0, -1.), (b, 2.7, -.7), W * 2.2, skip='UD'); f.box('paint', (-.9, .3, -.6), (1.1, .8, .1), W * 2.6)
    write('work_bench', [m, n, f, solid('Bench', [((a, -.5, -1.), (b, 2.7, -.70)), ((-.98, 0, -.7), (1.12, .8, .12)), ((a + .02, 0, .64), (a + .18, 2.1, .80)), ((b - .18, 0, .64), (b - .02, 2.1, .80)), ((1.6, 0, -.3), (2.5, .62, .6))])], cell=.07, reach=2., crooked=151)
    # jars for achar: two of clay, two of pale glass
    re(152); m, t = M('Jars_to60_noshadow'), M('Lids_to60_noshadow'); clay, glass = (.46, .19, .085), (.42, .55, .50)
    for x, z, r, h, c, lid, inside in ((-.31, -.06, .115, .29, clay, (.60, .06, .04), None), (-.05, -.13, .090, .27, glass, (.72, .56, .14), (.56, .13, .025)), (.19, -.06, .105, .24, clay, (.10, .24, .36), None), (.05, .10, .080, .21, glass, (.70, .64, .52), (.36, .38, .06))):
        shape = lambda e=0.: [(.80 * r + e, .003), (r + e, .28 * h), (r + e, .62 * h), (.64 * r + e, .86 * h)]; mat = 'plaster' if c is clay else 'paint'
        with m.pen(x, 0, z): m.lathe(mat, shape() + [(.74 * r, h), (.62 * r, h), (.56 * r, .84 * h)], c, 10); m.lathe('paint', [(.58 * r, .84 * h), (0, .84 * h)], (.03, .025, .02), 10); c is clay and m.lathe('plaster', [(r + .002, .50 * h), (r + .004, .56 * h), (r + .002, .60 * h)], np.array(clay) * .6, 10)
        with t.pen(x, 0, z): inside and t.lathe('paint', shape(.004)[:3] + [(.80 * r, .74 * h)], inside, 10); t.lathe('cloth', [(.98 * r, .80 * h), (.80 * r, .86 * h), (.84 * r, 1.01 * h), (.70 * r, 1.06 * h), (0, 1.08 * h)], lid, 10); t.lathe('cloth', [(.83 * r, .87 * h), (.88 * r, .895 * h), (.83 * r, .92 * h)], (.62, .52, .34), 10, False)
    write('farm_jars', [m], reach=.4, cell=.02); write('farm_jars_full', [t], ground=None, reach=.4, cell=.02)
    # theki and madani: a tall wooden vessel, a turned stick that a rope spins, and a bowl for the butter
    re(153); m, t = M('Churn_to70_noshadow'), M('Butter_to50_noshadow'); dark = np.array((.20, .095, .045)); m.lathe('wood', [(0, 0), (.15, 0), (.185, .10), (.19, .34), (.15, .56), (.135, .66), (.165, .74), (.145, .745), (.115, .66)], dark * 1.5, 12); m.lathe('paint', [(.13, .69), (0, .69)], (.05, .035, .025), 12)
    for y, r in ((.13, .190), (.40, .188), (.60, .147)): m.lathe('brass', [(r, y), (r + .008, y + .015), (r, y + .035)], BRASS, 12)
    m.beam('wood', (.0, .60, 0), (.02, 1.52, -.02), .042, (.40, .24, .11), sides=7); [m.lathe('wood', [(.022, y), (.045, y + .03), (.022, y + .06)], (.44, .27, .12), 7) for y in (.84, 1.28, 1.44)]
    rope = (.62, .53, .36); [m.lathe('cloth', [(.024, y), (.038, y + .012), (.024, y + .024)], rope, 7) for y in (1.02, 1.045, 1.07)]
    for q, e in (((.01, 1.03, .03), (.27, .80, .26)), ((-.01, 1.08, .03), (-.22, .76, .30))): m.rope('cloth', q, e, .03, .018, rope, 5); m.beam('wood', np.array(e) - [.05, 0, .02], np.array(e) + [.05, 0, .02], .03, (.44, .27, .12), sides=6)
    m.rope('cloth', (.02, 1.40, -.02), (.02, 1.46, -.66), .03, .018, rope, 5)          # to the wall behind, so that it stands
    with m.pen(.36, 0, .22): m.slab('stone', (0, .09, 0), .17, .15, .2, STONE, .4, 7, .1); m.lathe('wood', [(0, .10), (.07, .10), (.145, .19), (.135, .195), (.06, .125), (0, .12)], (.44, .27, .12), 10)
    t.ball('paint', (.36, .185, .22), (.105, .065, .10), (.86, .72, .30), 8, 4); t.ball('paint', (.39, .235, .20), (.055, .04, .05), (.90, .77, .36), 7, 3); write('farm_churn', [m], reach=.6, cell=.03); write('farm_churn_full', [t], ground=None, reach=.4, cell=.02)
    # a round tray of split bamboo, tilted to the sun
    re(154); m, t = M('Mat_to70_noshadow'), M('Chillies_to50_noshadow')
    with m.pen(0, 0, 0, 0, .355): m.lathe('cloth', [(0, .012), (.40, .012), (.455, .06), (.475, .065), (.46, .02), (.40, -.01), (0, -.01)][::-1], np.array(BAMBOO) * 1.05, 18, False); [m.lathe('cloth', [(r, .013), (r + .02, .017), (r + .035, .013)][::-1], np.array(BAMBOO) * (.62 if i % 2 else .85), 18, False) for i, r in enumerate((.06, .15, .24, .33))]; m.lathe('cloth', [(.452, .05), (.485, .055), (.485, .075), (.452, .075)][::-1], np.array(BAMBOO) * .6, 18, False)
    with t.pen(0, 0, 0, 0, .355):
        for i in range(44): a_ = i * 2.4; r = .375 * math.sqrt((i + .5) / 44); q = np.array([math.cos(a_) * r, .030, math.sin(a_) * r]); d = a_ * 1.3 + G.random(); d = np.array([math.cos(d), 0, math.sin(d)]) * .058; t.beam('paint', q - d, q + d + [0, .008, 0], .026, vary((.60, .035, .015), 1, .15)[0], sides=4, w2=.2, caps=False); t.beam('leaf', q - d * 1.35, q - d, .012, (.14, .22, .05), sides=3, caps=False)
    write('farm_mat', [m], ground=None, reach=.5, cell=.03); write('farm_mat_full', [t], ground=None, reach=.4, cell=.02)
    # a basket of wool; later half a scarf hangs over the edge of the table
    re(155); m, t = M('Wool_to60_noshadow'), M('Scarf_to60_noshadow'); basket(m, (0, 0, 0), .22, .15)
    for i, (x, z, r) in enumerate(((-.09, -.05, .085), (.08, -.07, .08), (-.02, .08, .085), (.11, .06, .07), (.0, .0, .08))): p_ = np.array([x, .125 + .055 * (i == 4), z]); m.ball('cloth', p_, r, WOOLS[i], 8, 5)
    for q, e in (((-.10, .12, .02), (.12, .42, -.10)), ((.10, .12, .03), (-.13, .41, -.07))): m.beam('wood', q, e, .014, (.60, .46, .26), sides=5); m.ball('paint', e, .020, (.52, .05, .04), 6, 3)
    c = np.array([(.0, .24, -.04), (.02, .235, .08), (.03, .17, .20), (.03, .04, .27), (.03, .012, .34), (.03, -.03, .385), (.035, -.15, .395), (.03, -.27, .392), (.035, -.38, .40)]); k = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); q = np.linspace(0, k[-1], 15); P = np.stack([np.interp(q, k, c[:, i]) for i in range(3)], 1); wide = np.array([.105, 0, .012])
    for i in range(14): t.quads('cloth', [[P[i + 1] - wide, P[i + 1] + wide, P[i] + wide, P[i] - wide]], np.array(WOOLS[1] if i % 4 < 2 else WOOLS[0]) * (1. if i % 2 else .9), both=True)
    [t.beam('cloth', P[-1] + wide * s, P[-1] + wide * s - [0, .05, 0], .014, WOOLS[0], sides=3, caps=False) for s in np.linspace(-.9, .9, 7)]; write('farm_needles', [m], reach=.4, cell=.02); write('farm_needles_full', [t], ground=None, ao=False)

def crate():
    """inside the gate: the crate a handcart fetches at night, and a board where neighbours pin what they wish for. +z looks at the path"""
    re(160); m, t = M('Crate_to110'), M('Vegetables_to60_noshadow'); w, h, d = .5, .56, .30; box_ = W * 3.4
    for x, z in ((-.34, 0), (.34, 0)): m.slab('stone', (x, .06, z), .20, .32, .25, STONE, 0, 7, .12)
    for i in range(4):
        y = .08 + .125 * i; c = vary(box_, 4, .12); o = G.uniform(0, .02, 4); m.box('wood', (-w - o[0], y, d - .025), (w + o[1], y + .108, d), c[0], .6); m.box('wood', (-w - o[1], y, -d), (w + o[0], y + .108, -d + .025), c[1], .6); m.box('wood', (-w, y, -d + .025), (-w + .025, y + .108, d - .025), c[2], .6); m.box('wood', (w - .025, y, -d + .025), (w, y + .108, d - .025), c[3], .6)
    for x in (-w - .012, w - .048): [m.box('wood', (x, .06, z), (x + .06, h + .03, z + .06), box_ * .8, .6) for z in (-d - .012, d - .048)]
    m.box('paint', (-w + .025, .08, -d + .025), (w - .025, .14, d - .025), (.10, .06, .035))
    write('farm_crate', [m, solid('Crate', [((-w, 0, -d), (w, .57, d))])], cell=.04, reach=.8)
    t.box('paint', (-w + .03, .16, -d + .03), (w - .03, .43, d - .03), (.16, .12, .05), skip='D')
    def put(kind, x, y, z, k, n=1):
        for _ in range(n):
            with t.pen(x + G.normal(0, .05) * (n > 1), y, z + G.normal(0, .06) * (n > 1), G.random() * 6, G.normal(0, .15), G.normal(0, .15), k): crop_one(kind)[0](t, np.zeros(3))
    put('pumpkin', -.31, .42, -.04, 1.1); put('cauliflower', -.04, .44, -.12, 1.5); put('cauliflower', .04, .42, .13, 1.4); [put('tomato', x, .43 + .05 * (i % 2), z, 1.5) for i, (x, z) in enumerate(((.20, -.02), (.24, .12), (.15, .20), (.28, .02), (.21, .07)))]; [put('radish', .30, .43 + .02 * i, -.14 + .085 * i, .85) for i in range(4)]; [put('maize', -.18 + .10 * i, .45, .22 - .01 * i, 1.0) for i in range(2)]; t.leaves(np.stack([G.uniform(-.36, .36, 26), G.uniform(.43, .50, 26), G.choice([-.17, .17], 26) + G.normal(0, .02, 26)], 1), .085, (.10, .23, .04))
    write('farm_crate_full', [t], ground=None, reach=.4, cell=.03)
    re(161); m, t = M('Board_to110'), M('Notes_to50_noshadow'); m.beam('wood', (0, -.5, -.05), (0, 1.86, -.05), .12, W * 2.0, w2=.9); [m.rock('stone', (x, .02, z), (.13, .10, .12), STONE, .2, 6, 4) for x, z in ((-.13, .02), (.12, .05), (.02, -.17))]
    for i in range(3): y = 1.02 + .185 * i; m.box('wood', (-.40 - G.uniform(0, .02), y, .0), (.40 + G.uniform(0, .02), y + .175, .035), vary(W * 3.2, 1, .1)[0], .6)
    for x in (-.30, .30): m.box('wood', (x - .03, 1.0, -.02), (x + .03, 1.60, .0), W * 2.2, .6)
    m.beam('wood', (-.60, 1.83, 0), (.60, 1.83, 0), .07, W * 1.8)
    for side in (0, math.pi):
        with m.pen(0, 1.90, 0, side, .62): [m.box('slate', (-.58 + .39 * i, .018 * (1 - j), .20 * j - .01), (-.20 + .39 * i, .018 * (1 - j) + .022, .20 * j + .25 + G.uniform(0, .02)), vary(np.array(SLATE), 1, .12)[0], .5) for j in range(2) for i in range(3)]
    pins = ((-.23, 1.47), (.05, 1.52), (.27, 1.43)); [(m.beam('metal', (x, y, .03), (x + .008, y + .012, .085), .014, RUST, sides=5), m.ball('metal', (x + .008, y + .013, .087), (.017, .017, .009), RUST, 6, 3)) for x, y in pins]
    write('farm_board', [m, solid('Board', [((-.09, 0, -.12), (.09, 1.9, .03)), ((-.42, 1., -.03), (.42, 1.6, .04))])], cell=.04, reach=.8)
    for (x, y), tilt, (w, h), c in zip(pins, (-.10, .06, .14), ((.20, .26), (.17, .22), (.19, .29)), ((.76, .70, .54), (.70, .66, .58), (.78, .68, .44))):
        with t.pen(x, y + .02, .048, 0, 0, tilt):
            v = np.linspace(0, 1, 5); z = .004 + .030 * v ** 2.2; [t.quads('paint', [[[-w / 2, -h * v[i + 1], z[i + 1]], [w / 2, -h * v[i + 1], z[i + 1] + .006], [w / 2, -h * v[i], z[i]], [-w / 2, -h * v[i], z[i]]]], np.array(c) * (1.04 - .10 * v[i]), both=True) for i in range(4)]
            for q, l in ((.26, .8), (.40, .9), (.54, .7), (.68, .85), (.82, .4)): zz = .010 + .030 * q ** 2.2; t.quads('paint', [[[-w * .40, -h * q - .006, zz], [w * (l - .5) * .9, -h * q - .006, zz + .003], [w * (l - .5) * .9, -h * q + .004, zz + .003], [-w * .40, -h * q + .004, zz]]], (.13, .09, .12))
    write('farm_board_full', [t], ground=None, ao=False)

def channel():
    """split bamboo on forked sticks: from the well (312.4, 120.6) past the west edge of the field, always a little downhill, with four spouts to the soil. In metres of the valley from the well"""
    re(170); m, t = M('Bamboo_to100_noshadow'), M('Water_to80_noshadow'); O = np.array([312.4, land(312.4, 120.6), 120.6]); line = [(311.72, 119.72), (310.45, 117.4), (310.45, 92.3)]; c = np.array(BAMBOO) * 1.1; a = np.linspace(math.pi, 2 * math.pi, 6)
    pts = [np.array(line[0])] + [np.array([310.45, z]) for z in np.linspace(117.4, 92.3, 9)]; run = np.concatenate([[0], np.cumsum([np.hypot(*(q - p)) for p, q in zip(pts[:-1], pts[1:])])]); Y = O[1] + 1.02 - run * .0235; V = [np.array([p[0], y, p[1]]) - O for p, y in zip(pts, Y)]
    def gutter(p, q, r, r2=None):
        r2 = r2 or r; d = (q - p) / np.linalg.norm(q - p); u = np.cross([0, 1., 0], d); u /= np.linalg.norm(u); v = np.cross(d, u); ring = lambda o, k: o + np.outer(np.cos(a), u) * k + np.outer(np.sin(a), v) * k; A, B, C, D = ring(p, r), ring(q, r2), ring(p, r * .82), ring(q, r2 * .82); tone = vary(c, 1, .08)[0]
        m.quads('wood', np.stack([A[:-1], B[:-1], B[1:], A[1:]], 1)[:, ::-1], tone); m.quads('wood', np.stack([C[1:], D[1:], D[:-1], C[:-1]], 1)[:, ::-1], tone * 1.25)
        for P, Q in ((A, C), (B, D)): m.quads('wood', np.stack([P[:-1], P[1:], Q[1:], Q[:-1]], 1), tone * .7, both=True)
        for P, Q, R_, S_ in ((A, C, D, B),): [m.quads('wood', [[P[j], Q[j], R_[j], S_[j]]], tone * 1.3, both=True) for j in (0, -1)]
        w = u * r * .74; w2 = u * r2 * .74; h = v * -r * .30; t.quads('water', [[p - w + h, q - w2 + h, q + w2 + h, p + w + h]], (.09, .34, .34), both=True)
    for i, (p, q) in enumerate(zip(V[:-1], V[1:])):
        d = (q - p) / np.linalg.norm(q - p); gutter(p - d * .12 * (i > 0), q + d * .06, .075)
        for e in ((q,) if i else (p + (q - p) * .45, q)):          # a forked stick under every joint
            g_ = land(e[0] + O[0], e[2] + O[2]) - O[1]; y = e[1] - .10; m.beam('wood', (e[0], g_ - .3, e[2]), (e[0] + G.normal(0, .02), y - .06, e[2]), .06, W * 2.6, sides=5); [m.beam('wood', (e[0], y - .10, e[2]), (e[0] + s * .11, y + .12, e[2] + .01), .042, W * 2.6, sides=5) for s in (-1, 1)]
    for z in (100.6, 98.2, 95.8, 93.4):
        k = (117.4 - z) / (117.4 - 92.3) * 8 + 1; i = min(int(k), 8); e = V[i] + (V[i + 1] - V[i]) * (k - i) if i < 9 else V[9]; e = e + [.03, -.05, 0]; o = np.array([311.18 - O[0], land(311.18, z) - O[1] + .24, z - O[2]]); gutter(e, o, .042, .038); t.quads('water', [[o + [-.0, .0, -.02], o + [0, 0, .02], [o[0] + .09, o[1] - .26, o[2] + .03], [o[0] + .09, o[1] - .26, o[2] - .03]]], (.12, .38, .38), both=True)
    with m.pen(V[0][0], V[0][1] - .06, V[0][2], .5): m.box('wood', (-.20, -.03, -.16), (.20, 0, .16), W * 2.6); [m.box('wood', lo, hi, W * 2.8) for lo, hi in (((-.20, 0, .13), (.20, .14, .16)), ((-.20, 0, -.16), (-.06, .14, -.13)), ((.06, 0, -.16), (.20, .14, -.13)), ((-.20, 0, -.13), (-.17, .14, .13)), ((.17, 0, -.13), (.20, .14, .13)))]
    with t.pen(V[0][0], V[0][1] - .06, V[0][2], .5): t.quads('water', [[[-.17, .09, .13], [.17, .09, .13], [.17, .09, -.13], [-.17, .09, -.13]]], (.09, .34, .34))
    write('farm_channel', [m, t], ground=None, ao=False)

def mud():
    """where the path from the house meets the pond: wet red earth, dug out for the walls, with straw to mix in. In metres of the valley from (320.6, 134.9); the open side looks to the path"""
    re(180); m, n = M('Mud_to110_noshadow'), M('Straw_to50_noshadow'); O = np.array([320.6, land(320.6, 134.9), 134.9]); k, l = 26, 20; U, W_ = np.meshgrid(np.linspace(-1.12, 1.12, k + 1), np.linspace(-1.12, 1.12, l + 1), indexing='ij'); X, Z = U * 1.45, W_ * 1.0; a = np.arctan2(W_, U); r = np.hypot(U, W_) * (1 + .07 * np.sin(a * 3 + 1) + .05 * np.sin(a * 7))
    back = .5 + .5 * np.sin(a); f = .62 * (.22 + .78 * back ** 1.5) * np.exp(-((r - .66) / .20) ** 2) * (1 - .9 * np.exp(-((a + math.pi / 2) / .55) ** 2)) + .045 * (r < .9) + G.normal(0, .014, X.shape); f = np.where(r > 1, -.10 * (r - 1) * 5 - .02, f * np.clip((1.02 - r) / .12, 0, 1))
    Y = np.vectorize(lambda x, z: land(x + O[0], z + O[2]))(X, Z) - O[1] + f; P = np.stack([X, Y, Z], -1); q = lambda A: np.stack([A[:-1, :-1], A[:-1, 1:], A[1:, 1:], A[1:, :-1]], 2).reshape(-1, 4, A.shape[-1]); ok = q(r[..., None]).min((1, 2)) < 1.03; wet = np.clip(1 - r / .62, 0, 1)[..., None]
    c = np.array((.36, .125, .055)) * (1 - wet * .55) * (1 + .5 * np.clip(f, 0, .3)[..., None]); m.quads('soil', q(P)[ok], q(c)[ok].astype(np.float32)); y = Y[k // 2, l // 2]; g = np.arange(10) * 2 * math.pi / 10
    m.tris('water', [[(0, y + .03, .02), (math.cos(p + .628) * .52, y + .025, math.sin(p + .628) * .26 + .02), (math.cos(p) * .52, y + .025, math.sin(p) * .26 + .02)] for p in g], (.20, .10, .06))
    for x, z, s in ((-.62, -.52, .15), (-.38, -.70, .10), (.70, -.45, .13), (.48, -.68, .09), (.12, -.80, .07)): m.rock('soil', (x, land(x + O[0], z + O[2]) - O[1] + s * .45, z), (s, s * .7, s * .9), (.30, .10, .045), 0, 7, 4)          # lumps somebody has dug
    n.blades(np.stack([G.uniform(-.8, .8, 46), y + .10 + G.uniform(-.02, .05, 46), G.uniform(.25, .45, 46)], 1), .30, STRAW, .010, 'leaf', .55); [n.beam('cloth', p, p + d, .012, vary(STRAW, 1, .2)[0] * 1.2, sides=3) for p, d in zip(np.stack([G.uniform(-.7, .7, 34), np.full(34, y + .05), G.uniform(-.75, .15, 34)], 1), np.stack([G.normal(0, .16, 34), G.uniform(0, .03, 34), G.normal(0, .12, 34)], 1))]
    h = np.array((.86, Y[-6, l // 2] + .02, .05)); n.beam('wood', h + [0, .02, 0], h + [.16, .92, -.10], .045, W * 3.2, sides=6); n.box('metal', h + [-.10, -.06, -.02], h + [.08, .14, .015], (.16, .16, .18))          # a hoe left standing
    write('mud_bank', [m, n, solid('Rim', [((-.95, -.4, .42), (.95, Y.max() - .12, .85))])], ground=None, reach=.8, cell=.05)
def slates():
    """slates from the old roof, stacked against the back wall of the house; +z looks away from the wall"""
    re(190); m = M('Slates_to100'); c = np.array((.165, .175, .205))
    for x, z, w, d, k, yaw in ((-.42, .05, .38, .29, 15, 0), (.40, .10, .34, .27, 8, .45)):
        y = 0.
        for i in range(k): h = G.uniform(.028, .045); m.slab('slate', (x + G.normal(0, .035), y + h, z + G.normal(0, .03)), w + G.normal(0, .02), d, h, vary(c, 1, .17)[0], yaw + G.normal(0, .10), 5, .10); y += h + .004
    for i, (x, l, w) in enumerate(((.10, .98, .46), (.52, .90, .44), (.92, .80, .42), (.72, .68, .38))):          # some lean on the wall
        with m.pen(x, -.01, -.06 + .05 * i, G.normal(0, .06), -.24 - .03 * i, G.normal(0, .05)): t = .032; k = vary(c * 1.1, 1, .15)[0]; o = [(-w / 2, 0), (w / 2, .01), (w / 2 - .01, l * .93), (w / 2 - .07, l), (-w / 2 + .05, l - .01), (-w / 2, l * .9)]; F = [(a, b, t) for a, b in o]; B = [(a, b, 0) for a, b in o]; m.tris('slate', [[F[0], F[j], F[j + 1]] for j in range(1, 5)], k); m.tris('slate', [[B[0], B[j + 1], B[j]] for j in range(1, 5)], k * .7); m.quads('slate', [[F[j], B[j], B[(j + 1) % 6], F[(j + 1) % 6]] for j in range(6)], k * 1.25)
    m.slab('slate', (-.52, .055, .52), .24, .17, .035, c * 1.1, .7, 5, .16); m.slab('slate', (.12, .05, .48), .15, .12, .03, c * .9, 2.1, 4, .2); [m.rock('leaf', p, r_, MOSS, 0, 6, 3) for p, r_ in (((-.50, .58, .05), (.12, .03, .09)), ((.45, .325, .13), (.10, .025, .08)), ((-.05, .02, .34), (.10, .05, .07)))]
    write('slate_heap', [m, solid('Slates', [((-.80, 0, -.28), (1.05, .56, .34))])], reach=.8, cell=.04)

FARM = dict(beds=beds, fences=fence, farm_gate=gate, farm_sheds=sheds, farm_yard=yard, scarecrow=scarecrow, farm_pond=pond, farm_things=things, crop_potato=lambda: crop('potato', 14, 2, potato), crop_mustard=lambda: crop('mustard', 16, 2, mustard), crop_radish=lambda: crop('radish', 22, 2, radish), crop_chilli=lambda: crop('chilli', 14, 2, chilli), crop_maize=lambda: crop('maize', 12, 2, maize_plant), crop_pumpkin=lambda: crop('pumpkin', 5, 1, pumpkin),
    square_soil=square_soil, square_radish=lambda: square('radish', [(-.26, -.25), (.24, -.25), (-.24, .25), (.26, .25)], radish), square_mustard=lambda: square('mustard', [(-.25, -.25), (.25, -.24), (0, .25)], mustard),
    square_potato=lambda: square('potato', [(-.24, -.25), (.22, .25)], potato), square_chilli=lambda: square('chilli', [(-.22, .25), (.24, -.25)], chilli), square_maize=lambda: square('maize', [(-.24, -.25), (.24, .25)], maize_plant), square_pumpkin=lambda: square('pumpkin', [(0, 0)], pumpkin),
    mud_bank=mud, slate_heap=slates, farm_works=works, farm_crate=crate, farm_channel=channel,
    crop_garlic=lambda: crop('garlic', 24, 2, garlic), crop_cauliflower=lambda: crop('cauliflower', 8, 2, cauliflower), crop_buckwheat=lambda: crop('buckwheat', 36, 2, buckwheat), crop_tomato=lambda: crop('tomato', 12, 2, tomato), crop_bean=lambda: crop('bean', 5, 1, bean), crop_marigold=lambda: crop('marigold', 16, 2, marigold),
    square_garlic=lambda: square('garlic', [(x, z) for x in (-.30, .02, .32) for z in (-.25, .25)], garlic), square_cauliflower=lambda: square('cauliflower', [(0, 0)], cauliflower), square_buckwheat=lambda: square('buckwheat', [(-.32, -.27), (.02, -.24), (.33, -.28), (-.14, .02), (.20, .05), (-.28, .29), (.08, .31)], buckwheat),
    square_tomato=lambda: square('tomato', [(-.24, -.25), (.24, .25)], tomato), square_bean=lambda: square('bean', [(0, 0)], bean), square_marigold=lambda: square('marigold', [(-.25, -.25), (.26, -.22), (.0, .26)], marigold))
