"""The house itself: walls, rooms, roof, stairs, windows and what you can bump into. Used by tools/house.py."""
from house_parts import *

F = (.5, 3.4, 6.3); C = (3.15, 6.05)                       # floors and ceilings
RZ, SL, EV = 11.3, 2.4 / 3.5, .8                            # ridge height, roof slope, south eave
roof = lambda y: RZ - np.abs(np.asarray(y) - 9.5) * SL
dormer = lambda y: 8.75 + (np.asarray(y) - 4.) * (roof(7.6) - 8.75) / 3.6
SY, ST, SR = 4.6, .2477, 2.9 / 14                           # stairs: first riser, tread, rise
PIT = (6.05, 5.2, 7.05, SY + 13 * ST)                       # hole in the floors above them
FILES = {}
def part(file, name, at=(0, 0, 0), solid=True):
    n = N(name, at, solid); n.plain = {} if file in ("outside", "roof") else None; FILES.setdefault(file, []).append(n); return n

# openings as (along, bottom, along, top); along = y for west and east walls, x for south and north ones
DOOR = (5.9, .5, 7.1, 2.65); BACK = (5.8, .5, 6.8, 2.55); BAY = (4.9, 3.95, 8.1, 5.6); BALCONY = (2., 3.4, 3.1, 5.5)
KDOOR = (3., 6.3, 3.95, 8.3); HDOOR = (7.5, 6.3, 8.45, 8.35)
WEST = [(10.3, 1.35, 11.3, 2.3), (1.8, 1.35, 2.8, 2.3)], [(10.25, 4.1, 11.3, 5.4), (1.75, 4.1, 2.8, 5.4)], [(11.05, 7., 11.95, 8.), (7.05, 7., 7.95, 8.), (9., 9.35, 10., 10.2)]
SOUTH = [(7.4, 1.3, 8.6, 2.3)], [(6.3, 4.1, 7.3, 5.4), (8.6, 4.1, 9.7, 5.4)], [(4.4, 7., 5.2, 8.)]
NORTH = [(2., 1.35, 3., 2.3), (8., 1.35, 9., 2.3)], [(2., 4.1, 3.6, 5.4), (7.4, 4.1, 9., 5.4)], [(1.6, 7.1, 3.4, 8.1), (8., 7.1, 8.8, 7.9)]
EAST = [], [(1.8, 4.1, 2.8, 5.4), (5.9, 4.1, 6.8, 5.3)], [(5.9, 7.1, 6.8, 8.1)]
ARCH = [(7.65, f, 8.75, f + 2.2) for f in F]; ART = (10., 3.4, 11.4, 5.6); PRAY = (10.55, 6.3, 11.5, 8.35)
P_LIB = (8.8, .5, 9.7, 2.6); P_BATH = (8.8, .5, 9.7, 2.6); P_ART = (8.8, 3.4, 9.7, 5.5); P_GUEST = (8.8, 3.4, 9.7, 5.5); P_BED = (3.6, 3.4, 4.5, 5.5); P_PRAY = (7.4, 6.3, 8.3, 8.4)
# room: x0 y0 x1 y1 floor-number, then holes in its west, south, east and north walls
ROOMS = dict(
    living=(.5, .5, 5., 12.5, 0, [DOOR] + WEST[0], [], [ARCH[0]], NORTH[0][:1]),
    library=(6., 9., 10.5, 12.5, 0, [], [P_LIB], [], NORTH[0][1:]),
    hall0=(6., 3.65, 10.5, 8.85, 0, [ARCH[0]], [P_BATH], [BACK], [P_LIB]),
    bath=(6., .5, 10.5, 3.5, 0, [], SOUTH[0], [], [P_BATH]),
    art=(.5, 9., 5., 12.5, 1, WEST[1][:1], [], [ART], NORTH[1][:1]),
    art2=(6., 9., 10.5, 12.5, 1, [ART], [P_ART], [], NORTH[1][1:]),
    nook=(.5, 4.6, 5., 8.85, 1, [BAY], [P_BED], [ARCH[1]], []),
    bedroom=(.5, .5, 5., 4.4, 1, WEST[1][1:], [BALCONY], [], [P_BED]),
    hall1=(6., 3.65, 10.5, 8.85, 1, [ARCH[1]], [P_GUEST], EAST[1][1:], [P_ART]),
    guest=(6., .5, 10.5, 3.5, 1, [], SOUTH[1], EAST[1][:1], [P_GUEST]),
    kitchen=(.5, 6.4, 5., 12.5, 2, WEST[2], [KDOOR] + SOUTH[2], [ARCH[2], PRAY], NORTH[2][:1]),
    prayer=(6., 9., 10.5, 12.5, 2, [PRAY], [P_PRAY], [], NORTH[2][1:]),
    hall2=(6., 4.6, 10.5, 8.85, 2, [ARCH[2]], [HDOOR], EAST[2], [P_PRAY]))
X, Y, Z = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)

# What is broken. The holes are cut here; what you see in them and what mends them is in house_mends.py.
# walls: room, side, the hole as (along, bottom, along, top) and what the plaster has hidden; floors: room and (board, from, to)
WOUNDS = dict(
    living_wall=("living", "w", (3.75, 1.42, 5.6, 2.93), "stone"), hall_wall=("hall0", "e", (4.05, .64, 5.55, 1.322), "stone"), kitchen_wall=("kitchen", "n", (3.58, 7.2, 4.92, 8.72), "brick"),
    bedroom_wall=("bedroom", "s", (.56, 4.28, 1.82, 5.85), "slats"), nook_wall=("nook", "n", (1.1, 4.28, 3.1, 5.85), "bamboo"), library_wall=("library", "w", (9.15, .64, 11.2, 1.322), "brick"),
    guest_wall=("guest", "s", (7.4, 4.28, 8.5, 5.85), "bamboo"), art_wall=("art", "w", (9.06, 4.28, 10.18, 5.92), "brick"), bath_wall=("bath", "w", (1.75, 1.42, 3.38, 2.86), "stone"), prayer_wall=("prayer", "n", (6.3, 7.22, 7.74, 8.6), "slats"))
GAPS = dict(
    bedroom_floor=("bedroom", ((16, 2.75, 3.45), (17, 2.45, 3.6), (18, 2.6, 3.25))), nook_floor=("nook", ((16, 5.6, 6.5), (17, 5.3, 6.75), (18, 5.5, 6.25))), library_floor=("library", ((16, 9.35, 9.95), (17, 9.15, 10.1), (18, 9.4, 9.85))),
    guest_floor=("guest", ((15, 1.9, 2.7), (16, 1.75, 2.95), (17, 2.05, 2.6))), art_floor=("art", ((13, 11.35, 12.05), (14, 11.15, 12.25), (15, 11.45, 11.95))), prayer_floor=("prayer", ((3, 9.3, 10.15), (4, 9.5, 10.3))))
PORCH_PIT = (-1.6, 3.9, -.35, 5.1); CORNER = (0, .535, .62, 1.705); KITCHEN_HOLE = (1.25, 6.95, 2.75, 7.65); EAVES_HOLE = (3.62, 5.24, 4.78, 5.82); PORCH_HOLE = (-2.5, 2.98, -1.62, 3.96)       # x0 y0 x1 y1
KITCHEN_SLATES = [(i, j) for j in range(5, 9) for i in range(6 + (j in (5, 8)), 13 - (j in (5, 8)))]; EAVES_SLATES = [(i, j) for j in range(3) for i in range(13 + (j == 2), 17)]; PORCH_SLATES = [(i, j) for j in range(4) for i in range(23, 26)]         # (column, row) of the tiles that are gone
TREADS = (4, 7); LANDING = (5.75, 7.4); BALCONY_GAP = {1: (5.55, 6.5), 2: (5.3, 6.72), 3: (5.45, 6.3)}; WALL_GAP = (1.7, 3.95)
MENDS = {}; SLOPES = {}
def mend(id, room, at, lo, hi, out=False):
    """The model of a broken place, first what you see now. lo and hi: where the player points at it."""
    file = "mends/%s%s" % ("outside/" * out, id); n = part(file, "Broken", at, False); n.at = turn(V(*at)); MENDS[id] = dict(file=file, room=room, at=V(*at), lo=V(*lo), hi=V(*hi)); return n
def side_of(room, side):
    """A wall as its origin, the way along it and the way it looks."""
    x0, y0, x1, y1 = ROOMS[room][:4]; return dict(w=((x0, 0, 0), Y, X), e=((x1, 0, 0), Y, -X), s=((0, y0, 0), X, Y), n=((0, y1, 0), X, -Y))[side]
def cuts(room, side): return [id for id, w in WOUNDS.items() if w[:2] == (room, side)]
def hole(id):
    """The jagged edge of the plaster: middle, directions, how far the straight cut and how far the edge is that way; and at(points, depth) on that wall."""
    room, side, (a0, z0, a1, z1), _ = WOUNDS[id]; g = np.random.default_rng(list(WOUNDS).index(id) + 40); o, u, look = side_of(room, side); m, h = V(a0 + a1, z0 + z1) / 2, V(a1 - a0, z1 - z0) / 2
    k = 44; t = (np.arange(k) + g.uniform(-.3, .3, k)) * 2 * math.pi / k; d = np.stack([np.cos(t), np.sin(t)], 1); R = 1 / np.abs(d / h).max(1); a = g.uniform(0, 6.28, 4)
    r = np.minimum(.95 * R, (.86 + .06 * np.sin(2 * t + a[0]) + .06 * np.sin(3 * t + a[1]) + .05 * np.sin(5 * t + a[2]) + .035 * np.sin(9 * t + a[3]) + g.uniform(-.05, .05, k)) / ((d / h) ** 4).sum(1) ** .25)
    return lambda p, deep=0.: V(*o) + np.asarray(p)[..., :1] * u + np.asarray(p)[..., 1:] * Z + np.asarray(deep)[..., None] * look, m, d, R, r
def rim(n, id, c, A, B):
    """The wall between the straight cut and the jagged edge. Along the cut it has the corners of the wall round it (A and B, from face) and no others, so that light and colour run on."""
    from scipy.spatial import Delaunay
    at, m, d, R, r = hole(id); a0, z0, a1, z1 = WOUNDS[id][2]; look = side_of(*WOUNDS[id][:2])[2]; k = len(r); e = m + d * r[:, None]; A, B = A[(A > a0 - 1e-6) & (A < a1 + 1e-6)], B[(B > z0 - 1e-6) & (B < z1 + 1e-6)]
    p = np.concatenate([e, *[[(x, y) for x in A] for y in (z0, z1)], *[[(x, y) for y in B[1:-1]] for x in (a0, a1)]]); t = p[Delaunay(p).simplices]; x = t.mean(1); f = np.roll(e, -1, 0); y = x[:, None, 1]
    with np.errstate(divide="ignore"): inside = (((e[:, 1] > y) != (f[:, 1] > y)) & (x[:, None, 0] < (f - e)[:, 0] * (y - e[:, 1]) / (f - e)[:, 1] + e[:, 0])).sum(1) % 2 == 1
    t = t[~inside]; area = lambda q: np.abs(np.linalg.det(q[:, 1:] - q[:, :1])).sum() / 2
    assert abs(area(t) + area(np.stack([e, f, np.repeat(m[None], k, 0)], 1)) - (a1 - a0) * (z1 - z0)) < 1e-6, id + ": the wall round the hole has a gap"
    q = at(t); w = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]) @ look < 0; q[w] = q[w][:, ::-1]; n.tris("plaster", q, c(q.reshape(-1, 3)).reshape(-1, 3, 3))
