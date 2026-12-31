"""The small pictures of everything one can carry, buy or make: art/ui/items/<item>.png.
1. python tools/items.py                 builds the small models into build/items/
2. bash tools/shot.sh run=res://tools/items.tscn    photographs these and the models the game has already
3. python tools/items.py pictures         cuts them out, puts a soft edge round them, and packs the seeds in paper
Then: "$GODOT" --headless --path . --import"""
import os, sys, math, glob, numpy as np, village_kit as kit
OUT = os.path.join(os.path.dirname(__file__), '..', 'build', 'items'); os.makedirs(OUT, exist_ok=True); kit.OUT = OUT
from village_kit import M, write, BRASS, WOOD, BAMBOO, CLAY, IRON, STRAW
import village_props as props
from village_props import crop_one, sun, star, tops, gourd, leafy, basket, heap
V = lambda *c: np.array(c, float); ITEMS = {}
def item(*names):
    def keep(f): [ITEMS.setdefault(n, (f, n)) for n in names]; return f
    return keep
def lie(m, kind, places):
    one = crop_one(kind)[0]
    for p in places: one(m, V(*p))
def jar(m, c, lid=(.62, .10, .06), x=0., z=0., k=1.):
    """a glass jar as one sees its filling: a light shoulder, a cloth tied over it"""
    c = V(*c)
    with m.pen(x, 0, z, 0, 0, 0, k):
        m.lathe('paint', [(0, 0), (.070, .003), (.080, .018), (.080, .120), (.066, .142)], lambda v: np.clip(c * (.70 + 3.2 * v[:, 1:2]), 0, 1).astype(np.float32), 14); m.lathe('paint', [(.066, .142), (.058, .150), (.058, .158)], (.80, .84, .82), 14)
        m.lathe('cloth', [(.094, .136), (.080, .150), (.070, .158), (.068, .170), (.054, .186), (0, .190)], lid, 18, shape=lambda a: 1 + .05 * np.cos(9 * a)); m.lathe('cloth', [(.074, .155), (.077, .160), (.074, .166)], (.86, .74, .44), 18)
        m.box('paint', (-.034, .045, .076), (.034, .098, .084), (.86, .80, .64))
def bowl(m, c, r=.105, body=CLAY, deep=.066):
    """a bowl that is full to just below its rim"""
    m.lathe('plaster', [(0, 0), (r * .45, 0), (r * .50, .010), (r * .86, deep * .62), (r, deep), (r * .96, deep + .004), (r * .88, deep - .012)], V(*body), 18); m.lathe('paint', [(r * .92, deep - .010), (r * .5, deep + .002), (0, deep + .006)], c, 14)
def bits(m, n, r, y, size, colours, seed=1, mat='paint'):
    g = np.random.default_rng(seed)
    for i in range(n): a = i * 2.4; q = r * math.sqrt((i + .5) / n); m.ball(mat, (math.cos(a) * q, y - q * q * .6, math.sin(a) * q), np.array(size) * g.uniform(.8, 1.2), sun(colours[i % len(colours)]), 6, 3)
def sack(m, c=None, body=(.62, .50, .32)):
    m.lathe('cloth', [(0, 0), (.085, .004), (.105, .035), (.098, .110), (.082, .150), (.098, .168), (.088, .176), (.074, .160)] if c else [(0, 0), (.085, .004), (.105, .035), (.098, .110), (.050, .152), (.034, .160), (.060, .190), (0, .184)], lambda v: np.clip(V(*body) * (.72 + 2.2 * v[:, 1:2]), 0, 1).astype(np.float32), 14, shape=lambda a: 1 + .03 * np.cos(5 * a))
    if c: m.lathe('paint', [(.084, .150), (.055, .178), (0, .190)], sun(c, .8), 12); bits(m, 26, .072, .184, .0085, [V(*c) * 1.12, V(*c) * .82])
    else: m.lathe('cloth', [(.037, .152), (.040, .158), (.036, .163)], (.35, .22, .10), 10)

