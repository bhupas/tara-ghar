"""The market below the tea shop: eight stalls that each sell something else. Customers stand at +z."""
from village_kit import *
from village_homes import W, firewood, pot, maize
from village_props import basket, heap
from village_places import stove, jar, cup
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
MARKET = dict(stall_sell=sell, stall_seeds=seeds, stall_animals=animals, stall_greens=greens, stall_cloth=cloths, stall_pots=potters, stall_fruit=fruit, stall_snacks=snacks, market_extras=extras)
