"""What is broken in the house and what mends it. One model for each place, art/models/house/mends/<id>.glb: "Broken" is what you see first,
"1", "2" ... are the pieces in the order you put them in (scripts/house/mend.gd). house_shell.py says where the holes are and cuts them."""
from house_story import *

RAW = V(.36, .245, .14); MUD = V(.40, .19, .095); FRESH = HONEY * 1.65; DARK = V(.03, .022, .018); ROPE = V(.47, .35, .18); RUST = V(.30, .115, .04); NEW = V(.23, .2, .2)          # old mud under the lime, wet red mud, new wood, new slates

def piece(id, k, at): return part(MENDS[id]["file"], str(k), at, False)
def also(id, name):
    """More of the broken place, without dust on it (room.gd knows the names Glass and Daylight)."""
    n = part(MENDS[id]["file"], name, (0, 0, 0), False); n.at = turn(MENDS[id]["at"]); n.parent = "Broken"; return n
def towards(n, mat, q, eye, c):
    """Faces that look to a point in the room."""
    q = np.array(q, float); f = (np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]) * (V(*eye) - q.mean(1))).sum(1) < 0; q[f] = q[f][:, ::-1]; (n.quads if q.shape[1] == 4 else n.tris)(mat, q, c)
def lump(n, mat, at, s, c):
    """A piece that has broken off."""
    k = V([-1, -1, 0], [1, -1, 0], [1, 1, 0], [-1, 1, 0], [-1, -1, 2], [1, -1, 2], [1, 1, 2], [-1, 1, 2]) * (1 + G.uniform(-.4, .2, (8, 3))); a = G.uniform(0, 6.28); k[:, :2] = k[:, :2] @ V([math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]); p = V(*at) + k * np.asarray(s) / 2
    outward(n, mat, [np.array([p[list(i)]]) for i in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))], p.mean(0), c)
def splinters(n, x0, x1, y, way, z, long, c=FRESH, k=5, t=.03):
    """The torn end of a board that runs along y: thin teeth, light where the wood has just broken."""
    w = np.cumsum(np.r_[0, G.uniform(.35, 1.6, k)]); e = x0 + (x1 - x0) * w / w[-1]
    for a, b in zip(e, e[1:]): l = (.12 + .88 * G.random() ** 2) * long; m = (a + b) / 2; beam(n, "wood", (m, y - way * .01, z - t / 2), (m + G.normal(0, .012), y + way * l, z - t / 2 - G.uniform(0, .008)), b - a, one(c * G.uniform(.55, 1.), .1), h=t, w2=G.uniform(.05, .6))
@contextlib.contextmanager
def tilted(n, at, deg):
    """What follows is built from this point of the place set by put(), its x axis lifted by deg."""
    R, t = n.R, n.t; a = math.radians(deg); n.t = t + R @ V(*at); n.R = R @ V([math.cos(a), 0, -math.sin(a)], [0, 1, 0], [math.sin(a), 0, math.cos(a)]); yield; n.R, n.t = R, t
FOUR = lambda A: np.stack([A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:]], 2).reshape((-1, 4) + A.shape[2:])
DAMP = V(.60, .47, .32); MOULD = V(.44, .47, .37); RUSTY = V(.58, .33, .18); BARE = V(.70, .52, .38)          # what is left of the light: water from above, damp from below, iron, the mud where the lime has come off
def blot(n, P, k, c, edge=0.):
    """Damp, soot or rust on whatever is behind the points: k = how much, 0 to 1 (stain.gdshader). edge 1: something has come off, with a sharp edge."""
    P, k = np.asarray(P, float), np.asarray(k, float); K = FOUR(k); live = K.max(1) > .02; n.quads("stain", FOUR(P)[live], c, uv=np.stack([K, 0 * K + edge], -1)[live])
def pool(n, at, rx, ry, c, k=1.2):
    """A round stain on the floor."""
    a, r = np.meshgrid(np.arange(21) * 2 * math.pi / 20, np.linspace(0, 1, 7), indexing="ij"); blot(n, V(*at) + np.stack([np.cos(a) * r * rx, np.sin(a) * r * ry, 0 * a], -1), k * (1 - r), c)
def soak(n, room, side, how, c, edge=0., a=None, z=None, cell=.15, skip=()):
    """A stain on a wall: how(along, height) says how much of it is where. Not over windows and doors, nor over `skip`."""
    x0, y0, x1, y1, l = ROOMS[room][:5]; o, u, look = side_of(room, side); a = a or ((y0, y1) if side in "we" else (x0, x1)); z = z or (F[l] + .13, C[l] if l < 2 else 9.6); H = [h for h in ROOMS[room][5 + "wsen".index(side)] + list(skip)]
    A, B = [np.unique(np.concatenate([np.linspace(*s, round((s[1] - s[0]) / cell) + 1), [x for h in H for x in (h[i], h[i + 2]) if s[0] < x < s[1]]])) for i, s in enumerate((a, z))]; p, q = np.meshgrid(A, B, indexing="ij"); k = np.clip(how(p, q), 0, 1.5)
    if l == 2: q = np.minimum(q, roof(p if side in "we" else o[1]) - .24)
    P = V(*o) + p[..., None] * u + q[..., None] * Z + look * .004; m, h = FOUR(p).mean(1), FOUR(q).mean(1); on = np.ptp(FOUR(q), 1) > .001
    for x in H: on &= ~((m > x[0]) & (m < x[2]) & (h > x[1]) & (h < x[3]))
    K = FOUR(k); on &= K.max(1) > .02; n.quads("stain", FOUR(P)[on], c, uv=np.stack([K, 0 * K + edge], -1)[on])
def drip(a, z, w, L, s=1.):
    """Water that comes out of the wall at height z and runs down."""
    def how(p, q): y = (z - q) / L; x = (p - a - .05 * np.sin(q * 4 + a * 7)) / (w * (.8 + .5 * np.clip(y, 0, 1))); return s * np.exp(-x * x * 1.3) * np.clip(1.15 - y, 0, 1) * (y > -.01)
    return how
most = lambda *f: lambda p, q: np.max([g(p, q) for g in f], 0)
rising = lambda f, seed, s=.6: lambda p, q: 1.1 - (q - f) / (.25 + s * noise(np.stack([p * 1.1, 0 * p, 0 * p], -1), seed))
flakes = lambda seed, much=.0: lambda p, q: .5 + 5.5 * (fbm(np.stack([p * 1.15, q * 1.5, 0 * p], -1), 3, seed) - .64 + much)          # lime that has come off in sheets
def board(n, x0, x1, y0, y1, z, c=FRESH, t=.03):
    """A new floor board along y, nailed at both ends."""
    box(n, "wood", (x0 + .002, y0, z - t), (x1 - .002, y1, z + .004), one(c, .07), .005)
    for y in (y0 + .05, y1 - .05):
        for x in (x0 + .05, x1 - .05): disc(n, "wood", (x, y, z + .0045), .008, IRON, 6)

def inside_wall(id):
    """May there be a crack at this point of the wall?"""
    room, side = WOUNDS[id][:2]; x0, y0, x1, y1, l = ROOMS[room][:5]; a, b = ((y0, y1) if side in "we" else (x0, x1)); top = C[l] if l < 2 else F[l] + 2.3; H = ROOMS[room][5 + "wsen".index(side)]
    return lambda p: a + .02 < p[0] < b - .02 and F[l] + .14 < p[1] < top - .02 and not any(h[0] - .03 < p[0] < h[2] + .03 and h[1] - .03 < p[1] < h[3] + .03 for h in H)
def crack(n, at, ok, p, way, L, w, eye, mat="plaster"):
    """A dark crooked line that runs out into the plaster and ends in a point."""
    k = max(4, int(L / .06)); t = way + np.cumsum(G.normal(0, .42, k)) * .8; q = np.concatenate([[p], np.asarray(p) + np.cumsum(np.stack([np.cos(t), np.sin(t)], 1) * L / k, 0)]); far = next((i for i, x in enumerate(q) if not ok(x)), k + 1)
    if far < 3: return
    q = q[:far]; d = np.gradient(q, axis=0); d = np.stack([-d[:, 1], d[:, 0]], 1) / np.linalg.norm(d, axis=1, keepdims=True) * (w * np.linspace(1, .1, len(q)))[:, None]; a, b = at(q - d, .003), at(q + d, .003); towards(n, mat, np.stack([a[:-1], a[1:], b[1:], b[:-1]], 1), eye, DARK * 1.6)
