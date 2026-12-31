"""What the story asks for at places far apart: stepping stones, a torn map, coal, combs, books, the star's hollow, colours for Holi, the oil lamps and garlands of Tihar."""
from village_kit import *
from village_homes import W
from village_jobs import start
MARI = ((.80, .30, .02), (.82, .52, .03)); SNOW = (.60, .66, .81); DYES = ((.80, .05, .28), (.86, .50, .03), (.06, .42, .14), (.30, .10, .50), (.05, .30, .62))

def ford():
    """flat stones to walk over the river on; 0 is their top"""
    for i in (1, 2):
        start(700 + i); m = M('Stone_to140'); n = 9; a = -np.arange(n) * 2 * math.pi / n + G.normal(0, .1, n); r = G.uniform(.55, .66, n); ring = lambda k, y: np.stack([np.cos(a) * r * k, 0 * a + y, np.sin(a) * r * k * .88], 1); j = np.roll(np.arange(n), -1); c = np.array((.36, .345, .32))
        R = [ring(.88, 0), ring(1., -.05), ring(1.04, -.13), ring(1.1, -1.3)]; m.tris('paint', np.stack([np.broadcast_to([0, .012, 0], R[0].shape), R[0], R[0][j]], 1), vary(c, n, .04))
        for A, B, k in zip(R[:-1], R[1:], (1.05, .86, .42)): m.quads('paint', np.stack([A[j], A, B, B[j]], 1), vary(c * k, n, .06))        # the lowest part is always wet
        [m.ball('leaf', (math.cos(q) * .6, -.09, math.sin(q) * .53), (.12, .05, .1), MOSS, 6, 3) for q in G.uniform(0, 6.28, 3)]
        write(f'ford_stone_{i}', [m, solid('Stone', [((-.52, -1.3, -.46), (.52, 0, .46))])], ground=None, reach=.8, cell=.06)

