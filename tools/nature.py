"""Bakes what the world scene needs from the valley shape. Run after tools/valley.py:  "$PY" tools/nature.py [place] [flow] [maps] [ripples] [textures=folder]
art/nature/trees.bin   float32 rows x y z yaw scale kind tint, sorted by 32 m cell   (kinds: TREES below)
art/nature/rocks.bin   the same rows for stones                                      (kinds: ROCKS below)
art/nature/flow.png    river water in river space, z across the page, 0.25 m a pixel: r sideways speed, g speed, b foam, a streaks
art/nature/colour.png  ground colour (what you see from far, and the tint of grass), alpha = open sky
art/nature/bumps.png   ground normal x z
art/nature/way.png     r signed metres from the middle of a road / 12 + .5, g metres from a footpath / 6, b gravel, a crop height
art/nature/horizon.png how high the mountains stand (sine) looking to compass 105, 150, 190 and 215 (the sun's path): the sun hides behind them"""
import json, os, sys, numpy as np
from numba import njit, prange
from scipy.ndimage import gaussian_filter, zoom
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import valley as V
from valley import N, H, fade, fbm, curve, nearest, at
OUT = 'art/nature/'
TREES = ['broad1', 'broad2', 'broad3', 'oak', 'pine1', 'pine2', 'rhododendron', 'bamboo', 'dead']
ROCKS = ['boulder1', 'boulder2', 'boulder3', 'crag1', 'crag2', 'crag3', 'slab1', 'slab2', 'slab3']

def load():
    h = np.fromfile('art/ground/height.bin', 'f4').reshape(N, N).astype(np.float64)
    k = np.asarray(Image.open('art/ground/kinds.png')) / 255.; r = np.asarray(Image.open('art/ground/river.png').convert('RGB')) / 255.
    return h, k, r, json.load(open('data/world.json'))
def pick(a, x, z): return a[np.clip(np.asarray(z) + H, 0, N - 1).astype(int), np.clip(np.asarray(x) + H, 0, N - 1).astype(int)]
def jitter(step, rng):
    g = np.arange(-H + step, H - step, step); x, z = np.meshgrid(g, g); return (x + rng.uniform(-.46, .46, x.shape) * step).ravel(), (z + rng.uniform(-.46, .46, x.shape) * step).ravel()
def lines(world, which): return np.concatenate([np.array(p)[:, [0, 2]] for p in (world[which].values() if isinstance(world[which], dict) else world[which])])
def write(path, rows):
    rows = np.asarray(rows, np.float32); c = (np.floor(rows[:, 2] / 32) * 4096 + np.floor(rows[:, 0] / 32)); rows = rows[np.argsort(c, kind='stable')]; rows.tofile(OUT + path); print(path, len(rows))