@item('radish')
def _(m):
    for x, z, t in ((-.050, 0, .22), (.045, .012, -.24), (0, .030, 0)):
        with m.pen(x, .10, z, 0, 0, t): m.lathe('paint', [(.004, -.150), (.016, -.090), (.028, -.030), (.026, .004), (.010, .016)], lambda v: np.where(v[:, 1:2] > -.020, V(.80, .50, .58), V(.86, .82, .78)).astype(np.float32), 9); tops(m, (0, .012, 0), (0, 1, 0), 5, .15, .030, (.12, .29, .05), .28)
@item('mustard')
def _(m): tops(m, (0, 0, 0), (0, 1, 0), 9, .24, .046, (.13, .30, .05), .30); tops(m, (0, 0, .02), (0, 1, .3), 7, .18, .042, (.17, .38, .07), .30); m.beam('paint', (0, -.035, 0), (0, .05, 0), .042, (.62, .70, .38), sides=7, smooth=True); m.beam('cloth', (0, .026, 0), (0, .046, 0), .060, (.70, .44, .12), sides=8, smooth=True)
@item('potato')
def _(m): lie(m, 'potato', ((-.045, 0, 0), (.048, 0, .005), (.0, 0, .055), (.0, .045, .012)))
@item('chilli')
def _(m):
    for x, t, c in ((-.045, .30, (.64, .03, .015)), (.0, .02, (.70, .05, .02)), (.045, -.28, (.60, .03, .015))):
        with m.pen(x, 0, abs(x) * -.3, 0, 0, t): m.beam('paint', (0, .02, 0), (0, -.075, 0), .034, V(*c) * 1.1, sides=8, w2=.86, smooth=True, caps=False); m.beam('paint', (0, -.075, 0), (.020, -.15, 0), .029, c, sides=8, w2=.08, smooth=True, caps=False); m.lathe('leaf', [(.019, .012), (.014, .026), (0, .030)], (.14, .30, .06), 7); m.beam('leaf', (0, .026, 0), (-.006, .062, 0), .010, (.16, .34, .07), sides=5)
@item('maize')
def _(m):
    with m.pen(0, 0, 0, 0, 0, -.45):
        m.lathe('paint', [(.028, 0), (.038, .04), (.038, .13), (.030, .19), (.010, .225), (0, .228)], lambda v: np.clip(V(.82, .52, .06) * (1 + .26 * np.sign(np.sin(6 * np.arctan2(v[:, :1], v[:, 2:]) + .3)) * np.sign(np.sin(v[:, 1:2] * 210))), 0, 1).astype(np.float32), 24)
        tops(m, (0, -.03, 0), (0, 1, 0), 7, .18, .040, (.30, .46, .12), .22); m.beam('leaf', (0, -.075, 0), (0, .0, 0), .026, (.42, .50, .20), sides=6)
@item('pumpkin')
def _(m): props.G = np.random.default_rng(3); gourd(m, (0, 0, 0), .12, (.74, .29, .03)); m.leaves([[.09, .115, .03]], .052, (.12, .28, .05), n=[[0, 1, 0]])
@item('orange')
def _(m):
    for p, r in (((-.034, .042, 0), .044), ((.046, .038, .018), .040)): m.ball('paint', p, r, sun((.86, .33, .02), .66), 12, 8); star(m, V(*p) + [0, r * .96, 0], r * .34)
    m.leaves([[-.012, .098, .004]], .030, (.13, .30, .05), n=[[0, 1, 0]])
@item('tomato')
def _(m):
    for p, r in (((-.036, .036, 0), .044), ((.046, .034, .020), .041)): m.ball('paint', p, (r, r * .86, r), sun((.76, .05, .02), .62), 12, 8); star(m, V(*p) + [0, r * .82, 0], r * .72)
@item('cauliflower')
def _(m):
    [m.ball('paint', (math.cos(a) * q, .075 + .042 * (1 - q / .06), math.sin(a) * q), .034, sun((.86, .82, .66), .70, 1.1), 8, 5) for a, q in [(0, 0)] + [(i * 1.047, .046) for i in range(6)]]
    for i in range(9): a = i * .698; tops(m, (math.cos(a) * .030, .0, math.sin(a) * .030), (math.cos(a) * .8, .9, math.sin(a) * .8), 1, .13, .044, (.17, .34, .12), .08)
