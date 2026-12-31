"""Bakes what the world scene needs from the valley shape. Run after tools/valley.py:  "$PY" tools/nature.py [place] [flow] [maps] [ripples] [textures=folder]
art/nature/trees.*     where every tree stands (kinds: TREES below), see write()
art/nature/stones.*    the same for boulders, crags and path slabs (kinds: STONES below)
art/nature/flow.png    river water in river space, z across the page, 0.25 m a pixel: r sideways speed, g speed, b foam, a streaks
art/nature/colour.png  ground colour (what you see from far, and the tint of grass), alpha = open sky
art/nature/bumps.png   ground normal x z up (Godot needs all three to make the smaller copies for far away)
art/nature/way.png     r signed metres from the middle of a road / 12 + .5, g metres from a footpath / 6, b gravel over .35, snow under .25, a crop height
art/nature/crops.png   which of five crops grows on a terrace, 0 none: the seasons paint and grow them (data/seasons.json "fields")
art/nature/horizon.png how high the mountains stand (sine) looking to compass 105, 150, 190 and 215 (the sun's path): the sun hides behind them"""
import json, os, re, sys, numpy as np
from numba import njit, prange
from scipy.ndimage import gaussian_filter, zoom
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import valley as V
from valley import N, H, fade, fbm, curve, nearest, at
OUT = 'art/nature/'
TREES = ['broad1', 'broad2', 'broad3', 'oak', 'pine1', 'pine2', 'rhododendron', 'bamboo', 'dead']
STONES = ['boulder1', 'boulder2', 'boulder3', 'crag1', 'crag2', 'crag3', 'slab1', 'slab2', 'slab3']

def load():
    h = np.fromfile('art/ground/height.bin', 'f4').reshape(N, N).astype(np.float64)
    k = np.asarray(Image.open('art/ground/kinds.png')) / 255.; r = np.asarray(Image.open('art/ground/river.png').convert('RGB')) / 255.
    return h, k, r, json.load(open('data/world.json'))
def pick(a, x, z): return a[np.clip(np.asarray(z) + H, 0, N - 1).astype(int), np.clip(np.asarray(x) + H, 0, N - 1).astype(int)]
def jitter(step, rng):
    g = np.arange(-H + step, H - step, step); x, z = np.meshgrid(g, g); return (x + rng.uniform(-.46, .46, x.shape) * step).ravel(), (z + rng.uniform(-.46, .46, x.shape) * step).ravel()
def lines(world, which): return np.concatenate([np.array(p)[:, [0, 2]] for p in (world[which].values() if isinstance(world[which], dict) else world[which])])
def write(path, rows):
    """rows: x y z yaw scale kind tint. The file holds them ready for the graphics card: place and turn (3 x 4), then tint, scale, 0, kind; sorted by 32 m square and kind.
    The .cells file says where each square starts: square x, square z, kind, first row, number of rows"""
    x, y, z, yaw, scale, kind, tint = np.asarray(rows, float).T; cx, cz = np.floor(x / 32), np.floor(z / 32); o = np.lexsort((kind, cx, cz)); c, s = np.cos(yaw) * scale, np.sin(yaw) * scale; n = 0 * x
    np.column_stack([c, n, s, x, n, scale, n, y, -s, n, c, z, tint, scale, n, kind])[o].astype(np.float32).tofile(OUT + path + '.bin')
    key = np.column_stack([cx, cz, kind])[o].astype(np.int32); first = np.flatnonzero(np.r_[True, (np.diff(key, axis=0) != 0).any(1)]); np.column_stack([key[first], first, np.diff(np.r_[first, len(o)])]).astype(np.int32).tofile(OUT + path + '.cells'); print(path, len(o), 'in', len(first), 'groups')

def keep_clear(x, z, world, homes=11., places=13., yard=27., road=5.2, path=2.4):
    """False where people live, walk or drive, and where the other phases build"""
    from scipy.spatial import cKDTree
    p = np.column_stack([x, z]); ok = np.hypot(x - 326, z - 122) > yard
    ok &= cKDTree(lines(world, 'roads')).query(p)[0] > road; ok &= cKDTree(lines(world, 'paths')).query(p)[0] > path
    ok &= cKDTree(np.array([[o['x'], o['z']] for o in world['homes']])).query(p)[0] > homes
    for k, (a, _, b) in world['places'].items(): ok &= np.hypot(x - a, z - b) > (V.CLEAR.get(k, places) if places > 6 else min(places, V.CLEAR.get(k, places)) if k != 'market' else 26)
    for (x0, _, z0), (x1, _, _) in world['bridges'].values(): ok &= ~((abs(z - z0) < 9) & (x > x1 - 14) & (x < x0 + 14))
    return ok