def gaps(room):
    x0, _, x1 = ROOMS[room][:3]; e = np.linspace(x0, x1, round((x1 - x0) / .24) + 1); return {id: [(e[i], a, e[i + 1], b) for i, a, b in g] for id, (r, g) in GAPS.items() if r == room}

def star(n, mat, at, r, c, deep=.03, k=8, inner=.45):
    """A raised star that looks to local minus y."""
    a = np.arange(k * 2) * math.pi / k; R = np.where(np.arange(k * 2) % 2, r * inner, r); p = np.stack([np.sin(a) * R, 0 * a, np.cos(a) * R], 1) + V(*at); m = V(*at) - V(0, deep, 0); j = np.roll(np.arange(k * 2), -1)
    outward(n, mat, [np.stack([p, p[j], np.repeat(m[None], k * 2, 0)], 1)], V(*at) + V(0, .3, 0), c)
def ring(n, mat, at, R, r, c, axis="y", sides=18, k=6):
    a = np.arange(sides + 1) * 2 * math.pi / sides; e = dict(y=(X, Z), x=(Y, Z), z=(X, Y))[axis]; tube(n, mat, V(*at) + np.outer(np.cos(a) * R, e[0]) + np.outer(np.sin(a) * R, e[1]), r, c, k)
def frame(n, side, a, z, d):
    """Local axes on a wall: x along it, minus y out of the house, z up."""
    yaw = dict(s=0, w=-90, n=180, e=90)[side]; n.put((d, a, z) if side in "we" else (a, d, z), yaw)
def reveal(n, side, h, d0, d1, c, mat="plaster", step=.3):
    """The four inner sides of a hole through a wall, from depth d0 to d1."""
    a0, z0, a1, z1 = h; D, A = (X, Y) if side in "we" else (Y, X); s = tuple(sorted((d0, d1)))
    for a, l in ((a0, A), (a1, -A)): face(n, mat, A * a, D, Z, l, s, (z0, z1), c=c, step=step)
    for z, l in ((z0, Z), (z1, -Z)): face(n, mat, Z * z, D, A, l, s, (a0, a1), c=c, step=step)

def blocks(n, mat, o, u, look, ab, zz, holes, colour, w=(.42, .9), h=(.27, .42), deep=.06, only=None, hue=.14, gone=None):
    """Hand-laid stones or bricks: few, big, a little crooked. only(points) picks where they show."""
    o, u, look = V(*o), V(*u), V(*look); z = zz[0]; Q = []; row = 0
    while z < zz[1] - .06:
        hh = min(G.uniform(*h), zz[1] - z); a = ab[0] - G.uniform(0, w[0]) * (row % 2 + .3); row += 1
        while a < ab[1]:
            e = a + G.uniform(*w); p, q = max(a, ab[0]), min(e, ab[1]); a = e
            for x in holes:
                if x[1] - .04 < z + hh / 2 < x[3] + .1:
                    if x[0] < (p + q) / 2 < x[2]: p, q = (p, x[0]) if p < x[0] else (x[2], q) if q > x[2] else (0, 0)
                    else: q = min(q, x[0]) if p < x[0] < q else q; p = max(p, x[2]) if p < x[2] < q else p
            if q - p > .12: Q.append((p, z, q, z + hh))
        z += hh
    Q = np.array(Q); mid = o + (Q[:, :1] + Q[:, 2:3]) / 2 * u + (Q[:, 1:2] + Q[:, 3:]) / 2 * Z
    if only: k = only(mid); Q, mid = Q[k], mid[k]
    k = len(Q); g = .012; b = min(.035, (h[0]) * .22); j = lambda: G.normal(0, .009, k); d = deep * G.uniform(.75, 1.2, k); K = np.clip(colour(mid) * (1 + G.normal(0, hue, (k, 1))) * (1 + G.normal(0, hue * .45, (k, 3))), 0, 1)
    P = lambda a, zc, dd: o + a[:, None] * u + zc[:, None] * Z + (np.zeros(k) + dd)[:, None] * look; A = [P(Q[:, i] + (g if i == 0 else -g), Q[:, m] + (g if m == 1 else -g), 0.) for i, m in ((0, 1), (2, 1), (2, 3), (0, 3))]; B = [P(Q[:, i] + (g + b if i == 0 else -g - b) + j(), Q[:, m] + (g + b if m == 1 else -g - b) + j(), d) for i, m in ((0, 1), (2, 1), (2, 3), (0, 3))]
    if gone: k = ~gone(mid); A, B, K = [a[k] for a in A], [b[k] for b in B], K[k]                    # only now, or every stone after it would be another
    fl = np.cross(u, Z) @ look < 0; S = lambda q, c: n.quads(mat, np.stack(q[::-1] if fl else q, 1), c)
    if n.twice():                                       # from the yard each is one flat piece, half as deep and with half of its joint
        with n.just("plain"): S([(a + e) / 2 for a, e in zip(A, B)], K)
        n.only = "fine"
    S(B, K * 1.06)
    for i, t in ((0, .62), (1, .85), (2, 1.2), (3, .85)): m = (i + 1) % 4; S([A[i], A[m], B[m], B[i]], K * t)
    if n.only == "fine": n.only = None
def planks(n, mat, x0, y0, x1, y1, z, holes, c, w=.24):
    """Floor boards along y, each its own tone."""
    k = max(1, round((x1 - x0) / w)); X_ = np.linspace(x0, x1, k + 1)
    for i in range(k):
        cuts = np.concatenate([[y0], y0 + np.cumsum(G.uniform(1.3, 2.6, 9))]); cuts = np.append(cuts[cuts < y1 - .5], y1)
        for a, b in zip(cuts, cuts[1:]): t = one(c, .13); face(n, mat, (0, 0, z), X, Y, Z, (X_[i], X_[i + 1]), (a, b), [h for h in holes if h[0] < X_[i + 1] and h[2] > X_[i]], lambda p, t=t: np.clip(t * (1 + .25 * (noise(p * V(3, .8, 1), 3)[:, None] - .5)), 0, 1), .62)

def sill(n, side, h, d0, d1): lo, hi = ((d0, h[0], h[1] - .02), (d1, h[2], h[1] + .006)) if side in "we" else ((h[0], d0, h[1] - .02), (h[2], d1, h[1] + .006)); box(n, "wood", lo, hi, one(HONEY * .8))     # a board to step on
def lattice(n, w, h, c, y=.05, gap=.19, t=.042, mat="wood"):
    """Crossed strips: the tikijhya window."""
    for q in np.arange(-h + gap / 2, w, gap):
        for sg in (1, -1):
            x0, x1 = max(0, q), min(w, q + h)
            if x1 - x0 > .04: z = (x0 - q, x1 - q) if sg == 1 else (h - x0 + q, h - x1 + q); beam(n, mat, (x0 - w / 2, y + sg * t * .3, z[0]), (x1 - w / 2, y + sg * t * .3, z[1]), t, one(c, .08), caps=False)
def window(n, w, h, c=WOOD, kind="lattice", carve=True, glass=None, skip=()):
    """A carved window with nested frames. kind: lattice (put it in yourself) or panes; `skip` are broken, see house_mends.py."""
    for k, (f, y0, y1, g) in enumerate(((.16, -.13, .06, 1.25), (.055, -.06, .1, .75), (.04, .0, .14, 1.5))):
        o = (0, -.001, -.055)[k]; i = (0, .055, .095)[k]; b = .02 if k == 0 else 0      # each frame sits inside the last
        a, e = w / 2 - i, h - i; q = one(c * g, .06)
        for lo, hi in (((-a - f, y0, i - f), (a + f, y1, i)), ((-a - f, y0, e), (a + f, y1, e + f)), ((-a - f, y0, i), (-a, y1, e)), ((a, y0, i), (a + f, y1, e))):
            if k: lo, hi = (max(lo[0], -w / 2), lo[1], max(lo[2], 0)), (min(hi[0], w / 2), hi[1], min(hi[2], h))
            box(n, "wood", lo, hi, q, b)
    if carve:
        for x, z0, z1, y in ((.4, .16, .26, -.3), (.27, .26, .35, -.2)): box(n, "wood", (-w / 2 - x, y, h + z0), (w / 2 + x, 0, h + z1), one(c * 1.15, .06), .015)
        for x, z0, z1, y in ((.32, -.27, -.16, -.26),): box(n, "wood", (-w / 2 - x, y, z0), (w / 2 + x, 0, z1), one(c * 1.15, .06))
        k = np.arange(-w / 2 - .33, w / 2 + .25, .19); boxes(n, "wood", np.stack([k, 0 * k - .26, 0 * k + h + .07], 1), np.stack([k + .11, 0 * k - .12, 0 * k + h + .16], 1), vary(c * 1.6, len(k)))
        for s in (-1, 1):
            beam(n, "wood", (s * (w / 2 + .12), -.05, h - .28), (s * (w / 2 + .33), -.12, h + .13), .07, one(c * 1.3), h=.1)
            for z in (.3, .7): outward(n, "wood", [[[(s * (w / 2 + .065) + a * .04, -.1, h * z + b * .04), (s * (w / 2 + .065) + a2 * .04, -.1, h * z + b2 * .04), (s * (w / 2 + .065), -.135, h * z)] for (a, b), (a2, b2) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1)))]], (s * (w / 2 + .065), -.05, h * z), c * 1.7)
    if kind == "panes":
        nx, nz = max(2, round(w / .5)), max(2, round(h / .5)); I, J = np.meshgrid(np.arange(nx), np.arange(nz)); g = V(w - .18, h - .18) / V(nx, nz)
        for i in range(1, nx): box(n, "wood", (-w / 2 + .09 + i * g[0] - .018, .03, .09), (-w / 2 + .09 + i * g[0] + .018, .08, h - .09), c * 1.3)
        for j in range(1, nz): box(n, "wood", (-w / 2 + .09, .035, .09 + j * g[1] - .018), (w / 2 - .09, .075, .09 + j * g[1] + .018), c * 1.3)
        for i, j in zip(I.ravel(), J.ravel()):
            p = V(-w / 2 + .09 + i * g[0], .055, .09 + j * g[1]); q = [p, p + V(g[0], 0, 0), p + V(g[0], 0, g[1]), p + V(0, 0, g[1])]
            if (i, j) not in skip: (glass or n).quads("glass", [q, q[::-1]])
PANES = dict(living_pane=("living", "w", WEST[0][0], ((1, 0), (0, 1))), bedroom_pane=("bedroom", "w", WEST[1][1], ((0, 0), (1, 1), (0, 2))), guest_pane=("guest", "s", SOUTH[1][0], ((1, 1), (0, 0))), art_pane=("art", "n", NORTH[1][0], ((0, 1), (1, 0), (2, 2))))
def boards(n, w, h, c=OLD, k=3, y=-.16):
    for i in range(k): z = h * (.18 + .64 * i / max(1, k - 1)) if k > 1 else h / 2; d = G.normal(0, .07); beam(n, "wood", (-w / 2 - .22, y - .012 * i, z - d), (w / 2 + .22, y - .012 * i, z + d), .03, one(c, .2), h=.17)