@item('garlic')
def _(m):
    for x, z, k in ((-.034, 0, 1), (.044, .020, .86)):
        with m.pen(x, 0, z, 0, 0, -x * 4, k): m.lathe('paint', [(.012, 0), (.040, .012), (.050, .036), (.038, .062), (.014, .082), (.009, .120), (.004, .124)], lambda v: np.clip(V(.86, .80, .80) * (.80 + .22 * np.abs(np.sin(3 * np.arctan2(v[:, :1], v[:, 2:])))) - V(.0, .12, .06) * np.clip(1 - np.abs(v[:, 1:2] - .05) * 26, 0, 1), 0, 1).astype(np.float32), 18, shape=lambda a: .92 + .08 * np.abs(np.sin(3 * a)))
@item('buckwheat')
def _(m):
    g = np.random.default_rng(2)
    for i in range(17): a = i * 2.4; q = math.sqrt(i / 17) * .055; b = V(math.cos(a) * q * .4, 0, math.sin(a) * q * .4); t = V(math.cos(a) * q * 1.7, .20 + g.uniform(-.02, .02), math.sin(a) * q * 1.7); m.beam('leaf', b, t, .008, (.50, .16, .10), sides=4, caps=False); m.leaves(t + g.normal(0, .010, (5, 3)), .017, np.array([(.92, .84, .80), (.90, .60, .66), (.24, .13, .08), (.94, .88, .84), (.30, .17, .10)])); m.leaves([b * 1.6 + [0, .11, 0]], .030, (.15, .32, .07))
    m.beam('cloth', (0, .070, 0), (0, .092, 0), .062, (.76, .58, .26), sides=10, smooth=True)
@item('bean')
def _(m):
    for i, (x, t) in enumerate(((-.05, .38), (-.018, .12), (.018, -.12), (.05, -.40))):
        with m.pen(x, .0, .01 * i, 0, 0, t):
            for a, b, w, e in ((.09, .02, .5, 1.), (.02, -.05, 1., .96), (-.05, -.12, .96, .2)): m.beam('paint', (.012 * (1 - (a / .1) ** 2), a, 0), (.012 * (1 - (b / .12) ** 2), b, 0), .026 * w, V(.36, .56, .12) * (.92 + .06 * i), sides=8, w2=e / w, smooth=True, caps=False)
            m.beam('leaf', (.002, .088, 0), (-.004, .118, 0), .008, (.22, .38, .08), sides=5)
@item('marigold')
def _(m):
    for p, k, c in (((-.048, .0, 0), .050, (.90, .34, .01)), ((.050, .004, 0), .046, (.94, .62, .02)), ((0, .060, -.02), .048, (.92, .44, .01))):
        with m.pen(*p, 0, .55, 0, k): m.lathe('paint', [(.25, -.40), (1, -.05), (.80, .34), (.45, .56), (0, .52)], lambda v: np.clip(V(*c) * (.62 + .5 * np.hypot(v[:, :1], v[:, 2:])), 0, 1).astype(np.float32), 16, shape=lambda t: 1 - .15 * (np.arange(17) % 2))
    tops(m, (0, -.02, -.03), (0, .2, .2), 9, .11, .026, (.12, .28, .06), .8)
@item('egg', 'duck_egg')
def _(m, name):
    c = (.80, .56, .38) if name == 'egg' else (.62, .76, .70)
    for x, z, y, t in ((-.030, 0, 0, .25), (.036, .012, 0, -.3)):
        with m.pen(x, .042, z, 0, 0, t): m.lathe('paint', [(0, -.042), (.024, -.036), (.034, -.014), (.032, .010), (.020, .036), (0, .050)], lambda v: np.clip(V(*c) * (.86 + 3.4 * v[:, 1:2]), 0, 1).astype(np.float32), 14)