def rubble(n, at, h, eye, mat="plaster"):
    """Field stones of all sizes laid in mud, as the old walls are: every stone its own shape and tone."""
    from scipy.spatial import Voronoi
    s = V(.33, .22); lo, hi = V(h[0], h[1]), V(h[2], h[3]); k = np.maximum(np.ceil((hi - lo) / s), 1).astype(int); g = np.stack(np.meshgrid(np.arange(k[0]), np.arange(k[1]), indexing="ij"), -1).reshape(-1, 2) + .5; g[:, 0] += (g[:, 1] % 2 - .5) * .5; p = g / k + G.uniform(-.3, .3, g.shape) / k; p = np.clip(p, .02, .98); m = len(p)
    W = (hi - lo) * V(1., 1.35); vor = Voronoi(np.concatenate([p, p * V(-1, 1), p * V(1, -1), V(2, 0) + p * V(-1, 1), V(0, 2) + p * V(1, -1)]) * W)
    for i in range(m):
        q = vor.vertices[vor.regions[vor.point_region[i]]] / W; q = lo + np.clip(q, 0, 1) * (hi - lo); c = q.mean(0); q = q[np.argsort(np.arctan2(*(q - c).T[::-1]))]; f = np.roll(q, -1, 0); q = np.stack([q * .72 + f * .28, q * .28 + f * .72], 1).reshape(-1, 2); e = q - c; L = np.linalg.norm(e, axis=1).mean()
        if L < .035: continue
        D = G.uniform(.03, .062); t = G.normal(0, .12, 2); up = lambda r, d: at(c + e * r, -.103 + d * (1 + e @ t / L)); w = 1 - .011 / L; K = V(*STONES[G.integers(len(STONES))]) * G.uniform(.75, 1.2); j = np.roll(np.arange(len(q)), -1); a, b, d = up(w, 0.), up(w * .93, D * .65), up(w * .66, D)
        for x, y, z in ((a, b, .5), (b, d, .85)): towards(n, mat, np.stack([x, x[j], y[j], y], 1), eye, np.clip(K * z * (1 + .35 * np.sin(np.arctan2(e[:, 1], e[:, 0])))[:, None], 0, 1))
        towards(n, mat, np.stack([d, d[j], np.repeat(at(c, -.103 + D * 1.06)[None], len(d), 0)], 1), eye, K * 1.05)
STONES = V([.42, .35, .27], [.36, .33, .29], [.46, .40, .32], [.34, .27, .2], [.29, .29, .28], [.44, .33, .23])
def wound(id):
    """Fallen plaster: a jagged edge with the old mud under it, and behind that what the wall is made of. Below it lies what has come down."""
    room, side, h, kind = WOUNDS[id]; at, m, d, R, r = hole(id); o, u, look = side_of(room, side); f = F[ROOMS[room][4]]; eye = at(m, 1.5); w, t = h[2] - h[0], h[3] - h[1]; j = np.roll(np.arange(len(r)), -1); ok = inside_wall(id); low = t < .8
    a, b = at(V(h[0], h[1]), -.03), at(V(h[2], h[3]), .12); n = mend(id, room, at(m), np.minimum(a, b), np.maximum(a, b)); q = lambda r0, d0, r1, d1, c: towards(n, "plaster", np.stack([at(m + d * r0[:, None], d0), at(m + d[j] * r0[j][:, None], d0), at(m + d[j] * r1[j][:, None], d1), at(m + d * r1[:, None], d1)], 1), eye, vary(c, len(r0), .12))
    r1 = r - G.uniform(.004, .02, len(r)); r2 = r1 * G.uniform(.72, .96, len(r)); r3 = r2 - .02; q(r, 0., r1, -.024, RAW * 1.7); q(r1, -.024, r2, -.03, RAW * .8); q(r2, -.03, r3, -.055, RAW * .5)
    back = lambda c, deep: towards(n, "plaster", [at(V([h[0], h[1]], [h[2], h[1]], [h[2], h[3]], [h[0], h[3]]), deep)], eye, c); base = at(V(0, 0), -.105); ab, zz = (h[0] - .01, h[2] + .01), (h[1], h[3] + .06)
    if kind == "brick": back(V(.075, .05, .035), -.1); blocks(n, "plaster", base, u, look, ab, zz, [], lambda p: 0 * p + BRICK * 1.7, (.2, .25), (.074, .086), .052, lambda p: G.random(len(p)) > .09, .24)
    elif kind == "stone": back(V(.085, .06, .042), -.1); rubble(n, at, h, eye)
    elif kind == "slats":                                                   # split laths over the frame, with old mud pressed between them
        back(RAW * .5, -.1)
        for z in np.arange(h[1] + .02, h[3], .068):
            cut = np.sort(G.uniform(h[0], h[2], 2)) if G.random() < .3 else (h[2], h[2])
            for a, b in ((h[0], cut[0]), (cut[1], h[2])): b - a > .06 and beam(n, "plaster", at(V(a, z), -.06), at(V(b, z + G.normal(0, .012)), -.06), .03, one(V(.22, .15, .085), .2), h=.042, caps=False)
        for a in np.arange(h[0] + .16, h[2], .42): beam(n, "plaster", at(V(a, h[1]), -.085), at(V(a, h[3]), -.085), .07, WOOD * 1.7, caps=False)
    else:                                                                   # woven bamboo
        back(V(.06, .04, .028), -.1); s = np.arange(h[0] + .02, h[2], .125)
        for a in s: beam(n, "plaster", at(V(a, h[1]), -.068), at(V(a, h[3]), -.068), .024, one(V(.36, .25, .11), .12), sides=6, caps=False)
        for i, z in enumerate(np.arange(h[1] + .01, h[3], .046)):
            for a, b, e in zip(s, s[1:], range(99)):
                if G.random() > .08: s_ = .014 if (i + e) % 2 else -.014; x = np.array([a - .012, (a + b) / 2, b + .012]); y = -.066 + s_ * V(1, 0, -1); g = one(V(.45, .32, .14) * (.7 + 6 * abs(s_) * ((i + e) % 2)), .14); p, r_ = at(np.stack([x, 0 * x + z], 1), y), at(np.stack([x, 0 * x + z + .038], 1), y); towards(n, "plaster", np.stack([p[:-1], p[1:], r_[1:], r_[:-1]], 1), eye, g)
    for i in G.choice(len(r), 6 if low else 8, False): crack(n, at, ok, m + d[i] * r[i] * .97, math.atan2(d[i][1], d[i][0]) + G.normal(0, .3), G.uniform(.25, .95), G.uniform(.004, .009), eye)
    for i in G.choice(len(r), 5, False):                                    # the upper coat has flaked off round it
        p = m + d[i] * r[i] * G.uniform(1.12, 1.5); s = G.uniform(.03, .085); t_ = np.arange(9) * 2 * math.pi / 9; e = p + np.stack([np.cos(t_), np.sin(t_)], 1) * (s * G.uniform(.55, 1.2, 9))[:, None]
        if all(ok(x) for x in e): a = at(e, .0022); towards(n, "plaster", np.stack([a, np.roll(a, -1, 0), np.repeat(at(p, .0022)[None], 9, 0)], 1), eye, one(RAW * 1.05, .12))
    if f + .02 < h[1]:
        for _ in range(16): s = G.uniform(.03, .11); p = at(V(m[0] + G.normal(0, w * .3), f), .05 + .4 * G.random() ** 1.6); lump(n, "plaster", p, (s, s * G.uniform(.5, 1), s * G.uniform(.25, .5)), one(CREAM * .8 if G.random() < .45 else RAW if kind != "brick" or G.random() < .6 else BRICK * 1.6, .15))
    e = also(id, "Daylight"); top = C[ROOMS[room][4]] if ROOMS[room][4] < 2 else 9.; wide = (max(h[0] - .75, ROOMS[room][1 if side in "we" else 0]), min(h[2] + .75, ROOMS[room][3 if side in "we" else 2]))
    if low: soak(e, room, side, rising(f + .1, 5 + list(WOUNDS).index(id), 1.1), MOULD, a=wide)
    else: soak(e, room, side, most(drip(h[0] + .1 * w, top, .3, top - h[1] + .5), drip(h[0] + .62 * w, top, .42, top - h[1] + .2), drip(h[0] + .3 * w, h[1] + .1, .13, .75, .9), drip(h[2] - .22 * w, h[1] + .1, .1, 1., .9)), DAMP, a=wide)