def slope(n, e0, e1, r0, r1, missing=None, colour=None, sag=0., skip=None, tw=.37, tl=.54, board=True, gone=(), cut=()):
    """A roof slope of single tiles on boards, from the eave line e0-e1 up to the ridge line r0-r1. gone: broken off (column, row); cut: holes in the boards too,
    as parts of the width and the length."""
    e0, e1, r0, r1 = [V(*v) for v in (e0, e1, r0, r1)]; L = np.linalg.norm(r0 - e0); W = np.linalg.norm(e1 - e0); u, v = (e1 - e0) / W, (r0 - e0) / L; m = np.cross(u, v); m *= np.sign(m[2])
    nv, nu = int(L / (tl * .62)), int(W / tw)
    def S(a, b, d):
        a, b = np.asarray(a, float), np.asarray(b, float); s = sag * np.sin(np.clip(a, 0, 1) * math.pi) * (.3 + .7 * b); return e0 + a[..., None] * (e1 - e0) * (1 - b[..., None]) + b[..., None] * (r0 - e0) + (a * b)[..., None] * (r1 - r0) + m * np.asarray(d)[..., None] - Z * s[..., None]
    a, b = [x.ravel() for x in np.meshgrid(np.arange(nu), np.arange(nv))]; k = np.ones(len(a), bool); fu, fv = (a + .5) / nu, b / nv
    if missing: k &= ~missing(fu * W, fv * L)
    if skip: k &= ~skip(S(fu, fv, 0 * fu))
    fu, fv = fu[k], fv[k]; n1 = len(fu); lift = G.normal(0, .014, n1); w = .487 / nu; t = tl / L; sk = G.normal(0, .003, n1)
    q = np.stack([S(fu - w, fv + sk, .095 + lift), S(fu + w, fv - sk, .095 + lift), S(fu + w, np.minimum(fv + t, 1), .02 + 0 * fu), S(fu - w, np.minimum(fv + t, 1), .02 + 0 * fu)], 1); K = colour(S(fu, fv, 0 * fu), vary(TILE, n1, .2)); low = q.copy(); low[:, 2:] = q[:, 1::-1]; low[:, :2] = q[:, :2] - m * .085
    if np.cross(u, v)[2] < 0: q = q[:, ::-1]; low = low[:, ::-1]
    here = np.array([(i, j) not in gone for i, j in zip(a[k], b[k])]); q, low, K, k = q[here], low[here], K[here], np.flatnonzero(k)[here]
    n.quads("plaster", q, np.clip(np.stack([K * 1.18, K * 1.18, K * .78, K * .78], 1)[:, ::1 if np.cross(u, v)[2] > 0 else -1], 0, 1))
    edge = (a[k] % (nu - 1) == 0) | (b[k] == 0)          # from the yard only the outermost tiles have a thickness
    n.quads("plaster", low[edge], K[edge] * .55)
    with n.just("fine"): n.quads("plaster", low[~edge], K[~edge] * .55)
    if board:
        g, h = [np.sort(np.r_[np.linspace(0, 1, int(l / .5) + 1), [x for c in cut for x in c[i::2]]]) for i, l in enumerate((W, L))]; g, h = np.meshgrid(g, h, indexing="ij"); P = S(g, h, -.02 + 0 * g); four = lambda A: np.stack([A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:]], 2); q = four(P).reshape(-1, 4, 3)
        for c in cut: u_, v_ = four(g).mean(2).ravel(), four(h).mean(2).ravel(); q[(u_ > c[0]) & (u_ < c[2]) & (v_ > c[1]) & (v_ < c[3])] = np.nan
        q = q[~np.isnan(q[:, 0, 0])]
        if skip: q = q[~skip(q.mean(1))]
        n.quads("wood", q if np.cross(u, v)[2] > 0 else q[:, ::-1], tint(OLD * .8, .5, 2.)(q.reshape(-1, 3)).reshape(-1, 4, 3))
    return S, nu, nv

def weather(c, seed, dark=(.86, .88, .9), damp=1.):
    """Painted walls: warm and light above, cool and deep below, soft patches of damp, moss near the ground."""
    def f(p):
        t = np.clip(p[:, 2] / 9.5, 0, 1)[:, None]; k = 1 + .55 * (fbm(p * .55, 3, seed) - .5); moss = damp * np.clip((fbm(p * .8, 3, seed + 9) - .43 - .09 * np.clip(p[:, 2], 0, 9)) * 5, 0, .8)[:, None]
        return np.clip(np.asarray(c) * np.asarray(dark) * (V(.88, .82, .80) * (1 - t) + V(1.28, 1.13, .92) * t) * k[:, None] * (1 - moss) + MOSS * moss, 0, 1)
    return f
def pillow(n, p, r, c=MOSS, look=(0, 0, 1)):
    """A cushion of moss."""
    x, y, z = p; lathe(n, "leaf", (x, y, z), [(r, -.02), (r * .85, r * .22), (r * .45, r * .38), (0, r * .42)], [one(c, .1) * .7, one(c, .1), one(c, .1) * 1.35], 8, (1, G.uniform(.7, 1)))

FELL = []           # the stones that have come out of the corner
def outside():
    sides = {q: [part("roof" if nm == "Top" else "outside", nm + q.upper()) for nm in ("Base", "First", "Top")[:2 if q == "s" else 3]] for q in "wsne"}; glass = part("outside", "Glass", solid=False); lat = part("outside", "Lattice", solid=False)
    st = weather(STONE * 1.5, 1); br = weather(BRICK * 1.75, 4, damp=.35); pl = weather(PLASTER * 1.05, 7, damp=.4); patch = lambda t, s_: lambda p: fbm(p * .75, 3, s_) > t
    for side, L, o, u, look, i in (("w", 13, V(0, 0, 0), Y, -X, 0), ("s", 11, V(0, 0, 0), X, -Y, 1), ("n", 11, V(0, 13, 0), X, Y, 2), ("e", 13, V(11, 0, 0), Y, X, 3)):
        s, f1, t = (sides[side] + [None])[:3]
        w0, w1, w2 = (WEST, SOUTH, NORTH, EAST)[i]; d = [[DOOR], [], [], [BACK]][i]; e = [[BAY], [BALCONY], [], []][i]
        torn = side in "ws"; face(s, "stone", o, u, Z, look, (0, L), (-.7, 3.3), w0 + d + [CORNER] * torn, lambda p: st(p) * .5, .8); face(f1, "brick", o, u, Z, look, (0, L), (3.3, 6.36), w1 + e, br, .55); blocks(s, "stone", o, u, look, (.12, L - .12), (-.5, 3.22), w0 + d, st, gone=(lambda p: (p @ u < CORNER[2]) & (p[:, 2] > CORNER[1]) & (p[:, 2] < CORNER[3])) if torn else None)
        blocks(f1, "brick", o, u, look, (0, L), (3.5, 6.1), w1 + e, lambda p: br(p) * 1.12, (.32, .36), (.13, .13), .035, patch(.56, 20 + i), .2)
        a0 = {"w": 6., "n": 0., "e": 4.3}.get(side)
        if a0 is not None:
            top = {"w": roof, "e": lambda y: np.maximum(roof(y), np.where(y < 7.6, dormer(y), 0)), "n": lambda x: 0 * x + roof(13.)}[side]; hi = (0 if side == "n" else RZ) or roof(13.)
            face(t, "brick", o, u, Z, look, (a0, L), (6.36, 6.95), [h for h in w2 if h[1] < 7], br, .42)
            if side != "n": blocks(t, "brick", o, u, look, (a0 + .1, L - .1), (7., 8.6), w2, lambda p: br(p) * .95, (.32, .36), (.13, .13), .03, patch(.69, 27 + i), .2)
            face(t, "plaster", o, u, Z, look, (a0, L), (6.95, float(hi)), w2, pl, .45, lambda a, top=top: top(a) - .02, () if side == "n" else (9.5, 7.6))
        for k, (h, n) in enumerate([(h, s) for h in w0] + [(h, f1) for h in w1 + e] + [(h, t) for h in w2 if side != "s"] + [(h, s) for h in d]):
            reveal(n, side, h, {"w": 0, "s": 0, "n": 13, "e": 11}[side], {"w": .5, "s": .5, "n": 12.5, "e": 10.5}[side], tint(CREAM * .9, .2), "plaster"); h[1] in F and sill(n, side, h, {"w": 0, "s": 0, "n": 12.5, "e": 10.5}[side], {"w": .5, "s": .5, "n": 13, "e": 11}[side])
        # wood bands with the ends of the floor beams
        for z0, z1, zk in ((3.3, 3.47, 3.2), (6.2, 6.36, 6.09)):
            p = lambda a, b, q, r: tuple(np.sort(np.stack([o + u * a + look * q, o + u * b + look * r]), 0)); beam(f1, "wood", o - u * .12 + look * .03 + Z * (z0 + z1) / 2, o + u * (L + .12) + look * .03 + Z * (z0 + z1) / 2, .2, one(WOOD * 1.7), h=z1 - z0 + .04)
            for a in np.arange(.15, L - .1, .72): lo, hi = p(a, a + .2, 0, .26); box(f1, "wood", lo + Z * (zk - .05), hi + Z * (zk + .11), one(WOOD * 2.2, .15))
    for x, y, sx, sy in ((0, 0, 1, 1), (11, 0, -1, 1), (0, 13, 1, -1), (11, 13, -1, -1)):         # corner stones
        z = -.5; i = 0; s = sides["e" if x else "w"][0]
        while z < 3.1:
            h = G.uniform(.3, .44); l = (.72, .42)[::1 if i % 2 else -1]; a = V(x - sx * .07, y - sy * .07, z); b = V(x + sx * l[0], y + sy * l[1], min(z + h - .012, 3.2)); k = np.clip(st((a + b)[None] / 2)[0] * G.uniform(1.05, 1.45), 0, 1); fell = x == y == 0 and CORNER[1] < (a + b)[2] / 2 < CORNER[3]
            if fell: FELL.append((np.minimum(a, b), np.maximum(a, b), k))
            else: box(s, "stone", np.minimum(a, b), np.maximum(a, b), k, .035)
            z += h; i += 1
    for side, i in (("w", 0), ("s", 1), ("n", 2), ("e", 3)):
        d = {"w": 0, "s": 0, "n": 13, "e": 11}[side]
        for lvl, n in enumerate(sides[side]):
            for j, h in enumerate((WEST, SOUTH, NORTH, EAST)[i][lvl]):
                kind = "panes" if (lvl == 2 or side == "n" or (side, lvl) == ("w", 0)) or h in (WEST[1][1], SOUTH[1][0]) else "lattice"
                w = h[2] - h[0]
                for m in (n, glass, lat): frame(m, side, (h[0] + h[2]) / 2, h[1], d)
                window(n, w, h[3] - h[1], WOOD * 1.7, kind, j < 2, glass, next((p[3] for p in PANES.values() if p[2] == h), ()))
                if h == SOUTH[1][0]: lattice(N(""), w - .18, h[3] - h[1] - .18, WOOD)                   # it had one: the stones after it stay as they were
                if kind == "lattice": lat.t = lat.t + Z * .09; lattice(lat, w - .18, h[3] - h[1] - .18, WOOD * 2.1)
                for m in (n, glass, lat): m.put()
    glass.put(); W, S = sides["w"], sides["s"]; doorway(W[0], "w", DOOR, 0, True); doorway(sides["e"][0], "e", BACK, 11); doorway(S[1], "s", BALCONY, 0); bay(W[1], lat); terrace(part("roof", "TopS"), pl, glass); roofs(); veranda(W[0]); balcony()