@item('milk')
def _(m): m.lathe('brass', [(0, 0), (.050, 0), (.066, .030), (.066, .070), (.040, .110), (.036, .128), (.050, .150), (.046, .152), (.036, .140)], V(*BRASS) * 1.1, 16); m.lathe('paint', [(.045, .147), (0, .149)], (.90, .88, .80), 14); [m.beam('brass', a, b, .012, BRASS, sides=6, caps=False, smooth=True) for a, b in (((.040, .124, 0), (.084, .118, 0)), ((.084, .118, 0), (.096, .080, 0)), ((.096, .080, 0), (.064, .046, 0)))]
@item('wool')
def _(m): bits(m, 22, .090, .070, (.036, .034, .036), [(.84, .78, .66), (.76, .70, .58), (.90, .85, .74)], 4); m.lathe('paint', [(.10, .0), (.105, .03), (.07, .07), (0, .08)], (.72, .66, .54), 12)
@item('own_honey', 'honey')
def _(m, name): jar(m, (.80, .40, .03), (.74, .52, .16) if name == 'honey' else (.16, .30, .12)); m.box('paint', (-.012, .060, .080), (.012, .082, .086), (.80, .42, .03))
@item('pickle')
def _(m): jar(m, (.80, .46, .20))
@item('tomato_pickle')
def _(m): jar(m, (.66, .08, .03), (.20, .34, .14))
@item('ghee')
def _(m): jar(m, (.90, .70, .26), (.80, .72, .56))
@item('gundruk')
def _(m): tops(m, (0, .20, 0), (0, -1, 0), 15, .21, .034, (.20, .19, .06), .30); tops(m, (0, .20, 0), (0, -1, .3), 9, .17, .030, (.27, .24, .08), .28); m.beam('cloth', (0, .168, 0), (0, .192, 0), .052, (.76, .58, .26), sides=8, smooth=True); m.beam('paint', (0, .192, 0), (0, .225, 0), .036, (.34, .28, .12), sides=7, smooth=True)
@item('churpi')
def _(m): [m.boxes('paint', [lo], [V(*lo) + s], c) for lo, s, c in (((-.075, 0, -.04), .070, (.88, .74, .44)), ((.008, 0, -.03), .064, (.84, .68, .38)), ((-.036, .066, -.032), .060, (.92, .80, .52)))]
@item('dried_chilli')
def _(m):
    m.beam('cloth', (0, .24, 0), (0, -.02, 0), .008, (.76, .62, .36), sides=4); g = np.random.default_rng(5)
    for i in range(20): a = i * 2.4; y = .20 - i * .0105; d = V(math.cos(a), 0, math.sin(a)); p = V(0, y, 0); m.beam('paint', p, p + d * .046 - [0, .036, 0], .024, V(.52, .04, .02) * g.uniform(.8, 1.3), sides=6, w2=.9, smooth=True, caps=False); m.beam('paint', p + d * .046 - [0, .036, 0], p + d * .060 - [0, .080, 0], .021, V(.44, .03, .02) * g.uniform(.8, 1.3), sides=6, w2=.1, smooth=True, caps=False)
    m.lathe('cloth', [(.004, .222), (.016, .234), (.016, .248), (.004, .260)], (.76, .62, .36), 8)
@item('dried_bean')
def _(m): sack(m, (.62, .34, .20))
@item('rice')
def _(m): sack(m, (.90, .87, .78))
@item('lentils')
def _(m): sack(m, (.80, .36, .10))
@item('flour')
def _(m): sack(m)
@item('garland')
def _(m): [m.ball('paint', (math.sin(a) * .090, .1 - math.cos(a) * .100, .004 * (i % 2)), .026, sun(((.90, .36, .01), (.94, .64, .03))[i % 2], .7), 8, 5) for i, a in enumerate(np.linspace(-2.75, 2.75, 20))]; m.beam('cloth', (-.034, .195, 0), (0, .235, 0), .008, (.80, .72, .5), sides=4); m.beam('cloth', (.034, .195, 0), (0, .235, 0), .008, (.80, .72, .5), sides=4); m.leaves([[0, -.022, .02], [.014, -.034, .02], [-.014, -.034, .02]], .022, (.12, .28, .06), n=[[0, 0, 1]] * 3)
@item('socks')
def _(m):
    for x, z in ((-.042, -.02), (.034, .02)):
        red = lambda v: np.where((v[:, 1:2] > .118) | ((v[:, 1:2] > .078) & (v[:, 1:2] < .096)), V(.88, .82, .70), V(.60, .10, .08)).astype(np.float32)
        with m.pen(x, .02, z): m.lathe('cloth', [(.026, .0), (.028, .040), (.027, .078), (.027, .079), (.028, .095), (.028, .096), (.030, .117), (.032, .118), (.032, .144), (.022, .144)], red, 12)
        m.ball('cloth', (x, .020, z), (.028, .024, .030), (.60, .10, .08), 10, 6); m.beam('cloth', (x, .018, z), (x + .058, .016, z + .010), .044, (.60, .10, .08), h=.038, sides=10, smooth=True, caps=False); m.ball('cloth', (x + .058, .016, z + .010), (.024, .019, .023), (.88, .82, .70), 10, 6)
