"""What comes into the house while the story goes on: a curtain, sixteen bowls, Kanchha's logbook, the last lamp, rice for the crows,
marigolds for Tihar. `when` says what must hold (scripts/village/shown.gd); without it the thing always stands there."""
from house_things import *

def new(name, room, at, **when): return thing(name, room, at, when, False)
def bowl(n, r, h, c, mat, food=False):
    """One small bowl at the place of `put`, its best side to local minus y."""
    lathe(n, mat, (0, 0, 0), [(r * .5, 0), (r * .88, h * .45), (r, h), (r * .92, h), (r * .78, h * .5), (0, h * .2)], [c * .75, c, c * 1.15, c * .8, c * .55], 14)
    if food: lathe(n, "paint", (0, 0, h * .62), [(r * .84, 0), (r * .5, h * .3), (0, h * .42)], CREAM * 1.15, 10)
EARTH = V(.42, .17, .08); TIN = V(.46, .47, .5); WHITE = V(.74, .72, .67)
SIXTEEN = ((.064, .05, BRASS, "brass"), (.056, .046, EARTH, "plaster"), (.06, .034, TIN, "metal"), (.061, .052, CREAM, "paint"), (.055, .044, WHITE, "paint"), (.06, .05, V(.12, .25, .33), "paint"), (.066, .026, COPPER, "brass"), (.05, .056, HONEY * 1.2, "wood"),
    (.058, .042, TEAL, "paint"), (.062, .046, EARTH * .55, "plaster"), (.047, .038, BRASS * 1.05, "brass"), (.064, .03, WHITE, "paint"), (.054, .05, V(.09, .055, .035), "wood"), (.06, .048, V(.5, .3, .07), "paint"), (.057, .04, TIN * .8, "metal"), (.042, .034, RED * 1.2, "paint"))
def sixteen(n, place, food=False):
    """Clay, brass, tin, one with a crack, one with a flower, one that was once the lid of something (data/talk.json, bowls_done)."""
    for i, (r, h, c, mat) in enumerate(SIXTEEN):
        at, yaw = place(i); lid = i == 6; n.put(V(*at) + V(0, 0, .016 * lid), yaw); bowl(n, r, h, c, mat, food)
        if lid: ball(n, "brass", (0, 0, -.004), (.014, .014, .013), c * .7, 8, 4)                       # it stands on its knob
        if i == 3: tube(n, "paint", [(r * k * math.sin(a), -r * k * math.cos(a), h * z) for k, a, z in ((1.01, .05, 1.), (.985, -.12, .8), (.93, .06, .62), (.89, -.1, .46), (.74, .02, .26))], .0021, V(.03, .02, .015), 3)
        if i in (4, 11): ring(n, "paint", (0, 0, h), r * .96, .003, V(.02, .07, .3) if i == 4 else RED, "z", 14, 4)
        if i == 5: star(n, "paint", (0, -r * .97, h * .64), .017, WHITE, .004, 6, .5); ball(n, "paint", (0, -r * .97 - .003, h * .64), .005, GOLD, 6, 4)
        if i == 13: [ball(n, "paint", (r * .98 * math.sin(a), -r * .98 * math.cos(a), h * .7), .004, RED, 5, 3) for a in np.linspace(-1.2, 1.2, 9)]
    n.put()
def drape(n, y0, y1, z0, z1, folds, seed):
    """One side of a curtain that hangs from z1: folds that open towards the hem, a woven border at the bottom."""
    u, v = np.meshgrid(np.linspace(0, 1, folds * 8 + 1), np.r_[np.linspace(0, .7, 8), np.linspace(.735, 1, 9)], indexing="ij"); a = u * folds * 2 * math.pi + .5 * np.sin(v * 2.2 + seed); d = .022 + .016 * v
    P = np.stack([1.03 + d * np.sin(a) + .012 * noise(np.stack([u * 6, v * 5, 0 * u], -1), seed), y0 + (y1 - y0) * (u + .035 * np.sin(v * 3 + seed) * np.sin(u * math.pi)), z1 + (z0 - z1) * v], -1); g = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); g /= np.linalg.norm(g, axis=-1, keepdims=True); g *= np.sign(g[..., :1] + 1e-9)
    q = lambda A: np.stack([A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:]], 2).reshape(-1, 4, 3); m = lambda A: ((A[:-1, :-1] + A[1:, 1:]) / 2).ravel(); U, W = m(u), m(v); w = V(.31, .05, .03)
    K = np.where(((W > .77) & (W < .96))[:, None], dhaka(U, (W - .77) / .19, V(.6, .36, .1), V(.3, .03, .025), V(.05, .1, .11), folds, 1), w * (.9 + .12 * np.cos(U * folds * 6.28))[:, None]); K = np.where(((np.abs(W - .752) < .018) | (W > .96))[:, None], V(.6, .36, .1), K); n.quads("curtain", q(P), K, q(g))