def doorway(n, side, h, d, grand=False):
    """Carved door frame; the grand one has wide wings like a Newar front door."""
    w, z = h[2] - h[0], h[3] - h[1]; frame(n, side, (h[0] + h[2]) / 2, h[1], d); c = WOOD * 1.35
    for f, y0, y1, g, i in ((.16, -.1, .1, 1.2, 0), (.06, -.04, .16, .8, .06)):
        for s in (-1, 1): a, b = sorted((s * (w / 2 - i), s * (w / 2 - i + f))); box(n, "wood", (a, y0, 0), (b, y1, z), one(c * g, .05), .012)
        box(n, "wood", (-w / 2 + i - f, y0, z - i), (w / 2 - i + f, y1, z - i + f), one(c * g, .05), .012)
    if not grand: n.put(); return
    for x, z0, z1, y in ((.62, .16, .27, -.24), (.5, .27, .35, -.18), (.36, .35, .42, -.12)): box(n, "wood", (-w / 2 - x, y, z + z0), (w / 2 + x, 0, z + z1), one(c * 1.15, .06), .012)
    k = np.arange(-w / 2 - .56, w / 2 + .46, .19); boxes(n, "wood", np.stack([k, 0 * k - .22, 0 * k + z + .08], 1), np.stack([k + .11, 0 * k - .08, 0 * k + z + .16], 1), vary(c * 1.4, len(k)))
    for s in (-1, 1):
        for i in range(5): t = i / 5; a, b = sorted((s * (w / 2 + .16), s * (w / 2 + .5 - .3 * (1 - t) ** 1.5 * 1.0))); box(n, "wood", (a, -.07, z - .75 + .15 * i), (b, 0, z - .6 + .15 * i), one(c * 1.1, .08))
        for zz in np.arange(.25, z - .8, .28): ball(n, "brass", (s * (w / 2 + .08), -.105, zz), (.028, .018, .028), BRASS * .6, 8, 4)
    ball(n, "brass", (0, -.12, z + .08), (.09, .03, .09), BRASS * .8, 12, 5)                         # a brass star over the door
    for a in np.arange(8) * math.pi / 4: beam(n, "brass", (0, -.125, z + .08), (math.cos(a) * .17, -.115, z + .08 + math.sin(a) * .17), .05, BRASS * .75, h=.02, w2=.05)
    n.put()
def bay(n, lat):
    """The sanjhya: a carved bay with three lattice windows that leans out over the porch."""
    c = WOOD * 1.3; n.put()
    box(n, "wood", (-.66, 4.72, 3.8), (.5, 8.28, 3.95), one(c * 1.1), .02); box(n, "wood", (-.66, 4.72, 5.6), (.5, 8.28, 5.72), one(c * 1.1), .02)
    for x, y, z0, z1 in ((-.98, 4.4, 5.72, 5.8), (-.84, 4.52, 5.8, 5.88), (-.74, 4.6, 3.68, 3.8), (-.6, 4.72, 3.58, 3.68)): box(n, "wood", (x, y, z0), (0, 13 - y, z1), one(c * 1.2, .06), .012)
    k = np.arange(4.46, 8.45, .21); boxes(n, "wood", np.stack([0 * k - .95, k, 0 * k + 5.61], 1), np.stack([0 * k - .7, k + .12, 0 * k + 5.72], 1), vary(c * 1.4, len(k)))
    for y in (4.72, 5.81, 6.98, 8.08): box(n, "wood", (-.66, y, 3.95), (-.5, y + .2, 5.6), one(c * 1.2, .05), .015)
    for i in range(3):
        a, b = ((4.92, 5.81), (6.01, 6.98), (7.18, 8.08))[i]; mid = (a + b) / 2; w = b - a
        frame(n, "w", mid, 3.97, -.6); [box(n, "wood", lo, hi, one(c * .85, .05)) for lo, hi in (((-w / 2, -.02, 0), (w / 2, .06, .1)), ((-w / 2, -.02, 1.52), (w / 2, .06, 1.62)), ((-w / 2, -.02, .1), (-w / 2 + .06, .06, 1.52)), ((w / 2 - .06, -.02, .1), (w / 2, .06, 1.52)))]; n.put()
        frame(lat, "w", mid, 4.08, -.6); lattice(lat, w - .12, 1.4, WOOD * 2.2, .02, .18); lat.put()
    for y, look in ((4.72, "s"), (8.28, "n")):
        box(n, "wood", (-.5, min(y, 13 - y) if look == "s" else y - .06, 3.95), (0, y + .06 if look == "s" else y, 5.6), one(c * .9))
    for y in (4.95, 6., 7.05, 8.1): beam(n, "wood", (-.02, y, 3.3), (-.62, y, 3.62), .1, one(c * 1.3), h=.14)
    face(n, "wood", (0, 0, 3.955), X, Y, Z, (-.5, .5), (4.9, 8.1), c=tint(WOOD * 2, .3), step=.4); face(n, "wood", (0, 0, 5.595), X, Y, -Z, (-.5, .5), (4.9, 8.1), c=tint(WOOD, .3), step=.4)
def terrace(n, pl, glass):
    face(n, "paving", (0, 0, F[2]), X, Y, Z, (0, 11), (0, 6.), [(5.8, 4.3, 11, 6)], weather(V(.4, .2, .12), 12, (.85, .85, .8), .8), .4)
    face(n, "plaster", (0, 6., 0), X, Z, -Y, (0, 5.8), (6.3, 8.9), [KDOOR] + SOUTH[2], pl, .35); face(n, "plaster", (0, 4.3, 0), X, Z, -Y, (5.8, 11), (6.3, 8.85), [HDOOR], pl, .35)
    face(n, "plaster", (5.8, 0, 0), Y, Z, -X, (4.3, 7.6), (6.3, 10.), (), pl, .35, dormer)
    for h, d0, d1 in ((KDOOR, 6., 6.4), (SOUTH[2][0], 6., 6.4), (HDOOR, 4.3, 4.6)): reveal(n, "s", h, d0, d1, tint(CREAM * .9, .2))
    doorway(n, "s", KDOOR, 6.); doorway(n, "s", HDOOR, 4.3); h = SOUTH[2][0]; frame(n, "s", 4.8, 7., 6.); frame(glass, "s", 4.8, 7., 6.); window(n, .8, 1., WOOD * 1.15, "panes", False, glass); n.put(); glass.put()
    p = part("roof", "Parapet"); q = weather(BRICK * 1.5, 14, damp=.9); cap = weather(PLASTER, 15, (.62, .66, .6), .9)
    for o, u, L in ((V(.0, .0, 0), Y, 6.), (V(.2, 0, 0), X, 10.8), (V(10.8, .2, 0), Y, 4.1)):
        v = V(1, 1, 0) - u; k = np.arange(.04, L - .15, .42); r = lambda a, w, z0, z1: (o + np.outer(a, u) + Z * z0, o + np.outer(a + w, u) + v * .2 + Z * z1); g = fbm(np.outer(k, V(.9, 0, 0)) + o, 2, 61) < .66
        lo, hi = r(k[g], .24, 6.42, 6.98); K = np.clip(q(lo + V(0, 0, .3)) * G.uniform(.85, 1.2, (len(lo), 1)), 0, 1); gap = lambda lo, hi: (u[1] == 1) & (o[0] == 0) & ((lo + hi)[..., 1] / 2 > WALL_GAP[0]) & ((lo + hi)[..., 1] / 2 < WALL_GAP[1]); m = ~gap(lo, hi); boxes(p, "brick", lo[m], hi[m], K[m]); lo, hi = r(V(0), L, 6.2, 6.42); boxes(p, "brick", lo, hi, one(BRICK * 1.1)); a = np.arange(0, L, .8); lo, hi = r(a, .79, 6.98, 7.13); lo, hi = lo - v * .06, hi + v * .06; hi[:, :2] = np.minimum(hi[:, :2], (o + u * L + v * .24)[:2]); g = fbm(np.outer(a, V(.8, 0, 0)) + o, 2, 63) < .7
        for l, h in zip(lo[g], hi[g]): z = G.normal(0, .01); gap(l, h) or box(p, "plaster", l + V(0, 0, z), h, cap((l + h)[None] / 2)[0], .035)
    dome(p)
DC, DR = V(8.95, 1.85, 6.3), 1.55
def dome(p):
    """The glass garden: a brick ring, brass ribs, old green panes."""
    m = 14; A = np.arange(m + 1) * 2 * math.pi / m; T = np.linspace(0, math.pi / 2 * .97, 6); at = lambda a, t, r=DR: DC + V(math.cos(a) * r * math.cos(t), math.sin(a) * r * math.cos(t), .75 + r * math.sin(t))
    p.put(DC); lathe(p, "brick", (0, 0, 0), [(DR + .02, 0), (DR + .02, .68), (DR + .1, .68), (DR + .1, .76), (DR - .12, .76), (DR - .12, .0)], [BRICK, STONE * 1.3, STONE * 1.3, STONE * 1.4, BRICK * .7], m * 2); lathe(p, "earth", (0, 0, .5), [(DR - .1, 0), (0, .04)], V(.09, .055, .035), m); p.put()
    ribs = part("roof", "DomeRibs", solid=False); glass = part("roof", "DomeGlass", solid=False)
    for i in range(m):
        for j in range(5):
            beam(ribs, "brass", at(A[i], T[j]), at(A[i], T[j + 1]), .05, one(BRASS * .55), caps=False); beam(ribs, "brass", at(A[i], T[j]), at(A[i + 1], T[j]), .035 if j else .09, one(BRASS * .5), caps=False)
            if (i * 7 + j * 5) % 11 > 3: q = np.stack([at(A[i], T[j]), at(A[i + 1], T[j]), at(A[i + 1], T[j + 1]), at(A[i], T[j + 1])]); glass.quads("pane", [q, q[::-1]], one(V(.17, .3, .27), .2))
    top = DC + Z * (.75 + DR); lathe(ribs, "brass", top, [(.16, -.04), (.12, .06), (.05, .12), (.09, .2), (.03, .28), (0, .75)], BRASS * .7, 10)
    g = part("roof", "DomePlants", solid=False); leaves(g, DC + V(0, 0, 1.0) + blob(260, 1.1, .5), Z, .17, V(.06, .1, .025)); leaves(g, DC + V(-.8, -.8, .75) + blob(18, .25), Z, .1, V(.05, .4, .36))