@item('scarf')
def _(m):
    c = [(.62, .12, .10), (.86, .78, .62), (.14, .26, .40)]
    for y in range(3): [m.box('cloth', (-.10 + .025 * i, .024 * y, -.055 + .004 * y), (-.075 + .025 * i, .024 * y + .023, .055 - .004 * y), c[0 if i % 4 < 2 else 1 if i % 4 == 2 else 2]) for i in range(8)]
    m.box('cloth', (.030, -.050, .050), (.085, .072, .060), c[0]); m.box('cloth', (.030, -.022, .060), (.085, -.010, .0615), c[1]); m.box('cloth', (.030, -.002, .060), (.085, .010, .0615), c[2]); [m.beam('cloth', (.034 + .0095 * i, -.050, .055), (.034 + .0095 * i, -.074, .055), .005, c[1], sides=4) for i in range(6)]
@item('potato_salad')
def _(m): bowl(m, (.70, .50, .18)); bits(m, 14, .078, .086, (.022, .018, .020), [(.88, .70, .30), (.80, .58, .20)], 2); bits(m, 7, .066, .104, .008, [(.72, .06, .03)], 3); m.leaves([[.01, .108, .02], [-.03, .104, .0], [.034, .10, -.02]], .017, (.14, .34, .06), n=[[0, 1, 0]] * 3)
@item('bean_soup')
def _(m):
    m.lathe('metal', [(0, 0), (.080, 0), (.100, .020), (.102, .078), (.108, .084), (.100, .086), (.094, .074)], V(.20, .19, .20), 16); m.lathe('paint', [(.097, .074), (0, .078)], (.52, .24, .08), 14); bits(m, 12, .076, .080, (.014, .009, .010), [(.70, .40, .22), (.40, .56, .16), (.74, .10, .04)], 5)
    [m.beam('metal', (s * .100, .066, -.016), (s * .126, .066, .016), .014, (.22, .21, .22), sides=6) for s in (-1, 1)]
@item('pumpkin_curry')
def _(m): bowl(m, (.76, .32, .04), body=(.20, .30, .34)); bits(m, 10, .072, .078, (.022, .015, .018), [(.88, .46, .05), (.80, .36, .03)], 6); m.leaves([[.0, .096, .02], [.028, .094, .0]], .018, (.14, .34, .06), n=[[0, 1, 0]] * 2)
@item('kheer')
def _(m): bowl(m, (.90, .84, .68), body=(.50, .30, .10)); bits(m, 6, .060, .074, (.011, .007, .008), [(.36, .15, .06), (.78, .54, .26)], 8); m.ball('paint', (.0, .076, .03), (.008, .005, .012), (.36, .52, .14), 6, 3)
@item('flat_bread')
def _(m): [m.lathe('paint', [(0, y), (.094, y + .003), (.100, y + .010), (.092, y + .016), (.04, y + .019), (0, y + .017)], lambda v: np.clip(V(.62, .40, .19) * (1 + .30 * np.sin(v[:, :1] * 90 + y * 500) * np.sin(v[:, 2:] * 80)), 0, 1).astype(np.float32), 18, shape=lambda a: 1 + .03 * np.sin(3 * a + y * 300)) for y in (0, .020, .040)]
@item('popcorn')
def _(m): m.lathe('paint', [(.044, 0), (.066, .115), (.060, .117)], lambda v: np.where(np.sin(8 * np.arctan2(v[:, :1], v[:, 2:]) + .2) > 0, V(.74, .08, .06), V(.90, .86, .76)).astype(np.float32), 32); bits(m, 22, .060, .140, (.021, .019, .021), [(.94, .90, .76), (.92, .80, .46), (.96, .93, .84)], 9); m.lathe('paint', [(.062, .10), (0, .13)], (.86, .76, .5), 12)
@item('omelette')
def _(m): m.lathe('plaster', [(0, 0), (.06, 0), (.112, .012), (.116, .017), (.10, .012), (0, .010)], (.84, .82, .76), 20); m.lathe('paint', [(.080, .014), (.082, .026), (.066, .034), (0, .036)], (.92, .66, .10), 14, shape=lambda a: np.where(np.cos(a - .5) < 0, .25, 1.)); bits(m, 7, .056, .042, .008, [(.74, .08, .03), (.16, .36, .07)], 3)
@item('plank')
def _(m): [m.box('wood', (-.30, .036 * i, -.055 + .010 * i), (.30 - .05 * i, .036 * i + .030, .050 + .010 * i), V(*WOOD) * (4.2 + .5 * i)) for i in range(3)]
@item('rope')
def _(m):
    for i in range(4):
        a = np.linspace(0, 6.283, 21); r = .080 - .004 * (i % 2); P = np.stack([np.cos(a) * r, 0 * a + .012 + .021 * i, np.sin(a) * r], 1)
        for j in range(20): m.beam('cloth', P[j], P[j + 1], .025, V(.68, .52, .28) * (1.12 if j % 2 else .86), sides=7, smooth=True, caps=False)
    m.beam('cloth', (.078, .080, .0), (.135, .010, .055), .022, (.68, .52, .28), sides=7, smooth=True)
