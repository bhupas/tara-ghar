"""Trees, stones and small plants for the valley: our own simple shapes, painted per corner, no pictures at all.
"$PY" tools/nature_models.py  ->  art/nature/{trees,stones,plants}.glb. A node called pine1_2 is the pine seen from middle distance: _0 near, then lighter and lighter.
Light and warm at the top, dark and cool below."""
import os, sys, numpy as np
from scipy.spatial import ConvexHull
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import glb
from glb import Node
OUT = 'art/nature/'
def lin(*c): return (np.array(c) / 255.) ** 2.2
def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def ball(sub):
    """a round shape of 20, 80 or 320 triangles: (n,3,3)"""
    p = (1 + 5 ** .5) / 2; V = unit(np.array([(-1, p, 0), (1, p, 0), (-1, -p, 0), (1, -p, 0), (0, -1, p), (0, 1, p), (0, -1, -p), (0, 1, -p), (p, 0, -1), (p, 0, 1), (-p, 0, -1), (-p, 0, 1)], float))
    T = V[np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])]
    for _ in range(sub): a, b, c = T[:, 0], T[:, 1], T[:, 2]; d, e, f = unit(a + b), unit(b + c), unit(c + a); T = np.concatenate([np.stack(t, 1) for t in ((a, d, f), (d, b, e), (f, e, c), (d, e, f))])
    return T
def tent():
    """a tree crown from far away, also seen from the air: wide below, a small flat top. Nobody sees it from under"""
    ring = lambda turn, r, y: np.array([(np.cos(a + turn) * r, y, np.sin(a + turn) * r) for a in (0, 2.0944, 4.18879)]); V, W = ring(0, 1.08, -.50), ring(1.0472, .74, .84)
    return np.array([(V[(i + 1) % 3], V[i], W[i]) for i in range(3)] + [(W[i - 1], W[i], V[i]) for i in range(3)] + [(W[1], W[0], W[2])], float)
def octa(): V = np.array([(1, 0, 0), (0, 0, 1), (-1, 0, 0), (0, 0, -1)], float); return np.array([(V[(i + 1) % 4], V[i], (0, 1, 0)) for i in range(4)] + [(V[i], V[(i + 1) % 4], (0, -1, 0)) for i in range(4)], float)

class Shape:
    """gathers triangles with colours, normals and soft shadow"""
    def __init__(s): s.v, s.c, s.n, s.a, s.p = [], [], [], [], []
    def add(s, v, c, n=None, a=1., petal=0.):
        v = np.asarray(v, float).reshape(-1, 3, 3); f = unit(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])); s.v.append(v); s.n.append(np.repeat(f[:, None], 3, 1) if n is None else np.asarray(n, float).reshape(-1, 3, 3))
        c = np.asarray(c, float); s.c.append(np.broadcast_to(c, (len(v), 3, 3)) if c.ndim == 1 else np.repeat(c[:, None], 3, 1) if c.ndim == 2 else c); s.a.append(np.broadcast_to(np.asarray(a, float), (len(v), 3)) if np.ndim(a) < 2 else np.asarray(a, float)); s.p.append(np.full((len(v), 3), petal)); return s
    def node(s, name):
        nd = Node(name); v, c, n, a, p = (np.concatenate(q) for q in (s.v, s.c, s.n, s.a, s.p)); assert all(np.isfinite(q).all() for q in (v, c, n, a)), name; nd.tris('paint', v, np.sqrt(np.clip(c, 0, 1)), np.stack([a, p], -1), n); return nd        # soft shadow travels in uv.x, 'this is a petal' in uv.y; colours as square roots, 8 bits are too few for dark greens
