"""The fish of the valley, and the float. They hang by the mouth from the origin, 1 m long, and are scaled in scripts/village/fishing.gd."""
from village_kit import *

def fish(name, deep, thick, back, side, belly, fin, spots=None, scales=0., tail=.17, lips=0.):
    """deep, thick: half height and half width along the body, from the mouth to the root of the tail"""
    m = M('Fish_to40_noshadow'); n = 26; ring = 14; t = np.linspace(0, 1, n); at = lambda v: np.interp(t, np.linspace(0, 1, len(v)), v)
    y = -t * (1 - tail); D, W = at(deep), at(thick); D[0] = W[0] = .004; a = np.arange(ring) * 2 * math.pi / ring
    P = np.stack([np.outer(W, np.sin(a)), np.repeat(y[:, None], ring, 1), np.outer(D, np.cos(a))], -1)                                  # +z is the back, x the sides
    P[:, :, 2] += (at([0, .012, .016, .010, 0, 0]))[:, None]; up = np.repeat(np.cos(a)[None], n, 0)
    c = np.where(up[..., None] > .30, np.array(back), np.where(up[..., None] > -.45, np.array(side), np.array(belly))) * (1 + .10 * (G.random((n, ring, 1)) - .5))
    if scales:                                                                          # big scales: every second one catches the light
        k = (np.add.outer(np.arange(n), np.arange(ring)) % 2)[..., None] * (np.abs(up) < .8)[..., None] * (np.arange(n) > 5)[:, None, None]; c = c * (1 + scales * (k - .5))
    c = c.astype(np.float32); c[:3] *= .82; r = np.roll
    q = np.stack([P[:-1], r(P, -1, 1)[:-1], r(P, -1, 1)[1:], P[1:]], 2).reshape(-1, 4, 3); C = np.stack([c[:-1], r(c, -1, 1)[:-1], r(c, -1, 1)[1:], c[1:]], 2).reshape(-1, 4, 3)
    N = P - np.stack([np.zeros((n, ring)), P[:, :, 1], np.zeros((n, ring))], -1); N = N / np.array([1, 1, 1]) * np.stack([1 / np.maximum(W, .004) ** 2, np.ones(n), 1 / np.maximum(D, .004) ** 2], -1)[:, None]; N[..., 1] = 0; N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
    NN = np.stack([N[:-1], r(N, -1, 1)[:-1], r(N, -1, 1)[1:], N[1:]], 2).reshape(-1, 4, 3)
    if np.dot(np.cross(q[60, 1] - q[60, 0], q[60, 2] - q[60, 0]), NN[60, 0]) < 0: q, C, NN = q[:, ::-1], C[:, ::-1], NN[:, ::-1]
    m.quads('paint', q, C, NN)
    F = np.array(fin); L = 1 - tail
    def sail(pts, c, x=0.): p = np.array([(x, b, z) for b, z in pts], float); [m.tris('paint', [p[0], p[i], p[i + 1]] if s else [p[0], p[i + 1], p[i]], np.array(c) * (1 - .10 * (i % 2))) for i in range(1, len(p) - 1) for s in (0, 1)]
    e = D[-1]; sail([(-L + .01, 0), (-L, e), (-1.0, .125), (-.985, .085), (-.925, .012), (-.925, -.012), (-.99, -.085), (-1.0, -.125), (-L, -e)], F)                         # tail
    h = np.interp(.42, t, D); sail([(-.36, h * .9), (-.37, h + .085), (-.42, h + .072), (-.50, h + .012), (-.51, h * .86)], F)                             # back fin
    h = np.interp(.72, t, D); sail([(-.60, -h * .8), (-.64, -h - .065), (-.68, -h - .045), (-.70, -h * .7)], F)                                             # below
    for s in (-1, 1):
        w = np.interp(.26, t, W); p = np.array([(s * w * .8, -.225, -.035), (s * (w + .055), -.30, -.085), (s * (w + .05), -.335, -.07), (s * w * .8, -.262, -.05)])
        for q_ in (p, p[::-1]): m.quads('paint', [q_], F)
        p = np.array([(s * w * .5, -.45, -np.interp(.5, t, D) * .85), (s * (w * .7 + .03), -.52, -np.interp(.5, t, D) - .045), (s * w * .6, -.55, -np.interp(.55, t, D) - .02), (s * w * .4, -.50, -np.interp(.5, t, D) * .85)])
        for q_ in (p, p[::-1]): m.quads('paint', [q_], F)
        x = np.interp(.075 / L, t, W); m.ball('paint', (s * x * .93, -.075, .016), (.006, .0135, .0135), (.62, .52, .22), 9, 5); m.ball('paint', (s * (x * .93 + .0035), -.074, .016), (.005, .0075, .0075), (.012, .012, .014), 8, 4)
        g = np.linspace(-1.1, 1.0, 7); k = np.interp(.20 / L, t, W); [m.beam('paint', (s * k * math.cos(u) * 1.01, -.185 + .018 * math.cos(u * 1.4), D[6] * math.sin(u)), (s * k * math.cos(v) * 1.01, -.185 + .018 * math.cos(v * 1.4), D[6] * math.sin(v)), .006, np.array(back) * .7, sides=4) for u, v in zip(g[:-1], g[1:])]
        if lips: m.beam('paint', (s * .010, -.012, -.018), (s * .022, -.055, -.052), .006, np.array(belly) * .9, sides=5, w2=.4)                                   # the beard of a mahseer
        for i in range(spots or 0):
            j = G.uniform(.24, .92); u = G.uniform(-.25, 1.15); k, d = np.interp(j, t, W), np.interp(j, t, D); r_ = G.uniform(.006, .010)
            m.ball('paint', (s * k * math.cos(u) * .97, -j * L, d * math.sin(u) * .97 + .008), (.004, r_, r_), np.array(back) * .35, 6, 3)
    write(name, [m], None, reach=.12, cell=.03)