@item('glass')
def _(m):
    with m.pen(0, 0, 0, .5): m.box('paint', (-.085, .008, -.004), (.085, .208, .004), (.62, .80, .84)); m.quads('paint', [[[-.060, .06, .0045], [-.040, .06, .0045], [.040, .18, .0045], [.020, .18, .0045]], [[-.020, .05, .0045], [-.012, .05, .0045], [.068, .17, .0045], [.060, .17, .0045]]], (.92, .97, .98)); [m.box('wood', lo, hi, V(*WOOD) * 3.6) for lo, hi in (((-.10, 0, -.01), (.10, .014, .01)), ((-.10, .202, -.01), (.10, .216, .01)), ((-.10, .014, -.01), (-.086, .202, .01)), ((.086, .014, -.01), (.10, .202, .01)))]
@item('straw')
def _(m): m.box('cloth', (-.13, 0, -.07), (.13, .12, .07), V(*STRAW) * 1.6); g = np.random.default_rng(3); m.blades(np.stack([g.uniform(-.12, .12, 60), g.uniform(.0, .11, 60), np.where(np.arange(60) % 2, .068, -.068)], 1), .045, V(*STRAW) * 1.9, .006); m.blades(np.stack([g.uniform(-.12, .12, 40), 0 * g.random(40) + .116, g.uniform(-.06, .06, 40)], 1), .035, V(*STRAW) * 1.9, .006); [m.box('cloth', (x, -.002, -.073), (x + .012, .123, .073), (.45, .28, .10)) for x in (-.07, .058)]
@item('hay')
def _(m): m.lathe('cloth', [(.11, 0), (.10, .05), (.06, .10), (0, .12)], V(.40, .40, .14), 10); g = np.random.default_rng(3); a = g.random(110) * 6.28; q = np.sqrt(g.random(110)) * .11; m.blades(np.stack([np.cos(a) * q, .11 * (1 - (q / .12) ** 2), np.sin(a) * q], 1), .06, (.52, .50, .18), .007, bend=.8)
@item('compost')
def _(m): m.lathe('soil', [(.12, 0), (.10, .035), (.06, .075), (0, .092)], (.16, .09, .05), 12, shape=lambda a: 1 + .06 * np.sin(5 * a)); bits(m, 16, .10, .088, (.012, .008, .012), [(.24, .14, .07), (.10, .06, .035)], 4); m.beam('leaf', (0, .08, 0), (.004, .135, 0), .008, (.24, .46, .10), sides=5); m.leaves([[.024, .142, 0], [-.018, .146, .004]], .026, (.20, .46, .08), n=[[0, 1, 0]] * 2)
@item('mud')
def _(m): m.lathe('paint', [(.11, 0), (.105, .025), (.07, .060), (.02, .078), (0, .080)], lambda v: np.clip(V(.30, .17, .09) * (.8 + 4 * v[:, 1:2]), 0, 1).astype(np.float32), 14, shape=lambda a: 1 + .09 * np.sin(3 * a + 1)); m.ball('paint', (.02, .074, .02), (.034, .020, .030), sun((.40, .24, .13)), 9, 5)
@item('colour')
def _(m):
    for x, z, c in ((-.055, 0, (.80, .06, .26)), (.050, -.005, (.92, .66, .03)), (0, .055, (.06, .40, .52))):
        with m.pen(x, 0, z): m.lathe('paint', [(.046, 0), (.030, .035), (.010, .066), (0, .072)], sun(c, .9), 12)