def smears(id, k):
    """Red mud, smoothed on by hand: broad flat strokes side by side, each a little over the one before. Together they have one even edge, a little wider than the hole.
    They dry to a warmer patch of wall."""
    room, side, h, _ = WOUNDS[id]; at, m, d, R, r = hole(id); u, look = side_of(room, side)[1:]; low = h[3] - h[1] < .8; H = V(h[2] - h[0], h[3] - h[1]) / 2 * 1.02; ax = 0 if H[0] > H[1] else 1; e = d * r[:, None] / H; assert ((np.abs(e) ** 5).sum(1) < 1).all(), id + ": the mud does not cover the hole"
    tone = OCHRE * 1.3 if low else CREAM * .7 + MUD * .4; cut = np.linspace(-.997, .997, k + 1); bump_ = G.uniform(0, 6.28, 2)          # it stops at the rail
    for i in range(k):
        s, v = np.meshgrid(np.linspace(0, 1, 13), np.linspace(-1, 1, 21), indexing="ij"); wave = lambda j: (0 if j in (0, k) else 1) * (.035 * np.sin(v * 3.1 + j * 2) + .02 * np.sin(v * 7 + j)); a = np.clip((cut[i] - .05 * (i > 0) + wave(i)) * (1 - s) + (cut[i + 1] + .05 * (i < k - 1) + wave(i + 1)) * s, -.997, .997)
        b = v * (1 - np.abs(a) ** 5) ** .2; p = np.stack([a, b][::1 if ax == 0 else -1], -1) * H; w = np.arctan2(p[..., 1], p[..., 0]); p = p * (1 + .035 * (1 + np.sin(3 * w + bump_[0])) + .02 * (1 + np.sin(5 * w + bump_[1])))[..., None]; p[..., 1] = np.clip(p[..., 1], -H[1] * 1.01, H[1] * (1.01 if low else 2)); ph = G.uniform(0, 6.28); flow = lambda s, v: np.sin((s * .55 + .16 * np.sin(v * 2.2 + ph)) * 34) * (1 - np.abs(v) ** 6) * (1 - np.abs(2 * s - 1) ** 6)          # the trace of four fingers
        z = .0025 + .0011 * i + .0035 * (1 - np.abs(2 * s - 1) ** 6) * (1 - np.abs(v) ** 14); da = (flow(s + .01, v) - flow(s - .01, v)) * .06; nn = look + (-da)[..., None] * (u if ax == 0 else Z); nn = nn / np.linalg.norm(nn, axis=-1, keepdims=True)
        K = np.clip(tone * (1 + .035 * flow(s, v) + G.normal(0, .025))[..., None] * (1 + .22 * (fbm(at(m + p).reshape(-1, 3) * 3, 3, 9).reshape(z.shape) - .5))[..., None], 0, 1)
        n = piece(id, i + 1, at(m + p[6, 10], .005)); n.mark = BAND if low else UPPER; Q, N_, K = FOUR(at(m + p, z)), FOUR(nn), FOUR(K); f = np.cross(Q[9, 1] - Q[9, 0], Q[9, 2] - Q[9, 0]) @ look < 0; o = slice(None, None, -1 if f else 1); n.quads("plaster", Q[:, o], K[:, o], N_[:, o])

def gap(id):
    """A real hole in the floor: torn boards round it, joists in the dark below, one board has sprung up and one has gone through."""
    room, g = GAPS[id]; q = gaps(room)[id]; z = F[ROOMS[room][4]]; a, b, c, d = min(x[0] for x in q), min(x[1] for x in q), max(x[2] for x in q), max(x[3] for x in q); n = mend(id, room, ((a + c) / 2, (b + d) / 2, z), (a, b, z - .02), (c, d, z + .14)); old = HONEY * 1.15
    face(n, "wood", (0, 0, z - .125), X, Y, Z, (a, c), (b, d), c=tint(V(.06, .042, .03), .6, 3.), step=.3)
    for o, u, l, ab in (((a, 0, 0), Y, X, (b, d)), ((c, 0, 0), Y, -X, (b, d)), ((0, b, 0), X, Y, (a, c)), ((0, d, 0), X, -Y, (a, c))): face(n, "wood", o, u, Z, l, ab, (z - .125, z - .03), c=DARK)
    for y in np.arange(b + .12, d, .42): box(n, "wood", (a, y, z - .115), (c, y + .07, z - .032), one(OLD * .9))
    for i, (x0, y0, x1, y1) in enumerate(q):
        for y, l in ((y0, Y), (y1, -Y)): face(n, "wood", (0, y, 0), X, Z, l, (x0, x1), (z - .03, z), c=FRESH * .8)
        for x, l, k in ((x0, X, i - 1), (x1, -X, i + 1)): near = q[k] if 0 <= k < len(q) else (0, y0, 0, y0); [face(n, "wood", (x, 0, 0), Y, Z, l, s, (z - .03, z), c=HONEY * .7) for s in ((y0, max(y0, near[1])), (min(y1, near[3]), y1)) if s[1] - s[0] > .01]
        splinters(n, x0, x1, y0, 1, z, .22); splinters(n, x0, x1, y1, -1, z, .16)
    x0, y0, x1, y1 = q[len(q) // 2]; n.put(((x0 + x1) / 2, y1 + .02, z), -90); w = (x1 - x0) / 2 - .01                 # local x runs south, over the hole
    with tilted(n, (0, 0, 0), 21): box(n, "wood", (0, -w, -.02), ((y1 - y0) * .55, w, .008), one(old), .004); n.R = n.R @ V([0, 1, 0], [-1, 0, 0], [0, 0, 1]); splinters(n, -w, w, (y1 - y0) * .55, 1, .008, .2, t=.026)
    x0, y0, x1, y1 = q[0]; n.put(((x0 + x1) / 2, y0, z - .01), 90)
    with tilted(n, (0, 0, 0), -13): box(n, "wood", (0, -w, -.03), ((y1 - y0) * .6, w, 0), one(old * .8), .004)
    n.put(); [lump(n, "wood", (G.uniform(a - .15, c + .05), G.uniform(b - .25, d + .25), z), (.03, .09, .012), one(FRESH, .2)) for _ in range(7)]
    pool(also(id, "Daylight"), ((a + c) / 2, (b + d) / 2 + .1, z + .004), .95, 1.25, DAMP, 1.05)
    for i, (x0, y0, x1, y1) in enumerate(q): board(piece(id, i + 1, ((x0 + x1) / 2, (y0 + y1) / 2, z)), x0, x1, y0, y1, z)

def pane(id):
    """Two or three broken panes: one with a star of cracks and a piece missing, of the others only teeth are left."""
    room, side, h, out = PANES[id]; w, t = h[2] - h[0], h[3] - h[1]; nx, nz = max(2, round(w / .5)), max(2, round(t / .5)); g = V(w - .18, t - .18) / V(nx, nz); mid = (h[0] + h[2]) / 2; wall = {"w": 0, "s": 0, "n": 13, "e": 11}[side]; inner = {"w": .5, "s": .5, "n": 12.5, "e": 10.5}[side]; s = 1 if wall < 1 else -1
    p, q = sorted((inner - s * .06, inner + s * .12)); lo, hi = ((p, h[0], h[1]), (q, h[2], h[3])) if side in "we" else ((h[0], p, h[1]), (h[2], q, h[3])); at = (wall + s * .055, mid, (h[1] + h[3]) / 2) if side in "we" else (mid, wall + s * .055, (h[1] + h[3]) / 2)
    n = mend(id, room, at, lo, hi); e = also(id, "Glass"); frame(n, side, mid, h[1], wall); frame(e, side, mid, h[1], wall); two = lambda n, m, q, c=(1, 1, 1): [n.tris(m, x, c) for x in (np.asarray(q, float), np.asarray(q, float)[:, ::-1])]
    for k, (i, j) in enumerate(out):
        o = V(-w / 2 + .09 + i * g[0], .055, .09 + j * g[1]); P = lambda a, b, y=0.: o + V(a * g[0], y, b * g[1])
        if k == 0:                                                          # hit once, in the middle
            c = P(.42, .56); rim_ = [P(*x) for x in ((0, 0), (.38, 0), (.8, 0), (1, .2), (1, .66), (1, 1), (.55, 1), (.2, 1), (0, .75), (0, .3))]; gone = (1, 2, 5)
            for a in range(10):
                b = (a + 1) % 10
                if a not in gone: two(e, "glass", [[c + (rim_[a] - c) * .1, rim_[a], rim_[b]], [c + (rim_[a] - c) * .1, rim_[b], c + (rim_[b] - c) * .1]])
                if a not in gone or a - 1 not in gone: beam(n, "paint", c + (rim_[a] - c) * .08, rim_[a], .005, V(.62, .7, .7), h=.004, caps=False)
            for a, b in ((.35, 6), (.6, 8)): q = [c + (x - c) * a for x in rim_]; [beam(n, "paint", q[x], q[(x + 1) % 10], .004, V(.62, .7, .7), h=.004, caps=False) for x in range(b) if x not in gone]
        else:
            for x, y, dx, dy in ((0, .1, 1, 0), (0, .45, 1, 0), (.3, 0, 0, 1), (.75, 0, 0, 1), (1, .3, -1, 0), (1, .8, -1, 0), (.5, 1, 0, -1)):
                l, b = G.uniform(.12, .42), G.uniform(.1, .2); a = P(x, y); q = [P(x - dy * b, y - dx * b), P(x + dy * b, y + dx * b), P(x + dx * l + G.normal(0, .05), y + dy * l + G.normal(0, .05))]; two(e, "glass", [np.clip(q, P(0, 0), P(1, 1))]); [beam(n, "paint", q[z_], q[2], .004, V(.62, .7, .7), h=.004, caps=False) for z_ in (0, 1)]
        new = piece(id, k + 1, at); frame(new, side, mid, h[1], wall); q = [P(0, 0), P(1, 0), P(1, 1), P(0, 1)]; new.quads("glass", [q, q[::-1]]); b = .014          # a clean pane in a bed of fresh putty
        for a, c in (((0, 0), (1, 0)), ((1, 0), (1, 1)), ((1, 1), (0, 1)), ((0, 1), (0, 0))): beam(new, "paint", P(*a, .012), P(*c, .012), b, CREAM * 1.25, h=.02, caps=False)
    n.put(); e.put(); soak(e, room, side, most(*[drip(h[0] + w * x, h[1] + .04, .1, .55 + .35 * x, 1.) for x in (.12, .5, .9)]), DAMP, a=(h[0] - .3, h[2] + .3), z=(max(F[ROOMS[room][4]] + .13, h[1] - 1.), h[1] - .02), cell=.1)          # years of rain have run down under it

def shelf_(id, room, at, yaw, w, kind):
    """A shelf that hangs from its last nail, and everything on it has slid to the end."""
    x, y, z = at; f = F[ROOMS[room][4]]; c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); a, b = V(x, y, z) + V(-w / 2 * c, -w / 2 * s, -.5), V(x, y, z) + V(w / 2 * c + s * .3, w / 2 * s - c * .3, .3); n = mend(id, room, at, np.minimum(a, b), np.maximum(a, b)); wood = WOOD * 2.3; r = w * .36
    def bracket(n, x, k): box(n, "wood", (x - .02, -.025, -.2), (x + .02, 0, .0), k, .005); box(n, "wood", (x - .02, -.22, -.04), (x + .02, 0, -.0), k, .005); beam(n, "wood", (x, -.02, -.18), (x, -.19, -.03), .03, k)
    def load(n, x0, down):
        """Books or pots along the shelf from x0; down: pushed together, leaning and lying."""
        if kind == "books":
            books(n, x0, x0 + .34 * w, -.03, .03, .16, .25, .15)
            if not down: jar(n, (x0 + .5 * w, -.13, .03), .06, .15); books(n, x0 + .62 * w, x0 + .84 * w, -.03, .03, .16, .2, .15)
        else:
            for i, (r_, h_, k) in enumerate(((.085, .13, BRASS), (.07, .1, COPPER), (.095, .11, BRASS * .8))): pot(n, (x0 + .1 + (.17 if down else .3) * i, -.13, .03), r_, h_, k, True, sides=12)
            if not down: jar(n, (x0 + .86 * w, -.12, .03), .055, .15)
    n.put(at, yaw); bracket(n, r, wood)
    with tilted(n, (r, 0, .0), 27): box(n, "wood", (-r - w / 2, -.25, 0), (w / 2 - r, -.01, .03), wood * 1.05, .006); load(n, -r - w / 2 + .02, True); box(n, "wood", (-r - w / 2, -.26, 0), (-r - w / 2 + .015, 0, .05), wood * .8)
    [ball(n, "wood", (-r + dx, -.002, -dz), (.012, .004, .012), DARK, 6, 3) for dx, dz in ((0, .05), (.004, .15))]; beam(n, "wood", (-r - .01, -.004, -.02), (-r - .16, -.004, -.31), .012, RAW, h=.004)          # where the other bracket was torn out
    n.put((*at[:2], f), yaw)
    if kind == "books": n.put(V(x, y, f) + n.R @ V(-.42 * w, -.32, 0), yaw + 24); book(n, (0, 0, .0), RED * .8); n.put(V(x, y, f) + n.R @ V(.1, .3, .0), yaw - 50); book(n, (0, 0, 0), TEAL * .7)
    n.put(); new = FRESH * .85
    for k, sx in ((1, -1), (2, 1)): p = piece(id, k, V(x, y, z) + V(c, s, 0) * r * sx); p.put(at, yaw); bracket(p, r * sx + .0012, new); p.put()
    p = piece(id, 3, at); p.put(at, yaw); box(p, "wood", (-w / 2, -.25, 0), (w / 2, -.005, .032), new, .006); load(p, -w / 2 + .05, False); p.put()