def from_boxes(x, z, world):
    """metres to the nearest floor or wall, minus inside, 6 at most. data/clear.json (village) plus the house with its porch, and a metre round Hari's wheel and Dolma's loom, where people sit and work"""
    work = [[float(v) for v in re.search(rf'name="{n}" type="Marker3D".*\n.*, (\S+), \S+, (\S+)\)', open('scenes/people.tscn', encoding='utf8').read()).groups()] + [0, 1., 1.] for n in ('potters_wheel', 'loom')]
    a, _, b = world['house'][:3]; best = np.full(np.shape(x), 6.); X, Z = np.ravel(x), np.ravel(z); out = best.ravel()
    for cx, cz, yaw, w, d in json.load(open('data/clear.json')) + [[a + 4.3, b - 6.5, 0, 6.7, 6.5]] + work:
        i = np.flatnonzero((abs(X - cx) < w + d + 6) & (abs(Z - cz) < w + d + 6)); p, q, c, s = X[i] - cx, Z[i] - cz, np.cos(yaw), np.sin(yaw); u, v = abs(p * c - q * s) - w, abs(p * s + q * c) - d
        out[i] = np.minimum(out[i], np.hypot(np.maximum(u, 0), np.maximum(v, 0)) + np.minimum(np.maximum(u, v), 0))
    return out.reshape(np.shape(x))
def not_beside_the_road(x, z):
    """False on the small places of data/roadside.json"""
    return np.all([np.hypot(x - o['x'], z - o['z']) > o['room'] for o in json.load(open('data/roadside.json'))], 0)
def in_the_way(x, z, scale, kind, h, world):
    """True for a tree that would hide a lamp from the star seat on the roof"""
    tall = np.array([9.5, 8.5, 9., 11., 14., 13., 5.5, 9., 8.])[kind] * scale + 1; wide = np.array([3.4, 3.2, 3., 4.2, 2.2, 2.1, 2.4, 1.6, .4])[kind] * scale * .8 + .5; y = at(h, x, z); out = np.zeros(len(x), bool); e = np.array(world['star_seat'])
    for _, *lamp in json.load(open('data/lamps.json')) + [[0, *world['cat_stone']]]:
        d = np.array(lamp) + (0, .4, 0) - e; L = np.hypot(d[0], d[2])
        if L < 30: continue
        q = np.linspace(.04, .985, 400); line = e + q[:, None] * d; d[1] += max(0, ((at(h, line[:, 0], line[:, 2]) - line[:, 1]) / q).max() + .5)          # behind a hill its light hangs higher (scripts/lamp.gd)
        u = d[[0, 2]] / L; a = (x - e[0]) * u[0] + (z - e[2]) * u[1]; side = abs((z - e[2]) * u[0] - (x - e[0]) * u[1]); line = e[1] + d[1] * a / L
        out |= (a > 4) & (a < L - 3) & (side < wide) & (line < y + tall) & (line > y + tall * .28)
    print(out.sum(), 'trees left out, so that every lamp is seen from the roof'); return ~out
