"""Things with which the player furnishes the house: art/models/decor/<id>.glb, listed in data/home.json under "things".
All: "$PY" tools/decor.py    Some: "$PY" tools/decor.py rug_ mirror    Then import. The axes are those of tools/house_parts.py: y is north, z is up, the front looks to minus y.
A standing thing stands on z 0 round the origin; a hanging thing has its back on y 0 and the origin in its middle. An empty node "Flame" says where it burns."""
import house_parts
house_parts.warp = lambda p: np.asarray(p, float)          # the house leans, what one carries about does not
from house_story import *

OUT = "art/models/decor/"
IMPORT = '[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[params]\n\nimport_script/path="res://tools/decor_import.gd"\n'
RED2, BLUE, WOOL, INK, LEAFY, SUN = V(.50, .045, .035), V(.035, .085, .24), V(.66, .57, .43), V(.025, .035, .05), V(.07, .16, .035), V(.80, .42, .04)
C3 = lambda c, k=.05: one(V(*c), k)

# ---- shapes several things share

def weave(n, path, w, grid, pal, mat="cloth", back=False, x=0.):
    """Cloth, cell by cell: the rows of the grid (numbers of the palette) lie along a line of (y, z); equal neighbours are one patch."""
    P = np.asarray(path, float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; t = np.linspace(0, s[-1], len(grid) + 1); y, z = np.interp(t, s, P[:, 0]), np.interp(t, s, P[:, 1]); X_ = x + np.linspace(-w / 2, w / 2, grid.shape[1] + 1); Q, K = [], []
    for r, row in enumerate(grid):
        cut = np.r_[0, np.flatnonzero(np.diff(row)) + 1, len(row)]
        for a, b in zip(cut[:-1], cut[1:]): Q.append([(X_[a], y[r], z[r]), (X_[b], y[r], z[r]), (X_[b], y[r + 1], z[r + 1]), (X_[a], y[r + 1], z[r + 1])]); K.append(pal[row[a]])
    K = np.array(K) * (1 + G.normal(0, .035, (len(K), 1))); n.quads(mat, Q, K)
    if back: n.quads(mat, np.array(Q)[:, ::-1], K * .7)
def dhaka_grid(rows, cols, edge=2):
    """Bands of stepped diamonds and zigzags, as they weave them in Palpa and Tehrathum. 0 red, 1 cream, 2 dark, 3 yellow, 4 green"""
    i, j = np.indices((rows, cols)); j = np.abs(j - (cols - 1) / 2); r = i % 24; d = np.floor(np.abs(r - 6.5) + np.abs((j + 6) % 12 - 5.5)); g = np.select([d < 2, d < 4, d < 6, d < 7], [3, 2, 1, 4], 0)
    zig = np.floor(np.abs(j % 8 - 3.5)) + 16; g = np.where(r >= 14, np.select([(r == 14) | (r == 23), r == np.floor(zig), r == np.floor(zig) + 1, r == np.floor(zig) + 3], [1, 3, 1, 4], 2), g)
    e = np.minimum(np.minimum(i, rows - 1 - i), np.indices((rows, cols))[1].clip(0, None)); e = np.minimum(e, cols - 1 - np.indices((rows, cols))[1]); return np.where(e < edge, 2, np.where(e == edge, 1, g)).astype(int)
DHAKA = [RED2, WOOL * 1.05, INK, SUN, V(.06, .20, .09)]
def fringe(n, x0, x1, y, z, d, k=26, c=WOOL):
    for x in np.linspace(x0, x1, k): beam(n, "cloth", (x, y, z), V(x + G.normal(0, .004), y, z) + V(*d), .010, C3(c), sides=3, caps=False)
def carpet(n, w, d, grid, pal, c): boxes(n, "cloth", (-w / 2, -d / 2, 0), (w / 2, d / 2, .012), c * .6); weave(n, [(-d / 2, .0145), (d / 2, .0145)], w, grid, pal); [beam(n, "cloth", (s * w / 2, y, .008), (s * (w / 2 + .05), y + G.normal(0, .006), .004), .012, C3(WOOL), sides=3, caps=False) for s in (-1, 1) for y in np.linspace(-d / 2 + .01, d / 2 - .01, int(d / .04))]
def pad(n, at, w, d, h, colour, k=12):
    """a plump cushion; colour(u, v) for u, v from -1 to 1"""
    u, v = np.meshgrid(np.linspace(-1, 1, k + 1), np.linspace(-1, 1, k + 1), indexing="ij"); s = np.sqrt(np.clip((1 - u ** 4) * (1 - v ** 4), 0, 1)); sh = 1 - .07 * np.abs(u * v); f = lambda A: np.stack([A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:]], 2).reshape(-1, 4, A.shape[-1]); um, vm = ((A[:-1, :-1] + A[1:, 1:]) / 2 for A in (u, v)); K = np.array([colour(a, b) for a, b in zip(um.ravel(), vm.ravel())])
    for g in (1, -1):
        P = np.stack([at[0] + u * w / 2 * sh, at[1] + v * d / 2 * sh, at[2] + h / 2 + g * s * h / 2 - (.12 * h * np.exp(-(u ** 2 + v ** 2) * 9) if g > 0 else 0)], -1); m = np.stack([u ** 3 * .8, v ** 3 * .8, g * (.25 + s)], -1); m /= np.linalg.norm(m, axis=-1, keepdims=True); n.quads("cloth", f(P)[:, ::g], K * G.uniform(.95, 1.05, (len(K), 1)), f(m)[:, ::g])
def head(n, p, r, c, sides=8): c = one(V(*c), .12); lathe(n, "cloth", p, [(.5 * r, -.55 * r), (r, -.12 * r), (.97 * r, .28 * r), (.66 * r, .66 * r), (.28 * r, .70 * r), (0, .56 * r)], [c * .55, c * .9, c * 1.12, c * 1.25, c * .8], sides)          # one marigold
def leaf(n, p, yaw, L, w, up=.9, droop=1.6, c=LEAFY, k=5):
    """one long leaf that rises and bends over"""
    t = np.linspace(0, 1, k + 1); a = up - droop * t; d = V(math.cos(yaw), math.sin(yaw), 0); e = V(-math.sin(yaw), math.cos(yaw), 0); q = np.cumsum(np.r_[0, np.cos(a[:-1])]) * L / k, np.cumsum(np.r_[0, np.sin(a[:-1])]) * L / k; m = V(*p) + np.outer(q[0], d) + np.outer(q[1], Z); b = w * np.sin(math.pi * np.clip(t * .93 + .05, 0, 1)) ** .8; c = one(V(*c), .12)
    for s in (-1, 1): r = m + np.outer(b * s, e) + np.outer(b * .35, Z); f = np.stack([m[:-1], r[:-1], r[1:], m[1:]], 1); n.quads("leaf", f if s < 0 else f[:, ::-1], c * (1.12 if s < 0 else .92))
def yarn(n, p, r, c):
    ball(n, "cloth", p, r, C3(c), 8, 5); [tube(n, "cloth", V(*p) + r * 1.02 * np.stack([np.cos(a) * math.cos(b), np.sin(a), np.cos(a) * math.sin(b)], 1) @ V([1, 0, 0], [0, math.cos(b * 2), math.sin(b * 2)], [0, -math.sin(b * 2), math.cos(b * 2)]), .005, V(*c) * 1.25, 3) for b in (.3, 1.9) for a in [np.linspace(0, 2 * math.pi, 10)]]

# ---- on the floor

def rug_red(n): carpet(n, 1.70, 1.10, dhaka_grid(38, 56), DHAKA, RED2)
def rug_blue(n):
    """wool from the high valleys: a key border, a field like the night, three round medallions"""
    r, c = 40, 72; i, j = np.indices((r, c)); e = np.minimum(np.minimum(i, r - 1 - i), np.minimum(j, c - 1 - j)); along = np.where(np.minimum(i, r - 1 - i) == e, j, i); g = np.zeros((r, c), int); g[:] = 0
    m = np.min([np.hypot(i - 19.5, (j - q)) + 0 * i for q in (17.5, 35.5, 53.5)], 0); a = np.min([np.where(np.hypot(i - 19.5, j - q) < 9, np.abs(np.cos(2 * np.arctan2(i - 19.5, j - q))), 9) for q in (17.5, 35.5, 53.5)], 0); g = np.select([m < 1.6, m < 4.6, m < 6.2, (m < 8.4)], [3, np.where(a > .55, 1, 4), 1, 3], 0)
    g = np.where((g == 0) & (((i - 19.5) ** 2 > 90) & ((i + j) % 9 == 4) & ((i - j) % 9 == 4)), 5, g); key = (along % 6 < 3) == (e < 4); g = np.select([e < 1, e < 2, e < 6, e < 7], [4, 3, np.where(key, 2, 3), 1], g); carpet(n, 1.75, .98, g, [BLUE, WOOL * 1.05, V(.36, .06, .035), V(.62, .30, .06), V(.05, .22, .25), BLUE * 2.2], BLUE)