def slates(n, key, cells, c=NEW):
    """New slates in the places of the tiles that are gone (house_shell.slope)."""
    S, nu, nv = SLOPES[key]; L = np.linalg.norm(S(0., 1., 0.) - S(0., 0., 0.)); i, j = np.array(cells, float).T; fu, fv = (i + .5) / nu, j / nv; k = len(i); w = .488 / nu; t = np.minimum(fv + .54 / L, 1); up = .098 + G.normal(0, .005, k)
    q = np.stack([S(fu - w, fv, up), S(fu + w, fv, up), S(fu + w, t, .024 + 0 * fu), S(fu - w, t, .024 + 0 * fu)], 1); K = vary(c, k, .12); eye = q.mean((0, 1)) + V(0, 0, 9); towards(n, "plaster", q, eye, K); low = q.copy(); low[:, 2:] = q[:, 1::-1]; low[:, :2] = q[:, :2] - V(0, 0, .055); towards(n, "plaster", low, q.mean((0, 1)) - V(0, 0, 9) + V(0, -9, 0) * (key == "roof") - V(9, 0, 0) * (key == "porch"), K * .7)
def stubs(n, top, h, k, c, along="x", room=.5):
    """Boards that end in the air on both sides of a hole x0 y0 x1 y1 and lie where top(x, y) says."""
    x0, y0, x1, y1 = h; e = np.linspace(y0, y1, k + 1); w = (e[1] - e[0]) - .006
    for a in (e[1:] + e[:-1]) / 2:
        for x, s in ((x0, 1), (x1, -1)): l = room * (x1 - x0) * G.uniform(.03, .62); p, q = top(x, a), top(x + s * l, a); beam(n, "wood", p - (q - p) * .06, q, w, one(c, .14), h=.024); d = (q - p) / l; [beam(n, "wood", q + V(0, y, 0), q + V(0, y, 0) + d * G.uniform(.03, .16), w / 3, one(FRESH, .15), h=.02, w2=.15) for y in (-w / 3, 0, w / 3)]
