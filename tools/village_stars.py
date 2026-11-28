"""The twelve star machines: one stone foot with a tilted bronze plate, and for each machine its rings with the pieces of its picture (data/stars.json).
All in one material, art/models/village/star.tres: UV.x 1 = inlaid lines and stars that can shine, UV.y 1 = bronze."""
from village_kit import *
import json
SIZE, HIGH, TILT = .41, 1.02, math.radians(38)        # as in scripts/village/star_machine.gd
STARS = json.load(open(os.path.join(os.path.dirname(__file__), '..', 'data', 'stars.json')))['machines']
BRONZE, WORN, EARTHY, IVORY = (.150, .088, .036), (.235, .145, .060), (.085, .105, .055), (.60, .57, .46)
def bronze(m, since=0):
    m.parts['star'][since:] = [(v, c, np.broadcast_to(np.float32((0, 1)), (len(v), 3, 2)), n) for v, c, _, n in m.parts['star'][since:]]
def old(c):
    """worn bright where hands were, green where rain stood"""
    def f(p): t = (np.sin(p[:, :1] * 13 + 1) * np.sin(p[:, 2:] * 11 + p[:, 1:2] * 9) + 1) / 2; return np.array(c) * (1 - .55 * t) + np.array(EARTHY) * .55 * t
    return f
def base():
    import village_kit as kit; kit.G = np.random.default_rng(77); m = M('Base_to110'); stone = (.23, .22, .20)
    m.slab('star', (.04, .10, .02), .66, .58, .75, stone, .2, 9, .16); m.slab('star', (-.03, .27, -.03), .46, .42, .22, np.array(stone) * 1.12, .7, 8, .12)
    for k, (y, r) in enumerate(((.25, .33), (.52, .29))): m.lathe('star', [(r * 1.03, y), (r, y + .06), (r * .94, y + .25), (r * .86, y + .28)], vary(stone, 1, .06)[0] * (1.05 + .1 * k), 7, False, .3 + .5 * k)
    for x, y, z, r in ((.30, .10, .30, .17), (-.42, .09, .12, .20), (.10, .27, -.38, .15), (-.24, .30, .22, .12), (.27, .55, .06, .10), (-.18, .79, -.12, .10)): m.ball('star', (x, y, z), (r, r * .42, r * .9), vary(MOSS, 1, .15)[0], 6, 3)
    n = len(m.parts['star'])
    m.lathe('star', [(.24, .78), (.12, .82), (.09, .87)], old(BRONZE), 12); m.ball('star', (0, .90, -.02), .10, old(BRONZE), 8, 4)
    with m.pen(0, HIGH, 0, 0, TILT):
        m.lathe('star', [(.09, -.12), (.36, -.085), (.464, -.012), (.464, .022), (.412, .022), (.408, -.012), (.001, -.014)], old(BRONZE), 32, False)
        for a in np.arange(8) * math.pi / 4: m.beam('star', (math.sin(a) * .420, .0235, -math.cos(a) * .420), (math.sin(a) * .452, .0235, -math.cos(a) * .452), .012 if a else .03, WORN, h=.008, caps=False)       # the eight places a ring can stop at
        # half a hoop over the back, broken off long ago
        P = [np.array([math.cos(t) * .50, .02 + math.sin(t) * .50 * math.sin(.62), -math.sin(t) * .50 * math.cos(.62)]) for t in np.linspace(-.10, 2.25, 13)]
        for i, (u, v) in enumerate(zip(P[:-1], P[1:])): m.beam('star', u, v, .030, WORN if i % 4 == 3 else BRONZE, h=.052, caps=i in (0, 11))
        m.ball('star', P[0], .036, WORN, 8, 4)
    bronze(m, n)
    write('star_base', [m, solid('Base', [((-.50, -.6, -.46), (.50, .20, .46)), ((-.31, .2, -.31), (.31, .84, .31))])], reach=1.2, cell=.05)
def rings(lamp):
    s = STARS[lamp]; p = np.array([q[:2] for q in s['stars']]); far = np.hypot(*p.T); E = [0, *s['edges'], .97]; nodes = []
    for k in range(len(E) - 1):
        lo, hi = E[k] * SIZE + (.0022 if k else 0), E[k + 1] * SIZE - .0022; y = .004 + .009 * (len(E) - 2 - k); m = M(f'Ring_{k + 1}_to45_noshadow'); n = 22 + 8 * k; c = old(np.array(BRONZE) * (1.28 if k % 2 else .92))
        m.lathe('star', [(hi, -.012), (hi, y - .003), (hi - .004, y)] + [(max(lo, 1e-4), y)] + ([(lo, -.012)] if k else []), c, n, False); bronze(m)
        def flat(v, col): v = np.asarray(v, np.float32).reshape(-1, 3, 3); m.tris('star', v, col, uv=np.broadcast_to(np.float32((1, 0)), (len(v), 3, 2)), n=np.broadcast_to([0., 1, 0], v.shape))
        for a, b in s['lines']:                      # the piece of each line that lies on this ring
            t = np.linspace(0, 1, 801); q = p[a] + np.outer(t, p[b] - p[a]); r = np.hypot(*q.T) * SIZE; on = np.flatnonzero((r > lo + .001) & (r < hi - .005))
            for part in np.split(on, np.flatnonzero(np.diff(on) > 1) + 1):
                if len(part) < 4: continue
                u, v = q[part[0]] * SIZE, q[part[-1]] * SIZE; d = (v - u) / np.linalg.norm(v - u); w = np.array([-d[1], d[0]]) * .0046; A, B, C, D = ([z[0], y + .0014, -z[1]] for z in (u - w, v - w, v + w, u + w)); flat([[A, B, C], [A, C, D]], IVORY)
        for i in np.flatnonzero((far > E[k]) & (far < E[k + 1])):
            r = .0075 + .0062 * s['stars'][i][2]; a = np.arange(10) * 2 * math.pi / 10; o = np.array([p[i][0] * SIZE, y, -p[i][1] * SIZE]); e = o + np.stack([np.cos(a) * r, 0 * a + .002, -np.sin(a) * r], 1); f = o + np.stack([np.cos(a) * r * .6, 0 * a + .007, -np.sin(a) * r * .6], 1); j = np.roll(np.arange(10), -1)
            flat(np.concatenate([np.stack([e, e[j], f[j]], 1), np.stack([e, f[j], f], 1), np.stack([np.broadcast_to(o + [0, .008, 0], f.shape), f, f[j]], 1)]), np.array(IVORY) * 1.25)
        nodes.append(m)
    write('star_' + lamp, nodes, ao=False)
JOBS = {'star_base': base, **{'star_' + k: (lambda k=k: rings(k)) for k in STARS}}
