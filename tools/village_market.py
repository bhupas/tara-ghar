"""The market below the tea shop: eight stalls that each sell something else. Customers stand at +z."""
from village_kit import *
from village_homes import W, firewood, pot, maize
from village_props import basket, heap, crop_one
from village_places import stove, jar, cup, kettle
RED, BLUE, YELLOW, CREAM, TEAL = (.50, .05, .045), (.06, .13, .33), (.66, .40, .05), (.62, .56, .44), (.05, .24, .24)
def posts(m, w, dp, hf, hb):
    for x in (-w / 2, w / 2):
        for z, h in ((dp / 2, hf), (-dp / 2, hb)): m.beam('wood', (x, -.4, z), (x + G.normal(0, .03), h, z), .12, BAMBOO, sides=6); m.beam('wood', (x, h * .5, z), (x, h * .5 + .06, z), .15, np.array(BAMBOO) * .5, sides=6)
    m.beam('wood', (-w / 2 - .15, hf, dp / 2), (w / 2 + .15, hf, dp / 2), .07, BAMBOO, sides=6); m.beam('wood', (-w / 2 - .15, hb, -dp / 2), (w / 2 + .15, hb, -dp / 2), .07, BAMBOO, sides=6)
def awning(m, w, dp, hf, hb, cols, over=.35, sag=.13, drop=.34):
    """a cloth tied over the poles: striped, sagging, with a hanging hem"""
    nx, nz = 14, 6; u, v = np.linspace(0, 1, nx + 1), np.linspace(0, 1, nz + 1); U, V = np.meshgrid(u, v); Z = (dp / 2 + over) * (1 - 2 * V) ; Y = hf + (hb - hf) * V + .05 - sag * 4 * V * (1 - V) * (.6 + .4 * np.sin(U * math.pi)) - .07 * np.sin(U * math.pi) ; X = (U - .5) * (w + 2 * over * .8); P = np.stack([X, Y, Z], -1)
    q = np.stack([P[:-1, :-1], P[:-1, 1:], P[1:, 1:], P[1:, :-1]], 2).reshape(-1, 4, 3); k = np.array([cols[(i // 2) % len(cols)] for _ in range(nz) for i in range(nx)]) * G.uniform(.92, 1.06, (nx * nz, 1)); m.quads('flag', q, k)
    for e, s in ((P[0], 1), (P[-1], -1)): L = e - [0, drop, 0] + np.stack([0 * u, .04 * np.sin(u * 40), .05 * s * np.sin(u * 23)], 1); f = np.stack([L[:-1], L[1:], e[1:], e[:-1]], 1); m.quads('flag', f, k[:nx] * .85)
def thatch(m, w, dp, hf, hb):
    a, b, c, d = np.array([-w / 2 - .4, hf - .08, dp / 2 + .45]), np.array([w / 2 + .4, hf - .08, dp / 2 + .45]), np.array([w / 2 + .4, hb + .1, -dp / 2 - .35]), np.array([-w / 2 - .4, hb + .1, -dp / 2 - .35]); n = np.cross(b - a, d - a); n /= np.linalg.norm(n); N = int(w * 5)
    for i in range(5):
        s, t = i / 5, min(1, (i + 1.5) / 5); j = np.linspace(0, 1, N + 1)[:, None]; P = a + (d - a) * s + (b - a) * j + n * .13 + G.normal(0, .025, (N + 1, 3)); Q = a + (d - a) * t + (b - a) * j + n * .04; k = vary(STRAW, N, .16); m.quads('cloth', np.stack([P[:-1], P[1:], Q[1:], Q[:-1]], 1), k); m.quads('cloth', np.stack([P[:-1] - n * .14, P[1:] - n * .14, P[1:], P[:-1]], 1), k * .6)
    m.face('cloth', b, a - b, c - b, np.array(STRAW) * .55, .8); [m.beam('wood', a + (b - a) * t - n * .04, d + (c - d) * t - n * .04, .05, BAMBOO, sides=5) for t in np.linspace(.04, .96, 6)]
def table(m, w, d, h, z=0., c=W * 2.6):
    n = max(3, round(d / .2)); e = np.linspace(z - d / 2, z + d / 2, n + 1); m.boxes('wood', np.stack([0 * e[:-1] - w / 2, 0 * e[:-1] + h - .04, e[:-1] + .008], 1), np.stack([0 * e[1:] + w / 2, 0 * e[1:] + h, e[1:] - .008], 1), vary(c, n, .1)); [m.beam('wood', (x, -.2, q), (x * .97, h - .04, q), .07, W * 2, sides=5) for x in (-w / 2 + .1, w / 2 - .1) for q in (z - d / 2 + .08, z + d / 2 - .08)]
def balance(m, x, y, z, k=1., tilt=.08):
    """the hanging scales: a beam and two brass pans on cords"""
    with m.pen(x, y, z, k=k):
        m.beam('metal', (0, 0, 0), (0, -.16, 0), .014, IRON, sides=4); a, b = np.array([-.36, -.16 - tilt * .36, 0]), np.array([.36, -.16 + tilt * .36, 0]); m.beam('wood', a, b, .035, W * 2, sides=5); m.beam('brass', (0, -.19, 0), (0, -.06, 0), .03, BRASS, sides=5)
        for p in (a, b): o = p - [0, .52, 0]; [m.beam('cloth', p, o + [math.sin(t) * .165, .035, math.cos(t) * .165], .009, (.5, .42, .28), sides=3, caps=False) for t in (0, 2.09, 4.19)]
        for p in (a, b):
            with m.pen(p[0], p[1] - .52, 0): m.lathe('brass', [(0, 0), (.1, .004), (.17, .04), (.175, .045), (.16, .04), (.09, .014), (0, .012)], BRASS, 12, False)
def weights(m, x, y, z): [m.beam('metal', (x + i * .1, y, z), (x + i * .1, y + .05 + i * .012, z), .05 + i * .012, IRON, sides=8) for i in range(4)]
def sack(m, x, z, r, h, c, fill):
    with m.pen(x, 0, z): m.lathe('cloth', [(0, 0), (r * .9, 0), (r * 1.05, h * .4), (r * .92, h * .85), (r * 1.08, h * .92), (r * 1.1, h * .98), (r * .95, h), (r * .88, h * .93)], vary(c, 1, .08)[0], 11, True, G.random()); m.lathe('cloth', [(r * .92, h * .9), (r * .5, h * 1.02), (0, h * 1.06)], vary(fill, 1, .08)[0], 11)
def done(name, m, d, cols): write(name, [m, d, solid('Stall', cols)], reach=2., cell=.07)
def start(seed): import village_kit as kit; kit.G = globals()['G'] = np.random.default_rng(seed); return M('Stall_to160'), M('Goods_to50_noshadow')
P4 = lambda w, dp: [((x - .06, 0, z - .06), (x + .06, 2, z + .06)) for x in (-w / 2, w / 2) for z in (-dp / 2, dp / 2)]

def sell():
    m, d = start(71); w, dp = 3.4, 2.0; posts(m, w, dp, 2.45, 1.75); thatch(m, w, dp, 2.45, 1.75); table(m, 3.0, .95, .74, .25); m.beam('wood', (-1.7, 2.12, .95), (1.7, 2.12, .95), .08, BAMBOO, sides=6); balance(m, 1.15, 2.1, .95, 1.15); weights(d, .85, .74, .55); basket(d, (-1.1, 0, 1.25), .34, .24); basket(d, (-.35, 0, 1.4), .3, .2); m.quads('cloth', [[[-1.5, .30, .735], [.6, .30, .735], [.6, .735, .735], [-1.5, .735, .735]]], (.44, .07, .06)); d.beam('wood', (-.9, 2.3, .98), (-.9, 1.9, .98), .008, W, sides=3)
    d.box('wood', (1.05, .74, .1), (1.42, .755, .5), W * 3.2); d.quads('paint', [[[1.08, .757, .47], [1.39, .757, .47], [1.39, .757, .13], [1.08, .757, .13]]], (.62, .58, .48)); d.box('wood', (-1.4, 0, -.75), (-.9, .38, -.35), W * 2.2, skip='D')
    done('stall_sell', m, d, P4(w, dp) + [((-1.5, 0, -.2), (1.5, .76, .75))])
def seeds():
    m, d = start(72); w, dp = 3.0, 2.1; posts(m, w, dp, 2.45, 1.7); awning(m, w, dp, 2.45, 1.7, [YELLOW, CREAM])
    for i, (c, f) in enumerate((((.45, .37, .24), (.60, .44, .14)), ((.42, .34, .22), (.12, .06, .03)), ((.5, .42, .28), (.42, .10, .05)), ((.40, .33, .22), (.62, .56, .40)), ((.46, .38, .25), (.22, .26, .08)))): sack(m, -1.15 + i * .56, .72 + .1 * (i % 2), .23, .5, c, f)
    table(m, 2.4, .7, .7, -.35)
    for i in range(12): x, z = -1.0 + (i % 6) * .4, -.55 + (i // 6) * .34; c = ((.12, .25, .05), (.62, .45, .06), (.55, .06, .04), (.70, .30, .03), (.6, .55, .45), (.40, .08, .2))[i % 6]; d.box('paint', (x - .09, .7, z - .015), (x + .09, .92, z + .015), (.60, .54, .42), skip='D'); d.quads('paint', [[[x - .06, .75, z + .018], [x + .06, .75, z + .018], [x + .06, .87, z + .018], [x - .06, .87, z + .018]]], c)
    maize(d, -1.4, -.2, 2.02, .8); [d.beam('wood', (x, .02, -.95), (x + .06, 1.35, -1.02), .04, W * 2.2, sides=5) for x in (.9, 1.15)]; d.box('metal', (.82, .0, -1.0), (1.02, .22, -.96), IRON)
    done('stall_seeds', m, d, P4(w, dp) + [((-1.4, 0, .45), (1.4, .5, 1.05)), ((-1.2, 0, -.7), (1.2, .72, 0))])
def animals():
    m, d = start(73); n = 18; a = np.linspace(.75, 5.55, n + 1); R = 1.75
    for i, t in enumerate(a): m.beam('wood', (math.sin(t) * R, -.3, math.cos(t) * R - .6), (math.sin(t) * R, .95 + .05 * (i % 3), math.cos(t) * R - .6), .065, BAMBOO, sides=5)
    for y in (.35, .75): [m.beam('wood', (math.sin(p) * R, y, math.cos(p) * R - .6), (math.sin(q) * R, y + .02, math.cos(q) * R - .6), .045, np.array(BAMBOO) * 1.1, sides=4, caps=False) for p, q in zip(a[:-1], a[1:])]
    d.blades(np.stack([G.normal(0, .7, 260), 0 * G.random(260), G.normal(-.6, .7, 260)], 1), .12, STRAW, .012, bend=1.2); m.beam('wood', (1.9, -.4, 1.2), (1.9, .95, 1.2), .12, W * 1.8, sides=6); m.beam('cloth', (1.9, .5, 1.2), (1.9, .58, 1.2), .15, (.45, .37, .22), sides=6)                                        # the goat post
    for x, z, k in ((-1.75, 1.35, 1.), (-.85, 1.75, .85)):                 # dome baskets for chickens
        with m.pen(x, 0, z, k=k):
            for t in np.arange(0, 3.14, .35): X = np.linspace(-1, 1, 9); Pt = np.stack([X * .46 * math.cos(t), .62 * np.sqrt(np.clip(1 - X ** 2, 0, 1)) , X * .46 * math.sin(t)], 1); [m.beam('cloth', p, q, .022, (.36, .27, .11), sides=3, caps=False) for p, q in zip(Pt[:-1], Pt[1:])]
            for y in (.03, .2, .36, .5): r = .46 * math.sqrt(1 - (y / .62) ** 2); t = np.arange(0, 6.4, .52); [m.beam('cloth', (math.sin(p) * r, y, math.cos(p) * r), (math.sin(p + .52) * r, y, math.cos(p + .52) * r), .028, (.30, .21, .08), sides=3, caps=False) for p in t[:-1]]
    m.box('wood', (-.6, 0, -.85), (.6, .22, -.55), W * 1.9, skip='D')
    with d.pen(.95, 0, .55): d.lathe('metal', [(0, 0), (.16, 0), (.2, .14), (.185, .14), (.15, .03), (0, .03)], (.33, .33, .34), 10, False)
    done('stall_animals', m, d, [((math.sin((p + q) / 2) * R - .3, 0, math.cos((p + q) / 2) * R - .9), (math.sin((p + q) / 2) * R + .3, .95, math.cos((p + q) / 2) * R - .3)) for p, q in zip(a[:-1:1], a[1::1])] + [((1.82, 0, 1.12), (1.98, .95, 1.28)), ((-2.15, 0, .95), (-1.35, .6, 1.75)), ((-1.2, 0, 1.4), (-.5, .5, 2.1))])
def ground_mat(m, w, d, z, c=(.40, .30, .14)): m.box('cloth', (-w / 2, 0, z - d / 2), (w / 2, .03, z + d / 2), c, .6, 'D')
def greens():
    m, d = start(74); w, dp = 3.6, 2.2; posts(m, w, dp, 2.4, 1.65); awning(m, w, dp, 2.4, 1.65, [BLUE, CREAM]); ground_mat(m, 3.3, 1.5, .4); table(m, 3.1, .6, .42, -.45); balance(d, -1.45, 1.75, .95, .8, -.06); done('stall_greens', m, d, P4(w, dp) + [((-1.55, 0, -.75), (1.55, .43, -.15))])
def cloths():
    m, d = start(75); w, dp = 3.2, 2.0; posts(m, w, dp, 2.6, 1.95); awning(m, w, dp, 2.6, 1.95, [RED, RED, YELLOW]); table(m, 2.8, .8, .68, .3); cs = [RED, TEAL, YELLOW, (.36, .05, .20), BLUE, (.10, .24, .07), CREAM, (.60, .22, .05)]
    for i in range(17): r = .075; k = i % 9; y = .68 + r + (i // 9) * .14; x = -1.2 + k * .29 + (i // 9) * .14; d.beam('cloth', (x, y, -.04), (x, y, .62), r * 2, vary(cs[i % 8], 1, .08)[0], sides=8, smooth=False)
    m.beam('wood', (-1.6, 1.95, -.6), (1.6, 1.95, -.6), .06, BAMBOO, sides=5)
    for i in range(6): x = -1.35 + i * .46; c = np.array(cs[(i * 3 + 1) % 8]); n = 4; X = np.linspace(x, x + .4, n + 1); Z = -.6 + .03 * np.sin(X * 14); A, B = np.stack([X, 0 * X + 1.95, Z], 1), np.stack([X + .01, 0 * X + 1.0, Z * 1.05], 1); C = A + (B - A) * .82; d.quads('flag', np.stack([C[:-1], C[1:], A[1:], A[:-1]], 1), vary(c, n, .05)); d.quads('flag', np.stack([B[:-1], B[1:], C[1:], C[:-1]], 1), np.array(cs[(i * 3 + 4) % 8]))
    done('stall_cloth', m, d, P4(w, dp) + [((-1.4, 0, -.1), (1.4, .8, .7))])
def umbrella(m, x, z, h, r, c, lean=.12):
    with m.pen(x, 0, z, 0, lean): m.beam('wood', (0, -.3, 0), (0, h, 0), .05, W * 1.6, sides=6); n = 8; a = np.arange(n + 1) * 2 * math.pi / n; p = np.stack([np.sin(a) * r, 0 * a + h - .38, np.cos(a) * r], 1); q = np.stack([np.sin(a) * r * .55, 0 * a + h - .12, np.cos(a) * r * .55], 1); t = np.array([0, h, 0]); k = np.array([c[i % len(c)] for i in range(n)]); m.quads('flag', np.stack([p[:-1], p[1:], q[1:], q[:-1]], 1), k); m.tris('flag', np.stack([q[:-1], q[1:], np.broadcast_to(t, (n, 3))], 1), k); [m.beam('wood', t * [1, .8, 1], v, .014, W * 1.6, sides=3, caps=False) for v in p[:-1]]
def potters():
    m, d = start(76); ground_mat(m, 3.0, 1.9, .1, (.36, .29, .17)); umbrella(m, -.9, -.7, 2.35, 1.25, [(.05, .05, .06)]); c = (.40, .155, .08); R = np.random.default_rng(3)
    for i, (x, z, r) in enumerate(((-1.2, .75, .15), (-.8, .8, .13), (-.42, .72, .17), (0, .82, .12), (.35, .75, .15), (.75, .8, .13), (1.15, .72, .17), (-1.05, .3, .2), (-.5, .25, .22), (.1, .3, .2), (.65, .28, .23), (1.2, .22, .2), (-.75, -.3, .26), (.05, -.32, .28), (.85, -.3, .27))): pot(d, x, .03, z, r, np.array(c) * R.uniform(.75, 1.2), 'plaster')
    for i in range(3): pot(d, .1 + i * .42, .0 + .0, -.75, .3 - i * .03, np.array(c) * (.8 + .15 * i), 'plaster')
    for i in range(9):
        with d.pen(-1.25 + (i % 5) * .13, .03 + 0, 1.0 + (i // 5) * .13): d.lathe('plaster', [(0, .01), (.03, 0), (.055, .035), (.045, .035), (0, .015)], np.array(c) * 1.1, 8, False)          # little oil lamps (diyo)
    done('stall_pots', m, d, [((-1.4, 0, -1.0), (1.4, .4, .95))])
def fruit():
    m, d = start(77); w, dp = 3.0, 1.9; posts(m, w, dp, 2.45, 1.7); awning(m, w, dp, 2.45, 1.7, [(.10, .25, .08), CREAM, (.62, .25, .04)]); table(m, 2.8, .55, .62, -.05); table(m, 2.8, .5, .38, .55); balance(d, 1.1, 1.9, .8, .85, .1); done('stall_fruit', m, d, P4(w, dp) + [((-1.4, 0, -.35), (1.4, .62, .8))])
def snacks():
    m, d = start(78); w, dp = 3.2, 2.2; posts(m, w, dp, 2.45, 1.75); thatch(m, w, dp, 2.45, 1.75); table(m, 1.7, .7, .7, .55)
    with m.pen(1.05, 0, .1), d.pen(1.05, 0, .1): m.lathe('plaster', [(.36, 0), (.38, .4), (.33, .5), (.25, .5)], (.36, .18, .10), 12, False); d.lathe('metal', [(0, .43), (.2, .45), (.33, .55), (.35, .57), (.32, .56), (.2, .47), (0, .455)], IRON, 14, False); d.lathe('paint', [(.27, .51), (0, .51)], (.30, .17, .04), 12, False)
    ring = lambda q, p, r=.085: [q.beam('paint', np.array(p) + [math.cos(a) * r, 0, math.sin(a) * r], np.array(p) + [math.cos(a + .79) * r, 0, math.sin(a + .79) * r], .034, (.52, .22, .045), sides=5, caps=False) for a in np.arange(0, 6.28, .785)]
    [ring(d, (1.05 + .11 * math.cos(a), .53, .1 + .11 * math.sin(a)), .075) for a in (0, 2.1, 4.2)]; basket(d, (-.45, .7, .55), .27, .09); [ring(d, (-.45 + G.normal(0, .07), .75 + i * .032, .55 + G.normal(0, .07))) for i in range(9)]; basket(d, (.2, .7, .5), .2, .08); heap(d, (.2, .72, .5), .14, 14, lambda q, p: q.ball('paint', p + [0, .02, 0], .036, vary((.62, .32, .05), 1, .1)[0], 6, 4)); [cup(d, -.05 + i * .09, .7, .78, full=i % 2 == 0) for i in range(4)]
    for i, c in enumerate(((.6, .1, .06), (.62, .42, .1), (.3, .15, .06))): jar(d, -.95 + i * .0, .7, .3 + i * .2, c)
    firewood(d, .75, -.75, .8, .4, .4)
    with m.pen(-.3, 0, 1.75): m.box('wood', (-1.1, .36, -.15), (1.1, .42, .15), W * 2.5, .6); [m.box('wood', (x - .04, 0, -.12), (x + .04, .36, .12), W * 2, skip='UD') for x in (-.9, .9)]
    done('stall_snacks', m, d, P4(w, dp) + [((-1.05, 0, .2), (.6, .72, .9)), ((.65, 0, -.3), (1.45, .55, .5)), ((-1.4, 0, 1.6), (.8, .42, 1.9))])
def extras():
    m, d = start(79); [m.beam('wood', (math.sin(a) * .75, -.2, math.cos(a) * .75), (math.sin(a) * -.06, 2.7, math.cos(a) * -.06), .1, W * 1.7, sides=6) for a in (0, 2.09, 4.19)]; balance(m, 0, 2.5, 0, 2.1, .05); [m.rock('stone', (.25 + i * .22, .08, .65), (.1 + .02 * i, .1, .1), STONE, 0, 7, 4) for i in range(3)]; write('weighing_post', [m, d, solid('Post', [((-.4, 0, -.4), (.4, 2.4, .4))])], reach=1., cell=.05)
    m, d = start(80); [m.beam('wood', (x, -.4, 0), (x, 2.15, 0), .11, W * 1.8, sides=6) for x in (-.95, .95)]; m.boxes('wood', [[-.95, .75 + i * .24, -.03] for i in range(4)], [[.95, .75 + i * .24 + .23, .03] for i in range(4)], vary(W * 2.5, 4, .1)); m.tiles('slate', (-1.2, 1.98, .42), (1.2, 1.98, .42), (-1.2, 2.32, -.02), (1.2, 2.32, -.02), (.26, .10, .055), tw=.4, tl=.4, sag=.02); m.tiles('slate', (1.2, 1.98, -.42), (-1.2, 1.98, -.42), (1.2, 2.32, .02), (-1.2, 2.32, .02), (.26, .10, .055), tw=.4, tl=.4, sag=.02)
    for x, y, a, b, c in ((-.7, 1.28, .34, .3, (.62, .57, .45)), (-.25, 1.18, .28, .4, (.60, .50, .30)), (.12, 1.32, .4, .26, (.62, .58, .48)), (.62, 1.2, .26, .36, (.45, .52, .5)), (-.55, .9, .4, .22, (.60, .55, .42)), (.05, .92, .3, .26, (.62, .45, .38)), (.55, .86, .36, .24, (.62, .58, .48))):
        with d.pen(x, y, .034, 0, 0, G.normal(0, .05)): d.box('paint', (-a / 2, -b / 2, 0), (a / 2, b / 2, .006), c, skip='B'); [d.quads('paint', [[[-a * .38, b * (.26 - k * .17), .0075], [a * (.38 - .2 * (k == 3)), b * (.26 - k * .17), .0075], [a * (.38 - .2 * (k == 3)), b * (.30 - k * .17), .0075], [-a * .38, b * (.30 - k * .17), .0075]]], (.12, .11, .10)) for k in range(4)]; d.ball('metal', (0, b * .43, .01), .012, (.5, .08, .06), 5, 3)
    write('notice_board', [m, d, solid('Board', [((-1, 0, -.08), (1, 2.1, .08))])], reach=1., cell=.05)
def frame():
    """a stall that nobody has set up yet: poles, bars and a stack of planks"""
    m, d = start(81); posts(m, 3.0, 1.9, 2.45, 1.7); [m.beam('wood', (x, 2.44, .98), (x, 1.72, -.95), .055, BAMBOO, sides=5) for x in (-1.5, -.5, .5, 1.5)]; m.beam('wood', (-1.5, .7, -.95), (1.5, .74, -.95), .06, BAMBOO, sides=5)
    for i in range(4): m.box('wood', (-1.1 + G.normal(0, .05), .02 + i * .05, -.62 + G.normal(0, .03)), (1.15 + G.normal(0, .08), .06 + i * .05, -.18), vary(W * 2.3, 1, .15)[0], skip='D')
    d.blades(np.stack([G.uniform(-1.3, 1.3, 60), 0 * G.random(60), G.uniform(-.7, .8, 60)], 1), .10, STRAW, .012, bend=1.4); m.beam('cloth', (1.2, 1.75, .97), (1.2, 1.1, .99), .02, (.5, .42, .28), sides=3); done('stall_frame', m, d, P4(3.0, 1.9))
def cover():
    """the goods under a cloth for the night, held down with stones and a rope"""
    m, d = start(82); u, v = np.linspace(-1, 1, 15), np.array([-1.05, -.98, -.8, -.45, 0, .45, .85, 1.12, 1.2]); h = np.array([0, .5, 1.02, 1.12, 1.14, 1.06, .82, .4, 0]); U, V = np.meshgrid(u, v); e = np.clip((1 - abs(U)) * 7, 0, 1) ** .6
    Y = h[:, None] * e * (1 + .04 * np.sin(U * 9 + V * 3)) + .03 * np.sin(U * 5) * (h[:, None] > .3); X = U * 1.62 + .05 * np.sin(V * 7); Z = V + .05 * np.sin(U * 11) * (h[:, None] < .9); P = np.stack([X, np.maximum(Y, 0), Z], -1)
    q = np.stack([P[1:, :-1], P[1:, 1:], P[:-1, 1:], P[:-1, :-1]], 2).reshape(-1, 4, 3); c = np.where((np.arange(len(q)) % 14 // 2 % 3 == 0)[:, None], (.42, .33, .20), (.16, .22, .27)); m.quads('cloth', q, c * G.uniform(.92, 1.06, (len(q), 1)), both=True)
    for x in (-.75, .75): r = np.stack([0 * v + x, h * .98 + .035, v * 1.02], 1); [m.beam('cloth', a, b, .03, (.52, .44, .30), sides=3, caps=False) for a, b in zip(r[:-1], r[1:])]
    [m.rock('stone', (x, .05, 1.2), (.15, .1, .12), STONE, 0, 6, 3) for x in (-1.3, -.45, .4, 1.25)]; write('stall_cover', [m], reach=1., cell=.07)
def middle():
    """what lies in the middle of the square by day, in metres from its centre: one piece, so that it stays cheap. The ways to the stalls stay free (tests/bed_test.gd)"""
    m, d = start(83); solids = []; put = lambda x, z, w, dp, h: solids.append(((x - w, 0, z - dp), (x + w, h, z + dp))); goods = lambda kind, p, r, n: heap(d, p, r, n, crop_one(kind)[0])
    a = G.random(320) * 6.28; r = 5.6 * G.random(320) ** .6; d.litter(np.stack([np.cos(a) * r * 1.15 - .4, 0 * a + .012, np.sin(a) * r + .3], 1), .055, np.array(STRAW) * 1.35)                                # trodden straw
    for x, z, yaw, w, dp, c in ((-2.2, -.7, .25, 1.7, 1.2, (.42, .31, .14)), (-.55, -1.0, -.2, 1.35, 1.1, (.36, .14, .08)), (-1.9, 1.05, -.1, 1.7, 1.2, (.40, .30, .14))):
        with m.pen(x, 0, z, yaw), d.pen(x, 0, z, yaw):
            ground_mat(m, w, dp, 0, c); [m.box('cloth', (-w / 2 + q, .03, -dp / 2), (-w / 2 + q + .05, .034, dp / 2), np.array(c) * .6, skip='DBF') for q in (.12, w - .17)]
            if z < -.9:                                                     # brass and copper: water pots, bowls, ladles
                for i in range(7): pot(d, -.48 + (i % 4) * .32, .03, -.25 + (i // 4) * .36, .10 + .035 * ((i * 5) % 4), BRASS if i % 3 else (.40, .16, .07))
                for i in range(4):
                    with d.pen(-.45 + i * .28, .03, .42): d.lathe('brass', [(0, .01), (.07, .012), (.11, .06), (.1, .06), (.06, .025), (0, .02)], BRASS, 9, False)
            elif z < 0:                                                     # vegetables in heaps, a price for each heap
                for i, kind in enumerate(('onion', 'radish', 'tomato', 'potato', 'mustard', 'ginger')): goods(kind, (-.55 + (i % 3) * .55, .03, -.28 + (i // 3) * .55), .20, 11)
            else:                                                           # spices in cones, on leaves
                for i, c2 in enumerate(((.62, .40, .04), (.50, .05, .02), (.30, .16, .06), (.55, .47, .30), (.20, .20, .06), (.40, .10, .03), (.62, .52, .36), (.12, .07, .05))): x2, z2 = -.6 + (i % 4) * .4, -.26 + (i // 4) * .5; d.beam('cloth', (x2, .03, z2), (x2, .21, z2), .34, c2, sides=9, w2=.06, smooth=True)
    for x, z, r2, kind, n in ((.75, -.30, .30, 'orange', 16), (.30, -.72, .26, 'lemon', 14), (-2.4, .18, .27, 'chilli', 24), (-.55, 1.75, .30, 'maize', 9), (1.15, -1.0, .28, 'cauliflower', 6)): basket(m, (x, 0, z), r2, .22); goods(kind, (x, .16, z), r2 * .72, n); put(x, z, r2, r2, .35)
    for x, z, c, f in ((-.35, .15, (.45, .37, .24), (.62, .56, .42)), (.12, .52, (.42, .34, .22), (.55, .36, .10)), (1.75, -.75, (.46, .38, .25), (.60, .55, .42)), (2.3, -.8, (.40, .33, .22), (.40, .12, .05)), (2.0, -1.2, (.5, .42, .28), (.30, .30, .10))): sack(m, x, z, .24, .5, c, f); put(x, z, .24, .24, .5)
    with m.pen(3.2, 0, -.45, .5), d.pen(3.2, 0, -.45, .5):                  # a porter's load at rest on its stick: a tall basket, a bundle on top, the head strap hanging down
        m.lathe('cloth', [(.12, .04), (.17, .08), (.34, .62), (.36, .66), (.32, .62), (0, .5)], np.array(BAMBOO) * 1.05, 10, False); [m.lathe('cloth', [(.17 + .17 * k + .008, .08 + .54 * k), (.185 + .17 * k + .014, .12 + .54 * k)], np.array(BAMBOO) * .6, 10, False) for k in (.15, .4, .65, .9)]
        d.beam('cloth', (-.42, .80, 0), (.42, .84, .03), .34, (.50, .13, .08), sides=8, smooth=True); d.beam('cloth', (-.36, 1.07, .03), (.34, 1.09, 0), .24, (.10, .22, .30), sides=8, smooth=True); [d.beam('cloth', (x, .64, .19), (x * .9, 1.2, .1), .025, (.5, .42, .28), sides=3) for x in (-.22, .22)]
        m.beam('wood', (.05, 0, .52), (.03, .78, .36), .05, W * 2.4, sides=6); m.beam('wood', (-.17, .78, .36), (.23, .78, .36), .06, W * 2.4, sides=6); [d.beam('cloth', a2, b2, .04, (.45, .37, .22), sides=3) for a2, b2 in (((-.3, .6, .1), (-.2, .25, .4)), ((-.2, .25, .4), (.16, .24, .42)), ((.16, .24, .42), (.3, .6, .1)))]
    put(3.2, -.45, .34, .34, 1.)
    write('market_middle', [m, d, solid('Middle', solids)], reach=1.5, cell=.08)
def edge():
    """what stands behind the stalls all round the square: crates, baskets, sacks, bundles of bamboo, a handcart. One piece, in metres from the middle of the square"""
    m, d = start(85); solids = []; put = lambda x, z, r, h: solids.append(((x - r, 0, z - r), (x + r, h, z + r)))
    def crate(x, y, z, yaw, c=W * 2.5):
        with m.pen(x, y, z, yaw): m.box('wood', (-.3, .02, -.2), (.3, .06, .2), np.array(c) * .6, skip='D'); [m.boxes('wood', [[-.32, .04 + i * .11, s - .012] for i in range(3)] , [[.32, .13 + i * .11, s + .012] for i in range(3)], vary(c, 3, .12)) for s in (-.21, .21)]; [m.boxes('wood', [[s - .012, .04 + i * .11, -.2] for i in range(3)], [[s + .012, .13 + i * .11, .2] for i in range(3)], vary(c, 3, .12)) for s in (-.31, .31)]
    for x, z, n in ((-7.6, -6.4, 3), (2.2, -8.6, 2), (9.6, -2.9, 3), (9.8, 3.0, 2), (1.0, 9.6, 3), (-5.8, 8.6, 2)):          # crates one on the other, sacks and baskets leaning beside them
        for i in range(n): crate(x + G.normal(0, .06) + (.75 if i == 1 and n == 2 else 0), .37 * i if n == 3 and i < 2 else 0, z + (0 if i < 2 else .7), G.normal(0, .25))
        put(x, z, .42, .75); q = math.atan2(x, z); u, v = math.cos(q), -math.sin(q)
        for i, c in enumerate(((.45, .37, .24), (.40, .33, .22), (.5, .42, .28))[:n]): sack(m, x + u * (.85 + i * .5), z + v * (.85 + i * .5) + G.normal(0, .08), .25, .55 + .06 * i, c, ((.60, .44, .14), (.62, .56, .40), (.42, .12, .05))[i])
        basket(m, (x - u * .8, 0, z - v * .8), .36, .3); heap(d, (x - u * .8, .22, z - v * .8), .26, 12, crop_one(('orange', 'potato', 'cauliflower', 'onion', 'pumpkin', 'tomato')[int(abs(x * 7)) % 6])[0]); basket(m, (x - u * 1.5, 0, z - v * 1.4), .3, .26); basket(m, (x - u * 1.5, .12, z - v * 1.4), .29, .26)
    for x, z, yaw in ((-11.2, 7.9, .9), (4.2, 9.9, 1.2)):                     # bamboo and rolled mats for sale, tied in bundles
        with m.pen(x, 0, z, yaw): [m.beam('wood', (-1.6 + G.normal(0, .12), .07 + (i // 5) * .11, (i % 5) * .12), (1.6 + G.normal(0, .12), .07 + (i // 5) * .11, (i % 5) * .12), .1, vary(BAMBOO, 1, .12)[0], sides=5) for i in range(10)]; [m.beam('cloth', (-.9 + i * .34, 0, .95), (-.9 + i * .34 + .1, 1.15, .75), .2, vary((.45, .35, .16), 1, .1)[0], sides=7) for i in range(4)]
    with m.pen(9.9, 0, .6, 1.2), d.pen(9.9, 0, .6, 1.2):                                       # the handcart
        m.boxes('wood', [[-.62 + i * .21, .62, -.85] for i in range(6)], [[-.43 + i * .21, .67, .85] for i in range(6)], vary(W * 2.4, 6, .1)); [m.beam('wood', (x, .6, -.9), (x, .74, 1.95), .07, W * 2, sides=5) for x in (-.55, .55)]; m.beam('wood', (-.55, .74, 1.95), (.55, .74, 1.95), .06, W * 2, sides=5); m.beam('wood', (0, .6, .8), (0, 0, .85), .06, W * 2, sides=5)
        for x in (-.74, .74): t = np.arange(13) * math.pi / 6; [m.beam('wood', (x, .45 + .43 * math.sin(p), .43 * math.cos(p) - .1), (x, .45 + .43 * math.sin(q), .43 * math.cos(q) - .1), .07, W * 1.7, sides=4, caps=False) for p, q in zip(t[:-1], t[1:])]; [m.beam('wood', (x, .45 - .4 * math.sin(p), -.1 - .4 * math.cos(p)), (x, .45 + .4 * math.sin(p), -.1 + .4 * math.cos(p)), .035, W * 2, sides=4) for p in t[:6]]
        [d.beam('cloth', (-.5 + i * .33, .75 + .15 * (i % 2), -.7), (-.45 + i * .33, .76 + .15 * (i % 2), .55), .28, ((.46, .10, .07), (.10, .22, .30), (.60, .40, .10), (.12, .26, .09))[i], sides=8, smooth=True) for i in range(4)]
    put(9.9, .6, .7, .9); a = G.random(420) * 6.28; r = 11.2 * G.random(420) ** .5; d.litter(np.stack([np.cos(a) * r, 0 * a + .012, np.sin(a) * r], 1), .05, np.array(STRAW) * 1.35)
    k = np.repeat(np.stack([np.cos(np.arange(14) * 2.4) * (3 + 6.5 * (np.arange(14) / 14) ** .5), np.sin(np.arange(14) * 2.4) * (3 + 6.5 * (np.arange(14) / 14) ** .5)], 1), 70, 0) + G.normal(0, .6, (980, 2)); d.blades(np.stack([k[:, 0], 0 * k[:, 0] + .012, k[:, 1]], 1), .055, np.array(STRAW) * 1.4, .013, bend=4.)          # trodden straw in patches
    write('market_edge', [m, d, solid('Edge', solids)], reach=1.5, cell=.08)
def fire():
    """the evening fire: a ring of stones that stays, and what is put out for the evening: burning logs, eight low seats, a kettle"""
    m, d = start(84); a = np.arange(9) * .698; [m.rock('stone', (math.sin(q) * .62, .04, math.cos(q) * .62), (.21, .15, .16), np.array(STONE) * .8, 0, 7, 4) for q in a]; m.slab('paint', (0, .03, 0), .56, .54, .04, (.07, .06, .055), 0, 10, .08); write('fire_ring', [m], reach=1., cell=.06)
    m, d = M('Seats_to70'), M('Logs_to70')
    for i in range(8):
        q = i * math.pi / 4 + .39
        with m.pen(math.sin(q) * 2.0, 0, math.cos(q) * 2.0, q):
            if i % 3 == 0: m.beam('wood', (-.42, .18, 0), (.42, .18, 0), .36, W * 2.2, sides=8)
            else: r = .24; m.lathe('cloth', [(r * .95, 0), (r, .05), (r * .72, .17), (r * .98, .32), (r, .34), (r * .9, .36), (0, .35)], ((.44, .34, .15), (.46, .12, .07), (.12, .24, .28))[i % 3], 10, False)
    for i in range(6): q = i * 1.05; d.beam('wood', (math.sin(q) * .44, .05, math.cos(q) * .44), (math.sin(q) * .06, .38, math.cos(q) * .06), .11, W * (1.1 + .3 * (i % 2)), sides=6)
    write('fire_seats', [m, d], reach=1., cell=.06)
def tea_awning():
    """the tables outside the tea shop: a striped cloth over a long table and two benches, three woven stools in the sun. The lane is at +z"""
    m, d = start(85); w, dp = 4.4, 2.8; posts(m, w, dp, 2.6, 2.2); awning(m, w, dp, 2.6, 2.2, [RED, CREAM], sag=.18); ground_mat(d, 3.5, 2.3, .05, (.36, .27, .13))
    table(m, 3.0, .6, .64, .05); table(m, 3.0, .3, .42, .9); table(m, 3.0, .3, .42, -.8); [m.beam('wood', (-1.35, .2, z), (1.35, .2, z), .05, W * 2, sides=5) for z in (.9, -.8)]
    kettle(d, .15, .64, .0, 1.25); [cup(d, x, .64, z) for x, z in ((-1.2, .22), (-.75, -.12), (-.35, .2), (.55, .22), (.95, -.1), (1.25, .2))]
    with d.pen(-.05, .64, .2): d.lathe('brass', [(0, 0), (.15, .004), (.17, .03), (.155, .03), (.14, .012), (0, .012)], BRASS, 12, False); [d.beam('paint', (math.sin(q) * .07, .02, math.cos(q) * .07), (math.sin(q) * .07, .05, math.cos(q) * .07), .075, vary((.55, .30, .08), 1, .1)[0], sides=6) for q in (0, 1.6, 3.1, 4.7)]        # sel and biscuits
    for x, z, k in ((3.0, .75, 1), (3.35, -.35, 2), (-3.0, .3, 1)):
        with m.pen(x, 0, z): r = .23; m.lathe('cloth', [(r * .95, 0), (r, .05), (r * .72, .17), (r * .98, .32), (r, .34), (r * .9, .36), (0, .35)], ((.44, .34, .15), (.46, .12, .07), (.12, .24, .28))[k], 10, False)
    d.litter(np.stack([G.normal(0, 1.9, 130), 0 * G.random(130) + .012, G.normal(.1, 1.2, 130)], 1), .045, np.array(STRAW) * 1.3)
    done('tea_awning', m, d, P4(w, dp) + [((-3.4, -.5, -1.6), (3.6, 0, 1.6)), ((-1.5, 0, -.25), (1.5, .64, .35)), ((-1.5, 0, .75), (1.5, .42, 1.05)), ((-1.5, 0, -.95), (1.5, .42, -.65))])
MARKET = dict(stall_sell=sell, stall_seeds=seeds, stall_animals=animals, stall_greens=greens, stall_cloth=cloths, stall_pots=potters, stall_fruit=fruit, stall_snacks=snacks, market_extras=extras, stall_frame=frame, stall_cover=cover, market_middle=middle, market_edge=edge, fire_ring=fire, tea_awning=tea_awning)