def roofs():
    n = part("roof", "Roof"); mossy = lambda s, t: lambda p, K: np.where((fbm(p * .8, 3, s) > t)[:, None], vary(MOSS * 1.15, len(K), .18), K * (1.2 + .7 * (fbm(p * .5, 2, s + 3) - .5))[:, None]); x0, x1 = -1.35, 12.; ys, yn = 6 - EV, 14.15; sag = .1
    bald = lambda s, t: lambda a, b: (fbm(np.stack([a * .55, b * .55, 0 * a], 1), 3, s) > t); hole = lambda a, b: bald(31, .69)(a, b) | (((a - 3.4) / 1.05) ** 2 + ((b - 2.5) / .65) ** 2 < 1 + 1.2 * (noise(np.stack([a * 4, b * 4, 0 * a], 1)) - .5))
    under = lambda p: (p[:, 0] > 5.85) & (p[:, 1] < 7.55)                                        # the stair roof covers this
    A = slope(n, (x0, ys, roof(ys)), (x1, ys, roof(ys)), (x0, 9.5, RZ), (x1, 9.5, RZ), hole, mossy(41, .53), sag, under, gone=set(KITCHEN_SLATES + EAVES_SLATES), cut=[[(v - o) / l for v, o, l in zip(q, (x0, ys) * 2, (x1 - x0, 9.5 - ys) * 2)] for q in (KITCHEN_HOLE, EAVES_HOLE)]); SLOPES["roof"] = A; B = slope(n, (x0, yn, roof(yn)), (x1, yn, roof(yn)), (x0, 9.5, RZ), (x1, 9.5, RZ), bald(32, .68), mossy(42, .55), sag)
    x, y = V(*KITCHEN_HOLE).reshape(2, 2).T; q = np.array([(x[i], y[j], float(roof(y[j])) - .19) for i, j in ((0, 0), (1, 0), (1, 1), (0, 1))]); n.quads("wood", [q], V(.012, .01, .012))     # from outside the hole is dark; from below nothing hides the sky
    slope(n, (5.6, 4., 8.75), (11.45, 4., 8.75), (5.6, 7.62, roof(7.62)), (11.45, 7.62, roof(7.62)), bald(33, .7), mossy(44, .55), .03)
    X_ = np.linspace(x0, x1, 25); zr = RZ - sag * np.sin(np.linspace(0, 1, 25) * math.pi) + .08
    for i in range(24):
        if i not in (9, 16): beam(n, "plaster", (X_[i], 9.5, zr[i]), (X_[i + 1] + .05, 9.5, zr[i + 1] + G.normal(0, .015)), .4, one(TILE * 1.15, .15), h=.26, sides=6)
    u = part("roof", "RoofUnder")                                                                # what you see from below the eaves
    wood = tint(WOOD * 1.4, .4, 2.)
    for y0, y1, xa, xb in ((ys, 6., x0, 5.8), (13., yn, x0, x1), (6., 13., x0, 0.), (6., 13., 11., x1)): 
        for q0, q1 in ((y0, min(y1, 9.5)), (max(y0, 9.5), y1)):
            if q1 > q0: d = V(0, q1 - q0, float(roof(q1) - roof(q0))); L = np.linalg.norm(d); h = EAVES_HOLE; face(u, "wood", (0, q0, float(roof(q0)) - .13), X, d / L, -Z, (xa, xb), (0, L), [(h[0], (h[1] - q0) * L / d[1], h[2], (h[3] - q0) * L / d[1])] if y0 == ys else (), c=wood, step=.5)
    d = V(0, 3.6, float(roof(7.6)) - 8.75); L = np.linalg.norm(d); face(u, "wood", (0, 4., 8.62), X, d / L, -Z, (5.6, 11.45), (0, .36), c=wood); face(u, "wood", (0, 4., 8.62), X, d / L, -Z, (5.6, 5.8), (0, L), c=wood); face(u, "wood", (0, 4., 8.62), X, d / L, -Z, (11., 11.45), (0, L), c=wood)
    for y, xa, xb, z in ((ys, x0, 5.85, float(roof(ys))), (yn, x0, x1, float(roof(yn))), (4., 5.58, 11.47, 8.75)):
        beam(u, "wood", (xa, y, z - .08), (xb, y, z - .08), .1, one(WOOD * 2), h=.26); s = -1 if y > 9 else 1
        for q in np.arange(xa + .3, xb, .75): r = float(roof(y + s * .8) if y != 4. else dormer(4.4)); beam(u, "wood", (q, y + s * .04, z - .16), (q, y + s * (.8 if y != 4. else .3), r - .16), .11, one(WOOD * 2, .12), h=.13, caps=False)
    for x in (x0, x1):                                                                              # barge boards
        for y in (ys, yn):
            if x > 5 and y == ys: beam(u, "wood", (x, 7.6, float(roof(7.6)) - .05), (x, 9.5, RZ - .05), .13, one(WOOD * 2.1), h=.36); continue
            beam(u, "wood", (x, y, float(roof(y)) - .05), (x, 9.5, RZ - .05), .13, one(WOOD * 2.1), h=.36)
    for x in (.35, 2.55, 4.15): beam(u, "wood", (x, 6., 7.75), (x, 5.32, 8.27), .13, one(WOOD * 2.1), h=.18); box(u, "wood", (x - .09, 5.93, 7.66), (x + .09, 6.02, 7.88), one(WOOD * 1.7), .01)
    for x in np.arange(.5, 11, 1.7): beam(u, "wood", (x, 13., 7.2), (x, 13.95, 8.0), .16, one(WOOD * 2.1), h=.22)
    for y in (6.25, 8.2, 10.8, 12.75): beam(u, "wood", (0, y, float(roof(y)) - 1.35), (-1.2, y, float(roof(y)) - .33), .17, one(WOOD * 2.2), h=.24); box(u, "wood", (-.06, y - .1, float(roof(y)) - 1.5), (.02, y + .1, float(roof(y)) - 1.2), one(WOOD * 1.7), .01)
    beam(u, "wood", (-1.12, 5.7, 8.5), (-1.12, 13.3, 8.5), .17, one(WOOD * 2)); beam(u, "wood", (-1.12, 7.4, float(roof(7.4)) - .3), (-1.12, 11.6, float(roof(7.4)) - .3), .14, one(WOOD * 2))
    # chimney over the thick wall, and the little lookout on the ridge with its ladder
    box(n, "brick", (5.1, 9.7, 10.4), (5.9, 10.5, 12.65), one(BRICK * 1.6), .03); box(n, "stone", (4.98, 9.58, 12.6), (6.02, 10.62, 12.8), one(STONE * 1.3), .05)
    for o, u_, l in (((5.1, 9.7, 0), X, -Y), ((5.1, 10.5, 0), X, Y), ((5.1, 9.7, 0), Y, -X), ((5.9, 9.7, 0), Y, X)): blocks(n, "brick", o, u_, l, (0, .8), (11., 12.6), [], lambda p: 0 * p + BRICK * 1.8, (.3, .34), (.15, .15), .03, lambda p: G.random(len(p)) > .35, .2)
    for k in range(34):                                                                             # moss cushions on the old tiles
        y = G.uniform(5.4, 9.2); x = G.uniform(-1, 5.3) if k < 24 else G.uniform(6, 11.5); y = y if k < 24 else G.uniform(4.2, 8.9); pillow(n, (x, y, float(roof(y) if k < 24 or y > 7.6 else dormer(y)) + .07), G.uniform(.14, .34), MOSS * 1.25); lathe(n, "plaster", (5.5, 10.1, 12.8), [(.17, 0), (.12, .28), (.09, .28), (.09, 0)], TILE * .8, 10)
    z = RZ + .1; c = WOOD * 2.; box(u, "wood", (.2, 8.9, z), (1.7, 10.1, z + .07), one(c), .01)
    for x, y in ((.25, 8.95), (1.65, 8.95), (.25, 10.05), (1.65, 10.05)): beam(u, "wood", (x, y, z - .5), (x, y, z + .85), .1, one(c))
    for p, q in (((.25, 8.95), (.25, 10.05)), ((.25, 10.05), (1.65, 10.05)), ((1.65, 8.95), (1.65, 10.05))): beam(u, "wood", (*p, z + .82), (*q, z + .82), .06, one(c)); beam(u, "wood", (*p, z + .45), (*q, z + .45), .045, one(c))
    beam(u, "wood", (1.65, 10.05, z + .8), (1.65, 10.05, z + 1.75), .08, one(c)); u.put((1.65, 10.05, z + 2.05), -90)              # the star that gives the house its name
    for t in (.05, -.05): star(u, "brass", (0, 0, 0), .52, BRASS * 1.1, t, 8, .45)
    ring(u, "brass", (0, 0, 0), .33, .022, BRASS * .8, sides=20, k=5); u.put()
    beam(u, "wood", (.25, 8.95, z + .82), (1.5, 8.8, z + .1), .06, one(c)); e = float(roof(ys)) + .14
    for x in (2.05, 2.45): beam(u, "wood", (x, 4.75, F[2]), (x, ys, e), .06, one(c)); beam(u, "wood", (x, ys, e), (x, 9.35, RZ + .02), .06, one(c))
    for t in np.linspace(.12, .95, 7): p = V(0, 4.75, F[2]) + V(0, ys - 4.75, e - F[2]) * t; beam(u, "wood", p + X * 2.05, p + X * 2.45, .045, one(c))
    for t in np.linspace(.05, .95, 13): p = V(0, ys, e) + V(0, 9.35 - ys, RZ + .02 - e) * t; beam(u, "wood", p + X * 2.05, p + X * 2.45, .045, one(c))

