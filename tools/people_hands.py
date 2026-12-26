"""Your own hands, what they hold, and scenes/hands.tscn with one node and one stroke for each kind of work. Run from the project root:
   people_hands.py              everything
   people_hands.py fist broom   only these models
   people_hands.py scene        only the scene
A hand is made hanging down, the wrist at 0: fingers to -y, the palm looks to +z, the thumb is at -x (a right hand; the left one is its mirror).
A tool has its middle of the fist at 0, its far end to +y, and what it hits lies to -z. In the scene the camera is at 0 and looks to -z."""
import sys, people_kit as kit
from people_kit import *

kit.OUT, kit.PAINT = 'art/models/hands/', 'hands'
BACK, PALM, JOINT, NAIL, WOOL, CREAM = '#a9704c', '#c79270', '#925c3e', '#dba98f', '#a3262c', '#f0d9a8'
unit = lambda v: v / np.linalg.norm(v)
#          knuckle                 lengths              radii                             spread
FINGERS = (((-.0285, -.084, -.001), (.040, .024, .020), (.0098, .0090, .0082, .0068), -4), ((-.0095, -.088, -.004), (.043, .027, .021), (.0100, .0092, .0083, .0069), -1),
           ((.0098, -.085, -.003), (.040, .025, .020), (.0096, .0088, .0080, .0067), 2), ((.0272, -.077, .001), (.032, .019, .019), (.0086, .0079, .0072, .0060), 6))
ROOT = A(-.013, -.018, .005)                                     # of the thumb
#           how far each joint of the four fingers is bent       thumb: middle joint, last joint, tip     wrist        what the scene holds on to    spread
POSES = dict(fist=(((66, 80, 46), (72, 82, 46), (76, 84, 46), (80, 82, 44)), ((-.037, -.047, .022), (-.034, -.057, .048), (-.013, -.072, .060)), (-14, 0, -20), (0, -.070, .0265), .4),
             flat=(((8, 12, 7), (6, 10, 6), (8, 12, 7), (12, 14, 8)), ((-.041, -.047, .010), (-.058, -.074, .013), (-.064, -.099, .012)), (-20, 0, 0), (0, -.085, .012), 1.1),
             open=(((20, 26, 14), (22, 28, 14), (24, 30, 14), (28, 32, 14)), ((-.040, -.045, .018), (-.052, -.070, .029), (-.053, -.095, .034)), (-8, 0, 0), (0, -.088, .016), .5),
             hold=(((22, 30, 16), (24, 32, 16), (27, 34, 18), (32, 36, 18)), ((-.040, -.043, .026), (-.052, -.063, .045), (-.055, -.085, .058)), (-12, 0, 0), (0, -.092, .020), 1.2),
             grasp=(((28, 46, 34), (30, 46, 34), (32, 47, 34), (34, 48, 34)), ((-.036, -.044, .022), (-.040, -.040, .050), (-.030, -.051, .076)), (0, 0, 0), (0, -.085, .047), .7),
             pinch=(((30, 58, 34), (16, 26, 14), (9, 22, 12), (3, 18, 10)), ((-.038, -.044, .029), (-.041, -.070, .052), (-.029, -.094, .069)), (-12, 0, 0), (-.029, -.106, .070), 1.3))
GRIP = 16                                                        # degrees the handle lies askew in the fist

def bent(base, long, joints, side):
    p, a, out = A(*base), 0., [A(*base)]; s = np.radians(side)
    for l, j in zip(long, joints): a += np.radians(j); p = p + l * A(np.sin(s) * np.cos(a), -np.cos(s) * np.cos(a), np.sin(a)); out.append(p)
    return out
def nail(tip, along, out, r):
    """A thin shell on the last joint; along: where the finger points, out: away from the palm."""
    c = tip + out * r * .58 + along * r * .12; M = np.stack([np.cross(along, out), along, out], 1).astype(np.float32); R = A(r * .72, r * 1.02, r * .52)
    def d(p):
        q = (p - c) @ M; k = np.linalg.norm(q / R, axis=1); return k * (k - 1) / np.maximum(np.linalg.norm(q / R ** 2, axis=1), 1e-6)
    return d

