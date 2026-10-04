"""The farm of Tara Ghar: beds and crops, sheds, fence, pond edge."""
from village_kit import *
from village_homes import W, roof, firewood, pot
from village_props import bushy, crop_one
import village_props as props
BX, BZ = 2.1, .62                                                           # half size of a bed
def re(seed): import village_kit as kit; kit.G = globals()['G'] = props.G = np.random.default_rng(seed)
def spots(n, rows=2): k = n // rows; return [(-BX + .28 + (i + .5) * (2 * BX - .56) / k + G.normal(0, .04), (r - (rows - 1) / 2) * (.62 if rows == 2 else 0) + G.normal(0, .03)) for r in range(rows) for i in range(k)]
def crop(kind, n, rows, draw):
    """Stage1 to Stage4: draw(mesh, place, stage) puts one plant"""
    re(sum(map(ord, kind))); S = [M(f'Stage{i}') for i in (1, 2, 3, 4)]
    for x, z in spots(n, rows):
        for i, m in enumerate(S): draw(m, np.array([x, .15, z]), i + 1)
    write('crop_' + kind, S, ground=.1, reach=.8, cell=.06)
def rosette(m, p, r, n, size, c, up=.7):
    """leaves growing out of one point"""
    a = G.random(n) * 6.28; d = np.stack([np.cos(a), 0 * a + up * G.uniform(.5, 1.6, n), np.sin(a)], 1); s = np.stack([-np.sin(a), 0 * a, np.cos(a)], 1) * size * .42; L = (r * G.uniform(.7, 1.15, n))[:, None]; mid = p + d * L * .6; tip = p + d * L * [1, .72, 1]
    m.quads('leaf', np.stack([np.broadcast_to(p, mid.shape), mid + s, tip, mid - s], 1), vary(c, n, .18), np.broadcast_to([0., 1, 0], (n, 4, 3)))
def potato(m, p, i): k = (.3, .6, .9, 1.)[i - 1]; bushy(m, p + [0, .2 * k, 0], .24 * k, (10, 26, 52, 56)[i - 1], .10 * k + .02, (.07, .16, .035), .9); i == 4 and [m.ball('paint', p + [G.normal(0, .13), .02, G.normal(0, .1)], (.055, .04, .045), (.42, .27, .13), 5, 3) for _ in range(2)]; i == 3 and m.leaves(p + G.normal(0, .1, (5, 3)) * [1, .3, 1] + [0, .42, 0], .035, (.62, .55, .66))
def mustard(m, p, i): k = (.3, .6, .9, 1.05)[i - 1]; rosette(m, p, .32 * k, (6, 12, 20, 24)[i - 1], .24 * k, (.10, .25, .035), 1.); i == 4 and m.leaves(p + G.normal(0, .07, (9, 3)) * [1, .6, 1] + [0, .44, 0], .035, (.75, .58, .04))
def radish(m, p, i): k = (.3, .6, .85, 1.)[i - 1]; rosette(m, p, .26 * k, (5, 9, 13, 15)[i - 1], .15 * k, (.085, .20, .04), 1.6); i > 2 and m.beam('paint', p + [0, -.05, 0], p + [0, .06 if i == 4 else .025, 0], .085 if i == 4 else .06, (.70, .62, .58), sides=7, w2=.75)
def chilli(m, p, i):
    k = (.25, .55, .85, 1.)[i - 1]; m.beam('wood', p, p + [0, .4 * k, 0], .025, (.12, .13, .05), sides=4, caps=False); bushy(m, p + [0, .42 * k, 0], .22 * k, (8, 24, 50, 54)[i - 1], .07 * k + .02, (.055, .15, .03), 1.2)
    if i > 2:
        for _ in range(9): q = p + [G.normal(0, .13), G.uniform(.25, .52), G.normal(0, .12)]; m.beam('paint', q, q - [0, .09, 0], .024, (.60, .03, .015) if i == 4 else (.12, .28, .04), sides=4, w2=.2)
def maize_plant(m, p, i):
    h = (.25, .8, 1.5, 1.85)[i - 1]; m.beam('leaf', p, p + [.03, h, 0], .04 + .012 * i, (.16, .27, .06), sides=5, w2=.4, caps=False)
    for j in range((3, 5, 7, 8)[i - 1]):
        a = j * 2.5 + p[0] * 9; L = h * .42 + .08; t = np.linspace(0, 1, 5); C = p + np.stack([np.cos(a) * t * L, h * (.18 + .1 * j) + L * (.75 * t - .95 * t * t), np.sin(a) * t * L], 1); w = (.05 * min(1, h) * np.sin(np.clip(t + .18, 0, 1) * math.pi) ** .6)[:, None] * np.array([-math.sin(a), 0, math.cos(a)]); m.quads('leaf', np.stack([C[:-1] - w[:-1], C[:-1] + w[:-1], C[1:] + w[1:], C[1:] - w[1:]], 1), vary((.10, .22, .04) if i < 4 else (.17, .24, .055), 4, .1), np.broadcast_to([0., 1, 0], (4, 4, 3)))
    if i > 2: m.blades(np.repeat([p + [.03, h - .04, 0]], 6, 0), .3, (.45, .36, .13), .008, bend=.5)
    if i == 4: [m.beam('paint', p + [s * .03, h * q, .02], p + [s * .10, h * q + .2, .05], .062, (.68, .42, .05), sides=6, w2=.6) or m.beam('leaf', p + [s * .02, h * q - .04, .015], p + [s * .075, h * q + .1, .035], .07, (.22, .32, .09), sides=5, w2=1.25, caps=False) for s, q in ((1, .42), (-1, .54))]