def tube(S, P, R, sides, c0, c1, a=1.):
    P = np.array(P, float); R = np.broadcast_to(np.array(R, float), (len(P),)); t = np.gradient(P, axis=0); t = unit(t); ref = np.array([.31, .02, .95]); u = unit(np.cross(t, ref)); w = np.cross(t, u); an = np.arange(sides + 1) / sides * 2 * np.pi
    ring = P[:, None] + (u[:, None] * np.cos(an)[None, :, None] + w[:, None] * np.sin(an)[None, :, None]) * R[:, None, None]; nrm = unit(ring - P[:, None]); f = np.linspace(0, 1, len(P))[:, None]; col = np.asarray(c0) * (1 - f) + np.asarray(c1) * f
    for i in range(len(P) - 1):
        A, B, C, D = ring[i, :-1], ring[i, 1:], ring[i + 1, 1:], ring[i + 1, :-1]; nA, nB, nC, nD = nrm[i, :-1], nrm[i, 1:], nrm[i + 1, 1:], nrm[i + 1, :-1]; q = np.ones((sides, 1)); c = lambda k: col[k] * q
        S.add(np.concatenate([np.stack([A, D, B], 1), np.stack([B, D, C], 1)]), np.concatenate([np.stack([c(i), c(i + 1), c(i)], 1), np.stack([c(i), c(i + 1), c(i + 1)], 1)]), np.concatenate([np.stack([nA, nD, nB], 1), np.stack([nB, nD, nC], 1)]), a)