RAIN = (.5, 2.98)          # of the kitchen's south wall: what the rain has done there goes with the hole in the roof, not when the room wakes
def roof_holes():
    # kitchen: you look up through two layers of broken boards into the sky
    h = KITCHEN_HOLE; m = V((h[0] + h[2]) / 2, (h[1] + h[3]) / 2); S, nu, nv = SLOPES["roof"]; on = lambda x, y, d=0.: S(np.float64((x + 1.35) / 13.35), np.float64((y - 5.2) / 4.3), np.float64(d)); ceil = lambda x, y: V(x, y, float(roof(y)) - .235); z = ceil(*m)[2]
    n = mend("kitchen_roof", "kitchen", (*m, z), (h[0] - .15, h[1] - .1, z - 1.05), (h[2] + .15, h[3] + .25, z + .2)); stubs(n, ceil, h, 5, WOOD * 2.3); stubs(n, lambda x, y: on(x, y, -.03), h, 4, OLD * .9)
    for a, b in (((h[0], h[1]), (h[2], h[1])), ((h[2], h[1]), (h[2], h[3])), ((h[2], h[3]), (h[0], h[3])), ((h[0], h[3]), (h[0], h[1]))): p, q = ceil(*a), ceil(*b); towards(n, "wood", [[p, q, on(*b), on(*a)]], (*m, z), WOOD * .9)
    n.put(ceil(h[0] + .5, h[3] - .1), 20)
    with tilted(n, (0, 0, 0), -68): box(n, "wood", (0, -.06, -.012), (.62, .06, .012), OLD * 1.2, .004)                     # one board hangs down by its end
    n.put(); f = F[2] + .004; e = also("kitchen_roof", "Daylight"); foot = V(m[0] + .02, m[1] + .3); t = np.arange(29) * 2 * math.pi / 28; top = np.array([ceil(*(m + V(math.cos(a) * .66, math.sin(a) * .3))) for a in t]); bot = np.stack([foot[0] + np.cos(t) * .8, foot[1] + np.sin(t) * .5, 0 * t + f + .004], 1)
    v = np.linspace(0, 1, 7); P = top[:, None] * (1 - v[None, :, None]) + bot[:, None] * v[None, :, None]; Q = lambda A: np.stack([A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:]], 2).reshape((-1, 4) + A.shape[2:]); k = np.repeat(v[None], 29, 0); nn = np.stack([np.cos(t)[:, None] / (.66 + .14 * v), np.sin(t)[:, None] / (.3 + .2 * v), 0 * k], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True); e.quads("shaft", Q(P), (1, 1, 1), Q(nn), np.stack([Q(np.minimum(.3 + 4 * k, 1.12 - .95 * k)), Q(0 * k)], -1))
    a, r = np.meshgrid(t, np.linspace(0, 1, 6), indexing="ij"); P = np.stack([foot[0] + np.cos(a) * r * .95, foot[1] + np.sin(a) * r * .62, 0 * a + f + .006], -1); e.quads("shaft", Q(P), (1, 1, 1), np.broadcast_to(Z, (28 * 5, 4, 3)), np.stack([Q((1 - r) ** 1.6), Q(0 * r + 1)], -1))          # and the bright patch it makes on the floor
    pool(e, (foot[0] - .02, foot[1], f + .002), 1.3, .9, DAMP * 1.15, 1.1); puddle(e, V(foot[0] - .05, foot[1] - .02, f), .42, .27, 3)
    soak(e, "kitchen", "s", most(drip(1.3, 9., .3, 2.2), drip(2.05, 9., .35, 1.5), drip(2.6, 9., .25, 2.4)), DAMP, a=(.6, 2.95)); soak(e, "kitchen", "s", flakes(13), BARE, 1., a=RAIN)
    for k in range(4):
        y0, y1 = h[1] + (h[3] - h[1]) * k / 4 - .03 * (k == 0), h[1] + (h[3] - h[1]) * (k + 1) / 4 + .03 * (k == 3); n = piece("kitchen_roof", k + 1, ceil(m[0], (y0 + y1) / 2)); p, q = ceil(h[0] - .03, (y0 + y1) / 2), ceil(h[2] + .03, (y0 + y1) / 2); dy = V(0, (y1 - y0) / 2, float(roof(y1) - roof(y0)) / 2); c = one(FRESH * .8, .1); d = V(0, 0, .02)
        outward(n, "wood", [np.array([[p - dy, q - dy, q + dy, p + dy], [p - dy + d, q - dy + d, q + dy + d, p + dy + d], [p - dy, q - dy, q - dy + d, p - dy + d]])], (p + q) / 2 + d / 2, c); q = [on(x, y, -.025) for x, y in ((h[0], y0), (h[2], y0), (h[2], y1), (h[0], y1))]; towards(n, "wood", [q], (*m, 99), OLD); slates(n, "roof", [x for x in KITCHEN_SLATES if x[1] == 5 + k])
    # the edge of the big roof over the terrace, right of the kitchen door
    h = EAVES_HOLE; z = float(roof(h[1])); n = mend("terrace_tiles", "terrace", ((h[0] + h[2]) / 2, 5.4, z), (h[0] - .1, 5.02, z - .3), (h[2] + .1, h[3], z + .35), True); under = lambda x, y: V(x, y, float(roof(y)) - .14)
    stubs(n, under, h, 4, WOOD * 1.7); stubs(n, lambda x, y: on(x, y, -.03), h, 4, OLD * .9); n.put(on(3.95, 5.3, .1), 24); towards(n, "plaster", [[(-.17, -.28, -.16), (.17, -.28, -.16), (.17, .24, .04), (-.17, .24, .04)]], (0, 0, 9), TILE); n.put()          # one tile about to go
    for k in range(4):
        y0, y1 = h[1] + (h[3] - h[1]) * (k % 2) / 2, h[1] + (h[3] - h[1]) * (k % 2 + 1) / 2; cells = [x for x in EAVES_SLATES if x[1] == 0 and x[0] < 15] if k == 0 else [x for x in EAVES_SLATES if x[1] == 0 and x[0] > 14] if k == 1 else [x for x in EAVES_SLATES if x[1] == k - 1]; x0 = (cells[0][0] / nu) * 13.35 - 1.35; x1 = (cells[-1][0] + 1) / nu * 13.35 - 1.35; n = piece("terrace_tiles", k + 1, on((x0 + x1) / 2, 5.2 + .29 * cells[0][1] + .2)); slates(n, "roof", cells)
        if k < 2: xa, xb = ((h[0], (h[0] + h[2]) / 2), ((h[0] + h[2]) / 2, h[2]))[k]; towards(n, "wood", [[under(xa, h[1]), under(xb, h[1]), under(xb, h[3]), under(xa, h[3])]], (4, 5, 0), one(FRESH * .8)); towards(n, "wood", [[on(xa, h[1], -.02), on(xb, h[1], -.02), on(xb, h[3], -.02), on(xa, h[3], -.02)]], (4, 5, 99), OLD)
    # and the edge of the porch roof
    h = PORCH_HOLE; S, nu, nv = SLOPES["porch"]; on = lambda x, y, d=0.: S(np.float64((12.75 - y) / 12.5), np.float64((x + 2.65) / 2.67), np.float64(d)); low = lambda x, y: SLOPES["porch_low"](x, y) - V(0, 0, .015); m = V((h[0] + h[2]) / 2, (h[1] + h[3]) / 2); z = low(*m)[2]
    n = mend("porch_roof", "outside", (*m, z), (h[0] - .15, h[1], z - .3), (h[2], h[3], z + .35), True)
    for top, c, k in ((low, WOOD * 1.8, 5), (lambda x, y: on(x, y, -.03), OLD * .9, 4)):
        e = np.linspace(h[0], h[2], k + 1); w = e[1] - e[0] - .006
        for a in (e[1:] + e[:-1]) / 2:
            for y, s in ((h[1], 1), (h[3], -1)): l = (h[3] - h[1]) * G.uniform(.03, .36); p, q = top(a, y), top(a, y + s * l); beam(n, "wood", p - (q - p) * .06, q, w, one(c, .14), h=.024); d = (q - p) / l; [beam(n, "wood", q + V(x, 0, 0), q + V(x, 0, 0) + d * G.uniform(.03, .16), w / 3, one(FRESH, .15), h=.02, w2=.15) for x in (-w / 3, 0, w / 3)]
    [lump(n, "plaster", (G.uniform(-2.0, -1.2), G.uniform(2.9, 4.), .5), (.2, .13, .03), one(TILE * 1.1, .2)) for _ in range(6)]
    for k in range(4):
        cells = [x for x in PORCH_SLATES if x[1] == k]; n = piece("porch_roof", k + 1, on(-2.45 + .3 * k, 3.45)); slates(n, "porch", cells); a, b = h[0] + (h[2] - h[0]) * k / 4, h[0] + (h[2] - h[0]) * (k + 1) / 4; towards(n, "wood", [[low(a, h[1]), low(b, h[1]), low(b, h[3]), low(a, h[3])]], (*m, 0), one(FRESH * .8)); towards(n, "wood", [[on(a, h[1], -.02), on(b, h[1], -.02), on(b, h[3], -.02), on(a, h[3], -.02)]], (*m, 99), OLD)
def puddle(n, at, rx, ry, seed):
    t = np.arange(24) * 2 * math.pi / 24; r = 1 + .16 * np.sin(2 * t + seed) + .1 * np.sin(3 * t + seed * 2.1) + .05 * np.sin(7 * t); p = V(*at) + np.stack([np.cos(t) * r * rx, np.sin(t) * r * ry, 0 * t], 1); n.tris("puddle", np.stack([np.repeat(V(*at)[None], 24, 0), p, np.roll(p, -1, 0)], 1), (1, 1, 1), n=np.broadcast_to(Z, (24, 3, 3)))

