"""Shapes and baked light for the house. Everything is written in plan axes: x east, y NORTH, z up (metres, from the
house's south-west corner) and turned into Godot axes when it goes into a model."""
import contextlib, math, os, sys
import numpy as np
from numba import njit, prange
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import glb

G = np.random.default_rng(7)
V = lambda *a: np.array(a, float)
BRICK = V(.27, .098, .06); STONE = V(.27, .25, .22); WOOD = V(.115, .06, .032); HONEY = V(.25, .135, .06); OLD = V(.17, .13, .095)
TILE = V(.30, .115, .07); PLASTER = V(.62, .52, .38); OCHRE = V(.36, .125, .055); MOSS = V(.10, .15, .035); LEAF = V(.07, .12, .03)
BRASS = V(.72, .46, .16); COPPER = V(.70, .30, .16); TEAL = V(.03, .27, .25); IRON = V(.05, .05, .055); CREAM = V(.66, .57, .43)
SHEET = V(.50, .46, .39); RED = V(.42, .05, .035); GOLD = V(.85, .32, .02); PAPER = V(.62, .52, .34)

def turn(p):
    """plan axes to Godot axes"""
    p = np.asarray(p, float); return np.stack([p[..., 0], p[..., 2], -p[..., 1]], -1)

def noise(p, seed=0):
    p = np.asarray(p, float) + seed * 17.31; i = np.floor(p); f = p - i; f = f * f * (3 - 2 * f); s = 0.
    for k in range(8):
        o = np.array([k & 1, k >> 1 & 1, k >> 2]); t = np.sin((i + o) @ V(127.1, 311.7, 74.7)) * 43758.5453
        s = s + (t - np.floor(t)) * np.prod(np.where(o, f, 1 - f), -1)
    return s
@contextlib.contextmanager
def aside(seed):
    """Random numbers of its own: what is made in here does not change anything that comes after it."""
    old = G.bit_generator.state; G.bit_generator.state = np.random.default_rng(seed).bit_generator.state; yield; G.bit_generator.state = old
def fbm(p, o=4, seed=0): return sum(noise(np.asarray(p) * 2 ** k, seed + k) * .5 ** (k + 1) for k in range(o)) / (1 - .5 ** o)
def tint(c, amount=.5, scale=1., seed=0):
    """A colour that wanders softly over a surface."""
    return lambda p: np.clip(np.asarray(c) * (1 + amount * 2 * (fbm(p * scale, 4, seed) - .5))[:, None], 0, 1)