STEPS = []          # the front steps before they sank
def veranda(s):
    st = weather(STONE * 1.2, 16)
    face(s, "earth", (0, 0, .5), X, Y, Z, (-2.1, 0), (.6, 12.4), [PORCH_PIT], c=tint(V(.30, .15, .085), .5, 1.2, 5), step=.4); reveal_floor(s, PORCH_PIT[::2] + PORCH_PIT[1::2], .5, .02); a, b, c, d = PORCH_PIT; face(s, "earth", (0, 0, .02), X, Y, Z, (a, c), (b, d), c=V(.05, .035, .025), step=2.)
    face(s, "stone", (-2.1, 0, 0), Y, Z, -X, (.6, 12.4), (-.6, .5), c=lambda p: st(p) * .5, step=.8); blocks(s, "stone", (-2.1, 0, 0), Y, -X, (.6, 12.4), (-.4, .4), [], st)
    for y, l in ((.6, -Y), (12.4, Y)): face(s, "stone", (0, y, 0), X, Z, l, (-2.1, 0), (-.6, .5), c=lambda p: st(p) * .5, step=.8); blocks(s, "stone", (0, y, 0), X, l, (-2.1, 0), (-.4, .4), [], st)
    for i, y in enumerate(np.arange(.6, 12.2, .985)): box(s, "stone", (-2.22, y + .012, .36), (-1.8, min(y + .973, 12.44), .52), one(STONE * 1.35, .12), .035)
    for i, z in enumerate((.17, .34)): STEPS.append(((-2.95 + .42 * i, 5.4 + .05 * i, -.5), (-2.1, 7.6 - .05 * i, z), one(STONE * 1.4, .08)))
    r = part("outside", "PorchRoof"); c = WOOD * 2.3; ys = [1., 3.2, 5.15, 7.85, 9.9, 12.]
    for i, y in enumerate(ys):
        box(r, "stone", (-1.99, y - .15, .5), (-1.71, y + .15, .7), one(STONE * 1.1), .03)
        if i == 1: n = mend("porch_post", "outside", (-1.85, y, .5), (-2.1, y - .3, .5), (-1.6, y + .3, 2.5), True); beam(n, "wood", (-1.9, y, .72), (-2.9, y - 1.6, .12), .16, one(c)); beam(n, "wood", (-1.9, 2.72, .5), (-1.82, 2.95, 2.4), .08, one(OLD * 1.3), sides=6); continue      # fallen; Kanchha's prop
        top = V(-1.85 + (.05 if i == 4 else 0), y + (.1 if i == 4 else 0), 2.35); beam(r, "wood", (-1.85, y, .7), top, .22, one(c, .06), w2=.85); box(r, "wood", top - V(.13, .13, .02), top + V(.13, .13, .1), one(c * 1.2), .02)
        for k in (0, 1): box(r, "wood", top + V(-.07, -.55 + .16 * k, .1 + .07 * k), top + V(.07, .55 - .16 * k, .17 + .07 * k), one(c * 1.2, .06), .015)
    beam(r, "wood", (-1.85, .7, 2.36), (-1.85, 5., 2.6), .14, one(c)); beam(r, "wood", (-1.85, 4.9, 2.6), (-1.85, 12.35, 2.6), .14, one(c)); a, b = V(-2.65, 12.75, 2.42), V(-2.65, .25, 2.17)
    miss = lambda a, b: (fbm(np.stack([a * .7, b * .9, 0 * a], 1), 3, 51) > .65) | ((a > 8.7) & (a < 9.7) & (b < 1.2)); h = PORCH_HOLE; SLOPES["porch"] = slope(r, a, b, (.02, 12.6, 3.27), (.02, .4, 3.27), miss, lambda p, K: np.where((fbm(p * .8, 3, 43) > .54)[:, None], vary(MOSS * 1.15, len(K), .18), K * 1.15), 0., gone=set(PORCH_SLATES), cut=[((12.75 - h[3]) / 12.5, (h[0] + 2.65) / 2.67, (12.75 - h[1]) / 12.5, (h[2] + 2.65) / 2.67)])
    d = V(2.52, 0, .82); L = np.linalg.norm(d); face(r, "wood", (-2.5, 0, 2.3), d / L, Y, -Z, (0, L), (4.9, 12.6), c=tint(WOOD * 1.5, .4, 2.), step=.5); d = V(2.52, 0, .92); q = [V(-2.5, .4, 2.08), V(-2.5, 4.9, 2.3), V(.02, 4.9, 3.12), V(.02, .4, 3.12)]; low = lambda x, y: (q[0] + (q[1] - q[0]) * (y - .4) / 4.5) * (.02 - x) / 2.52 + (q[3] + (q[2] - q[3]) * (y - .4) / 4.5) * (x + 2.5) / 2.52; SLOPES["porch_low"] = low
    for xa, ya, xb, yb in ((h[0], .4, h[2], h[1]), (h[0], h[3], h[2], 4.9), (h[2], .4, .02, 4.9)): Q = np.array([low(xa, ya), low(xa, yb), low(xb, yb), low(xb, ya)]); r.quads("wood", [Q[::-1] if np.cross(Q[1] - Q[0], Q[2] - Q[0])[2] > 0 else Q], WOOD * 1.5)          # round the hole
    for y in np.arange(.5, 12.7, .8): z = 2.42 - .25 * max(0, (5 - y) / 4.6); beam(r, "wood", (-2.6, y, z - .14), (0, y, 3.12), .11, one(WOOD * 2.1, .12), h=.13, caps=False)
    beam(r, "wood", (-2.62, .3, 2.1), (-2.62, 5, 2.34), .1, one(c), h=.2); beam(r, "wood", (-2.62, 5, 2.34), (-2.62, 12.7, 2.34), .1, one(c), h=.2)
def balcony():
    r = part("outside", "Balcony"); c = WOOD * 2.3; f = tint(c, .4, 2.)
    for i, y in enumerate(np.arange(-1.35, -.01, .225)): k = one(c, .15); [box(r, "wood", (a, y, 3.33), (b, y + .215, 3.4), k, .008) for a, b in spans((1, 7.6), [(BALCONY_GAP[i][0], 0, BALCONY_GAP[i][1], 0)] if i in BALCONY_GAP else [])]
    for x in (1.1, 3.2, 5.3, 7.5): beam(r, "wood", (x, 0, 2.45), (x, -1.2, 3.27), .11, one(c), h=.15); beam(r, "wood", (x, 0, 3.28), (x, -1.35, 3.28), .1, one(c)); beam(r, "wood", (x, -1.28, 3.4), (x, -1.28, 4.48), .1, one(c)); ball(r, "wood", (x, -1.28, 4.53), .07, c, 8, 5)
    beam(r, "wood", (1.05, -1.28, 4.4), (5.3, -1.28, 4.4), .08, one(c)); n = mend("balcony_rail", "balcony", (6.4, -1.28, 3.9), (5.4, -1.4, 3.42), (7.45, -1.1, 4.5), True); beam(n, "wood", (5.3, -1.28, 4.36), (7.45, -1.42, 3.62), .08, one(c)); beam(r, "wood", (1.05, -1.28, 3.52), (7.5, -1.28, 3.52), .06, one(c))
    for x in (1.05, 7.55): beam(r, "wood", (x, -1.28, 4.4), (x, 0, 4.4), .07, one(c)); [beam(r, "wood", (x, y, 3.4), (x, y, 4.38), .045, one(c), caps=False) for y in np.arange(-1.1, 0, .18)]
    for i, x in enumerate(np.arange(1.28, 5.25, .24)):
        if i not in (4, 11): beam(r, "wood", (x, -1.28, 3.52), (x, -1.28, 4.38), .075, one(c), caps=False)

lum = lambda c: 1 / (np.asarray(c) @ V(.3, .6, .1)); UPPER, BAND = (1, lum(CREAM)), (2, lum(OCHRE * 1.25))        # marks the painted walls for room.gdshader: which part, and how to turn its colour into light and dark
def inside():
    wall = lambda s: tint(CREAM, .16, .9, s); red = lambda s: tint(OCHRE * 1.25, .3, 1.4, s)
    for i, (name, (x0, y0, x1, y1, l, w, s, e, n_)) in enumerate(ROOMS.items()):
        n = part("room_" + name, "Walls"); z0 = F[l]; z1 = C[l] if l < 2 else 11.; dado = z0 + .85; top = None; kinks = ()
        ceil = {"hall2": lambda y: np.where(y < 7.6, dormer(y), roof(y)) - .22}.get(name, lambda y: roof(y) - .22) if l == 2 else None
        for side, look, o, u, ab, H in (("w", X, (x0, 0, 0), Y, (y0, y1), w), ("e", -X, (x1, 0, 0), Y, (y0, y1), e), ("s", Y, (0, y0, 0), X, (x0, x1), s), ("n", -Y, (0, y1, 0), X, (x0, x1), n_)):
            t = None if l < 2 else ceil if u is Y else (lambda a, y=o[1]: 0 * a + float(ceil(V(y))[0]))
            C_ = H + [WOUNDS[id][2] for id in cuts(name, side)]; n.mark = BAND; low_ = face(n, "plaster", o, u, Z, look, ab, (z0, dado), C_, red(i), .4); n.mark = UPPER; high = face(n, "plaster", o, u, Z, look, ab, (dado, z1), C_, wall(i), .4, t and (lambda a, t=t: t(a) + .05), (9.5, 7.6) if u is Y else ())
            for id in cuts(name, side): low = WOUNDS[id][2][1] < dado; n.mark = BAND if low else UPPER; rim(n, id, (red if low else wall)(i), *(low_ if low else high))
            n.mark = None
            d = V(*o) + look * .012                                                                 # skirting board and a wood rail over the red clay
            for a, b in spans(ab, [h for h in H if h[1] < z0 + .05]): lo, hi = np.sort(np.stack([d + u * a - look * .012, d + u * b + look * .015]), 0); box(n, "wood", lo + Z * z0, hi + Z * (z0 + .12), one(WOOD * 1.6, .06))
            for a, b in spans(ab, [h for h in H if h[1] < dado + .03 and h[3] > dado]): lo, hi = np.sort(np.stack([d + u * a - look * .012, d + u * b + look * .012]), 0); box(n, "wood", lo + Z * (dado - .025), hi + Z * (dado + .025), one(WOOD * 1.6, .06))
        pit = [PIT] if name in ("hall1", "hall2") else []; floor = tint(V(.46, .2, .1), .25, 1., i)
        broken = [(.5, 5.55, 1.75, 7.45)] if name == "living" else []
        if name in ("kitchen", "bath"): face(n, "plaster", (0, 0, z0), X, Y, Z, (x0, x1), (y0, y1), (), tint(STONE * 1.3, .3, 1.) if name == "bath" else floor, .3)
        else: planks(n, "wood", x0, y0, x1, y1, z0, pit + broken + sum(gaps(name).values(), []), HONEY * 1.05)
        beams = part("room_" + name, "Beams")
        if l < 2:
            hole = [PIT] if name in ("hall0", "hall1") else []; face(n, "wood", (0, 0, z1), X, Y, -Z, (x0, x1), (y0, y1), hole, tint(WOOD * 2.1, .3, 1.6, i), .5)
            for y in np.arange(y0 + .25, y1 - .1, .78):
                for a, b in spans((x0, x1), [(h[0], 0, h[2], 0) for h in hole if h[1] - .05 < y < h[3] + .05]): box(beams, "wood", (a, y, z1 - .17), (b, y + .16, z1), one(WOOD * 2.1, .1))
        else:
            for a, b in ((y0, min(y1, 7.6 if name == "hall2" else 9.5)), (7.6 if name == "hall2" else 9.5, y1)):
                if b - a < .05: continue
                za, zb = float(ceil(V(a + 1e-4))[0]), float(ceil(V(b - 1e-4))[0]); d = V(0, b - a, zb - za); L = np.linalg.norm(d); h = KITCHEN_HOLE; face(n, "wood", (0, a, za), X, d / L, -Z, (x0, x1), (0, L), [(h[0], (h[1] - a) * L / d[1], h[2], (h[3] - a) * L / d[1])] if name == "kitchen" and a < h[1] < b else (), tint(WOOD * 2.1, .3, 1.6, i), .45)
                for x in np.arange(x0 + .25, x1, .8): beam(beams, "wood", (x, a, za - .06), (x, b, zb - .06), .1, one(WOOD * 1.7, .1), h=.14, caps=False)
            if name in ("kitchen", "prayer"): beam(beams, "wood", (x0, 9.5, RZ - .42), (x1, 9.5, RZ - .42), .2, one(WOOD * 1.5), h=.24); [beam(beams, "wood", (x, y0, 8.75), (x, y1, 8.75), .14, one(WOOD * 1.5), h=.18) for x in ((1.7, 3.6) if name == "kitchen" else (8.2,))]
        if broken:                                                                                  # "There is no floor there to wipe them on."
            a, b, c, d = broken[0]; face(n, "earth", (0, 0, .36), X, Y, Z, (a, c), (b, d), c=tint(V(.13, .085, .055), .5, 2.), step=.3); reveal_floor(n, broken[0], .5, .36)
            for y in np.arange(b + .1, d, .55): box(n, "wood", (a, y, .37), (c, y + .09, .46), one(OLD))
            n = mend("living_floor", "living", ((a + c) / 2, (b + d) / 2, .5), (a, b, .48), (c, d, .64))
            for i_, y in enumerate(np.arange(b, d - .1, .19)): box(n, "floor", (c - (.12, .55, .2, .0, .75, .3, .1, .45, .05, .3)[i_ % 10], y + .005, .465), (c + .02, y + .183, .502), one(HONEY * .8, .15))
            for y0_, x_ in ((5.75, 1.0), (6.7, .85)): box(n, "floor", (.5, y0_, .465), (x_, y0_ + .18, .502), one(HONEY * .7, .15))
    P = [part("room_hall%d" % i, "Arches") for i in range(3)]                                                                # through the thick wall and the thin ones
    for a in ARCH + [ART, PRAY]:
        p = P[F.index(a[1])]; reveal(p, "w", a, 5., 6., tint(CREAM * .9, .2)); sill(p, "w", a, 5., 6.); y0, z0, y1, z1 = a
        for x in (4.96, 5.98): [box(p, "wood", (x, yy, z0), (x + .06, yy + .12, z1), one(WOOD * 1.7), .012) for yy in (y0 - .1, y1 - .02)]; box(p, "wood", (x, y0 - .22, z1 - .02), (x + .06, y1 + .22, z1 + .16), one(WOOD * 1.7), .012)
    for h, d0, d1 in ((P_LIB, 8.85, 9.), (P_ART, 8.85, 9.), (P_PRAY, 8.85, 9.), (P_BATH, 3.5, 3.65), (P_GUEST, 3.5, 3.65), (P_BED, 4.4, 4.6)):
        p = P[F.index(h[1])]; reveal(p, "s", h, d0, d1, WOOD * 1.8, "wood"); a, z0, b, z1 = h
        for lo, hi in (((a - .1, d0 - .02, z0), (a, d1 + .02, z1 + .1)), ((b, d0 - .02, z0), (b + .1, d1 + .02, z1 + .1)), ((a, d0 - .02, z1), (b, d1 + .02, z1 + .1))): box(p, "wood", lo, hi, one(WOOD * 1.8), .01)
    stairs(part("room_hall0", "Stairs"))