def wooden():
    """Stairs, rails, boards, posts."""
    y = lambda i: SY + i * ST - .03; z = lambda i: F[0] + (i + 1) * SR; a, b = TREADS; c = WOOD * 2.2; n = mend("hall_stair", "hall0", (6.53, (y(a) + y(b)) / 2 + .14, (z(a) + z(b)) / 2), (6.05, y(a), z(a) - .06), (7.01, y(b) + ST, z(b) + .06))
    for yaw, x, l, deg in ((0, 6.03, .5, -17), (180, 7.03, .47, -26)):                          # the first has snapped in the middle
        n.put((x, y(a) + ST / 2 + .02, z(a) - .02), yaw)
        with tilted(n, (0, 0, 0), deg): box(n, "wood", (0, -ST / 2 - .02, -.022), (l, ST / 2 + .02, .022), one(c, .1), .004); n.R = n.R @ V([0, 1, 0], [-1, 0, 0], [0, 0, 1]); splinters(n, -ST / 2, ST / 2, l, 1, .022, .13, k=7, t=.04)
    n.put((6.03, y(b) + ST / 2 + .02, z(b) - .02), 0)                                           # of the second one end is left
    box(n, "wood", (0, -ST / 2 - .02, -.022), (.3, ST / 2 + .02, .022), one(c, .1), .004); n.R = n.R @ V([0, 1, 0], [-1, 0, 0], [0, 0, 1]); splinters(n, -ST / 2, ST / 2, .3, 1, .022, .26, k=7, t=.04); n.put()
    for k, i in enumerate(TREADS): p = piece("hall_stair", k + 1, (6.53, y(i) + ST / 2, z(i))); box(p, "wood", (6.03, y(i), z(i) - .045), (7.03, y(i) + ST + .04, z(i) + .003), one(FRESH, .06), .006); [disc(p, "wood", (x, q, z(i) + .0035), .008, IRON, 6) for x in (6.1, 6.96) for q in (y(i) + .06, y(i) + ST - .03)]
    # the rail of the landing has come down and hangs over the stairs
    g, (y0, y1), x = F[1], LANDING, 7.1; n = mend("landing_rail", "hall1", (x, (y0 + y1) / 2, g + .5), (x - .06, y0, g), (x + .14, y1, g + 1.05)); c = WOOD * 2.2; tube(n, "wood", [(x, y1 + .02, g + .92), (x + .02, y1 - .35, g + .74), (x + .1, y0 + .28, g + .05)], .035, HONEY * .75, 6); s = (5.97, 6.39, 6.81, 7.23)
    for i, q in enumerate(s): l = (.16, .3, .1, .55)[i]; beam(n, "wood", (x, q, g), (x + .02 * i, q + .03, g + l), .06, one(c), caps=False); [beam(n, "wood", (x + .02 * i + dx, q + .03, g + l - .01), (x + .02 * i + dx * 1.5, q + .03, g + l + G.uniform(.04, .16)), .02, one(FRESH, .1), w2=.15) for dx in (-.018, .002, .02)]
    beam(n, "wood", (x + .25, 5.85, g + .03), (x + .62, 6.5, g + .03), .06, one(c)); beam(n, "wood", (x + .42, 6.9, g + .03), (x + .3, 7.55, g + .03), .055, one(c))
    for k, two in ((1, s[:2]), (2, s[2:])): p = piece("landing_rail", k, (x, sum(two) / 2, g + .45)); [beam(p, "wood", (x, q, g), (x, q, g + .9), .06, one(FRESH, .06), caps=False) for q in two]
    tube(piece("landing_rail", 3, (x, (y0 + y1) / 2, g + .92)), "wood", [(x, y0 - .01, g + .921), (x, y1 + .01, g + .921)], .037, FRESH * .95, 7)
    # boards of the balcony; one hangs by its last nail
    q = [(BALCONY_GAP[i][0], -1.35 + .225 * i, BALCONY_GAP[i][1], -1.35 + .225 * i + .215) for i in (1, 2, 3)]; c = WOOD * 2.3; n = mend("balcony_floor", "balcony", (6., -.79, 3.4), (5.3, -1.13, 3.38), (6.72, -.45, 3.52), True); swap = V([0, 1, 0], [1, 0, 0], [0, 0, 1])
    for i, (x0, y0, x1, y1) in enumerate(q): n.R = swap; splinters(n, y0, y1, x0, 1, 3.4, .24, t=.06); splinters(n, y0, y1, x1, -1, 3.4, .18, t=.06); n.put()
    n.put((q[1][2], (q[1][1] + q[1][3]) / 2, 3.38), 180)
    with tilted(n, (0, 0, 0), -58): box(n, "wood", (0, -.1, -.03), (.75, .1, .03), one(c, .1), .005)
    n.put(); [box(piece("balcony_floor", k + 1, ((a + c_) / 2, (b + d) / 2, 3.4)), "wood", (a, b, 3.335), (c_, d, 3.404), one(FRESH, .07), .008) for k, (a, b, c_, d) in enumerate(q)]
    n = FILES[MENDS["balcony_rail"]["file"]][0]; c = WOOD * 2.3; [beam(n, "wood", (x, -1.28, 3.52), (x + G.normal(0, .05), -1.28, 3.52 + l), .06, one(c), w2=.7) for x, l in ((5.6, .22), (5.84, .5), (6.8, .16), (7.04, .34), (7.28, .1))]          # what is left of the bars
    for k, xs in ((1, (5.54, 5.78, 6.02, 6.26)), (2, (6.5, 6.74, 6.98, 7.22, 2.24, 3.92))): p = piece("balcony_rail", k, (sum(xs[:4]) / 4, -1.28, 3.95)); [beam(p, "wood", (x, -1.28, 3.52), (x, -1.28, 4.38), .075, one(FRESH, .06), caps=False) for x in xs]
    beam(piece("balcony_rail", 3, (6.4, -1.28, 4.4)), "wood", (5.28, -1.28, 4.4), (7.52, -1.28, 4.4), .082, FRESH)
    # terrace: somebody once closed the gap in the wall with a wooden rail
    f = F[2]; y0, y1 = WALL_GAP; n = mend("terrace_rail", "terrace", (.12, (y0 + y1) / 2, 6.8), (0, y0, 6.4), (.34, y1, 7.35), True); c = OLD * 1.25; ys = (1.72, 2.82, 3.9)
    beam(n, "wood", (.12, ys[0], 6.42), (.12, ys[0] - .03, 7.28), .09, one(c)); beam(n, "wood", (.12, ys[1], 6.42), (.42, ys[1] + .12, 7.18), .09, one(c)); beam(n, "wood", (.12, ys[2], 6.42), (.1, ys[2], 6.62), .09, one(c)); beam(n, "wood", (.15, ys[0] - .06, 7.18), (.55, 3.45, 6.34), .07, one(c)); beam(n, "wood", (.3, ys[1] - .2, 6.83), (.62, 4.2, 6.35), .06, one(c)); [lump(n, "brick", (G.uniform(.25, .8), G.uniform(1.8, 4.), f), (.2, .1, .08), one(BRICK * 1.6, .15)) for _ in range(9)]
    p = piece("terrace_rail", 1, (.12, 2.8, 6.85)); [beam(p, "wood", (.12, q, 6.42), (.12, q, 7.3), .092, one(FRESH, .06)) for q in ys]
    for k, h_ in ((2, 6.85), (3, 7.22)): beam(piece("terrace_rail", k, (.12, 2.8, h_)), "wood", (.12 + .05 * (k == 2), ys[0] - .08, h_), (.12 + .05 * (k == 2), ys[2] + .08, h_), .075, one(FRESH, .06))
    # porch: the post that fell, and a pit for the winter's radishes with a rotten lid
    c = FRESH * .9; id = "porch_post"; box(piece(id, 1, (-1.85, 3.2, .78)), "wood", (-2., 3.05, .7), (-1.7, 3.35, .8), c * .9, .015); top = V(-1.85, 3.2, 2.33); beam(piece(id, 2, (-1.85, 3.2, 1.5)), "wood", (-1.85, 3.2, .8), top, .2, c, w2=.88); p = piece(id, 3, top + V(0, 0, .1)); box(p, "wood", top - V(.13, .13, .02), top + V(.13, .13, .1), c * 1.1, .02); [box(p, "wood", top + V(-.07, -.55 + .16 * k, .1 + .05 * k), top + V(.07, .55 - .16 * k, .15 + .05 * k), one(c, .05), .015) for k in (0, 1)]
    a, b, c_, d = PORCH_PIT; f = .5; n = mend("porch_floor", "outside", ((a + c_) / 2, (b + d) / 2, f), (a, b, f - .02), (c_, d, f + .14), True); e = np.linspace(b, d, 6); old = OLD * 2.1; n.put(); n.R = V([0, 1, 0], [1, 0, 0], [0, 0, 1])
    for i, (l, r) in enumerate(((1.25, 0), (.5, .3), (.2, .55), (.42, .12), (1.25, 0))):
        for x, w, s in ((a, l, 1), (c_, r, -1)):
            if w: box(n, "wood", (e[i] + .008, *sorted((x, x + s * w))[:1], f - .035), (e[i + 1] - .008, sorted((x, x + s * w))[1], f + .008), one(old, .16), .005); w < 1 and splinters(n, e[i] + .01, e[i + 1] - .01, x + s * w, s, f + .008, .2, FRESH, t=.036)
    n.put(((a + c_) / 2 + .2, (e[2] + e[3]) / 2, f - .06), 170)
    with tilted(n, (0, 0, 0), -34): box(n, "wood", (-.1, -.1, -.02), (.62, .1, .02), one(old), .005)
    n.put(); [box(piece("porch_floor", k + 1, ((a + c_) / 2, (e[i] + e[j]) / 2, f)), "wood", (a - .02, e[i] + .003, f - .03), (c_ + .02, e[j] - .003, f + .014), one(FRESH, .08), .006) for k, (i, j) in enumerate(((0, 1), (1, 2), (2, 3), (3, 4), (4, 5)))]

