"""Makes the bicycle: art/models/bike.glb. It faces -z; the parts that turn are their own nodes."""
import numpy as np, sys
from glb import Node, save
rng = np.random.default_rng(4)
def frame(d):
    d = np.asarray(d, float); d /= np.linalg.norm(d); a = np.cross(d, [0, 0, 1] if abs(d[2]) < .9 else [1, 0, 0]); a /= np.linalg.norm(a); return a, np.cross(d, a)
def sweep(node, mat, path, r, col, sides=8, closed=False):
    """a round tube along a path; r may change along it"""
    P = np.asarray(path, float); n = len(P); r = np.broadcast_to(r, n); T = np.gradient(P, axis=0) if not closed else np.roll(P, -1, 0) - np.roll(P, 1, 0); rings, norms = [], []; a = None
    for i in range(n):
        d = T[i] / np.linalg.norm(T[i]); a = frame(d)[0] if a is None else a - d * (a @ d); a = a / np.linalg.norm(a); b = np.cross(d, a); t = np.linspace(0, 2 * np.pi, sides, endpoint=False)[:, None]; k = np.cos(t) * a + np.sin(t) * b; rings.append(P[i] + k * r[i]); norms.append(k)
    q, m = [], []
    for i in range(n if closed else n - 1):
        j = (i + 1) % n; s = 0
        if closed and j == 0: s = int(np.argmin(np.linalg.norm(rings[0] - rings[i][0], axis=1)))
        for k in range(sides):
            l = (k + 1) % sides; q.append([rings[i][k], rings[i][l], rings[j][(l + s) % sides], rings[j][(k + s) % sides]]); m.append([norms[i][k], norms[i][l], norms[j][(l + s) % sides], norms[j][(k + s) % sides]])
    q, m = np.array(q), np.array(m); out = np.einsum('ij,ij->i', np.cross(q[:, 1] - q[:, 0], q[:, 3] - q[:, 0]), m[:, 0]) < 0
    q[out] = q[out][:, ::-1]; m[out] = m[out][:, ::-1]; node.quads(mat, q, col, m)
