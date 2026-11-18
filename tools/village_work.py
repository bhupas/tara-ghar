"""Where people work, learn, wash and pray: forge, mill, school yard, water spout, temple."""
from village_kit import *
from village_homes import W, ladder, roof, farroof, pot, marigold, firewood, window, door
from village_places import kettle
from village_props import bushy, basket, hang
from village_bridges import block
import village_props as props
WATER = (.10, .24, .27)
def start(seed): import village_kit as kit; kit.G = globals()['G'] = np.random.default_rng(seed)
def post(m, x, z, y0, y1, w=.24, c=W * 1.9): m.box('stone', (x - w, y0 - .5, z - w), (x + w, y0 + .2, z + w), (.33, .30, .27), skip='D'); m.beam('wood', (x, y0 + .2, z), (x, y1, z), w, c, w2=.88); m.box('wood', (x - .42, y1 - .3, z - w * .42), (x + .42, y1 - .1, z + w * .42), np.array(c) * 1.15)

def forge():
    """Bir's smithy: an open slate roof on four thick posts, hearth, anvil, water, and the lamps he makes instead of blades"""
    start(301); m, d, f = M('Forge_to140'), M('Tools_to45_noshadow'), M('Far_from140_noshadow'); w, dp = 5.6, 4.6
    m.slab('stone', (0, .1, 0), 3.4, 2.9, .5, (.24, .22, .21), .2, 13, .05)
    for x in (-w / 2, w / 2):
        for z in (-dp / 2, dp / 2): post(m, x, z, .05, 2.6, .27)
    for z in (-dp / 2, dp / 2): m.beam('wood', (-w / 2 - .4, 2.62, z), (w / 2 + .4, 2.62, z), .26, W * 1.8)
    for x in (-w / 2, 0, w / 2): m.beam('wood', (x, 2.72, -dp / 2 - .3), (x, 2.72, dp / 2 + .3), .22, W * 1.7)
    roof(m, 'slate', SLATE, w, dp, 2.85, 1.7, .85, .7, moss=.18); farroof(f, SLATE, w, dp, 2.85, 1.7, .85, .7); [f.box('paint', (x - .13, 0, z - .13), (x + .13, 2.8, z + .13), W * 1.6, skip='UD') for x in (-w / 2, w / 2) for z in (-dp / 2, dp / 2)]
    # back wall of stone with the hearth and its chimney hood
    block(m, (-w / 2 + .1, -.6, -dp / 2 - .2), (w / 2 - .1, 1.5, -dp / 2 + .2), size=.55); f.box('paint', (-w / 2, -.5, -dp / 2 - .2), (w / 2, 1.5, -dp / 2 + .2), STONE)
    block(m, (-2.1, -.2, -2.0), (-.3, .85, -.85), (.26, .20, .17), .45); m.box('paint', (-1.75, .845, -1.75), (-.65, .86, -1.1), DARK)
    m.quads('stone', [[[-2.1, 1.95, -.75], [-.3, 1.95, -.75], [-.85, 3.2, -1.5], [-1.55, 3.2, -1.5]], [[-.3, 1.95, -.75], [-.3, 1.95, -2.1], [-.85, 3.2, -2.1], [-.85, 3.2, -1.5]], [[-2.1, 1.95, -2.1], [-2.1, 1.95, -.75], [-1.55, 3.2, -1.5], [-1.55, 3.2, -2.1]]], (.30, .21, .17)); m.box('stone', (-2.16, 1.82, -2.1), (-.24, 1.97, -.69), (.33, .28, .24)); block(m, (-1.6, 3.1, -2.15), (-.8, 5.4, -1.45), (.30, .24, .20), .4); m.box('stone', (-1.68, 5.4, -2.23), (-.72, 5.55, -1.37), (.33, .28, .24)); f.box('paint', (-1.6, 3, -2.15), (-.8, 5.5, -1.45), (.30, .24, .20))
    [d.rock('paint', (-1.2 + G.normal(0, .28), .88, -1.42 + G.normal(0, .16)), (.09, .06, .08), (.05, .045, .05), 0, 6, 3) for _ in range(26)]
    # bellows of leather and wood, worked with a rope
    with m.pen(.45, .55, -1.45): m.box('wood', (-.45, -.03, -.3), (.55, .04, .3), W * 2.4); m.quads('cloth', [[[-.45, .04, .3], [.5, .04, .3], [.5, .42, .22], [-.4, .12, .24]], [[.5, .04, -.3], [-.45, .04, -.3], [-.4, .12, -.24], [.5, .42, -.22]], [[.5, .04, .3], [.5, .04, -.3], [.5, .42, -.22], [.5, .42, .22]]], (.26, .12, .06)); m.quads('wood', [[[-.42, .13, .26], [.56, .44, .26], [.56, .44, -.26], [-.42, .13, -.26]]], W * 2.6); m.beam('metal', (-.45, .02, 0), (-.95, .3, 0), .08, IRON, sides=6, w2=.5); [m.beam('wood', (x, -.6, z), (x, 0, z), .09, W * 2) for x in (-.35, .45) for z in (-.22, .22)]
    # anvil on a stump, hammers, tongs, a bucket to cool the iron
    with m.pen(.55, .1, .55, .3): m.lathe('wood', [(0, 0), (.36, 0), (.32, .55), (0, .56)], W * 2.2, 9, False); m.box('metal', (-.16, .55, -.11), (.16, .68, .11), IRON); m.box('metal', (-.1, .66, -.07), (.1, .78, .07), IRON); m.box('metal', (-.27, .78, -.1), (.22, .9, .1), (.15, .15, .17)); m.beam('metal', (-.27, .84, 0), (-.55, .86, 0), .12, (.15, .15, .17), sides=6, w2=.2)
    with d.pen(.5, 1.02, .55, .8): d.beam('wood', (-.05, .02, 0), (.38, .03, .02), .035, W * 3, sides=5); d.box('metal', (-.13, -.02, -.05), (-.02, .07, .06), IRON)
    with m.pen(-.75, .1, .7): m.lathe('wood', [(0, 0), (.27, 0), (.32, .5), (.28, .5), (.26, .42), (0, .42)], W * 2.4, 10, False); m.lathe('metal', [(.29, .1), (.303, .15), (.295, .18)], IRON, 10); m.lathe('paint', [(.27, .4), (0, .4)], WATER, 10)
    m.box('wood', (1.55, .75, -1.95), (2.55, .83, -.2), W * 2.6, .6); [m.box('wood', (x - .05, 0, z - .05), (x + .05, .75, z + .05), W * 2) for x in (1.63, 2.47) for z in (-1.85, -.3)]
    for i, z in enumerate((-1.7, -1.3, -.9, -.5)):                            # small lamps in rows, his new work
        with d.pen(2.0 + .12 * (i % 2), 1.15 + .03 * (i % 2), z, i, 0, 0, .75): hang(d, 0, 0, 0)
    d.beam('wood', (-2.4, 1.65, -2.02), (2.4, 1.65, -2.02), .07, W * 2.2)
    for i in range(9): x = .05 + i * .26; L = G.uniform(.35, .6); d.beam('metal', (x, 1.63, -1.97), (x + G.normal(0, .02), 1.63 - L, -1.97), .032, IRON, sides=4); (d.box('metal', (x - .07, 1.6 - L - .04, -2.02), (x + .07, 1.62 - L + .05, -1.92), IRON) if i % 3 == 0 else d.beam('metal', (x + .05, 1.63, -1.97), (x + .02, 1.63 - L, -1.97), .028, IRON, sides=4))
    for i in range(7): d.beam('metal', (2.62 + i * .05, .02, 1.5), (2.45 + i * .06, 2.2 - .1 * i, 2.15), .035, IRON, sides=4)
    for i in range(4): hang(d, -1.9 + i * 1.25, 2.55, dp / 2 + .1)            # finished lamps hang at the front
    firewood(m, -2.7, 1.2, 1.1, .7, .5); [m.foot(a, b, 5) for a, b in (((-3.4, 0, 2.4), (-1, 0, 2.9)), ((3.2, 0, 1.4), (3.2, 0, -1.4)))]
    write('forge', [m, d, f, solid('Forge', [((x - .2, 0, z - .2), (x + .2, 2.7, z + .2)) for x in (-w / 2, w / 2) for z in (-dp / 2, dp / 2)] + [((-2.8, 0, -2.5), (2.8, 1.5, -2.1)), ((-2.1, 0, -2.1), (1.05, .95, -.85)), ((.2, 0, .2), (.95, .95, .9)), ((-1.1, 0, .35), (-.4, .55, 1.05)), ((1.5, 0, -2.), (2.6, .85, -.15)), ((-2.75, 0, .9), (-1.5, .8, 1.5))], [[[-3.2, .1, 2.6], [3.2, .1, 2.6], [3.2, .1, -2.6], [-3.2, .1, -2.6]]])], cell=.09, crooked=302)
    # years without a fire: grey ash, dust on everything, cobwebs, leaves blown in. Seen from the middle of the hearth
    start(303); m = M('Dust_to45_noshadow'); dust = (.27, .24, .21)
    with m.pen(1.2, -.9, 1.42):
        [m.rock('paint', (-1.2 + x, .85, -1.42 + z), (r, r * .36, r * .8), vary((.15, .145, .14), 1, .12)[0], 0, 8, 5) for x, z, r in ((0, 0, .42), (.36, .08, .26), (-.36, -.05, .28), (.08, .2, .22))]
        for x, y, z, a, b in ((2.05, .835, -1.1, .47, .8), (-1.2, .855, -.93, .8, .06)): m.slab('paint', (x, y, z), a, b, .01, dust, sides=9, rough=.12)
        for o, u, v, R in (((-.32, 1.8, -.75), (-1, 0, 0), (0, -1, 0), .75), ((-2.65, 2.45, -2.05), (1, 0, .12), (0, -1, .05), 1.), ((2.65, 2.45, 2.12), (-1, 0, 0), (0, -1, 0), .9), ((2.62, 2.4, -2.0), (0, 0, 1), (0, -1, 0), .8), ((1.45, .72, -.18), (0, 0, -1), (0, -1, 0), .55)):
            o, u, v = (np.array(k, float) for k in (o, u, v)); T = np.linspace(0, math.pi / 2, 5); D = [u * math.cos(t) + v * math.sin(t) for t in T]        # a cobweb in a corner: threads out of it, and across them
            [m.beam('paint', o, o + d * R * G.uniform(.85, 1.1), .012, (.62, .61, .58), sides=3, caps=False) for d in D]; [m.beam('paint', o + a * R * q, o + b * R * q - [0, .02, 0], .009, (.62, .61, .58), sides=3, caps=False) for q in (.35, .6, .82) for a, b in zip(D[:-1], D[1:])]
        m.litter(np.stack([G.uniform(-2.3, 2.3, 34), 0 * G.random(34) + .125, G.uniform(-.7, 2.2, 34)], 1), .11, (.30, .17, .06))
    write('forge_cold', [m], ao=False)