@item('hinge')
def _(m): [(m.box('metal', (min(s * .010, s * .085), 0, -.004), (max(s * .010, s * .085), .12, .004), (.36, .32, .30)), [m.beam('metal', (s * .055, y, .003), (s * .055, y, .009), .016, (.60, .55, .50), sides=8) for y in (.024, .096)]) for s in (-1, 1)]; [m.beam('metal', (0, y, 0), (0, y + .037, 0), .024, V(.44, .39, .36) * (1.1 if i % 2 else .9), sides=10, smooth=True) for i, y in enumerate((0, .041, .082))]
@item('rupees')
def _(m):
    for x, z, n in ((-.040, 0, 4), (.042, .012, 2), (.004, .055, 1)):
        for i in range(n): m.lathe('paint', [(0, .013 * i), (.036, .013 * i), (.038, .013 * i + .006), (.036, .013 * i + .012), (.028, .013 * i + .0125), (.027, .013 * i + .0105), (0, .013 * i + .0105)], V(.92, .62, .14) * (1.0 if i % 2 else .86), 18)
@item('sapling')
def _(m): m.lathe('plaster', [(.040, 0), (.058, .070), (.064, .072), (.064, .086), (.054, .086)], V(*CLAY) * 1.2, 14); m.lathe('soil', [(.055, .080), (0, .084)], (.14, .08, .045), 10); m.beam('wood', (0, .08, 0), (.004, .18, 0), .012, V(*WOOD) * 2.4, sides=6); leafy(m, (0, .225, 0), .055, 40, .040, (.13, .30, .06), .95); [m.ball('paint', p, .015, sun((.90, .36, .02)), 8, 5) for p in ((.050, .22, .035), (-.036, .245, .048), (.008, .195, .060))]
@item('page')
def _(m):
    with m.pen(0, 0, 0, .35, -.25): m.box('paint', (-.075, 0, 0), (.075, .20, .003), (.88, .83, .68)); [m.box('paint', (-.055, .165 - .026 * i, .003), (-.055 + w, .170 - .026 * i, .0036), (.26, .20, .24)) for i, w in enumerate((.10, .08, .11, .06, .09))]
@item('letter_cat', 'answer')
def _(m, name):
    with m.pen(0, 0, 0, .35, -.25):
        m.box('paint', (-.11, 0, 0), (.11, .15, .006), (.88, .80, .62)); m.tris('paint', [[[-.11, .15, .007], [0, .062, .009], [.11, .15, .007]]], (.76, .67, .48))
        for x, y, r in ((0, .056, .020), (-.022, .082, .009), (-.008, .092, .009), (.008, .092, .009), (.022, .082, .009)): m.beam('paint', (x, y, .008), (x, y, .012), r * 2, (.62, .10, .06) if name == 'answer' else (.24, .14, .09), sides=12)