def hand(name):
    joints, thumb, wrist, grip, wide = POSES[name]; M = turn(*wrist).astype(np.float32); W = lambda v: M @ A(*v); wr = lambda f: lambda p: f(p @ M)
    b = Body(name, ((-.13, -.24, -.12), (.13, .34, .16))); b.bone('hand', None, (0, 0, 0)); b.bone('arm', 'hand', (0, 0, 0)); b.bone('fingers', 'hand', W((0, -.084, 0))); b.bone('thumb', 'hand', W(ROOT))
    bones, long = [], []                                         # (from, to, palm side, joint?)
    for (base, l, r, side), j in zip(FINGERS, joints):
        p = bent(base, l, j, side * wide); long.append(blend(.0035, *[cone(p[i], p[i + 1], r[i], r[i + 1]) for i in range(3)])); a = 0.
        for i in range(3): a += np.radians(j[i]); s = np.radians(side * wide); bones.append((p[i], p[i + 1], A(-np.sin(s) * np.sin(a), np.cos(s) * np.sin(a), np.cos(a)), r[i]))
        n = bones[-1][2]; b.add(wr(nail(p[3], unit(p[3] - p[2]), -n, r[3])), NAIL, 22, SKIN, 'fingers', cell=.0011, shadow=False)
    t = [ROOT] + [A(*x) for x in thumb]; tr = (.0135, .0112, .0098, .0076); fold = np.cross(t[2] - t[1], t[3] - t[2]); fold = unit(fold) if np.linalg.norm(fold) > 1e-5 else A(0, 0, 1)
    pad = unit(A(.55, 0, .85) - unit(t[3] - t[2]) * (A(.55, 0, .85) @ unit(t[3] - t[2]))) if name != 'fist' else unit(np.cross(unit(t[3] - t[2]), A(0, -.75, -.65)))          # the side of the thumb that touches
    long.append(blend(.006, *[cone(t[i], t[i + 1], tr[i], tr[i + 1]) for i in range(3)])); bones += [(t[i], t[i + 1], pad, tr[i]) for i in range(3)]
    b.add(wr(nail(t[3], unit(t[3] - t[2]), -pad, tr[3])), NAIL, 26, SKIN, 'thumb', cell=.0012, shadow=False)
    palm = blend(.020, *[cone((k[0] * .5, -.012, .0), (k[0], k[1] + .004, k[2] + .001), .0125, .0112) for k, *_ in FINGERS])
    palm = blend(.012, palm, ball((-.020, -.042, .0095), (.0135, .028, .0115), (0, 0, -18)), ball((.0225, -.046, .0075), (.011, .029, .010), (0, 0, 6)))
    if name == 'fist': palm = blend(.006, palm, *[ball((k[0], k[1] + .002, k[2] - .0045), r_[0] * .98) for k, _, r_, _ in FINGERS])
    skin = blend(.0075, palm, long[4]); skin = blend(.0075, skin, lambda p: np.min([f(p) for f in long[:4]], 0))
    arm = cone((0, .10, 0), (0, -.004, 0), .0225, .0186, (1.18, 1, .88)); all_ = blend(.016, wr(skin), arm)
    def tone(v):
        """Lighter inside, a little darker where it bends."""
        q = v @ M; d = np.stack([np.linalg.norm(q - (a + np.clip(((q - a) @ (e - a)) / ((e - a) @ (e - a)), 0, 1)[:, None] * (e - a)), axis=1) - r for a, e, _, r in bones], 1); i = d.argmin(1); near = d.min(1) < .003
        a = np.array([x[0] for x in bones])[i]; e = np.array([x[1] for x in bones])[i]; n = np.array([x[2] for x in bones])[i]; r = np.array([x[3] for x in bones])[i]; h = np.clip(np.einsum('ij,ij->i', q - a, e - a) / np.einsum('ij,ij->i', e - a, e - a), 0, 1)[:, None]
        side = np.where(near, np.einsum('ij,ij->i', q - a - h * (e - a), n) / r, q[:, 2] / .011); inner = np.clip(side * .9 + .15, 0, 1)[:, None] * np.clip((.012 - v[:, 1]) / .03, 0, 1)[:, None]
        knuckle = (np.exp(-(np.linalg.norm(q - a, axis=1) / .0085) ** 2) * near * (side < 0) * .75)[:, None]
        return (lin(BACK) * (1 - inner) + lin(PALM) * inner) * (1 - knuckle) + lin(JOINT) * knuckle
    b.flesh = [(0, wr(palm)), (2, wr(lambda p: np.min([f(p) for f in long[:4]], 0) + .002)), (3, wr(lambda p: long[4](p) + .002))]
    b.add(all_, tone, 1320, SKIN, cell=.0021, soft=.004); s = np.clip((b.parts[-1]['v'][:, 1:2] + .016) / .040, 0, 1); s = s * s * (3 - 2 * s); w = b.parts[-1]['w']; w *= 1 - s; w[:, 1:2] += s          # it bends softly at the wrist
    # a knitted sleeve with a thin woven border, and one bangle
    puff = lambda p: .0016 * np.sin(p[:, 1] * 95 + np.sin(np.arctan2(p[:, 0], -p[:, 2]) * 2.) * 1.3) * np.clip((p[:, 1] - .075) / .03, 0, 1)
    sleeve = lathe((0, 0, 0), [(.034, .0270), (.0355, .0310), (.0385, .0332), (.060, .0335), (.066, .0350), (.10, .0385), (.20, .0450), (.33, .0520)], .92)
    b.add(sleeve, WOOL, 340, KNIT, 'arm', cell=.0052, folds=puff)
    b.add(both(cut(grow(sleeve, .0026), cone((0, .0, 0), (0, .10, 0), .029), k=.001), lambda p: np.abs(p[:, 1] - .0565) - .0078, k=.0015), CREAM, 170, DHAKA, 'arm', cell=.0024, shadow=False)
    ring = lambda y, r: (lambda p, c=turn(9, 0, -13).astype(np.float32): (lambda q: np.hypot(np.hypot(q[:, 0] / 1.13, q[:, 2]) - .0232, q[:, 1]) - r)((p - A(.001, y, .002)) @ c))
    b.add(ring(.0195, .0023), '#c02a22', 120, LEATHER, 'arm', cell=.0016); b.add(blend(.0004, ring(.0168, .0011), ring(.0222, .0011)), '#e6ac3c', 170, BRASS, 'arm', cell=.0011, shadow=False)
    by = -W(grip); b.bones = [(n, q, a + by) for n, q, a in b.bones]
    for p in b.parts: p['v'] = p['v'] + by                       # patterns and soft shadow stay where they were
    b.save(reach=.016)
def facts(name): *_, wrist, grip, _ = POSES[name]; return turn(*wrist)
HANDLE = facts('fist') @ turn(z=GRIP) @ A(-1, 0, 0)              # where the far end of a tool points, seen from the fist

