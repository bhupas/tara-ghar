"""Shape living things. Soft blobs (distance fields) become one smooth mesh with bones per creature, one material for all.
Metres, y up, the creature looks to -z, its left is -x. Every bone starts unrotated, so a pose is only turns and one hip shift.

Per vertex: COLOR = colour (linear) and soft shadow, UV + UV2.x = place on the unposed body (patterns stick to the cloth),
UV2.y = kind of stuff, CUSTOM0 = (edge, second colour): where edge > 0 the second colour shows, with a sharp clean border."""
import json, struct, numpy as np
from numba import njit
from skimage.measure import marching_cubes

SKIN, CLOTH, DHAKA, KNIT, PRINT, FUR, EYE, BRASS, GLOW, WICKER, LEATHER, CHECK, HAIR = range(13)
OUT, PAINT = 'art/models/people/', 'living'
A = lambda *x: np.array(x, np.float32)

def lin(h):
    """'#rrggbb' as people write it -> the linear colour the shader wants."""
    c = np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255; return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def turn(x=0, y=0, z=0):
    """Rotation matrix from degrees, applied z, then x, then y (Godot's order)."""
    x, y, z = np.radians([x, y, z]); cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])

# ---- shapes: a function of points (n,3) -> distance, negative inside
def cone(a, b, ra, rb=None, flat=(1, 1, 1)):
    a, b, f = A(*a), A(*b), A(*flat); rb = ra if rb is None else rb; ba = (b - a) / f; L = max(float(ba @ ba), 1e-9)
    def d(p):
        q = (p - a) / f; h = np.clip(q @ ba / L, 0, 1); return (np.linalg.norm(q - h[:, None] * ba, axis=1) - (ra + (rb - ra) * h)) * f.min()
    return d
def ball(c, r, rot=(0, 0, 0)):
    c = A(*c); r = A(*(r if np.ndim(r) else (r, r, r))); M = turn(*rot).astype(np.float32)
    def d(p):
        q = (p - c) @ M; k = np.linalg.norm(q / r, axis=1); return k * (k - 1) / np.maximum(np.linalg.norm(q / r ** 2, axis=1), 1e-6)
    return d
def box(c, half, soft, rot=(0, 0, 0)):
    c, h = A(*c), A(*half) - soft; M = turn(*rot).astype(np.float32)
    def d(p):
        q = np.abs((p - c) @ M) - h; return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - soft
    return d
def path(points, radii, flat=(1, 1, 1), k=.01):
    return blend(k, *[cone(points[i], points[i + 1], radii[i], radii[i + 1], flat) for i in range(len(points) - 1)])
def lathe(c, profile, squash=1.):
    """profile: (height, radius) pairs from bottom to top, turned round the y axis; squash flattens front to back."""
    y, r = np.array(profile, np.float32).T; c = A(*c)
    def d(p):
        q = p - c; R = np.hypot(q[:, 0], q[:, 2] / squash); s = np.gradient(r, y); g = np.interp(q[:, 1], y, r)
        return np.maximum((R - g) / np.sqrt(1 + np.interp(q[:, 1], y, s) ** 2) * min(1, squash), np.maximum(y[0] - q[:, 1], q[:, 1] - y[-1]))
    return d
def _smin(a, b, k): h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k / 4
def blend(k, *f):
    def d(p):
        o = f[0](p)
        for g in f[1:]: o = _smin(o, g(p), k)
        return o
    return d
def cut(f, *by, k=.004):
    """f without the shapes in by."""
    def d(p):
        o = f(p)
        for g in by: o = -_smin(-o, g(p), k)
        return o
    return d
def both(f, g, k=.004): return lambda p: -_smin(-f(p), -g(p), k)
def below(y): return lambda p: p[:, 1] - y
def above(y): return lambda p: y - p[:, 1]
def grow(f, r): return lambda p: f(p) - r
def shell(f, t): return lambda p: np.abs(f(p)) - t