def garland(n, a, b, sag, look, k=135):
    """Marigolds on a string from a to b."""
    a, b = V(*a), V(*b); m = max(20, int(np.linalg.norm(b - a) * k)); t = np.arange(m) / (m - 1); p = a + (b - a) * t[:, None] - V(0, 0, sag) * (4 * t * (1 - t))[:, None]; near = (np.arange(m) // 9 % 3 == 0)[:, None]
    leaves(n, p + G.normal(0, .02, (m, 3)), look, .062, np.where(near, V(.72, .12, .01), GOLD), .13, 0.)
def rangoli(n, at, R):
    """Coloured powder on the ground: eight petals in a ring of sixteen."""
    A, B = 128, 15; a, r = np.meshgrid(np.arange(A + 1) * 2 * math.pi / A, np.linspace(0, 1, B + 1), indexing="ij"); P = np.stack([np.cos(a) * r * R, np.sin(a) * r * R, 0 * a], -1) + V(*at); m = lambda q: ((q[:-1, :-1] + q[1:, 1:]) / 2).ravel(); a, r = m(a), m(r)
    e = r + .02 * (noise(np.stack([np.cos(a) * r * 30, np.sin(a) * r * 30, 0 * a], -1)) - .5); inner = .16 + .3 * np.abs(np.cos(a * 4)) ** .8; outer = .74 + .26 * np.abs(np.cos(a * 8)) ** .7
    K = np.select([(e < .1)[:, None], (e < inner - .07)[:, None], (e < inner)[:, None], (e < .5)[:, None], (e < .56)[:, None], (e < .7)[:, None], (e < outer - .07)[:, None]], [RED * 1.2, GOLD * .95, WHITE, V(.1, .3, .07), WHITE, V(.33, .05, .3), np.where((np.cos(a * 8) > 0)[:, None], V(.72, .12, .02), GOLD)], WHITE)
    q = np.stack([P[:-1, :-1], P[:-1, 1:], P[1:, 1:], P[1:, :-1]], 2).reshape(-1, 4, 3); k = e < outer; q[:, :, 2] += 0.; q = q[k]; up = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])[:, 2].sum() > 0; n.quads("paint", q if up else q[:, ::-1], vary(K[k], int(k.sum()), .05), np.broadcast_to(Z, (len(q), 4, 3)))