# ---- tools
def tool(name, *parts, reach=.03, low=-.32):
    b = Body(name, ((-.32, low, -.32), (.32, .72, .32))); b.bone('tool', None, (0, 0, 0))
    for f, color, tris, kind, o in parts: b.add(f, color, tris, kind, 'tool', **o)
    b.save(reach=reach)
WOOD = '#a5703c'; STEEL = '#6f7884'
def hammer():
    head = blend(.004, box((0, .205, .0), (.0150, .0155, .030), .004), cone((0, .205, -.026), (0, .205, -.052), .0140, .0185), cone((0, .205, -.052), (0, .205, -.058), .0185, .0165), box((0, .203, .044), (.0140, .0060, .028), .003, (7, 0, 0)))
    tool('hammer', (blend(.01, cone((0, -.066, 0), (0, .02, 0), .0142, .0120, (1, 1, 1.12)), cone((0, .02, 0), (0, .222, 0), .0112, .0098, (1, 1, 1.2))), WOOD, 150, LEATHER, dict(cell=.004)), (head, STEEL, 300, BRASS, dict(cell=.0028)))
def broom():
    """A kucho: soft grass bound to a thick handle, no stick, swept with one hand."""
    b = Body('broom', ((-.32, -.32, -.32), (.32, .72, .32))); b.bone('tool', None, (0, 0, 0)); rng = np.random.default_rng(5); add = lambda f, c, n, kind, **o: b.add(f, c, n, kind, 'tool', **o)
    add(cone((0, -.075, 0), (0, .075, 0), .0135, .0150), '#c9a45c', 110, HAIR, cell=.005); add(cone((0, -.082, 0), (0, -.060, 0), .0150, .0152), '#b8402f', 60, CLOTH, cell=.004)
    add(blend(.02, cone((0, .06, 0), (0, .20, 0), .015, .031, (1, 1, .55)), cone((0, .20, 0), (.004, .30, 0), .031, .040, (1, 1, .28))), lambda v: lin('#cfae68') * (1 - np.clip(v[:, 1:2] * 3 - .3, 0, 1)) + lin('#a67f45') * np.clip(v[:, 1:2] * 3 - .3, 0, 1), 170, HAIR, cell=.010)
    for y, c in ((.080, '#b8402f'), (.098, '#2f7a5c'), (.128, '#b8402f')): add(both(cone((0, .0, 0), (0, .16, 0), .016, .0295, (1, 1, .60)), lambda p, y=y: np.abs(p[:, 1] - y) - .0045, k=.002), c, 90, CLOTH, cell=.003, shadow=False)
    for i in range(130):          # the stems; the outer ones bend out
        a = rng.uniform(0, 2 * np.pi); u = np.sqrt(rng.uniform(.2, 1)); x, z = u * np.cos(a), u * np.sin(a); far = .47 - .07 * x * x + rng.uniform(-.045, .02)
        b.spike((x * .024, .135, z * .013), (x * .088 + .010 + rng.normal() * .006, far, z * .030 + rng.normal() * .004), rng.uniform(.0032, .0052), ('#e2c67e', '#cfa95e', '#b88c4a', '#d9b86c', '#9c7a42')[i % 5], 'tool', CLOTH)
    b.save(reach=.03)
def hoe():
    """A kodalo: a broad blade across a short handle, pulled towards you."""
    blade = both(box((0, .375, -.085), (.058, .0045, .098), .003, (-14, 0, 0)), lambda p: np.abs(p[:, 0]) - (.045 - .10 * np.minimum(p[:, 2] + .02, 0)), k=.004)
    tool('hoe', (cone((0, -.25, 0), (0, .405, 0), .0132, .0142), WOOD, 170, LEATHER, dict(cell=.0055)), (blend(.012, blade, cone((0, .362, .0), (0, .400, .0), .0215)), STEEL, 330, BRASS, dict(cell=.005, edge=lambda p: -p[:, 2] - .155 + .006 * np.sin(p[:, 0] * 90), color2='#c9ced2')))
def can():
    """The old copper can from the field: you hold it by the bow over its top."""
    hull = lathe((0, .015, 0), [(-.095, .062), (-.090, .068), (.0, .066), (.012, .060), (.022, .030)], 1.); up = lambda f: lambda p: f(np.column_stack([p[:, 0], p[:, 2] + .135, -p[:, 1]]))          # drawn upright, y up: the spout is then to -z
    bow = path([(0, .012, .058), (0, .095, .060), (0, .128, .030), (0, .1345, .0), (0, .128, -.032), (0, .070, -.058), (0, .020, -.052)], [.0085, .0085, .0098, .0100, .0095, .0085, .0080], k=.012)
    spout = path([(0, -.050, -.058), (0, -.020, -.115), (0, .055, -.185)], [.0135, .0110, .0092], k=.01); rose = cone((0, .052, -.181), (0, .074, -.201), .0110, .0340)
    dots = cone((0, .0760, -.2025), (0, .0775, -.2040), .0300)
    tool('can', (up(blend(.008, hull, bow, spout)), '#c27a48', 620, LEATHER, dict(cell=.0052)), (up(blend(.002, rose, lathe((0, .015, 0), [(-.097, .069), (-.090, .0705), (-.083, .069)]))), '#96552f', 190, LEATHER, dict(cell=.0048)), (up(dots), '#3a2018', 40, CLOTH, dict(cell=.003, shadow=False)))