def mill():
    """the wheel turns by itself (its own file); a wooden channel on posts brings the water from the slope"""
    start(311); m = M('Wheel_to200'); R, B = 1.5, .75
    for z in (-B / 2, B / 2):
        t = np.arange(17) * 2 * math.pi / 16
        for a, b in zip(t[:-1], t[1:]):
            q = [[math.cos(k) * r, math.sin(k) * r, z] for k, r in ((a, R - .26), (a, R), (b, R), (b, R - .26))]; c = vary(W * 2.1, 1, .1)[0]; m.quads('wood', [q, q[::-1]], c)
        for a in np.arange(8) * math.pi / 4: m.beam('wood', (0, 0, z), (math.cos(a) * (R - .1), math.sin(a) * (R - .1), z), .13, W * 1.9, h=.08)
    for a in np.arange(16) * math.pi / 8:                                     # buckets
        p, q = [math.cos(a) * (R - .28), math.sin(a) * (R - .28)], [math.cos(a + .16) * (R + .1), math.sin(a + .16) * (R + .1)]; m.quads('wood', [[[p[0], p[1], -B / 2], [p[0], p[1], B / 2], [q[0], q[1], B / 2], [q[0], q[1], -B / 2]]], vary(W * 2.5, 1, .12)[0], both=True)
    m.beam('wood', (0, 0, -.75), (0, 0, 1.5), .26, W * 1.7, sides=8); write('mill_wheel', [m], ground=None, reach=1.5, cell=.08)
    start(312); m, f = M('Channel_to180'), M('Far_from180_noshadow'); y0, y1, z0 = 3.42, 3.28, -13.   # local: wheel at x = 0, z = 0; the slope is at -z
    Y = lambda z: y1 + (y0 - y1) * z / z0
    for s in (-1, 1): m.box('wood', (s * .34 - .035, y1 - .06, z0), (s * .34 + .035, y1 + .32, .25), W * 2.4, 1.6)
    m.box('wood', (-.34, y1 - .1, z0), (.34, y1 - .02, .25), W * 2., 1.6); m.quads('water', [[[-.31, y1 + .16, .3], [.31, y1 + .16, .3], [.31, y1 + .16, z0], [-.31, y1 + .16, z0]]], WATER); f.box('paint', (-.36, y1 - .1, z0), (.36, y1 + .32, .25), W * 2.2)
    for z in (-1.8, -4.6, -7.4, -10.2):
        for s in (-1, 1): m.beam('wood', (s * .75, -.4, z), (s * .32, y1 - .1, z), .17, W * 1.8); f.beam('paint', (s * .75, -.4, z), (s * .32, y1, z), .17, W * 1.6, caps=False)
        m.beam('wood', (-.62, 1.3, z), (.62, 1.3, z), .12, W * 1.9); m.beam('wood', (-.55, y1 - .16, z), (.55, y1 - .16, z), .16, W * 1.9)
    for s in (-1, 1):                                                         # stone channel below, on to the river
        x = s * .72; block(m, (x - .17, -.8, -2.1), (x + .17, .34, 9.6), size=.55); m.foot((x + s * .24, 0, 9. if s > 0 else -2), (x + s * .24, 0, -2. if s > 0 else 9), 8)
    m.quads('water', [[[-.56, .12, 9.6], [.56, .12, 9.6], [.56, .12, -2.1], [-.56, .12, -2.1]]], WATER); block(m, (-.8, -.8, -2.4), (.8, 1.2, -2.05), size=.5)
    [block(m, (s * 1.05 - .22, -.5, -.3), (s * 1.05 + .22, 1.42, .3), size=.42) for s in (-1, 1)]
    write('mill_channel', [m, f, solid('Channel', [((s * .72 - .2, -.8, -2.1), (s * .72 + .2, .34, 9.6)) for s in (-1, 1)] + [((s * 1.05 - .22, -.5, -.3), (s * 1.05 + .22, 1.42, .3)) for s in (-1, 1)] + [((-.8, 0, -1.5), (.8, 3, 1.5))])], cell=.1)
    m = M('Fall_to120_noshadow'); z = np.linspace(0, 1, 6); P = np.stack([0 * z, 3.4 - 1.9 * z ** 2 * 1.4, .25 + 1.05 * z ** .7 + .35 * z], 1); [m.quads('water', np.stack([P[:-1] - [w, 0, o], P[:-1] + [w, 0, -o], P[1:] + [w, 0, -o], P[1:] - [w, 0, o]], 1)[:, ::-1], np.array(WATER) * k, both=True) for w, o, k in ((.27, 0, 1.6), (.2, .05, 2.4))]; write('mill_fall', [m], ao=False)
    start(313); m, d = M('Stones_to60'), M('Flour_to40_noshadow'); m.lathe('stone', [(0, 0), (.62, 0), (.64, .22), (0, .22)], (.33, .31, .29), 14, False); m.lathe('stone', [(0, .24), (.58, .24), (.58, .46), (.1, .48), (0, .42)], (.38, .36, .33), 14, False); m.beam('wood', (.42, .46, 0), (.42, .72, 0), .06, W * 2.2, sides=6)
    for x, z, k in ((1.1, .1, 1.), (1.55, .35, .9), (1.3, -.45, 1.05)):
        with m.pen(x, 0, z, G.random() * 6, 0, G.normal(0, .06), k): m.lathe('cloth', [(0, 0), (.27, 0), (.32, .3), (.25, .56), (.09, .63), (.14, .7), (0, .69)], vary((.58, .50, .37), 1, .07)[0], 9)
    d.slab('paint', (-.05, .03, .55), .7, .35, .02, (.68, .62, .52), sides=9); basket(d, (-.9, 0, .5), .3, .12); write('mill_stones', [m, d, solid('Stones', [((-.6, 0, -.6), (.6, .5, .6)), ((.8, 0, -.75), (1.85, .7, .65))])], reach=1., cell=.06)

