"""What the years of the star left in the village: cream enamel, round capsules, stripes, brass and portholes, on Nepali stone.
All of one family with the house robot. Nothing here is a lamp: only the glass (material teal) has a faint glow at night."""
from village_kit import *
CREAM, ORANGE, RED, SUN, TEAL, DEEP, TRIM = (.74, .63, .45), (.74, .23, .035), (.46, .055, .035), (.76, .43, .055), (.035, .27, .25), (.015, .075, .075), (.58, .36, .11)
STRIPES = [RED, ORANGE, SUN, TEAL]
UP = math.pi / 2
GAUGE, GRIP = 2.3, 26.        # half the way between the two ropes, and how high they hang on a pylon: as in ropeway() in tools/village_scene.gd

def turned(m, prof, cols, sides=12, mat='paint', **more):
    """a lathe with one flat colour for each step of its outline"""
    m.lathe(mat, prof, np.repeat(np.float32(cols), sides, 0), sides, **more)
def porthole(m, x, y, z, yaw, r, tilt=0., sides=9):
    """a round pane in a brass ring; it looks along yaw, tilt turns it to the sky"""
    with m.pen(x, y, z, yaw, UP - tilt): turned(m, [(r * 1.28, -.1), (r * 1.22, .06), (r * .98, .03)], [TRIM] * 2, sides); m.lathe('teal', [(r, .03), (0, .07)], DEEP, sides)
def orb(m, x, y, z, r, c, thin=.035, high=.6):
    """a ball on a thin stalk"""
    m.beam('paint', (x, y, z), (x, y + high, z), thin * 2, TRIM, sides=5, caps=False); m.ball('paint', (x, y + high + r * .8, z), r, c, 7, 4)

def cabin():
    """hangs below the rope; the origin is where it holds on"""
    m = M('Cabin_noshadow'); m.box('paint', (-.09, -.16, -.42), (.09, .05, .42), TRIM); m.beam('paint', (0, -.1, 0), (0, -1.5, 0), .13, TRIM, sides=6, caps=False)
    turned(m, [(0, -4.1), (.62, -4.05), (1.10, -3.80), (1.33, -3.36), (1.37, -3.20), (1.38, -3.04), (1.36, -2.1), (1.24, -1.84), (.84, -1.54), (.2, -1.36), (.1, -1.22)],
           [ORANGE, ORANGE, ORANGE, SUN, RED, CREAM, TRIM, ORANGE, ORANGE, TRIM], 12)
    for i in range(4): a = i * UP; porthole(m, 1.33 * math.sin(a), -2.62, 1.33 * math.cos(a), a, .40)
    write('rope_cabin', [m], ground=None, reach=2., cell=.08)

def pylon():
    """a stone foot, a striped mast, an arm with round ends and the wheels that hold the ropes down"""
    m = M('Far_pylon'); g = GAUGE; r = lambda y: .62 - .26 * y / GRIP        # Far: scripts/village/paraglider.gd keeps the wing away from what is called so
    m.lathe('stone', [(1.75, -2.5), (1.55, .7), (.6, .8)], (.27, .25, .22), 8, False)
    ys = [.7, 1.4, 12., 12.9, 13.8, 14.7, 15.6, 27.4]; turned(m, [(r(y), y) for y in ys], [TRIM, CREAM, *STRIPES, CREAM], 8)
    with m.pen(0, 27.3, 0, UP, UP): turned(m, [(0, -g - 1.), (.32, -g - .7), (.36, -g + .3), (.36, g - .3), (.32, g + .7), (0, g + 1.)], [ORANGE, ORANGE, CREAM, ORANGE, ORANGE], 8)
    for s in (-g, g):
        m.beam('paint', (s, 27.2, 0), (s, 26.5, 0), .16, TRIM, sides=5, caps=False); m.box('paint', (s - .07, 26.42, -.85), (s + .07, 26.58, .85), RED)
        for z in (-.62, .62):
            with m.pen(s, GRIP + .3, z, UP, UP): turned(m, [(0, -.09), (.27, -.08), (.27, .08), (0, .09)], [TRIM, SUN, TRIM], 6)
    orb(m, 0, 27.6, 0, .42, RED, high=1.1); write('rope_pylon', [m, solid('Pylon', [((-1.3, -1, -1.3), (1.3, .75, 1.3)), ((-.6, .7, -.6), (.6, 4, .6))])], reach=3., cell=.15)