def place():
    h, k, r, world = load(); rng = np.random.default_rng(4); gy, gx = np.gradient(gaussian_filter(h, 1)); steep = np.hypot(gx, gy); P = world['places']
    def patch(x, z, size, seed): return fbm(x / size, z / size, 3, seed)
    x, z = jitter(6.0, rng); f = pick(k[..., 2], x, z); y = at(h, x, z); u = rng.random(len(x))
    near = lambda name, a=x, b=z: np.hypot(a - P[name][0], b - P[name][2])
    dense = np.where((abs(x) < 780) & (abs(z) < 780), 1, .62)                                          # the outer slopes are only looked at from far away
    ok = (f > .35) & (u < fade((f - .3) * 2) * dense) & keep_clear(x, z, world); x, z, y, u = x[ok], z[ok], y[ok], rng.random(ok.sum())
    high = fade((y + (patch(x, z, 90, 61) - .5) * 170 - 165) / 60); kind = np.where(u < high * .85, np.where(rng.random(len(x)) < .5, 4, 5), rng.choice([0, 1, 2, 3], len(x), p=[.34, .28, .28, .10]))
    red = fade(1 - near('rhododendrons', x, z) / 130) * .8 + fade((patch(x, z, 60, 71) - .62) * 9) * .45 + .05; kind = np.where(rng.random(len(x)) < red, 6, kind)
    cane = fade(1.5 - near('bamboo', x, z) / 42) + fade((patch(x, z, 48, 81) - .71) * 14) * (y < 130) * .9; kind = np.where(rng.random(len(x)) < cane, 7, kind); kind = np.where(rng.random(len(x)) < .012, 8, kind)
    # trees that stand alone: on the banks of the terraces, in the pastures
    a, b = jitter(17., rng); ka = pick(k, a, b); s = pick(steep, a, b); lone = (ka[:, 2] < .3) & (ka[:, 3] < .3) & (pick(r[..., 0], a, b) < .1) & (s < 1.) & (at(h, a, b) < 380) & keep_clear(a, b, world, 12, 15, 30, 5.5, 3)
    lone &= rng.random(len(a)) < np.where(ka[:, 0] > .5, .26, .30); a, b = a[lone], b[lone]; q = rng.choice([0, 1, 2, 3, 4, 6, 6, 7], len(a), p=[.2, .16, .14, .08, .08, .14, .14, .06])
    x, z, kind = np.r_[x, a], np.r_[z, b], np.r_[kind, q]; scale = rng.uniform(.78, 1.22, len(x)) * np.where(rng.random(len(x)) < .12, .62, 1.)
    write('trees', np.column_stack([x, at(h, x, z) - .12, z, rng.uniform(0, 2 * np.pi, len(x)), scale, kind, rng.random(len(x))])[(from_boxes(x, z, world) > 1.5) & not_beside_the_road(x, z) & in_the_way(x, z, scale, kind, h, world)])
    # stones: river boulders, crags on the slopes, slabs on the footpaths
    R = np.array(world['river']); rows = []
    def add(x, z, size, kind, sink=.25): rows.append(np.column_stack([x, at(h, x, z) - size * sink, z, rng.uniform(0, 2 * np.pi, len(x)), size, kind, rng.random(len(x))]))
    n = 9000; zz = rng.uniform(-1000, 1010, n); i = (zz + 1100).astype(int); fast, w = V.FAST[i], V.RW[i]; d = rng.uniform(-1.5, 1.5, n); edge = np.exp(-((abs(d) - 1.05) / .22) ** 2)
    ok = rng.random(n) < (.10 + .62 * fast) * (.35 + edge) ; ok &= ~((abs(zz - 58) < 3) | (abs(zz - 338) < 5) | (abs(zz - 630) < 5) | (abs(zz + 500) < 6)); ok &= ~((zz < -596) & (zz > -616)) & ~((zz < -940) & (zz > -958))
    zz, d, w, fast = zz[ok], d[ok], w[ok], fast[ok]; xx = V.river(V.RX, zz) + d * w / V.river(V.LEAN, zz); size = np.clip(rng.pareto(2.1, len(zz)) * .34 + .26, 0, 2.1) * (1 + .35 * fast); big = rng.random(len(zz)) < .10 * fade((fast - .25) * 3); size[big] = rng.uniform(1.5, 3.1, big.sum()); add(xx, zz, size, rng.integers(0, 3, len(zz)), .28)
    np.save('build/tmp/boulders.npy', np.column_stack([zz, d * w, size]))
    a, b = jitter(2.7, rng); g = pick(r[..., 0], a, b); ok = (g > .5) & (pick(r[..., 1], a, b) < .02) & (rng.random(len(a)) < .30) & keep_clear(a, b, world, 10, 5, 27, 4, 1.8); a, b = a[ok], b[ok]; add(a, b, np.clip(rng.pareto(2.6, len(a)) * .22 + .16, 0, 1.3), rng.integers(0, 3, len(a)), .3)
    a, b = jitter(12., rng); s = pick(steep, a, b); ok = rng.random(len(a)) < np.where(s > .75, .34, .10) * (1 - .8 * pick(k[..., 0], a, b)); ok &= (pick(r[..., 0], a, b) < .1) & keep_clear(a, b, world, 11, 12, 27, 4.6, 2.2); a, b = a[ok], b[ok]
    add(a, b, np.clip(rng.pareto(2.2, len(a)) * .5 + .35, 0, 3.4) * (1 + .5 * (s[ok] > .75)), rng.integers(3, 6, len(a)), .22)
    for number, path in enumerate(world['paths']):                                                                       # uneven slabs, two abreast, turned at random
        c = curve(np.array(path)[:, [0, 2]], .62); t = np.gradient(c, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
        for side in (-.36, .36): m = len(c); q = c + np.column_stack([-t[:, 1], t[:, 0]]) * (side + rng.normal(0, .11, m))[:, None] + rng.normal(0, .09, (m, 2)); o = (rng.random(m) < .88) & (pick(r[..., 1], q[:, 0], q[:, 1]) < .01) & (pick(k[..., 1], q[:, 0], q[:, 1]) < .8) & ~((number == 1) & (q[:, 1] > 49.6) & (q[:, 1] < 61.2)); add(q[o, 0], q[o, 1], rng.uniform(.50, .84, m)[o], rng.integers(6, 9, m)[o], .035)
    rows = np.concatenate(rows); write('stones', rows[from_boxes(rows[:, 0], rows[:, 2], world) > rows[:, 4] * .5])          # the player lays the missing slabs of path 1 on the first day

# ---- the river: water finds its way round every boulder
@njit(parallel=True, cache=True)
def _solve(psi, hold, k, rounds):
    m, n = psi.shape
    for _ in range(rounds):
        for red in (0, 1):
            for j in prange(1, m - 1):
                for i in range(1 + (j + red) % 2, n - 1, 2):
                    if hold[j, i]: continue
                    a = k[j, i - 1] + k[j, i]; b = k[j, i + 1] + k[j, i]; c = k[j - 1, i] + k[j, i]; d = k[j + 1, i] + k[j, i]
                    new = (a * psi[j, i - 1] + b * psi[j, i + 1] + c * psi[j - 1, i] + d * psi[j + 1, i]) / (a + b + c + d); psi[j, i] += 1.75 * (new - psi[j, i])
@njit(parallel=True, cache=True)
def _trail(u, v, src, noise, steps, keep):
    """walk upstream from every pixel and gather the foam and the streaks that would drift here"""
    m, n = u.shape; foam = np.zeros((m, n), np.float32); lic = np.zeros((m, n), np.float32)
    for j in prange(m):
        for i in range(n):
            x, y = float(i), float(j); a = 1.; f = 0.; l = 0.; w = 0.
            for s in range(steps):
                p, q = int(x), int(y)
                if not (0 <= p < n and 0 <= q < m): break
                f += src[q, p] * a; l += noise[q, p] * a; w += a; a *= keep; sp = np.sqrt(u[q, p] ** 2 + v[q, p] ** 2) + 1e-3; x -= u[q, p] / sp; y -= v[q, p] / sp
            foam[j, i] = f; lic[j, i] = l / max(w, 1e-6)
    return foam, lic
def flow():
    cell = .25; m, n = 8192, 128; zz = (np.arange(m) + .5) * cell - H; dd = (np.arange(n) + .5) * cell - 16; I = np.clip(zz + 1100, 0, 2199); g = lambda a: np.interp(I, np.arange(2200), a)
    h, k, r, world = load(); x = g(V.RX)[:, None] + dd[None] / g(V.LEAN)[:, None]; z = np.broadcast_to(zz[:, None], x.shape); depth = g(V.RY)[:, None] - at(h, x, z)
    stone = np.zeros((m, n), bool); lee = np.zeros((m, n))
    for bz, bd, size in np.load('build/tmp/boulders.npy'):
        if abs(bd) > 15: continue                                                                     # it lies on the bank, outside the page
        j, i, q = (bz + H) / cell, (bd + 16) / cell, size * .62 / cell; J, I0 = np.ogrid[max(0, int(j - q - 2)):min(m, int(j + q * 5 + 12)), max(0, int(i - q - 4)):min(n, int(i + q + 5))]; s = np.s_[J[0, 0]:J[-1, 0] + 1, I0[0, 0]:I0[0, -1] + 1]
        e = np.hypot(J - j, I0 - i); stone[s] |= e < q; edge = np.exp(-((e - q - .8) / 1.6) ** 2) * (J > j - q * .6); lee[s] = np.maximum(lee[s], edge * min(1, size))
    land = depth < .02; dry = np.convolve((~land).sum(1) < 14, np.ones(49), 'same') > 0; land[dry] &= (abs(dd)[None] > g(V.RW)[:, None] * .5)[dry]; land &= abs(dd)[None] > .6     # falls and gravel bars: water always gets through
    side = np.maximum(depth, .05) * (1 - land * .97); total = np.maximum(np.cumsum(np.where(land, 0, side), 1), 1e-3); psi = (total / total[:, -1:]).astype(np.float64)
    # both banks are fixed; every island and boulder gets the one streamline that would have passed through it
    from scipy.ndimage import label, mean
    land[:, [0, -1]] = True; L, c = label(land); left, right = np.unique(L[:, 0]), np.unique(L[:, -1]); assert not np.intersect1d(left, right).size, ('the banks must not touch', zz[[np.flatnonzero((L == q).any(1))[[0, -1]] for q in np.intersect1d(left, right)]])
    level = np.asarray(mean(psi, L, np.arange(c + 1))); level[left] = 0; level[right] = 1; psi[land] = level[L][land]
    S, c = label(stone & ~land); psi[S > 0] = np.asarray(mean(psi, S, np.arange(c + 1)))[S][S > 0]; hold = land | stone; hold[[0, -1]] = True; psi = np.ascontiguousarray(psi); _solve(psi, hold, 1 / np.maximum(depth, .12), 500)
    area = np.maximum(depth, .12); Q = 5.5; v = np.gradient(psi, cell, axis=1) * Q / area; u = -np.gradient(psi, cell, axis=0) * Q / area; fast = g(V.FAST)[:, None]; v = np.clip(v * (1 + .5 * fast), 0, 4); u = np.clip(u, -3, 3); v[land] = np.maximum(v[land], .15)
    rng = np.random.default_rng(1); noise = gaussian_filter(rng.random((m, n)), .8); noise = (noise - noise.min()) / np.ptp(noise); churn = fbm(z / 2.2, dd[None] / 1.6 + 0 * z, 4, 91)
    src = lee * (.10 + .5 * fade((v - .5) / 1.2)) + fade((churn - .62 + .16 * fast) * 9) * fast * .055 + (abs(depth - .06) < .07) * .035; src[land] = 0
    foam, lic = _trail(u, v, src.astype(np.float32), noise.astype(np.float32), 90, .955); lic = np.clip((lic - lic.mean()) / (lic.std() * 5) + .5, 0, 1); foam = 1 - np.exp(-foam * .9); foam = gaussian_filter(foam, .6)
    Image.fromarray((np.clip(np.stack([u / 6 + .5, v / 4, foam, lic], -1), 0, 1) * 255).astype(np.uint8).transpose(1, 0, 2), 'RGBA').save(OUT + 'flow.png'); print('flow: fastest', v.max().round(1), 'm/s, mean', v[~land].mean().round(2), 'foam', foam[~land].mean().round(2))

# ---- maps of the whole valley, one pixel a metre
@njit(parallel=True, cache=True)
def _horizon(h, cell, dx, dz, reach):
    n = h.shape[0]; out = np.zeros((n, n), np.float32)
    for j in prange(n):
        for i in range(n):
            best = 0.; s = 2.
            while s * cell < reach:
                p, q = i + dx * s, j + dz * s
                if not (0 <= p < n - 1 and 0 <= q < n - 1): break
                a, b = int(p), int(q); f, g = p - a, q - b; y = (h[b, a] * (1 - f) + h[b, a + 1] * f) * (1 - g) + (h[b + 1, a] * (1 - f) + h[b + 1, a + 1] * f) * g; t = (y - h[j, i]) / (s * cell); best = max(best, t); s *= 1.012; s += .5
            out[j, i] = best / np.sqrt(1 + best * best)
    return out
def srgb(c): c = np.clip(c, 0, 1); return np.where(c < .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)
def lin(*c): return (np.array(c) / 255.) ** 2.2
def signed(P):
    """metres from the middle of a line; plus on its right, minus on its left"""
    D = np.full((N, N), 6.); S = np.ones((N, N))
    for p in P:
        c = curve(np.array(p)[:, [0, 2]], .4); d, j = nearest(c, N, 7.); t = np.gradient(c, axis=0); x, z = np.meshgrid(np.arange(N) - H, np.arange(N) - H); s = np.sign(t[j, 0] * (z - c[j, 1]) - t[j, 1] * (x - c[j, 0])); w = d < D; D[w] = d[w]; S[w] = s[w]
    return D, S
def facets(h):
    """the valley as if cut with a knife: one flat face per triangle, small beside the paths, broad on the mountain walls. Returns face number per pixel, slope x z, mean height and a random number per face"""
    from scipy.spatial import Delaunay
    rng = np.random.default_rng(8); x, z = jitter(6.5, rng); far = (abs(x / 1000) ** 4 + abs(z / 1000) ** 4) ** .25; gy, gx = np.gradient(gaussian_filter(h, 3)); s = pick(np.hypot(gx, gy), x, z)
    keep = rng.random(len(x)) < np.where(far > .86, .05, np.where(far > .80, .16, np.where(s > .9, .30, 1.))); P = np.concatenate([np.column_stack([x, z])[keep], [(-1030, -1030), (1030, -1030), (-1030, 1030), (1030, 1030)]])
    D = Delaunay(P); y = at(gaussian_filter(h, 1.2), P[:, 0], P[:, 1]); X, Z = np.meshgrid(np.arange(N) - H + 0., np.arange(N) - H + 0.); face = np.concatenate([D.find_simplex(np.column_stack([X[i:i + 64].ravel(), Z[i:i + 64].ravel()])) for i in range(0, N, 64)]).reshape(N, N)
    a, b, c = P[D.simplices].transpose(1, 0, 2); ya, yb, yc = y[D.simplices].T; u, v = b - a, c - a; det = u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0]; sx = ((yb - ya) * v[:, 1] - (yc - ya) * u[:, 1]) / det; sz = ((yc - ya) * u[:, 0] - (yb - ya) * v[:, 0]) / det
    return face, sx, sz, (ya + yb + yc) / 3, rng.random(len(ya)), P[D.simplices].mean(1)