def story():
    # your bedroom: Dolma's warm cloth on a rod before the shutters, so that they still open
    f = F[1]; n = part("things/CurtainRod", "CurtainRod", (1.03, 2.28, 5.6), False); THINGS["CurtainRod"] = dict(room="bedroom", at=V(1.03, 2.28, 5.6), when=dict(flag="room_curtain"), parent=""); beam(n, "wood", (1.03, 1.3, 5.6), (1.03, 3.26, 5.6), .032, WOOD * 2.6, sides=8)
    for y in (1.3, 3.26): ball(n, "wood", (1.03, y, 5.6), .032, RED, 8, 5); s = 1 if y < 2 else -1; box(n, "wood", (.5, y + s * .1 - .015, 5.57), (1.05, y + s * .1 + .015, 5.6), WOOD * 2.2)
    n = new("CurtainAwake", "bedroom", (1.03, 2.28, 5.6), flag="room_curtain"); drape(n, 1.34, 2.0, 4.56, 5.6, 5, 1); drape(n, 2.56, 3.22, 4.56, 5.6, 5, 4)
    # sixteen bowls on the lowest shelf of the kitchen, at his height, with a small lamp of their own
    f = F[2]; n = thing("BowlShelf", "kitchen", (.86, 9.5, f), solid=False); box(n, "wood", (.6, 8.3, f + .27), (1.12, 10.7, f + .305), HONEY, .01); [box(n, "wood", (x, 8.3, f + .22), (x + .03, 10.7, f + .27), HONEY * .8) for x in (.62, 1.07)]
    tube(n, "brass", [(1.12, 9.5, f + .8), (1.17, 9.5, f + .825), (1.2, 9.5, f + .8), (1.2, 9.5, f + .7)], .006, BRASS * .7, 5); beam(n, "brass", (1.2, 9.5, f + .7), (1.2, 9.5, f + .79), .012, BRASS * .7, sides=6); lathe(n, "brass", (1.2, 9.5, f + .62), [(.075, 0), (.06, .04), (.02, .075), (.012, .09)], BRASS, 14); lathe(n, "brass", (1.2, 9.5, f + .619), [(0, .06), (.072, 0)], BRASS * .5, 14); ball(n, "paint", (1.2, 9.5, f + .625), .018, CREAM, 8, 5)
    n = new("SixteenBowls", "kitchen", (.86, 9.5, f + .31), lamps="PackedInt32Array(105)"); sixteen(n, lambda i: ((.92 + .05 * math.sin(i * 2.3), 8.44 + .1415 * i, f + .306), 90 + 9 * math.sin(i * 1.7)))
    # Kanchha's logbook beside the small bed, open where the pages are missing, and lamp 104 above it
    f = F[0]; n = thing("LogbookDesk", "living", (4.76, 3.82, f), bump=[((4.54, 3.44, f), (5., 4.2, f + .9))]); c = WOOD * 2.7
    for x, z in ((4.56, .76), (4.93, .87)): [box(n, "wood", (x, y, f), (x + .05, y + .05, f + z), one(c), .008) for y in (3.47, 4.12)]
    box(n, "wood", (4.56, 3.47, f + .22), (4.98, 4.17, f + .25), c, .006); [box(n, "wood", (4.575, y, f + .64), (4.96, y + .02, f + .78), one(c * .9)) for y in (3.485, 4.135)]; n.put((4.95, 3.82, f + .25), -90); books(n, -.31, .2, 0, 0, .22, .3, .2); n.put()
    upright(n, (4.76, 3.82, f + .84), -90, 17.); box(n, "wood", (-.39, -.24, -.022), (.39, .24, 0), c, .006); box(n, "wood", (-.39, -.26, -.022), (.39, -.238, .02), c * .8, .006); box(n, "paint", (-.225, -.16, 0), (.225, .16, .008), RED * .55); ink = V(.03, .035, .08)
    for s in (-1, 1):
        lo, hi = sorted((s * .006, s * .215)); box(n, "paint", (lo, -.15, .008), (hi, .15, .024), PAPER * 1.2, .006)
        for i in range(10): w = .165 * G.uniform(.55, 1.); boxes(n, "paint", (lo + .018, .115 - .024 * i, .0242), (lo + .018 + w, .1185 - .024 * i, .0248), ink)
    p = V(.12, -.105, .0246); disc(n, "paint", p, .011, ink, 8); [disc(n, "paint", p + V(.017 * math.sin(a), .017 * math.cos(a), 0), .0045, ink, 6) for a in (-1., -.35, .35, 1.)]; beam(n, "paint", (-.3, -.1, .006), (-.27, .07, .006), .009, GOLD, sides=6); n.put()          # somebody walked over the page before the ink was dry
    tube(n, "brass", bend((5., 3.82, f + 1.72), (4.72, 3.82, f + 1.8), (4.72, 3.82, f + 1.7), r=.07), .011, BRASS * .7, 6); lantern(n, (4.72, 3.82, f + 1.5), .0, .08)
    # the last lamp of the valley: small, and polished every day
    q = V(4.74, 4.4, f); n = thing("LastLamp", "living", q, solid=False); [beam(n, "wood", q + V(dx, dy, 0), q + V(dx * .8, dy * .8, .19), .028, HONEY * .8, sides=6) for dx in (-.09, .09) for dy in (-.09, .09)]; lathe(n, "wood", q + V(0, 0, .18), [(.12, 0), (.125, .012), (.12, .028), (0, .029)], HONEY * 1.1, 14)
    lathe(n, "brass", q + V(0, 0, .208), [(.058, 0), (.06, .008), (.03, .02), (.012, .035), (.018, .055), (.01, .075), (.012, .1), (.05, .118), (.062, .14), (.056, .14), (.03, .124), (0, .122)], BRASS * 1.15, 16); lathe(n, "cloth", q + V(0, 0, .328), [(.004, 0), (.004, .024), (0, .025)], CREAM, 5)
    # his bowl, and what is in it when he is home
    q = V(3.88, 5.26, f); n = thing("CatBowl", "living", q, solid=False); n.put(q, 60); bowl(n, .085, .045, BRASS, "brass"); star(n, "brass", (0, -.079, .026), .014, BRASS * 1.5, .004, 5, .5); n.put()
    n = new("CatFood", "living", q, flag="he_is_home"); lathe(n, "paint", q + V(0, 0, .024), [(.07, 0), (.045, .016), (0, .022)], CREAM * 1.1, 12); [ball(n, "paint", q + V(.04 * math.cos(a), .035 * math.sin(a), .041), (.013, .007, .005), V(.45, .24, .14), 6, 4) for a in (.4, 1.9, 3.3, 5.)]
    # the roof on the day of the crows: a plate of sewn leaves
    q = V(1.6, 3.6, F[2]); n = new("LeafPlateAwake", "terrace", q, flag="tihar")
    for i in range(9):
        a = i * 2 * math.pi / 9; d, e = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0); g = one(V(.1, .15, .04), .15); p = lambda r, w, z: q + d * r + e * w + V(0, 0, z + .001 * i)
        n.quads("cloth", [[p(0, 0, .012), p(.12, -.07, .016), p(.2, 0, .045), p(.12, .07, .016)]], g, np.broadcast_to(Z, (1, 4, 3))); beam(n, "cloth", p(.0, 0, .018), p(.18, 0, .044), .004, g * 1.6, sides=3)
    n = new("CrowRiceAwake", "terrace", q, flag="crows_fed"); k = 70; r = .085 * G.random(k) ** .6; a = G.uniform(0, 6.28, k); p = q + np.stack([r * np.cos(a), r * np.sin(a), .024 + .04 * (1 - r / .085)], 1); boxes(n, "paint", p - V(.006, .004, .004), p + V(.006, .004, .004), vary(WHITE, k, .06)); lathe(n, "paint", q + V(0, 0, .018), [(.085, 0), (.04, .03), (0, .04)], WHITE * .9, 12); [ball(n, "cloth", q + V(.1 * math.cos(b), .1 * math.sin(b), .035), (.022, .022, .014), GOLD, 7, 4) for b in (.3, 2.2, 4.4)]
    # Asha's letter to him on the boards of the star seat. In the morning the stone lies a little further to the left
    z = 11.645      # the real top of the boards: the model of the seat is lifted by warp(), a node is not
    for name, y, when in (("LetterStone", 9.36, "!letter_back"), ("LetterStoneMoved", 9.22, "!got_answer")): q = V(.52, y, z); n = new(name, "terrace", q, flag=when); ball(n, "stone", q + V(0, 0, .02), (.062, .05, .024), one(STONE * 1.3), 9, 5)
    n = new("LetterPaper", "terrace", (.52, 9.36, z), flag="!letter_back"); n.put((.545, 9.4, z), 24); cloth(n, -.075, -.055, .075, .055, .003, PAPER * 1.3, fold=.004, k=.03, mat="paint"); boxes(n, "paint", (-.05, -.02, .0085), (.02, -.012, .009), V(.05, .05, .2)); n.put()
    # Tihar: marigolds and mango leaves over the door and along the balcony, coloured powder before the door
    q = V(-1.2, 6.5, .5); n = new("TiharPorch", "living", q, flag="tihar"); rangoli(n, (-1.2, 6.5, .508), .66)
    for y0, y1, z0, z1, s in ((1., 3.2, 2.26, 2.36, .34), (3.2, 5.15, 2.36, 2.45, .3), (5.15, 7.85, 2.46, 2.46, .3), (7.85, 9.9, 2.46, 2.46, .32), (9.9, 12., 2.46, 2.46, .32)): garland(n, (-2.02, y0, z0), (-2.02, y1, z1), s, -X); garland(n, (-2.04, y1, z1), (-2.04, y1, z1 - .55), 0., -X)
    for i in range(3): garland(n, (-.27, 5.72 + .52 * i, 2.74), (-.27, 6.24 + .52 * i, 2.74), .2, -X)
    for y in (5.68, 7.32): garland(n, (-.27, y, 2.74), (-.27, y, .95), 0., -X)
    t = np.linspace(5.75, 7.25, 11); [leaves(n, V(-.28, y, 2.72)[None] + V(0, .02 * j, 0), -X, .17, V(.05, .13, .025), .15, 3.) for y in t for j in (-1, 1)]
    n = new("TiharPorchBalcony", "balcony", (3.2, -1.33, 4.4), flag="tihar"); X0 = np.linspace(1.1, 5.3, 6)
    for a, b in zip(X0, X0[1:]): garland(n, (a, -1.34, 4.42), (b, -1.34, 4.42), .24, -Y); garland(n, (b, -1.35, 4.42), (b, -1.35, 3.9), 0., -Y)
    # the sixth day: everybody has brought him something. On a long board over stones, or the grass would hide it
    n = new("SixthDay", "outside", (-4.7, 5.4, .3), flag="sixth_ready"); box(n, "wood", (-4.99, 2.9, .3), (-4.41, 7.9, .345), HONEY * .8, .012); [box(n, "stone", (-4.9, y, -.2), (-4.5, y + .3, .3), one(STONE * 1.25, .12), .02) for y in (3.1, 5.25, 7.4)]
    cloth(n, -4.95, 2.95, -4.45, 7.85, .349, HONEY, .004, 4, .012, pattern=lambda u, v: np.where((np.abs(u - .5) > .4)[..., None], RED, V(.36, .27, .12) * (1 + .12 * ((v * 60).astype(int) % 2))[..., None]), k=.08); [garland(n, (-5.0, y, .33), (-5.0, y + 1.25, .33), .13, (-1, 0, .2)) for y in (2.9, 4.15, 5.4, 6.65)]
    sixteen(n, lambda i: ((-4.7 + .05 * math.sin(i * 2.1), 3.2 + .292 * i, .362), 40 * i), True)