def spans(ab, holes):
    a, b = ab; out = []
    for h in sorted(holes): out.append((a, h[0])); a = h[2]
    return [(p, q) for p, q in out + [(a, b)] if q - p > .02]
def reveal_floor(n, h, z1, z0):
    a, b, c, d = h
    for o, u, ab, l in (((a, 0, 0), Y, (b, d), X), ((c, 0, 0), Y, (b, d), -X), ((0, b, 0), X, (a, c), Y), ((0, d, 0), X, (a, c), -Y)): face(n, "earth", o, u, Z, l, ab, (z0, z1), c=V(.12, .08, .05))
def stairs(p):
    c = WOOD * 2.2
    for f in F[:2]:
        for i in range(14):
            y, z = SY + i * ST, f + (i + 1) * SR
            if i < 13: k = one(c, .1); f == F[0] and i in TREADS or box(p, "wood", (6.03, y - .03, z - .045), (7.03, y + ST + .01, z), k)
            else: box(p, "wood", (6.03, y - .03, z - .045), (7.05, y + .1, z + .002), one(c, .08))
            boxes(p, "wood", (6.05, y, z - SR), (7.01, y + .02, z - .04), one(WOOD * 1.5, .08))
        a, b = V(0, SY - .1, f - .02), V(0, SY + 13 * ST, f + 2.68)
        for x in (6.03, 7.01): beam(p, "wood", a + X * x + Z * .1, b + X * x + Z * .1, .05, one(c * .9), h=.3)
        rail = [V(7.03, SY - .08, f + .95), V(7.03, SY + 13 * ST, f + 2.9 + .92)]; tube(p, "wood", bend(rail[0] - Z * .02, rail[1], (7.03, PIT[3] + .02, f + 2.9 + .92)), .035, one(HONEY * .8), 6)
        for q, t in ((SY - .06, f), (SY + 13 * ST + .02, f + 2.9)): box(p, "wood", (6.98, q - .05, t), (7.08, q + .05, t + 1.05), one(c), .012); ball(p, "brass", (7.03, q, t + 1.1), .06, BRASS * .7, 10, 6)
        for i in range(1, 13, 2): y = SY + (i + .5) * ST; z = f + (i + 1) * SR; beam(p, "wood", (7.03, y, z), (7.03, y, z + .82), .06, one(c), caps=False)
        g = f + 2.9; torn = LANDING if f == F[0] else (9, 9); k = one(HONEY * .8); [tube(p, "wood", [(7.1, a, g + .92), (7.1, b, g + .92)], .035, k, 6) for a, b in spans((PIT[1] - .05, PIT[3]), [(torn[0], 0, torn[1], 0)] if f == F[0] else [])]; box(p, "wood", (7.05, PIT[1] - .1, g), (7.15, PIT[1], g + 1.05), one(c), .012); ball(p, "brass", (7.1, PIT[1] - .05, g + 1.1), .06, BRASS * .7, 10, 6)
        tube(p, "wood", [(6.0, PIT[1] - .05, g + .92), (7.1, PIT[1] - .05, g + .92)], .035, one(HONEY * .8), 6) if f == F[1] else None
        for y in np.arange(PIT[1] + .35, PIT[3] - .1, .42): k = one(c); torn[0] < y < torn[1] or beam(p, "wood", (7.1, y, g), (7.1, y, g + .9), .06, k, caps=False)
        for lo, hi, l, o, u in (((PIT[1], PIT[3]), 0, X, (6.05, 0, 0), Y), ((PIT[1], PIT[3]), 0, -X, (7.05, 0, 0), Y), ((6.05, 7.05), 0, Y, (0, PIT[1], 0), X), ((6.05, 7.05), 0, -Y, (0, PIT[3], 0), X)): face(p, "wood", o, u, Z, l, lo, (g - .25, g), c=WOOD * 1.8)

def walls(b, seen=False):
    """Every wall as plain boxes. seen=True leaves the windows open too, for the shadows."""
    w = lambda L: L if seen else []
    def wall(axis, d0, d1, a0, a1, z0, z1, doors=()):
        c = lambda p, q, r, t: b(*((d0, p, r, d1, q, t) if axis else (p, d0, r, q, d1, t)))
        for p, q in spans((a0, a1), doors): c(p, q, z0, z1)
        for h in doors:
            for q in ((h[3], z1), (z0, h[1])): q[1] - q[0] > .02 and c(h[0], h[2], *q)
    G0, G1, G2 = (.5, 3.15), (3.4, 6.05), (6.3, 8. if seen else 11.); wall(1, 0, .5, 0, 13, *G0, [DOOR] + w(WEST[0])); wall(1, 10.5, 11, 0, 13, *G0, [BACK]); wall(0, 0, .5, 0, 11, *G0, w(SOUTH[0])); wall(0, 12.5, 13, 0, 11, *G0, w(NORTH[0]))
    wall(1, 0, .5, 0, 13, *G1, w([BAY] + WEST[1])); wall(1, 10.5, 11, 0, 13, *G1, w(EAST[1])); wall(0, 0, .5, 0, 11, *G1, [BALCONY] + w(SOUTH[1])); wall(0, 12.5, 13, 0, 11, *G1, w(NORTH[1]))
    wall(1, 0, .5, 6, 13, *G2, w(WEST[2][:2])); wall(1, 10.5, 11, 4.3, 13, *G2, w(EAST[2])); wall(0, 12.5, 13, 0, 11, *G2, w(NORTH[2])); wall(0, 6, 6.4, 0, 5.8, *G2, [KDOOR] + w(SOUTH[2])); wall(0, 4.3, 4.6, 5.8, 11, *G2, [HDOOR]); wall(1, 5.8, 6, 4.3, 6.4, *G2)
    wall(1, 5, 6, .5, 12.5, *G0, ARCH[:1]); wall(1, 5, 6, .5, 12.5, *G1, [ARCH[1], ART]); wall(1, 5, 6, 6.4, 12.5, *G2, [ARCH[2], PRAY])
    for d0, d1, x0, x1, g, h in ((8.85, 9, 6, 10.5, G0, P_LIB), (3.5, 3.65, 6, 10.5, G0, P_BATH), (8.85, 9, 6, 10.5, G1, P_ART), (3.5, 3.65, 6, 10.5, G1, P_GUEST), (4.4, 4.6, .5, 5, G1, P_BED), (8.85, 9, .5, 5, G1, None), (8.85, 9, 6, 10.5, G2, P_PRAY)): wall(0, d0, d1, x0, x1, *g, [h] if h else [])
def far():
    """The whole house for the valley: painted walls, dark windows, roofs and the thickest timbers. One mesh, one material. Shown from about 47 m on."""
    n = part("outside", "Far", solid=False); st, br, pl = weather(STONE * 1.45, 1), weather(BRICK * 1.8, 4, damp=.35), weather(PLASTER * 1.05, 7, damp=.4); i_ = .04
    for i, (L, o, u, look) in enumerate(((13, V(i_, 0, 0), Y, -X), (11, V(0, i_, 0), X, -Y), (11, V(0, 13 - i_, 0), X, Y), (13, V(11 - i_, 0, 0), Y, X))):
        for z0, z1, c in ((-.7, 3.3, lambda p: st(p) * V(.74, .82, .98)), (3.3, 6.36, br)): face(n, "plaster", o, u, Z, look, (0, L), (z0, z1), c=c, step=3.4)
        if i != 1: top = (roof, None, lambda x: 0 * x + roof(13.), lambda y: np.maximum(roof(y), np.where(y < 7.6, dormer(y), 0)))[i]; a0 = (6., 0, 0., 4.3)[i]; face(n, "plaster", o, u, Z, look, (a0, L), (6.36, 6.95), c=br, step=3.4); face(n, "plaster", o, u, Z, look, (a0, L), (6.95, float(roof(13.)) if i == 2 else RZ), c=pl, step=2.6, top=lambda a, top=top: top(a) - .02, kinks=() if i == 2 else (9.5, 7.6))
        for lvl in ((WEST, SOUTH, NORTH, EAST)[i] if i != 1 else SOUTH[:2]):
            for h in lvl:
                for e, d, c in ((.14, .02, WOOD * 1.7), (0, .05, V(.02, .03, .045))): q = np.array([o + u * a + Z * z + look * d for a, z in ((h[0] - e, h[1] - e), (h[2] + e, h[1] - e), (h[2] + e, h[3] + e), (h[0] - e, h[3] + e))]); n.quads("plaster", [q if np.cross(u, Z) @ look > 0 else q[::-1]], c)
        for z in (3.38, 6.28): p, q = o - u * .1 + look * .06, o + u * (L + .1) + look * .06; boxes(n, "plaster", np.minimum(p, q) - .07 + Z * z, np.maximum(p, q) + .07 + Z * z, WOOD * 1.7)
    tiles = lambda s: lambda p: np.where((fbm(p * .8, 3, s) > .53)[:, None], MOSS * 1.15, TILE * 1.05)
    for (x0, y0, z0), (x1, y1, z1), s in (((-1.3, 5.2, roof(5.2)), (12, 9.5, RZ), 41), ((-1.3, 14.1, roof(14.1)), (12, 9.5, RZ), 43), ((5.85, 3.6, dormer(3.6)), (11.4, 7.6, dormer(7.6)), 45), ((-2.6, .3, 2.2), (0, 12.7, 3.12), 43)):
        porch = x1 == 0; w = V(x1 - x0, 0, z1 - z0) if porch else V(0, y1 - y0, z1 - z0); W = np.linalg.norm(w); w = w / W; u = Y if porch else X; up = np.cross(u, w); up = up * np.sign(up[2]); face(n, "plaster", (x0, y0, z0), u, w, up, (0, y1 - y0 if porch else x1 - x0), (0, W), c=tiles(s), step=1.4); face(n, "plaster", V(x0, y0, z0) - up * .12, u, w, -up, (0, y1 - y0 if porch else x1 - x0), (0, W), c=lambda p: 0 * p + WOOD * 1.4, step=4.)
    for y in (5.25, 14.05): beam(n, "plaster", (-1.32, y, roof(y) - .05), (-1.32, 9.5, RZ - .05), .13, one(WOOD * 2.1), h=.36)
    for y in (1., 5.15, 7.85, 9.9, 12.): boxes(n, "plaster", (-1.95, y - .11, .5), (-1.73, y + .11, 2.4), one(WOOD * 2.2))
    for lo, hi, _, c in (((-2.1, .6, -.6), (0, 12.4, .5), "stone", STONE), ((1., -1.35, 3.2), (7.6, 0, 3.4), "wood", WOOD * 2), ((1., -1.35, 3.4), (7.6, -1.28, 4.4), "wood", WOOD * 1.3), ((-.7, BAY[0], 3.8), (0, BAY[2], 5.75), "wood", WOOD * 1.6), ((0, 0, 6.3), (.2, 6, 7.1), "brick", BRICK * 1.6), ((0, 0, 6.3), (11, .2, 7.1), "brick", BRICK * 1.6), ((10.8, 0, 6.3), (11, 4.3, 7.1), "brick", BRICK * 1.6), ((.2, .2, 6.2), (10.8, 5.9, 6.32), "stone", STONE), ((5.1, 9.7, 10.4), (5.9, 10.5, 12.7), "brick", BRICK * 1.6)): boxes(n, "plaster", lo, hi, c)
    for o, L in (((0, 6, 0), 5.8), ((5.8, 4.3, 0), 5.2)): face(n, "plaster", o, X, Z, -Y, (0, L), (6.3, 8.9), c=lambda p: pl(p) * .8, step=2.)      # behind the terrace
    face(n, "plaster", (5.8, 4.3, 0), Y, Z, -X, (0, 1.7), (6.3, 8.9), c=pl, step=2.); boxes(n, "plaster", (3., 5.96, 6.3), (3.95, 6, 8.3), WOOD * 1.4); lathe(n, "plaster", (*DC[:2], 6.4), [(DR, 0), (DR, .7), (DR * .72, .7 + DR * .7), (0, .7 + DR)], [BRICK, V(.17, .3, .27), V(.17, .3, .27)], 8)
    beam(n, "plaster", (1.65, 10.05, RZ - .6), (1.65, 10.05, RZ + 1.6), .1, WOOD * 1.6); n.put((1.65, 10.05, RZ + 1.9), -90); star(n, "plaster", (0, 0, 0), .6, BRASS * 1.1, .06, 8, .45); n.put()