def maps():
    h, k, r, world = load(); x, z = np.meshgrid(np.arange(N) - H + 0., np.arange(N) - H + 0.); gy, gx = np.gradient(h); steep = np.hypot(gx, gy)
    face, fx, fz, fy, dice, mid = facets(h); fs = np.hypot(fx, fz); road, side = signed(world['roads'].values()); path, _ = signed(world['paths']); wob = (fbm(x / 9, z / 9, 2, 103) - .5) * 5; m = world['places']['market']; path = np.clip(np.minimum(np.minimum(path, np.minimum(np.hypot(x - m[0], z - m[2]) - 13, np.hypot(x + 247.5, z - 64.5) - 5.5) + wob * .3), np.minimum(from_boxes(x, z, world) + .6, np.minimum(np.maximum(np.hypot(x + 646, z - 80) - 6, 1.6), np.maximum(np.hypot((x + 646) / .6, z - 80) - 4, .9)))), 0, 6); g = r[..., 0]; field = k[..., 0]
    # plants keep .95 m from a path (carpet.gdshader), so .35 m from the walls and floors in from_boxes; bushes 1.75 m, so none grow round the wing, and the ground under it is worn (scenes/paraglider.tscn)
    # light falls on flat faces; roads, fields and the river bed stay smooth
    cut = np.clip(fade((steep - .12) / .22), .25, 1) * (1 - fade((5.5 - road) / 3)) * (1 - fade((2.5 - path) / 1.5)) * (1 - field) * (1 - g); far = (abs(x / 1000) ** 4 + abs(z / 1000) ** 4) ** .25; cut = np.maximum(cut, fade((far - .80) / .05))
    nx, nz = gx * (1 - cut) + fx[face] * cut, gy * (1 - cut) + fz[face] * cut; l = 1 / np.sqrt(1 + nx * nx + nz * nz)
    Image.fromarray((np.clip(np.stack([-nx * l, -nz * l, l], -1) * .5 + .5, 0, 1) * 255).round().astype(np.uint8)).save(OUT + 'bumps.png')
    low = gaussian_filter(h, 1.5)[::4, ::4].copy(); compass = lambda a: (np.sin(np.radians(a)), -np.cos(np.radians(a))); hor = np.stack([_horizon(low, 4., *compass(a), 1900.) for a in (105, 150, 190, 215)], -1)
    Image.fromarray((np.clip(hor, 0, 1) * 255).astype(np.uint8), 'RGBA').save(OUT + 'horizon.png')
    near = h[::2, ::2].copy(); sky = 1 - np.mean([_horizon(near, 2., *compass(a), 60.) for a in range(0, 360, 30)], 0); sky = zoom(sky, 2, order=1); sky = np.clip(sky / np.percentile(sky, 90), 0, 1)
    n1, n2 = fbm(x / 90, z / 90, 3, 101), fbm(x / 17, z / 17, 2, 102); mix = lambda a, b, w: a * (1 - w[..., None]) + b * w[..., None]; one = np.ones((N, N, 3)); m1 = fbm(mid[:, 0] / 90, mid[:, 1] / 90, 3, 101); tone = lambda *c: np.array(c)[np.digitize(dice, np.arange(1, len(c)) / len(c))][face]
    # a few flat colours with clean borders
    meadow = tone(lin(136, 158, 74), lin(126, 150, 70), lin(146, 164, 80)); dry = tone(lin(182, 172, 92), lin(174, 164, 88)); c = mix(meadow, dry, fade((n1 - .54) * 14)); wood = tone(lin(92, 116, 66), lin(84, 108, 62), lin(100, 118, 66)); c = mix(c, wood, fade((k[..., 2] - .42) * 6))
    step = np.floor(h / 1.7 + .12); cut_ = np.floor((x * .5 + z * .86) / 34 + (n1 - .5) * 3 + step * .37); p = np.sin(step * 127.1 + cut_ * 311.7) * 43758.5453; p -= np.floor(p)
    crop = np.select([p < .42, p < .62, p < .76, p < .88], [0, 1, 2, 3], 4); C = np.array([lin(140, 172, 76), lin(214, 186, 122), lin(200, 170, 108), lin(108, 150, 78), lin(172, 122, 84)]); tall = np.array([.7, .2, .16, .5, .06])[crop]; bank = fade((steep - .55) / .2); c = mix(c, mix(C[crop], lin(112, 124, 66) * one, bank), fade((field - .45) * 7)); Image.fromarray(((crop + 1) * ((field > .5) & (bank < .5))).astype(np.uint8)).save(OUT + 'crops.png')
    # rock: a warm and a cool stone in broad beds; snow lies on whole faces, more of it the higher you look
    bed = fbm((fy + mid[:, 0] * .2) / 26., m1 * 3, 2, 111); stone = np.where((bed > .5)[:, None], lin(176, 146, 132), lin(148, 128, 136)) * (.92 + .16 * dice[:, None]); high = np.where((fbm(mid[:, 0] / 60, fy / 90, 2, 113) > .52)[:, None], lin(150, 142, 160), lin(128, 124, 150)) * (.92 + .16 * dice[:, None]); up = fade((fy - 380 + (m1 - .5) * 200) / 160)[:, None]; stone = stone * (1 - up) + high * up
    white = (fs < .75 + np.clip((fy - 430) / 260, -1, 3.2) + (dice - .5) * .9) & (fy > 400 + (m1 - .5) * 160); snow = white[face] * fade((far - .78) / .02); bare = np.maximum(fade((fs[face] - .92) / .06) * (1 - field), fade((far - .84) / .02) * (steep > .7)); c = mix(c, stone[face], bare); c = mix(c, lin(238, 240, 248) * one, snow); drift = fbm((x * .9 + z * .44) / 9, (z * .9 - x * .44) / 60, 3, 121)[..., None]; c = mix(c, lin(198, 209, 232) * (.74 + .5 * drift), fade((k[..., 3] - .5) * 8))        # the wind has combed the snow
    c = mix(c, tone(lin(202, 190, 178), lin(190, 180, 172)), fade((g - .5) * 5)); wetline = gaussian_filter((r[..., 1] > .004).astype(float), 1.1); c = mix(c, lin(132, 128, 122) * one, fade(wetline * 3.4) * fade((g - .4) * 4))
    dirt = mix(lin(214, 158, 108) * one, lin(200, 142, 98), fade((n2 - .5) * 8)); verge = mix(dirt, lin(172, 164, 92), fade((.36 - road) / .16)); c = mix(c, lin(188, 160, 100) * one, fade((3.3 - road + (n2 - .5)) / .5) * .7); c = mix(c, verge, fade((2.1 - road + (n2 - .5) * .7) / .5))
    c = mix(c, lin(206, 184, 150) * one, fade((1.5 - path + (n2 - .5) * .4) / .9) * .75 * (1 - fade(g * 2)));
    rows = np.fromfile(OUT + 'trees.bin', np.float32).reshape(-1, 16); shade = np.zeros((N, N)); np.add.at(shade, (np.clip(rows[:, 11] + H, 0, N - 1).astype(int), np.clip(rows[:, 3] + H, 0, N - 1).astype(int)), rows[:, 13]); shade = np.exp(-gaussian_filter(shade, 2.2) * 14)
    Image.fromarray((np.dstack([srgb(c), np.clip(sky ** 1.4 * (.45 + .55 * shade), .12, 1)]) * 255).round().astype(np.uint8), 'RGBA').save(OUT + 'colour.png')
    Image.fromarray((np.clip(np.stack([road * side / 12 + .5, path / 6, np.where(g > .35, g, .25 * (k[..., 3] > .5)), field * tall * (1 - bank)], -1), 0, 1) * 255).round().astype(np.uint8), 'RGBA').save(OUT + 'way.png'); print('maps done,', len(fx), 'faces')
    s = np.clip(.62 + (-nx * -.2 + nz * .75) * l, .25, 1.3)[..., None]; Image.fromarray((np.clip(srgb(c * s), 0, 1) * 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS).save('build/tmp/map.png')

def textures(src):
    """near detail for the ground, as strips of tiles: colour divided by its own average (so colour.png decides the hue). src: folder with the Poly Haven rock and pebbles"""
    T = [('art/tex', 'leafy_grass'), ('art/tex', 'forest_leaves_03'), ('art/tex', 'red_dirt_mud_01'), ('art/tex', 'dirt'), (src, 'ganges_river_pebbles'), (src, 'rock_face_03'), ('art/tex', 'snow_02')]; A = []; S = 1024
    for d, n in T:
        im = lambda m, mode: np.asarray(Image.open(f'{d}/{n}_{m}.jpg').convert(mode).resize((S, S), Image.LANCZOS)) / 255.
        c = im('diff', 'RGB') ** 2.2; grey = c.mean(-1, keepdims=True); c = grey + (c - grey) * (.35 if n == 'rock_face_03' else .6 if n == 'leafy_grass' else 1); c /= gaussian_filter(c, (90, 90, 0), mode='wrap') * .6 + c.mean((0, 1)) * .4
        A.append(srgb(np.clip(c / 3, 0, 1)))
    Image.fromarray((np.concatenate(A) * 255).round().astype(np.uint8)).resize((512, 512 * len(T)), Image.BOX).save(OUT + 'ground_detail.webp', quality=92)
def ripples():
    """tiling water: rg = slope of the surface, b = broken foam, a = height. Sums of waves that fit the tile exactly"""
    n = 512; rng = np.random.default_rng(3); fx = np.fft.fftfreq(n) * n; q = np.hypot(*np.meshgrid(fx, fx)); wave = lambda lo, hi, p, s: (lambda a: (a - a.mean()) / a.std())(np.fft.ifft2(np.fft.fft2(np.random.default_rng(s).normal(size=(n, n))) * np.where((q >= lo) & (q <= hi), np.maximum(q, 1.) ** -p, 0)).real)
    y = wave(3, 60, 1.5, 1); y = y + .35 * abs(wave(4, 30, 1.2, 2)); gx, gz = (np.roll(y, -1, a) - np.roll(y, 1, a) for a in (1, 0)); sc = 3.2 * max(gx.std(), gz.std())
    cells = np.minimum(abs(wave(5, 26, .8, 5)), abs(wave(5, 30, .8, 6))); foam = np.clip(1 - cells * 1.7, 0, 1) ** 1.5 * .75 + np.clip(wave(12, 120, .6, 7) * .12 + .12, 0, .3)
    Image.fromarray((np.clip(np.dstack([gx / sc * .5 + .5, gz / sc * .5 + .5, foam, y / 7 + .5]), 0, 1) * 255).astype(np.uint8), 'RGBA').save(OUT + 'ripples.png')
    # soft noise for clouds, mist, patches: four different sums in one picture
    c = [np.clip(wave(1, 200, 1.55, 20 + i) / 5.5 + .5, 0, 1) for i in range(3)] + [np.clip(wave(10, 200, 1.0, 33) / 6 + .5, 0, 1)]; Image.fromarray((np.dstack(c) * 255).astype(np.uint8), 'RGBA').save(OUT + 'noise.png')

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); os.makedirs('build/tmp', exist_ok=True)
    for name in sys.argv[1:] or ['place', 'flow', 'maps', 'ripples']: textures(name[9:]) if name.startswith('textures=') else globals()[name]()