def finds():
    start(711); m = M('Paper_to40_noshadow'); w, h = .24, .34; u, v = np.meshgrid(np.linspace(-1, 1, 6), np.linspace(0, 1, 5)); edge = .02 * np.sin(np.arange(30) * 7.3).reshape(5, 6)      # a torn page, leaning against a stone behind it
    P = np.stack([u * w + edge * (abs(u) > .9), v * h * .94 + edge * (v > .9), -v * .16 + .03 * u * u + .015 * np.sin(v * 5 + u)], -1); q = np.stack([P[:-1, :-1], P[:-1, 1:], P[1:, 1:], P[1:, :-1]], 2).reshape(-1, 4, 3)
    m.quads('paint', q, vary((.66, .57, .38), 20, .03), both=True); at = lambda a, b: np.array([a * w, b * h * .94, -b * .16 + .03 * a * a + .015 * math.sin(b * 5 + a) + .006])
    S = [(-.6, .7), (-.25, .82), (.1, .62), (.45, .75), (.3, .34), (-.35, .3), (.7, .5)]; [m.beam('paint', at(*S[a]), at(*S[b]), .007, (.12, .20, .30), h=.003) for a, b in ((0, 1), (1, 2), (2, 3), (2, 4), (4, 5), (3, 6))]; [m.ball('paint', at(*s), (.015, .015, .005), (.05, .10, .20), 6, 2) for s in S]
    [m.beam('paint', at(-.7, y), at(-.7 + l, y), .006, (.16, .10, .06), h=.003) for y, l in ((.2, .9), (.14, 1.2), (.08, .7))]; write('map_scrap', [m], ao=False)
    start(712); m = M('Coal_to60'); [m.rock('stone', p, r, c, 0, 6, 4) for p, r, c in (((0, .13, 0), (.21, .17, .18), (.045, .042, .055)), ((.12, .20, .07), (.10, .09, .10), (.075, .075, .10)), ((-.13, .08, .1), (.11, .09, .10), (.035, .032, .04)))]; write('coal_lump', [m], cell=.04, reach=.5)
    start(713); m = M('Comb_to90_noshadow'); a = np.linspace(0, math.pi, 10); R, t = .36, .075; P = np.stack([-np.cos(a) * R, -np.sin(a) * R * 1.12, 0 * a], 1); tone = lambda p: np.array((.62, .33, .05)) * (.42 + .8 * np.clip(1 + p[:, 1:2] / R, 0, 1))
    for z, k in ((t, 1), (-t, -1)): m.tris('cloth', np.stack([np.broadcast_to([0, 0, z], (9, 3)), P[:-1] + [0, 0, z], P[1:] + [0, 0, z]], 1)[:, ::k], tone)
    m.quads('cloth', np.stack([P[:-1] + [0, 0, -t], P[1:] + [0, 0, -t], P[1:] + [0, 0, t], P[:-1] + [0, 0, t]], 1), (.36, .17, .035), both=True)
    for y in np.arange(-.36, -.03, .062):                                     # cells, and a few bees that stayed at home
        for x in np.arange(-.30, .31, .072): x += .036 * (round(y / .062) % 2); math.hypot(x, y / 1.12) < R - .05 and m.quads('paint', [[[x, y - .026, t + .004], [x + .024, y, t + .004], [x, y + .026, t + .004], [x - .024, y, t + .004]]], (.30, .13, .02))
    for x, y in ((-.12, -.12), (.08, -.2), (.17, -.08), (-.02, -.29), (-.2, -.2)): m.ball('paint', (x, y, t + .015), (.024, .014, .012), (.10, .055, .02), 6, 3)
    write('comb_wild', [m], ao=False)
    start(714); m = M('Lip_to180'); m.rock('stone', (0, .16, -.35), (.72, .26, .74), (.33, .28, .25), .35, 9, 5); m.rock('stone', (.42, .06, -.5), (.4, .3, .5), (.30, .25, .23), .2, 7, 4); write('comb_lip', [m], ground=None, reach=1., cell=.08)
    start(715); m = M('Book_to40_noshadow'); c = np.array((.50, .07, .05)); m.box('cloth', (-.17, 0, -.125), (.17, .012, .125), c); m.box('cloth', (-.17, .058, -.125), (.17, .07, .125), c); m.box('cloth', (-.178, 0, -.125), (-.165, .07, .125), c * .8); m.box('paint', (-.165, .012, -.115), (.155, .058, .115), (.66, .60, .46))
    m.quads('paint', [[[-.09, .0715, .05], [.10, .0715, .05], [.10, .0715, -.03], [-.09, .0715, -.03]]], (.72, .60, .28)); [m.quads('paint', [[[-.07, .073, z + .005], [l, .073, z + .005], [l, .073, z - .005], [-.07, .073, z - .005]]], (.12, .07, .05)) for z, l in ((.03, .07), (.01, .04), (-.012, .06))]; write('school_book', [m], ao=False)

def hollow():
    """a small hollow in the snow, kept open by somebody warm, and the blanket of the shepherd over him"""
    start(721); m = M('Snow_to500'); n = 26; a = -np.arange(n) * 2 * math.pi / n; j = np.roll(np.arange(n), -1); wob = 1 + .10 * np.sin(a * 3 + 1) + .05 * np.sin(a * 5); low = 1 - .72 * np.exp(-((np.angle(np.exp(1j * (a + 2.2)))) / .5) ** 2)            # open where one comes in
    R = [np.stack([np.cos(a) * r * wob, y * (low if y > .08 else 1) + 0 * a, np.sin(a) * r * wob], 1) for r, y in ((.55, .02), (.86, .05), (1.08, .20), (1.26, .34), (1.5, .30), (1.95, .12), (2.6, -.06))]
    m.tris('paint', np.stack([np.broadcast_to([0, .015, 0], R[0].shape), R[0], R[0][j]], 1), np.array(SNOW) * (.80, .87, .97))
    for i, (A, B) in enumerate(zip(R[:-1], R[1:])): m.quads('paint', np.stack([A[j], A, B, B[j]], 1), vary(np.array(SNOW) * ((.84, .90, .98) if i < 3 else 1), n, .012))
    write('snow_hollow', [m], ground=None, reach=1.5, cell=.08)
    start(722); m = M('Wool_to120'); K, L = 9, 18; b = np.linspace(-2.15, 2.15, L); t = np.linspace(0, 1, K); T, B = np.meshgrid(t, b, indexing='ij')          # a low dome, open in front (+z)
    r = .01 + .63 * T; fold = 1 + .05 * np.sin(B * 7) * T ** 2; y = .36 * (1 - T ** 2.4) + .035 * np.sin(B * 6 + T * 3) * T + .012; P = np.stack([np.sin(B) * r * fold * 1.1, y, -np.cos(B) * r * fold * .86 - .06], -1); q = np.stack([P[:-1, :-1], P[1:, :-1], P[1:, 1:], P[:-1, 1:]], 2).reshape(-1, 4, 3)
    c = np.where((np.arange(K - 1)[:, None] == 6) & np.ones(L - 1, bool), 0, 1).ravel()[:, None]; k = np.where(c == 0, np.array((.46, .30, .16)), np.array((.20, .115, .065))) * (1 + G.normal(0, .05, (len(q), 1))); m.quads('cloth', q, k, both=True); write('old_blanket', [m], ground=None, reach=.6, cell=.05)

