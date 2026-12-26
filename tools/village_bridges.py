"""The four bridges, built between the end points in data/world.json. Origin at the first end, +x runs to the second."""
from village_kit import *
from village_homes import W
import json
ROOT = os.path.join(os.path.dirname(__file__), '..'); HEIGHT = None; WORLD = json.load(open(os.path.join(ROOT, 'data', 'world.json'))); RISE = WORLD['rise']
def start(seed): import village_kit as kit; kit.G = globals()['G'] = np.random.default_rng(seed)
def line(name):
    """length, height difference of the ends, and the ground below as a function of x (all from the first end)"""
    global HEIGHT
    if HEIGHT is None: HEIGHT = np.fromfile(os.path.join(ROOT, 'art', 'ground', 'height.bin'), np.float32).reshape(2048, 2048)
    a, b = (np.array(p) for p in WORLD['bridges'][name]); d = b - a; L = math.hypot(d[0], d[2]); u = np.array([d[0], d[2]]) / L
    def ground(x, z=0.):
        p = np.array([a[0], a[2]]) + u * x + np.array([-u[1], u[0]]) * z + 1024; i = np.clip(p.astype(int), 0, 2046); f = p - i; h = HEIGHT[i[1]:i[1] + 2, i[0]:i[0] + 2]
        return float((h[0, 0] * (1 - f[0]) + h[0, 1] * f[0]) * (1 - f[1]) + (h[1, 0] * (1 - f[0]) + h[1, 1] * f[0]) * f[1]) - a[1]
    return L, d[1], ground
def way(L, dy, ground, hump, ramp=3.5):
    """height of the walking surface: rises softly from the road at both ends"""
    ends = {-ramp: min(ground(-ramp, z) for z in (-1.5, 0, 1.5)) - .12, L + ramp: min(ground(L + ramp, z) for z in (-1.5, 0, 1.5)) - .12}
    def y(x):
        x = min(max(x, -ramp), L + ramp); t = min(max(x / L, 0), 1); on = dy * t + .10 + hump * math.sin(t * math.pi)
        if x < 0: k = (x + ramp) / ramp; return ends[-ramp] * (1 - k) + on * k
        if x > L: k = (L + ramp - x) / ramp; return ends[L + ramp] * (1 - k) + on * k
        return on
    return y
def walk(y, x0, x1, w, wall=1.1, step=1., wallw=.12, wall0=None, wall1=None):
    """collision: a smooth surface and something at both sides that stops you"""
    X = np.linspace(x0, x1, int((x1 - x0) / step) + 1); q, b = [], []
    for a, c in zip(X[:-1], X[1:]):
        q.append([[a, y(a), w / 2], [c, y(c), w / 2], [c, y(c), -w / 2], [a, y(a), -w / 2]])
        if (wall0 is None or a >= wall0 - .01) and (wall1 is None or c <= wall1 + .01): b += [((a, min(y(a), y(c)) - .3, s * w / 2 - wallw * (s < 0)), (c, max(y(a), y(c)) + wall, s * w / 2 + wallw * (s > 0))) for s in (-1, 1)]
    return solid('Walk', b, q)
def planks(m, y, x0, x1, w, step=.32, c=W * 2.6):
    for x in np.arange(x0, x1 - step * .5, step):
        a, b = x + .018, min(x + step - .012, x1); o = G.normal(0, .035, 2); t = G.normal(0, .008); k = vary(c, 1, .16)[0]; p = lambda q, z, h: [q, y(q) + h + t * (1 if z > 0 else -1), z]
        z0, z1 = -w / 2 + o[0], w / 2 + o[1]; m.quads('wood', [[p(a, z1, 0), p(b, z1, 0), p(b, z0, 0), p(a, z0, 0)]], k); m.quads('wood', [[p(a, z0, 0), p(b, z0, 0), p(b, z0, -.07), p(a, z0, -.07)], [p(b, z1, 0), p(a, z1, 0), p(a, z1, -.07), p(b, z1, -.07)], [p(a, z0, -.07), p(b, z0, -.07), p(b, z1, -.07), p(a, z1, -.07)]], k * .6)
