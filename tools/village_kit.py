"""Shapes shared by tools/village.py. y is up, +z is the front of a thing, metres. Colours are linear."""
import math, os, sys, numpy as np
from contextlib import contextmanager
sys.path.insert(0, os.path.dirname(__file__))
from glb import Node, save, ao_from
OUT = os.path.join(os.path.dirname(__file__), '..', 'art', 'models', 'village')
G = np.random.default_rng(7)
BRICK = (.27, .098, .06); STONE = (.27, .25, .22); WOOD = (.115, .06, .032); TILE = (.30, .115, .07); SLATE = (.17, .18, .20); BRASS = (.50, .30, .09); MOSS = (.10, .15, .035)
WHITE = (.68, .61, .50); OCHRE = (.60, .34, .13); CLAY = (.40, .14, .065); STRAW = (.42, .31, .12); BAMBOO = (.34, .28, .11); IRON = (.10, .10, .11); GREEN = (.085, .15, .035); GOLD = (.72, .42, .05); DARK = (.02, .017, .015)
FLAGS = [(.05, .15, .5), (.75, .75, .72), (.6, .05, .04), (.06, .32, .10), (.75, .5, .04)]      # blue, white, red, green, yellow: always in this order
FLOWERS = [(.80, .30, .02), (.80, .52, .04), (.62, .06, .14), (.70, .62, .60), (.34, .14, .46)]
LAND = None
def land(x, z):
    """height of the ground"""
    global LAND
    if LAND is None: LAND = np.fromfile(os.path.join(os.path.dirname(__file__), '..', 'art', 'ground', 'height.bin'), np.float32).reshape(2048, 2048)
    u, v = x + 1024, z + 1024; i, j = int(u), int(v); u -= i; v -= j; return float((LAND[j, i] * (1 - u) + LAND[j, i + 1] * u) * (1 - v) + (LAND[j + 1, i] * (1 - u) + LAND[j + 1, i + 1] * u) * v)
def vary(c, n, var=.12): return np.clip(np.array(c, np.float32) * (1 + G.normal(0, var, (n, 1))) * (1 + G.normal(0, var * .18, (n, 3))), .004, 1).astype(np.float32)
def stain(c, y0=0., h=.8, dirt=(.15, .115, .10), k=.35, top=5.):
    """painted, not photographed: warm and light at the top, cool and darker below, a little earth at the foot"""
    def f(p):
        t = np.clip((p[:, 1:2] - y0) / top, 0, 1); w = np.clip(1 - (p[:, 1:2] - y0) / h, 0, 1) ** 1.5 * k
        return np.array(c) * (np.array((.78, .79, .92)) * (1 - t) + np.array((1.14, 1.07, .96)) * t) * (1 - w) + np.array(dirt) * w
    return f
def crook(nodes, seed, lean=.018, wave=.055):
    """nothing in a real village is perfectly straight"""
    a = np.random.default_rng(seed).uniform(0, 6.28, 6); l = np.random.default_rng(seed + 1).normal(0, lean, 2)
    for n in nodes:
        if 'colonly' in n.name: continue
        for part in n.parts.values():
            for v, *_ in part:
                x, y, z = v[..., 0].copy(), v[..., 1].copy(), v[..., 2].copy(); k = np.clip(y / 2.5, 0, 1.6)
                v[..., 0] += l[0] * np.maximum(y, 0) + k * wave * np.sin(y * .9 + z * .5 + a[0]); v[..., 2] += l[1] * np.maximum(y, 0) + k * wave * np.sin(y * .8 + x * .55 + a[1]); v[..., 1] += k * wave * 1.1 * (np.sin(x * .62 + a[2]) + .6 * np.sin(z * .9 + a[3]))

