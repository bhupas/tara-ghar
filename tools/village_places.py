"""The places people meet: tea shop, chautari, market, forge, mill, school, water spout, temple, bridges."""
from village_kit import *
from village_homes import W, window, door, pane, roof, farroof, gable, maize, firewood, pot, marigold, ladder, UP, LOW, SHUTTER
from village_props import bushy, basket, heap, crop_one, hang
import village_props as props

def jar(d, x, y, z, c, r=.075, h=.2):
    with d.pen(x, y, z): d.lathe('paint', [(0, .005), (r * .92, .005), (r * .92, h * .78), (0, h * .8)], vary(c, 1, .1)[0], 8, False); d.lathe('glass', [(r, 0), (r, h * .85), (r * .7, h)], (1, 1, 1), 8); d.lathe('paint', [(r * .75, h * .98), (r * .75, h * 1.12), (0, h * 1.14)], (.5, .07, .05), 8, False)
def cup(d, x, y, z, c=(.62, .60, .55), full=True):
    with d.pen(x, y, z): d.lathe('brass' if c is BRASS else 'paint', [(.025, 0), (.036, .075), (.031, .075), (.024, .02)], c, 7, False); full and d.lathe('paint', [(.03, .06), (0, .06)], (.25, .11, .04), 7, False)
def kettle(d, x, y, z, k=1.):
    c = (.33, .32, .31)
    with d.pen(x, y, z, k=k): d.lathe('metal', [(0, 0), (.13, 0), (.15, .05), (.14, .12), (.07, .18), (.05, .19), (.02, .2), (.02, .23), (0, .235)], c, 10); d.beam('metal', (.12, .06, 0), (.24, .17, 0), .045, c, sides=6, w2=.55); [d.beam('metal', (math.cos(a) * .1, .15 + math.sin(a) * .15, 0), (math.cos(a + .5) * .1, .15 + math.sin(a + .5) * .15, 0), .015, IRON, sides=4, caps=False) for a in np.arange(.3, 2.6, .5)]
def stove(m, d, x, y, z):
    """a clay stove (chulo) with two holes; the fire is a separate model so it can be lit"""
    with m.pen(x, y, z), d.pen(x, y, z):
        c = (.42, .20, .10); m.box('plaster', (-.55, 0, -.32), (.55, .36, .32), stain(c, 0, .3, (.05, .04, .035), .5), .3, 'D'); m.quads('paint', [[[-.17, .02, .325], [.17, .02, .325], [.14, .24, .325], [-.14, .24, .325]]], DARK)
        for q in (-.27, .27):
            with m.pen(q, .36, 0): m.lathe('plaster', [(.2, 0), (.2, .04), (.16, .06), (.14, .02)], np.array(c) * .8, 10, False); m.lathe('paint', [(.15, .012), (0, .012)], DARK, 10, False)
        kettle(d, -.27, .42, 0, 1.25)
        with d.pen(.27, .41, 0): d.lathe('metal', [(0, 0), (.12, 0), (.17, .08), (.18, .14), (.165, .14), (.15, .09), (0, .06)], (.22, .21, .2), 10)
        for i in range(4): d.beam('wood', (G.uniform(-.1, .1), .05 + i * .02, .1), (G.uniform(-.25, .25), .06 + i * .03, .75), .05, W * 1.8, sides=5)
def tin(m, a, b, c, d, n=34, c1=(.20, .27, .30)):
    """corrugated roof sheet between four corners a b (low edge) c d (high edge), with rust"""
    a, b, c, d = (np.array(v, float) for v in (a, b, c, d)); t = np.linspace(0, 1, n + 1)[:, None]; up = np.cross(b - a, d - a); up /= np.linalg.norm(up); w = (np.arange(n + 1) % 2)[:, None] * .035 * up; L = a + (b - a) * t + w; H = d + (c - d) * t + w; M_ = (L + H) / 2
    r = lambda k: np.where(G.random((n, 1)) < k, vary((.24, .10, .045), n, .25), vary(c1, n, .10)); m.quads('metal', np.stack([L[:-1], L[1:], M_[1:], M_[:-1]], 1), r(.35)); m.quads('metal', np.stack([M_[:-1], M_[1:], H[1:], H[:-1]], 1), r(.15)); m.quads('metal', np.stack([L[1:], L[:-1], H[:-1], H[1:]], 1) - up * .008, (.12, .11, .10))