def ball(node, mat, c, r, col, n=10, top=False):
    r = np.broadcast_to(r, 3); u = np.linspace(0, 2 * np.pi, n + 1); v = np.linspace(0, np.pi / (2 if top else 1), n // 2 + 1); p = lambda a, b: np.array([np.sin(b) * np.cos(a), np.cos(b), np.sin(b) * np.sin(a)]); q, m = [], []
    for i in range(n):
        for j in range(n // 2): k = [p(u[i], v[j]), p(u[i + 1], v[j]), p(u[i + 1], v[j + 1]), p(u[i], v[j + 1])]; q.append([np.asarray(c) + w * r for w in k]); m.append(k)
    node.quads(mat, np.array(q), col, np.array(m))
line = lambda a, b, n=2: np.linspace(a, b, n)
GREEN, STEEL, RUBBER, LEATHER, BRASS, CANE = (.035, .10, .075), (.42, .43, .45), (.018, .018, .02), (.16, .065, .025), (.62, .40, .12), (.42, .25, .10)
CREAM, STRIPES = (.80, .70, .52), ((.45, .04, .03), (.72, .22, .03), (.76, .46, .07))
circle = lambda r, x=0, n=36: np.array([[x, r * np.cos(t), r * np.sin(t)] for t in np.linspace(0, 2 * np.pi, n, endpoint=False)])
def wheel(name, at, parent):
    w = Node(name, at, parent); sweep(w, 'cloth', circle(.325), .017, RUBBER, 8, True); sweep(w, 'metal', circle(.305), .010, STEEL, 6, True); sweep(w, 'metal', line((-.045, 0, 0), (.045, 0, 0)), .02, STEEL)
    for i in range(24): t = i * np.pi / 12; s = .035 * (-1) ** i; sweep(w, 'metal', line((s, .018 * np.cos(t + .9), .018 * np.sin(t + .9)), (0, .30 * np.cos(t), .30 * np.sin(t))), .0016, STEEL, 3)
    return w
def fender(node, y, z, a0, a1):
    t = np.linspace(a0, a1, 14); r = .36; q, m = [], []
    for i in range(13):
        for x0, x1, h0, h1 in ((-.03, 0, -.010, 0), (0, .03, 0, -.010)):
            f = lambda x, h, u: [x, y + (r + h) * np.cos(u), z + (r + h) * np.sin(u)]; k = [f(x0, h0, t[i]), f(x0, h0, t[i + 1]), f(x1, h1, t[i + 1]), f(x1, h1, t[i])]; u = [0, np.cos(t[i]), np.sin(t[i])]; q += [k, k[::-1]]; m += [[u] * 4, [[-v for v in u]] * 4]
    node.quads('paint', np.array(q), GREEN, np.array(m))
f = Node('Frame'); bb, seat, head, low, hub = np.array([0, .29, .06]), np.array([0, .80, .24]), np.array([0, .84, -.36]), np.array([0, .66, -.41]), np.array([0, .33, .52])
for a, b, r in ((bb, seat, .016), (seat, head, .016), (bb, low, .018), (head + [0, .02, 0], low - [0, .02, 0], .021)): sweep(f, 'paint', line(a, b), r, GREEN, 10)
for s in (-1, 1): e = np.array([s * .055, 0, 0]); sweep(f, 'paint', line(bb + e * .5, hub + e), .009, GREEN); sweep(f, 'paint', line(seat - [0, .04, 0] + e * .3, hub + e), .008, GREEN); sweep(f, 'metal', line([s * .06, .74, .56], hub + e), .005, STEEL, 5)
for a, b, r in ((head, seat, .0175), (low, bb, .0195)):
    for i, k in enumerate(STRIPES): sweep(f, 'paint', line(a + (b - a) * (.24 + i * .06), a + (b - a) * (.30 + i * .06)), r, k, 10)
sweep(f, 'metal', line(seat, seat + [0, .10, .03]), .012, STEEL)
for x in np.linspace(-.07, .07, 5): sweep(f, 'metal', line([x, .745, .33], [x, .745, .80]), .005, STEEL, 5)
for z in (.34, .56, .80): sweep(f, 'metal', line([-.075, .745, z], [.075, .745, z]), .005, STEEL, 5)
ball(f, 'cloth', (0, .93, .36), (.105, .045, .10), LEATHER, 14); ball(f, 'cloth', (0, .925, .24), (.045, .035, .15), LEATHER, 12); fender(f, .33, .52, -1.1, 1.5)
sweep(f, 'metal', line([-.035, .29, .06], [-.035, .33, .52]), .02, (.03, .03, .035), 4)
h = Node('Handle', head); ax = np.array([0, .33, -.56]) - head
for s in (-1, 1): sweep(h, 'paint', [np.array([s * .02, -.17, -.05]), np.array([s * .052, -.24, -.08]), ax + [s * .052, .12, .03], ax + [s * .052, 0, 0]], .010, GREEN)
sweep(h, 'metal', line([0, -.02, 0], [0, .17, .045]), .013, STEEL); bar = np.array([[-.29, .17, .20], [-.27, .185, .10], [-.20, .195, .03], [-.08, .18, .02], [.08, .18, .02], [.20, .195, .03], [.27, .185, .10], [.29, .17, .20]])
t = np.linspace(0, 7, 40); sweep(h, 'metal', np.column_stack([np.interp(t, range(8), bar[:, i]) for i in range(3)]), .011, STEEL, 10)
for s in (-1, 1):
    sweep(h, 'cloth', line([s * .273, .184, .10], [s * .292, .168, .215]), .017, LEATHER, 10); sweep(h, 'metal', [[s * .20, .185, .015], [s * .24, .165, .06], [s * .27, .15, .17]], .005, STEEL, 6)
    sweep(h, 'cloth', [[s * .20, .185, .015], [s * .16, .23, -.10], [s * .05, .10, -.12], [s * .02, -.10, -.05]], .0035, (.02, .02, .02), 5)
ball(h, 'brass', (.13, .205, .02), (.032, .030, .032), BRASS, 16, True); sweep(h, 'brass', line([.13, .19, .02], [.13, .206, .02]), .034, BRASS, 16); sweep(h, 'brass', [[.13, .235, .02], [.13, .240, .02]], .006, BRASS, 8); sweep(h, 'metal', [[.158, .20, .03], [.185, .205, .06]], .004, STEEL, 5)
c = np.array([0, .09, -.145]); sweep(h, 'paint', c + np.array([[0, 0, z] for z in (.066, .059, .038, .006, -.036)]), [.004, .027, .045, .056, .058], CREAM, 16); sweep(h, 'brass', line(c + [0, 0, -.034], c + [0, 0, -.050]), .061, BRASS, 16)          # the headlamp: a cream egg with a brass rim
sweep(h, 'paint', c + np.array([[0, .040, .046], [0, .058, .012], [0, .062, -.034]]), .007, STRIPES[1], 6); ball(h, 'glow', c + [0, 0, -.05], (.045, .045, .012), (.9, .72, .42), 12)
B = np.array([0, .06, -.33]); W, L, D = .17, .13, .20                                         # wicker basket
rim = lambda y, k: np.array([[W * k * np.sign(np.cos(t)) * abs(np.cos(t)) ** .5, y, L * k * np.sign(np.sin(t)) * abs(np.sin(t)) ** .5] for t in np.linspace(.02, 2 * np.pi + .02, 40, endpoint=False)]) + B
for i, y in enumerate(np.linspace(-.09, .11, 13)): sweep(h, 'cloth', rim(y, .78 + .22 * i / 12) + rng.normal(0, .0012, (40, 3)), .0075 if i < 12 else .013, np.array(CANE) * (.75 + .5 * rng.random()), 5, True)
for i in range(0, 40, 2): sweep(h, 'cloth', line(rim(-.09, .78)[i], rim(.11, 1.0)[i]), .005, np.array(CANE) * .7, 4)
b = rim(-.088, .78); h.tris('cloth', np.array([[b[i], b.mean(0), b[(i + 1) % 40]] for i in range(40)]), np.array(CANE) * .5); h.tris('cloth', np.array([[b[(i + 1) % 40], b.mean(0), b[i]] for i in range(40)]), np.array(CANE) * .4)
sweep(h, 'metal', line([-.05, .16, .02], [-.08, .14, -.21]), .005, STEEL, 5); sweep(h, 'metal', line([.05, .16, .02], [.08, .14, -.21]), .005, STEEL, 5)
fender(h, ax[1], ax[2], -1.9, .55)
p = Node('Pedals', bb); sweep(p, 'metal', line([-.07, 0, 0], [.07, 0, 0]), .014, STEEL); sweep(p, 'metal', circle(.085, -.035, 28), .007, STEEL, 5, True)
for s in (-1, 1): sweep(p, 'metal', line([s * .065, 0, 0], [s * .075, s * .16, 0]), .009, STEEL, 6); sweep(p, 'cloth', line([s * .085, s * .16, -.0], [s * .165, s * .16, 0]), .018, RUBBER, 6)
print('bicycle', save('art/models/bike.glb', [f, h, wheel('FrontWheel', ax, 'Handle'), wheel('BackWheel', hub, None), p]), 'triangles')