def pennant(m, x, y, z, k=1.):
    """the flag of Nepal: two stacked triangles, crimson with a blue edge, a white moon above and a sun below"""
    B, R, w = (.02, .05, .30), (.52, .02, .06), (.75, .74, .72)
    with m.pen(x, y, z, k=k):
        for s in (1, -1):
            q = lambda pts, c, o: m.tris('flag', [[[a, b, o * s] for a, b in (pts if s > 0 else pts[::-1])]], c); o = .012
            q([(0, .60), (.92, .60), (0, 1.42)], B, 0); q([(0, 0), (.92, 0), (0, .82)], B, .0); q([(.05, .65), (.78, .65), (.05, 1.31)], R, o); q([(.05, .05), (.78, .05), (.05, .72)], R, o)
            disk = lambda cx, cy, r, c, h: [q([(cx, cy), (cx + r * math.cos(a), cy + r * math.sin(a)), (cx + r * math.cos(a + .5236), cy + r * math.sin(a + .5236))], c, h) for a in np.arange(12) * .5236]
            disk(.27, .30, .10, w, .02); [q([(.27 + .10 * math.cos(a - .22), .30 + .10 * math.sin(a - .22)), (.27 + .10 * math.cos(a + .22), .30 + .10 * math.sin(a + .22)), (.27 + .16 * math.cos(a), .30 + .16 * math.sin(a))], w, .02) for a in np.arange(12) * .5236]
            disk(.25, .86, .13, w, .02); disk(.25, .915, .125, R, .024); disk(.25, .86, .055, w, .028)