def brush():
    """A broad brush for lime wash."""
    hair = both(box((0, .128, 0), (.041, .036, .0125), .004), lambda p: np.abs(p[:, 2]) - .0135 + .05 * np.maximum(p[:, 1] - .12, 0), k=.004)
    tool('brush', (blend(.02, cone((0, -.075, 0), (0, .045, 0), .0125, .0105), box((0, .062, 0), (.034, .012, .009), .006)), WOOD, 210, LEATHER, dict(cell=.004)), (box((0, .086, 0), (.0425, .0125, .0125), .003), '#8d939c', 70, BRASS, dict(cell=.004)),
         (hair, '#7a5a3c', 320, HAIR, dict(cell=.0034, folds=lambda p: .0010 * np.sin(p[:, 0] * 900) * np.clip((p[:, 1] - .10) * 40, 0, 1), edge=lambda p: p[:, 1] - .132 + .004 * np.sin(p[:, 0] * 130), color2='#f2ead8')))
def mud():
    """What sticks to the flat hand. Its middle is the middle of the palm."""
    f = blend(.018, ball((.002, -.012, .007), (.052, .054, .0090)), ball((.044, .024, .008), (.022, .030, .009)), ball((-.044, -.040, .009), (.026, .022, .009)), ball((.026, -.076, .010), (.022, .026, .008)), ball((-.030, .040, .009), (.024, .018, .008)), ball((.054, -.036, .008), (.014, .018, .007)))
    tool('mud', (f, lambda v: lin('#6f4430') * (1 + .35 * np.sin(v[:, :1] * 210 + 3 * np.sin(v[:, 1:2] * 80))), 420, LEATHER, dict(cell=.0042, folds=lambda p: .0018 * np.sin(p[:, 0] * 170 + 2.4 * np.sin(p[:, 1] * 90)))), reach=.012)
def grain():
    """A handful of maize in the open hand."""
    rng = np.random.default_rng(3); heap = lambda x, y: .0135 * np.maximum(1 - (x / .031) ** 2 - (y / .036) ** 2, 0)
    corns = [(x, y, heap(x, y) + .001) for x, y in (rng.normal(size=(150, 2)) * (.017, .02)) if (x / .031) ** 2 + (y / .036) ** 2 < 1][:44]
    tool('grain', (ball((0, 0, -.004), (.031, .036, .0155)), '#c8862c', 90, CLOTH, dict(cell=.004)), *[(ball(c, (.0042, .0052, .0032), tuple(rng.uniform(-60, 60, 3))), ('#f0b63c', '#e8a02c', '#f5cb62')[i % 3], 14, SKIN, dict(cell=.0022, shadow=False)) for i, c in enumerate(corns)], reach=.01)
def seed():
    """Three seeds between thumb and first finger."""
    tool('seed', *[(ball(c, (.0064, .0078, .0056), (0, 0, 30 * i)), '#e6c27a', 24, SKIN, dict(cell=.002)) for i, c in enumerate(((0, -.006, .004), (.006, -.002, .008), (-.004, .001, .010)))])
def sprig():
    """What you picked: a few fresh leaves on their stem."""
    leaf = lambda x, y, z, turn_: (ball((x, y, z), (.021, .042, .0044), turn_), lambda v: lin('#4f9a3c') + (lin('#9ccc5a') - lin('#4f9a3c')) * np.clip((v[:, 1:2] + .02) * 12, 0, 1), 60, CLOTH, dict(cell=.0042))
    tool('sprig', leaf(-.028, -.052, .004, (10, 20, -38)), leaf(.024, -.058, .010, (-15, -10, 30)), leaf(-.002, -.078, .000, (20, 0, -4)), (path([(0, .022, .002), (0, -.012, .004), (0, -.050, .002)], [.0032, .0034, .0024]), '#6fae48', 60, CLOTH, dict(cell=.003)))
def log():
    """Firewood, a log as it lies beside the porch. It lies along x, a hand under each half."""
    end = lambda p: np.abs(p[:, 0]) - .205; ring = lambda v: .80 + .20 * np.sin(np.hypot(v[:, 1:2], v[:, 2:3]) * 900)
    bark = lambda v: np.where(end(v)[:, None] > -.0025, lin('#d2a76c') * ring(v), lin('#7a5636') * (.82 + .30 * np.sin(v[:, :1] * 31 + 5 * np.arctan2(v[:, 1:2], v[:, 2:3]))))
    wood = blend(.012, path([(-.23, .003, 0), (-.07, -.002, .002), (.08, .003, -.002), (.23, -.002, 0)], [.0370, .0350, .0365, .0340], k=.02), cone((.045, .012, -.008), (.062, .052, -.022), .0130, .0095))
    tool('log', (both(wood, end, k=.003), bark, 760, LEATHER, dict(cell=.005, folds=lambda p: .0016 * np.sin(np.arctan2(p[:, 1], p[:, 2]) * 11 + 1.5 * np.sin(p[:, 0] * 34)) * (end(p) < -.004))))
HOLD = .098                                                      # half the way between two fists that hold one thing
def cloth():
    """A dust sheet, gathered in two fists at (+-HOLD, 0, 0); it hangs down from them."""
    def way(p):
        """Folds run out from the nearer fist."""
        x = np.abs(p[:, 0]) - HOLD; y = np.maximum(.045 - p[:, 1], .012); far = np.clip(-p[:, 1] / .30, 0, 1); mid = np.clip(1 - np.abs(p[:, 0]) / .025, 0, 1)
        return (.0045 + .014 * far) * (np.sin(np.arctan2(x, y) * 11 + np.sign(p[:, 0]) * .8 + 4 * p[:, 1]) * (1 - mid) + mid * .4)
    def sheet(p):
        x = np.abs(p[:, 0]); top = np.where(x < HOLD, .017 - .046 * (1 - (x / HOLD) ** 2), .017 - (x - HOLD) * 1.3)
        return np.maximum(np.abs(p[:, 2] - way(p)) * .7 - .0034, np.maximum(p[:, 1] - top, np.maximum(-.52 - p[:, 1], x - .135 + .10 * p[:, 1])) * .7)
    def bunch(s):
        f = cone((s * (HOLD + .05), -.034, .004), (s * (HOLD - .052), .010, -.002), .0100, .0135); return lambda p: f(p) - .0032 * np.sin(np.arctan2(p[:, 2], p[:, 1] - .01) * 5 + p[:, 0] * 30)
    tool('cloth', (blend(.02, sheet, bunch(-1), bunch(1)), '#efe8da', 1360, CLOTH, dict(cell=.0055)), low=-.56)