def rough_stone(n, lo, hi, c, bev=.05): box(n, "stone", lo, hi, c, bev)
def stones():
    # the front steps have sunk into the ground and broken
    (lo0, hi0, c0), (lo1, hi1, c1) = STEPS; n = mend("front_steps", "outside", (-2.5, 6.5, .1), (-3.12, 5.3, -.2), (-1.95, 6.27, .5), True)
    for x, y, z, yaw, dip, sx, sy, sz, c in ((-2.72, 5.8, -.12, 9, -9, .55, .9, .2, c0), (-2.68, 6.75, -.2, -13, 6, .6, .85, .22, c0 * .85), (-2.78, 7.4, -.07, 21, 13, .5, .5, .18, c0), (-2.3, 5.95, .1, -6, -13, .42, 1., .18, c1), (-2.33, 7.05, .16, 5, 8, .4, .95, .18, c1 * 1.1)):
        n.put((x, y, z), yaw)
        with tilted(n, (0, 0, 0), dip): box(n, "stone", (-sx / 2, -sy / 2, -.2), (sx / 2, sy / 2, sz), c, .05)
    n.put(); [lump(n, "stone", (G.uniform(-3.3, -2.5), G.uniform(5.2, 7.8), -.06), (.17, .13, .12), one(STONE * 1.3, .15)) for _ in range(9)]; q = np.stack([G.uniform(-3.05, -2.1, 90), G.uniform(5.3, 7.7, 90), 0 * G.random(90) - .02], 1); grass(n, q, .3, V(.12, .16, .045), .014)
    y = lambda s, t: s[0][1] + (s[1][1] - s[0][1]) * t
    for k, (s, a, b, c) in enumerate(((STEPS[0], 0, .5, c0), (STEPS[0], .5, 1, c0 * 1.1), (STEPS[1], 0, .48, c1 * 1.2), (STEPS[1], .48, 1, c1 * 1.12))): lo, hi = V(s[0][0], y(s, a) + .006, s[0][2]), V(s[1][0], y(s, b) - .006, s[1][2]); box(piece("front_steps", k + 1, (*((lo + hi) / 2)[:2], hi[2] - .1)), "stone", lo, hi, c * 1.12, .05)
    # the corner of the house: three big stones have come out and lie in the grass, behind them loose rubble
    _, z0, w, z1 = CORNER; n = mend("house_corner", "outside", (0, 0, (z0 + z1) / 2), (-.16, -.16, z0), (w, w, z1), True); k = .26; mortar = V(.1, .078, .058)
    for q in ([(k, k, z0), (k, w, z0), (k, w, z1), (k, k, z1)], [(k, k, z0), (w, k, z0), (w, k, z1), (k, k, z1)], [(0, w, z0), (k, w, z0), (k, w, z1), (0, w, z1)], [(w, 0, z0), (w, k, z0), (w, k, z1), (w, 0, z1)]): towards(n, "stone", [q], (-1, -1, 1), mortar)
    for z, s in ((z0, 1), (z1, -1)): towards(n, "stone", [[(0, 0, z), (w, 0, z), (w, k, z), (0, k, z)], [(0, k, z), (k, k, z), (k, w, z), (0, w, z)]], (0, 0, z + 9 * s), mortar * 1.2)
    rubble(n, lambda p, e: V(k - .103, 0, 0) + np.asarray(p)[..., :1] * Y + np.asarray(p)[..., 1:] * Z - np.asarray(e)[..., None] * X, (k - .02, z0, w, z1), (-3, .4, 1.), "stone"); rubble(n, lambda p, e: V(0, k - .103, 0) + np.asarray(p)[..., :1] * X + np.asarray(p)[..., 1:] * Z - np.asarray(e)[..., None] * Y, (k - .02, z0, w, z1), (.4, -3, 1.), "stone")
    for (lo, hi, c), (x, y, yaw, dip) in zip(FELL, ((-.75, -.5, 24, 9), (-1.25, .45, -50, -7), (-.5, -1.3, 75, 12))):
        s = (hi - lo) / 2; n.put((x, y, -.02), yaw)
        with tilted(n, (0, 0, 0), dip): box(n, "stone", -s * V(1, 1, .75), s * V(1, 1, .75), c * 1.05, .04)
    n.put(); [lump(n, "stone", (G.uniform(-.9, .5), G.uniform(-.7, -.1) if i % 2 else G.uniform(-.1, .6) - .7, -.05), (.15, .12, .1), one(STONE * 1.2, .2)) for i in range(12)]
    for i, (lo, hi, c) in enumerate(FELL): p = piece("house_corner", i + 1, (lo + hi) / 2 * V(.6, .6, 1)); c = c * 1.18; box(p, "stone", lo, hi, c, .035); x, y = hi[:2]; box(p, "stone", (x + .01, -.05, lo[2]) if x < y else (-.05, y + .01, lo[2]), (.66, .3, hi[2]) if x < y else (.3, .66, hi[2]), one(c, .08), .03)

def pipe():
    """The pipe of the bath leaks: a green crust, rust down the wall and a puddle."""
    x, y, z = 6.04, 1.22, 2.08; f = F[0]; n = mend("bath_pipe", "bath", (x, y, z), (6., y - .14, z - .3), (6.2, y + .14, z + .3)); lathe(n, "plaster", (x, y, z - .07), [(.028, 0), (.038, .03), (.041, .075), (.036, .12), (.028, .15)], [V(.07, .2, .15), V(.1, .32, .25), V(.16, .38, .3), V(.08, .2, .15)], 9); beam(n, "plaster", (x + .036, y - .012, z - .035), (x + .036, y + .012, z + .04), .016, DARK, h=.02)
    e = also("bath_pipe", "Glass"); a, v = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(0, 1, 12), indexing="ij"); wide = .05 + .2 * v ** .7 + .03 * np.sin(v * 9); P = np.stack([0 * a + 6.004, y + a * wide, z - v * (z - f - .13)], -1); blot(e, P, np.clip(1.25 - np.abs(a) * 1.25, 0, 1) * (1 - .35 * v), RUST * 1.7)
    tube(e, "water", [(x + .04, y, z), (x + .07, y, z - .05), (x + .09, y + .003, z - .3), (x + .095, y, f + .01)], .006, (1, 1, 1), 5, .004); puddle(e, (x + .2, y + .05, f + .005), .3, .4, 1)
    for k in range(3): t = np.linspace(0, 6 * math.pi, 40); q = z - .08 + .055 * k; tube(piece("bath_pipe", k + 1, (x, y, q)), "cloth", np.stack([x + np.cos(t + k) * .043, y + np.sin(t + k) * .043, q + t * .0027], 1), .0105, one(ROPE, .08), 5)

def mends():
    with aside(77):
        for id, k in zip(WOUNDS, (5, 3, 4, 4, 5, 3, 4, 4, 4, 3)): wound(id); smears(id, k)
        for id in GAPS: gap(id)
        a, b, c, d = .5, 5.55, 1.75, 7.45; n = FILES[MENDS["living_floor"]["file"]][0]; e = np.linspace(a, c, 6); [splinters(n, x0, x1, y, w, .5, .2) for x0, x1 in zip(e, e[1:]) for y, w in ((b, 1), (d, -1))]
        for i in range(5): board(piece("living_floor", i + 1, ((e[i] + e[i + 1]) / 2, (b + d) / 2, .5)), e[i], e[i + 1], b, d, .5)
        for id in PANES: pane(id)
        shelf_("living_shelf", "living", (3.95, .5, 1.95), 180, 1.05, "books"); shelf_("kitchen_shelf", "kitchen", (1.7, 6.4, 8.05), 180, 1.1, "pots"); shelf_("library_shelf", "library", (10.5, 11.45, 1.8), -90, 1.05, "books")
        roof_holes(); wooden(); stones(); pipe()