BARK = lin(112, 84, 74), lin(138, 104, 84)
def pine(name, seed, tall, wide, layers, dark, light):
    """slim, a tall stack of drooping skirts with a jagged hem"""
    out = []
    for lod, (n, k, hem) in enumerate([(layers, 9, 2), (layers, 6, 1), ((layers + 1) // 2, 5, 1), (1, 4, 1)]):
        rng = np.random.default_rng(seed); S = Shape(); first = tall * .16
        if lod < 3: tube(S, [(0, -.5, 0), (.05, tall * .35, .03), (0, tall * .8, 0)], [tall * .021, tall * .015, .03], [6, 4, 3][lod], *BARK, a=.75)
        lean = rng.normal(0, .10, (layers, 2))
        for i in range(n):
            f = i / max(n - 1, 1) if n > 1 else 0; j = min(int(f * (layers - 1)), layers - 1); y0 = first + (tall - first) * (f * .86) ** 1.02; r = wide * (1 - f) ** .82 * (1 + .10 * np.sin(j * 2.4 + seed)) + wide * .10; up = (tall - first) / n * (1.75 if lod < 2 else 1.9 if lod == 2 else 2.0); up = min(up, tall - y0) if lod < 3 else tall - y0; base = np.array([lean[j, 0], y0, lean[j, 1]]); tip = base + (0, up, 0)
            m = k * hem; an = (np.arange(m) + rng.random()) / m * 2 * np.pi; rr = r * (np.where(np.arange(m) % 2 == 0, 1., .74) if hem == 2 else 1.) * (1 + rng.uniform(-.09, .09, m)); dr = np.where(np.arange(m) % 2 == 0, -.10, .06) * r if hem == 2 else -.04 * r
            rim = base + np.column_stack([np.cos(an) * rr, dr + 0 * an, np.sin(an) * rr]); nx = np.roll(rim, -1, 0); out_n = unit(np.column_stack([np.cos(an), .55 + 0 * an, np.sin(an)])); nn = np.roll(out_n, -1, 0); top_n = unit((out_n + nn) * .5 + (0, .5, 0)); g = lambda y: (y - first) / (tall - first)
            lo, hi = dark + (light - dark) * np.clip(g(y0) * .75, 0, 1) ** 1.2, dark + (light - dark) * np.clip(g(y0) * .75 + .32, 0, 1); one = np.ones((m, 1))
            if lod == 0:                                                               # the skirt bends outwards
                mid = base + (rim - base) * (.52, 0, .52) + np.array([0, up * .36, 0]); mx = np.roll(mid, -1, 0); mc = lo * .45 + hi * .55
                S.add(np.stack([mid, np.repeat(tip[None], m, 0), mx], 1), np.stack([mc * one, hi * one, mc * one], 1), np.stack([out_n, top_n, nn], 1), np.stack([.72 * one[:, 0], .55 * one[:, 0], .72 * one[:, 0]], 1))
                S.add(np.concatenate([np.stack([rim, mid, nx], 1), np.stack([nx, mid, mx], 1)]), np.concatenate([np.stack([lo * 1.12 * one, mc * one, lo * 1.12 * one], 1), np.stack([lo * 1.12 * one, mc * one, mc * one], 1)]), np.concatenate([np.stack([out_n, out_n, nn], 1), np.stack([nn, out_n, nn], 1)]), np.concatenate([np.stack([one[:, 0], .72 * one[:, 0], one[:, 0]], 1), np.stack([one[:, 0], .72 * one[:, 0], .72 * one[:, 0]], 1)]))
            else: S.add(np.stack([rim, np.repeat(tip[None], m, 0), nx], 1), np.stack([lo * 1.08 * one, hi * one, lo * 1.08 * one], 1), np.stack([out_n, top_n, nn], 1), np.stack([one[:, 0], .7 * one[:, 0], one[:, 0]], 1) if lod < 3 else .92)
        out.append(S.node(f'{name}_{lod}'))
    return out

def crown(S, clumps, sub, dark, light, rng, lump=.10, tufts=0, ao=.5, leaf=.5):
    """clumps of leaves that share one light: the whole crown has a lit top and a cool underside, and so has every clump"""
    C = np.array([c[:3] for c in clumps]); R = np.array([c[3] for c in clumps]); lo, hi = (C[:, 1] - R * .8).min(), (C[:, 1] + R * .8).max(); mid = np.array([C[:, 0].mean(), lo + (hi - lo) * .35, C[:, 2].mean()]); form = np.array([1, .80, 1])
    paint = lambda f, tone: (dark + (light - dark) * np.clip(f, 0, 1)[..., None] ** 1.1) * tone
    for (x, y, z, r), tone in zip(clumps, rng.uniform(.92, 1.10, len(clumps))):
        T = tent() if sub < 0 else ball(sub if r > R.max() * .62 else 0); ph = rng.uniform(0, 6, 3); o = np.array([x, y, z]); d = 1 + lump * (np.sin(T[..., 0] * 4.6 + ph[0]) + np.sin(T[..., 1] * 5.3 + ph[1]) + np.sin(T[..., 2] * 4.9 + ph[2])) / 1.7; d = d * np.where(T[..., 1] < -.35, .80, 1); v = o + T * d[..., None] * r * form
        flat = np.repeat(unit(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]))[:, None], 3, 1); n = unit(flat * .45 + unit(T) * .35 + unit(v - mid) * .45 + (0, .08, 0)); f = np.clip((v[..., 1] - lo) / (hi - lo), 0, 1) * .50 + .50 * np.clip(T[..., 1] * .62 + .42, 0, 1); S.add(v, paint(f, tone), n, ao + (1 - ao) * np.clip(f * 1.6, 0, 1))
        n = int(tufts * r * r)                                                         # leaves lie on the clump like shingles and make its outline ragged
        if n:
            u = (np.arange(n) + .5) / n; q = np.column_stack([np.cos(np.arange(n) * 2.39996) * np.sqrt(1 - (1.55 * u - .55) ** 2), 1.55 * u - .55, np.sin(np.arange(n) * 2.39996) * np.sqrt(1 - (1.55 * u - .55) ** 2)]); side = unit(np.cross(q, (.02, 1, .01))); up = np.cross(side, q)
            k = unit(q * .50 - up * rng.uniform(.35, 1., (n, 1)) + side * rng.uniform(-.7, .7, (n, 1))); e = unit(np.cross(k, q)); d = 1 + lump * (np.sin(q[:, 0] * 4.6 + ph[0]) + np.sin(q[:, 1] * 5.3 + ph[1]) + np.sin(q[:, 2] * 4.9 + ph[2])) / 1.7; p0 = o + q * d[:, None] * r * form * .93
            l = leaf * rng.uniform(.75, 1.25, (n, 1)); w = l * .36; m = p0 + k * l * .45 + q * l * .10; f = np.clip((p0[:, 1] - lo) / (hi - lo), 0, 1) * .5 + .5 * np.clip(q[:, 1] * .62 + .42, 0, 1); own = tone * rng.uniform(.90, 1.13, (n, 1, 1)); nn = unit(q * .55 + unit(p0 - mid) * .45 + k * .18 + (0, .08, 0)); nn = np.repeat(nn[:, None], 3, 1); a = np.repeat((ao + (1 - ao) * np.clip(f * 1.6, 0, 1))[:, None], 3, 1)
            S.add(np.stack([p0, m - e * w, p0 + k * l], 1), paint(np.stack([f - .06, f, f + .13], 1), own), nn, a); S.add(np.stack([p0, p0 + k * l, m + e * w], 1), paint(np.stack([f - .06, f + .13, f], 1), own), nn, a)
def broad(name, seed, tall, wide, count, dark, light, trunk=.022, start=.36, flat=1., flowers=None):
    out = []; rng = np.random.default_rng(seed); G = np.pi * (3 - 5 ** .5); base = tall * start; cl = []
    for i in range(count):
        f = i / max(count - 1, 1); r = wide * (.48 - .16 * f) * rng.uniform(.9, 1.12); d = wide * .58 * np.sin(np.pi * (.22 + .70 * f)) ** .8 * (1 - f * .55); cl.append((np.cos(i * G) * d, base + (tall - base) * (.22 + .66 * f * flat) , np.sin(i * G) * d, r))
    cl[-1] = (0, tall - wide * .42, 0, wide * .42); bark = BARK
    small = []                                                                         # smaller clumps between the big ones break the round shape
    for i, (x, y, z, r) in enumerate(cl[:-1]): a = np.arctan2(z, x) + rng.uniform(.5, .9); d = np.hypot(x, z) + r * rng.uniform(.45, .7); small.append((np.cos(a) * d, y + r * rng.uniform(-.15, .35), np.sin(a) * d, r * rng.uniform(.46, .62)))
    for lod in range(4):
        rng = np.random.default_rng(seed + 1); S = Shape(); use = cl + small if lod == 0 else cl if lod == 1 else [cl[0], cl[len(cl) // 2], cl[-1]] if lod == 2 else [(0, base + (tall - base) * .52, 0, wide * .92)]
        if lod == 2: use = [(x * .7, y, z * .7, r * 1.5) for x, y, z, r in use]
        if lod < 3:
            bend = [(0, -.5, 0), (wide * .05, base * .5, -wide * .03), (0, base * 1.15, wide * .02), (0, tall * .7, 0)]; tube(S, bend, [tall * trunk * 1.5, tall * trunk, tall * trunk * .8, .05], [7, 5, 3][lod], *bark, a=.7)
            if lod == 0:
                for x, y, z, r in cl[:4]: tube(S, [(0, base * .72, 0), (x * .45, base + (y - base) * .35, z * .45), (x * .85, y - r * .3, z * .85)], [tall * trunk * .55, tall * trunk * .4, .04], 4, *bark, a=.6)
        k = lod if lod < 3 else 3; crown(S, use, [1, 0, 0, 0 if wide > 4 else -1][k], dark, light, rng, [.13, .07, .05, 0][k], [60 / wide, 9.5 / wide, 0, 0][k], [.55, .6, .65, .75][k], np.sqrt(wide) * [.27, .57, 0, 0][k])
        if lod == 3: S.v[-1] = S.v[-1] * np.array([1, 1.12, 1]) - np.array([0, tall * .06, 0])
        if lod == 3: r = tall * trunk * 1.6; foot = np.array([(np.cos(q) * r, -.5, np.sin(q) * r) for q in (0, 2.0944, 4.18879)]); S.add([(foot[(i + 1) % 3], foot[i], (0, use[0][1], 0)) for i in range(3)], bark[0], None, .7)          # a tree alone in a field stands on the ground
        if flowers is not None and lod < 3:                                            # red blossom sits on the outside, mostly high
            for _ in range([85, 32, 9][lod]):
                x, y, z, r = cl[rng.integers(1, len(cl))]; q = unit(rng.normal(size=3) + (0, .7, 0)); p = np.array([x, y, z]) + q * r * np.array([1, .82, 1]) * [1., 1., 1.25][lod]; s = wide * [.042, .07, .15][lod] * rng.uniform(.8, 1.25); T = octa(); S.add(p + T * s, np.array(flowers) * (.8 + .35 * (T[..., 1:2] * .5 + .5)), unit(T * .4 + q))
        out.append(S.node(f'{name}_{lod}'))
    return out
def bamboo(name):
    out = []
    for lod, (culms, seg, leaves) in enumerate([(13, 5, 13), (8, 3, 7), (5, 2, 3), (0, 0, 0)]):
        rng = np.random.default_rng(5); S = Shape(); dark, light = lin(86, 122, 70), lin(178, 196, 98)
        if lod == 3: crown(S, [(0, 5.4, 0, 2.7)], -1, dark, light, rng, 0, 0, .7); S.v[-1] = (S.v[-1] - (0, 5.4, 0)) * (.8, 1.9, .8) + (0, 5.0, 0)
        for i in range(culms):
            a = i * 2.4; lean = rng.uniform(.9, 2.6); h = rng.uniform(7.2, 10.2); r0 = rng.uniform(.1, .85); t = np.linspace(0, 1, seg + 1); P = np.column_stack([np.cos(a) * (r0 + lean * t ** 2.6), h * (t - .10 * t ** 4) - .3 * (t == 0), np.sin(a) * (r0 + lean * t ** 2.6)]); tube(S, P, .055 * (1 - .75 * t) * [1, 1.3, 2.][lod], 3 if lod else 4, lin(116, 140, 76), lin(184, 192, 100), .7)
            for j in range(leaves):
                f = rng.uniform(.38, 1.); p = np.array([np.interp(f, t, P[:, q]) for q in range(3)]); d = unit(np.array([rng.normal(), -.42, rng.normal()]) + np.array([np.cos(a), 0, np.sin(a)]) * .5); l = rng.uniform(.9, 1.5) * [1, 1.35, 2.3][lod]; w = l * .15 * [1, 1.35, 1.7][lod]; e = unit(np.cross(d, (0, 1, 0))); c = dark + (light - dark) * np.clip(f * 1.1 - .15 + rng.uniform(-.1, .15), 0, 1)
                S.add([(p, p + d * l * .4 - e * w, p + d * l * .4 + e * w), (p + d * l * .4 - e * w, p + d * l + (0, -l * .18, 0), p + d * l * .4 + e * w)], c, np.broadcast_to(unit(np.array([np.cos(a), .9, np.sin(a)])), (2, 3, 3)), .6 + .4 * f)
        out.append(S.node(f'{name}_{lod}'))
    return out
def dead(name):
    out = []
    for lod in range(4):
        rng = np.random.default_rng(9); S = Shape(); g = lin(150, 132, 126), lin(196, 176, 160); tube(S, [(0, -.5, 0), (.2, 2.6, .1), (-.1, 5.4, .3), (.3, 8.2, .1)], [.36, .24, .16, .03], [6, 4, 3, 3][lod], *g, a=.85)
        for i in range([7, 5, 3, 0][lod]): a = i * 2.4; y = 2.6 + i * .75; l = 2.3 - i * .18; d = np.array([np.cos(a), .55, np.sin(a)]); tube(S, [(0, y, .1), d * l * .55 + (0, y, 0), d * l + (0, y + .5, 0)], [.11, .07, .015], 3, *g, a=.9)
        out.append(S.node(f'{name}_{lod}'))
    return out

def stone(name, seed, points, squash, tones, flat=0., moss=None):
    """broad flat faces, like something cut with a knife. 1 m across"""
    out = []; rng = np.random.default_rng(seed)
    for lod, m in enumerate((points, max(8, points // 3))):
        P = unit(rng.normal(size=(m, 3))) * rng.uniform(.86, 1.05, (m, 1)) * .62 * np.array(squash)
        if flat: an = (np.arange(m) + rng.uniform(-.28, .28, m)) / m * 2 * np.pi; ring = np.column_stack([np.cos(an) * .52 * squash[0], 0 * an, np.sin(an) * .52 * squash[2]]) * rng.uniform(.88, 1.06, (m, 1)); P = np.concatenate([ring * .92 + (0, flat, 0), ring - (0, .08, 0)])
        H = ConvexHull(P); T = P[H.simplices]; f = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); T[(f * T.mean(1)).sum(1) < 0] = T[(f * T.mean(1)).sum(1) < 0][:, ::-1]; n = unit(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]))
        key = np.round(n @ np.array([3.1, 5.7, 9.3]) * 2.); pick = (np.sin(key * 12.9) * 43758.5) % 1; c = np.array(tones)[(pick * len(tones)).astype(int)] * (.90 + .16 * (n[:, 1:2] * .5 + .5))
        if moss is not None: c = np.where((n[:, 1] > .72)[:, None], moss, c)
        if flat: T, c, n = (q[n[:, 1] > (-.5 if lod == 0 else .9)] for q in (T, c, n))                  # nobody sees a slab from below
        T = T[:, ::-1]; S = Shape(); y = T[..., 1]; S.add(T[:, ::-1], c, None, np.clip(.62 + (y - y.min()) / np.ptp(y) * .7, 0, 1) if lod == 0 or not flat else .95); out.append(S.node(f'{name}_{lod}'))
    return out

def blade(S, root, way, tall, wide, c0, c1, steps=2, droop=.3, petal=0., side=None):
    """a leaf that bends over: way is the flat direction it leans to"""
    way = np.array([way[0], 0, way[1]], float); e = np.array([-way[2], 0, way[0]]) if side is None else side; t = np.linspace(0, 1, steps + 1); P = np.array(root) + np.outer(t ** 1.6 * tall * droop, way) + np.outer(tall * (t - droop * .35 * t ** 3), (0, 1, 0)); w = wide * np.sin(np.pi * np.clip(.18 + .82 * t, 0, 1)) ** .8; col = np.asarray(c0) * (1 - t[:, None]) + np.asarray(c1) * t[:, None]; up = (0, 1, 0)
    for i in range(steps):
        a, b = P[i] - e * w[i] / 2, P[i] + e * w[i] / 2
        if i == steps - 1: S.add([(a, P[i + 1], b)], np.array([[col[i], col[i + 1], col[i]]]), np.broadcast_to(up, (1, 3, 3)), .55 + .45 * t[i], petal)
        else: c, d = P[i + 1] - e * w[i + 1] / 2, P[i + 1] + e * w[i + 1] / 2; S.add([(a, c, b), (b, c, d)], np.array([[col[i], col[i + 1], col[i]], [col[i], col[i + 1], col[i + 1]]]), np.broadcast_to(up, (2, 3, 3)), .55 + .45 * t[i], petal)
def small():
    """1 m = 1 m. Grass and crops are white from .62 to 1.25: the shader multiplies them with the colour of the ground they stand on"""
    out = []; low, high = np.ones(3) * .62, np.array([1.22, 1.20, 1.0]); G = 2.4
    for lod, (n, steps, w) in enumerate([(7, 2, .062), (4, 1, .11)]):
        rng = np.random.default_rng(1); S = Shape()
        for i in range(n): a = i * G + rng.normal(0, .3); r = .03 + .15 * np.sqrt(i / n); blade(S, (np.cos(a) * r, -.05, np.sin(a) * r), (np.cos(a), np.sin(a)), rng.uniform(.22, .40), w, low * .8, high * .8, steps, rng.uniform(.25, .7))
        out.append(S.node(f'grass_{lod}'))
    for lod, (n, k) in enumerate([(9, 3), (6, 1)]):                                     # fern: a crown of arching fronds
        rng = np.random.default_rng(2); S = Shape()
        for i in range(n):
            a = i * 2 * np.pi / n + rng.normal(0, .12); d = np.array([np.cos(a), 0, np.sin(a)]); e = np.array([-d[2], 0, d[0]]); L = rng.uniform(.55, .8); t = np.linspace(0, 1, k + 2); P = np.outer(t * L, d) + np.outer(.50 * np.sin(t * 2.3), (0, 1, 0)); c0, c1 = lin(52, 104, 78), lin(148, 186, 88)
            for j in range(k + 1):
                w = .15 * np.sin(np.pi * (.25 + .75 * t[j])) * (1.5 if k == 1 else 1.); q = c0 + (c1 - c0) * t[j]; q2 = c0 + (c1 - c0) * t[j + 1]; tip = P[j + 1] if j == k else P[j + 1] - d * .02
                S.add([(P[j] - e * w * .25, tip, P[j] + d * .05 - e * w * 1.2 - (0, .03, 0)), (P[j] + e * w * .25, P[j] + d * .05 + e * w * 1.2 - (0, .03, 0), tip)], np.array([[q, q2, q2], [q, q2, q2]]), np.broadcast_to(unit(np.array([d[0] * .4, 1, d[2] * .4])), (2, 3, 3)), .6 + .4 * t[j])
        out.append(S.node(f'fern_{lod}'))
    for lod, n in enumerate([6, 3]):                                                    # flowers: thin stems, flat stars
        rng = np.random.default_rng(3); S = Shape()
        for i in range(n):
            a = i * G; r = .05 + .22 * np.sqrt(i / n); h = rng.uniform(.24, .46); p = np.array([np.cos(a) * r, 0, np.sin(a) * r]); blade(S, p, (np.cos(a), np.sin(a)), h, .016, lin(70, 120, 70), lin(120, 160, 80), 1, .1); blade(S, p, (np.cos(a + 2), np.sin(a + 2)), h * .55, .05, lin(70, 120, 70), lin(130, 170, 80), 1, .6); top = p + (np.cos(a) * h * .1, h * .97, np.sin(a) * h * .1); m = 5 if lod == 0 else 3; R = .062 * (1 if lod == 0 else 1.5)
            for j in range(m): b = j * 2 * np.pi / m + a; u, v = b - .52 * 5 / m, b + .52 * 5 / m; S.add([(top, top + np.array([np.cos(v) * R * .8, .022, np.sin(v) * R * .8]), top + np.array([np.cos(b) * R * 1.25, .03, np.sin(b) * R * 1.25])), (top, top + np.array([np.cos(b) * R * 1.25, .03, np.sin(b) * R * 1.25]), top + np.array([np.cos(u) * R * .8, .022, np.sin(u) * R * .8]))], (1., 1., 1.), np.broadcast_to((0, 1, 0), (2, 3, 3)), 1., 1.)
        out.append(S.node(f'flower_{lod}'))
    for lod in range(2):                                                                # bush
        rng = np.random.default_rng(4); S = Shape(); cl = [(0, .42, 0, .52), (.42, .30, .15, .38), (-.36, .28, .24, .40), (.05, .26, -.42, .36), (.1, .66, .08, .32)]; crown(S, cl if lod == 0 else cl[:3], 0 if lod else 1, lin(58, 104, 84), lin(140, 178, 92), rng, .12, 4 if lod else 90, .5, .34 if lod else .19); out.append(S.node(f'bush_{lod}'))
    for lod, k in enumerate([7, 4]):                                                    # mushrooms
        rng = np.random.default_rng(5); S = Shape()
        for i in range(4 if lod == 0 else 2):
            a = i * G; r = .02 + .07 * i; h = rng.uniform(.07, .15); p = np.array([np.cos(a) * r, 0, np.sin(a) * r]); R = h * .62; an = np.arange(k) / k * 2 * np.pi; rim = p + np.column_stack([np.cos(an) * R, 0 * an + h * .72, np.sin(an) * R]); nx = np.roll(rim, -1, 0); tube(S, [p - (0, .03, 0), p + (0, h * .8, 0)], [h * .16, h * .12], 3, lin(226, 208, 180), lin(240, 226, 200)); S.add(np.stack([rim, np.repeat((p + (0, h * 1.12, 0))[None], k, 0), nx], 1), np.stack([np.tile(lin(196, 96, 60), (k, 1)), np.tile(lin(226, 140, 84), (k, 1)), np.tile(lin(196, 96, 60), (k, 1))], 1), np.stack([unit(rim - p), np.tile((0., 1, 0), (k, 1)), unit(nx - p)], 1), 1.)
        out.append(S.node(f'mushroom_{lod}'))
    for lod, n in enumerate([11, 5]):                                                   # clover
        rng = np.random.default_rng(6); S = Shape()
        for i in range(n):
            a = i * G; r = .20 * np.sqrt(i / n); h = rng.uniform(.05, .10); p = np.array([np.cos(a) * r, h, np.sin(a) * r])
            for j in range(3): b = a + j * 2.094; d = np.array([np.cos(b), 0, np.sin(b)]); e = np.array([-d[2], 0, d[0]]); l = .055 * (1 if lod == 0 else 1.5); S.add([(p, p + d * l + e * l * .62, p + d * l - e * l * .62)], np.array([[lin(150, 190, 110), lin(84, 140, 80), lin(84, 140, 80)]]), np.broadcast_to((0, 1, 0), (1, 3, 3)), 1.)
        out.append(S.node(f'clover_{lod}'))
    return out

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); deep, leaf = lin(62, 108, 96), lin(146, 184, 92)
    T = pine('pine1', 1, 16.5, 2.5, 9, lin(48, 96, 98), lin(124, 168, 104)) + pine('pine2', 2, 13.5, 2.35, 7, lin(56, 106, 96), lin(144, 178, 100)) + broad('broad1', 11, 10.5, 3.7, 7, deep, leaf) + broad('broad2', 12, 12.5, 3.4, 8, lin(68, 116, 92), lin(168, 194, 92), start=.40) + broad('broad3', 13, 8.6, 3.3, 6, lin(80, 122, 84), lin(194, 200, 94), start=.34) \
        + broad('oak', 14, 14.5, 6.4, 12, lin(58, 104, 92), lin(134, 172, 88), .036, .30, .86) + broad('rhododendron', 15, 6.0, 2.9, 7, lin(62, 106, 88), lin(126, 166, 90), .024, .30, 1., lin(214, 44, 60)) + bamboo('bamboo') + dead('dead')
    grey = [lin(172, 164, 168), lin(152, 146, 156), lin(186, 176, 172)]; warm = [lin(160, 142, 140), lin(138, 124, 134), lin(176, 156, 146)]; pave = [lin(200, 186, 166), lin(180, 168, 156), lin(212, 198, 172)]
    R = sum([stone(f'boulder{i + 1}', 20 + i, 34, (1, .74, .92), grey) for i in range(3)], []) + sum([stone(f'crag{i + 1}', 30 + i, 15, (1, .95, .8), warm, moss=lin(126, 146, 78)) for i in range(3)], []) + sum([stone(f'slab{i + 1}', 40 + i, 7, (1., .5, .84), pave, .05) for i in range(3)], [])
    for f, L in (('trees', T), ('stones', R), ('plants', small())): glb.save(OUT + f + '.glb', L); print(f, {n.name: sum(len(p[0]) for q in n.parts.values() for p in q) for n in L})