def station():
    """where the ropes turn: a round stone hut with an enamel drum, the great wheel and a roof like a hat above it. The ropes hang at 9 m."""
    m = M('Far_station'); g = GAUGE; W = np.array(WOOD)
    m.lathe('stone', [(3.3, -3.), (3.05, .8), (2.2, .95)], (.29, .27, .24), 12, False)
    turned(m, [(2.35, .85), (2.35, 1.2), (2.3, 1.45), (2.3, 1.7), (2.3, 1.95), (2.2, 3.35), (2.0, 3.55), (1.2, 3.95), (.62, 4.2)], [TRIM, RED, ORANGE, SUN, CREAM, TRIM, ORANGE, ORANGE], 12)
    for a in (1.25, 3.14, 5.03): porthole(m, 2.28 * math.sin(a), 2.5, 2.28 * math.cos(a), a, .30)
    with m.pen(0, .9, 2.2): m.box('wood', (-.62, 0, 0), (.62, 1.95, .22), W * 1.9, skip='B'); m.box('wood', (-.46, .06, .1), (.46, 1.8, .25), np.array(TEAL) * .9, skip='B'); m.ball('paint', (.3, .95, .27), .06, TRIM, 5, 3); m.box('stone', (-.8, -1.2, .3), (.8, -.32, 1.2), (.30, .28, .25), skip='DB'); m.box('stone', (-.8, -1.2, .3), (.8, -.02, .8), (.31, .29, .26), skip='DB')
    turned(m, [(.62, 4.15), (.48, 5.), (.46, 9.7)], [CREAM, CREAM], 8)
    turned(m, [(g - .32, 8.86), (g, 8.86), (g, 9.14), (g - .32, 9.14), (g - .32, 8.86)], [TRIM, SUN, TRIM, TRIM], 12)
    for a in np.arange(4) * UP + .4: m.beam('paint', (0, 9., 0), ((g - .3) * math.sin(a), 9., (g - .3) * math.cos(a)), .16, TRIM, h=.12, caps=False)
    turned(m, [(.4, 9.6), (3.5, 9.95), (3.72, 10.12), (3.3, 10.42), (2.2, 10.8), (1.0, 11.02), (0, 11.2)], [np.array(CREAM) * .8, TRIM, ORANGE, CREAM, CREAM, ORANGE], 14)
    orb(m, 0, 11.3, 0, .30, RED, high=1.5)
    write('rope_station', [m, solid('Station', [((-2.6, -1, -2.6), (2.6, .95, 2.6)), ((-1.7, .9, -2.3), (1.7, 4, 2.3)), ((-2.3, .9, -1.6), (2.3, 4, 1.6))], [[(-.8, 0, 4.2), (.8, 0, 4.2), (.8, .95, 2.5), (-.8, .95, 2.5)]])], reach=3., cell=.12)

def strip(m, rows, cols, z=.03):
    """a thin rounded leaf in the plane x y, seen from both sides: rows of half width and height, a colour for each step"""
    for (w0, y0), (w1, y1), c in zip(rows[:-1], rows[1:], cols): m.quads('paint', [[[-w0, y0, z], [w0, y0, z], [w1, y1, z], [-w1, y1, z]], [[w0, y0, -z], [-w0, y0, -z], [-w1, y1, -z], [w1, y1, -z]]], c)

def wind():
    """the wheel on the hill: ten round petals in a ring, on a striped mast; it looks to +z. The part that turns is a model of its own"""
    m = M('Far_tower'); m.lathe('stone', [(1.9, -2.), (1.65, .8), (.8, .9)], (.29, .27, .24), 9, False); r = lambda y: .82 - .046 * y
    ys = [.8, 1.7, 2.3, 2.9, 3.5, 4.1, 10.9]; turned(m, [(r(y), y) for y in ys], [TRIM, *STRIPES, CREAM], 9)
    with m.pen(0, 11.2, 0, 0, UP): turned(m, [(0, -1.9), (.34, -1.7), (.56, -1.2), (.60, .3), (.48, .75), (.2, .8)], [ORANGE, ORANGE, CREAM, TRIM, TRIM], 9)
    for s in (-1, 1): porthole(m, s * .56, 11.2, -.35, s * UP, .24, sides=8)
    with m.pen(0, 11.3, -1.6, UP): strip(m, [(.55, .1), (.75, .7), (.75, 1.3), (.5, 1.75), (0, 1.9)], [CREAM, ORANGE, RED, RED], .04)
    write('wind_tower', [m, solid('Tower', [((-1.3, -1, -1.3), (1.3, .85, 1.3)), ((-.75, .8, -.75), (.75, 4, .75))])], reach=3., cell=.12)
    m = M('Far_wheel'); R = 4.5
    for i in range(10):
        with m.pen(roll=i * math.pi / 5):
            with m.pen(yaw=.42): strip(m, [(.16, .5), (.30, 1.4), (.62, 2.6), (.74, 3.3), (.62, 3.9), (.30, 4.3), (.1, 4.4)], [CREAM, CREAM, CREAM, SUN, ORANGE, ORANGE])
    with m.pen(pitch=UP): turned(m, [(R - .12, -.12), (R + .12, -.12), (R + .12, .12), (R - .12, .12), (R - .12, -.12)], [RED] * 4, 24, smooth=False); turned(m, [(0, -.2), (.62, -.12), (.62, .12), (.34, .34), (0, .52)], [TRIM, TRIM, RED, RED], 9)
    write('wind_wheel', [m], ground=None, ao=False)