def tea():
    """Maya's tea shop: brick above, open below. +z is the road. Origin on the ground under the front wall line, floor at .3"""
    import village_kit as kit; kit.G = np.random.default_rng(31); m, d, f = M('Shop_to130'), M('Things_to40_noshadow'), M('Far_from130_noshadow'); w, D, by, h1, h2 = 8.6, 5.0, .3, 2.5, 2.25; x0, x1, zb = -w / 2, w / 2, -D
    m.box('stone', (x0 - .3, -2, zb - .3), (x1 + .3, by - .05, 2.1), stain((.29, .27, .24), -.3, .6), 1., 'DU'); m.face('earth', (x0 - .3, by, 2.1), (w + .6, 0, 0), (0, 0, -(D + 2.4)), (.34, .19, .115), .5); m.box('stone', (x0 - .32, by - .08, 2.02), (x1 + .32, by + .005, 2.14), (.33, .30, .27)); m.box('stone', (-1.6, -.3, 2.1), (1.6, .14, 2.5), (.30, .28, .25), skip='DB')
    # walls: stone outside, plaster inside, a wide open front between posts
    y, t = by, .35; out, inn = stain(STONE, y, .6), stain(WHITE, y + .8, .3, CLAY, .0)
    def wall(ax, az, L, yaw):
        with m.pen(ax, y, az, yaw): m.face('stone', (0, 0, 0), (L, 0, 0), (0, h1, 0), stain(np.array(STONE) * .6, 0, .7), .9); m.stones(L, h1, STONE, size=.52, holes=[(1.4, 0, 2.7, 2.)] if yaw < 0 else ()); d.foot((0, -y, .42), (L, -y, .42), int(L * 1.2)); m.face('plaster', (L, 0, -t), (-L, 0, 0), (0, .9, 0), CLAY, .55); m.face('plaster', (L, .9, -t), (-L, 0, 0), (0, h1 - .9, 0), WHITE, .55)
    wall(x1, 0, D, math.pi / 2); wall(x1, zb, w, math.pi); wall(x0, zb, D, -math.pi / 2)
    for sx, X in ((-1, x0), (1, x1)): m.box('stone', (min(X, X - sx * t), y, -.02), (max(X, X - sx * t), y + h1, .02), out, .7)
    with m.pen(x0, y, -3.2, -math.pi / 2), d.pen(x0, y, -3.2, -math.pi / 2): window(m, d, 1., .95, .8, .9, 3)
    with m.pen(x0 + t, y, -1.4, math.pi / 2): m.box('wood', (-.1, .85, 0), (1., 1.95, .03), W * 1.5); pane(m, .1, .1, 1); m.quads('window', [[[0, .95, .035], [.9, .95, .035], [.9, 1.85, .035], [0, 1.85, .035]]], (.3, .6, 1))
    m.face('wood', (x0, y + h1 - .02, zb), (w, 0, 0), (0, 0, D), W * 1.3, .8); [m.beam('wood', (x, y + h1 - .1, zb + .2), (x, y + h1 - .1, .1), .13, W * 1.6) for x in np.arange(x0 + .5, x1, .85)]
    for x in (x0 + .12, -1.45, 1.45, x1 - .12): m.box('stone', (x - .15, y, -.15), (x + .15, y + .18, .15), STONE, skip='D'); m.beam('wood', (x, y + .18, 0), (x, y + h1 - .28, 0), .25, W * 1.9); m.box('wood', (x - .42, y + h1 - .36, -.07), (x + .42, y + h1 - .22, .07), W * 2.1); m.beam('wood', (x, y + 1.75, 0), (x, y + 1.95, 0), .30, W * 2.3)
    with m.pen(x0 - .3, -.6, 2.12): m.stones(w + .6, .82, (.30, .27, .24), size=.5, holes=[(2.9, 0, 6.3, .9)])
    d.foot((x0 - .3, 0, 2.2), (-1.8, 0, 2.2), 5); d.foot((1.8, 0, 2.2), (x1 + .3, 0, 2.2), 5)
    m.box('wood', (x0, y + h1 - .22, -.12), (x1, y + h1, .12), W * 1.7, 1.)
    # upper floor: brick with three carved windows, tiled roof
    Y = y + h1; k = np.arange(x0, x1, .24); m.box('wood', (x0 - .08, Y - .02, zb - .08), (x1 + .08, Y + .14, .08), W * 1.5, 1.2, 'DU'); d.boxes('wood', np.stack([k, 0 * k + Y - .12, 0 * k + .1], 1), np.stack([k + .11, 0 * k + Y - .02, 0 * k + .17], 1), W * 2, 'BU')
    for ax, az, L, yaw in ((x0, 0, w, 0), (x1, 0, D, math.pi / 2), (x1, zb, w, math.pi), (x0, zb, D, -math.pi / 2)):
        with m.pen(ax, Y, az, yaw), d.pen(ax, Y, az, yaw), f.pen(ax, Y, az, yaw):
            m.face('brick', (0, .1, 0), (L, 0, 0), (0, h2 - .1, 0), stain(BRICK, 0, .1, k=0), .7); m.stones(L, h2, np.array(BRICK) * 1.15, 'brick', .24, [(a - .4, .05, a + 1.4, 1.95) for a in ((.9, 3.8, 6.7) if yaw == 0 else (2.1,) if L == D else ())], .16, .03, .16); f.quads('paint', [[[0, 0, 0], [L, 0, 0], [L, h2, 0], [0, h2, 0]]], BRICK)
            if yaw == 0: [window(m, d, q - .5, .36, 1., 1.15, 3, far=f, paint=(.03, .20, .22)) for q in (1.4, 4.3, 7.2)]
            elif L == D: window(m, d, 2.1, .6, .75, .95, 3, far=f, paint=(.03, .20, .22))
    rise = 2.1; Y2 = Y + h2
    with m.pen(0, 0, zb / 2), d.pen(0, 0, zb / 2), f.pen(0, 0, zb / 2):
        for x, o in ((x1, 1), (x0, -1)): gable(m, 'brick', x, D, Y2, rise, stain(BRICK, 0, .1, k=0), o); z = (D / 2, -D / 2) if o > 0 else (-D / 2, D / 2); f.tris('paint', [[[x, Y2, z[0]], [x, Y2, z[1]], [x, Y2 + rise, 0]]], BRICK)
        roof(m, 'tile', TILE, w, D, Y2, rise, moss=.1); farroof(f, TILE, w, D, Y2, rise); [m.beam('wood', (x, Y2 - 1.3, q * (D / 2 + .02)), (x, Y2 - .82, q * (D / 2 + .66)), .15, W * 1.9) for x in np.linspace(x0 + .2, x1 - .2, 5) for q in (1, -1)]
    # tin roof over the front, on bamboo poles
    tin(m, (x0 - .4, y + 2.02, 2.35), (x1 + .4, y + 2.02, 2.35), (x1 + .4, y + h1 + .02, .1), (x0 - .4, y + h1 + .02, .1), 40); f.quads('paint', [[[x0 - .4, y + 2.02, 2.35], [x1 + .4, y + 2.02, 2.35], [x1 + .4, y + h1, .1], [x0 - .4, y + h1, .1]]], (.21, .21, .2)); f.box('paint', (x0, -2, zb), (x1, Y, -.1), (.12, .10, .08), skip='UD'); f.box('paint', (x0 - .3, -2, zb), (x1 + .3, by, 2.1), (.25, .22, .18), skip='D')
    for x in (x0 - .1, -1.7, 1.7, x1 + .1): m.beam('wood', (x, by, 2.), (x, y + 2.02, 2.), .14, BAMBOO, sides=7); d.beam('wood', (x, by + 1., 2.), (x, by + 1.05, 2.), .16, np.array(BAMBOO) * .5, sides=7)
    m.beam('wood', (x0 - .4, y + 2., 2.), (x1 + .4, y + 2., 2.), .08, BAMBOO, sides=6); [m.beam('wood', (x, y + 1.99, 2.3), (x, y + h1 - .03, .1), .06, W * 1.8) for x in np.linspace(x0 - .2, x1 + .2, 8)]
    # inside: counter with jars, clay stove, benches, shelf, straw mats, the calendar
    m.box('wood', (-3.75, y, -1.5), (-1.75, y + .92, -.95), W * 2.0, .5, 'D'); m.box('wood', (-3.85, y + .92, -1.6), (-1.65, y + .97, -.85), W * 2.8, .5); [d.box('wood', (x, y + .08, -.95), (x + .42, y + .84, -.93), W * 2.6, skip='B') for x in (-3.68, -3.2, -2.72, -2.24)]
    for i, c in enumerate(((.62, .38, .12), (.55, .10, .06), (.66, .55, .35), (.30, .15, .06), (.60, .30, .05))): jar(d, -3.66 + i * .24, y + .97, -1.4, c, .09, .25)
    basket(d, (-2.2, y + .97, -1.32), .2, .1); heap(d, (-2.2, y + 1.0, -1.32), .15, 9, lambda q, p: q.ball('paint', p + [0, .03, 0], (.055, .035, .055), vary((.52, .28, .08), 1, .12)[0], 6, 4)); [cup(d, -2.62 + (i % 3) * .1, y + .97, -1.05 - (i // 3) * .1, full=False) for i in range(6)]
    stove(m, d, -2.6, y, -3.4)
    m.box('plaster', (-3.5, y, -4.6), (-1.6, y + .5, -4.0), CLAY, .5, 'D'); pot(d, -3.2, y + .5, -4.3, .2); pot(d, -2.75, y + .5, -4.35, .17); pot(d, -1.95, y + .5, -4.3, .19, (.36, .15, .08), 'plaster')
    for q in (1.35, 1.75):                                                  # shelf on the back wall: steel plates, cups, tins
        m.box('wood', (-3.6, y + q, zb + t), (-1.2, y + q + .035, zb + t + .26), W * 2.4)
        for i in range(8): x = -3.45 + i * .28; (jar(d, x, y + q + .035, zb + t + .13, ((.55, .1, .05), (.1, .25, .3), (.6, .42, .1))[i % 3], .06, .17) if q > 1.5 else cup(d, x, y + q + .035, zb + t + .12, BRASS, False))
    for x, z, L, yaw in ((1.0, -1.2, 1.7, 0), (1.0, -2.9, 1.7, 0), (3.3, -2.0, 1.7, math.pi / 2), (2.75, 1.15, 2.2, 0), (-3., 1.15, 1.9, 0)):
        with m.pen(x, y, z, yaw): m.box('wood', (-L / 2, .38, -.17), (L / 2, .44, .17), W * 2.6, .5); [m.boxes('wood', [[q - .04, 0, -.13], [q - .04, 0, .06]], [[q + .04, .38, -.06], [q + .04, .38, .13]], W * 2.) for q in (-L / 2 + .15, L / 2 - .15)]
    with m.pen(1.0, y, -2.05): m.box('wood', (-.8, .62, -.4), (.8, .67, .4), W * 2.8, .4); [m.box('wood', (a - .04, 0, b - .04), (a + .04, .62, b + .04), W * 2.) for a in (-.68, .68) for b in (-.3, .3)]; m.box('wood', (-.7, .5, -.32), (.7, .62, .32), W * 1.8, skip='UD')
    cup(d, .5, y + .67, -2.3); cup(d, 1.35, y + .67, -1.85); cup(d, 1.0, y + .67, -2.0, BRASS, True)
    with d.pen(.72, y + .67, -1.95): d.lathe('metal', [(0, .01), (.13, .01), (.16, .035), (.15, .03), (.12, .02)], (.45, .44, .42), 12, False); heap(d, (0, .02, 0), .07, 5, lambda q, p: q.ball('paint', p + [0, .02, 0], (.035, .02, .035), (.55, .33, .11), 6, 3))
    m.box('cloth', (2.1, y + .44, -.02 + 1.0), (3.4, y + .465, 1.3), (.42, .07, .07), skip='D'); m.box('cloth', (2.4, y, -4.5), (3.9, y + .02, -3.2), (.40, .31, .15), .6)
    d.quads('paint', [[[.2, y + 1.3, zb + t + .01], [.75, y + 1.3, zb + t + .01], [.75, y + 2.0, zb + t + .01], [.2, y + 2.0, zb + t + .01]]], (.60, .56, .47)); d.quads('paint', [[[.24, y + 1.62, zb + t + .014], [.71, y + 1.62, zb + t + .014], [.71, y + 1.96, zb + t + .014], [.24, y + 1.96, zb + t + .014]]], (.12, .25, .38)); d.tris('paint', [[[.28, y + 1.62, zb + t + .018], [.62, y + 1.62, zb + t + .018], [.44, y + 1.88, zb + t + .018]]], (.62, .64, .66))    # a calendar with a mountain
    maize(d, .4, 3.8, y + h1 - .2, -.35); maize(d, x0 + .1, -1.9, y + 1.95, 1.88)
    for i in range(14): a = x0 + .4 + i * (w - .8) / 13; d.ball('paint', (a, y + h1 - .32 - .1 * abs(math.sin(i * .725)), .14), .045, ((.80, .30, .02), (.82, .50, .03))[i % 2], 5, 3)    # marigolds over the door
    # firewood rack under the roof at the right side, and the sign with a tea glass
    with m.pen(x1 - .55, by, .75, math.pi / 2): m.boxes('wood', [[-.62, 0, -.3], [.56, 0, -.3]], [[-.56, 1., .3], [.62, 1., .3]], W * 1.6); m.box('wood', (-.6, .06, -.28), (.6, .1, .28), W * 1.6)
    with m.pen(0, y + 1.72, 2.32): m.box('wood', (-.75, -.02, -.02), (.75, .52, .02), (.09, .17, .20)); m.quads('paint', [[[-.71, .02, .024], [.71, .02, .024], [.71, .48, .024], [-.71, .48, .024]]], (.10, .24, .29)); g = (.70, .62, .45); m.quads('paint', [[[-.11, .08, .03], [.11, .08, .03], [.15, .32, .03], [-.15, .32, .03]]], g); m.quads('paint', [[[-.105, .10, .033], [.105, .10, .033], [.13, .25, .033], [-.13, .25, .033]]], (.36, .15, .05)); [m.beam('paint', (q, .35, .03), (q + .03, .45, .03), .018, g, sides=3) for q in (-.08, 0, .08)]; [m.quads('paint', [[[s * .45 - .18, q, .03], [s * .45 + .18, q, .03], [s * .45 + .18, q + .025, .03], [s * .45 - .18, q + .025, .03]]], g) for s in (-1, 1) for q in (.16, .26, .36)]
    marigold(d, -1.75, by, 1.75, 1.1); marigold(d, 1.75, by, 1.75, 1.); pot(d, -4.1, by, 1.5, .24); pot(d, -3.75, by, 1.65, .18, (.36, .15, .08), 'plaster')
    c = solid('Shop', [((x0 - .3, -2, zb - .3), (x1 + .3, by, 2.1)), ((-1.6, -.3, 2.1), (1.6, .14, 2.5)), ((x0, by, zb), (x1, by + h1 + h2, zb + t)), ((x0, by, zb), (x0 + t, by + h1, 0)), ((x1 - t, by, zb), (x1, by + h1, 0)), ((x0, Y, zb), (x1, Y + h2 + .8, 0)), ((-3.85, by, -1.6), (-1.65, by + .97, -.85)), ((-3.15, by, -3.75), (-2.05, by + .6, -3.05)), ((-3.6, by, -4.7), (-1.5, by + .6, -3.95)), ((.2, by, -2.45), (1.8, by + .67, -1.65)), ((x1 - .9, by, .1), (x1 - .2, by + 1, 1.4))]
              + [((x - .1, by, -.1), (x + .1, by + 2.4, .1)) for x in (-1.45, 1.45)] + [((x - .06, by, 1.94), (x + .06, by + 2, 2.06)) for x in (x0 - .1, -1.7, 1.7, x1 + .1)] + [((x - a / 2, by, z - b / 2), (x + a / 2, by + .44, z + b / 2)) for x, z, a, b in ((1.0, -1.2, 1.7, .34), (1.0, -2.9, 1.7, .34), (3.3, -2.0, .34, 1.7), (2.75, 1.15, 2.2, .34), (-3., 1.15, 1.9, .34))])
    from village_homes import door, garland; care = M('Care_to60')           # Maya's own door is round the corner; the flowers hang once her lamp burns
    with m.pen(x1, by, 0, math.pi / 2), d.pen(x1, by, 0, math.pi / 2), care.pen(x1, by, 0, math.pi / 2): door(m, d, 1.9, 1., 1.85, (.03, .20, .22), False); m.box('stone', (1.7, -.45, 0), (3.1, -.13, .7), (.33, .30, .27), skip='D'); garland(care, 1.9, 1., 1.85); marigold(care, 1.35, -.3, .5, 1.1)
    with care.pen(0, by, 1.72): [garland(care, x - 1.05, 2.1, 1.62) for x in (-3.05, 0, 3.05)]
    write('tea_shop', [m, d, f, c], cell=.09, crooked=33)
    write('care_tea', [care], ground=None, reach=1., crooked=33)
    s = M('Wood_to60'); firewood(s, -.55, 0, 1.1, .82, .5); write('tea_wood', [s], reach=1., cell=.05)

def platform(m, r0, r1, h0, h1, n=26):
    """a round stone seat in two steps around a tree"""
    for r, a, b in ((r0, -.6, h0), (r1, h0 - .05, h1)):
        t = np.arange(n + 1) * 2 * math.pi / n; p = np.stack([np.sin(t) * r, 0 * t, np.cos(t) * r], 1); q = p * .97; k = 3 if a < 0 else 2
        for i in range(k): ya, yb = a + (b - .1 - a) * i / k, a + (b - .1 - a) * (i + 1) / k; m.quads('stone', np.stack([p[:-1] + [0, ya, 0], p[1:] + [0, ya, 0], p[1:] + [0, yb, 0], p[:-1] + [0, yb, 0]], 1), vary((.27, .25, .22) if yb > .1 else (.20, .18, .13), n, .07))
        for i in range(n): u, v = p[i] * 1.03, p[i + 1] * 1.03; o, w = p[i] * .84, p[i + 1] * .84; e = np.array([0, b, 0]); j = np.array([0, G.normal(0, .012), 0]); c = vary((.34, .32, .28), 1, .1)[0]; g = (v - u) * .012; m.quads('stone', [[u + e + j + g, v + e + j - g, w + e + j - g, o + e + j + g], [u + e + j + g - [0, .12, 0], v + e + j - g - [0, .12, 0], v + e + j - g, u + e + j + g]], c)
        for _ in range(int(r * r * 5)): t0 = G.random() * 6.28; rr = r * .84 * G.random() ** .5; m.slab('stone', (math.sin(t0) * rr, b - .015 + G.normal(0, .006), math.cos(t0) * rr), .42, .34, .08, vary((.31, .29, .25), 1, .12)[0], t0, 6)
        m.lathe('earth', [(r * .86, b - .03), (0, b - .02)], (.15, .10, .06), n, False)
def chautari():
    import village_kit as kit; kit.G = np.random.default_rng(41); m, d = M('Platform_to200'), M('Offerings_to50_noshadow'); platform(m, 2.95, 2.05, .44, .84)
    m.box('stone', (-.75, -.4, 2.85), (.75, .2, 3.3), (.31, .29, .26), .5, 'D'); m.box('stone', (-.6, .3, 1.95), (.6, .64, 2.3), (.31, .29, .26), .5, 'D')
    # a small niche with a lamp and tika, flowers left this morning; an upright memory stone
    with m.pen(-1.35, .84, 1.0, -.5): m.box('stone', (-.28, 0, -.2), (.28, .62, .2), (.25, .23, .21), .3, 'D'); m.box('stone', (-.34, .62, -.26), (.34, .7, .26), (.30, .28, .25)); m.quads('stone', [[[-.34, .7, .26], [.34, .7, .26], [0, .95, 0], [0, .95, 0]], [[.34, .7, .26], [.34, .7, -.26], [0, .95, 0], [0, .95, 0]], [[.34, .7, -.26], [-.34, .7, -.26], [0, .95, 0], [0, .95, 0]], [[-.34, .7, -.26], [-.34, .7, .26], [0, .95, 0], [0, .95, 0]]], (.28, .26, .23)); m.box('paint', (-.16, .1, .19), (.16, .5, .205), DARK); m.ball('paint', (0, .3, .2), (.05, .07, .02), (.55, .05, .03), 6, 4)
    with d.pen(-1.35, .84, 1.0, -.5): [d.ball('paint', (x, .72 - .02 * abs(x) * 10, .27), .03, (.8, .33, .02), 5, 3) for x in np.linspace(-.3, .3, 8)]; d.lathe('brass', [(0, .12), (.05, .12), (.06, .15), (0, .135)], BRASS, 7); [d.ball('paint', (G.normal(0, .15), .02, G.uniform(.28, .4)), .025, (.75, .1, .08), 5, 3) for _ in range(7)]
    for i in range(3): a = np.arange(0, 6.4, .42); X = np.stack([np.sin(a) * .62 - .75, 1.55 + i * .05 + .02 * np.sin(a * 5), np.cos(a) * .62], 1); [d.beam('cloth', p, q, .022, ((.62, .08, .05), (.72, .5, .08), (.65, .62, .55))[i], sides=3, caps=False) for p, q in zip(X[:-1], X[1:])]           # threads wound round the trunk
    a, r = G.random(70) * 6.28, 2.85 * G.random(70) ** .5; d.litter(np.stack([np.cos(a) * r, np.where(r < 1.95, .875, .475), np.sin(a) * r], 1), .07, (.38, .28, .05)); d.foot((-2.6, 0, 2.2), (-.9, 0, 3.05), 4); d.foot((3.05, 0, -.6), (2.2, 0, -2.3), 5); d.foot((-2.3, 0, -2.2), (-3.05, 0, -.4), 5); d.beam('wood', (1.9, .86, .3), (2.3, .86, 1.3), .035, BAMBOO, sides=5)
    write('chautari', [m, d, solid('Platform', [((math.sin(a) * 0 - r * math.cos(a), -.6, -r * math.sin(a)), (r * math.cos(a), h, r * math.sin(a))) for r, h in ((2.95, .44), (2.05, .84)) for a in (.35, .785, 1.2)] + [((-.75, -.4, 2.85), (.75, .2, 3.3)), ((-.6, .3, 1.9), (.6, .64, 2.3))])], reach=2.5, cell=.08)
def roadside():
    """a flat stone with the tiger and goat board scratched into it, and two seats"""
    import village_kit as kit; kit.G = np.random.default_rng(43); m, d = M('Board_to120'), M('Pieces_to30_noshadow'); m.rock('stone', (0, .12, 0), (.62, .34, .56), (.27, .25, .22), .1, 10, 5); m.slab('stone', (0, .46, 0), .56, .52, .12, (.36, .34, .30), .2, 9, .1); s, y = .34, .487; g = (.10, .09, .08); L = lambda a, b, w=.008: (lambda p, q: (lambda n: d.quads('paint', [[p - n, q - n, q + n, p + n]] if np.cross(q - p, n)[1] > 0 else [[p + n, q + n, q - n, p - n]], g))(np.cross([0, 1, 0], (q - p) / np.linalg.norm(q - p)) * w / 2))(np.array([a[0], y, a[1]]), np.array([b[0], y, b[1]]))
    m.box('stone', (-.38, .4, -.38), (.38, .484, .38), (.37, .35, .31), .2)
    for i in range(5): t = -s + i * s / 2; L((t, -s), (t, s)); L((-s, t), (s, t))
    for a, b in (((-s, -s), (s, s)), ((-s, s), (s, -s)), ((-s, 0), (0, -s)), ((0, -s), (s, 0)), ((s, 0), (0, s)), ((0, s), (-s, 0))): L(a, b)
    for x, z in ((-s, -s), (s, -s / 2), (s / 2, 0), (-s / 2, s)): d.beam('brass', (x, y, z), (x, y + .055, z), .05, BRASS, sides=7, w2=.55)     # four tigers
    for x, z in ((0, 0), (-s / 2, 0), (0, s / 2), (s / 2, s), (0, -s / 2), (-s, s / 2), (s / 2, -s)): d.ball('stone', (x, y + .012, z), (.022, .014, .022), (.55, .53, .48), 6, 3)                    # goats are pebbles
    for i in range(4): d.ball('stone', (.52 + G.normal(0, .03), .47, .25 + i * .05), (.022, .014, .022), (.55, .53, .48), 6, 3)
    for k in (-1, 1): m.box('stone', (-.55, .30, k * 1.05 - .22), (.55, .42, k * 1.05 + .22), (.34, .32, .28), .4); [m.box('stone', (x - .12, -.3, k * 1.05 - .17), (x + .12, .3, k * 1.05 + .17), (.25, .23, .20), skip='UD') for x in (-.36, .36)]
    write('baghchal', [m, d, solid('Board', [((-.5, 0, -.45), (.5, .48, .45))] + [((-.55, 0, k * 1.05 - .22), (.55, .42, k * 1.05 + .22)) for k in (-1, 1)])], reach=1.2, cell=.05)
    m = M('Wall_to200'); n = 15; a = np.linspace(-1.9, 1.9, n + 1); r = 3.0                          # half ring of stone seat behind the tree
    for i in range(n): p = lambda q, rr, y: [math.sin(q) * rr, y, -math.cos(q) * rr]; u, v = a[i], a[i + 1]; c = vary((.28, .26, .23), 1, .1)[0]; m.quads('stone', [[p(u, r - .5, -.5), p(v, r - .5, -.5), p(v, r - .5, .44), p(u, r - .5, .44)], [p(v, r, -.5), p(u, r, -.5), p(u, r, .44), p(v, r, .44)]], c); m.quads('stone', [[p(u, r - .6, .46), p(v, r - .6, .46), p(v, r + .1, .46), p(u, r + .1, .46)], [p(u, r - .6, .34), p(v, r - .6, .34), p(v, r - .6, .46), p(u, r - .6, .46)], [p(v, r + .1, .34), p(u, r + .1, .34), p(u, r + .1, .46), p(v, r + .1, .46)]], np.array(c) * 1.2)
    write('seat_ring', [m, solid('Wall', [], [[[math.sin(q) * (r - .5), .46, -math.cos(q) * (r - .5)], [math.sin(q) * r, .46, -math.cos(q) * r], [math.sin(q2) * r, .46, -math.cos(q2) * r], [math.sin(q2) * (r - .5), .46, -math.cos(q2) * (r - .5)]] for q, q2 in zip(a[:-1], a[1:])] + [[[math.sin(q) * (r - .5), -.5, -math.cos(q) * (r - .5)], [math.sin(q2) * (r - .5), -.5, -math.cos(q2) * (r - .5)], [math.sin(q2) * (r - .5), .46, -math.cos(q2) * (r - .5)], [math.sin(q) * (r - .5), .46, -math.cos(q) * (r - .5)]] for q, q2 in zip(a[:-1], a[1:])])], reach=1.5)
def stones():
    """six loose stones of the lower footpath, all different"""
    for i in range(6): import village_kit as kit; kit.G = np.random.default_rng(60 + i); m = M('Stone_to90'); m.slab('stone', (0, .06, 0), .52 + .05 * (i % 3), .40, .2, vary((.36, .34, .30), 1, .08)[0], .3 * i, 7 + i % 2, .16); m.leaves(np.stack([G.normal(0, .4, 9), 0 * G.random(9) + .03, G.normal(0, .3, 9)], 1), .05, MOSS); write(f'path_stone_{i + 1}', [m, solid('Stone', [((-.42, -.12, -.3), (.42, .06, .3))])], reach=.6, cell=.05)

def paws():
    """one muddy print, walking to +z; and the stones a cat likes: small ones to stop on, a broad one that is warm in the sun"""
    import village_kit as kit; mud = (.075, .045, .03); m = M('Paw_to50_noshadow')
    def pad(x, z, rx, rz, n, tilt=0., lobes=0.):
        a = np.arange(n + 1) * 2 * math.pi / n; k = 1 + lobes * np.cos(3 * a); u, v = np.sin(a) * rx * k, np.cos(a) * rz * k; c, s = math.cos(tilt), math.sin(tilt); p = np.stack([x + u * c + v * s, 0 * a, z + v * c - u * s], 1); dark, edge = np.array(mud) * .7, np.array(mud) * 1.35; m.tris('paint', np.stack([np.broadcast_to([x, .004, z], (n, 3)), p[:-1], p[1:]], 1), np.broadcast_to([dark, edge, edge], (n, 3, 3)))
    pad(0, -.014, .036, .030, 15, 0, .13); [pad(x, z, .0125, .0185, 8, t) for x, z, t in ((-.043, .017, -.5), (-.016, .042, -.15), (.016, .042, .15), (.043, .017, .5))]; write('paw_print', [m], ao=False)
    kit.G = np.random.default_rng(78); m = M('Stone_to90'); m.slab('stone', (0, .23, 0), .42, .36, .4, (.33, .32, .30), .3, 8, .05); write('flat_stone', [m, solid('Stone', [((-.36, -.1, -.3), (.36, .23, .3))])], reach=.8, cell=.05)        # at the river, for a fish
    for name, seed, top, rocks, tufts in (('paw_stone', 71, .22, ((0, 0, .72, .30, .56), (.62, .42, .30, .16, .24)), 5), ('warm_stone', 72, .34, ((0, 0, 1.75, .52, 1.35), (1.55, 1.0, .55, .30, .42), (-1.6, -.75, .5, .34, .5), (-1.3, 1.1, .3, .16, .26)), 9)):
        kit.G = G = np.random.default_rng(seed); m = M('Stone_to140')
        for i, (x, z, rx, ry, rz) in enumerate(rocks): m.rock('stone', (x, 0, z), (rx, ry, rz), vary((.33, .29, .25) if seed == 71 else (.46, .36, .26), 1, .08)[0], 0, 10, 6)
        for part in m.parts.values():                                       # worn flat where a cat lies
            for v, *_ in part: v[..., 1] = np.minimum(v[..., 1], top + .012 * np.sin(v[..., 0] * 5) * np.cos(v[..., 2] * 6))
        x, _, rx, _, rz = rocks[0]; [m.tuft((math.sin(q) * rx * 1.02, -.02, math.cos(q) * rz * 1.02), G.uniform(.16, .34)) for q in np.linspace(.3, 6.3, tufts) + G.normal(0, .2, tufts)]
        write(name, [m, solid('Stone', [((-rx * .85, -.3, -rz * .85), (rx * .85, top, rz * .85))])], reach=1., cell=.06)

def bagh():
    """Hajurba's good board and its pieces, seen from very near: scenes/baghchal.tscn. The points are .095 apart; row 0 is his side (-z)"""
    s, y = .095, .058; m = M('Board_to40'); dark, inlay = np.array((.20, .085, .035)), (.62, .46, .22)
    for i in range(6): m.box('wood', (-.25 + i * .0835, .008, -.25), (-.25 + (i + 1) * .0835 - .0012, y - .002, .25), vary(dark * 1.25, 1, .13)[0], .1)
    for a, b in (((-.262, -.262), (.262, -.246)), ((-.262, .246), (.262, .262)), ((-.262, -.262), (-.246, .262)), ((.246, -.262), (.262, .262))): m.box('wood', (a[0], 0, a[1]), (b[0], y + .006, b[1]), dark * .8, .1)
    for i, x in enumerate((-.262, .262)):
        for z in (-.262, .262): m.box('brass', (x - .022 if i else x - .002, -.001, z - (.022 if z > 0 else .002)), (x + .002 if i else x + .022, y + .0075, z + (.002 if z > 0 else .022)), BRASS)
    L = lambda a, b, w=.0036: (lambda p, q: (lambda n: m.quads('paint', [[p - n, q - n, q + n, p + n]] if np.cross(q - p, n)[1] > 0 else [[p + n, q + n, q - n, p - n]], inlay))(np.cross([0, 1, 0], (q - p) / np.linalg.norm(q - p)) * w / 2))(np.array([a[0] * s, y, a[1] * s]), np.array([b[0] * s, y, b[1] * s]))
    for i in range(-2, 3): L((i, -2), (i, 2)); L((-2, i), (2, i))
    for a, b in (((-2, -2), (2, 2)), ((-2, 2), (2, -2)), ((-2, 0), (0, -2)), ((0, -2), (2, 0)), ((2, 0), (0, 2)), ((0, 2), (-2, 0))): L(a, b)
    for x in range(-2, 3):
        for z in range(-2, 3): m.beam('paint', (x * s, y - .002, z * s), (x * s, y + .0006, z * s), .017, inlay, sides=10)
    write('bagh_board', [m], reach=.3, cell=.012)
    m = M('Tiger_to40'); T = m.pen(k=1.42); T.__enter__(); gold = np.array((.80, .40, .055)); st = (.07, .03, .012)      # sitting, polished brass, looking at +z
    m.lathe('paint', [(0, 0), (.021, 0), (.0215, .004), (.017, .007)], gold * .7, 12); m.ball('paint', (0, .019, -.003), (.0145, .015, .0165), gold, 10, 6); m.ball('paint', (0, .031, .004), (.0112, .014, .0105), gold, 10, 6)
    m.ball('paint', (0, .0475, .0085), (.0125, .0112, .0115), gold * 1.05, 10, 6); m.ball('paint', (0, .044, .0185), (.0066, .005, .005), gold * 1.25, 8, 4); m.ball('paint', (0, .0467, .0226), (.0024, .0018, .0016), st, 6, 3)
    for x in (-1, 1):
        m.ball('paint', (x * .0092, .0575, .006), (.0042, .0046, .0025), gold, 7, 4); m.ball('paint', (x * .0046, .0502, .0186), (.0017, .0021, .0012), st, 6, 3); m.beam('paint', (x * .0068, .024, .0125), (x * .0072, .004, .0165), .0075, gold, sides=7, w2=.9); m.ball('paint', (x * .0072, .0065, .0185), (.005, .0032, .0062), gold * 1.1, 7, 4); m.ball('paint', (x * .013, .011, .001), (.006, .0085, .0115), gold, 7, 4)
        for z, w in ((-.013, .011), (-.004, .012), (.004, .0112)): m.beam('paint', (x * .0142 * (1 if z > -.01 else .82), .014, z), (x * .006, .0335, z + .002), .0026, st, sides=4)
        m.beam('paint', (x * .0052, .0578, .0125), (x * .0015, .0545, .0175), .0018, st, sides=4)
    t = [(0, .010, -.018), (.010, .010, -.025), (.020, .013, -.020), (.0225, .020, -.012)]; [m.beam('paint', a, b, .0052, gold if i < 2 else st, sides=6) for i, (a, b) in enumerate(zip(t[:-1], t[1:]))]
    T.__exit__(None, None, None); write('bagh_tiger', [m], reach=.06, cell=.005)
    m = M('Goat_to40'); w = np.array((.80, .74, .62)); h = (.16, .10, .06)
    with m.pen(k=1.5):                                                        # standing, white clay, horns laid back, a beard, a red collar
        m.ball('paint', (0, .0175, -.003), (.0088, .0092, .0145), w, 10, 6); m.beam('paint', (0, .0205, .0075), (0, .0305, .0125), .0098, w, sides=8, w2=.72); m.beam('paint', (0, .0240, .0088), (0, .0262, .0101), .0112, (.55, .04, .03), sides=8)
        m.beam('paint', (0, .0335, .0110), (0, .0290, .0245), .0092, w * 1.04, sides=8, w2=.58); m.ball('paint', (0, .0288, .0245), (.0027, .0024, .0018), h, 6, 3); m.beam('paint', (0, .0270, .0205), (0, .0195, .0195), .0036, w * .72, sides=5, w2=.25)
        for x in (-1, 1):
            m.beam('paint', (x * .0028, .0365, .0125), (x * .0042, .0440, .0070), .0034, h, sides=6, w2=.7); m.beam('paint', (x * .0042, .0440, .0070), (x * .0062, .0445, -.0010), .0024, h, sides=6, w2=.35)
            m.beam('paint', (x * .0036, .0340, .0118), (x * .0125, .0300, .0100), .0042, w * .82, sides=5, w2=.45); m.ball('paint', (x * .0040, .0332, .0158), (.0012, .0015, .0015), (.02, .012, .012), 6, 3)
            for z in (-.0125, .0055): m.beam('paint', (x * .0052, .0150, z), (x * .0058, .0030, z + .0006), .0046, w * .86, sides=6, w2=.8); m.beam('paint', (x * .0058, .0032, z + .0006), (x * .0058, 0, z + .001), .0042, h, sides=6)
        m.beam('paint', (0, .0220, -.0160), (0, .0285, -.0195), .0042, w, sides=5, w2=.5)
    write('bagh_goat', [m], reach=.05, cell=.005)
    m = M('Walnut_to40'); n = (.33, .19, .085); m.ball('paint', (0, .0205, 0), (.0185, .0205, .0172), n, 11, 8); a = np.linspace(-1.55, 1.55, 13)      # stands in for the fourth tiger
    [m.beam('paint', (0, .0205 + .0212 * math.sin(p), k * .0180 * math.cos(p)), (0, .0205 + .0212 * math.sin(q), k * .0180 * math.cos(q)), .0034, np.array(n) * .7, sides=4) for k in (-1, 1) for p, q in zip(a[:-1], a[1:])]; write('bagh_walnut', [m], reach=.04, cell=.004)
PLACES = dict(tea_shop=tea, chautari=chautari, baghchal=roadside, path_stones=stones, paws=paws, bagh_board=bagh)