@item('books')
def _(m): m.box('wood', (-.11, 0, -.07), (.11, .075, .07), V(*WOOD) * 3.6); m.box('wood', (-.098, .070, -.058), (.098, .0755, .058), V(*WOOD) * 1.2); [m.box('paint', (-.092 + .031 * i, .03, -.05), (-.066 + .031 * i, .105 + .012 * (i % 3), .05), c) for i, c in enumerate(((.58, .12, .09), (.14, .30, .42), (.78, .56, .14), (.18, .36, .16), (.44, .18, .36), (.80, .74, .60)))]
@item('paints')
def _(m):
    m.box('wood', (-.12, 0, -.075), (.12, .022, .075), V(*WOOD) * 3.8)
    for i, c in enumerate(((.74, .08, .05), (.92, .44, .03), (.92, .72, .08), (.24, .46, .10), (.10, .34, .52), (.36, .18, .46), (.88, .84, .74), (.22, .14, .10))):
        with m.pen(-.082 + .055 * (i % 4), 0, -.034 + .068 * (i // 4)): m.lathe('paint', [(0, .024), (.022, .024), (.024, .030), (0, .033)], c, 12)
    m.beam('wood', (-.10, .05, .02), (.10, .035, -.05), .011, (.62, .20, .10), sides=7); m.beam('metal', (.10, .035, -.05), (.118, .034, -.056), .013, (.62, .60, .56), sides=7); m.beam('paint', (.118, .034, -.056), (.146, .032, -.066), .012, (.16, .10, .08), sides=7, w2=.2)
@item('has_channel')
def _(m):
    with m.pen(0, 0, 0, .3, 0, -.18): m.beam('cloth', (-.17, .05, 0), (.15, .05, 0), .050, (.60, .58, .20), sides=12, smooth=True); [m.beam('cloth', (x, .05, 0), (x + .010, .05, 0), .057, (.44, .42, .14), sides=12, smooth=True) for x in (-.11, -.01, .09)]; m.box('paint', (-.16, .068, -.013), (.15, .077, .013), (.30, .62, .74))
    m.beam('paint', (.142, .030, -.04), (.156, -.05, -.045), .020, (.40, .72, .84), sides=8, w2=.7, smooth=True)

def build():
    for name, (f, _) in ITEMS.items():
        kit.G = props.G = np.random.default_rng(sum(map(ord, name))); m = M('Item'); f(m, name) if f.__code__.co_argcount == 2 else f(m); write(name, [m], reach=.12, cell=.008)

def pictures(size=96):
    """cut out, an even size, a soft dark edge so that it stands out from paper and from the night"""
    from PIL import Image, ImageFilter
    to = os.path.join(os.path.dirname(__file__), '..', 'art', 'ui', 'items'); os.makedirs(to, exist_ok=True); done = {}
    for path in sorted(glob.glob(os.path.join(OUT, '*.png'))):
        im = Image.open(path).convert('RGBA'); im = im.crop(im.getchannel('A').point(lambda a: 255 * (a > 20)).getbbox()); k = (size - 10) / max(im.size)
        im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS); out = Image.new('RGBA', (size, size)); at = ((size - im.width) // 2, (size - im.height) // 2); out.paste(im, at); done[os.path.basename(path)[:-4]] = out
    def edge(im):
        a = im.getchannel('A'); soft = a.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1.6)).point(lambda v: int(v * .62)); under = Image.merge('RGBA', [Image.new('L', im.size, v) for v in (44, 24, 18)] + [soft]); return Image.alpha_composite(under, im)
    for crop in ('radish', 'potato', 'mustard', 'chilli', 'maize', 'pumpkin', 'garlic', 'cauliflower', 'buckwheat', 'tomato', 'bean', 'marigold'):          # a paper bag with a picture of what will grow
        bag = done['seed_bag'].copy(); small = done[crop].resize((round(size * .50),) * 2, Image.LANCZOS); bag.alpha_composite(small, ((size - small.width) // 2, round(size * .36))); done['seed_' + crop] = bag
    done.pop('seed_bag')
    for name, im in done.items(): edge(im).save(os.path.join(to, name + '.png'), optimize=True)
    print(len(done), 'pictures,', sum(os.path.getsize(os.path.join(to, n + '.png')) for n in done) // 1024, 'kB')
@item('seed_bag')
def _(m):
    m.box('paint', (-.075, 0, -.004), (.075, .185, .004), (.86, .76, .54)); m.box('paint', (-.078, .160, -.006), (.078, .192, .006), (.70, .56, .34)); m.box('paint', (-.006, .172, .006), (.006, .180, .009), (.42, .24, .12))

if __name__ == '__main__': pictures() if 'pictures' in sys.argv else build()