def pumpkin(m, p, i):
    k = (.25, .6, .9, 1.)[i - 1]; n = (4, 10, 20, 22)[i - 1]
    for _ in range(n): c = p + [G.normal(0, .3 * k), .10 + G.uniform(0, .16) * k, G.normal(0, .2 * k)]; r = .13 * (.5 + .6 * k); a = np.arange(7) * 2 * math.pi / 6 + G.random(); R = np.stack([np.cos(a) * r, .035 * np.cos(a * 3) + G.normal(0, .01), np.sin(a) * r], 1) + c; m.tris('leaf', np.stack([np.broadcast_to(c - [0, .03, 0], (6, 3)), R[1:], R[:-1]], 1), vary((.09, .21, .04), 1, .2)[0], n=np.broadcast_to([0., 1, 0], (6, 3, 3)))
    i == 3 and [m.leaves(p + G.normal(0, .05, (6, 3)) + [G.normal(0, .25), .28, G.normal(0, .15)], .06, (.75, .42, .03)) for _ in range(2)]
    if i > 2:
        r = .1 if i == 3 else .21; q = p + [G.normal(0, .1), r * .62, .12]; a = np.arange(0, 6.28, .628)
        for t in a: m.ball('paint', q + [math.cos(t) * r * .42, 0, math.sin(t) * r * .42], (r * .62, r * .72, r * .62), vary((.66, .25, .03) if i == 4 else (.25, .30, .05), 1, .06)[0], 6, 4)
        m.beam('wood', q + [0, r * .6, 0], q + [.02, r * 1.05, .01], .035, (.16, .17, .06), sides=5, w2=.7)
def beds():
    re(90); m = M('Soil_to130_noshadow'); n, k = 26, 8; u, v = np.linspace(-1, 1, n + 1), np.linspace(-1, 1, k + 1)
    for name, f in (('bed_bare', lambda X, Z: .06 + .03 * np.sin(X * 5 + Z * 3) * np.sin(Z * 7 - X)), ('bed_dug', lambda X, Z: .09 + .06 * np.cos(Z / .31 * math.pi))):
        re(91); m = M('Soil_to130_noshadow'); U, V = np.meshgrid(u, v); X, Z = U * BX, V * BZ; e = np.maximum(abs(U) ** 8, abs(V) ** 6); Y = f(X, Z) * (1 - e) - .10 * e + G.normal(0, .016, X.shape); P = np.stack([X + G.normal(0, .02, X.shape), Y, Z + G.normal(0, .015, X.shape)], -1); q = np.stack([P[1:, :-1], P[1:, 1:], P[:-1, 1:], P[:-1, :-1]], 2).reshape(-1, 4, 3); m.quads('soil', q, vary((.13, .072, .040) if name == 'bed_dug' else (.17, .105, .062), len(q), .1))
        [m.rock('stone', (G.uniform(-BX, BX), .0, s * (BZ + .06)), (.13, .08, .09), STONE, .2, 6, 4) for s in (-1, 1) for _ in range(5)]; write(name, [m], reach=.6, cell=.05)
    re(92); m = M('Weeds_to90_noshadow'); p = lambda n: np.stack([G.uniform(-BX, BX, n), 0 * G.random(n) + .02, G.uniform(-BZ, BZ, n)], 1); m.blades(p(420), .5, (.13, .19, .045), .018); m.blades(p(120), .75, (.30, .27, .10), .010); [rosette(m, q, .3, 9, .13, (.075, .15, .035), .6) for q in p(16)]; [bushy(m, q + [0, .22, 0], .24, 34, .07, (.07, .14, .04)) for q in p(5)]; m.leaves(p(26) + [0, .55, 0], .035, (.62, .55, .58)); write('bed_weeds', [m], reach=.8, cell=.07)
FARM = dict(beds=beds, crop_potato=lambda: crop('potato', 14, 2, potato), crop_mustard=lambda: crop('mustard', 16, 2, mustard), crop_radish=lambda: crop('radish', 22, 2, radish), crop_chilli=lambda: crop('chilli', 14, 2, chilli), crop_maize=lambda: crop('maize', 12, 2, maize_plant), crop_pumpkin=lambda: crop('pumpkin', 5, 1, pumpkin))