def vary(c, n, v=.12): return np.clip(np.asarray(c) * (1 + G.normal(0, v, (n, 1))) * (1 + G.normal(0, v * .35, (n, 3))), .004, 1)
one = lambda c, v=.1: vary(c, 1, v)[0]
def step(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def warp(p):
    """Nothing in this house is quite straight: walls lean a little, the ridge sags, the roof corners lift."""
    p = np.array(p, float); x, y, z = p[..., 0].copy(), p[..., 1].copy(), p[..., 2].copy(); h = np.clip(z - .5, 0, None) / 6
    p[..., 0] += .035 * np.sin(y * .55 + .7) * h + .03 * h + .045 * np.sin(y * 2.1) * np.clip(z - .5, 0, 2) * step(-x, 1., 1.7) * (z < 3.4); p[..., 1] += .035 * np.sin(x * .6 + 2) * h
    p[..., 2] += (.42 * np.clip(np.abs(x - 5.4) / 6.8, 0, 1.1) ** 2.6 * step(y, 3.6, 5.2) + .03 * np.sin(x * .9 + y * .4)) * step(z, 7.2, 9.2) - .06 * np.sin(y * .8 + 1) * step(-x, .3, 1.8) * step(z, 1.9, 2.3) * (z < 3.4); return p

class N(glb.Node):
    """A model part in plan axes. `solid` parts block light when the soft shadow is baked."""
    def __init__(s, name, at=(0, 0, 0), solid=True):
        super().__init__(name, turn(warp(at))); s.solid = solid; s.put(); s.plain = None; s.only = None; s.mark = None
    def put(s, at=(0, 0, 0), yaw=0., scale=1.):
        """Build what follows at this place, turned by yaw degrees (0 looks north, 90 west)."""
        a = math.radians(yaw); s.R = V([math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]) * scale; s.t = np.array(at, float); return s
    def tris(s, mat, v, c=(1, 1, 1), uv=None, n=None):
        v = np.asarray(v, float).reshape(-1, 3, 3)
        if uv is None and s.mark: uv = np.broadcast_to(s.mark, (len(v), 3, 2))
        p = v @ s.R.T + s.t; a = (mat, turn(p if mat == "x" else warp(p)) - s.at, c, uv, None if n is None else turn(np.asarray(n, float) @ s.R.T / np.linalg.norm(s.R[2])))
        if s.only != "plain": super().tris(*a)
        if s.plain is not None and s.only != "fine": fine, s.parts = s.parts, s.plain; super().tris(*a); s.parts = fine
    def twice(s):
        """Should a shape be built a second time, simpler, for the house as it is seen from the yard? (`plain`, see house_shell.mid)"""
        return s.plain is not None and s.only is None
    @contextlib.contextmanager
    def just(s, what): s.only, old = what, s.only; yield; s.only = old
    def quads(s, mat, q, c=(1, 1, 1), n=None, uv=None):
        q = np.asarray(q, float).reshape(-1, 4, 3); c = np.asarray(c, float); i = [0, 1, 2, 0, 2, 3]
        pick = lambda a, k: np.asarray(a, float).reshape(-1, 4, k)[:, i].reshape(-1, 3, k)
        c = pick(c, 3) if c.ndim == 3 else np.repeat(c, 2, 0) if c.ndim == 2 else c
        s.tris(mat, pick(q, 3), c, None if uv is None else pick(uv, 2), None if n is None else pick(n, 3))

def outward(n, mat, polys, mid, c):
    """Faces of a round-ish solid: each is turned to look away from its middle."""
    for P in polys:
        P = np.asarray(P, float); m = np.asarray(mid, float); m = m[:, None] if m.ndim == 2 else m
        nn = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); f = (nn * (P - m).mean(1)).sum(1) < 0; P[f] = P[f][:, ::-1]
        (n.quads if P.shape[1] == 4 else n.tris)(mat, P, c)

def boxes(n, mat, lo, hi, c):
    lo = np.atleast_2d(np.asarray(lo, float)); hi = np.atleast_2d(np.asarray(hi, float)); lo, hi = np.broadcast_arrays(lo, hi); C = lambda x, y, z: np.stack([(lo, hi)[x][:, 0], (lo, hi)[y][:, 1], (lo, hi)[z][:, 2]], 1)
    for a in ((0,0,0),(0,1,0),(1,1,0),(1,0,0)), ((0,0,1),(1,0,1),(1,1,1),(0,1,1)), ((0,0,0),(1,0,0),(1,0,1),(0,0,1)), ((1,1,0),(0,1,0),(0,1,1),(1,1,1)), ((0,1,0),(0,0,0),(0,0,1),(0,1,1)), ((1,0,0),(1,1,0),(1,1,1),(1,0,1)):
        n.quads(mat, np.stack([C(*k) for k in a], 1), c)
def box(n, mat, lo, hi, c, bev=0.):
    """One box; with `bev` its edges are cut so they catch the light."""
    if not bev or n.only == "plain": return boxes(n, mat, lo, hi, c)
    if n.twice():
        with n.just("plain"): boxes(n, mat, lo, hi, c)
        with n.just("fine"): return box(n, mat, lo, hi, c, bev)
    lo = np.asarray(lo, float); hi = np.asarray(hi, float); m = (lo + hi) / 2; h = (hi - lo) / 2; b = min(bev, h.min() * .9); Q, T = [], []
    for ax in range(3):
        u, w = (ax + 1) % 3, (ax + 2) % 3
        for s in (-1, 1):
            q = np.zeros((4, 3))
            for i, (a, e) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))): q[i, ax] = s * h[ax]; q[i, u] = a * (h[u] - b); q[i, w] = e * (h[w] - b)
            Q.append(q + m)
            for r in (-1, 1):
                q = np.zeros((4, 3)); q[:, w] = V(-1, 1, 1, -1) * (h[w] - b); q[:2, ax] = s * h[ax]; q[:2, u] = r * (h[u] - b); q[2:, ax] = s * (h[ax] - b); q[2:, u] = r * h[u]; Q.append(q + m)
    for k in range(8):
        g = V(k & 1, k >> 1 & 1, k >> 2) * 2 - 1; T.append([m + g * (h - b * (1 - np.eye(3)[i])) for i in range(3)])
    outward(n, mat, [Q, T], m, c)