def vine():
    """A bunch of creeper, torn off: stems through both fists, their ends hang down between and beside them."""
    b = Body('vine', ((-.32, -.42, -.32), (.32, .32, .32))); b.bone('tool', None, (0, 0, 0)); rng = np.random.default_rng(8); o = lambda k: A(*(rng.normal(size=3) * k)); ways = []
    for i in range(3): ways.append([A(-.20, -.10, .01) + o(.02), A(-HOLD, 0, 0) + o(.003), A(0, .030, -.012) + o(.010), A(HOLD, 0, 0) + o(.003), A(.20, -.10, .01) + o(.02)])
    for i in range(6): g = (-1) ** i * HOLD; ways.append([A(g, 0, 0) + o(.003), A(g * .55, .012, -.012) + o(.008), A(g * .28, -.07, -.03) + o(.016), A(g * .30, -.15 - .022 * i, -.03) + o(.022)])
    for i, w in enumerate(ways): b.add(path(w, np.linspace(.0046, .0036, len(w)) if i > 2 else [.0036, .0044, .0042, .0044, .0036]), ('#6b7a3a', '#84602f')[i % 2], 56, LEATHER, 'tool', cell=.0042, shadow=False)
    for i in range(34):
        w = ways[i % 9]; j = 1 + i // 9 % (len(w) - 2) if i % 9 > 2 else (0, 1, 2, 3)[i // 9]; t = rng.uniform(.15, .95); big = rng.uniform(.85, 1.3)
        c = w[j] * (1 - t) + w[j + 1] * t + o(.012); c = c * A(.45, 1, 1) if abs(abs(c[0]) - HOLD) < .035 else c
        b.add(ball(c, (.018 * big, .027 * big, .0052), tuple(rng.uniform(-55, 55, 3))), lambda v, k=lin(('#3f7d35', '#5b9a3e', '#76a848', '#a58a3a')[i % 7 % 4]), y=c[1]: k * (.85 + np.clip((v[:, 1:2] - y) * 14, -.25, .35)), 28, CLOTH, 'tool', cell=.0052, shadow=False)
    b.fields.append(ball((0, 0, 0), (.01, .01, .01))); b.save(reach=.01)
TOOLS = dict(log=log, cloth=cloth, vine=vine, seed=seed, sprig=sprig, hammer=hammer, broom=broom, hoe=hoe, can=can, brush=brush, mud=mud, grain=grain)

# ---- the scene: where each hand is during its stroke, seen from the camera
MIRROR = np.diag([-1., 1, 1]); ELBOW = A(.30, -.52, .06); UNDER = A(0, .93, .36); OUT, SIDE = A(.46, -.40, .0), A(.56, -.10, -.02)          # held out, it hides less
def frame(a, b): a = unit(A(*a)); b = A(*b); b = unit(b - a * (a @ b)); return np.stack([a, b, np.cross(a, b)], 1)
def align(a, to_a, b, to_b): return frame(to_a, to_b) @ frame(a, b).T          # turns a exactly to to_a, and b as near to to_b as it can
def holds(g, far): return align(HANDLE, far, (0, 1, 0), ELBOW - g)          # a fist round a handle whose far end points there, the arm coming from your elbow
def lies(pose, g, palm): return align(facts(pose) @ A(0, 0, 1), palm, (0, 1, 0), ELBOW - g)          # a hand whose palm looks there
def points(g, to): return align(unit(facts('pinch') @ A(-.018, -.100, .062)), to, facts('pinch') @ A(-1, 0, 0), (-.10, .55, .80))          # you look at it from the side of the thumb: thumb and finger make a ring
def over(R, **deg): return turn(**deg) @ R
TOOL = lambda far, hits: align((0, 1, 0), far, (0, 0, -1), hits)
flip = lambda v: A(-v[0], v[1], v[2])
def carried(tool_, pose, k, far, R):
    """One thing in both hands: k says where it is, the right hand stays at far on it, turned by R; the left one is opposite."""
    k = [(t, e, c, turn(*deg)) for t, e, c, deg in k]
    return k[-1][0], dict(Tool=[tool_], Right=[pose], Left=[pose]), dict(Tool=k, Right=[(t, e, c + M @ far, M @ R) for t, e, c, M in k], Left=[(t, e, flip(c + M @ flip(far)), MIRROR @ M @ MIRROR @ R) for t, e, c, M in k])