def keep_clear(x, z, world, homes=11., places=13., yard=27., road=5.2, path=2.4):
    """False where people live, walk or drive, and where the other phases build"""
    from scipy.spatial import cKDTree
    p = np.column_stack([x, z]); ok = np.hypot(x - 326, z - 122) > yard
    ok &= cKDTree(lines(world, 'roads')).query(p)[0] > road; ok &= cKDTree(lines(world, 'paths')).query(p)[0] > path
    ok &= cKDTree(np.array([[o['x'], o['z']] for o in world['homes']])).query(p)[0] > homes
    for k, (a, _, b) in world['places'].items(): ok &= np.hypot(x - a, z - b) > (V.CLEAR.get(k, places) if places > 6 else min(places, V.CLEAR.get(k, places)) if k != 'market' else 26)
    for (x0, _, z0), (x1, _, _) in world['bridges'].values(): ok &= ~((abs(z - z0) < 9) & (x > x1 - 14) & (x < x0 + 14))
    return ok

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
    write('trees.bin', np.column_stack([x, at(h, x, z) - .12, z, rng.uniform(0, 2 * np.pi, len(x)), scale, kind, rng.random(len(x))]))
    # stones: river boulders, crags on the slopes, slabs on the footpaths
    R = np.array(world['river']); rows = []
    def add(x, z, size, kind, sink=.25): rows.append(np.column_stack([x, at(h, x, z) - size * sink, z, rng.uniform(0, 2 * np.pi, len(x)), size, kind, rng.random(len(x))]))
    n = 9000; zz = rng.uniform(-1000, 1010, n); i = (zz + 1100).astype(int); fast, w = V.FAST[i], V.RW[i]; d = rng.uniform(-1.5, 1.5, n); edge = np.exp(-((abs(d) - 1.05) / .22) ** 2)
    ok = rng.random(n) < (.10 + .62 * fast) * (.35 + edge) ; ok &= ~((abs(zz - 58) < 3) | (abs(zz - 338) < 5) | (abs(zz - 630) < 5) | (abs(zz + 500) < 6)); ok &= ~((zz < -596) & (zz > -616)) & ~((zz < -940) & (zz > -958))
    zz, d, w, fast = zz[ok], d[ok], w[ok], fast[ok]; xx = V.river(V.RX, zz) + d * w / V.river(V.LEAN, zz); size = np.clip(rng.pareto(2.1, len(zz)) * .34 + .26, 0, 2.1) * (1 + .35 * fast); add(xx, zz, size, rng.integers(0, 3, len(zz)), .28)
    np.save('build/tmp/boulders.npy', np.column_stack([zz, d * w, size]))
    a, b = jitter(2.7, rng); g = pick(r[..., 0], a, b); ok = (g > .5) & (pick(r[..., 1], a, b) < .02) & (rng.random(len(a)) < .30) & keep_clear(a, b, world, 10, 5, 27, 4, 1.8); a, b = a[ok], b[ok]; add(a, b, np.clip(rng.pareto(2.6, len(a)) * .22 + .16, 0, 1.3), rng.integers(0, 3, len(a)), .3)
    a, b = jitter(12., rng); s = pick(steep, a, b); ok = rng.random(len(a)) < np.where(s > .75, .34, .10) * (1 - .8 * pick(k[..., 0], a, b)); ok &= (pick(r[..., 0], a, b) < .1) & keep_clear(a, b, world, 11, 12, 27, 4.6, 2.2); a, b = a[ok], b[ok]
    add(a, b, np.clip(rng.pareto(2.2, len(a)) * .5 + .35, 0, 3.4) * (1 + .5 * (s[ok] > .75)), rng.integers(3, 6, len(a)), .22)
    for path in world['paths']:                                                                       # uneven slabs, two abreast, turned at random
        c = curve(np.array(path)[:, [0, 2]], .62); t = np.gradient(c, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
        for side in (-.36, .36): m = len(c); q = c + np.column_stack([-t[:, 1], t[:, 0]]) * (side + rng.normal(0, .11, m))[:, None] + rng.normal(0, .09, (m, 2)); o = (rng.random(m) < .88) & (pick(r[..., 1], q[:, 0], q[:, 1]) < .01) & (pick(k[..., 1], q[:, 0], q[:, 1]) < .8); add(q[o, 0], q[o, 1], rng.uniform(.50, .84, m)[o], rng.integers(6, 9, m)[o], .035)
    write('rocks.bin', np.concatenate(rows))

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
def maps():
    h, k, r, world = load(); x, z = np.meshgrid(np.arange(N) - H + 0., np.arange(N) - H + 0.); gy, gx = np.gradient(h); steep = np.hypot(gx, gy); l = 1 / np.sqrt(1 + gx * gx + gy * gy)
    Image.fromarray((np.clip(np.stack([-gx * l, -gy * l, l * 0 + 0.], -1) * .5 + .5, 0, 1) * 255).round().astype(np.uint8)).save(OUT + 'bumps.png')
    low = gaussian_filter(h, 1.5)[::4, ::4].copy(); compass = lambda a: (np.sin(np.radians(a)), -np.cos(np.radians(a))); hor = np.stack([_horizon(low, 4., *compass(a), 1900.) for a in (105, 150, 190, 215)], -1)
    Image.fromarray((np.clip(hor, 0, 1) * 255).astype(np.uint8), 'RGBA').save(OUT + 'horizon.png')
    near = h[::2, ::2].copy(); sky = 1 - np.mean([_horizon(near, 2., *compass(a), 60.) for a in range(0, 360, 30)], 0); sky = zoom(sky, 2, order=1)
    road, side = signed(world['roads'].values()); path, _ = signed(world['paths'])
    n1, n2, n3 = fbm(x / 70, z / 70, 4, 101), fbm(x / 14, z / 14, 4, 102), fbm(x / 3.1, z / 3.1, 3, 103); mix = lambda a, b, w: a * (1 - w[..., None]) + b * w[..., None]
    c = mix(lin(104, 124, 52) * np.ones((N, N, 3)), lin(150, 148, 70), fade((n1 - .42) * 4) * .75); c = mix(c, lin(74, 104, 42), fade((n2 - .5) * 5) * .6); c = mix(c, lin(116, 88, 56), fade((n2 * .6 + n3 * .4 - .60) * 9) * .55)
    # terraces: each step is cut into plots, and each plot grows its own thing
    f = k[..., 0]; step = np.floor(h / 1.7 + .12); cut = np.floor((x * .5 + z * .86) / 31 + (n1 - .5) * 3 + step * .37); pick_ = np.sin(step * 127.1 + cut * 311.7) * 43758.5453; pick_ -= np.floor(pick_); rows = .5 + .5 * np.sin((h - step * 1.7) * 9 + (n2 - .5) * 5)
    crop = np.select([pick_ < .40, pick_ < .60, pick_ < .74, pick_ < .87], [0, 1, 2, 3], 4); C = np.array([lin(112, 142, 48), lin(196, 172, 56), lin(166, 146, 74), lin(84, 122, 50), lin(134, 98, 64)]); height = np.array([.7, .85, .6, .5, .06])[crop]
    fc = C[crop] * (.80 + .32 * n3 + .10 * rows)[..., None]; bank = fade((steep - .55) / .35); fc = mix(fc, mix(lin(92, 100, 46) * np.ones((N, N, 3)), lin(134, 118, 98), fade((n3 - .45) * 5)), bank); c = mix(c, fc, f)
    c = mix(c, mix(lin(104, 88, 54) * np.ones((N, N, 3)), lin(86, 98, 46), fade((n2 - .45) * 4)), fade(k[..., 2] * 1.3))
    rows_ = np.fromfile(OUT + 'trees.bin', np.float32).reshape(-1, 7); shade = np.zeros((N, N)); np.add.at(shade, (np.clip(rows_[:, 2] + H, 0, N - 1).astype(int), np.clip(rows_[:, 0] + H, 0, N - 1).astype(int)), rows_[:, 4]); shade = 1 - .55 * (1 - np.exp(-gaussian_filter(shade, 2.6) * 26))
    # rock: beds that dip gently, pale and dark, with rust stains
    bed = fbm((h + x * .22 + z * .1 + (n1 - .5) * 34) / 9., n1 * 3, 4, 111); rock = mix(lin(122, 116, 108) * np.ones((N, N, 3)), lin(78, 74, 72), fade((bed - .42) * 5)); rock = mix(rock, lin(146, 118, 90), fade((fbm(x / 34, z / 34, 4, 112) - .55) * 6) * .5); rock *= (.75 + .5 * n3)[..., None]
    c = mix(c, rock, fade((steep - .92 + (n3 - .5) * .5) / .32)); c = mix(c, mix(lin(140, 134, 124) * np.ones((N, N, 3)), lin(108, 106, 102), n3), fade((h - 360 + (n2 - .5) * 90) / 60) * (1 - k[..., 3]) * .75)
    c = mix(c, lin(226, 230, 238), np.maximum(k[..., 3], fade((h - 520 + (n1 - .5) * 260) / 120) * (1 - fade((steep - 1.75 + (n2 - .5) * .9) / .5))))
    gravel = r[..., 0]; pebble = mix(lin(150, 146, 140) * np.ones((N, N, 3)), lin(112, 108, 102), n2); c = mix(c, pebble, gravel); c = mix(c, lin(74, 72, 62), fade(r[..., 1] * 4 / .35 + .25) * gravel * (r[..., 1] > .004))
    red = mix(lin(164, 112, 72) * np.ones((N, N, 3)), lin(136, 96, 64), n2); rd = mix(red, lin(112, 110, 58), fade((.42 - road + (n3 - .5) * .5) / .3) * .75); rd *= (1 - .22 * np.exp(-((road - .95) / .3) ** 2))[..., None]; c = mix(c, rd, fade((3.0 - road + (n3 - .5) * 1.4) / 1.1)); c = mix(c, red * .9, fade((7.5 - road) / 3) * fade((steep - .5) / .35) * .8)
    c = mix(c, mix(lin(146, 128, 104) * np.ones((N, N, 3)), lin(118, 104, 82), n3), fade((1.15 - path + (n3 - .5) * .5) / .5) * (1 - fade(gravel * 2))); m = world['places']['market']; c = mix(c, lin(150, 118, 84), fade((17 - np.hypot(x - m[0], z - m[2]) + (n2 - .5) * 8) / 4) * .85)
    yard = np.hypot((x - 322) / 13, (z - 122) / 13); c = mix(c, lin(132, 98, 64), fade((1.15 - yard + (n2 - .5) * 1.3) / .4) * .55); c *= (.72 + .28 * shade * sky / np.percentile(sky, 95))[..., None]                                            # most of the shade is in alpha, for the soft light only
    Image.fromarray((np.dstack([srgb(c), np.clip(sky * shade, 0, 1)]) * 255).round().astype(np.uint8), 'RGBA').save(OUT + 'colour.png')
    tall = f * height * (1 - bank); Image.fromarray((np.clip(np.stack([road * side / 12 + .5, path / 6, gravel, tall], -1), 0, 1) * 255).round().astype(np.uint8), 'RGBA').save(OUT + 'way.png'); print('maps done')
    s = np.clip(.62 + (-gx * -.6 - gy * .45) * l, .1, 1.3)[..., None]; Image.fromarray((np.clip(srgb(c * s * 1.6), 0, 1) * 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS).save('build/tmp/map.png')

def textures(src):
    """near detail for the ground, as strips of tiles: colour divided by its own average (so colour.png decides the hue), and bumps. src: folder with the Poly Haven rock and pebbles"""
    T = [('art/tex', 'leafy_grass'), ('art/tex', 'forest_leaves_03'), ('art/tex', 'red_dirt_mud_01'), ('art/tex', 'dirt'), (src, 'ganges_river_pebbles'), (src, 'rock_face_03'), ('art/tex', 'snow_02'), ('art/tex', 'stone_pathway')]; A, B = [], []; S = 1024
    for d, n in T:
        im = lambda m, mode: np.asarray(Image.open(f'{d}/{n}_{m}.jpg').convert(mode).resize((S, S), Image.LANCZOS)) / 255.
        c = im('diff', 'RGB') ** 2.2; grey = c.mean(-1, keepdims=True); c = grey + (c - grey) * (.35 if n == 'rock_face_03' else .6 if n == 'leafy_grass' else 1); c /= gaussian_filter(c, (90, 90, 0), mode='wrap') * .6 + c.mean((0, 1)) * .4
        y = im('disp', 'L') if os.path.exists(f'{d}/{n}_disp.jpg') else gaussian_filter(grey[..., 0], 1.5, mode='wrap'); y = np.clip((y - y.mean()) / (y.std() * 5) + .5, 0, 1); b = im('nor_gl', 'RGB')
        A.append(np.dstack([srgb(np.clip(c / 3, 0, 1)), y])); B.append(np.dstack([b[..., 0], b[..., 1], y]))
    for name, L in (('ground_detail', A), ('ground_bump', B)): Image.fromarray((np.concatenate(L) * 255).round().astype(np.uint8)).save(OUT + name + '.webp', quality=88, exact=True)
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