def block(m, lo, hi, c=STONE, size=.6, moss=True):
    """a stone pier or tower with big stones on all four sides"""
    lo, hi = np.array(lo, float), np.array(hi, float); m.box('stone', lo, hi, np.array(c) * .6, 9., 'D'); (w, h, d) = hi - lo
    for x, z, yaw, L in ((lo[0], hi[2], 0, w), (hi[0], hi[2], math.pi / 2, d), (hi[0], lo[2], math.pi, w), (lo[0], lo[2], -math.pi / 2, d)):
        with m.pen(x, lo[1], z, yaw): m.stones(L, h, c, size=size)

def mouths(m, f, g, L, line_, stone=True):
    """at both ends something low that opens towards the road, so whoever comes along it is led onto the deck and not past it down the bank. line_: metres before the deck, metres beside its middle. Gives what stops you."""
    stops = []
    for x0, s in ((0, -1), (L, 1)):
        for z in (-1, 1):
            P = [np.array([x0 + s * a, z * b]) for a, b in line_]
            for n, (a, b) in enumerate(zip(P[:-1], P[1:])):
                ga, gb = g(*a), g(*b); d = b - a; l = math.hypot(*d); u = np.array([-d[1], d[0]]) / l * .19; lo = min(ga, gb) - .5; hi = (ga + gb) / 2 + (.72 if stone else .95)
                if stone:
                    with m.pen(a[0], lo, a[1], math.atan2(-d[1], d[0])): block(m, (0, 0, -.19), (l, hi - lo, .19), size=.42)
                else:
                    for h, t in ((.5, .15), (.98, .2)): m.beam('wood', (a[0], ga + h, a[1]), (b[0], gb + h, b[1]), t, W * 2.2)
                    for p, q in ([(a, ga)] if n else []) + [(b, gb)]: m.beam('wood', (p[0], q - .5, p[1]), (p[0], q + 1.2, p[1]), .24, W * 2.2, w2=.9)
                f.quads('paint', [[[a[0], lo + .5, a[1]], [b[0], lo + .5, b[1]], [b[0], hi, b[1]], [a[0], hi, a[1]]]], STONE if stone else W * 2., both=True)
                c = [a - u, b - u, b + u, a + u]; stops += [[[p[0], lo, p[1]], [q[0], lo, q[1]], [q[0], hi + .3, q[1]], [p[0], hi + .3, p[1]]] for p, q in zip(c, c[1:] + c[:1])]
    return stops