def school():
    """what stands in the school yard"""
    start(321); m, d = M('Flag_to200'), M('Yard_to70'); m.beam('wood', (0, -.5, 0), (0, 6.6, 0), .12, (.55, .52, .46), sides=7, w2=.6); block(m, (-.55, -.4, -.55), (.55, .35, .55), size=.4); m.ball('brass', (0, 6.65, 0), .09, BRASS, 7, 4); pennant(m, .04, 5.0, 0, 1.05); write('school_flag', [m, solid('Flag', [((-.55, 0, -.55), (.55, .35, .55)), ((-.08, 0, -.08), (.08, 4, .08))])], reach=1.)
    m = M('Ladder_to100'); ladder(m, (0, -.1, 0), (0, 3.5, -1.45), .46); m.slab('stone', (0, .03, .05), .42, .22, .12, (.30, .28, .26)); write('school_ladder', [m, solid('Ladder', [((-.28, 0, -.5), (.28, 1.6, .12))])], reach=1.)
    m = M('Slate_to70'); m.box('slate', (-.24, 0, -.022), (.23, .66, .022), SLATE); m.box('slate', (-.19, .64, -.02), (.17, .71, .02), np.array(SLATE) * 1.05); write('slate', [m], reach=.6)
    m = M('Pile_to90')                                                      # what is left of the old roof: flat rows of slates behind the four good ones
    for i in range(6):
        for j in range(3):
            with m.pen(-.72 + .7 * j + G.normal(0, .04), .07 * i, -.12 + G.normal(0, .04), G.normal(0, .12)): m.box('slate', (-.31, .0, -.24), (.30, .062, .22), vary(SLATE, 1, .16)[0], skip='D')
    m.foot((-1.05, 0, .12), (1.05, 0, .12), 4, tall=.25); write('slate_pile', [m, solid('Pile', [((-1.05, -.2, -.36), (1.05, .42, .12))])], reach=1., cell=.05)
    m = M('Bell_to90'); [m.beam('wood', (x, -.4, 0), (x * .9, 2.5, 0), .16, W * 2.) for x in (-.7, .7)]; m.beam('wood', (-.95, 2.5, 0), (.95, 2.5, 0), .18, W * 2.2); bell(m, 0, 2.38, 0, .7); m.beam('cloth', (0, 1.75, 0), (.05, 1.25, .05), .025, (.6, .5, .3), sides=4); m.foot((-1, 0, .1), (1, 0, .1), 4); write('school_bell', [m, solid('Bell', [((x - .1, 0, -.1), (x + .1, 2.5, .1)) for x in (-.7, .7)])], reach=1., cell=.06)
    m = M('Desk_to50')
    m.box('wood', (-.65, .62, -.2), (.65, .67, .2), W * 3., .5); m.box('wood', (-.65, .36, .42), (.65, .41, .68), W * 2.8, .5); [m.box('wood', (x - .04, 0, -.16), (x + .04, .62, -.08), W * 2.2) or m.box('wood', (x - .04, 0, .5), (x + .04, .36, .58), W * 2.2) or m.box('wood', (x - .03, .1, -.1), (x + .03, .17, .55), W * 2.) for x in (-.55, .55)]
    write('school_desk', [m, solid('Desk', [((-.65, 0, -.2), (.65, .67, .2)), ((-.65, 0, .42), (.65, .41, .68))])], reach=1., cell=.05)
    m = M('Board_to60'); [m.beam('wood', (x, -.3, 0), (x, 1.9, -.12), .1, W * 2.) for x in (-.95, .95)]; m.box('wood', (-1.05, .75, -.08), (1.05, 1.85, -.02), W * 2.6); m.box('paint', (-.96, .83, -.02), (.96, 1.77, -.01), (.03, .07, .055)); c = (.70, .70, .64)
    for i, x in enumerate((-.7, -.35, 0, .35)): a = .11; [m.beam('paint', (x + p[0] * a, 1.5 + p[1] * a, -.005), (x + q[0] * a, 1.5 + q[1] * a, -.005), .018, c, sides=3) for p, q in (((-1, 1), (1, 1)), ((.2, 1), (.2, -1)), ((-.8, .2 * i - .3), (.2, 0)))]
    m.tris('paint', [[[.3, .95, -.006], [.75, .95, -.006], [.52, 1.25, -.006]]], (.62, .60, .40)); m.quads('paint', [[[-.75, 1.02 + .0, -.006], [-.05, 1.02, -.006], [-.05, 1.05, -.006], [-.75, 1.05, -.006]], [[-.75, 1.14, -.006], [-.2, 1.14, -.006], [-.2, 1.17, -.006], [-.75, 1.17, -.006]]], c); write('school_board', [m, solid('Board', [((-1, 0, -.15), (1, 1.9, 0))])], reach=1., cell=.05)