def stroke(kind):
    """-> length, what hangs in which node, and for each node its places: (time, how it eases into the next one, place, turn). A left hand is written as if it were a right one."""
    if kind == 'hammer':
        k = [(0, 2.2, A(.165, -.095, -.40), A(-.12, .93, -.34)), (.13, .35, A(.120, -.150, -.44), A(-.66, .26, -.70)), (.24, -1.6, A(.130, -.130, -.43), A(-.55, .52, -.65)), (.50, 1, A(.165, -.095, -.40), A(-.12, .93, -.34))]
        return .5, dict(Tool=['hammer'], Right=['fist']), dict(Tool=[(t, e, g, TOOL(h, (-.55, -.75, -.35))) for t, e, g, h in k], Right=[(t, e, g, holds(g, h)) for t, e, g, h in k])
    if kind == 'sweep':
        k = [(0, -1.7, A(.235, -.060, -.42), A(.06, -.60, -.80)), (.38, -1.7, A(.110, -.075, -.44), A(-.66, -.46, -.60)), (.58, -1.5, A(.170, -.045, -.42), A(-.36, -.42, -.84)), (.80, 1, A(.235, -.060, -.42), A(.06, -.60, -.80))]
        return .8, dict(Tool=['broom'], Right=['fist']), dict(Tool=[(t, e, g, TOOL(h, (.10, -.25, -1))) for t, e, g, h in k], Right=[(t, e, g, holds(g, h)) for t, e, g, h in k])
    if kind == 'hoe':
        k = [(0, 2., A(.020, -.070, -.47), A(-.34, .78, -.53)), (.17, .5, A(-.020, -.120, -.52), A(-.52, -.02, -.84)), (.36, -1.6, A(.030, -.135, -.44), A(-.52, -.06, -.84)), (.65, 1, A(.020, -.070, -.47), A(-.34, .78, -.53))]
        back = [(t, e, g - unit(h) * .175, h) for t, e, g, h in k]
        return .65, dict(Tool=['hoe'], Right=['fist'], Left=['fist']), dict(Tool=[(t, e, g, TOOL(h, (0, -.9, -.45))) for t, e, g, h in k], Right=[(t, e, g, holds(g, h)) for t, e, g, h in back], Left=[(t, e, flip(g), holds(flip(g), flip(h))) for t, e, g, h in k])
    if kind == 'water':
        k = [(0, -1.8, A(.150, .000, -.45), A(-.70, .10, -.70)), (.22, 1, A(.135, .035, -.46), A(-.68, -.40, -.61)), (.62, -1.8, A(.095, .035, -.46), A(-.72, -.44, -.54)), (.90, 1, A(.150, .000, -.45), A(-.70, .10, -.70))]
        return .9, dict(Tool=['can'], Right=['fist']), dict(Tool=[(t, e, g, TOOL(h, (0, -1, 0))) for t, e, g, h in k], Right=[(t, e, g, holds(g, h)) for t, e, g, h in k])
    if kind == 'paint':
        k = [(0, -1.7, A(.125, -.170, -.36), A(-.22, .62, -.75)), (.34, -1.7, A(.110, -.020, -.40), A(-.20, .86, -.47)), (.70, 1, A(.125, -.170, -.36), A(-.22, .62, -.75))]
        return .7, dict(Tool=['brush'], Right=['fist']), dict(Tool=[(t, e, g, TOOL(h, (0, .2, -1))) for t, e, g, h in k], Right=[(t, e, g, holds(g, h)) for t, e, g, h in k])
    if kind == 'pull':
        k = [(0, -1.4, A(.085, -.090, -.47), A(-.92, .34, -.16)), (.16, -2., A(.080, -.085, -.49), A(-.92, .34, -.16)), (.42, -1.5, A(.118, -.175, -.30), A(-.88, .30, -.38)), (.70, 1, A(.085, -.090, -.47), A(-.92, .34, -.16))]
        R = [(t, e, g, holds(g, h)) for t, e, g, h in k]
        return .7, dict(Right=['fist'], Left=['fist']), dict(Right=R, Left=R)
    if kind in ('log', 'stack'):          # up from the ground into your arms; forward and down out of them
        k = [(0, -1.4, A(0, -.52, -.50), (0, 10, -9)), (.34, -1.6, A(0, -.125, -.42), (0, 13, 5)), (.55, 1, A(0, -.150, -.40), (0, 13, 3))] if kind == 'log' else \
            [(0, -1.6, A(0, -.150, -.40), (0, 13, 3)), (.12, -1.6, A(0, -.130, -.38), (0, 12, 2)), (.40, 1.6, A(0, -.250, -.60), (0, 6, -3)), (.62, 1, A(0, -.70, -.64), (0, -2, -6))]
        return carried('log', 'grasp', k, A(.105, 0, 0), align((1, 0, 0), (-1, 0, 0), (0, 0, 1), UNDER))
    if kind in ('cloth', 'vine'):
        k = [(0, -1.4, A(0, -.080, -.46), (12, 0, 0)), (.14, -2., A(0, -.070, -.48), (18, 0, 0)), (.42, -1.5, A(0, -.150, -.34), (0, 0, 0)), (.60, 1, A(0, -.165, -.33), (5, 0, 0))]
        return carried(kind, 'fist', k, A(HOLD, 0, 0), holds(A(HOLD, -.080, -.46), A(-.92, .34, -.16)))
    if kind == 'put':
        k = [(0, -1.6, A(.105, -.110, -.38), A(-.90, .42, .05)), (.24, .7, A(.092, -.165, -.47), A(-.92, .36, -.10)), (.34, 1.4, A(.150, -.175, -.45), A(-.96, .20, -.15)), (.52, 1, A(.190, -.560, -.38), A(-.96, .20, -.15))]          # and away at once: you want to see what you put there
        R = [(t, e, g, lies('hold', g, n)) for t, e, g, n in k]
        return .52, dict(Right=['hold'], Left=['hold']), dict(Right=R, Left=R)
    if kind == 'smear':
        k = [(0, -1.6, A(.170, -.050, -.40), -14), (.30, -1.6, A(-.060, -.030, -.42), 26), (.60, 1, A(.170, -.050, -.40), -14)]
        return .6, dict(Right=['flat', 'mud']), dict(Right=[(t, e, g, over(lies('flat', g, (0, .06, -1)), z=z)) for t, e, g, z in k])
    if kind == 'stroke':
        k = [(0, -1.4, A(.095, -.110, -.35), A(.10, -.92, -.40)), (.18, -1.6, A(.085, -.140, -.37), A(.06, -.97, -.20)), (.56, -1.4, A(.035, -.150, -.49), A(.02, -.95, -.30)), (.85, 1, A(.095, -.110, -.35), A(.10, -.92, -.40))]
        return .85, dict(Right=['flat']), dict(Right=[(t, e, g, lies('flat', g, n)) for t, e, g, n in k])
    if kind == 'feed':
        k = [(0, -1.5, A(.120, -.150, -.35), A(-.10, 1, .30)), (.24, -1.3, A(.065, -.115, -.45), A(-.16, .88, .45)), (.55, -1.6, A(.060, -.110, -.46), A(-.16, .90, .38)), (.72, -1.5, A(.050, -.110, -.47), A(-.22, .86, -.46)), (1.0, 1, A(.120, -.150, -.35), A(-.10, 1, .30))]
        return 1.0, dict(Right=['open', 'grain']), dict(Right=[(t, e, g, lies('open', g, n)) for t, e, g, n in k])
    if kind == 'plant':
        k = [(0, 1.8, A(.030, -.070, -.36), A(-.66, -.66, -.36)), (.20, .6, A(.000, -.125, -.42), A(-.58, -.76, -.30)), (.38, -1.6, A(.002, -.115, -.41), A(-.58, -.76, -.30)), (.65, 1, A(.030, -.070, -.36), A(-.66, -.66, -.36))]
        return .65, dict(Right=['pinch', 'seed']), dict(Right=[(t, e, g, points(g, h)) for t, e, g, h in k])
    if kind == 'pick':
        k = [(0, -1.6, A(.040, -.095, -.37), A(-.70, -.56, -.44)), (.20, -1.5, A(-.005, -.090, -.44), A(-.66, -.62, -.42)), (.32, -1.8, A(-.005, -.090, -.44), A(-.66, -.62, -.42)), (.55, -1.4, A(.050, -.060, -.34), A(-.78, -.44, -.44)), (.75, 1, A(.040, -.095, -.37), A(-.70, -.56, -.44))]
        return .75, dict(Right=['pinch', 'sprig']), dict(Right=[(t, e, g, points(g, h)) for t, e, g, h in k])