def holi():
    start(731); m = M('Bowls_to70'); m.box('wood', (-.62, .36, -.3), (.62, .42, .3), W * 2.4, .4); [m.beam('wood', (x, -.1, z), (x, .37, z), .07, W * 1.8) for x in (-.55, .55) for z in (-.24, .24)]
    for i, (x, z) in enumerate(((-.42, .04), (0., .1), (.42, .04), (-.21, -.17), (.21, -.17))):
        s = 1. if i < 3 else .74
        with m.pen(x, .42, z, 0, 0, 0, s): m.lathe('brass', [(.09, 0), (.18, .06), (.195, .062), (.17, .05)], BRASS, 12); m.lathe('paint', [(.172, .052), (.10, .115), (.03, .165), (0, .172)], np.array(DYES[i]), 9, False)
    for _ in range(16): i = G.integers(5); m.slab('paint', (G.normal(0, .5), .425 if G.random() < .3 else .014, G.uniform(.32, .7)), .05, .04, .004, np.array(DYES[i]), 0, 6, .4) if G.random() < .8 else None
    write('colour_bowls', [m, solid('Table', [((-.62, 0, -.3), (.62, .5, .3))])], reach=.6, cell=.05)
    start(732); m = M('Wall_to120'); f = M('Far_from120_noshadow'); white = (.70, .66, .57); m.box('plaster', (-1.8, -.6, -.17), (1.8, 1.95, .17), stain(white, 0, .35, k=.3), .6, 'D'); m.tiles('slate', (-1.95, 1.93, .36), (1.95, 1.93, .36), (-1.95, 2.12, 0), (1.95, 2.12, 0), SLATE, tw=.5, tl=.45, moss=.2); f.box('paint', (-1.8, -.5, -.17), (1.8, 2.05, .17), white, skip='D')
    with m.pen(0, 0, 0, math.pi): m.tiles('slate', (-1.95, 1.93, .36), (1.95, 1.93, .36), (-1.95, 2.12, 0), (1.95, 2.12, 0), SLATE, tw=.5, tl=.45, moss=.2)
    m.foot((-1.8, 0, .22), (1.8, 0, .22), 5); write('white_wall', [m, f, solid('Wall', [((-1.8, -.6, -.2), (1.8, 2.1, .2))])], reach=1.5)
    m = M('Splash_to90_noshadow'); cat = np.array([(-.30, .02), (.22, .02), (.27, .10), (.25, .28), (.34, .40), (.43, .56), (.40, .62), (.30, .52), (.20, .40), (.13, .52), (.10, .68), (.115, .84), (.06, .93), (.035, 1.06), (-.035, .97), (-.11, .97), (-.175, 1.06), (-.20, .93), (-.255, .84), (-.23, .70), (-.16, .60), (-.24, .44), (-.31, .24)])      # he sits, looks at you, and has the tail up
    z0 = .181; blob = lambda p, r, c, z: (lambda a, R: m.tris('paint', np.stack([np.broadcast_to([p[0], p[1], z], (15, 3)), np.stack([p[0] + np.cos(a) * R, p[1] + np.sin(a) * R, 0 * a + z], 1), np.stack([p[0] + np.cos(np.roll(a, -1)) * np.roll(R, -1), p[1] + np.sin(np.roll(a, -1)) * np.roll(R, -1), 0 * a + z], 1)], 1), c))(np.arange(15) * 2 * math.pi / 15, r * G.uniform(.62, 1.15, 15))
    for i in range(24): x, y = (G.uniform(-1.35, 1.35), G.uniform(.35, 1.6)) if i > 9 else (G.normal(0, .42), G.uniform(.2, 1.15)); r = G.uniform(.18, .40); x = np.clip(x, -1.78 + r * 1.2, 1.78 - r * 1.2); c = np.array(DYES[i % 5]) * G.uniform(.9, 1.2); z = z0 + i * .0008; blob((x, max(y, r * 1.1)), r, c, z); [blob((np.clip(x + math.cos(k) * r * d, -1.7, 1.7), np.clip(y + math.sin(k) * r * d, .08, 1.85)), r * s, c, z) for k, d, s in zip(G.uniform(0, 6.28, 5), G.uniform(1.15, 1.7, 5), G.uniform(.06, .16, 5))]; G.random() < .5 and m.quads('paint', [[[x - .02, max(y - r * 2.2, .05), z], [x + .02, max(y - r * 2.2, .05), z], [x + .03, y, z], [x - .03, y, z]]], c)
    [m.tris('paint', [[[*p, z0 + .022] for p in t]], np.array(white) * 1.04) for t in ears(cat)]; write('holi_wall', [m], ao=False)