def crafts():
    """Tools for the three crafts (scenes/house/pottery.tscn, weaving.tscn, momo.tscn). They are made far from the house, where the light is even."""
    o = V(-30, -30, .4); hexa = lambda h: (V(*(int(h[i:i + 2], 16) for i in (0, 2, 4))) / 255) ** 2.2; tin = V(.5, .51, .53)
    def new_(file, name=None): n = part("things/" + file, name or file, o, False); n.put(o); return n
    n = new_("Bat"); lathe(n, "wood", (0, 0, 0), [(.2, 0), (.2, .012), (0, .012)], V(.17, .13, .1), 20); clay = V(.36, .17, .095)
    for i in range(7): a = i * 2.4; r = .12 + .01 * i; t = np.linspace(a, a + .9, 5); tube(n, "plaster", np.stack([r * np.cos(t), r * np.sin(t), 0 * t + .012], 1), .006, one(clay, .1), 4, .003)
    for i, h in enumerate(("c23b4a", "2f7fb0", "f0c26a", "4aa06a")):
        n = new_("Shuttles", "Shuttle%d" % i); ball(n, "wood", (0, 0, 0), (.085, .019, .011), HONEY * 1.2, 10, 4); tube(n, "cloth", [(-.036, 0, .007), (0, 0, .009), (.036, 0, .007)], .0105, hexa(h), 7)
    n = new_("Shuttles", "Tray"); box(n, "wood", (-.4, .21, .79), (.4, .32, .81), HONEY * .8, .006); [box(n, "wood", (-.4, y, .81), (.4, y + .012, .822), HONEY * .7) for y in (.21, .308)]
    n = new_("Beater"); box(n, "wood", (-.42, -.012, .012), (.42, .012, .06), HONEY, .005); k = np.linspace(-.35, .35, 71)[:, None]; e = np.ones_like(k); boxes(n, "wood", np.hstack([k - .0016, -.003 * e, -.012 * e]), np.hstack([k + .0016, .003 * e, .014 * e]), WOOD * 2.4)
    n = new_("Steamer"); lathe(n, "metal", (0, 0, 0), [(.12, 0), (.135, .012), (.137, .052), (.147, .058), (.147, .064), (.132, .064), (.13, .046), (0, .046)], [tin * .7, tin, tin * 1.15, tin * 1.2, tin * 1.1, tin * .7, tin * .9], 24)
    for r, m in ((.0, 1), (.035, 6), (.07, 11), (.105, 17)): [boxes(n, "paint", V(r * math.cos(a) - .003, r * math.sin(a) - .003, .0462), V(r * math.cos(a) + .003, r * math.sin(a) + .003, .0466), V(.03, .03, .035)) for a in np.arange(m) * 2 * math.pi / m]
    for s in (-1, 1): tube(n, "metal", [(s * .137, -.03, .035), (s * .165, -.028, .038), (s * .165, .028, .038), (s * .137, .03, .035)], .005, tin * .8)
    n = new_("SteamerLid"); lathe(n, "paint", (0, 0, 0), [(.144, 0), (.146, .008), (.13, .02), (.07, .046), (0, .056)], [tin, tin * 1.2, tin * 1.1, tin * 1.2], 24); ball(n, "wood", (0, 0, .068), (.014, .014, .013), HONEY)
    n = new_("MomoBoard"); lathe(n, "wood", (0, 0, -.022), [(.165, 0), (.17, .006), (.17, .016), (.165, .022), (0, .022)], [HONEY * .7, HONEY, HONEY * 1.1, HONEY * 1.15], 24)
    for i in range(5): a = i * 2.2; lathe(n, "plaster", (.1 * math.cos(a), .1 * math.sin(a), .0002 * i), [(.02 + .009 * (i % 3), .0002), (0, .0006)], CREAM * .5 + HONEY * .6, 9)                  # flour
    for i in range(6): lathe(n, "plaster", (-.2 + .004 * (i % 3), .23 - .003 * (i % 2), -.022 + .007 * i), [(.055, 0), (.058, .004), (.05, .007), (0, .007)], V(.8, .7, .53) * (1 - .03 * (i % 2)), 14)
    lathe(n, "brass", (-.27, 0, -.022), [(.04, 0), (.075, .03), (.082, .05), (.077, .05), (.07, .03), (0, .028)], BRASS, 16); ball(n, "earth", (-.27, 0, .012), (.07, .07, .026), V(.13, .14, .05), 9, 5); r = .055 * G.random(26) ** .5; a = G.uniform(0, 6.28, 26); p = np.stack([-.27 + r * np.cos(a), r * np.sin(a), .035 - r * r * 5], 1); boxes(n, "paint", p - .004, p + .004, np.where(np.arange(26)[:, None] % 3 == 0, V(.7, .2, .06), np.where(np.arange(26)[:, None] % 3 == 1, V(.6, .58, .42), V(.12, .25, .05))))
    f = F[0]; n = new("ClothRod", "living", (2.05, .53, 2.36), flag="woven"); beam(n, "wood", (1.25, .55, 2.36), (2.85, .55, 2.36), .026, WOOD * 2.8, sides=8)
    for x in (1.25, 2.85): ball(n, "brass", (x, .55, 2.36), .024, BRASS, 8, 5)
    for x in (1.45, 2.65): tube(n, "cloth", [(x, .55, 2.36), (2.05, .515, 2.52)], .004, RED, 4)
    ball(n, "metal", (2.05, .51, 2.52), .012, IRON, 6, 4)
    n = new("MomoPlate", "kitchen", (2.3, 9.76, F[2] + .401), flag="momo_folded"); lathe(n, "brass", (2.3, 9.76, F[2] + .401), [(.075, 0), (.12, .012), (.125, .018), (.118, .018), (.075, .007), (0, .007)], BRASS, 20)