def bell(m, x, y, z, k=1., tongue=True):                                               # small ones hang in rows under eaves, so they are plain
    with m.pen(x, y, z, k=k): m.beam('metal', (0, .05, 0), (0, -.12, 0), .05, IRON, sides=5 if k > .5 else 3, caps=False); m.lathe('brass', [(.36, -.82), (.38, -.80), (.31, -.62), (.26, -.35), (.2, -.2), (.1, -.13), (0, -.12)] if k > .5 else [(.38, -.82), (.24, -.3), (0, -.12)], BRASS, 12 if k > .5 else 6); m.lathe('paint', [(0, -.5), (.30, -.79)], DARK, 12 if k > .5 else 6); k > .5 and tongue and m.beam('metal', (0, -.4, 0), (0, -.9, 0), .07, IRON, sides=6)

def tongue():
    """the voice of the great bell, hung on its strap; it swings from its top"""
    start(342); m = M('Tongue_to90'); m.beam('cloth', (0, .02, 0), (0, -.36, 0), .035, (.16, .08, .04), sides=5); m.lathe('brass', [(0, -.86), (.05, -.85), (.085, -.80), (.092, -.74), (.07, -.67), (.04, -.60), (.034, -.42), (.05, -.38), (.03, -.34), (0, -.33)], np.array(BRASS) * .8, 10)
    write('bell_tongue', [m], reach=.5, cell=.03)