def heap(name, room, at, r, h, kind):
    """What has come down or blown in, on one heap."""
    n = thing(name, room, at, "asleep", False); a, q = np.meshgrid(np.arange(15) * 2 * math.pi / 14, np.linspace(0, 1, 5), indexing="ij"); w = 1 + .22 * np.sin(2 * a + r * 40) + .12 * np.sin(5 * a + h * 50); z = h * (1 - q ** 1.4) * (.8 + .5 * noise(np.stack([np.cos(a) * q * 3, np.sin(a) * q * 3, 0 * a], -1), 4)); P = V(*at) + np.stack([np.cos(a) * q * r * w, np.sin(a) * q * r * w, z + .004], -1); base = dict(plaster=CREAM * .55 + RAW * .3, leaves=V(.12, .07, .03), roof=RAW * .8)[kind]
    n.quads("plaster", FOUR(P), vary(base, 56, .14)); on = lambda: (lambda b, s: (V(*at) + V(math.cos(b) * s * r, math.sin(b) * s * r, max(0., h * (1 - s ** 1.4) * .85)), s))(G.uniform(0, 6.28), G.random() ** .6 * 1.25)
    for _ in range(dict(plaster=30, leaves=5, roof=9)[kind]): p, s = on(); k = G.uniform(.05, .17); lump(n, "plaster", p, (k, k * G.uniform(.5, 1), k * G.uniform(.2, .45)), one(CREAM * .85 if G.random() < .45 else RAW * 1.1, .15))
    if kind == "roof":
        for _ in range(9): p, s = on(); n.put(p + V(0, 0, .03), G.uniform(0, 360)); [box(n, "plaster", (-.13, -.17, 0), (.13, G.uniform(-.02, .17), .016), one(TILE * .9, .2)) for tilted_ in (0,)]; n.put()
        for b, l in ((.4, .75), (2.2, .6), (4.4, .7)): d = V(math.cos(b), math.sin(b), 0) * l; beam(n, "wood", V(*at) + V(0, 0, h * .8) - d * .3, V(*at) + d + V(0, 0, .03), .1, one(OLD * 1.1), h=.022)
    if kind != "plaster": litter(n, np.array([on()[0] + V(0, 0, .02) for _ in range(170 if kind == "leaves" else 40)]))
def worn():
    """What years without anybody have done to the sleeping rooms: water down the walls, damp from below, lime that has come off, cracks. Each room has it in one mesh, Wear<Room>,
    and it goes when the room wakes. The prayer room was kept."""
    with aside(79):
        for i, room in enumerate(("living", "hall0", "hall1", "kitchen", "bedroom", "nook", "library", "guest", "art", "art2", "bath")):
            x0, y0, x1, y1, l = ROOMS[room][:5]; f = F[l]; top = C[l] if l < 2 else 9.; n = thing("Wear" + room.capitalize(), room, ((x0 + x1) / 2, (y0 + y1) / 2, f), "asleep", False)
            for j, side in enumerate("wsen"):
                a, b = (y0, y1) if side in "we" else (x0, x1); H = ROOMS[room][5 + j]; seed = i * 4 + j; under = [drip(h[0] + (h[2] - h[0]) * x, h[1] + .02, .09, G.uniform(.45, .8), 1.) for h in H if h[1] > f + .3 for x in (.06, .94)]
                falls = [drip(p, top + .05, G.uniform(.12, .38), G.uniform(.7, 2.4), G.uniform(.9, 1.2)) for p in (a + .1, b - .12, *G.uniform(a, b, 1 + int((b - a) / 3)))]
                rain = room == "kitchen" and side == "s"; soak(n, room, side, most(*falls[:0 if rain else None], *under), DAMP); soak(n, room, side, rising(f + .02, seed), MOULD, z=(f + .13, f + 1.2)); soak(n, room, side, flakes(seed), BARE, 1., skip=[w[2] for w in WOUNDS.values() if w[:2] == (room, side)] + [(RAIN[0], f, RAIN[1], top + 1)] * rain)
                o, u, look = side_of(room, side); at = lambda p, deep=0., o=o, u=u, look=look: V(*o) + np.asarray(p)[..., :1] * u + np.asarray(p)[..., 1:] * Z + look * deep; ok = (lambda p, H=H, a=a, b=b: a + .02 < p[0] < b - .02 and f + .14 < p[1] < min(top, f + 2.6) - .02 and not any(h[0] - .1 < p[0] < h[2] + .1 and h[1] - .1 < p[1] < h[3] + .1 for h in H)); n.mark = (2, 1)
                for h in H:
                    if h[1] > f + .3: crack(n, at, ok, (h[0] - .12, h[3] + .12), 2.3 + G.normal(0, .3), G.uniform(.4, 1.1), .006, at(V(h[0], h[1]), 2.), "stain")
                for p in G.uniform(a + .3, b - .3, 2): crack(n, at, ok, (p, min(top, f + 2.6) - .04), -1.57 + G.normal(0, .4), G.uniform(.5, 1.5), .007, at(V(p, f + 1), 2.), "stain")
                n.mark = None
        z0, z1, z2 = F
        for a in (("LivingHeap", "living", (.95, 12.0, z0), .42, .17, "plaster"), ("HallHeap", "hall0", (10.05, 6.35, z0), .5, .24, "leaves"), ("KitchenHeap", "kitchen", (2.75, 7.45, z2), .42, .16, "roof"), ("BedroomHeap", "bedroom", (1.75, 1.0, z1), .46, .22, "leaves"),
                  ("NookHeap", "nook", (1.05, 8.35, z1), .48, .2, "plaster"), ("ArtHeap", "art2", (9.95, 11.95, z1), .5, .19, "plaster"), ("BathHeap", "bath", (9.35, 1.0, z0), .42, .2, "leaves")): heap(*a)
        n = thing("RadioSheet", "nook", (3.65, 8.6, z1), "asleep"); sheet(n, [(3.16, 8.36, 4.15, 8.84, z1 + .72), (3.37, 8.46, 3.93, 8.76, z1 + 1.03)], z1, seed=41, north=8.84); n = thing("WashSheet", "bath", (10.2, 1.6, z0), "asleep"); sheet(n, [(9.96, 1.08, 10.5, 2.12, z0 + .81), (10.03, 1.41, 10.41, 1.79, z0 + .92)], z0, seed=42)
        n = thing("WheelSheet", "art", (2.9, 9.7, z1), "asleep"); sheet(n, [(2.46, 9.26, 3.34, 10.14, z1 + .45), (2.74, 9.54, 3.06, 9.86, z1 + .63)], z1, seed=43)
def to_use():
    """The chest for what you put into the house, and a saw-horse beside the log wall."""
    with aside(78):
        f = F[0]; n = thing("HomeChest", "living", (.78, 3.4, f), bump=[((.5, 2.95, f), (1.05, 3.85, f + .56))]); n.put((.52, 3.4, f), 90); c = WOOD * 2.7
        box(n, "wood", (-.43, -.5, .05), (.43, -.01, .36), one(c), .012); [box(n, "wood", (-.45, -.52, z), (.45, 0, z + .05), one(c * 1.2), .01) for z in (.03, .33)]; [box(n, "wood", (x, -.51, 0), (x + .07, -.44, .36), one(c * 1.1), .008) for x in (-.44, .37)]
        for i in range(5): a, b = [math.pi * k / 5 for k in (i, i + 1)]; P = lambda t, x: V(x, -.26 - .26 * math.cos(t), .39 + .13 * math.sin(t)); outward(n, "wood", [np.array([[P(a, -.45), P(a, .45), P(b, .45), P(b, -.45)]])], (0, -.26, .38), one(c * 1.15, .08))
        for x in (-.45, .45): outward(n, "wood", [np.array([[P(math.pi * k / 5, x), P(math.pi * (k + 1) / 5, x), (x, -.26, .38)] for k in range(5)])], (0, -.26, .4), c)
        for x in (-.3, .3): [beam(n, "metal", P(math.pi * k / 5, x) * V(1, 1, 1.004), P(math.pi * (k + 1) / 5, x) * V(1, 1, 1.004), .035, IRON * 1.6, h=.012, caps=False) for k in range(5)]; box(n, "metal", (x - .018, -.526, .04), (x + .018, -.518, .39), IRON * 1.6)
        n.t = n.t + n.R @ V(0, -.5, .2); star(n, "brass", (0, -.002, 0), .085, BRASS * .8, .014, 8, .5); n.put((.52, 3.4, f), 90); box(n, "brass", (-.03, -.54, .33), (.03, -.52, .41), BRASS * .8, .006); n.put()
        q = V(5.6, -2.3, -.15); n = thing("SawHorse", "outside", q, bump=[(q + V(-.55, -.3, 0), q + V(.55, .3, .75))]); c = OLD * 1.5
        for x in (-.4, .4): [beam(n, "wood", q + V(x, -s * .3, 0), q + V(x, s * .22, .92), .065, one(c, .1)) for s in (-1, 1)]
        beam(n, "wood", q + V(-.42, 0, .5), q + V(.42, 0, .5), .06, one(c)); beam(n, "wood", q + V(-.72, .0, .74), q + V(.66, .01, .75), .2, V(.24, .15, .085), sides=9)
        n.put(q + V(.18, 0, .82), 90)                                       # the saw stands in the log
        with tilted(n, (0, 0, 0), 14): box(n, "metal", (-.42, -.002, -.03), (.34, .002, .08), IRON * 6); box(n, "wood", (.33, -.014, -.05), (.44, .014, .13), HONEY * 1.2, .01)
        n.put(); p = q + V(.18, 0, 0); d = np.stack([G.normal(0, .16, 60), G.normal(0, .2, 60), 0 * G.random(60) + .012], 1); boxes(n, "wood", p + d - V(.02, .012, .006), p + d + V(.02, .012, .006), vary(FRESH * 1.2, 60, .1))