@njit(cache=True)
def _collapse(V, F, want):
    """One pass of edge collapse with quadric error: cheapest edges first, never two that touch."""
    n = len(V); Q = np.zeros((n, 4, 4)); N = np.zeros((len(F), 3)); deg = np.zeros(n + 1, np.int64)
    for t in range(len(F)):
        a, b, c = V[F[t, 0]], V[F[t, 1]], V[F[t, 2]]; m = np.cross(b - a, c - a); l = np.sqrt((m * m).sum()) + 1e-20; m = m / l; N[t] = m
        pl = np.array([m[0], m[1], m[2], -(m * a).sum()])
        for i in range(3):
            deg[F[t, i] + 1] += 1
            for x in range(4):
                for y in range(4): Q[F[t, i], x, y] += pl[x] * pl[y] * l
    start = np.cumsum(deg); fill = start.copy(); ring = np.zeros(3 * len(F), np.int64)
    for t in range(len(F)):
        for i in range(3): ring[fill[F[t, i]]] = t; fill[F[t, i]] += 1
    E = np.zeros((len(F) * 3, 2), np.int64); cost = np.zeros(len(F) * 3); mid = np.zeros((len(F) * 3, 3)); e = 0
    for t in range(len(F)):
        for i in range(3):
            a, b = F[t, i], F[t, (i + 1) % 3]
            if a > b: continue
            q = Q[a] + Q[b]; best = 1e30; L = ((V[a] - V[b]) ** 2).sum()
            for w in (.5, 0., 1.):
                p = V[a] * (1 - w) + V[b] * w; h = np.array([p[0], p[1], p[2], 1.]); c = 0.
                for x in range(4):
                    for y in range(4): c += h[x] * q[x, y] * h[y]
                if c < best - 1e-16: best = c; mid[e] = p
            E[e, 0] = a; E[e, 1] = b; cost[e] = max(best, 0.) + 2e-3 * L * L; e += 1
    order = np.argsort(cost[:e]); used = np.zeros(n, np.bool_); to = np.arange(n); gone = 0; seen = np.zeros((2, n), np.int64)
    for o in order[:max(8, e // 3)]:
        if gone >= want: break
        a, b = E[o]
        if used[a] or used[b]: continue
        ok = True; shared = 0
        for v in (a, b):
            for j in range(start[v], start[v + 1]):
                t = ring[j]
                for i in range(3):
                    u = F[t, i]
                    if used[u]: ok = False
                    if u == a or u == b: continue
                    if v == b and seen[0, u] == o + 1 and seen[1, u] != o + 1: shared += 1
                    seen[0 if v == a else 1, u] = o + 1
        if not ok or shared != 2: continue
        for v in (a, b):
            for j in range(start[v], start[v + 1]):
                t = ring[j]
                if (F[t] == a).any() and (F[t] == b).any(): continue
                P = np.zeros((3, 3))
                for i in range(3): P[i] = mid[o] if F[t, i] == v else V[F[t, i]]
                m = np.cross(P[1] - P[0], P[2] - P[0]); l = np.sqrt((m * m).sum())
                if l < 1e-12 or (m * N[t]).sum() / l < .35: ok = False
        if not ok: continue
        for v in (a, b):
            for j in range(start[v], start[v + 1]): used[F[ring[j]]] = True
        V[a] = mid[o]; to[b] = a; gone += 1
    return to, gone
def simplify(V, F, tris):
    V = V.astype(np.float64)
    while len(F) > tris:
        to, gone = _collapse(V, F, min((len(F) - tris + 1) // 2, max(8, len(F) // 14)))
        if gone == 0: break
        F = to[F]; F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
    keep, inv = np.unique(F, return_inverse=True); return V[keep].astype(np.float32), inv.reshape(-1, 3)

def grad(f, p, e=.0015):
    g = np.stack([f(p + A(*(e * (i == j) for j in range(3)))) - f(p - A(*(e * (i == j) for j in range(3)))) for i in range(3)], 1) / (2 * e)
    return g, np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6)

class Body:
    def __init__(s, name, box): s.name, s.box, s.bones, s.flesh, s.parts, s.fields = name, box, [], [], [], []
    def bone(s, name, parent, at, to=None, r=.03):
        """to and r: the flesh round this bone, which decides what moves with it."""
        s.bones.append((name, parent, A(*at)))
        for p in s.parts: p['w'] = np.pad(p['w'], ((0, 0), (0, 1)))
        if to is not None: s.flesh.append((s.id(name), cone(at, to, r)))
    def id(s, name): return [b[0] for b in s.bones].index(name)
    def at(s, name): return s.bones[s.id(name)][2]
    def weights(s, v, bone, soft, only=None):
        w = np.zeros((len(v), len(s.bones)), np.float32)
        if bone: w[:, s.id(bone)] = 1; return w
        F = [f for f in s.flesh if only is None or s.bones[f[0]][0] in only]
        d = np.stack([f(v) for _, f in F], 1); e = np.exp(-(d - d.min(1, keepdims=True)) / soft)
        for i, (b, _) in enumerate(F): w[:, b] += e[:, i]
        return w / w.sum(1, keepdims=True)
    def add(s, f, color, tris, kind=CLOTH, bone=None, soft=.015, cell=None, edge=None, color2=(0, 0, 0), only=None, folds=None, shadow=True, dark=1.):
        """f: the shape. folds(p): metres pushed out along the surface, for cloth. edge(p) > 0 shows color2. dark < 1: less shadow in the corners, for a face."""
        g = f if folds is None else lambda p: f(p) - folds(p)
        lo, hi = map(lambda x: A(*x), s.box); big = max((hi - lo)) / 60
        def grid(lo, hi, c):
            n = np.maximum(np.ceil((hi - lo) / c).astype(int) + 1, 4); ax = [lo[i] + np.arange(n[i], dtype=np.float32) * c for i in range(3)]
            return np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3), n
        p, n = grid(lo, hi, big); near = p[g(p) < big * 1.2]
        assert len(near), 'nothing there'
        lo, hi = near.min(0) - big, near.max(0) + big; cell = cell or float(max((hi - lo)) / 70)
        p, n = grid(lo, hi, cell); vol = g(p).reshape(n)
        v, t, _, _ = marching_cubes(vol, 0.); v = v.astype(np.float32) * cell + lo; t = t.astype(np.int64)
        if np.einsum('ij,ij->i', v[t[:, 0]], np.cross(v[t[:, 1]], v[t[:, 2]])).sum() < 0: t = t[:, ::-1]
        v, t = simplify(v, t, tris)
        for _ in range(2): q, l = grad(g, v); v = v - np.clip(g(v)[:, None] / l, -cell, cell) * q / l
        q, l = grad(g, v)
        s.raw(v, q / l, t, color, kind, bone, soft, edge, color2, only, dark=dark)
        if shadow: s.fields.append(f)
    def raw(s, v, n, t, color, kind, bone=None, soft=.015, edge=None, color2=(0, 0, 0), only=None, place=None, dark=1.):
        v = np.asarray(v, np.float32); lc = lambda c: lin(c) if isinstance(c, str) else np.asarray(c, np.float32)
        c = lc(color(v)) if callable(color) else np.broadcast_to(lc(color), (len(v), 3))
        e = np.full(len(v), 0 if kind == KNIT else -1, np.float32) if edge is None else edge(v)
        s.parts.append(dict(v=v, v0=v, n=np.asarray(n, np.float32), t=np.asarray(t), c=c, k=np.full(len(v), kind, np.float32), e=np.column_stack([e, np.broadcast_to(lc(color2), (len(v), 3))]).astype(np.float32),
                            w=s.weights(v, bone, soft, only), rest=v if place is None else np.asarray(place, np.float32), dark=np.full(len(v), dark, np.float32)))
    def eye(s, bone, r, iris, slit=0., segs=14, rings=8, big=1.):
        """The picture of the eye (white, iris, pupil) is drawn in the shader from the place on the ball. big < 1: more iris."""
        c = s.at(bone); u = np.linspace(0, 2 * np.pi, segs, endpoint=False); th = np.linspace(0, np.pi * .62, rings)
        L = np.concatenate([[[0, 0, -1.]]] + [np.column_stack([np.cos(u) * np.sin(a), np.sin(u) * np.sin(a), -np.full(segs, np.cos(a))]) for a in th[1:]])
        t = [(0, 1 + i, 1 + (i + 1) % segs) for i in range(segs)]
        for j in range(rings - 2): a = 1 + j * segs; t += [q for i in range(segs) for q in ((a + i, a + i + segs, a + (i + 1) % segs), (a + (i + 1) % segs, a + i + segs, a + segs + (i + 1) % segs))]
        t = np.array(t); f = np.cross(L[t[:, 1]] - L[t[:, 0]], L[t[:, 2]] - L[t[:, 0]]); t = np.where((np.einsum('ij,ij->i', f, L[t[:, 0]]) < 0)[:, None], t[:, ::-1], t)
        s.raw(c + L * r, L, t, iris, EYE, bone, place=L * big, edge=lambda p: np.full(len(p), slit, np.float32))
    def lid(s, bone, r, color, line, kind=SKIN, low=-8, segs=14, rings=7, lower=False, dark=1.):
        """Half a shell on the eye's middle. Unturned it covers the eye down to `low` degrees; turned up it hides under the brow."""
        c = s.at(bone); a = np.linspace(0, np.pi, segs); b = np.linspace(np.radians(low), np.radians(112), rings); y = -1 if lower else 1
        L = np.array([[np.cos(x), np.sin(x) * np.sin(z) * y, -np.sin(x) * np.cos(z)] for z in b for x in a]); i = np.arange(rings - 1)[:, None] * segs + np.arange(segs - 1)
        t = np.concatenate([np.stack([i, i + 1, i + segs], -1).reshape(-1, 3), np.stack([i + 1, i + segs + 1, i + segs], -1).reshape(-1, 3)])
        f = np.cross(L[t[:, 1]] - L[t[:, 0]], L[t[:, 2]] - L[t[:, 0]]); t = np.where((np.einsum('ij,ij->i', f, L[t].mean(1)) < 0)[:, None], t[:, ::-1], t); w = np.repeat(np.linspace(1, -5, rings), segs).astype(np.float32)
        s.raw(c + L * r, L, t, color, kind, bone, edge=lambda p: w, color2=line, dark=dark)
    def spike(s, a, b, r, color, bone, kind=CLOTH, sides=3):
        """A thin pointed thing: a whisker."""
        a, b = A(*a), A(*b); d = (b - a) / np.linalg.norm(b - a); x = np.cross(d, A(0, 1, .01)); x /= np.linalg.norm(x); y = np.cross(d, x)
        u = np.arange(sides) * 2 * np.pi / sides; n = np.cos(u)[:, None] * x + np.sin(u)[:, None] * y
        t = [(i, sides, (i + 1) % sides) for i in range(sides)]; v = np.concatenate([a + n * r, b[None]]); f = np.cross(v[sides] - v[0], v[1] - v[0]) @ n[0]
        s.raw(v, np.concatenate([n, d[None]]), t if f > 0 else [q[::-1] for q in t], color, kind, bone)

    def big(s, bone, k, move=(0, 0, 0)):
        """Make this part and everything that hangs on it k times bigger. Call it last, before save."""
        kin = [bone]; c = s.at(bone).copy()
        for n, q, _ in s.bones: kin += [n] if q in kin else []
        m = A(*move); s.bones = [(n, q, c + (a - c) * k + m if n in kin else a) for n, q, a in s.bones]; i = [s.id(n) for n in kin]
        for p in s.parts: w = p['w'][:, i].sum(1, keepdims=True); p['v'] = (p['v'] + ((p['v'] - c) * (k - 1) + m) * w).astype(np.float32)

    def short(s, top, k):
        """Shorter legs: everything below `top` k times as high. Call it last, before save."""
        f = lambda y: np.where(y < top, y * k, y - top * (1 - k)); s.bones = [(n, q, A(a[0], f(a[1]), a[2])) for n, q, a in s.bones]
        for p in s.parts: p['v'] = np.column_stack([p['v'][:, 0], f(p['v'][:, 1]), p['v'][:, 2]]).astype(np.float32)

    def save(s, reach=.05):
        P = s.parts; v = np.concatenate([p['v'] for p in P]); n = np.concatenate([p['n'] for p in P]); w = np.concatenate([p['w'] for p in P]); rest = np.concatenate([p['rest'] for p in P])
        o = np.cumsum([0] + [len(p['v']) for p in P]); t = np.concatenate([p['t'] + o[i] for i, p in enumerate(P)]).astype(np.uint32)
        world = lambda q: np.min([f(q) for f in s.fields], 0); ao = np.ones(len(v), np.float32); at0 = np.concatenate([p['v0'] for p in P])
        for h, a in ((reach * .25, .35), (reach * .6, .35), (reach, .3)): ao -= a * np.clip(1 - np.maximum(world(at0 + n * h), 0) / h, 0, 1)
        ao = 1 - (1 - ao) * np.concatenate([p['dark'] for p in P])
        rgba = np.clip(np.column_stack([np.concatenate([p['c'] for p in P]), ao]) * 255 + .5, 0, 255).astype(np.uint8)
        w = np.pad(w, ((0, 0), (0, max(0, 4 - w.shape[1])))); four = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, four, 1); four = four * (ww > 0); ww = (ww / ww.sum(1, keepdims=True)).astype(np.float32)
        k = np.concatenate([p['k'] for p in P]); e = np.concatenate([p['e'] for p in P]); blob = bytearray(); views, acc = [], []
        def put(a, typ, comp, target=None, **more):
            a = np.ascontiguousarray(a); views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, **(dict(target=target) if target else {}))); blob.extend(a.tobytes()); blob.extend(b'\0' * (-len(blob) % 4))
            acc.append(dict(bufferView=len(views) - 1, componentType=comp, count=len(a), type=typ, **more)); return len(acc) - 1
        at = dict(POSITION=put(v, 'VEC3', 5126, 34962, min=v.min(0).tolist(), max=v.max(0).tolist()), NORMAL=put(n, 'VEC3', 5126, 34962), COLOR_0=put(rgba, 'VEC4', 5121, 34962, normalized=True),
                  TEXCOORD_0=put(rest[:, :2], 'VEC2', 5126, 34962), TEXCOORD_1=put(np.column_stack([rest[:, 2], k]), 'VEC2', 5126, 34962), TEXCOORD_2=put(e[:, :2], 'VEC2', 5126, 34962), TEXCOORD_3=put(e[:, 2:], 'VEC2', 5126, 34962),
                  JOINTS_0=put(four.astype(np.uint8), 'VEC4', 5121, 34962), WEIGHTS_0=put(ww, 'VEC4', 5126, 34962))
        ind = put(t.ravel(), 'SCALAR', 5125, 34963); names = [b[0] for b in s.bones]
        inv = np.tile(np.eye(4, dtype=np.float32), (len(s.bones), 1, 1)); inv[:, 3, :3] = -np.array([b[2] for b in s.bones]); ib = put(inv.reshape(-1, 16), 'MAT4', 5126)
        nodes = [dict(name=b, translation=[float(x) for x in (a - (s.at(q) if q else 0))]) for b, q, a in s.bones]
        for i, (_, q, _) in enumerate(s.bones):
            if q: nodes[names.index(q)].setdefault('children', []).append(i)
        nodes.append(dict(name='Shape', mesh=0, skin=0)); roots = [i for i, b in enumerate(s.bones) if not b[1]]
        j = json.dumps(dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=roots + [len(nodes) - 1])], nodes=nodes, skins=[dict(joints=list(range(len(names))), inverseBindMatrices=ib, skeleton=roots[0])],
            meshes=[dict(name=s.name, primitives=[dict(attributes=at, indices=ind, material=0)])], materials=[dict(name=PAINT)], accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(blob))])).encode(); j += b' ' * (-len(j) % 4)
        with open(OUT + s.name + '.glb', 'wb') as f:
            f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(blob))); f.write(struct.pack('<II', len(j), 0x4E4F534A) + j); f.write(struct.pack('<II', len(blob), 0x004E4942) + bytes(blob))
        print(f'{s.name}: {len(t)} triangles, {len(v)} points, {len(names)} bones')