def spout():
    """three carved stone spouts (dhunge dhara) in a sunken court of old stone"""
    start(331); m, d, w = M('Court_to150'), M('Pots_to50_noshadow'), M('Water_to90_noshadow'); s = (.32, .30, .27); L = 7.4
    block(m, (-L / 2, -.8, -1.5), (L / 2, 2.1, -.6), s, .62); m.box('stone', (-L / 2 - .15, 2.1, -1.65), (L / 2 + .15, 2.3, -.45), np.array(s) * 1.2, 1.4)
    for x in (-L / 2 + .3, L / 2 - .3): block(m, (x - .32, -.8, -.7), (x + .32, 1.0, 3.6), s, .55); m.box('stone', (x - .4, 1.0, -.6), (x + .4, 1.14, 3.7), np.array(s) * 1.2, 1.2)
    m.box('stone', (-L / 2 + .6, -.5, -.6), (L / 2 - .6, .12, 3.4), (.24, .24, .23), 1.2, 'D')
    for i in range(20): m.slab('stone', (-L / 2 + 1.1 + (i % 5) * 1.3 + G.normal(0, .06), .15, .95 + (i // 5) * .72 + G.normal(0, .04)), .64, .38, .06, vary((.30, .29, .27), 1, .1)[0], 0, 6, .12)
    m.box('stone', (-2.9, .1, -.6), (2.9, .42, .55), (.27, .27, .26), .9, 'D'); m.box('stone', (-2.9, .42, .38), (2.9, .54, .58), np.array(s) * 1.15, 1.); w.quads('water', [[[-2.85, .47, .38], [2.85, .47, .38], [2.85, .47, -.58], [-2.85, .47, -.58]]], WATER)
    for x in (-1.9, 0, 1.9):                                                  # a makara head: snout turned up, the water runs from its mouth
        k = 1.2 if x == 0 else 1.
        with m.pen(x, 1.32, -.6, k=k), w.pen(x, 1.32, -.6, k=k):
            m.box('stone', (-.3, -.34, 0), (.3, .42, .1), np.array(s) * 1.25); m.beam('brass' if x == 0 else 'stone', (0, .02, 0), (0, .0, .55), .26, BRASS if x == 0 else (.36, .34, .30), h=.24, sides=8, w2=.72); m.beam('brass' if x == 0 else 'stone', (0, .1, .5), (0, .34, .72), .13, BRASS if x == 0 else (.36, .34, .30), sides=6, w2=.4); [m.ball('stone', (q, .13, .3), .045, DARK, 6, 4) for q in (-.1, .1)]; [m.beam('stone', (q, .1, .12), (q * 1.9, .34, .06), .09, np.array(s) * 1.2, sides=5, w2=.3) for q in (-.12, .12)]
            z = np.linspace(0, 1, 6); P = np.stack([0 * z, -.05 - (.80 / k) * z ** 1.8, .54 + .22 * z], 1)
            for a in (0, 1.57): o = np.array([math.cos(a), 0, math.sin(a)]) * .055; w.quads('water', np.stack([P[:-1] - o, P[:-1] + o, P[1:] + o * 1.5, P[1:] - o * 1.5], 1), np.array(WATER) * 3., both=True)
    with m.pen(0, 2.3, -1.1):                                                 # a small shrine on the wall
        m.box('stone', (-.45, 0, -.35), (.45, .75, .35), np.array(s) * 1.1); m.box('paint', (-.2, .1, .34), (.2, .58, .36), DARK); m.ball('paint', (0, .3, .36), (.07, .1, .03), (.55, .05, .03), 6, 4); [m.quads('stone', [[[-.6 * a - .5 * b, .75, .5 * a - .6 * b], [.6 * a - .5 * b, .75, .5 * a + .6 * b], [.05 * a, 1.35, .05 * b], [-.05 * a, 1.35, -.05 * b]]], np.array(s) * .95) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))]; m.ball('brass', (0, 1.4, 0), .07, GOLD, 6, 4)
    for x, z, r, c, k in ((-1.9, .02, .22, BRASS, 'brass'), (1.2, 1.3, .24, (.40, .16, .09), 'plaster'), (1.7, 1.55, .2, BRASS, 'brass'), (-2.4, 1.9, .23, BRASS, 'brass')): pot(d, x, .42 if z < .5 else .15, z, r, c, k)
    for _ in range(26): x = G.uniform(-L / 2, L / 2); m.clump((x, G.choice((2.28, 1.6, .9)) + G.normal(0, .1), -.55 if G.random() < .8 else -1.0), (G.uniform(.2, .45), G.uniform(.12, .3), .12), (.075, .155, .035), 7, 4, 6, .1)
    m.foot((-L / 2, 0, 3.75), (-2.3, 0, 3.75), 3); m.foot((2.3, 0, 3.75), (L / 2, 0, 3.75), 3); m.foot((L / 2 + .1, 0, 3.4), (L / 2 + .1, 0, -1.4), 6); m.foot((-L / 2 - .1, 0, -1.4), (-L / 2 - .1, 0, 3.4), 6)
    write('water_spout', [m, d, w, solid('Court', [((-L / 2, -.8, -1.6), (L / 2, 2.3, -.5)), ((-L / 2, -.8, -.6), (-L / 2 + .65, 1.14, 3.65)), ((L / 2 - .65, -.8, -.6), (L / 2, 1.14, 3.65)), ((-2.9, 0, -.6), (2.9, .54, .58))], [[[-3.1, .14, 3.4], [3.1, .14, 3.4], [3.1, .14, -.6], [-3.1, .14, -.6]]])], cell=.09, crooked=0)

def pyramid(m, f, mat, c, r0, y, r1, rise, moss=.08, tw=.6, up=.22):
    """a square roof with four lifted corners"""
    for i in range(4):
        with m.pen(0, 0, 0, i * math.pi / 2), f.pen(0, 0, 0, i * math.pi / 2):
            A, B, C, D = np.array([-r0, y, r0]), np.array([r0, y, r0]), np.array([-r1, y + rise, r1]), np.array([r1, y + rise, r1]); m.tiles(mat, A, B, C, D, c, tw=tw, tl=.7, moss=moss, sag=.0); f.quads('paint', [[A, B, D, C]], np.array(c)); m.beam(mat, C + [.02, .1, 0], A + [0, .16, 0], .3, np.array(c) * .8, h=.24, sides=6); m.beam('brass', A + [0, .1, 0], A + [-.32, .1 + up * 1.6, .32], .16, BRASS, sides=5, w2=.25)
            m.box('wood', (-r0, y - .16, r0 - .1), (r0, y + .02, r0 + .02), W * 1.6, 1.2); f.quads('paint', [[B, A, [-r1, y, r1], [r1, y, r1]]], W)
def temple():
    """a small pagoda of two roofs. You walk around it with the shrine on your right hand"""
    start(341); m, d, f = M('Temple_to260'), M('Carving_to60_noshadow'), M('Far_from260_noshadow'); s = (.34, .29, .25); H = .48
    for i, r in enumerate((4.9, 4.1, 3.3)):
        lo = -.8 if i == 0 else i * H - .05; block(m, (-r, lo, -r), (r, (i + 1) * H - .1, r), (.36, .17, .11) if i % 2 == 0 else s, .5); m.box('stone', (-r - .08, (i + 1) * H - .1, -r - .08), (r + .08, (i + 1) * H, r + .08), np.array(s) * 1.15, 1.3); f.box('paint', (-r, lo, -r), (r, (i + 1) * H, r), (.33, .2, .14), skip='D')
        m.box('stone', (-.95, i * H - (.5 if i == 0 else 0), r), (.95, (i + .5) * H - .02, r + .4), np.array(s) * 1.1, 1.)
    Y = 3 * H; r = 1.75; h1 = 2.7; f.box('paint', (-r, Y, -r), (r, Y + h1 + 3.4, r), (.30, .11, .07))
    for i in range(4):                                                        # four sides, each with a carved door; the front one stands open to a small red shrine
        with m.pen(0, Y, 0, i * math.pi / 2), d.pen(0, Y, 0, i * math.pi / 2):
            with m.pen(-r, 0, r): m.face('brick', (0, 0, 0), (2 * r, 0, 0), (0, h1, 0), stain((.34, .10, .06), 0, .3), .7); m.stones(2 * r, h1, (.38, .125, .075), 'brick', .24, [(.7, 0, 2 * r - .7, 2.4)], .2, .03, .14)
            with m.pen(0, 0, r), d.pen(0, 0, r): door(m, d, -.5, 1., 1.85, (.48, .05, .04) if i == 0 else W * 2., True); m.box('wood', (-1.2, 2.09, 0), (1.2, 2.3, .34), W * 2.3); m.quads('brass', [[[-.75, 2.3, .06], [.75, 2.3, .06], [.45, 2.72, .06], [-.45, 2.72, .06]]], GOLD if i == 0 else BRASS)
            for x in np.linspace(-2.95, 2.95, 6): post(m, x, 2.95, 0, h1 - .1, .2, (.30, .07, .045)) if abs(x) < 2.9 or x < 0 else None
            m.beam('wood', (-3.2, h1, 2.95), (3.2, h1, 2.95), .26, (.30, .07, .045)); d.box('cloth', (-3.1, h1 - .42, 3.1), (3.1, h1 - .14, 3.13), (.55, .05, .04)); d.box('cloth', (-3.1, h1 - .46, 3.095), (3.1, h1 - .40, 3.14), (.72, .46, .06))
            for x in np.linspace(-2.7, 2.7, 5): m.beam('wood', (x, h1 - .05, 3.0), (x * 1.2, h1 + .55, 4.25), .16, W * 2.4)      # struts under the eaves
            for x in np.linspace(-4.2, 4.2, 9): bell(d, x, h1 + .33, 4.58, .22)
            with m.pen(-1.25, h1 + 1.55, 1.25): m.face('brick', (0, 0, 0), (2.5, 0, 0), (0, 1.7, 0), (.34, .10, .06), .8)
            with m.pen(0, h1 + 1.55, 1.25), d.pen(0, h1 + 1.55, 1.25): window(m, d, -.45, .5, .9, .85, 3, True, paint=(.45, .05, .04))
            for x in np.linspace(-1.1, 1.1, 4): m.beam('wood', (x, h1 + 2.35, 1.27), (x * 1.5, h1 + 2.98, 2.25), .13, W * 2.4)
            for x in np.linspace(-2.3, 2.3, 5): bell(d, x, h1 + 2.88, 2.68, .2)
    with m.pen(0, Y, 0), f.pen(0, Y, 0):
        pyramid(m, f, 'tile', (.34, .125, .075), 4.6, h1 + .42, 1.25, 1.75); pyramid(m, f, 'tile', (.34, .125, .075), 2.75, h1 + 2.95, .3, 2.0, .05)
        top = h1 + 4.9
        with m.pen(0, top, 0): m.lathe('brass', [(.42, 0), (.46, .1), (.3, .18), (.34, .3), (.5, .5), (.44, .7), (.16, .85), (.2, .92), (.1, 1.05), (.06, 1.5), (0, 1.75)], GOLD, 12)
        f.lathe('paint', [(.45, top), (.45, top + .6), (0, top + 1.75)], GOLD, 6)
    for s_ in (-1, 1):                                                        # two stone lions beside the steps
        with m.pen(s_ * 1.7, 0, 5.75): block(m, (-.5, -.6, -.6), (.5, .55, .6), s, .4); c = (.44, .41, .36); m.rock('stone', (0, 1.0, -.12), (.3, .42, .36), c, 0, 9, 6); m.rock('stone', (0, 1.55, .16), (.3, .29, .28), c, 0, 9, 6); m.rock('stone', (0, 1.47, .4), (.17, .14, .14), c, 0, 7, 4); [m.beam('stone', (q, .55, .3), (q, 1.15, .22), .17, c, sides=6) for q in (-.17, .17)]; [m.ball('stone', (q, 1.63, .4), .045, DARK, 5, 4) for q in (-.1, .1)]; [m.rock('stone', (q, 1.82, .05), (.08, .1, .06), c, 0, 5, 3) for q in (-.2, .2)]
    with m.pen(-4.6, 0, 6.2, .3):                                             # the great bell, lamp 73 hangs beside it
        block(m, (-1.2, -.6, -.7), (1.2, .4, .7), s, .5); [m.beam('stone', (x, .4, 0), (x, 2.7, 0), .34, (.36, .33, .29)) for x in (-.85, .85)]; m.box('stone', (-1.2, 2.7, -.28), (1.2, 2.98, .28), (.38, .35, .3)); bell(m, 0, 2.7, 0, 1.45, False)       # its tongue is Kitler's gift: bell_tongue
    with m.pen(4.2, 0, 6.0): m.box('metal', (-.9, .8, -.2), (.9, .86, .2), IRON); [m.beam('metal', (x, -.2, 0), (x, .8, 0), .06, IRON) for x in (-.8, .8)]; [m.ball('brass', (x, .9, 0), (.06, .04, .06), BRASS, 7, 4) for x in np.linspace(-.75, .75, 9)]
    m.foot((-4.9, 0, 5.05), (-1.3, 0, 5.05), 4); m.foot((1.3, 0, 5.05), (4.9, 0, 5.05), 4); m.foot((5.05, 0, 4.9), (5.05, 0, -4.9), 9); m.foot((-5.05, 0, -4.9), (-5.05, 0, 4.9), 9); m.foot((4.9, 0, -5.05), (-4.9, 0, -5.05), 9)
    a = G.random(60) * 6.28; q = G.uniform(5.3, 7, 60); d.litter(np.stack([np.cos(a) * q, 0 * a + .03, np.sin(a) * q], 1), .06, (.72, .2, .05))
    walk = [[[-.95, 0, 5.8], [.95, 0, 5.8], [.95, Y, 3.4], [-.95, Y, 3.4]]]
    write('temple', [m, d, f, solid('Temple', [((-q_, -.8 if i == 0 else 0, -q_), (q_, (i + 1) * H, q_)) for i, q_ in enumerate((4.95, 4.15, 3.35))] + [((-r, Y, -r), (r, Y + 6, r)), ((-5.8, 0, 5.5), (-3.4, 2.9, 6.9)), ((3.3, 0, 5.8), (5.1, .9, 6.2))] + [((s_ * 1.7 - .5, 0, 5.15), (s_ * 1.7 + .5, 1.8, 6.35)) for s_ in (-1, 1)], walk)], cell=.13, reach=4., crooked=0)
WORK = dict(bell_tongue=tongue, forge=forge, mill_wheel=mill, school_yard=school, water_spout=spout, temple=temple)