def rug_round(n):
    """braided from old saris and shirts"""
    pal = [RED2, WOOL, V(.05, .16, .20), SUN * .8, V(.30, .10, .16), V(.10, .19, .08)]; lathe(n, "cloth", (0, 0, 0), [(.64, .0), (.64, .008), (0, .008)], WOOL * .3, 40)
    for q in range(10):
        r0, r1 = .065 * q, .065 * q + .062; k = 12 + q * 4; a = np.linspace(0, 2 * math.pi, k + 1) + q * .3; at = lambda r, z, o=0.: np.stack([np.cos(a + o) * r, np.sin(a + o) * r, 0 * a + z], 1); A, B, D = at(r0, .008), at((r0 + r1) / 2, .024, .10 / (q + 1)), at(r1, .006); two = np.array([pal[q % 6], pal[(q * 5 + 2) % 6]])[np.arange(k) % 3 // 2]; two = vary(np.ones(3), k, .06) * two
        n.quads("cloth", np.stack([A[:-1], B[:-1], B[1:], A[1:]], 1), two); n.quads("cloth", np.stack([B[:-1], D[:-1], D[1:], B[1:]], 1), two * .9)
def floor_cushion(n):
    pal = lambda u, v: RED2 * .9 if max(abs(u), abs(v)) > .82 else SUN * .85 if max(abs(u), abs(v)) > .66 else [V(.05, .17, .19), WOOL, RED2][int((abs(u) + abs(v)) * 3.2) % 3]
    pad(n, (0, 0, 0), .56, .56, .17, pal, 14); [tube(n, "cloth", [(s * .245, t * .245, .085), (s * .29, t * .29, .06), (s * .30, t * .30, .012)], .016, SUN, 6, .022) for s in (-1, 1) for t in (-1, 1)]; ball(n, "cloth", (0, 0, .152), (.022, .022, .012), SUN, 8, 4)
def stool(n):
    """mudha: crossed bamboo, tied at the waist, a cushion of dhaka cloth"""
    c = V(.46, .30, .12); lathe(n, "cloth", (0, 0, 0), [(.16, .01), (.115, .20), (.16, .39)], c * .3, 12)
    for a in np.arange(18) * math.pi / 9:
        for s in (-1, 1): p = lambda r, b, z: V(math.cos(a + b * s) * r, math.sin(a + b * s) * r, z); beam(n, "cloth", p(.195, 0, .0), p(.130, .42, .20), .016, one(c, .12), sides=4, caps=False); beam(n, "cloth", p(.130, .42, .20), p(.195, .84, .40), .016, one(c, .12), sides=4, caps=False)
    for z, r in ((.015, .20), (.20, .138), (.40, .20)): ring(n, "cloth", (0, 0, z), r, .014, c * .7 if z != .2 else RED2, "z", 18, 5)
    lathe(n, "cloth", (0, 0, .40), [(.19, 0), (.205, .02), (.185, .05), (.10, .062), (.05, .062), (0, .055)], [RED2 * .8, RED2, INK, SUN, RED2], 18)
def low_table(n):
    """a choki with bowed legs and a carved apron"""
    c = HONEY * 1.05; box(n, "wood", (-.46, -.29, .335), (.46, .29, .37), C3(c), .012); box(n, "wood", (-.43, -.26, .32), (.43, .26, .336), c * .7)
    for x in (-1, 1):
        for y in (-1, 1): p = V(x * .385, y * .215, 0); q = [p + V(0, 0, .33), p + V(x * .025, y * .025, .23), p + V(-x * .005, -y * .005, .09), p + V(x * .03, y * .03, .006)]; [beam(n, "wood", q[i], q[i + 1], w, c * .85, sides=8, w2=w2) for i, (w, w2) in enumerate(((.085, .95), (.08, .65), (.052, 1.3)))]; ball(n, "brass", p + V(x * .03, y * .03, .021), (.042, .042, .021), BRASS * .8, 8, 4)
    for s in (-1, 1): box(n, "wood", (-.36, s * .235 - .011, .245), (.36, s * .235 + .011, .32), c * .8, .004); box(n, "wood", (s * .405 - .011, -.19, .245), (s * .405 + .011, .19, .32), c * .8, .004)
    for x in np.linspace(-.29, .29, 5): star(n, "wood", (x, -.247, .283), .030, c * 1.5, .010, 8, .5); beam(n, "wood", (x - .06, -.235, .245), (x + .06, -.235, .245), .034, c * .7, sides=6)
    weave(n, [(-.292, .27), (-.293, .371), (-.28, .3725), (.28, .3725), (.293, .371), (.292, .27)], .26, dhaka_grid(46, 14, 1), DHAKA); [fringe(n, -.125, .125, s * .292, .27, (0, 0, -.03), 13) for s in (-1, 1)]
def bookshelf(n):
    w, h, d = .92, 1.34, .28; c = WOOD * 2.2; [box(n, "wood", (x, -d / 2, 0), (x + .035, d / 2, h), C3(c), .006) for x in (-w / 2, w / 2 - .035)]; box(n, "wood", (-w / 2 - .03, -d / 2 - .025, h), (w / 2 + .03, d / 2, h + .045), c * 1.2, .012); box(n, "wood", (-w / 2, d / 2 - .014, .05), (w / 2, d / 2, h), c * .5); box(n, "wood", (-w / 2 + .035, -d / 2 + .012, 0), (w / 2 - .035, -d / 2 + .03, .07), c * .8)
    levels = (.07, .50, .93); [box(n, "wood", (-w / 2 + .035, -d / 2 + .006, z - .03), (w / 2 - .035, d / 2 - .014, z), C3(c * 1.15), .004) for z in levels]; [star(n, "wood", (x, -d / 2 - .025, h + .022), .024, HONEY * 1.3, .008) for x in (-.4, -.2, 0, .2, .4)]
    y = d / 2 - .03; books(n, -.42, .10, y, .07, .19, .34, .26); books(n, -.42, -.05, y, .50, .18, .31, .20); books(n, .02, .42, y, .93, .18, .28, .17); pot(n, (.27, 0, .07), .11, .19, COPPER, lid=True); [jar(n, (.06 + .13 * i, 0, .50), .05, .16 - .02 * i, k) for i, k in enumerate((V(.5, .3, .05), V(.4, .09, .03), V(.25, .3, .1)))]
    clay(n, (-.24, 0, .93), .62); [leaf(n, (-.24, 0, 1.03), a, .20, .028, .8, 2.4) for a in np.arange(9) * .7]
def chest_small(n):
    """a painted chest from the north: red, with a lotus and clouds"""
    a, b = .33, .19; c = V(.36, .045, .03); box(n, "paint", (-a, -b, .05), (a, b, .30), c, .008); [box(n, "wood", (x, y, 0), (x + .07, y + .07, .06), WOOD * 2, .008) for x in (-a, a - .07) for y in (-b, b - .07)]; t = np.linspace(-1, 1, 9); y, z = t * (b + .012), .30 + .085 * np.sqrt(np.clip(1 - t ** 2 * .9, 0, 1)) - .02; Q = [[(-a - .012, y[i], z[i]), (a + .012, y[i], z[i]), (a + .012, y[i + 1], z[i + 1]), (-a - .012, y[i + 1], z[i + 1])] for i in range(8)]; n.quads("paint", Q, vary(c * 1.15, 8, .05))
    for s in (-1, 1): e = np.stack([0 * y + s * (a + .012), y, z], 1); f = np.stack([np.repeat(V(s * (a + .012), 0, .295)[None], 8, 0), e[:-1], e[1:]], 1); n.tris("paint", f if s > 0 else f[:, ::-1], c)
    box(n, "wood", (-a - .015, -b - .016, .285), (a + .015, b + .016, .305), WOOD * 2.2, .005)
    for x in (-.22, .22): box(n, "brass", (x - .018, -b - .006, .05), (x + .018, -b + .01, .29), BRASS * .8, .003); tube(n, "brass", np.stack([0 * y + x, y, z + .004], 1), .012, BRASS * .8, 4)
    box(n, "brass", (-.035, -b - .022, .235), (.035, -b, .315), BRASS, .006); ring(n, "brass", (0, -b - .03, .235), .022, .006, BRASS * 1.2, "y", 12, 4)
    q = V(0, -b - .002, .15); [n.quads("paint", [[q + V(0, 0, -.045), q + V(math.cos(g) * .03 + .022, 0, math.sin(g) * .035 - .02), q + V(math.cos(g) * .078, 0, math.sin(g) * .078 - .02), q + V(math.cos(g) * .03 - .022, 0, math.sin(g) * .035 - .02)]], V(.75, .42, .34) * f) for g, f in ((.25, .8), (2.89, .8), (.85, .95), (2.29, .95), (1.57, 1.15))]
    for s in (-1, 1): [ring(n, "paint", (s * (.12 + .035 * i), -b - .002, .10 + .02 * (i % 2)), .02, .006, SUN if i % 2 else V(.10, .32, .36), "y", 10, 3) for i in range(2)]; [ring(n, "paint", (s * .285, -b - .002, z_), .022, .006, SUN, "y", 10, 3) for z_ in (.12, .20)]; tube(n, "brass", [(s * (a + .002), -.06, .20), (s * (a + .035), -.055, .17), (s * (a + .035), .055, .17), (s * (a + .002), .06, .20)], .008, BRASS * .7, 5)
def quilt_rack(n):
    """winter quilts over two rails: one of patches, one of dhaka stripes"""
    c = HONEY; w = .44
    for s in (-1, 1):
        box(n, "wood", (s * w - .02, -.19, 0), (s * w + .02, .19, .045), C3(c * .8), .01)
        for y, h in ((-.11, .72), (.10, .98)): box(n, "wood", (s * w - .017, y - .02, .04), (s * w + .017, y + .02, h), C3(c * .9), .008); ball(n, "wood", (s * w, y, h + .012), .026, c * 1.3, 8, 5)
        box(n, "wood", (s * w - .013, -.11, .40), (s * w + .013, .10, .44), c * .8)
    for y, z in ((-.11, .69), (.10, .95)): beam(n, "wood", (-w, y, z), (w, y, z), .036, c * 1.1, sides=8)
    r = lambda y, z, f, b: [(y - .034, z - f), (y - .036, z - .02), (y - .02, z + .026), (y + .02, z + .026), (y + .036, z - .02), (y + .034, z - b)]; pal = [V(.40, .09, .05), WOOL, V(.06, .17, .20), SUN * .8, V(.26, .30, .13), V(.42, .22, .20)]
    i, j = np.indices((28, 20)); tri = (i % 4 + j % 4 > 3); g = np.where(tri, (i // 4 * 5 + j // 4 * 3) % 6, (i // 4 + j // 4 * 2 + 1) % 6); weave(n, r(-.11, .69, .50, .34), .80, g, pal, back=True)
    i, j = np.indices((33, 18)); g = np.where((j + i) % 11 == 0, 1, np.where((j - i) % 11 == 0, 1, 0)); g = np.where((i % 11 == 5) & (j % 11 == 5), 2, g); weave(n, r(.10, .95, .56, .50), .74, g, [V(.05, .11, .26), V(.24, .34, .46), SUN], back=True)
def sun_chair(n):
    """a folding chair for the roof, with a striped cloth"""
    c = HONEY * .95; w = .27
    for s in (-1, 1): beam(n, "wood", (s * w, -.46, .02), (s * w, .40, .98), .038, C3(c), h=.05); beam(n, "wood", (s * (w - .045), .46, .02), (s * (w - .045), -.44, .42), .036, C3(c * .9), h=.048); beam(n, "brass", (s * (w - .06), .035, .565 - .30), (s * (w + .025), .035, .565 - .30), .022, BRASS, sides=8); beam(n, "wood", (s * (w + .035), -.40, .47), (s * (w + .035), .12, .60), .05, C3(c * 1.15), h=.022); beam(n, "wood", (s * (w + .03), -.33, .20), (s * (w + .035), -.33, .485), .03, c * .9)
    for y, z in ((-.46, .035), (.40, .965), (.46, .035), (-.44, .415)): beam(n, "wood", (-w, y, z), (w, y, z), .034, c, sides=8)
    t = np.linspace(0, 1, 13); y = -.455 + .855 * t; z = .43 + .545 * t ** 1.0 - .20 * np.sin(math.pi * t ** .8) ** 1.0; g = np.tile(np.repeat([0, 1, 2, 1, 0, 3, 0, 1, 2, 1, 0], [3, 1, 2, 1, 2, 2, 2, 1, 2, 1, 3]), (26, 1)); weave(n, np.stack([y, z], 1), .43, g, [V(.62, .20, .05), WOOL * 1.1, V(.05, .22, .25), SUN], back=True)
    upright(n, (0, .285, .845), 0, 48.); pad(n, (0, 0, 0), .36, .17, .075, lambda u, v: RED2 if abs(u) < .75 else SUN, 8); n.put()
def basket(n, r, h, c=V(.44, .29, .11)):
    k = 7; [lathe(n, "cloth", (0, 0, h * i / k), [(r * (.76 + .26 * i / k), 0), (r * (.80 + .26 * i / k), h / k * .5), (r * (.76 + .26 * (i + 1) / k), h / k)], C3(c * (1.1 if i % 2 else .8)), 20) for i in range(k)]; lathe(n, "cloth", (0, 0, 0), [(r * .98, h), (r * .76, h * .3), (0, h * .28)], c * .35, 20); ring(n, "cloth", (0, 0, h), r, .014, c * 1.2, "z", 22, 5)
    [tube(n, "cloth", [(s * r * .98, -.05, h - .02), (s * r * 1.12, -.035, h + .05), (s * r * 1.12, .035, h + .05), (s * r * .98, .05, h - .02)], .010, c * .7, 5) for s in (-1, 1)]
def basket_yarn(n):
    basket(n, .21, .20); [yarn(n, p, r, c) for p, r, c in (((-.09, -.06, .19), .085, RED2), ((.09, -.07, .185), .08, SUN * .9), ((.0, .09, .19), .085, V(.05, .22, .25)), ((-.12, .08, .17), .065, WOOL), ((.12, .06, .17), .07, V(.30, .10, .16)), ((.0, .0, .25), .07, WOOL * 1.05))]
    for p, q in (((-.13, -.02, .18), (.08, .03, .47)), ((.13, -.05, .18), (-.05, .02, .45))): beam(n, "wood", p, q, .011, HONEY * 1.6, sides=6, w2=.8); ball(n, "wood", q, .014, RED2, 7, 4)
    t = np.linspace(0, 1, 14); tube(n, "cloth", np.stack([.02 + .12 * t + .03 * np.sin(t * 9), -.12 - .20 * t, np.where(t < .35, .215 + .0 * t, np.maximum(.215 - (t - .35) * .75, .006))], 1), .005, RED2, 4)
def loom_small(n):
    """a frame loom with a dhaka cloth half done"""
    c = HONEY; w = .36
    for s in (-1, 1): box(n, "wood", (s * w - .022, -.27, 0), (s * w + .022, .27, .05), C3(c * .8), .01); beam(n, "wood", (s * w, -.20, .04), (s * w, .02, 1.02), .042, C3(c), h=.05); beam(n, "wood", (s * w, .24, .04), (s * w, .0, .82), .036, C3(c * .9), h=.045)
    A, B = V(0, -.175, .16), V(0, .005, .965); at = lambda t: A + (B - A) * t; m = V(0, -.976, .218)                       # along the frame, and out of it to the front
    for t in (0., 1.): beam(n, "wood", at(t) - X * (w + .05), at(t) + X * (w + .05), .05, c * 1.15, sides=8); [ball(n, "wood", at(t) + X * s * (w + .055), .034, RED2 * .8, 8, 4) for s in (-1, 1)]
    q = [at(t) + m * .032 for t in (0, .52)]; weave(n, [(p[1], p[2]) for p in q], .54, dhaka_grid(24, 32, 1), DHAKA); [beam(n, "cloth", V(x, 0, 0) + at(.50) + m * .030, V(x, 0, 0) + at(1.) + m * .030, .0045, WOOL * (1.1 if i % 2 else .8), sides=3, caps=False) for i, x in enumerate(np.linspace(-.265, .265, 30))]
    for t, k in ((.70, 1.), (.80, .8)): beam(n, "wood", at(t) + m * .045 - X * (w - .01), at(t) + m * .045 + X * (w - .01), .024, c * k * 1.2, sides=6)
    p = at(.555) + m * .05; box(n, "wood", p - V(w - .03, .008, .022), p + V(w - .03, .008, .022), c * .8, .004); ball(n, "wood", at(.60) + m * .06 + V(.12, 0, 0), (.085, .016, .018), HONEY * 1.5, 10, 4); tube(n, "cloth", [at(.60) + m * .072 + V(x, 0, 0) for x in (.08, .12, .16)], .012, SUN, 6)
    basket_ = V(.0, .10, .0); [yarn(n, basket_ + V(x, y, r), r, k) for x, y, r, k in ((-.17, .0, .06, RED2), (-.05, .05, .055, SUN), (.08, .0, .06, V(.05, .22, .25)))]
def plant_tall(n):
    """a rubber fig in a big clay pot: a plant that grows old with a house"""
    clay(n, (0, 0, .03), 1.25); lathe(n, "plaster", (0, 0, 0), [(.19, 0), (.21, .03), (.19, .035), (0, .03)], V(.36, .15, .075), 16)
    for j, (lx, ly, h) in enumerate(((.03, .02, 1.12), (-.10, .05, .86), (.09, -.07, .70))):
        t = np.linspace(0, 1, 6); P = np.stack([lx * t * 1.4 + .02 * np.sin(t * 5 + j), ly * t * 1.4, .25 + (h - .25) * t], 1); tube(n, "wood", P, .014, V(.17, .12, .06), 6, .007)
        for i in range(int(h * 11)): q = .22 + .78 * i / int(h * 11); p = [np.interp(q, t, P[:, k]) for k in range(3)]; leaf(n, p, i * 2.4 + j, .27 * (1.12 - .35 * q), .062, .75 + .3 * q, 1.5, LEAFY * (1 + .5 * q), 4)
        leaf(n, P[-1], j, .16, .022, 1.5, .5, V(.32, .10, .05), 4)
def spinning_wheel(n):
    """charkha: the hand turns the wheel, the string turns the spindle"""
    c = HONEY; hub = V(.17, 0, .40); R = .29; box(n, "wood", (-.46, -.07, .05), (.46, .07, .095), C3(c), .012); [box(n, "wood", (x - .035, -.18, 0), (x + .035, .18, .052), C3(c * .8), .01) for x in (-.38, .36)]
    for y in (-.085, .085): beam(n, "wood", (.17, y * .72, .09), (.17, y, .47), .045, C3(c * .9), h=.032); ball(n, "wood", (.17, y, .485), .026, c * 1.3, 8, 5)
    beam(n, "wood", hub - Y * .15, hub + Y * .11, .026, c * 1.2, sides=8); [ring(n, "wood", hub + Y * y, R, .013, C3(c * 1.05), "y", 26, 5) for y in (-.032, .032)]; lathe_y(n, "wood", hub - Y * .05, [(.045, 0), (.06, .02), (.06, .08), (.045, .10)], c * 1.3, 12)
    for a in np.arange(8) * math.pi / 4: beam(n, "wood", hub + V(math.cos(a) * .04, 0, math.sin(a) * .04), hub + V(math.cos(a) * R, 0, math.sin(a) * R), .022, C3(c * .95), h=.014); d = a + .39; beam(n, "cloth", hub + V(math.cos(a) * R, -.032, math.sin(a) * R), hub + V(math.cos(a + math.pi / 4) * R, .032, math.sin(a + math.pi / 4) * R), .006, WOOL, sides=3, caps=False)
    tube(n, "metal", [hub - Y * .15, hub - Y * .155 + V(.05, 0, -.09), hub - Y * .20 + V(.05, 0, -.09), hub - Y * .235 + V(.05, 0, -.09)], .008, IRON * 2, 6); beam(n, "wood", hub - Y * .175 + V(.05, 0, -.09), hub - Y * .245 + V(.05, 0, -.09), .026, RED2, sides=8)
    s = V(-.35, 0, .28); [beam(n, "wood", (-.35, y, .09), (-.35, y, .31), .032, C3(c * .9)) for y in (-.06, .06)]; beam(n, "metal", s - Y * .21, s + Y * .08, .010, IRON * 3, sides=6, w2=1.); lathe_y(n, "cloth", s - Y * .19, [(.004, 0), (.034, .035), (.030, .075), (.006, .11)], WOOL * 1.1, 10); [tube(n, "cloth", [s + V(0, .01, z), hub + V(-.02, .01, z * R / .02)], .003, WOOL * .8, 3) for z in (-.02, .02)]
    basket_ = V(-.12, -.02, .095); lathe(n, "cloth", basket_, [(.05, 0), (.075, .04), (.07, .04), (0, .02)], V(.44, .29, .11), 12); [ball(n, "cloth", basket_ + V(x, y, .045), .032, WOOL * 1.15, 7, 5) for x, y in ((-.02, .0), (.03, .02), (.01, -.03))]

# ---- on a table or a shelf

def lantern_(n):
    """a storm lantern"""
    c = V(.10, .24, .22); k = c * 1.2; lathe(n, "paint", (0, 0, 0), [(.075, 0), (.085, .012), (.085, .05), (.06, .068), (.03, .075)], [c * .7, c, c * 1.2, c], 16); lathe(n, "brass", (0, 0, .072), [(.030, 0), (.034, .016), (.018, .024), (.012, .034)], BRASS, 12); lathe(n, "glass", (0, 0, .09), [(.036, 0), (.056, .045), (.054, .08), (.034, .125)], V(1, 1, 1), 14); beam(n, "cloth", (0, 0, .10), (0, 0, .118), .012, CREAM, h=.004)
    lathe(n, "paint", (0, 0, .213), [(.046, 0), (.055, .012), (.036, .034), (.030, .058), (.040, .066), (.0, .078)], [c, k, c, k, c], 14); [tube(n, "paint", [(s * .078, 0, .04), (s * .098, 0, .07), (s * .092, 0, .19), (s * .05, 0, .245)], .0075, k, 6) for s in (-1, 1)]; ring(n, "metal", (0, 0, .135), .062, .003, IRON * 3, "z", 14, 3); ring(n, "metal", (0, 0, .175), .060, .003, IRON * 3, "z", 14, 3)
    a = np.linspace(0, math.pi, 9); tube(n, "metal", np.stack([np.cos(a) * .096, 0 * a, .20 + np.sin(a) * .165], 1), .004, IRON * 3, 4); beam(n, "wood", (-.03, 0, .365), (.03, 0, .365), .018, HONEY, sides=7); lathe(n, "brass", (.055, -.045, .055), [(.014, 0), (.014, .012), (0, .014)], BRASS, 8); return (0, 0, .135)
def oil_lamp_(n):
    """a brass panas: a tall foot, a dish with five lips, one of them burns"""
    c = BRASS; lathe(n, "brass", (0, 0, 0), [(.085, 0), (.092, .010), (.075, .022), (.035, .036), (.018, .055), (.028, .070), (.014, .085), (.013, .15), (.026, .165), (.014, .18), (.016, .215), (.034, .228)], [c * .7, c, c * 1.1, c * .9, c, c * 1.2, c, c, c * 1.2, c, c * 1.1], 18); lathe(n, "brass", (0, 0, .228), [(.034, 0), (.078, .018), (.084, .034), (.078, .034), (.066, .020), (0, .014)], [c * .8, c, c * 1.3, c * .8, c * .6], 20)
    for i, a in enumerate(-math.pi / 2 + np.arange(5) * 2 * math.pi / 5): d = V(math.cos(a), math.sin(a), 0); e = V(-d[1], d[0], 0); q = Z * .258; outward(n, "brass", [np.array([[d * .074 - e * .024 + q, d * .074 + e * .024 + q, d * .106 + q * 1.02, d * .080 + q - Z * .022]])[:, [0, 1, 3]], np.array([[d * .074 - e * .024 + q, d * .106 + q * 1.02, d * .080 + q - Z * .022]]), np.array([[d * .074 + e * .024 + q, d * .106 + q * 1.02, d * .080 + q - Z * .022]])], d * .06 + q + Z * .02, c * 1.15); n.tris("brass", [[d * .074 - e * .024 + q, d * .106 + q * 1.02, d * .074 + e * .024 + q]], c * .6); beam(n, "cloth", d * .05 + Z * .253, d * .100 + Z * .268, .007, CREAM, sides=5)
    lathe(n, "paint", (0, 0, .252), [(.072, 0), (0, .001)], V(.55, .33, .06), 18); lathe(n, "brass", (0, 0, .248), [(.012, 0), (.009, .035), (.020, .048), (.012, .062), (.018, .074), (0, .098)], c * 1.1, 12); return (0, -.104, .276)
def copper_pot(n):
    """a gagri, polished until one sees oneself in it"""
    c = COPPER * 1.05; lathe(n, "brass", (0, 0, 0), [(.055, 0), (.062, .012), (.105, .04), (.128, .09), (.126, .125), (.10, .165), (.055, .205), (.046, .225), (.050, .245), (.078, .268), (.082, .276), (.070, .272), (.040, .245), (0, .22)], [c * .6, c * .75, c * .95, c * 1.1, c * 1.15, c * 1.1, c, c * .9, c * 1.1, c * 1.25, c * .8, c * .4, c * .2], 24)
    for z, r in ((.107, .130), (.222, .049)): ring(n, "brass", (0, 0, z), r, .005, BRASS * 1.1, "z", 24, 5)
    [star(n, "brass", (math.sin(a) * .121, -math.cos(a) * .121, .138), .012, BRASS * 1.3, .003, 5, .5) for a in (0,)]; [ball(n, "brass", (math.sin(a) * .118, -math.cos(a) * .118, .145), .006, BRASS * 1.2, 6, 3) for a in np.arange(12) * math.pi / 6 + .26]
def fern(n):
    clay(n, (0, 0, .012), .68); lathe(n, "plaster", (0, 0, 0), [(.10, 0), (.112, .016), (.10, .018), (0, .012)], V(.36, .15, .075), 14)
    for f in range(15):
        a = f * 2.4; L = .30 - .008 * f; up = .55 + .055 * f; k = 9; t = np.linspace(0, 1, k + 1); b = up + .35 - 1.75 * t; d = V(math.cos(a), math.sin(a), 0); e = V(-d[1], d[0], 0); m = V(0, 0, .13) + np.outer(np.cumsum(np.r_[0, np.cos(b[:-1])]) * L / k, d) + np.outer(np.cumsum(np.r_[0, np.sin(b[:-1])]) * L / k, Z); c = one(LEAFY * (1. + .03 * f), .1); u = np.gradient(m, axis=0); u /= np.linalg.norm(u, axis=1, keepdims=True); w = .062 * np.sin(math.pi * np.clip(t * .85 + .14, 0, 1)); i = np.arange(1, k + 1)
        n.quads("leaf", np.stack([m[i - 1] - Z * .0, m[i - 1] + e * .0025, m[i] + e * .0015, m[i]], 1), c * .7)
        for s in (-1, 1): root = m[i]; tip = root + e * s * w[i][:, None] + u[i] * (w[i] * .55)[:, None] - Z * .008; mid = (root + tip) / 2; n.quads("leaf", np.stack([root, mid - u[i] * .010, tip, mid + u[i] * .012], 1)[:, ::-s], np.outer(1 + .35 * t[i], c), np.broadcast_to(V(0, 0, 1), (k, 4, 3)))
def book_stack(n):
    z = 0.
    for i, (w, d, h, yaw, c) in enumerate(((.25, .185, .042, 4, V(.33, .05, .04)), (.235, .17, .032, -7, V(.05, .15, .19)), (.22, .165, .05, 9, V(.40, .24, .07)), (.20, .145, .026, -14, V(.11, .17, .07)), (.185, .13, .034, 12, V(.26, .08, .14)))):
        n.put((0, 0, z), yaw); box(n, "paint", (-w / 2, -d / 2, 0), (w / 2, d / 2, .004), c); box(n, "paint", (-w / 2, -d / 2, h - .004), (w / 2, d / 2, h), c * 1.1); box(n, "paint", (-w / 2, d / 2 - .006, 0), (w / 2, d / 2 + .002, h), c * .9); box(n, "paint", (-w / 2 + .006, -d / 2 + .006, .004), (w / 2 - .006, d / 2 - .006, h - .004), PAPER * 1.1)
        [boxes(n, "paint", (-w / 2 + .0055, -d / 2 + .0055, .004 + (h - .008) * q), (w / 2 - .0055, d / 2 - .0055, .0045 + (h - .008) * q), PAPER * .75) for q in (.25, .5, .75)]; i % 2 == 0 and boxes(n, "cloth", (w * .22, -d / 2 - .012, h * .45), (w * .22 + .012, -d / 2 + .02, h * .5), RED2); z += h + .001
    n.put((0, -.005, z), -20); [ring(n, "brass", (s * .031, -.02, .004), .024, .0022, BRASS, "z", 16, 4) for s in (-1, 1)]; tube(n, "brass", [(-.008, -.02, .005), (0, -.02, .009), (.008, -.02, .005)], .002, BRASS, 4); [tube(n, "brass", [(s * .055, -.02, .005), (s * .052, .05, .004), (s * .045, .065, .002)], .002, BRASS, 4) for s in (-1, 1)]; n.put()          # somebody's glasses
def tea_set(n):
    lathe(n, "brass", (0, 0, 0), [(.17, 0), (.20, .010), (.205, .022), (.196, .022), (.17, .008), (0, .007)], [BRASS * .7, BRASS, BRASS * 1.2, BRASS * .8, BRASS * .75], 28); k = V(-.055, .035, .008); c = COPPER * 1.05
    lathe(n, "brass", k, [(.050, 0), (.078, .025), (.082, .06), (.06, .10), (.034, .112), (.036, .118)], [c * .7, c, c * 1.15, c * 1.05, c], 18); lathe(n, "brass", k + Z * .116, [(.036, 0), (.022, .014), (.007, .018), (.013, .030), (0, .036)], BRASS, 14); tube(n, "brass", [k + V(.068, 0, .045), k + V(.105, 0, .065), k + V(.118, 0, .10), k + V(.140, 0, .118)], .013, c, 8, .007); a = np.linspace(-1.2, 1.5, 8); tube(n, "brass", np.stack([k[0] - .072 - np.cos(a) * .042, k[1] + 0 * a, k[2] + .06 + np.sin(a) * .04], 1), .007, BRASS * .9, 6)
    for x, y in ((.105, -.055), (.02, -.11), (.115, .055)): p = V(x, y, .008); lathe(n, "paint", p, [(.017, 0), (.024, .005), (.030, .050), (.027, .050), (.022, .040), (0, .040)], [CREAM, CREAM * 1.1, CREAM * 1.15, CREAM * .9, V(.40, .20, .08)], 12); ring(n, "paint", p + Z * .034, .0285, .0022, V(.05, .15, .32), "z", 12, 3); tube(n, "paint", [p + V(.026, 0, .038), p + V(.043, 0, .036), p + V(.042, 0, .018), p + V(.024, 0, .014)], .0035, CREAM * 1.1, 5)
def singing_bowl(n):
    pal = lambda u, v: SUN * .8 if max(abs(u), abs(v)) > .7 else V(.38, .04, .05); pad(n, (0, 0, 0), .24, .24, .055, pal, 10); [ball(n, "cloth", (s * .108, t * .108, .024), (.013, .013, .011), SUN, 6, 4) for s in (-1, 1) for t in (-1, 1)]; c = V(.78, .50, .17)
    lathe(n, "brass", (0, 0, .042), [(.040, 0), (.074, .020), (.090, .050), (.094, .082), (.097, .086), (.088, .086), (.082, .05), (.064, .026), (0, .016)], [c * .6, c * .9, c * 1.1, c * 1.35, c * 1.5, c * .7, c * .5, c * .4], 26); [ring(n, "brass", (0, 0, .042 + z), r, .0022, c * .55, "z", 26, 3) for z, r in ((.060, .0925), (.068, .0935))]
    beam(n, "wood", (-.13, -.115, .062), (.085, -.02, .137), .024, HONEY * .9, sides=9, w2=.9); beam(n, "cloth", (-.0, -.0575, .1075), (.088, -.019, .138), .029, V(.36, .05, .06), sides=9)
def flower_box(n):
    c = V(.20, .29, .27); w, d, h = .27, .085, .15; [box(n, "wood", (-w, s * d - .009, .012 + .069 * i), (w, s * d + .009, .078 + .069 * i), C3(HONEY * .95, .1), .004) for s in (-1, 1) for i in range(2)]; [box(n, "wood", (s * w - .009, -d, .012), (s * w + .009, d, h), C3(HONEY * .8), .004) for s in (-1, 1)]; [box(n, "wood", (x - .016, -d - .016, 0), (x + .016, -d - .004, h + .012), WOOD * 2.6, .003) for x in (-.2, .2)]; boxes(n, "earth", (-w + .01, -d + .01, .10), (w - .01, d - .01, .128), V(.09, .055, .035))
    for i in range(9):
        x = -.235 + .059 * i; p = V(x, G.normal(0, .02), .125); [leaf(n, p, a + i, .10, .024, 1.0, 1.5, LEAFY, 3) for a in (.2, 2.3, 4.4)]; k = (GOLD, RED2 * 1.2, SUN * 1.1)[i % 3]; top = p + V(G.normal(0, .015), -.02 + G.normal(0, .02), .10 + .05 * G.random()); tube(n, "leaf", [p, (p + top) / 2 + V(.004, .004, 0), top], .003, LEAFY, 3); head(n, top, .029, k); q = p + V(.022, .03, .075 + .03 * G.random()); head(n, q, .021, k * .95, 6)
    for i in range(5): x = -.21 + .105 * i; t = np.linspace(0, 1, 5); P = np.stack([x + .02 * np.sin(t * 4 + i), -d - .012 - .018 * np.sin(t * 2.6), .145 - (.085 + .025 * (i % 2)) * t], 1); tube(n, "leaf", P, .002, LEAFY, 3); leaves(n, np.repeat(P[1:], 3, 0) + G.normal(0, .008, (12, 3)), -Y, .032, LEAFY * 1.3)
def marigold_vase(n):
    c = BRASS; lathe(n, "brass", (0, 0, 0), [(.040, 0), (.044, .008), (.030, .020), (.056, .055), (.060, .080), (.040, .115), (.026, .135), (.028, .150), (.040, .160), (.034, .158), (.020, .135), (0, .12)], [c * .7, c, c * .9, c * 1.1, c * 1.2, c * 1.1, c, c * 1.1, c * 1.3, c * .6, c * .3], 20); ring(n, "brass", (0, 0, .068), .0605, .003, COPPER, "z", 20, 4)
    for i in range(12): a = i * 2.4; r = .030 * math.sqrt(i + .3); top = V(math.cos(a) * r, math.sin(a) * r, .275 - .9 * r * r * 6 + G.normal(0, .008)); q = V(math.cos(a) * .012, math.sin(a) * .012, .15); tube(n, "leaf", [q, (q + top) / 2 + V(0, 0, .02), top], .0028, LEAFY * .9, 3); head(n, top, .030 - .0005 * i, (GOLD, SUN * 1.15, V(.72, .13, .01))[i % 3])
    [leaf(n, (0, 0, .152), a, .13, .020, .75, 1.6, LEAFY, 3) for a in np.arange(9) * .7]

# ---- on a wall

def rod(n, w, z, y=-.022, c=WOOD * 2.6): beam(n, "wood", (-w, y, z), (w, y, z), .024, c, sides=8); [ball(n, "wood", (s * w, y, z), .022, RED2, 8, 5) for s in (-1, 1)]
def cord(n, w, z, up, y=-.022): [tube(n, "cloth", [(s * w, y, z), (0, -.008, z + up)], .0035, RED2, 4) for s in (-1, 1)]; ball(n, "metal", (0, -.008, z + up), .011, IRON * 2, 6, 4)
def scarf_hanging(n):
    """a dhaka shawl on a rod"""
    h = .92; top = .44; rod(n, .29, top); cord(n, .22, top, .11); t = np.linspace(0, 1, 9); path = np.stack([-.032 - .012 * np.sin((1 - t) * 5.5) * (1 - t), top - h * (1 - t)], 1); weave(n, np.r_[path, [[-.022, top + .016], [-.006, top - .01]]], .46, dhaka_grid(48, 24, 1), DHAKA); fringe(n, -.222, .222, path[0, 0], top - h, (0, 0, -.045), 30, WOOL)
def prayer_flags(n):
    """lungta: blue, white, red, green, yellow, always in this order; the wind carries the wishes away"""
    cols = [V(.04, .13, .45), V(.72, .71, .66), V(.55, .05, .035), V(.05, .27, .09), V(.72, .46, .03)]; t = np.linspace(-1, 1, 25); line = lambda x: .13 * x ** 2 * 1.0 + .03; tube(n, "cloth", np.stack([t, 0 * t - .012, line(t)], 1), .0045, WOOL * .8, 4); w = .078
    for i in range(10):
        x0 = -.90 + .2 * i; u, v = np.meshgrid(np.linspace(-1, 1, 4), np.linspace(0, 1, 5), indexing="ij"); x = x0 + u * w; z = line(x) - v * .21 - .004; y = -.016 - .014 * np.sin(v * 2.6 + i) * v - .008 * np.sin(u * 2 + i * 1.7) * v; P = np.stack([x + .012 * v * np.sin(i * 2.1), y, z], -1); q = lambda A: np.stack([A[:-1, 1:], A[1:, 1:], A[1:, :-1], A[:-1, :-1]], 2).reshape(-1, 4, 3); c = cols[i % 5]; Q = q(P); m = np.cross(Q[:, 1] - Q[:, 0], Q[:, 3] - Q[:, 0]); m /= np.linalg.norm(m, axis=1, keepdims=True); m = m * .4 - Y * .8; m = np.repeat(m[:, None], 4, 1); n.quads("leaf", Q, vary(c, len(Q), .05), m)
        at = lambda a, b: V(np.interp(a, [-1, 1], [x0 - w, x0 + w]) + .012 * b * math.sin(i * 2.1), -.0215 - .014 * math.sin(b * 2.6 + i) * b - .008 * math.sin(a * 2 + i * 1.7) * b, line(np.interp(a, [-1, 1], [x0 - w, x0 + w])) - b * .21 - .004)
        ink = c * .32 if i % 5 != 1 else V(.12, .13, .25)
        for b in (.14, .22, .68, .76, .84, .92): n.quads("leaf", [[at(-.72, b + .025), at(.72 - .3 * (b in (.22, .92)), b + .025), at(.72 - .3 * (b in (.22, .92)), b), at(-.72, b)]], ink, np.broadcast_to(-Y, (1, 4, 3)))
        for a, b, r in ((0, .45, .30), (-.18, .36, .15), (.25, .55, .15)): p = [at(a + math.cos(k) * r, b + math.sin(k) * r * .37) for k in np.arange(6) * math.pi / 3]; n.tris("leaf", [[at(a, b), p[(k + 1) % 6], p[k]] for k in range(6)], ink, n=np.broadcast_to(-Y, (6, 3, 3)))
def marigold_string(n):
    t = np.linspace(-1, 1, 30); z = .20 * np.abs(t) ** 2.0 - .02; p = np.stack([t * .74, 0 * t - .034, z], 1); tube(n, "cloth", p, .003, WOOL, 3); L = LEAFY * 1.2
    for i, q in enumerate(p):
        k = (GOLD, GOLD, V(.72, .12, .01), V(.72, .12, .01))[i % 4]; upright(n, q, 0); head(n, (0, 0, 0), .034, k, 6); n.put()
    for s in (-1, 1): [(upright(n, (s * .74, -.034, .18 - .055 * j), 0), head(n, (0, 0, 0), .034, (GOLD, V(.72, .12, .01))[j % 2], 6), n.put()) for j in range(1, 6)]; [leaf(n, (s * .74, -.034, -.11), -math.pi / 2 + a, .14, .018, -.9, .6, L, 3) for a in (-.7, 0, .7)]
    for i in range(4, 29, 5): x, y, z_ = p[i]; [n.quads("leaf", [[(x, -.02, z_ - .02), (x + a - .017, -.026, z_ - .075), (x + a * 1.6, -.022, z_ - .15), (x + a + .017, -.026, z_ - .075)]], one(L, .1), np.broadcast_to(-Y, (1, 4, 3))) for a in (-.026, 0., .026)]
def oval(n, mat, a, b, y, c, k=32, prof=None):
    """a ring of an oval frame: the profile is (how far out, how far to the front)"""
    t = np.arange(k + 1) * 2 * math.pi / k; P = np.array([[(math.cos(q) * (a + o), y - f, math.sin(q) * (b + o)) for q in t] for o, f in prof]); q = np.stack([P[:-1, :-1], P[:-1, 1:], P[1:, 1:], P[1:, :-1]], 2).reshape(-1, 4, 3); outward(n, mat, [q], np.stack([np.tile(np.cos((t[:-1] + t[1:]) / 2) * (a + prof[len(prof) // 2][0]), len(prof) - 1), 0 * np.tile(t[1:], len(prof) - 1) + y, np.tile(np.sin((t[:-1] + t[1:]) / 2) * (b + prof[len(prof) // 2][0]), len(prof) - 1)], 1), c)
def mirror(n):
    """walnut, carved with a wreath; the glass shows a little sky"""
    a, b = .17, .235; oval(n, "wood", a, b, 0, WOOD * 2.4, 32, [(-.006, .012), (.004, .026), (.03, .034), (.055, .024), (.060, .0)]); oval(n, "brass", a, b, -.024, BRASS, 32, [(-.004, -.004), (.004, .004), (.010, -.002)]); k = 28; t = np.arange(k) * 2 * math.pi / k; at = lambda x, z, y=-.012: V(x * a, y, z * b); sky = lambda z: V(.30, .36, .36) * (1 - z) / 2 + V(.24, .42, .52) * (1 + z) / 2
    n.tris("paint", [[at(0, 0), at(math.cos(p), math.sin(p)), at(math.cos(q), math.sin(q))] for p, q in zip(t, np.roll(t, -1))], [[sky(0), sky(math.sin(p)), sky(math.sin(q))] for p, q in zip(t, np.roll(t, -1))])
    for lo, hi in ((-.42, -.12), (.02, .10)): f = lambda o, e: at(*(V(.64, .77) * o + V(-.77, .64) * e * math.sqrt(1 - o * o)), -.0135); n.quads("paint", [[f(lo, 1), f(lo, -1), f(hi, -1), f(hi, 1)]], V(.46, .60, .66))          # two streaks of light
    for i in range(24): g = i * math.pi / 12; p = V(math.cos(g) * (a + .031), -.034, math.sin(g) * (b + .031)); w = g + (.9 if i % 2 else -.9); d = V(math.cos(w + math.pi / 2), 0, math.sin(w + math.pi / 2)) * .020; e = V(-d[2], 0, d[0]) * .42; f = V(0, -.007, 0); outward(n, "wood", [np.array([[p - d, p + e, p + f], [p + e, p + d, p + f], [p + d, p - e, p + f], [p - e, p - d, p + f]])], p + Y * .03, HONEY * 1.15)
    star(n, "brass", (0, -.034, b + .055), .040, BRASS, .012, 8, .5); star(n, "brass", (0, -.034, -b - .034), .024, BRASS, .008, 8, .5)
def star_map(n):
    """the sky over the valley, painted on cloth"""
    w, h = .78, .56; rod(n, w / 2 + .04, h / 2); rod(n, w / 2 + .04, -h / 2); cord(n, .30, h / 2, .12); t = np.linspace(-1, 1, 9); night = V(.018, .040, .115); X_, Z_ = np.meshgrid(np.linspace(-w / 2, w / 2, 17), np.linspace(-h / 2, h / 2, 13), indexing="ij"); y = lambda z: -.030 + .010 * np.cos(z / h * math.pi); P = np.stack([X_, y(Z_), Z_], -1); q = lambda A: np.stack([A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:]], 2).reshape(-1, 4, 3)
    milk = np.exp(-((X_ * .62 + Z_ - .02) / .075) ** 2) * (.7 + .5 * noise(np.stack([X_ * 14, Z_ * 14, 0 * X_], -1))); K = night * (1 + .5 * (Z_[..., None] / h)) + milk[..., None] * V(.075, .10, .19); n.quads("cloth", q(P), q(K)); n.quads("cloth", q(P)[:, ::-1] , night)
    at = lambda x, z, o=.0035: V(x, y(z) - o, z); gold, pale = V(.80, .52, .16), V(.62, .66, .70); edge = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; [boxes(n, "cloth", at(x0, z0) - V(0, .0005, 0), at(x1, z1) + V(0, .003, 0), gold * .8) for x0, z0, x1, z1 in ((-w / 2 + .02, -h / 2 + .035, w / 2 - .02, -h / 2 + .041), (-w / 2 + .02, h / 2 - .041, w / 2 - .02, h / 2 - .035))]
    for r in (.11, .205): a = np.linspace(0, 2 * math.pi, 33); r0, r1 = r - .0016, r + .0016; n.quads("cloth", [[at(math.cos(p) * r1, math.sin(p) * r1), at(math.cos(p) * r0, math.sin(p) * r0), at(math.cos(q_) * r0, math.sin(q_) * r0), at(math.cos(q_) * r1, math.sin(q_) * r1)][::-1] for p, q_ in zip(a[:-1], a[1:])], gold * .6)
    dot = lambda x, z, r, c, k=5: n.tris("cloth", [[at(x, z, .006)] + [at(x + math.sin(g) * rr, z + math.cos(g) * rr, .005) for g, rr in ((j * math.pi / k, r if j % 2 == 0 else r * .42), ((j - 1) * math.pi / k, r if (j - 1) % 2 == 0 else r * .42))] for j in range(k * 2)], c)
    # saptarishi, the seven rishis (the Plough); the Hunter; Kritika, the seven sisters
    for pts, ways in (([(-.29, .10), (-.23, .135), (-.18, .125), (-.13, .10), (-.115, .045), (-.045, .055), (-.05, .115)], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 3)]), ([(.16, .15), (.27, .14), (.195, .06), (.215, .055), (.235, .05), (.17, -.04), (.28, -.05)], [(0, 2), (1, 4), (2, 3), (3, 4), (2, 5), (4, 6), (0, 1), (5, 6)]), ([(-.27, -.13), (-.25, -.115), (-.24, -.14), (-.262, -.155), (-.225, -.125), (-.235, -.165), (-.28, -.15)], []), ([(.02, -.13), (.08, -.10), (.13, -.15), (.08, -.19), (.18, -.17)], [(0, 1), (1, 2), (2, 3), (3, 0), (2, 4)])):
        for i, j in ways: p, q_ = V(*pts[i]), V(*pts[j]); d = (q_ - p) / np.linalg.norm(q_ - p); e = V(-d[1], d[0]) * .0014; p, q_ = p + d * .014, q_ - d * .014; n.quads("cloth", [[at(*(p - e)), at(*(q_ - e)), at(*(q_ + e)), at(*(p + e))]], pale * .55)
        [dot(x, z, .014 if len(ways) else .009, gold if i % 3 else V(.85, .74, .50)) for i, (x, z) in enumerate(pts)]
    k = 46; [dot(x, z, r, pale, 4) for x, z, r in zip(G.uniform(-w / 2 + .03, w / 2 - .03, k), G.uniform(-h / 2 + .05, h / 2 - .05, k), G.uniform(.003, .006, k))]
    a = np.linspace(-1.15, 1.15, 9); o, i_ = np.stack([np.cos(a), np.sin(a)], 1) * .036, np.stack([np.cos(a) - .55 * (np.cos(a) - math.cos(1.15)), np.sin(a)], 1) * .036; m = V(-.012, .0); n.quads("cloth", [[at(*(m + i_[j])), at(*(m + o[j])), at(*(m + o[j + 1])), at(*(m + i_[j + 1]))] for j in range(8)], V(.85, .74, .50))
def mask_wall(n):
    """an old man of the hills carved in wood, laughing: for dances and for doors, not a god"""
    c = V(.34, .17, .075); k, l = 18, 23; u, v = np.meshgrid(np.linspace(-1, 1, k + 1), np.linspace(-1, 1, l + 1), indexing="ij"); r = np.hypot(u, v); u, v = u * np.maximum(np.abs(u), np.abs(v)) / np.maximum(r, 1e-6), v * np.maximum(np.abs(u), np.abs(v)) / np.maximum(r, 1e-6); r = np.hypot(u, v)          # a square net drawn round
    b = lambda x, z, sx, sz: np.exp(-((u - x) / sx) ** 2 - ((v - z) / sz) ** 2); s = np.abs(u); smile = v + .47 - .30 * s ** 2
    d = .085 * np.sqrt(np.clip(1 - r ** 2.4, 0, 1)) + .040 * b(0, -.02, .10, .20) + .030 * b(0, -.14, .17, .085) + .022 * np.exp(-((s - .40) / .19) ** 2 - ((v + .20) / .15) ** 2) + .017 * np.exp(-((s - .33) / .22) ** 2 - ((v - .36 + .5 * (s - .33) ** 2) / .055) ** 2) - .020 * np.exp(-((s - .33) / .15) ** 2 - ((v - .17) / .075) ** 2) - .004 * np.exp(-(smile / .055) ** 2) * (s < .52) + .010 * b(0, -.80, .22, .12)
    d = d + .006 * np.exp(-((v - .56 - .03 * np.cos(u * 7)) / .022) ** 2) * (s < .55) + .005 * np.exp(-((v - .66 - .03 * np.cos(u * 7)) / .022) ** 2) * (s < .5); P = np.stack([u * .125 * (1 - .14 * np.clip(-v, 0, 1) ** 2), -d - .004, v * .175], -1); q = lambda A: np.stack([A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:]], 2).reshape(-1, 4, A.shape[-1]); g = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); g /= np.linalg.norm(g, axis=-1, keepdims=True) + 1e-9; g *= -np.sign(g[..., 1:2] + 1e-9)
    K = c * (1 + .9 * (d[..., None] - .05) / .06 * .35); n.quads("wood", q(P), q(K), q(g))
    white = V(.66, .62, .54); arc = lambda w, h, x, y, z, m=9: (lambda t: np.stack([x + t * w, y + .012 * np.abs(t) ** 2, z + h * (1 - t ** 2)], 1))(np.linspace(-1, 1, m))
    tube(n, "paint", arc(.034, -.017, 0, -.0935, -.076), .0048, V(.42, .05, .035), 6)          # he smiles under his moustache
    for s_ in (-1, 1):
        tube(n, "paint", arc(.021, .012, s_ * .043, -.0865, .026), .0034, V(.035, .02, .015), 5); ball(n, "wood", (s_ * .053, -.091, -.030), (.021, .013, .017), V(.50, .13, .055), 9, 5); ball(n, "wood", (s_ * .121, -.022, .012), (.014, .018, .034), c * .9, 8, 5); ring(n, "brass", (s_ * .127, -.026, -.032), .013, .003, BRASS, "y", 12, 4)          # eyes and cheeks that laugh
        for i in range(4): t = np.linspace(0, 1, 5); tube(n, "cloth", np.stack([s_ * (.004 + .052 * t), -.106 + .020 * t ** 1.5, -.050 - .006 * i - .010 * t + .014 * t ** 3 * (4 - i) / 2], 1), .0058, C3(white), 4, .0018)
        for i in range(4): tube(n, "cloth", [(s_ * (.020 + .012 * i), -.0915 + .001 * i, .066 + .004 * math.sin(i * .9)), (s_ * (.034 + .013 * i), -.093 + .002 * i, .073 + .003 * math.sin(i * .9) - .003 * i)], .0062, C3(white), 4, .003)
    ball(n, "wood", (0, -.108, -.026), (.020, .017, .017), V(.42, .17, .07), 10, 6)
    for i in range(9): a = (i - 4) * .26; p = V(math.sin(a) * .108, -.024, .062 + math.cos(a) * .108); box_c = (RED2, SUN, V(.05, .2, .22))[i % 3]; q_ = V(math.sin(a), 0, math.cos(a)); beam(n, "cloth", p, p + q_ * .045, .026, box_c, sides=5, w2=.35)          # a band with tufts of wool
    a = np.linspace(-1.15, 1.15, 13); tube(n, "cloth", np.stack([np.sin(a) * .114, 0 * a - .030, .062 + np.cos(a) * .106], 1), .011, RED2, 5); w = np.linspace(-.8, .8, 10); [tube(n, "cloth", [(x * .062, -.055 + .02 * abs(x), -.118 - .006 * (1 - x * x)), (x * .066, -.052, -.155), (x * .05 + .004 * math.sin(i * 3), -.040, -.20 - .03 * (1 - x * x))], .0075, C3(V(.62, .58, .50)), 3, .002) for i, x in enumerate(w)]
def shelf_wall(n):
    c = HONEY * 1.05; box(n, "wood", (-.36, -.17, .0), (.36, 0, .026), C3(c), .008); box(n, "wood", (-.33, -.018, -.12), (.33, 0, .0), C3(c * .8), .006)
    for x in (-.27, .27): [beam(n, "wood", p, q, .026, c * .9, h=.022) for p, q in (((x, -.012, -.17), (x, -.012, .0)), ((x, -.02, -.15), (x, -.075, -.075)), ((x, -.075, -.075), (x, -.145, -.004)))]; ball(n, "wood", (x, -.016, -.178), .017, c * 1.2, 7, 4)
    for x in (-.17, -.057, .057, .17): tube(n, "brass", [(x, -.018, -.055), (x, -.045, -.068), (x, -.052, -.048)], .005, BRASS, 5)
    p = V(.17, -.05, -.062); lathe(n, "paint", p + V(0, 0, -.075), [(.026, 0), (.032, .012), (.034, .058), (.030, .058), (.026, .01), (0, .008)], [V(.12, .26, .30)] * 3 + [V(.05, .10, .12)] * 2, 12); ring(n, "paint", p + V(0, .0, -.018), .019, .0045, V(.12, .26, .30), "y", 12, 4)          # his mug on its hook
    [tube(n, "cloth", [(-.17 + dx, -.045, -.06), (-.17 + dx * 2.4, -.04, -.115), (-.17 + dx * 2.0, -.038, -.15)], .004, V(.42, .36, .16), 3) for dx in (-.012, -.004, .004, .012)]; [ball(n, "cloth", (-.17 + dx, -.045, -.10 - .02 * i), (.014, .012, .016), V(.62, .52, .38), 7, 4) for i, dx in enumerate((-.012, .012, 0))]          # garlic
    [jar(n, (-.29 + .10 * i, -.085, .026), .040, .135 - .018 * i, k) for i, k in enumerate((V(.55, .30, .04), V(.42, .07, .03), V(.24, .28, .08)))]; books(n, .02, .16, -.03, .026, .12, .19, .15); clay(n, (.26, -.085, .026), .46)
    for i in range(6): a = -math.pi / 2 + (i - 2.5) * .42; t = np.linspace(0, 1, 6); L = .10 + .035 * (i % 3); P = np.stack([.26 + math.cos(a) * (.05 + .035 * t), -.085 + math.sin(a) * (.055 + .03 * t), .115 + .03 * np.sin(t * 3.1) - L * 1.7 * t ** 2], 1); tube(n, "leaf", P, .002, LEAFY, 3); leaves(n, np.repeat(P[1:], 3, 0) + G.normal(0, .010, (15, 3)), (0, -1, .5), .030, LEAFY * 1.25)
    leaves(n, V(.26, -.085, .135) + blob(26, .055), (0, -.5, 1), .036, LEAFY * 1.1)
def frame_(n):
    """0.64 x 0.50 m; the picture inside belongs to the player"""
    a, b, i, j = .32, .25, .26, .195; prof = ((0, 0), (0, .020), (.012, .030), (.034, .024), (.047, .016), (.0608, .012)); c = [HONEY * .7, HONEY * 1.1, HONEY * 1.2, HONEY * .9, BRASS * .8]
    for k in range(5):
        (o0, f0), (o1, f1) = prof[k], prof[k + 1]; A = lambda o, f: [(-a + o, -f, -b + o * (b - j) / (a - i)), (a - o, -f, -b + o * (b - j) / (a - i)), (a - o, -f, b - o * (b - j) / (a - i)), (-a + o, -f, b - o * (b - j) / (a - i))]; P, Q = A(o0, f0), A(o1, f1); n.quads("wood" if k < 4 else "brass", [[P[m], P[(m + 1) % 4], Q[(m + 1) % 4], Q[m]] for m in range(4)], np.array([one(V(*c[k]), .05) for m in range(4)]))
    [star(n, "brass", (x * .292, -.026, z * .2245), .017, BRASS, .008, 8, .5) for x in (-1, 1) for z in (-1, 1)]
    for x in np.linspace(-.24, .24, 13): [ball(n, "wood", (x, -.0275, z), (.012, .005, .006), HONEY * 1.5, 6, 3) for z in (-.226, .226)]
    for z in np.linspace(-.17, .17, 9): [ball(n, "wood", (x, -.0275, z), (.006, .005, .012), HONEY * 1.5, 6, 3) for x in (-.292, .292)]
    p = N("Picture"); p.quads("paint", [[(-i, -.011, -j), (i, -.011, -j), (i, -.011, j), (-i, -.011, j)]], CREAM * 1.05, uv=[[(0, 1), (1, 1), (1, 0), (0, 0)]]); return p

FLOOR = dict(rug_red=rug_red, rug_blue=rug_blue, rug_round=rug_round, floor_cushion=floor_cushion, stool=stool, low_table=low_table, bookshelf=bookshelf, chest_small=chest_small, quilt_rack=quilt_rack, sun_chair=sun_chair, basket_yarn=basket_yarn, loom_small=loom_small, plant_tall=plant_tall, spinning_wheel=spinning_wheel)
TABLE = dict(lantern=lantern_, oil_lamp=oil_lamp_, copper_pot=copper_pot, fern=fern, book_stack=book_stack, tea_set=tea_set, singing_bowl=singing_bowl, flower_box=flower_box, marigold_vase=marigold_vase)
WALL = dict(scarf_hanging=scarf_hanging, prayer_flags=prayer_flags, marigold_string=marigold_string, mirror=mirror, star_map=star_map, mask_wall=mask_wall, shelf_wall=shelf_wall, frame=frame_)

def make(name, build, wall):
    G.bit_generator.state = np.random.default_rng(sum(name.encode())).bit_generator.state          # the same thing again, whatever was made before it
    n = N("Model"); extra = build(n); nodes = [n] + ([extra] if isinstance(extra, N) else [N("Flame", extra)] if extra else [])
    p = np.concatenate([q[0] for ps in n.parts.values() for q in ps]).reshape(-1, 3); lo, hi = p.min(0) - .5, p.max(0) + .5; back = glb.Node("back")
    back.quads("x", [[[lo[0], lo[1], 0], [hi[0], lo[1], 0], [hi[0], hi[1], 0], [lo[0], hi[1], 0]]] if wall else [[[lo[0], 0, hi[2]], [hi[0], 0, hi[2]], [hi[0], 0, lo[2]], [lo[0], 0, lo[2]]]])
    bake = glb.ao_from([n, back], max(.008, np.ptp(p, 0).max() / 90), .5, 96); k = glb.save(OUT + name + ".glb", nodes, lambda p, m: np.clip(1.25 * bake(p, m) ** .8, 0, 1)); print("%6d  %-16s %s m" % (k, name, " x ".join("%.2f" % v for v in np.ptp(p, 0))), flush=True)
    if not os.path.exists(OUT + name + ".glb.import"): open(OUT + name + ".glb.import", "w", newline="\n").write(IMPORT)
if __name__ == "__main__":
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")); os.makedirs(OUT, exist_ok=True); want = sys.argv[1:]
    for kind in (FLOOR, TABLE, WALL):
        for name, build in kind.items():
            if not want or any(name.startswith(w) for w in want): make(name, build, kind is WALL)