def beam(n, mat, p, q, w, c, h=None, sides=4, w2=1., caps=True):
    """A bar from p to q: square (w wide, h high) or round, thinner at the end with w2 < 1."""
    p = np.asarray(p, float); q = np.asarray(q, float); d = q - p; L = np.linalg.norm(d); k = int(L / 1.3)
    if k > 1 and sides == 4 and w2 == 1.:                                                           # long timbers bend with the walls
        for i in range(k): beam(n, mat, p + d * i / k, p + d * (i + 1) / k, w, c, h, caps=False)
        return
    d = d / (L + 1e-9); h = h or w
    u = np.cross(d, V(0, 0, 1) if abs(d[2]) < .95 else V(1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(u, d); a = (np.arange(sides) + .5) * 2 * math.pi / sides
    k = 1 / math.cos(math.pi / sides) if sides == 4 else 1; r = np.outer(np.cos(a), u) * w / 2 * k + np.outer(np.sin(a), v) * h / 2 * k; A, B = p + r, q + r * w2; j = np.roll(np.arange(sides), -1); mid = (p + q) / 2
    if sides == 4: outward(n, mat, [np.stack([A, A[j], B[j], B], 1)], mid, c)
    else:
        m = r / np.linalg.norm(r, axis=1, keepdims=True); n.quads(mat, np.stack([A[j], A, B, B[j]], 1), c, np.stack([m[j], m, m, m[j]], 1))
    if caps:
        fan = lambda P: np.stack([np.repeat(P[:1], sides - 2, 0), P[1:-1], P[2:]], 1); outward(n, mat, [fan(A), fan(B)], mid, c)
def lathe(n, mat, at, prof, c, sides=12, sq=(1, 1)):
    """Spin a (radius, height) outline, listed from bottom to top on the outside. c: one colour or one per step."""
    if n.twice():
        with n.just("plain"): lathe(n, mat, at, prof, c, max(5, sides // 2), sq)
        with n.just("fine"): return lathe(n, mat, at, prof, c, sides, sq)
    P = np.asarray(prof, float); a = np.arange(sides + 1) * 2 * math.pi / sides; e = np.stack([np.cos(a) * sq[0], np.sin(a) * sq[1]], 1); d = np.diff(P, axis=0); m = np.stack([d[:, 1], -d[:, 0]], 1); m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-9
    c = np.asarray(c, float); at = np.asarray(at, float); K = len(d)
    for k in range(K):
        n0 = m[k] + m[k - 1] if k and m[k] @ m[k - 1] > .6 else m[k]; n1 = m[k] + m[k + 1] if k < K - 1 and m[k] @ m[k + 1] > .6 else m[k]
        pt = lambda i, r: np.column_stack([e[i] * r[0], np.full(sides, r[1])]) + at; nn = lambda i, q: (lambda t: t / np.linalg.norm(t, axis=1, keepdims=True))(np.column_stack([e[i] * q[0], np.full(sides, q[1])]))
        i, j = np.arange(sides), np.arange(1, sides + 1); q = np.stack([pt(i, P[k]), pt(j, P[k]), pt(j, P[k + 1]), pt(i, P[k + 1])], 1); w = np.stack([nn(i, n0), nn(j, n0), nn(j, n1), nn(i, n1)], 1); cc = c[k] if c.ndim == 2 else c
        if P[k][0] < 1e-6: n.tris(mat, q[:, [0, 2, 3]], cc, n=w[:, [0, 2, 3]])
        elif P[k + 1][0] < 1e-6: n.tris(mat, q[:, :3], cc, n=w[:, :3])
        else: n.quads(mat, q, cc, w)
def ball(n, mat, at, r, c, sides=10, rings=6):
    r = np.broadcast_to(r, 3); t = np.linspace(-math.pi / 2, math.pi / 2, rings + 1); lathe(n, mat, at, [(math.cos(x) if abs(x) < 1.57 else 0, math.sin(x) * r[2]) for x in t], c, sides, r[:2])
def tube(n, mat, pts, r, c, sides=6, r1=None):
    """A bent pipe or rope through points."""
    if n.twice():
        with n.just("plain"): tube(n, mat, pts, r, c, 3, r1)
        with n.just("fine"): return tube(n, mat, pts, r, c, sides, r1)
    P = np.asarray(pts, float); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9; u = np.cross(d[0], V(0, 0, 1) if abs(d[0][2]) < .9 else V(1, 0, 0)); R = np.linspace(r, r if r1 is None else r1, len(P)); ring, nor = [], []; a = np.arange(sides) * 2 * math.pi / sides
    for i in range(len(P)):
        w = u - d[i] * (u @ d[i]); w = w if np.linalg.norm(w) > .05 else np.cross(d[i], V(.31, .74, .6)); u = w / np.linalg.norm(w); v = np.cross(d[i], u); m = np.outer(np.cos(a), u) + np.outer(np.sin(a), v); nor.append(m); ring.append(P[i] + m * R[i])
    ring, nor = np.array(ring), np.array(nor); j = np.roll(np.arange(sides), -1); q = lambda A: np.stack([A[:-1], A[:-1][:, j], A[1:][:, j], A[1:]], 2).reshape(-1, 4, 3); n.quads(mat, q(ring), c, q(nor))
    for A, s in ((ring[0], -1), (ring[-1], 1)): outward(n, mat, [np.stack([np.repeat(A[:1], sides - 2, 0), A[1:-1], A[2:]], 1)], P[len(P) // 2] if len(P) > 2 else P.mean(0), c)
def bend(*pts, r=.08, k=4):
    """Points of a pipe with round corners."""
    P = [np.asarray(p, float) for p in pts]; out = [P[0]]
    for a, b, c in zip(P, P[1:], P[2:]):
        d0 = (a - b) / np.linalg.norm(a - b); d1 = (c - b) / np.linalg.norm(c - b); s, e = b + d0 * r, b + d1 * r
        out += [(1 - t) ** 2 * s + 2 * t * (1 - t) * b + t * t * e for t in np.linspace(0, 1, k + 1)]
    return np.array(out + [P[-1]])

def face(n, mat, o, u, w, look, a, b, holes=(), c=(1, 1, 1), step=.45, top=None, kinks=()):
    """A flat wall, floor or ceiling with rectangular holes, cut small enough to hold soft shadows. u and w span it."""
    if n.twice():
        with n.just("plain"): face(n, mat, o, u, w, look, a, b, holes, c, step * 3, top, kinks)
        with n.just("fine"): return face(n, mat, o, u, w, look, a, b, holes, c, step, top, kinks)
    o, u, w = V(*o), V(*u), V(*w)
    def lines(lo, hi, extra):
        e = sorted({lo, hi, *[x for x in extra if lo < x < hi]}); out = []
        for p, q in zip(e, e[1:]): out += list(np.linspace(p, q, max(1, round((q - p) / step)) + 1)[:-1])
        return np.array(out + [hi])
    A = lines(*a, [x for h in holes for x in (h[0], h[2])] + list(kinks)); B = lines(*b, [x for h in holes for x in (h[1], h[3])])
    a0, b0 = [x.ravel() for x in np.meshgrid(A[:-1], B[:-1])]; a1, b1 = [x.ravel() for x in np.meshgrid(A[1:], B[1:])]; k = np.ones(len(a0), bool)
    for h in holes: k &= ~((a0 + a1 > 2 * h[0]) & (a0 + a1 < 2 * h[2]) & (b0 + b1 > 2 * h[1]) & (b0 + b1 < 2 * h[3]))
    a = np.stack([a0, a1, a1, a0], 1)[k]; b = np.stack([b0, b0, b1, b1], 1)[k]
    if top is not None: b = np.minimum(b, top(a)); k = (b[:, 3] - b[:, 0] + b[:, 2] - b[:, 1]) > 1e-4; a, b = a[k], b[k]
    q = o + a[..., None] * u + b[..., None] * w
    if np.cross(u, w) @ V(*look) < 0: q = q[:, ::-1]
    n.quads(mat, q, c(q.reshape(-1, 3)).reshape(-1, 4, 3) if callable(c) else c); return A, B          # where it is cut

def leaves(n, p, look, size, c=LEAF, var=.25, droop=.3, mat="leaf"):
    """Small pointed leaves lying on whatever looks along `look`."""
    k = len(p); look = np.broadcast_to(np.asarray(look, float), (k, 3)); a = G.normal(size=(k, 3)) + V(0, 0, -droop * 2); a -= look * (a * look).sum(1, keepdims=True) * .75; a /= np.linalg.norm(a, axis=1, keepdims=True)
    b = np.cross(look, a); b /= np.linalg.norm(b, axis=1, keepdims=True) + 1e-9; s = (size * G.uniform(.6, 1.35, k))[:, None]; m = look * .75 + G.normal(0, .3, (k, 3)); m /= np.linalg.norm(m, axis=1, keepdims=True)
    f = look * s * .16; q = np.stack([p, p + a * s * .45 + b * s * .42 - f, p + a * s - f, p + a * s * .45 - b * s * .42 - f], 1); K = vary(c, k, var); m = np.repeat(m[:, None], 4, 1)
    if n.twice():                                       # half as many, a little bigger
        with n.just("plain"): n.quads(mat, (q[:, :1] + (q - q[:, :1]) * 1.4)[::2], K[::2], m[::2])
        with n.just("fine"): return n.quads(mat, q, K, m)
    n.quads(mat, q, K, m)
def grass(n, p, h, c=(.12, .17, .04), w=.02):
    k = len(p); a = G.random(k) * 6.283; b = np.stack([np.cos(a), np.sin(a), 0 * a], 1) * w; H = h * G.uniform(.5, 1.4, k); l = np.stack([G.normal(0, .3, k) * H, G.normal(0, .3, k) * H, H], 1); C = vary(c, k, .2)
    n.tris("leaf", np.stack([p - b, p + b, p + l], 1), np.stack([C * .6, C * .6, C * 1.2], 1), n=np.broadcast_to(V(0, 0, 1), (k, 3, 3)))
def blob(k, r, flat=.7):
    d = G.normal(size=(k, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); return d * (G.uniform(.4, 1, k) ** .5)[:, None] * V(r, r, r * flat)

def sheet(n, tops, floor, c=SHEET, cell=.09, seed=3, mat="cloth", north=99.):
    """A dust sheet over boxes (x0,y0,x1,y1,height): it hangs from the tops, sags between them and pools on the floor, up to a wall in the north."""
    T = np.asarray(tops, float); pad = .3; X = np.arange(T[:, 0].min() - pad, T[:, 2].max() + pad + cell, cell); Y = np.arange(T[:, 1].min() - pad, T[:, 3].max() + pad + cell, cell); x, y = np.meshgrid(X, Y, indexing="ij"); P = np.stack([x, y, 0 * x], -1)
    H = np.full(x.shape, floor + .012)
    for a, b, d, e, h in T: H = np.maximum(H, np.where((x > a - .05) & (x < d + .05) & (y > b - .05) & (y < e + .05), h + .012, 0))
    z = H.copy()
    for _ in range(60):
        q = np.pad(z, 1, mode="edge"); z = np.maximum(H, (q[2:, 1:-1] + q[:-2, 1:-1] + q[1:-1, 2:] + q[1:-1, :-2]) / 4 - .012)
    far = np.min([np.hypot(np.clip(np.maximum(a - x, x - d), 0, None), np.clip(np.maximum(b - y, y - e), 0, None)) for a, b, d, e, h in T], 0); z = np.maximum(H, floor + .012 + (z - floor - .012) * (1 - step(far, .04, .21 + .06 * np.sin((x + y) * 13 + 5 * noise(P * 2, seed)))))        # beyond the edge it falls in folds
    low = np.minimum(z - floor - .022, north - y); z = np.maximum(H, z + .02 * noise(P * 6, seed + 1)); g = np.gradient(z, cell); m = np.stack([-g[0], -g[1], np.ones_like(z)], -1); m /= np.linalg.norm(m, axis=-1, keepdims=True)
    P = np.stack([x, y, z], -1); q = lambda A: (lambda a: np.concatenate([a[:, [0, 1, 2]], a[:, [0, 2, 3]]]))(np.stack([A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:]], 2).reshape((-1, 4) + A.shape[2:])); T_, M_ = q(P), q(m); T_, M_ = above(T_, M_, q(low))
    n.tris(mat, T_, tint(c, .25, 3., seed)(T_.reshape(-1, 3)).reshape(-1, 3, 3), n=M_)
def above(T, M, g):
    """Triangles (and what belongs to their corners) cut off along the line where g is 0."""
    out = [(T[(g > 0).all(1)], M[(g > 0).all(1)])]
    for t, m, k in zip(*[a[(g > 0).any(1) & ~(g > 0).all(1)] for a in (T, M, g)]):
        q = []
        for i in range(3):
            j = (i + 1) % 3
            if k[i] > 0: q.append((t[i], m[i]))
            if (k[i] > 0) != (k[j] > 0): s = k[i] / (k[i] - k[j]); q.append((t[i] + (t[j] - t[i]) * s, m[i] + (m[j] - m[i]) * s))
        for i in range(1, len(q) - 1): a, b = zip(q[0], q[i], q[i + 1]); out.append((np.array(a)[None], np.array(b)[None]))
    return [np.concatenate(a) for a in zip(*out)]

@njit(parallel=True, fastmath=True, cache=True)
def _gather(p, n, occ, val, lo, cell, D):
    out = np.empty(len(p), np.float32)
    for i in prange(len(p)):
        tot = 0.; got = 0.
        for d in D:
            w = d[0] * n[i, 0] + d[1] * n[i, 1] + d[2] * n[i, 2]
            if w <= .04: continue
            tot += w; L = 1. if d[1] > 0 else .4; x, y, z = [(p[i, k] + n[i, k] * cell * 1.6 - lo[k]) / cell for k in range(3)]
            while True:
                x += d[0]; y += d[1]; z += d[2]
                if x < 0 or y < 0 or z < 0 or x >= occ.shape[0] or y >= occ.shape[1] or z >= occ.shape[2]: break
                if occ[int(x), int(y), int(z)]: L = val[int(x), int(y), int(z)]; break
            got += w * L
        out[i] = got / max(tot, 1e-6)
    return out
def daylight(nodes, cell=.11, rays=160, bounces=4, bright=.62):
    """How much sky reaches each corner, through windows and after a few bounces. Better than plain occlusion indoors:
    a room with a window is dim, not black. Returns ao(points, normals) for glb.save, in Godot axes."""
    T, M = [], []
    for nd in nodes:
        for m in nd.parts if nd.solid else ():
            v, nn, _, _ = nd.all(m); T.append(v + np.asarray(nd.at, np.float32)); M.append(nn[:, 0])
    T = np.concatenate(T).astype(float); M = np.concatenate(M).astype(float); lo = T.min((0, 1)) - cell * 3; dims = tuple(int(x) for x in np.ceil((T.max((0, 1)) - lo) / cell) + 4); occ = glb._voxels(T, lo, cell, dims)
    i = np.arange(rays) + .5; ph = np.arccos(1 - 2 * i / rays); th = np.pi * (1 + 5 ** .5) * i; D = np.stack([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)], 1)
    area = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) / 2; k = np.ceil(area / cell ** 2).astype(int); j = np.repeat(np.arange(len(T)), k); r = np.random.default_rng(1).random((len(j), 2)); r = np.where(r.sum(1, keepdims=True) > 1, 1 - r, r)
    p = T[j, 0] + (T[j, 1] - T[j, 0]) * r[:, :1] + (T[j, 2] - T[j, 0]) * r[:, 1:]; nn = M[j]; at = tuple(np.clip(((p - lo) / cell).astype(int), 0, np.array(dims) - 1).T); val = np.zeros(dims, np.float32); num = np.zeros(dims, np.float32); np.add.at(num, at, 1)
    for _ in range(bounces):
        e = _gather(p, nn, occ, val, lo, cell, D[::2]); new = np.zeros(dims, np.float32); np.add.at(new, at, e * bright); val = new / np.maximum(num, 1)
    def light(q, m):
        e = _gather(np.asarray(q, float), np.asarray(m, float), occ, val, lo, cell, D); i = np.unique(np.column_stack([np.round(q, 3), np.round(m)]) + 0., axis=0, return_inverse=True)[1].ravel()
        return (np.bincount(i, e) / np.bincount(i))[i]        # triangles that share a corner share its light: in a bent wall they start in different cells, and one of them stood out
    return light