class M(Node):
    """a named mesh you can draw into, with a movable pen"""
    def __init__(s, name): super().__init__(name); s.R, s.t = np.eye(3), np.zeros(3)
    @contextmanager
    def pen(s, x=0, y=0, z=0, yaw=0., pitch=0., roll=0., k=1.):
        old = s.R, s.t; c, d = math.cos(yaw), math.sin(yaw); e, f = math.cos(pitch), math.sin(pitch); g, h = math.cos(roll), math.sin(roll)
        R = np.array([[c, 0, d], [0, 1, 0], [-d, 0, c]]) @ np.array([[1, 0, 0], [0, e, -f], [0, f, e]]) @ np.array([[g, -h, 0], [h, g, 0], [0, 0, 1]]) * k
        s.t = s.t + s.R @ np.array([x, y, z], float); s.R = s.R @ R
        yield s
        s.R, s.t = old
    def tris(s, mat, v, c=(1, 1, 1), uv=None, n=None):
        v = np.asarray(v, float).reshape(-1, 3, 3)
        if callable(c): c = c(v.reshape(-1, 3)).reshape(-1, 3, 3)
        if n is not None: n = np.asarray(n, float) @ s.R.T; n = n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
        super().tris(mat, v @ s.R.T + s.t, c, uv, n)
    def quads(s, mat, q, c=(1, 1, 1), n=None, both=False):
        q = np.asarray(q, float).reshape(-1, 4, 3); i = [0, 1, 2, 0, 2, 3]
        if not callable(c): c = np.asarray(c, np.float32); c = c[:, i].reshape(-1, 3, 3) if c.ndim == 3 else np.repeat(c, 2, 0) if c.ndim == 2 else c
        s.tris(mat, q[:, i].reshape(-1, 3, 3), c, n=None if n is None else np.asarray(n).reshape(-1, 4, 3)[:, i].reshape(-1, 3, 3))
        if both: s.quads(mat, q[:, ::-1], c if callable(c) or c.ndim == 1 else c[::2] if c.ndim == 2 else (1, 1, 1), n)
    def face(s, mat, o, u, v, c, cell=9.):
        """a flat rectangle from corner o along u and v; its front is u x v. Split into cells so soft shadow has somewhere to live."""
        o, u, v = (np.array(a, float) for a in (o, u, v)); a, b = (max(1, math.ceil(np.linalg.norm(w) / cell - .05)) for w in (u, v))
        i, j = (k.ravel()[:, None] for k in np.meshgrid(np.arange(a), np.arange(b))); P = lambda i, j: o + u * i / a + v * j / b
        s.quads(mat, np.stack([P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)], 1), c)
    def box(s, mat, lo, hi, c, cell=9., skip=''):
        """skip: faces nobody sees, of L R D U B F"""
        x, y, z = lo; X, Y, Z = hi
        for k, o, u, v in (('L', (x, y, z), (0, 0, Z - z), (0, Y - y, 0)), ('R', (X, y, Z), (0, 0, z - Z), (0, Y - y, 0)), ('D', (x, y, z), (X - x, 0, 0), (0, 0, Z - z)),
                           ('U', (x, Y, Z), (X - x, 0, 0), (0, 0, z - Z)), ('B', (X, y, z), (x - X, 0, 0), (0, Y - y, 0)), ('F', (x, y, Z), (X - x, 0, 0), (0, Y - y, 0))):
            if k not in skip: s.face(mat, o, u, v, c, cell)
    def boxes(s, mat, lo, hi, c, skip=''):
        """many boxes at once; lo, hi (n,3), c one colour each"""
        lo, hi = np.asarray(lo, float).reshape(-1, 3), np.asarray(hi, float).reshape(-1, 3); k = np.array([[0, 0, 0], [1, 0, 0], [1, 1, 0], [0, 1, 0], [0, 0, 1], [1, 0, 1], [1, 1, 1], [0, 1, 1]], float)
        p = lo[:, None] + (hi - lo)[:, None] * k; f = [i for n, i in (('B', [1, 0, 3, 2]), ('F', [4, 5, 6, 7]), ('D', [0, 1, 5, 4]), ('U', [7, 6, 2, 3]), ('R', [5, 1, 2, 6]), ('L', [0, 4, 7, 3])) if n not in skip]
        c = np.asarray(c, np.float32); s.quads(mat, p[:, f].reshape(-1, 4, 3), np.repeat(c, len(f), 0) if c.ndim == 2 else c)
    def beam(s, mat, p, q, w, c, h=None, sides=4, w2=1., caps=True, smooth=False, ends=False):
        """ends: only the two ends, for a log in the middle of a stack. caps='end': only the far one, for a post in the ground"""
        p, q = np.array(p, float), np.array(q, float); d = q - p; d /= np.linalg.norm(d) + 1e-9; u = np.cross(d, [0, 1, 0] if abs(d[1]) < .95 else [0, 0, 1]); u /= np.linalg.norm(u); v = np.cross(u, d); h = h or w
        a = (np.arange(sides) + .5) * 2 * math.pi / sides; k = 1 / math.cos(math.pi / sides) if sides == 4 else 1.
        r = np.outer(np.cos(a), u) * w / 2 * k + np.outer(np.sin(a), v) * h / 2 * k; A, B, j = p + r, q + r * w2, np.roll(np.arange(sides), -1); m = r / np.linalg.norm(r, axis=1, keepdims=True)
        ends or s.quads(mat, np.stack([A[j], A, B, B[j]], 1), c, np.stack([m[j], m, m, m[j]], 1) if smooth else None)
        if caps: s.tris(mat, np.stack([np.broadcast_to(q, A.shape), B[j], B], 1), c)
        if caps is True: s.tris(mat, np.stack([np.broadcast_to(p, A.shape), A, A[j]], 1), c)
    def lathe(s, mat, prof, c, sides=12, smooth=True, yaw=0., shape=None):
        """turn a line of (radius, height), bottom to top; shape(angle) pulls the round out of shape, for a spout or the ribs of a pumpkin"""
        prof = np.array(prof, float); a = np.arange(sides + 1) * 2 * math.pi / sides + yaw; k = 1. if shape is None else shape(a); P = np.stack([np.outer(prof[:, 0], np.sin(a) * k), np.repeat(prof[:, 1:], sides + 1, 1), np.outer(prof[:, 0], np.cos(a) * k)], -1)
        g = np.gradient(prof, axis=0); n = np.stack([np.outer(g[:, 1], np.sin(a)), np.repeat(-g[:, :1], sides + 1, 1), np.outer(g[:, 1], np.cos(a))], -1); f = lambda X: np.stack([X[:-1, :-1], X[:-1, 1:], X[1:, 1:], X[1:, :-1]], 2).reshape(-1, 4, 3)
        s.quads(mat, f(P), c, f(n) if smooth else None)
    def ball(s, mat, p, r, c, sides=8, rings=5, smooth=True):
        r = np.broadcast_to(r, 3); t = np.linspace(-math.pi / 2, math.pi / 2, rings + 1)
        with s.pen(*p): s.R = s.R * r; s.lathe(mat, np.stack([np.cos(t), np.sin(t)], 1), c, sides, smooth)
    def slab(s, mat, p, rx, rz, h, c, yaw=0., sides=7, rough=.22):
        """a flat uneven stone; p is the middle of its top"""
        a = -np.arange(sides) * 2 * math.pi / sides + yaw + G.normal(0, .12, sides); r = 1 + G.uniform(-rough, rough * .6, sides); co, si = math.cos(yaw), math.sin(yaw); x, z = np.cos(a - yaw) * r * rx, np.sin(a - yaw) * r * rz
        T = np.stack([p[0] + x * co - z * si, p[1] + G.normal(0, .012, sides), p[2] + x * si + z * co], 1); B = (T - p) * [1.1, 1, 1.1] + p - np.array([0, h, 0]); j = np.roll(np.arange(sides), -1); c = np.array(c)
        s.tris(mat, np.stack([np.broadcast_to(np.array(p) + [0, .02, 0], T.shape), T, T[j]], 1), c); s.quads(mat, np.stack([T[j], T, B, B[j]], 1), c * .8)
    def rock(s, mat, p, r, c, moss=0., sides=8, rings=5):
        mat = 'paint' if mat == 'stone' else mat                            # the stone material shows a built wall
        a = np.arange(sides) * 2 * math.pi / sides; b = np.linspace(-math.pi / 2, math.pi / 2, rings + 1); g = np.stack([np.outer(np.cos(b), np.sin(a)), np.repeat(np.sin(b)[:, None], sides, 1), np.outer(np.cos(b), np.cos(a))], -1)
        g = g * (1 + .34 * (G.random((rings + 1, sides, 1)) - .5)); g[0] = g[0].mean(0); g[-1] = g[-1].mean(0); g = g * np.broadcast_to(r, 3) + np.array(p); h = np.roll(g, -1, 1); q = np.stack([g[:-1], h[:-1], h[1:], g[1:]], 2).reshape(-1, 4, 3)
        k = vary(c, len(q), .09); up = np.repeat(np.linspace(0, 1, rings), sides)[:, None] > 1 - moss; s.quads(mat, q, np.where(up, vary(MOSS, len(q), .2), k) if moss else k)
    def stones(s, L, H, c, mat='stone', size=.42, holes=(), full=1., d=.035, var=.13):
        """a wall of few, large, uneven stones, drawn on x 0..L, y 0..H; holes: x0, y0, x1, y1 stay free. full < 1 leaves plaster between"""
        y = 0.; Q, K = [], []
        while y < H - .08:
            h = min(H - y, size * G.uniform(.62, 1.0)); h = H - y if H - y - h < .12 else h; x = -G.uniform(0, size)
            while x < L:
                w = size * G.uniform(.9, 2.1); a, b = max(x, 0), min(x + w, L); x += w
                if b - a < .12 or G.random() > full or any(a < X and b > u and y < Y and y + h > v for u, v, X, Y in holes): continue
                g = .022; j = lambda: G.normal(0, .016); t = (y + h / 2) / 5; q = [[a + g + abs(j()), y + g + j(), d], [b - g - abs(j()), y + g + j(), d], [b - g - abs(j()), y + h - g + j(), d], [a + g + abs(j()), y + h - g + j(), d]]; e = [[p[0] * 1.0 + (.012 if i in (1, 2) else -.012), p[1] + (.012 if i > 1 else -.012), 0] for i, p in enumerate(q)]
                k = vary(c, 1, var)[0] * (np.array((.84, .84, .95)) * (1 - t) + np.array((1.12, 1.06, .97)) * t); Q += [q, [e[2], e[3], q[3], q[2]][::1]]; K += [k, k * 1.12]
            y += h
        Q and s.quads(mat, np.array(Q), np.array(K))
    def foot(s, a, b, n=7, flowers=True, ivy=0., tall=.42):
        """grass tufts, moss and small flowers along the line a-b where a wall meets the ground"""
        a, b = np.array(a, float), np.array(b, float); u = (b - a) / np.linalg.norm(b - a); o = np.array([-u[2], 0, u[0]])
        for i in range(n):
            if G.random() < .25: continue
            p = a + (b - a) * (i + G.uniform(.1, .9)) / n + o * G.uniform(-.04, .16); s.tuft(p, tall * G.uniform(.6, 1.25))
            if G.random() < .45: r = G.uniform(.10, .22); s.ball('leaf', p + o * .04 + [0, r * .35, 0], (r * 1.5, r, r * 1.2), (.095, .155, .035), 6, 3)
            if flowers and G.random() < .5: c = FLOWERS[G.integers(len(FLOWERS))]; [s.bloom(p + [G.normal(0, .13), tall * G.uniform(.55, 1.), G.normal(0, .1)], .055, c) for _ in range(3)]
    def tuft(s, p, h, c=(.12, .20, .045), n=6):
        a = np.arange(n) * 6.283 / n + G.random(); d = np.stack([np.cos(a), 0 * a, np.sin(a)], 1); w = np.stack([-np.sin(a), 0 * a, np.cos(a)], 1) * h * .13; p = np.array(p, float); m = p + d * h * .22 + np.outer(G.uniform(.45, .65, n), [0, h, 0]); t = p + d * h * G.uniform(.4, .6, (n, 1)) + np.outer(G.uniform(.75, 1.1, n), [0, h, 0]); c = vary(c, n, .1); up = np.broadcast_to([0., 1, 0], (n, 4, 3))
        s.quads('leaf', np.stack([p - w, p + w, m + w * .8, m - w * .8], 1), np.stack([c * .62, c * .62, c, c], 1), up); s.tris('leaf', np.stack([m - w * .8, m + w * .8, t], 1), np.stack([c, c, c * 1.35], 1), n=up[:, :3])
    def bloom(s, p, r, c): a = np.arange(5) * 1.2566 + G.random(); q = np.array(p) + np.stack([np.cos(a) * r, G.normal(0, .3, 5) * r + r * .3, np.sin(a) * r], 1); j = np.roll(np.arange(5), -1); s.tris('leaf', np.stack([np.broadcast_to(p, (5, 3)), q[j], q], 1), c, n=np.broadcast_to([0., 1, 0], (5, 3, 3)))
    def clump(s, p, r, c, sides=9, rings=6, fringe=26, leaf=.2, flat=.82):
        """one clean ball of leaves with a ragged edge: light and warm on top, cool below"""
        p = np.array(p, float); r = np.broadcast_to(np.array(r, float) * [1, flat, 1] if np.ndim(r) == 0 else r, 3); a = np.arange(sides + 1) * 2 * math.pi / sides + G.random(); b = np.linspace(-math.pi / 2, math.pi / 2, rings + 1); D = np.stack([np.outer(np.cos(b), np.sin(a)), np.repeat(np.sin(b)[:, None], sides + 1, 1), np.outer(np.cos(b), np.cos(a))], -1); k = 1 + G.uniform(-.13, .13, (rings + 1, sides + 1, 1)); k[:, -1] = k[:, 0]; k[0], k[-1] = 1, 1; P = p + D * k * r
        tone = lambda y: np.array(c) * (np.array((.62, .74, .86)) * (1 - y) + np.array((1.30, 1.18, .85)) * y); f = lambda X: np.stack([X[:-1, :-1], X[:-1, 1:], X[1:, 1:], X[1:, :-1]], 2).reshape(-1, 4, 3); s.quads('leaf', f(P), f(tone(np.clip(D[..., 1:2] * .5 + .5, 0, 1))), f(D * .8 + [0, .25, 0]))
        d = G.normal(size=(fringe, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); fringe and s.leaves(p + d * r * G.uniform(.92, 1.08, (fringe, 1)), leaf, np.clip(tone(d[:, 1:] [:, :1] * .5 + .55), 0, 1).astype(np.float32), n=d + [0, .4, 0], slim=.6)
    def leaves(s, p, size, c, var=.25, n=None, mat='leaf', slim=.45):
        """loose diamond leaves around the points p; the leaf material shows both sides"""
        p = np.asarray(p, float); k = len(p); a = G.normal(size=(k, 3)); a /= np.linalg.norm(a, axis=1, keepdims=True); b = np.cross(a, G.normal(size=(k, 3))); b /= np.linalg.norm(b, axis=1, keepdims=True)
        w = (size * G.uniform(.6, 1.3, k))[:, None]; q = np.stack([p - a * w, p + b * w * slim, p + a * w, p - b * w * slim], 1)
        s.quads(mat, q, vary(c, k, var) if np.ndim(c) == 1 else c, None if n is None else np.repeat(np.asarray(n)[:, None], 4, 1))
    def litter(s, p, size, c):
        """fallen leaves, lying flat"""
        p = np.asarray(p, float); k = len(p); a = G.random(k) * 6.283; d, e = np.stack([np.cos(a), 0 * a + .1, np.sin(a)], 1) * size, np.stack([np.sin(a), 0 * a, -np.cos(a)], 1) * size * .5; s.quads('leaf', np.stack([p - d, p + e, p + d, p - e], 1), vary(c, k, .2), np.broadcast_to([0., 1, 0], (k, 4, 3)))
    def blades(s, p, h, c, w=.022, mat='leaf', bend=.3):
        """grass, reeds, straw"""
        p = np.asarray(p, float); k = len(p); a = G.random(k) * 6.283; H = h * G.uniform(.5, 1.4, k); b = np.stack([np.cos(a), 0 * a, np.sin(a)], 1) * w; l = np.stack([G.normal(0, bend, k) * H, H, G.normal(0, bend, k) * H], 1); m = p + l * [.35, .6, .35]; c = vary(c, k, .2); up = np.broadcast_to([0., 1, 0], (k, 3, 3))
        s.quads(mat, np.stack([p - b, p + b, m + b * .7, m - b * .7], 1), c * .75, np.broadcast_to([0., 1, 0], (k, 4, 3))); s.tris(mat, np.stack([m - b * .7, m + b * .7, p + l], 1), c * 1.15, n=up)
    def tiles(s, mat, e0, e1, r0, r1, c, tw=.6, tl=.8, under=WOOD, var=.13, missing=0., moss=0., sag=.12):
        """a roof slope of single overlapping tiles, from the eave e0-e1 up to the ridge r0-r1; seen from outside e0 is left"""
        e0, e1, r0, r1 = (np.array(v, float) for v in (e0, e1, r0, r1)); L = np.linalg.norm((r0 + r1 - e0 - e1) / 2); W = np.linalg.norm(e1 - e0); nv = max(2, round(L / (tl * .62))); nu = max(2, round(W / tw)); n = np.cross(e1 - e0, r0 - e0); n /= np.linalg.norm(n)
        U, V = (k.ravel() for k in np.meshgrid(np.arange(nu), np.arange(nv))); off = (V % 2) * .5; u0, u1 = np.clip(U - off, 0, nu) / nu, np.clip(U + 1 - off, 0, nu) / nu; u1 = np.where((U == nu - 1), 1, u1); v0, v1 = V / nv, np.minimum((V + 1.6) / nv, 1.); ok = (u1 - u0 > .02) & (G.random(len(U)) >= missing); u0, u1, v0, v1 = u0[ok], u1[ok], v0[ok], v1[ok]; k = len(u0)
        P = lambda u, v, up: ((e0 + np.outer(u, e1 - e0)) * (1 - v)[:, None] + (r0 + np.outer(u, r1 - r0)) * v[:, None]) + n * np.asarray(up)[:, None] - np.array([0, sag, 0]) * (np.sin(u * math.pi) * (.3 + .7 * v))[:, None]
        q = np.linspace(0, 1, 9); lo, hi = P(q, 0 * q, 0 * q - .05), P(q, 0 * q + 1, 0 * q - .05); s.quads(mat if under is None else 'wood', np.stack([lo[1:], lo[:-1], hi[:-1], hi[1:]], 1), np.array(under or c) * .8)
        g = .012 * tw / .36 / (W / nu) / nu * (W / nu); j = .085 + G.normal(0, .016, k); t = G.normal(0, .028, k); A, B, C, D = P(u0 + g, v0 + t / L, j), P(u1 - g, v0 - t / L, j), P(u1 - g, v1, .015 + 0 * j), P(u0 + g, v1, .015 + 0 * j); K = vary(c, k, var)
        if moss: w = (np.sin(u0 * W * 1.1 + v0 * 5) * np.sin(v0 * L * 1.7 + u0 * 3) > 1 - moss * 1.6)[:, None]; K = np.where(w, K * .5 + np.array(MOSS) * .6, K).astype(np.float32)
        s.quads(mat, np.stack([A, B, C, D], 1), K); s.quads(mat, np.stack([A - n * .085, B - n * .085, B, A], 1), K * .62)
    def rope(s, mat, p, q, sag, w, c, n=8, sides=3):
        t = np.linspace(0, 1, n + 1)[:, None]; P = np.array(p, float) * (1 - t) + np.array(q, float) * t - np.array([0, sag * 4, 0]) * t * (1 - t)
        for a, b in zip(P[:-1], P[1:]): s.beam(mat, a, b, w, c, sides=sides, caps=False)
        return P
    def flags(s, p, q, sag, size=.42, gap=.5, start=0):
        """a string of prayer flags"""
        L = np.linalg.norm(np.array(q, float) - p); s.rope('cloth', p, q, sag, .02, (.5, .45, .36), max(4, int(L / 1.6))); t = np.arange(gap, L - gap, gap) / L; P = np.array(p, float) + np.outer(t, np.array(q, float) - p) - np.outer(t * (1 - t) * 4 * sag, [0, 1, 0]); u = (np.array(q, float) - p) / L * size * .5
        s.quads('flag', np.stack([P - u - [0, size * 1.1, 0], P + u - [0, size * 1.1, 0], P + u, P - u], 1), np.array([FLAGS[(i + start) % 5] for i in range(len(P))]) * G.uniform(.8, 1.15, (len(P), 1)))

def solid(name, boxes=(), ramps=()):
    """collision only. boxes: lo, hi. ramps: four corners of a walkable quad, front up."""
    m = M(name + '-colonly')
    for lo, hi in boxes: m.box('paint', lo, hi, (1, 1, 1))
    for q in ramps: m.quads('paint', [q], (1, 1, 1)); m.quads('paint', [q[::-1]], (1, 1, 1))
    return m
def write(name, nodes, ground=0., reach=5., cell=.12, ao=True, crooked=0):
    """nodes whose name ends in _to80 vanish beyond 80 m, _from80 appear there (tools/village_import.gd)"""
    nodes = [n for n in nodes if n.parts]; crooked and crook(nodes, crooked)
    for n in nodes:                                                         # the triangles of no size at the poles of every ball
        for ps in n.parts.values(): ps[:] = [tuple(None if a is None else a[ok] for a in p) for p in ps for ok in [np.linalg.norm(np.cross(p[0][:, 1] - p[0][:, 0], p[0][:, 2] - p[0][:, 0]), axis=1) > 1e-7]]
    seen = [n for n in nodes if 'colonly' not in n.name and '_from' not in n.name]; f = None
    if ao and seen:
        g = Node('ground'); p = np.concatenate([n.all(m)[0].reshape(-1, 3) for n in seen for m in n.parts]); a, b = p.min(0) - .6, p.max(0) + .6
        g.quads('paint', [[[a[0], ground, b[2]], [b[0], ground, b[2]], [b[0], ground, a[2]], [a[0], ground, a[2]]]])
        bake = ao_from(seen + ([g] if ground is not None else []), cell, reach, 64); ups = {}
        f = lambda p, n: np.clip(bake(p, n) * 1.15, 0, 1)
    save(os.path.join(OUT, name + '.glb'), nodes, f); imp = os.path.join(OUT, name + '.glb.import')
    if not os.path.exists(imp): open(imp, 'w').write('[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[params]\n\nimport_script/path="res://tools/village_import.gd"\n')
    t = {n.name: sum(len(p[0]) for q in n.parts.values() for p in q) for n in nodes}; print(f'{name:18}', ' '.join(f'{k}:{v}' for k, v in t.items()), flush=True)