def hanging():
    """the long footbridge below the chautari: planks on two sagging cables, prayer flags all the way"""
    start(201); L, dy, g = line('bridge'); W_ = 1.7; sag = -RISE['bridge']; y0 = way(L, dy, g, 0., 3.); y = lambda x: y0(x) - (sag * 4 * (x / L) * (1 - x / L) if 0 < x < L else 0); m, n, f = M('Bridge_to160'), M('Detail_to60_noshadow'), M('Far_from160_noshadow'); T = 4.1
    planks(m, y, -.2, L + .2, W_ - .2, .34); X = np.arange(0, L + .1, L / 24); top = lambda x: dy * x / L + T - (T - .75 + sag) * 4 * (x / L) * (1 - x / L)
    for s in (-1, 1):
        z = s * W_ / 2; zt = s * (W_ / 2 + .12)
        for a, b in zip(X[:-1], X[1:]):
            m.beam('metal', (a, y(a) - .1, z), (b, y(b) - .1, z), .09, IRON, sides=5, caps=False); m.beam('cloth', (a, y(a) + 1.02, z), (b, y(b) + 1.02, z), .06, (.36, .27, .14), sides=5, caps=False); m.beam('metal', (a, top(a), zt), (b, top(b), zt), .085, IRON, sides=5, caps=False)
            n.beam('cloth', (a, y(a) + .52, z), (b, y(b) + .52, z), .035, (.36, .27, .14), sides=3, caps=False); c = (a + b) / 2; n.beam('cloth', (a, y(a), z), (c, y(c) + 1.02, z), .022, (.34, .25, .13), sides=3, caps=False); n.beam('cloth', (c, y(c) + 1.02, z), (b, y(b), z), .022, (.34, .25, .13), sides=3, caps=False)
        for a in X[1:-1]: m.beam('metal', (a, y(a) - .1, z), (a, top(a), zt), .035, IRON, sides=3, caps=False)
        for a, b in zip(X[:-1:3], X[3::3]): m.quads('flag', *_flags(lambda x: top(x), a, b, zt))
        f.quads('paint', [[[a, y(a) - .1, z], [b, y(b) - .1, z], [b, y(b) + .06, z], [a, y(a) + .06, z]] for a, b in zip(X[:-1:4], X[4::4])], W * 2., both=True); f.beam('paint', (0, y(0), 0), (0, y(0), .1), .1, W)
    for a in X[1:-1:2]: m.beam('wood', (a, y(a) - .16, -W_ / 2 - .2), (a, y(a) - .16, W_ / 2 + .2), .1, W * 1.6)
    for x, s in ((-.55, -1), (L + .55, 1)):                                    # stone towers with a small roof, and the cables going into the ground behind them
        e = dy * (x > 1)
        for z in (-1, 1):
            q = z * (W_ / 2 + .34); block(m, (x - .42, e - 2.5, q - .34), (x + .42, e + T - .3, q + .34)); f.box('paint', (x - .42, e - 2.5, q - .34), (x + .42, e + T, q + .34), STONE, skip='D'); m.beam('metal', (x, e + T, z * (W_ / 2 + .12)), (x + s * 5.5, g(x + s * 5.5) - .2, z * (W_ / 2 + 1.1)), .085, IRON, sides=5, caps=False); m.box('stone', (x - .5, e + T - .34, q - .42), (x + .5, e + T - .16, q + .42), np.array(STONE) * 1.15, skip='')
        block(m, (min(x - s * .9, x + s * .4), e - 3., -W_ / 2 - .75), (max(x - s * .9, x + s * .4), y(0 if e == 0 else L) - .04, W_ / 2 + .75)); h = e + T + .1
        for k in (1, -1): A, B, C, D = [x - .95 * k, h - .12, k * 1.95], [x + .95 * k, h - .12, k * 1.95], [x - .95 * k, h + .75, 0], [x + .95 * k, h + .75, 0]; m.tiles('slate', A, B, C, D, SLATE, moss=.25, sag=.03); f.quads('paint', [[A, B, D, C]], SLATE)
        for q in (-.7, .7): m.beam('wood', (x + q * .5, h - .16, -1.7), (x + q * .5, h - .16, 1.7), .16, W * 1.8)
        m.foot((x - .9, g(x), 1.62), (x + .9, g(x), 1.62), 4); m.foot((x + .9, g(x), -1.62), (x - .9, g(x), -1.62), 4)
    guide = mouths(m, f, g, L, [(.9, 1.2), (2.1, 1.35), (3.4, 1.45), (4.8, 1.5), (6.2, 1.55), (7.5, 2.3), (8.7, 3.3), (9.8, 4.5)])          # inside the posts of the cables: a bicycle hung on them
    with m.pen(0, 0, 0): [m.slab('stone', (x, y(x) + .03, G.normal(0, .1)), .5, .62, .5, vary(STONE, 1, .1)[0]) for x in (-2.6, -1.8, -1., L + 1., L + 1.8, L + 2.6)]
    write('bridge_hanging', [m, n, f, walk(y, -3., L + 3., W_, 1.05, wall0=0, wall1=L), solid('Towers', [((x - .45, -3, q * (W_ / 2 + .34) - .34), (x + .45, dy + T, q * (W_ / 2 + .34) + .34)) for x in (-.55, L + .55) for q in (-1, 1)], guide)], ground=None, reach=2., cell=.2, crooked=0)
def _flags(top, a, b, z, size=.34, gap=.44):
    x = np.arange(a + .2, b - .1, gap); t = np.array([top(q) for q in x]); u = np.array([size / 2, 0, 0]); P = np.stack([x, t, 0 * x + z], 1); i = (x / gap).astype(int)
    return np.stack([P - u - [0, size * 1.1, 0], P + u - [0, size * 1.1, 0], P + u, P - u], 1), np.array(FLAGS)[i % 5] * G.uniform(.85, 1.15, (len(x), 1))