def wrist(pose, g, R, elbow):
    """How the arm turns in the wrist, so that it comes from the elbow; as far as a wrist can."""
    to = unit(R.T @ (elbow - (g - R @ facts(pose) @ A(*POSES[pose][3])))); a = min(np.arccos(np.clip(to[1], -1, 1)), np.radians(62)); x = np.cross(A(0, 1, 0), to); return (*(unit(x) * np.sin(a / 2) if np.linalg.norm(x) > 1e-6 else A(0, 0, 0)), np.cos(a / 2))
KINDS = 'hammer smear put pull sweep hoe water plant pick feed stroke paint log stack cloth vine'.split()
OPENS = dict(pick=((0, 17), (.18, 20), (.30, 0), (.55, 0), (.75, 17)), plant=((0, 0), (.20, 0), (.34, 12), (.65, 0)), pull=((0, 22), (.13, 22), (.22, 0), (.44, 0), (.70, 22)))          # when the fingers open, and how far

def quat(R):
    w = np.sqrt(np.maximum(0, 1 + R[0, 0] + R[1, 1] + R[2, 2])) / 2; v = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]]) / (4 * w) if w > .05 else None
    if v is not None: return np.array([*v, w])
    i = int(np.argmax(np.diag(R))); j, k = (i + 1) % 3, (i + 2) % 3; q = np.zeros(4); q[i] = np.sqrt(max(0, 1 + R[i, i] - R[j, j] - R[k, k])) / 2; q[j] = (R[j, i] + R[i, j]) / (4 * q[i]); q[k] = (R[k, i] + R[i, k]) / (4 * q[i]); q[3] = (R[k, j] - R[j, k]) / (4 * q[i]); return q