def ears(P):
    """cuts a flat outline into triangles, counter-clockwise"""
    P = [np.array(p, float) for p in P]; cross = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); area = sum(P[i - 1][0] * P[i][1] - P[i][0] * P[i - 1][1] for i in range(len(P))); P = P if area > 0 else P[::-1]; out = []
    while len(P) > 3:
        for i in range(len(P)):
            a, b, c = P[i - 1], P[i], P[(i + 1) % len(P)]
            if cross(a, b, c) > 0 and not any(cross(a, b, p) > 0 and cross(b, c, p) > 0 and cross(c, a, p) > 0 for p in P if not any(p is q for q in (a, b, c))): out.append((a, b, c)); P.pop(i); break
        else: raise ValueError('outline crosses itself')
    return out + [tuple(P)]

def tihar():
    """a small clay lamp with its wick, its flame, a string of marigolds between two posts, and a rangoli of coloured powder"""
    spout = lambda a: 1 + .42 * np.maximum(0, np.cos(a)) ** 7; clay = lambda m: (m.lathe('plaster', [(.048, 0), (.082, .018), (.100, .044), (.103, .056), (.096, .060), (.086, .052), (.070, .040)], lambda v: (np.array((.44, .155, .07)) * (.72 + 5.5 * v[:, 1:2])).astype(np.float32), 18, shape=spout), m.lathe('paint', [(.090, .050), (0, .050)], (.42, .25, .03), 18, shape=spout), m.beam('cloth', (0, .051, .055), (0, .062, .118), .010, (.62, .55, .42), sides=5))
    def flame(m):
        q = .06; m.tris('flame', [[[-q, .06 - q, .115], [q, .06 - q, .115], [q, .06 + q, .115]], [[-q, .06 - q, .115], [q, .06 + q, .115], [-q, .06 + q, .115]]], uv=[[[0, 1], [1, 1], [1, 0]], [[0, 1], [1, 0], [0, 0]]])          # a card; art/models/village/flame.gdshader draws the fire
    start(741); m = M('Clay_to60_noshadow'); clay(m); write('diya', [m], ao=False); m = M('Flame_to160_noshadow'); flame(m); write('diya_flame', [m], ground=None, ao=False); m = M('Lamp_to150_noshadow'); clay(m); flame(m); write('diya_lit', [m], ao=False)
    m = M('Moss_to90_noshadow'); m.clump((0, 0, .02), (.27, .27, .12), (.09, .16, .035), 9, 5, 14, .11); m.clump((.17, -.12, .03), (.14, .16, .09), (.12, .18, .04), 7, 4, 8, .09); write('moss_pad', [m], ground=None, ao=False)
    start(742); m = M('String_to130_noshadow'); q = np.linspace(-1, 1, 15); y = -.26 * (1 - q * q); [m.ball('paint', (x, h, 0), .058, MARI[i % 2], 5, 2, False) for i, (x, h) in enumerate(zip(q, y))]; [m.quads('leaf', [[[x - .05, h - .03, .02], [x, h - .24, .03], [x + .05, h - .03, .02], [x, h, .01]]], (.07, .16, .03), both=True) for x, h in list(zip(q, y))[1:-1:2]]; [m.ball('paint', (x, -.07 * k, 0), .05, MARI[k % 2], 5, 2, False) for x in (-1, 1) for k in range(1, 6)]; write('garland_swag', [m], ao=False)
    start(743); m = M('Powder_to90_noshadow'); y = .012; ring = lambda r0, r1, c, n=24, s=0., k=1.: m.quads('paint', [[[math.cos(a) * r0, y, -math.sin(a) * r0], [math.cos(a) * r1, y, -math.sin(a) * r1], [math.cos(b) * r1, y, -math.sin(b) * r1], [math.cos(b) * r0, y, -math.sin(b) * r0]] for a, b in ((s + i * 6.2832 / n, s + (i + k) * 6.2832 / n) for i in range(n))], c)
    petal = lambda a, r0, r1, w, c, h: m.quads('paint', [[[math.cos(a) * r0, h, -math.sin(a) * r0], [math.cos(a - w) * (r0 + r1) / 2, h, -math.sin(a - w) * (r0 + r1) / 2], [math.cos(a) * r1, h, -math.sin(a) * r1], [math.cos(a + w) * (r0 + r1) / 2, h, -math.sin(a + w) * (r0 + r1) / 2]]], c)
    ring(.74, .80, (.76, .72, .66)); ring(.0001, .74, (.62, .06, .20)); [petal(i * .7854, .20, .72, .30, DYES[1], .017) for i in range(8)]; [petal(i * .7854, .30, .60, .17, (.76, .72, .66), .021) for i in range(8)]; [petal((i + .5) * .7854, .44, .73, .16, DYES[2], .022) for i in range(8)]; [petal(i * .7854, .02, .30, .5, DYES[4], .025) for i in range(8)]
    [m.slab('paint', (math.cos(a) * .88, .016, math.sin(a) * .88), .04, .04, .004, (.76, .72, .66), 0, 7, .1) for a in np.arange(16) * .3927]; write('rangoli', [m], ao=False)