def timber(name, seed, piers, cantilever=False):
    """a road bridge of big logs. cantilever: the old mountain way, logs stacked out from both banks"""
    start(seed); L, dy, g = line(name); hump = RISE[name]; w = 4.2; y = way(L, dy, g, hump); m, n, f = M('Bridge_to200'), M('Detail_to60_noshadow'), M('Far_from200_noshadow'); planks(m, y, -3.5, L + 3.5, w, .42); X = np.linspace(0, L, max(6, round(L / 3.2)) + 1); log = np.array((.17, .10, .055))
    for z in (-1.7, -.6, .6, 1.7): [m.beam('wood', (a, y(a) - .28, z), (b + .1, y(b) - .28, z), .36, vary(log, 1, .1)[0], sides=7, smooth=True) for a, b in zip(X[:-1], X[1:])]
    for s in (-1, 1):
        z = s * (w / 2 - .02)
        for a, b in zip(X[:-1], X[1:]):
            m.beam('wood', (a, y(a) + .5, z), (b, y(b) + .5, z), .15, W * 2.1); m.beam('wood', (a, y(a) + 1., z), (b, y(b) + 1., z), .2, W * 2.4); n.beam('wood', (a, y(a) + .1, z), (b, y(b) + .95, z), .1, W * 1.7) if not cantilever else n.quads('flag', *_flags(lambda q: y(q) + .96, a, b, z + s * .09, .26, .36))
            f.quads('paint', [[[a, y(a) - .4, z], [b, y(b) - .4, z], [b, y(b) + .02, z], [a, y(a) + .02, z]], [[a, y(a) + .9, z], [b, y(b) + .9, z], [b, y(b) + 1.1, z], [a, y(a) + 1.1, z]]], W * 2., both=True)
        for a in X: m.beam('wood', (a, y(a) - .5, z), (a, y(a) + 1.25, z), .26, W * 2.2, w2=.9); m.beam('wood', (a, y(a) + 1.25, z), (a, y(a) + 1.38, z), .32, W * 1.6, w2=.5)
    f.quads('paint', [[[a, y(a), w / 2], [b, y(b), w / 2], [b, y(b), -w / 2], [a, y(a), -w / 2]] for a, b in zip(X[:-1], X[1:])], W * 2.4)
    low = min(g(x) for x in np.linspace(0, L, 40)) - 1.2
    for x in piers:
        x *= L; h = y(x) - .62; k = 0
        block(m, (x - .75, low, -2.0), (x + .75, h - .5, 2.0), size=.7); m.box('stone', (x - .9, h - .52, -2.2), (x + .9, h - .3, 2.2), np.array(STONE) * 1.2); f.box('paint', (x - .75, low, -2.), (x + .75, h, 2.), STONE, skip='UD'); m.box('wood', (x - .25, h - .3, -2.3), (x + .25, h + .12, 2.3), log); [m.beam('wood', (x + s * .3, h - .3, z), (x + s * 2.3, y(x + s * 2.3) - .45, z), .24, log) for s in (-1, 1) for z in (-1.7, 1.7)]
        for s in (-1, 1): m.tris('stone', [[[x - .75, low, s * 2.], [x + .75, low, s * 2.], [x, h - .7, s * 2.]][::s], [[x - .75, low, s * 2.], [x, low, s * 3.1], [x, h - 1., s * 2.]][::-s], [[x, low, s * 3.1], [x + .75, low, s * 2.], [x, h - 1., s * 2.]][::-s]], np.array(STONE) * .8)
    for x0, s in ((0, 1), (L, -1)):                                           # the banks: stone, with logs reaching out in steps
        e = y(x0); lo = min(g(x0 + s * 2.4), g(x0)) - 1.5; block(m, (min(x0 - s * 1.1, x0 + s * 1.7), lo, -2.45), (max(x0 - s * 1.1, x0 + s * 1.7), e - .5, 2.45), size=.7); f.box('paint', (min(x0 - s * 1.1, x0 + s * 1.7), lo, -2.4), (max(x0 - s * 1.1, x0 + s * 1.7), e - .4, 2.4), STONE, skip='D')
        if cantilever:
            for i in range(4):
                r = (3.1, 4.5, 6., 7.6)[i]; b = e - 2.0 + i * .42
                for z in (-1.75, -.9, 0, .9, 1.75): m.beam('wood', (x0, b - .1, z), (x0 + s * r, b + .02 * r, z), .30, vary(log, 1, .12)[0], sides=7, smooth=True)
                m.beam('wood', (x0 + s * (r - .35), b + .2, -2.2), (x0 + s * (r - .35), b + .2, 2.2), .2, log * .8, sides=6)
        for z in (-1, 1): m.foot((x0 - 1.4, g(x0, z * 2.7), z * 2.7), (x0 + 1.4, g(x0, z * 2.7), z * 2.7), 4)
    guide = mouths(m, f, g, L, [(.1, 2.1), (2.6, 2.75), (5.2, 3.7), (7.6, 5.), (9.6, 6.6)], stone=False)
    write('bridge_' + name.split('_')[0], [m, n, f, walk(y, -3.5, L + 3.5, w - .3, 1.2, wall0=0, wall1=L), solid('Mouths', (), guide)] + ([solid('Piers', [((x * L - .75, low, -2.3), (x * L + .75, y(x * L) - .6, 2.3)) for x in piers])] if piers else []), ground=None, reach=2., cell=.2)