GLASS = (.022, .085, .115)
def dish():
    """a dish like a flower on a mast, and two balls that listen: it stands on a roof, the origin is where the mast goes in"""
    m, f = M('Dish_to130'), M('Far_from130_noshadow'); petals = lambda a: np.where(np.round(a / (2 * math.pi) * 24).astype(int) % 3 == 0, .80, 1.)
    m.lathe('paint', [(.20, -.12), (.17, .10), (.06, .22)], TRIM, 7); m.beam('paint', (0, -.5, 0), (0, 1.35, 0), .12, CREAM, sides=6, caps=False)
    side = lambda a, b: [a if k // 3 % 2 else b for k in range(24)]; c = np.float32([(.40, .33, .24)] * 24 + [TRIM] * 24 + side(ORANGE, CREAM) + side(ORANGE, CREAM))
    with m.pen(0, 1.42, .06, 0, .95):
        m.lathe('paint', [(.05, -.06), (1.0, .32), (.97, .35), (.50, .08), (0, .04)], c, 24, shape=petals); m.beam('paint', (0, .05, 0), (0, .62, 0), .05, TRIM, sides=5, caps=False); m.ball('paint', (0, .68, 0), .12, RED, 6, 3)
    with f.pen(0, 1.42, .06, 0, .95): f.lathe('paint', [(0, .0), (1.0, .33), (0, .06)], np.float32([(.40, .33, .24)] * 8 + [ORANGE, CREAM] * 4), 8)
    for x, h, r_, c_ in ((.42, 3.15, .15, TEAL), (-.36, 2.5, .12, SUN)): m.beam('paint', (0, .7, -.02), (x, .95, -.12), .05, TRIM, sides=4, caps=False); m.beam('paint', (x, .95, -.12), (x, h, -.12), .045, TRIM, sides=5, caps=False); m.ball('paint', (x, h, -.12), r_, c_, 6, 4)
    f.beam('paint', (0, -.5, 0), (0, 1.35, 0), .12, CREAM, caps=False); f.beam('paint', (.42, .9, -.12), (.42, 3.2, -.12), .07, TRIM, caps=False); write('roof_dish', [m, f], ground=None, reach=1.5, cell=.05)
def orbs():
    """a ball with four long whiskers above a ring, as the first moons had them"""
    m, f = M('Orbs_to130'), M('Far_from130_noshadow'); m.lathe('paint', [(.20, -.12), (.17, .10), (.06, .22)], TRIM, 7); m.beam('paint', (0, -.5, 0), (0, 2.3, 0), .10, CREAM, sides=6, caps=False)
    turned(m, [(0, 2.2), (.24, 2.30), (.35, 2.52), (.35, 2.60), (.24, 2.80), (0, 2.9)], [ORANGE, ORANGE, TRIM, CREAM, CREAM], 9); turned(m, [(.40, 1.56), (.48, 1.52), (.48, 1.60), (.40, 1.56)], [RED] * 3, 9)
    for i in range(4): a = i * UP + .5; d = np.array([math.sin(a), 0, math.cos(a)]); p = d * .26 + [0, 2.72, 0]; q = d * .80 + [0, 3.35, 0]; m.beam('paint', p, q, .035, TRIM, sides=4, caps=False); m.ball('paint', q, .08, TEAL if i % 2 else SUN, 5, 3); m.beam('paint', d * .05 + [0, 1.5, 0], d * .42 + [0, 1.56, 0], .03, TRIM, sides=4, caps=False)
    f.beam('paint', (0, -.5, 0), (0, 2.3, 0), .10, CREAM, caps=False); f.ball('paint', (0, 2.55, 0), .36, CREAM, 6, 4); write('roof_orbs', [m, f], ground=None, reach=1.5, cell=.05)
def panels():
    """three sun-panels with round corners on short feet; they lie in the plane x z, +z is down the roof"""
    m, f = M('Panels_to130'), M('Far_from130_noshadow'); t = np.arange(12) * math.pi / 6 + math.pi / 12; e = np.stack([np.sign(np.cos(t)) * abs(np.cos(t)) ** .5 * .53, 0 * t, -np.sign(np.sin(t)) * abs(np.sin(t)) ** .5 * .80], 1); j = np.roll(np.arange(12), -1)
    for x in (-1.16, 0, 1.16):
        o = np.array([x, .16, 0]); out, top, inn, glass = o + e, o + e + [0, .07, 0], o + e * [.86, 1, .90] + [0, .085, 0], o + e * [.84, 1, .88] + [0, .06, 0]
        m.quads('paint', np.stack([out, out[j], top[j], top], 1), CREAM); m.quads('paint', np.stack([top, top[j], inn[j], inn], 1), CREAM); m.tris('paint', np.stack([np.broadcast_to(o + [0, .06, 0], e.shape), glass, glass[j]], 1), GLASS)
        for z in (-.27, .27): m.box('paint', (x - .44, .225, z - .012), (x + .44, .232, z + .012), TRIM, skip='DLR')
        for z in (-.55, .55): m.beam('paint', (x, -.18, z), (x, .17, z), .09, TRIM, caps=False)
        f.quads('paint', [[[x - .53, .22, .8], [x + .53, .22, .8], [x + .53, .22, -.8], [x - .53, .22, -.8]]], CREAM); f.quads('paint', [[[x - .44, .235, .7], [x + .44, .235, .7], [x + .44, .235, -.7], [x - .44, .235, -.7]]], GLASS)
    m.beam('paint', (-1.6, .12, 0), (1.6, .12, 0), .07, TRIM, sides=4); write('roof_panels', [m, f], ground=None, reach=1., cell=.05)

def kiosk():
    """a capsule that pours tea by itself: a round window, a counter with cups, a striped awning, a ball on the roof"""
    m, f, n = M('Kiosk_to130'), M('Far_from130_noshadow'), 12; m.lathe('stone', [(1.62, -.4), (1.58, .14), (1.2, .16)], (.31, .29, .26), 12, False)
    turned(m, [(1.34, .12), (1.34, .36), (1.34, .54), (1.34, .72), (1.34, .90), (1.34, 2.42), (1.42, 2.44), (1.40, 2.56), (1.22, 2.95), (.80, 3.24), (.14, 3.36)], [TRIM, RED, ORANGE, SUN, CREAM, TRIM, TRIM, ORANGE, ORANGE, ORANGE], n)
    turned(f, [(1.34, 0), (1.34, .9), (1.34, 2.44), (1.2, 2.95), (0, 3.36)], [ORANGE, CREAM, ORANGE, ORANGE], 7); f.box('paint', (-1.2, 2.0, 1.1), (1.2, 2.3, 2.0), RED)
    porthole(m, 0, 1.72, 1.32, 0, .46, sides=12); [porthole(m, 1.32 * math.sin(a), 1.75, 1.32 * math.cos(a), a, .26) for a in (-1.45, 1.45)]
    a = np.linspace(-.92, .92, 8); d = np.stack([np.sin(a), 0 * a, np.cos(a)], 1); P = lambda r, y: d * r + [0, y, 0]; q = lambda A, B: np.stack([A[:-1], A[1:], B[1:], B[:-1]], 1); c = np.float32([CREAM if i % 2 else RED for i in range(7)])
    m.quads('paint', q(P(2.15, 2.14), P(1.36, 2.46)), c, both=True); m.quads('paint', q(P(2.17, 1.94), P(2.15, 2.14)), c, both=True)        # awning
    m.quads('paint', q(P(1.92, 1.08), P(1.3, 1.08)), CREAM); m.quads('paint', q(P(1.88, .98), P(1.92, 1.08)), TRIM); m.quads('paint', q(P(1.3, .92), P(1.88, .98)), np.array(CREAM) * .6)        # counter
    for x, z, h, c in ((-.62, 1.52, .13, TRIM), (-.36, 1.62, .13, TRIM), (.60, 1.50, .26, TEAL), (.84, 1.36, .20, SUN)): m.lathe('paint', [(.07, 1.08), (.085, 1.08 + h), (0, 1.07 + h)], c, 6)
    with m.pen(0, 1.08, 1.42): m.beam('paint', (0, 0, 0), (0, .30, 0), .06, TRIM, sides=6); m.beam('paint', (0, .26, -.1), (0, .20, .2), .05, TRIM, sides=5)
    with m.pen(0, 0, -1.30, math.pi): m.box('paint', (-.42, .2, -.1), (.42, 2.05, .09), TEAL, skip='BD'); porthole(m, 0, 1.55, .09, 0, .17, sides=8)
    orb(m, 0, 3.3, 0, .20, RED, high=.75); orb(m, .34, 3.2, -.2, .11, SUN, .025, .5)
    write('kiosk', [m, f, solid('Kiosk', [((-1.34, -.3, -.8), (1.34, 3, .8)), ((-.95, -.3, -1.4), (.95, 3, 1.3)), ((-1.3, .9, 1.), (1.3, 1.1, 1.75))])], reach=2., cell=.07)

RETRO = dict(rope_cabin=cabin, rope_pylon=pylon, rope_station=station, wind=wind, roof_dish=dish, roof_orbs=orbs, roof_panels=panels, kiosk=kiosk)