num = lambda *v: ', '.join(('%.4f' % x).rstrip('0').rstrip('.') if abs(x) > 5e-5 else '0' for x in v)
def scene():
    ext, subs, nodes, lib = {}, [], [], []; model = lambda n: 'ExtResource("%s")' % ext.setdefault(n, n)
    for kind in KINDS:
        long, holds_, ways = stroke(kind); K = kind.capitalize(); tracks = []; nodes.append(f'[node name="{K}" type="Node3D" parent="."]\nvisible = false')
        track = lambda typ, path, body, interp=1: tracks.append(f'tracks/{len(tracks)}/type = "{typ}"\ntracks/{len(tracks)}/imported = false\ntracks/{len(tracks)}/enabled = true\ntracks/{len(tracks)}/path = NodePath("{path}")\ntracks/{len(tracks)}/interp = {interp}\ntracks/{len(tracks)}/loop_wrap = true\ntracks/{len(tracks)}/keys = {body}')
        for part, models in holds_.items():
            way = ways[part]; mine = way; way = [(t, e, flip(g), MIRROR @ R @ MIRROR) for t, e, g, R in way] if part == 'Left' else way; g, R = way[0][2:]; nodes.append(f'[node name="{part}" type="Node3D" parent="{K}"]\ntransform = Transform3D({num(*R.ravel(), *g)})')
            for m in models:
                M = facts(models[0]) @ (turn(x=-40) @ turn(y=80) if m == 'sprig' else np.eye(3)) if m in ('mud', 'grain', 'seed', 'sprig') else MIRROR if part == 'Left' else None
                nodes.append(f'[node name="{"Hand" if m in POSES else m.capitalize()}" parent="{K}/{part}" instance={model(m)}]' + (f'\ntransform = Transform3D({num(*M.ravel(), 0, 0, 0)})' if M is not None else ''))
            track('position_3d', f'{K}/{part}', 'PackedFloat32Array(%s)' % num(*[x for t, e, g, R in way for x in (t, e, *g)])); q = [quat(R) for *_, R in way]
            for i in range(1, len(q)): q[i] = q[i] * np.sign(q[i] @ q[i - 1] or 1)
            track('rotation_3d', f'{K}/{part}', 'PackedFloat32Array(%s)' % num(*[x for (t, e, *_), r in zip(way, q) for x in (t, e, *r)]))
            if part != 'Tool': track('rotation_3d', f'{K}/{part}/Hand/Skeleton3D:arm', 'PackedFloat32Array(%s)' % num(*[x for t, e, g, R in mine for x in (t, e, *wrist(models[0], g, R, dict(plant=OUT, pick=OUT, water=SIDE).get(kind, ELBOW)))]))
            if kind in OPENS and part != 'Tool':
                W = facts(models[0])
                for bone, way_ in (('fingers', 1), ('thumb', -.8)): track('rotation_3d', f'{K}/{part}/Hand/Skeleton3D:{bone}', 'PackedFloat32Array(%s)' % num(*[x for t, deg in OPENS[kind] for x in (t, -1.6, *quat(W @ turn(x=deg * way_) @ W.T))]))
        if kind == 'smear': track('scale_3d', f'{K}/Right/Mud', 'PackedFloat32Array(%s)' % num(*[x for t, *s in MUD for x in (t, 1, *s)]))
        if kind in SHOWS: what, times, seen = SHOWS[kind]; track('value', f'{K}/Right/{what}:visible', '{\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"update": 1,\n"values": [%s]\n}' % (num(*times), num(*[1] * len(times)), ', '.join(seen)))
        if kind in DROPS: at, color, size, on, off = DROPS[kind]; path = f'{K}/{"Tool" if "Tool" in holds_ else "Right"}'; nodes.append(f'[node name="Drops" type="CPUParticles3D" parent="{path}"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {num(*at)})\n' + FALLS % (size, color)); track('value', f'{path}/Drops:emitting', '{\n"times": PackedFloat32Array(0, %s, %s),\n"transitions": PackedFloat32Array(1, 1, 1),\n"update": 1,\n"values": [false, true, false]\n}' % (on, off))
        subs.append(f'[sub_resource type="Animation" id="{kind}"]\nresource_name = "{kind}"\nlength = {long}\n' + ('loop_mode = 1\n' if kind == 'sweep' else '') + '\n'.join(tracks)); lib.append(f'&"{kind}": SubResource("{kind}")')
    head = '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://scripts/hands.gd" id="code"]\n' + '\n'.join(f'[ext_resource type="PackedScene" path="res://{kit.OUT}{n}.glb" id="{n}"]' for n in ext)
    paint = '[sub_resource type="StandardMaterial3D" id="drop_paint"]\nvertex_color_use_as_albedo = true\nroughness = 0.6\n\n[sub_resource type="BoxMesh" id="drop"]\nmaterial = SubResource("drop_paint")\nsize = Vector3(1, 1.6, 1)'
    open('scenes/hands.tscn', 'w', newline='\n').write('\n\n'.join([head, paint, *subs, '[sub_resource type="AnimationLibrary" id="all"]\n_data = {\n' + ',\n'.join(lib) + '\n}', '[node name="Hands" type="Node3D" groups=["hands"]]\nscript = ExtResource("code")', '[node name="Strokes" type="AnimationPlayer" parent="."]\nactive = false\nlibraries = {\n&"": SubResource("all")\n}', *nodes]) + '\n')
    print('scenes/hands.tscn:', len(KINDS), 'kinds')
MUD = ((0, .75, .75, .25), (.10, 1, 1, 1.5), (.32, 1.25, 1.05, .8), (.60, .75, .75, .25))          # a lump that goes onto the wall; it begins as it ended, so nothing jumps
SHOWS = dict(plant=('Seed', (0, .30), ('true', 'false')), pick=('Sprig', (0, .28, .74), ('false', 'true', 'false')))          # in your fingers from then to then
DROPS = dict(water=((0, .205, -.060), '0.62, 0.82, 0.95', .0065, .16, .72), feed=(facts('open') @ A(0, -.075, .02), '0.94, 0.68, 0.22', .0060, .66, .84))          # from the rose of the can; from the fingertips
FALLS = 'cast_shadow = 0\nemitting = false\namount = 48\nlifetime = 0.4\nmesh = SubResource("drop")\nemission_shape = 1\nemission_sphere_radius = 0.026\ndirection = Vector3(0, 0, 0)\nspread = 0.0\ngravity = Vector3(0, -6, 0)\nscale_amount_min = %s\nscale_amount_max = 0.009\ncolor = Color(%s, 1)'

if __name__ == '__main__':
    want = sys.argv[1:]
    for n in POSES:
        if not want or n in want: hand(n)
    for n, f in TOOLS.items():
        if not want or n in want: f()
    if not want or 'scene' in want: scene()