def arches(name, seed, n_):
    """a high stone bridge on round arches"""
    start(seed); L, dy, g = line(name); hump = RISE[name]; w = 5.0; y = way(L, dy, g, hump); m, f = M('Bridge_to220'), M('Far_from220_noshadow'); low = min(g(x) for x in np.linspace(0, L, 60)) - 1.4; pw = 1.6; S = (L - 1.6 - pw * (n_ - 1)) / n_; C = [.8 + S / 2 + i * (S + pw) for i in range(n_)]; rise = [min(S / 2, y(c) - .95 - (g(c) + .3)) for c in C]; c0 = np.array((.36, .32, .27))
    def under(x):
        for c, r in zip(C, rise):
            if abs(x - c) < S / 2: return y(c) - .95 - r + r * math.sqrt(max(0, 1 - ((x - c) / (S / 2)) ** 2))
        return None
    cols = np.unique(np.concatenate([np.linspace(c - S / 2, c + S / 2, 15) for c in C] + [[-3.4, -2.2, -1.1, 0, L, L + 1.1, L + 2.2, L + 3.4]]))
    for a, b in zip(cols[:-1], cols[1:]):
        mid = (a + b) / 2; u = under(mid); ua, ub = (under(a + 1e-4), under(b - 1e-4)) if u is not None else (max(low, min(g(a), g(b)) - 1.), ) * 2; ta, tb = y(a) - .02, y(b) - .02; k = max(1, round((min(ta, tb) - max(ua, ub)) / .8))
        for s in (-1, 1):
            z = s * w / 2; Q = []; K = []
            for i in range(k):
                q = [[a, ua + (ta - ua) * i / k, z], [b, ub + (tb - ub) * i / k, z], [b, ub + (tb - ub) * (i + 1) / k, z], [a, ua + (ta - ua) * (i + 1) / k, z]]; Q.append(q if s > 0 else q[::-1]); K.append(vary(c0, 1, .13)[0] * (.8 + .3 * (i + 1) / k))
            m.quads('stone', Q, np.array(K)); fq = [[a, ua, z], [b, ub, z], [b, tb, z], [a, ta, z]]; f.quads('paint', [fq if s > 0 else fq[::-1]], c0)
        if u is not None: m.quads('stone', [[[a, ua, -w / 2], [b, ub, -w / 2], [b, ub, w / 2], [a, ua, w / 2]]], c0 * .7)
        m.quads('paving', [[[a, ta + .02, w / 2], [b, tb + .02, w / 2], [b, tb + .02, -w / 2], [a, ta + .02, -w / 2]]], vary((.33, .27, .21), 1, .06)[0]); f.quads('paint', [[[a, ta, w / 2], [b, tb, w / 2], [b, tb, -w / 2], [a, ta, -w / 2]]], (.33, .27, .21))
    for c, r in zip(C, rise):                                                 # arch stones, standing a little proud
        t = np.linspace(0, math.pi, 16); P = lambda q, k: np.array([c + math.cos(q) * (S / 2 + k), y(c) - .95 - r + math.sin(q) * (r + k)])
        for a, b in zip(t[:-1], t[1:]):
            for s in (-1, 1):
                z = s * (w / 2 + .09); o = [P(a + .012, 0), P(a + .012, .62), P(b - .012, .62), P(b - .012, 0)]; q = [[p[0], p[1], z] for p in o]; col = vary(c0 * 1.25, 1, .1)[0]; m.quads('stone', [q[::-1] if s > 0 else q], col) if False else m.quads('stone', [q if s > 0 else q[::-1]], col); e = [[p[0], p[1], s * w / 2] for p in o]; i, j = 1, 2; edge = [q[i], q[j], e[j], e[i]]; m.quads('stone', [edge[::-1] if s > 0 else edge], col * 1.1)
    for a, b in zip([0] + [c + S / 2 for c in C], [c - S / 2 for c in C] + [L]):                                                        # piers with a pointed foot against the water
        if a <= 0 or b >= L: continue
        for s in (-1, 1): h = y(a) - 3.; z = s * w / 2; tip = [(a + b) / 2, low, s * (w / 2 + 1.5)]; tt = [(a + b) / 2, h, z]; q = [[a, low, z], tip, tt, [a, h - 1.2, z]], [tip, [b, low, z], [b, h - 1.2, z], tt]; m.quads('stone', [k if s > 0 else k[::-1] for k in q], c0 * .95)
        m.quads('stone', [[[a, low, -w / 2], [a, low, w / 2], [a, y(a) - 3, w / 2], [a, y(a) - 3, -w / 2]], [[b, low, w / 2], [b, low, -w / 2], [b, y(b) - 3, -w / 2], [b, y(b) - 3, w / 2]]], c0 * .8)
    for s in (-1, 1):                                                         # parapet of single stones with a rounded top, and two small stone posts at each end
        x = -2.4
        while x < L + 2.4:
            b = min(x + G.uniform(.8, 1.5), L + 2.4); z = s * (w / 2 - .2); h = .82 + G.normal(0, .025); k = vary(c0 * 1.12, 1, .1)[0]
            with m.pen(x, y(x) - .06, z, 0, 0, math.atan2(y(b) - y(x), b - x)): m.box('stone', (.015, 0, -.24), (b - x - .015, h - .12, .24), k, skip='D'); m.box('stone', (.0, h - .12, -.29), (b - x, h, .29), k * 1.15)
            x = b
        for x in (-2.6, L + 2.6): z = s * (w / 2 - .2); block(m, (x - .36, y(x) - 1.2, z - .36), (x + .36, y(x) + 1.25, z + .36), c0, .5); m.quads('stone', [[[x - .44, y(x) + 1.25, z + .44], [x + .44, y(x) + 1.25, z + .44], [x, y(x) + 1.7, z], [x, y(x) + 1.7, z]], [[x + .44, y(x) + 1.25, z - .44], [x - .44, y(x) + 1.25, z - .44], [x, y(x) + 1.7, z], [x, y(x) + 1.7, z]], [[x + .44, y(x) + 1.25, z + .44], [x + .44, y(x) + 1.25, z - .44], [x, y(x) + 1.7, z], [x, y(x) + 1.7, z]], [[x - .44, y(x) + 1.25, z - .44], [x - .44, y(x) + 1.25, z + .44], [x, y(x) + 1.7, z], [x, y(x) + 1.7, z]]], c0 * 1.2); m.foot((x - .6, g(x, z), z + s * .5), (x + .6, g(x, z), z + s * .5), 3)
        f.box('paint', (-2.4, 0, s * (w / 2 - .2) - .25), (L + 2.4, .95, s * (w / 2 - .2) + .25), c0 * 1.1, skip='D') if hump < .3 else None
    for _ in range(26): x = G.uniform(.5, L - .5); s = G.choice((-1, 1)); m.clump((x, y(x) - G.uniform(.1, .9), s * (w / 2 + .05)), (G.uniform(.25, .6), G.uniform(.2, .5), .16), (.085, .15, .035), 7, 4, 6, .14)     # ferns and moss hang from the joints
    guide = mouths(m, f, g, L, [(2.8, 2.35), (4.6, 2.9), (6.4, 3.8), (8.1, 5.), (9.6, 6.6)])
    write('bridge_' + name.split('_')[0], [m, f, walk(y, -3.5, L + 3.5, w - .8, .9, wall0=-2.5, wall1=L + 2.5), solid('Mouths', (), guide), solid('Piers', [((a, low, -w / 2), (b, y(a) - 1, w / 2)) for a, b in zip([c + S / 2 for c in C[:-1]], [c - S / 2 for c in C[1:]])])], ground=None, reach=2.5, cell=.22)
BRIDGES = dict(bridge_hanging=hanging, bridge_small=lambda: timber('small_bridge', 203, (), True), bridge_south=lambda: timber('south_bridge', 204, (.33, .67)), bridge_north=lambda: arches('north_bridge', 205, 3))