def all_fish():
    fish('fish_asala', [.004, .042, .068, .078, .082, .080, .070, .055, .040, .030, .026], [.004, .030, .046, .054, .056, .052, .044, .032, .021, .013, .009], (.115, .135, .075), (.44, .45, .33), (.66, .63, .54), (.36, .22, .075), spots=26)
    fish('fish_katle', [.004, .052, .086, .104, .110, .106, .092, .070, .048, .034, .029], [.004, .034, .050, .058, .060, .056, .046, .034, .022, .014, .010], (.10, .13, .12), (.42, .40, .24), (.62, .58, .46), (.30, .19, .10), scales=.34)
    fish('fish_sidra', [.004, .058, .100, .124, .130, .120, .098, .070, .046, .034, .030], [.004, .028, .042, .048, .048, .044, .036, .026, .017, .011, .008], (.16, .19, .15), (.62, .64, .60), (.80, .78, .72), (.52, .30, .10), scales=.2, spots=1)
    fish('fish_sahar', [.004, .050, .080, .100, .108, .106, .094, .074, .052, .038, .033], [.004, .036, .055, .066, .070, .066, .055, .040, .026, .016, .011], (.16, .12, .045), (.70, .44, .10), (.80, .66, .36), (.66, .22, .05), scales=.42, lips=1.)
    m = M('Float'); red, white = (.62, .05, .03), (.78, .75, .68)                       # a cork with a quill through it; the water line is y 0
    m.lathe('paint', [(0, -.030), (.014, -.022), (.019, 0)], white, 10); m.lathe('paint', [(.019, 0), (.016, .016), (.005, .026)], red, 10); m.beam('paint', (0, .024, 0), (0, .070, 0), .012, white, sides=6); m.ball('paint', (0, .078, 0), (.0135, .015, .0135), red, 8, 5)
    write('fish_float', [m], None, reach=.04, cell=.012)
FISH = dict(fish=all_fish)
def finds():
    m = M('Slipper'); rubber, strap = (.10, .16, .34), (.62, .10, .05)                 # a left one, blue, worn at the heel; hangs by its strap
    a = np.linspace(0, 2 * math.pi, 15)[:-1]; out = np.stack([.047 * np.sin(a) * (1 + .22 * np.cos(a)) + .006 * np.cos(a * 2), -.135 + .132 * np.cos(a)], 1)
    for z, s in ((.009, 1), (-.009, -1)):
        for i in range(14): p, q = out[i], out[(i + 1) % 14]; v = [(0, -.135, z), (p[0], p[1], z), (q[0], q[1], z)]; m.tris('paint', v if s < 0 else v[::-1], np.array(rubber) * (1.25 if s > 0 else .8))
    for i in range(14): p, q = out[i], out[(i + 1) % 14]; m.quads('paint', [[(p[0], p[1], .009), (p[0], p[1], -.009), (q[0], q[1], -.009), (q[0], q[1], .009)]], np.array(rubber) * .7, both=True)
    for s in (-1, 1): m.beam('paint', (.004, -.045, .010), (s * .026, -.085, .034), .010, strap, h=.005); m.beam('paint', (s * .026, -.085, .034), (s * .043, -.135, .010), .010, strap, h=.005)
    write('slipper', [m], None, reach=.05, cell=.02)
    m = M('Football'); w, b = (.72, .69, .62), (.05, .05, .055); m.ball('paint', (0, -.11, 0), .11, w, 16, 10); g = (1 + 5 ** .5) / 2
    for p in [(0, i, j * g) for i in (-1, 1) for j in (-1, 1)] + [(i, j * g, 0) for i in (-1, 1) for j in (-1, 1)] + [(j * g, 0, i) for i in (-1, 1) for j in (-1, 1)]:
        p = np.array(p, float) / math.hypot(1, g); u = np.cross(p, [.3, 1, .2]); u /= np.linalg.norm(u); v = np.cross(p, u); k = [p * .1125 + .038 * (math.cos(t) * u + math.sin(t) * v) - [0, .11, 0] for t in np.arange(5) * 2 * math.pi / 5]; k = [(q + [0, .11, 0]) / np.linalg.norm(q + [0, .11, 0]) * .1112 - [0, .11, 0] for q in k]
        for i in range(5): m.tris('paint', [p * .1118 - [0, .11, 0], k[i], k[(i + 1) % 5]], b); m.tris('paint', [p * .1118 - [0, .11, 0], k[(i + 1) % 5], k[i]], b)
    write('ball', [m], None, reach=.05, cell=.03)
FISH['slipper'] = finds