@njit(cache=True)
def _picture(P, both, size, near, seen):
    """Paints triangles (x, y in pixels, z towards the eye) into one picture and keeps for each how many pixels it fills in its best picture."""
    who = np.full(size, -1, np.int64); z = np.full(size, -1e9); n = np.zeros(len(P), np.int64)
    for t in range(len(P)):
        a, b, c = P[t]; k = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if k == 0 or (k < 0 and not both[t]): continue
        for i in range(max(0, math.ceil(min(a[0], b[0], c[0]))), min(size[0] - 1, math.floor(max(a[0], b[0], c[0]))) + 1):
            for j in range(max(0, math.ceil(min(a[1], b[1], c[1]))), min(size[1] - 1, math.floor(max(a[1], b[1], c[1]))) + 1):
                u = ((b[0] - i) * (c[1] - j) - (b[1] - j) * (c[0] - i)) / k; v = ((c[0] - i) * (a[1] - j) - (c[1] - j) * (a[0] - i)) / k; w = 1 - u - v
                if u < 0 or v < 0 or w < 0: continue
                d = u * a[2] + v * b[2] + w * c[2]
                if d > z[i, j] + near: z[i, j] = d; who[i, j] = t
    for t in who.ravel():
        if t >= 0: n[t] += 1
    for t in range(len(P)): seen[t] = max(seen[t], n[t])
def mid():
    """The house from the yard and the road, 24 to 47 m away: the `plain` twins of all outer parts in one mesh, without what nobody can see from there:
    painted from 120 sides with 2.5 cm to the pixel, a triangle that never fills more than six is left out."""
    n = part("outside", "Mid", solid=False); n.plain = None; T, C, M, K = [], [], [], []; same = dict(paving="stone", earth="stone")
    for p in FILES["outside"] + FILES["roof"]:
        for m, q in (p.plain or {}).items() if p.name not in ("Far", "Shade", "Glass", "DomeGlass") else ():
            for v, c, _, w in q: T.append(v + p.at - n.at); C.append(c); M.append(np.full(v.shape, np.nan) if w is None else w); K += [same.get(m, m)] * len(v)
    T, C, M, K = np.concatenate(T).astype(float), np.concatenate(C), np.concatenate(M), np.array(K); seen = np.zeros(len(T), np.int64); lo, hi = T.min((0, 1)), T.max((0, 1)); half = np.linalg.norm(hi - lo) / 2; px = .025; size = (int(2 * half / px) + 2,) * 2
    for e in np.radians((-25, -10, 5, 25, 50)):
        for a in np.radians(np.arange(0, 360, 15)):
            z = V(math.cos(e) * math.sin(a), math.sin(e), math.cos(e) * math.cos(a)); x = V(math.cos(a), 0, -math.sin(a)); y = np.cross(z, x); P = (T - (lo + hi) / 2) @ np.stack([x, y, z], 1); P[..., :2] = (P[..., :2] + half) / px; _picture(P, K == "leaf", size, .002, seen)
    seen = seen > 6
    for m in dict.fromkeys(K): k = seen & (K == m); n.parts[m] = [(T[k].astype(np.float32), C[k], None, M[k].astype(np.float32))]
    print("mid:", len(T), "triangles,", seen.sum(), "of them seen")

def shade():
    """The only thing of the house itself that throws shadows: walls with their windows, floors, roofs and posts as plain boxes."""
    n = part("outside", "Shade", solid=False); b = lambda *r: boxes(n, "plaster", r[:3], r[3:], V(1, 1, 1)); walls(lambda *q: b(*(V(*q) + V(.04, .04, 0, -.04, -.04, 0))), True); x0, y0, x1, y1 = PIT
    for f in F[1:]:
        for a in ((0, 0, 11, y0), (0, y1, 11, 13), (0, y0, x0, y1), (x1, y0, 11, y1)): b(a[0], a[1], f - .22, a[2], a[3], f - .04)
    for z in np.arange(8., RZ - .4, .7):                                                            # gables
        w = float(RZ - .75 - z) / SL
        for x in (.1, 5.3, 10.6): b(x, max(6, 9.5 - w), z, x + .3, min(13, 9.5 + w), z + .7)
    for y in (1., 5.15, 7.85, 9.9, 12.): b(-1.93, y - .08, .5, -1.77, y + .08, 2.4)
    for q in ((1., -1.35, 3.22, 7.6, 0, 3.36), (-.68, 4.75, 3.7, 0, 8.25, 3.9), (-.68, 4.75, 5.66, 0, 8.25, 5.8), (.04, 0, 6.3, .16, 6, 7.), (0, .04, 6.3, 11, .16, 7.), (10.84, 0, 6.3, 10.96, 4.3, 7.), (5.25, 9.85, 10.4, 5.75, 10.35, 12.5)): b(*q)
    for a, b_, c, d in (((-1.3, 5.2), (12, 9.5), roof(5.2), RZ), ((-1.3, 14.1), (12, 9.5), roof(14.1), RZ), ((5.85, 3.6), (11.4, 7.6), dormer(3.6), dormer(7.6)), ((-2.5, .4), (0, 12.6), None, None)):
        q = V((a[0], a[1], c), (b_[0], a[1], c), (b_[0], b_[1], d), (a[0], b_[1], d)) if c else V((-2.65, .25, 2.17), (0, .25, 3.1), (0, 12.75, 3.1), (-2.65, 12.75, 2.4)); q = q - V(0, 0, .08); n.quads("plaster", [q, q[::-1]])

def bump():
    """What the player walks on and into: plain boxes and ramps."""
    n = part("bump", "Ground-colonly", solid=False); m = part("bump", "Walls-colonly", solid=False); b = lambda q, *r: boxes(q, "x", r[:3], r[3:], V(1, 1, 1))
    b(n, 0, 0, -.8, 11, 13, .5); b(n, -2.1, .6, -.8, 0, 12.4, .5); b(n, 1, -1.35, 3.2, 7.6, 0, 3.4)
    for f in F[1:]:                                                                                 # floors, with the stairwell left open
        x0, y0, x1, y1 = PIT
        for a in ((0, 0, 11, y0), (0, y1, 11, 13), (0, y0, x0, y1), (x1, y0, 11, y1)): b(n, a[0], a[1], f - .25, a[2], a[3], f)
    def prism(q, P, axis, a, c):                                                                    # a flat outline pushed along x or y
        P = np.asarray(P, float); u = lambda t: np.column_stack([np.full(len(P), t), P]) if axis == 0 else np.column_stack([P[:, 0], np.full(len(P), t), P[:, 1]]); A, B = u(a), u(c); j = np.roll(np.arange(len(P)), -1)
        outward(q, "x", [np.stack([A, A[j], B[j], B], 1), A[None], B[None]], (A.mean(0) + B.mean(0)) / 2, V(1, 1, 1))
    for f in F[:2]:
        y0, y1 = SY - ST, SY + 13 * ST; prism(n, [(y0, f), (y1, f + 2.9), (y1, f + 2.65), (y0 + .3, f)], 0, 6., 7.05); prism(m, [(SY, f), (y1, f + 2.7), (y1, f + 3.8), (SY, f + 1.)], 0, 7.03, 7.08); b(m, 7.05, PIT[1] - .1, f + 2.9, 7.12, y1, f + 3.9)
    b(m, 6., PIT[1] - .08, F[2], 7.1, PIT[1], F[2] + 1.)
    prism(n, [(-3.2, -.02), (-2.1, .5), (-2.1, -.3), (-3.2, -.3)], 1, 5.4, 7.6); prism(n, [(12.2, -.02), (11., .5), (11., -.3), (12.2, -.3)], 1, 5.6, 7.)
    walls(lambda *q: b(m, *q))
    for a in ((0, 0, 6.3, .2, 6, 7.4), (0, 0, 6.3, 11, .2, 7.4), (10.8, 0, 6.3, 11, 4.3, 7.4), (1, -1.35, 3.4, 7.6, -1.25, 4.5), (.95, -1.35, 3.4, 1.05, 0, 4.5), (7.55, -1.35, 3.4, 7.65, 0, 4.5)): b(m, *a)
    b(m, DC[0] - DR, DC[1] - DR, 6.3, DC[0] + DR, DC[1] + DR, 8.2); b(m, 1.98, 4.7, 6.3, 2.52, 5.3, 8.)
    for y in (1., 3.2, 5.15, 7.85, 9.9, 12.): b(m, -1.97, y - .12, .5, -1.73, y + .12, 2.5)