def secrets():
    """what lies at the ends of the paw trails (data/trails.json): eleven small odd things, each on a stone of its own or in a hollow. 0 is the ground, +z is where one comes from"""
    stone = lambda m, top=.15, r=(.42, .34), c=(.36, .33, .29), at=(0, 0): m.slab('stone', (at[0], top, at[1]), *r, top + .25, c, G.uniform(0, 1), 8, .12); new = lambda n: (start(750 + n), M('Secret_to70_noshadow'))[1]; end = lambda name, m: write('secret_' + name, [m], reach=.6, cell=.04)
    m = new(1); stone(m, .16, c=(.46, .36, .26)); t = np.linspace(0, 1, 7); w = .055 * np.sin(np.pi * np.clip(t * .92 + .06, 0, 1)) ** .7; mid = np.stack([-.17 + .34 * t, .195 + .035 * (t - .4) ** 2 * 4, .05 * np.sin(t * 2.6)], 1); side = np.array([.1, .12, 1.])      # a white feather
    for s_, k in ((1, 1.), (-1, .86)): A, B = mid[:, None], (mid + s_ * side * w[:, None] + [-.02, 0, 0])[:, None]; m.quads('paint', np.concatenate([A[:-1], A[1:], B[1:], B[:-1]], 1), np.array((.80, .78, .72)) * k, both=True)
    m.beam('paint', (-.25, .205, -.01), mid[5] + [0, .004, 0], .008, (.62, .58, .48), sides=4); end('feather', m)
    m = new(2); stone(m, .20, (.36, .30)); w, h = np.array((.80, .74, .62)), (.16, .10, .06)                                                        # a goat for bagh chal, of white clay
    with m.pen(0, .215, 0, .5, k=5.6):
        m.ball('paint', (0, .0175, -.003), (.0088, .0092, .0145), w, 9, 5); m.beam('paint', (0, .0205, .0075), (0, .0305, .0125), .0098, w, sides=7, w2=.72); m.beam('paint', (0, .0240, .0088), (0, .0262, .0101), .0112, (.55, .04, .03), sides=7); m.beam('paint', (0, .0335, .0110), (0, .0290, .0245), .0092, w * 1.04, sides=7, w2=.58)
        for x in (-1, 1): m.beam('paint', (x * .0028, .0365, .0125), (x * .0045, .0440, .0050), .0034, h, sides=5, w2=.5); m.beam('paint', (x * .0036, .0340, .0118), (x * .0125, .0300, .0100), .0042, w * .82, sides=4, w2=.45); [m.beam('paint', (x * .0055, .0150, z), (x * .0058, 0, z), .0046, w * .82, sides=5, w2=.8) for z in (-.0125, .0055)]
    end('goat', m)
    m = new(3); red = np.array((.50, .035, .03)); m.ball('cloth', (0, .13, 0), .13, red, 10, 6)                                                        # a ball of wool, and its thread that goes away
    for k in range(7): a = np.linspace(0, 2 * math.pi, 11); u, v = G.normal(size=(2, 3)); u /= np.linalg.norm(u); v = np.cross(u, v); v /= np.linalg.norm(v); P = np.outer(np.cos(a), u) * .134 + np.outer(np.sin(a), v) * .134 + [0, .13, 0]; [m.beam('cloth', p, q, .016, red * (1.35 if k % 2 else .75), sides=3, caps=False) for p, q in zip(P[:-1], P[1:])]
    t = np.linspace(0, 1, 26); P = np.stack([.12 + 1.5 * t + .10 * np.sin(t * 13), .035 + .012 * np.sin(t * 9), .06 - .9 * t ** 2 + .22 * np.sin(t * 10)], 1); [m.beam('cloth', p, q, .018, red * 1.2, sides=3, caps=False) for p, q in zip(P[:-1], P[1:])]; end('wool', m)
    m = new(4); m.rock('stone', (0, .16, -.10), (.34, .30, .24), (.30, .28, .26), 0, 7, 4)                                                               # the tag of miner 17, against a stone
    with m.pen(.02, .22, .21, .12, -.55, 0, 1.3):
        for z, k in ((0, .62), (.008, 1.)): a = np.arange(16) * math.pi / 8; r = .115 if z == 0 else .100; P = np.stack([np.cos(a) * r, np.sin(a) * r, 0 * a + z], 1); m.tris('paint', np.stack([np.broadcast_to([0, 0, z], P.shape), P, np.roll(P, -1, 0)], 1), np.array((.86, .56, .13)) * k)
        [m.beam('paint', (*p, .012), (*q, .012), .016, (.12, .07, .02), h=.006) for p, q in (((-.036, .046), (-.036, -.05)), ((-.036, .046), (-.054, .028)), ((-.004, .044), (.052, .044)), ((.052, .044), (.012, -.05)))]; m.beam('paint', (0, .082, .010), (0, .082, .014), .022, (.05, .03, .02), sides=6)
    end('tag', m)
    m = new(5); m.slab('stone', (0, .17, 0), .66, .22, .4, (.37, .35, .32), 0, 9, .08)                                                                     # seven evenings, in marigolds
    for i in range(7): k = i / 6; c = np.array((.86, .42, .02)) * (1 - k) + np.array((.13, .075, .04)) * k; r = .062 - .016 * k; x = -.48 + .16 * i; m.ball('paint', (x, .20 + r * .4, .015 * (-1) ** i), (r, r * .62, r), c * .8, 7, 3, False); m.bloom((x, .20 + r * .75, .015 * (-1) ** i), r * .95, c); m.bloom((x, .20 + r * .95, .015 * (-1) ** i), r * .6, c * 1.15)
    end('calendar', m)
    m = new(6); stone(m, .22, (.50, .38), (.40, .38, .35)); u, v = np.meshgrid(np.linspace(0, 1, 6), np.linspace(0, 1, 5)); x = -.30 + .62 * u - .10 * v * v; z = -.18 + .40 * v + .05 * np.sin(u * 5); y = .25 + .018 * np.sin(u * 11 + v * 4) + .03 * (u > .9)       # a torn piece of prayer flag with a stone on it, not on the ground
    P = np.stack([np.where((u > .7) & (v > .6), x - .12, x), y, z], -1); m.quads('cloth', np.stack([P[1:, :-1], P[1:, 1:], P[:-1, 1:], P[:-1, :-1]], 2).reshape(-1, 4, 3), (.07, .17, .46), both=True)
    for k in range(3): m.quads('paint', [[[-.18, .278, -.05 + .08 * k], [.14, .278, -.05 + .08 * k], [.14, .278, -.065 + .08 * k], [-.18, .278, -.065 + .08 * k]]], (.03, .05, .14))
    m.rock('stone', (-.17, .30, -.08), (.10, .065, .085), (.42, .37, .31), 0, 7, 4); end('flag', m)
    m = new(7); stone(m, .13, (.36, .27), (.40, .34, .27)); c = np.array((.50, .29, .11))                                                                   # a honey spoon
    with m.pen(0, .165, 0, 1.2, .06): m.beam('wood', (0, .022, -.26), (0, .022, .10), .026, c * 1.5, sides=6, w2=.8); m.ball('paint', (0, .036, .17), (.062, .036, .085), c * 1.3, 8, 4); [m.beam('paint', (-.055, .052 + .004 * i, .13 + .035 * i), (.055, .052 + .004 * i, .13 + .035 * i), .010, c * .6, sides=4) for i in range(3)]
    end('spoon', m)
    m = new(8); m.rock('stone', (0, .22, -.22), (.46, .42, .24), (.31, .29, .26), .35, 8, 5); glass = np.array([(-.17, .0), (-.02, -.02), (.16, .03), (.20, .22), (.09, .39), (-.05, .33), (-.16, .27)])                # a piece of mirror; somebody sits in it
    with m.pen(0, .05, .10, 0, -.30):
        tri = lambda P, z, c: m.tris('paint', [[[*p, z] for p in t_] for t_ in ears(P)], c); tri(glass * 1.07 + [0, -.008], 0, (.10, .09, .09)); tri(glass, .006, lambda p: np.array((.30, .44, .52)) * (.8 + 1.2 * np.clip(p[:, 1:2] / .4, 0, 1)))
        tri([(-.075, .012), (.075, .012), (.07, .10), (.045, .15), (.06, .20), (.052, .265), (.02, .225), (-.02, .225), (-.052, .265), (-.06, .20), (-.045, .15), (-.07, .10)], .010, (.022, .02, .026)); [m.quads('paint', [[[x - .012, .196, .013], [x, .186, .013], [x + .012, .196, .013], [x, .206, .013]]], (.70, .62, .12)) for x in (-.024, .024)]; tri([(-.026, .06), (.026, .06), (.018, .14), (-.018, .14)], .012, (.62, .60, .56))
    m.clump((0, .0, .64), (.33, .055, .29), (.12, .17, .04), 10, 4, 30, .075); end('mirror', m)
    m = new(9); ash = np.array((.12, .11, .125)); m.lathe('paint', [(0, .035), (.24, .04), (.36, .085), (.52, .08), (.76, -.02)][::-1], ash, 14, True)          # splinters of the star round a place to sleep
    for i in range(9):
        a = i * .698 + .2; p = np.array((math.sin(a) * .50, .09, math.cos(a) * .50)); d = np.array((math.sin(a + .5) * .05, .15 + .05 * (i % 3), math.cos(a + .5) * .05)); m.beam('brass', p - d * .3, p + d, .075, (.46, .30, .12), h=.035, sides=4, w2=.12); m.beam('glow', p - d * .1 + [0, .004, 0], p + d * .62, .022, (.03, .30, .27), h=.048, sides=4, w2=.3)
    end('ring', m)
    m = new(10); m.lathe('cloth', [(0, .06), (.16, .07), (.26, .15), (.36, .10), (.44, -.06)][::-1], (.60, .54, .43), 14); tones = ((.60, .55, .46), (.54, .47, .37), (.30, .255, .22), (.58, .52, .42), (.22, .14, .085))                  # a nest of wool
    for i in range(17): a = i * .7392; m.clump((math.sin(a) * .31, .11 + .025 * (i % 2), math.cos(a) * .31), (.115, .075, .10), tones[i * 3 % 5], 7, 4, 14, .055)
    end('nest', m)
    m = new(11); y = 0.                                                                                                                                       # a pile no higher than a cat
    for i, (r, h) in enumerate(((.30, .11), (.25, .09), (.20, .085), (.16, .07), (.115, .06), (.07, .045))): y += h; m.slab('stone', (G.normal(0, .014), y, G.normal(0, .014)), r, r * .82, h * .92, vary((.36, .345, .33) if i % 2 else (.42, .37, .31), 1, .07)[0], i * 1.3, 8, .10)
    end('cairn', m)

TALES = {'tale_ford': ford, 'tale_finds': finds, 'tale_star': hollow, 'tale_holi': holi, 'tale_tihar': tihar, 'tale_trails': secrets}
