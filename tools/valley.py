"""Makes the ground of the valley. Run it after changing a road, a home or the river; nothing here is edited by hand.
art/ground/height.bin  float32, 2048 x 2048, one height per metre
art/ground/height_packed.bin  the same for the game, a quarter as big; scripts/ground.gd unpacks it
art/ground/kinds.png   r field, g road (1) or footpath (.5), b forest, a snow
art/ground/river.png   r gravel and river stones, g water depth / 4 m, b white water
data/world.json        homes, places, roads, paths, river, streams, bridges
World axes: x east, z south, y up, middle of the map at 0,0. Pixel (i,j) is x = i-1024, z = j-1024.
The valley is closed: rock walls all round, a waterfall in the north, a gorge in the south. check() proves nobody can walk out."""
import json, os, sys, zlib, numpy as np
from numba import njit, prange
from scipy.ndimage import gaussian_filter, label, zoom, distance_transform_edt
from PIL import Image
N = 2048; H = N // 2
def fade(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)
@njit(parallel=True, cache=True)
def _fbm(x, y, o, seed):
    r = np.zeros(x.size); norm = 1 - .5 ** o
    for q in prange(x.size):
        t = 0.
        for k in range(o):
            u, v = x[q] * 2 ** k, y[q] * 2 ** k; i, j = np.floor(u), np.floor(v); f, g = u - i, v - j; f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g); c = [0., 0., 0., 0.]
            for m in range(4): w = np.sin((i + m % 2) * 127.1 + (j + m // 2) * 311.7 + (seed + k) * 74.7) * 43758.5453; c[m] = w - np.floor(w)
            t += ((c[0] * (1 - f) + c[1] * f) * (1 - g) + (c[2] * (1 - f) + c[3] * f) * g) * .5 ** (k + 1)
        r[q] = t / norm
    return r
def fbm(x, y, o=5, seed=0): x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float)); return _fbm(x.ravel(), y.ravel(), o, seed).reshape(x.shape)
def curve(P, step=1.5):
    P = np.array(P, float); P = np.concatenate([2 * P[:1] - P[1:2], P, 2 * P[-1:] - P[-2:-1]]); O = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]; t = np.linspace(0, 1, max(2, int(np.linalg.norm(c - b) / step)), endpoint=False)[:, None]
        O.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.concatenate(O + [P[-2:-1]])

# ---- the river, described once per metre from north to south
RIVER = [(150, -1100), (110, -1000), (60, -900), (110, -800), (70, -700), (50, -610), (20, -560), (-40, -470), (30, -380), (95, -300), (60, -220), (-15, -140), (-25, -60), (20, 10), (30, 58), (5, 120), (-25, 180), (-5, 245),
         (28, 300), (36, 338), (15, 390), (-50, 460), (-60, 540), (0, 610), (60, 690), (30, 770), (-30, 850), (-10, 930), (20, 1000), (40, 1100)]
STREAMS = [[(740, -330), (690, -300), (610, -318), (530, -270), (450, -282), (380, -232), (300, -246), (215, -205), (140, -222), (62, -222)], [(-620, -520), (-560, -470), (-470, -478), (-380, -430), (-290, -440), (-200, -396), (-110, -408), (20, -380)]]
FALLS = {-606: 34, -952: 90}
RZ = np.arange(-1100, 1100.); _c = curve(RIVER); _bell = np.hanning(41) / np.hanning(41).sum(); soft1 = lambda v: np.convolve(np.pad(v, 20, 'edge'), _bell, 'valid')
RX = soft1(np.interp(RZ, _c[:, 1], _c[:, 0])) + (fbm(RZ / 38, 0 * RZ, 2, 77) - .5) * 9
_bend = soft1(np.gradient(np.gradient(soft1(RX)))); BEND = _bend / np.percentile(abs(_bend), 92); LEAN = soft1(1 / np.sqrt(1 + np.gradient(RX) ** 2)); FARX = gaussian_filter(RX, 90)
gorge = fade((abs(RZ + 30) - 860) / 60); narrow = np.exp(-((RZ - 338) / 22) ** 2) + np.exp(-((RZ - 58) / 26) ** 2) + np.exp(-((RZ + 604) / 26) ** 2)
RW = (4.6 + 8.5 * fbm(RZ / 85, 0 * RZ + 3, 2, 12) ** 1.3) * (1 - .3 * np.clip(narrow, 0, 1)) * (1 - gorge) + 7 * gorge                                                  # half the width of the water
FAST = fade((fbm(RZ / 62, 0 * RZ + 9, 2, 51) - .46) * 5); _drop = .008 + .040 * FAST                                                                                      # rapids between calm pools
RY = 38 - np.cumsum(_drop); RY += 38 - np.interp(0, RZ, RY)
for _z, _d in FALLS.items(): RY += _d * fade((_z + 5 - RZ) / 10); FAST = np.maximum(FAST, fade(1 - np.clip(abs(RZ - _z - 8) - 14, 0, None) / 16))
RD = (.55 + 1.5 * fade(abs(BEND)) * (1 - FAST) + .5 * (1 - FAST)) * (1 - gorge) + 2.6 * gorge                                                                             # depth
river = lambda v, z: np.interp(z, RZ, v)
def across(x, z):
    """metres from the middle of the river, minus is west; far away the small bends no longer matter"""
    lean = river(LEAN, z[:, :1]); d = x - river(RX, z[:, :1]); w = fade((abs(d) - 20) / 140); return d * (lean + (1 - lean) * w) * (1 - w) + (x - river(FARX, z[:, :1])) * w

HOUSE = (330., 110.)       # middle of Tara Ghar; the front faces west
ROADS = {
    'arrival': [(858, 392), (822, 374), (770, 392), (700, 352), (640, 372), (566, 326), (520, 262), (470, 232), (424, 196), (392, 168), (372, 146), (352, 138)],
    'valley': [(352, 138), (318, 158), (282, 196), (252, 250), (206, 292), (150, 318), (96, 330), (36, 338), (-20, 334), (-66, 306), (-88, 262), (-96, 206), (-92, 150), (-97, 96),
               (-110, 44), (-128, -14), (-150, -72), (-168, -96), (-188, -90), (-196, -58), (-196, 0), (-206, 66), (-222, 128), (-246, 158), (-268, 146), (-276, 100), (-282, 30), (-300, -50), (-330, -110), (-392, -170)],
    'ring': [(566, 326), (596, 400), (570, 476), (504, 524), (420, 596), (330, 634), (220, 646), (120, 634), (20, 630), (-80, 634), (-180, 662), (-280, 634), (-356, 566), (-398, 470), (-424, 370), (-404, 276), (-412, 184), (-436, 100), (-428, 10), (-408, -80), (-392, -170),
             (-420, -262), (-484, -330), (-500, -412), (-446, -492), (-352, -530), (-246, -516), (-150, -484), (-90, -492), (-20, -500), (60, -508), (160, -524), (280, -502), (396, -478), (500, -430), (590, -350), (640, -240), (652, -120), (622, 0), (598, 110), (586, 220), (566, 326)]}
# where a road crosses the river: z, half the length of the bridge, how high the deck is above the water, how far its middle arches up (minus: sags). 'bridge' is the hanging footbridge.
BRIDGES = {'bridge': (58., 24, None, -1.25), 'small_bridge': (338., 13, 2.4, .45), 'south_bridge': (630., 17, 4., .55), 'north_bridge': (-500., 19, 8., .25)}
# id, owner, x, z, style (0 slate+white, 1 slate+stone, 2 slate+ochre, 3 tile+brick), floors
HOMES = [('tea', 'maya', -120, 18, 3, 2), ('forge', 'bir', -108, 74, 1, 2), ('hajurba', 'hajurba', -152, 34, 0, 2), ('hari', 'hari', -150, 128, 3, 2), ('dolma', 'dolma', -170, 118, 2, 2),
         ('gopal', 'gopal', -112, 186, 0, 2), ('sarita', 'sarita', -236, 20, 0, 2), ('rajan', 'rajan', -160, -40, 1, 2), ('ram', 'ram', -338, 56, 2, 2), ('anju', 'anju', -356, -70, 1, 2),
         ('empty1', '', -212, -118, 1, 2), ('empty2', '', -232, 172, 1, 2), ('empty3', '', -300, 176, 0, 2), ('n1', '', -176, 208, 2, 2), ('n2', '', -314, 118, 3, 2), ('n3', '', -330, -10, 0, 2),
         ('low1', '', -150, 690, 1, 2), ('low2', '', -206, 700, 0, 2), ('low3', '', -246, 672, 2, 1), ('low4', '', -196, 624, 3, 2), ('high1', '', -530, -262, 1, 2), ('high2', '', -566, -236, 1, 1), ('high3', '', -548, -300, 0, 2), ('high4', '', -500, -226, 1, 2),
         ('n4', '', -258, -60, 2, 2), ('n5', '', -276, -142, 0, 2), ('n6', '', -372, 122, 1, 1), ('n7', '', -390, 10, 2, 2), ('n8', '', -190, -170, 3, 2), ('n9', '', -140, 250, 1, 1),
         ('mill', 'kamala', None, 176, 1, 1), ('school', '', -252, 66, 0, 1)]
PLACES = {'tara_ghar': HOUSE, 'chautari': (-116, 46), 'temple': (-368, 34), 'stupa': (-560, -380), 'telescope': (520, -470), 'mine': (470, 560), 'cliffs': (-330, -640), 'waterfall': (None, -600),
          'pasture': (-170, -800), 'pass': (-520, -820), 'crater': (520, -800), 'bamboo': (300, -190), 'terraces': (-250, 330), 'hot_spring': (None, -330), 'roadside_chautari': (478, 246),
          'landslide': (846, 386), 'rhododendrons': (704, 430), 'miners_huts': (392, 622), 'charcoal_kiln': (300, 668), 'fishing_beach': (-34, 566), 'orange_orchard': (-318, 660), 'tea_garden': (-440, 520), 'kite_hill': (-500, 236), 'swing_tree': (-352, 214),
          'water_spout': (-184, 52), 'mani_wall': (-444, -40), 'prayer_flags': (-650, -290), 'honey_hut': (-300, -560), 'woodcutter': (222, -538), 'old_fort': (690, -330), 'monkey_grove': (716, -110), 'great_boulder': (540, -86), 'firefly_glade': (436, -60),
          'lake': (690, 96), 'walnut_tree': (188, 236), 'herb_meadow': (150, 128), 'otter_beach': (30, 214), 'flying_hill': (-650, 70), 'yak_hut': (-400, -760), 'old_bus': (640, 408), 'forest_shrine': (610, 190), 'cave': (130, -628), 'haystacks': (-330, 330), 'market': (-66, 122)}
CLEAR = {'lake': 58, 'market': 26, 'orange_orchard': 34, 'tea_garden': 46, 'kite_hill': 46, 'pasture': 80, 'flying_hill': 30, 'herb_meadow': 30, 'firefly_glade': 17, 'stupa': 26, 'telescope': 24, 'mine': 26, 'miners_huts': 20, 'old_fort': 24, 'crater': 34, 'rhododendrons': 0, 'monkey_grove': 0, 'bamboo': 0, 'cliffs': 0, 'waterfall': 0, 'hot_spring': 8, 'cave': 8}   # metres without forest; 13 if not named
FIELDS = [(-225, 70, 250, 330), (-190, 668, 130, 70), (-535, -262, 90, 70), (250, 20, 60, 40), (120, 470, 70, 80), (400, 430, 50, 36)]
CYCLE = 24, 25             # the footpaths over the hanging bridge, from the house to the village: never too steep to ride
PATHS = [[(-116, 30), (-120, 24)], [(-116, 46), (-110, 60), (-108, 68)], [(-116, 46), (-130, 42), (-146, 38)], [(-152, 40), (-166, 60), (-172, 84), (-166, 110)], [(-166, 110), (-156, 122)],
         [(-108, 80), (-118, 104), (-140, 120)], [(-112, 180), (-128, 156), (-146, 134)], [(-152, 28), (-168, 4), (-164, -32)], [(-172, 84), (-200, 78), (-226, 60), (-236, 28)], [(-236, 28), (-262, 20), (-300, 2), (-326, -6)],
         [(-326, -6), (-338, 24), (-338, 48)], [(-338, 48), (-354, 40), (-366, 36)], [(-326, -6), (-344, -40), (-354, -62)], [(-300, 2), (-280, -30), (-262, -54)], [(-262, -54), (-270, -100), (-276, -134)], [(-164, -46), (-190, -90), (-210, -112)],
         [(-172, 112), (-204, 140), (-230, 164)], [(-230, 164), (-262, 178), (-294, 172)], [(-338, 62), (-322, 90), (-314, 110)], [(-314, 124), (-344, 126), (-366, 122)], [(-176, 202), (-150, 210), (-116, 192)], [(-354, -76), (-420, -160), (-500, -290), (-550, -360)],
         [(352, 138), (344, 128), (326, 121), (321, 113)], [(321, 113), (316, 124), (322, 134)], [(300, 128), (240, 120), (212, 102), (192, 97), (180, 105), (174, 116), (166, 127), (157, 137), (149, 146), (137, 150), (124, 146), (112, 134), (103, 116), (96, 97), (84, 76), (68, 60), (60, 58), (54.8, 58)], [(6.8, 58), (1, 58), (-8, 56), (-20, 52), (-60, 50), (-92, 48), (-116, 46)],
         [(340, 100), (380, 40), (360, -60), (310, -160), (330, -230), (400, -300), (500, -440)], [(410, 210), (440, 340), (462, 470), (492, 528)], [(566, 326), (600, 250), (610, 190)], [(598, 110), (630, 104), (644, 100)], [(652, -120), (600, -110), (548, -92)], [(540, -86), (490, -70), (436, -60), (366, -50)], [(640, -300), (664, -318), (684, -328)],
         [(-94, 122), (-84, 122), (-74, 122)], [(-60, 112), (-62, 80), (-88, 52)], [(-436, 100), (-520, 96), (-590, 84), (-640, 72)], [(-404, 276), (-450, 256), (-494, 238)], [(-404, 276), (-376, 240), (-356, 218)], [(-484, -330), (-520, -350), (-552, -374)], [(-420, -262), (-470, -240), (-500, -232), (-530, -250), (-560, -242)], [(-560, -380), (-600, -330), (-644, -294)], [(-530, -268), (-546, -290)],
         [(-446, -492), (-470, -600), (-430, -700), (-404, -752)], [(-404, -752), (-450, -800), (-510, -818)], [(-400, -756), (-300, -790), (-180, -800)], [(-352, -530), (-318, -552), (-304, -560)], [(60, -508), (96, -560), (124, -618)], [(206, 292), (196, 262), (190, 244)], [(166, 127), (160, 127), (154, 126)],
         [(-80, 634), (-56, 604), (-40, 574)], [(-196, 662), (-200, 688), (-160, 690)], [(-270, 640), (-250, 660), (-206, 692)], [(420, 596), (400, 612), (394, 620)], [(510, -440), (540, -560), (530, -700), (522, -790)], [(-280, 634), (-306, 648), (-316, 656)], [(-398, 470), (-420, 500), (-436, 516)]]

@njit(parallel=True, cache=True)
def nearest(P, n, reach):
    """distance to, and index of, the closest point of a polyline for every metre of the map"""
    D = np.full((n, n), reach); J = np.zeros((n, n), np.int32); r = int(reach) + 1
    for band in prange(16):
        for k in range(len(P)):
            cx, cz = P[k, 0] + n / 2, P[k, 1] + n / 2
            for j in range(max(band * n // 16, int(cz) - r), min((band + 1) * n // 16, int(cz) + r)):
                for i in range(max(0, int(cx) - r), min(n, int(cx) + r)):
                    d = np.sqrt((i - cx) ** 2 + (j - cz) ** 2)
                    if d < D[j, i]: D[j, i] = d; J[j, i] = k
    return D, J
def fine(c, y, n=8):
    """the same line with n times as many points: nearest() takes the height of one point, and with points as far apart as the metres of the map a slope became stairs"""
    k = np.arange(len(c)); f = np.linspace(0, len(c) - 1, (len(c) - 1) * n + 1); return np.column_stack([np.interp(f, k, c[:, 0]), np.interp(f, k, c[:, 1])]), np.interp(f, k, y)
def at(h, x, z):
    i, j = np.clip(np.asarray(x, float) + H, 0, N - 1.001), np.clip(np.asarray(z, float) + H, 0, N - 1.001); a, b = i.astype(int), j.astype(int); f, g = i - a, j - b
    return (h[b, a] * (1 - f) + h[b, a + 1] * f) * (1 - g) + (h[b + 1, a] * (1 - f) + h[b + 1, a + 1] * f) * g

@njit(cache=True)
def erode(h, drops):
    """rain drops run downhill, cut gullies and leave soft fans at the bottom"""
    n = h.shape[0]; np.random.seed(7)
    for _ in range(drops):
        x, y = np.random.random() * (n - 9) + 4, np.random.random() * (n - 9) + 4; dx = dy = s = 0.; v = w = 1.
        for _ in range(90):
            i, j = int(x), int(y); f, g = x - i, y - j; a, b, c, d = h[j, i], h[j, i + 1], h[j + 1, i], h[j + 1, i + 1]
            gx, gy = (b - a) * (1 - g) + (d - c) * g, (c - a) * (1 - f) + (d - b) * f; dx, dy = dx * .15 - gx * .85, dy * .15 - gy * .85; l = np.sqrt(dx * dx + dy * dy)
            if l < 1e-6: break
            dx /= l; dy /= l; x += dx; y += dy
            if not (4 <= x < n - 5 and 4 <= y < n - 5): break
            I, J = int(x), int(y); F, G = x - I, y - J
            dh = (h[J, I] * (1 - F) + h[J, I + 1] * F) * (1 - G) + (h[J + 1, I] * (1 - F) + h[J + 1, I + 1] * F) * G - ((a * (1 - f) + b * f) * (1 - g) + (c * (1 - f) + d * f) * g)
            cap = max(-dh, .01) * min(v, 6.) * w * .2
            if s > cap or dh > 0:
                m = min(dh, s) if dh > 0 else (s - cap) * .3; s -= m; h[j, i] += m * (1 - f) * (1 - g); h[j, i + 1] += m * f * (1 - g); h[j + 1, i] += m * (1 - f) * g; h[j + 1, i + 1] += m * f * g
            else:
                m = min((cap - s) * .3, -dh); s += m
                for q in range(-2, 3):
                    for p in range(-2, 3): h[j + q, i + p] -= m * max(0., 2.6 - np.sqrt(p * p + q * q)) / 17.6
            v = np.sqrt(max(0., v * v - dh * 3)); w *= .98

def build():
    # the big shapes, every 2 m, then worn down by rain
    x, z = np.meshgrid(np.arange(0, N, 2) - H + .0, np.arange(0, N, 2) - H + .0)
    d = across(x, z); w = fade((abs(d) - 26) / 80); wob = (fbm(x / 230, z / 230, 4, 41) - .5) * 2
    d = d + w * wob * 110; a = abs(d); smooth_y = 38 - .026 * z + 34 * fade((-350 - z) / 480); y = river(RY, z) * (1 - w) + (smooth_y + wob * 14) * w
    west = np.interp(a, [0, 16, 40, 90, 330, 560, 760, 1024], [0, 2, 8, 21, 98, 150, 215, 330]); east = np.interp(a, [0, 16, 60, 180, 290, 400, 620, 860, 1024], [0, 3, 14, 38, 50, 64, 112, 176, 240])
    h = y + np.where(d < 0, west, east) + fade((-430 - z) / 420) * np.clip(a - 15, 0, 300) / 300 * 190
    ridge = 1 - abs(fbm(x / 150, z / 150, 5, 61) * 2 - 1); r = (abs(x / 1000) ** 4 + abs(z / 1000) ** 4) ** .25 + (fbm(x / 170, z / 170, 3, 88) - .5) * .11
    t = np.clip((r - .83) / .16, 0, None); wall = t * t / (t + .4) * (230 + 230 * ridge + 80 * fade((-z - 400) / 500)) * fade((a - 9) / 46)                                        # the closed ring of rock, open only as wide as the river
    h += fade((a - 24) / 90) * ((fbm(x / 210, z / 210, 5, 3) - .5) * 58 + ridge * 26 * fade((r - .5) / .3)) + wall
    h = h / 2; before = h.copy(); erode(h, 420000); h = np.maximum(h, before - 7); print('rain moved', round(float(abs(h - before).mean() * 2), 2), 'm on average, deepest gully', round(float((before - h).max() * 2), 1)); h = gaussian_filter(zoom(h * 2, 2, order=1), 1.2); wob = zoom(wob, 2, order=1)
    x, z = np.meshgrid(np.arange(N) - H + .0, np.arange(N) - H + .0); R = lambda v: river(v, np.arange(N) - H + .0)[:, None]
    d = across(x, z); a = abs(d); h += fade((a - 24) / 60) * ((fbm(x / 46, z / 46, 4, 9) - .5) * 6 + (fbm(x / 9, z / 9, 3, 5) - .5) * .7); kinds = np.zeros((N, N, 4), np.float32); wet = np.zeros((N, N, 3), np.float32)
    # river bed: gravel on the inside of every bend, a steep bank on the outside
    n1 = fbm(x / 11, z / 26, 3, 15); hw = R(RW) + (n1 - .5) * 3.5 * (1 - R(gorge)); e = a - hw; inner = fade(np.sign(d) * R(BEND) * 1.2); gb = (1.6 + 17 * inner + 7 * (fbm(x / 60, z / 44, 2, 19) - .35)) * (1 - R(gorge)) * (1 - .7 * np.clip(R(narrow), 0, 1)); gb = np.maximum(gb, .3)
    stones = (fbm(x / 2.6, z / 2.6, 3, 27) - .5) * .5; beach = R(RY) + .10 + 1.0 * np.clip(e / np.maximum(gb, 4), 0, 1) ** 1.2 + stones * fade(e / 2)
    side = np.clip(d / hw, -1, 1); deep = R(RD) * np.clip(1 - side ** 2, 0, 1) ** .6 * (1 - .45 * side * np.sign(R(BEND)) * fade(abs(R(BEND)))); isle = fade((fbm(x / 13, z / 34, 3, 33) - .60) * 9) * fade((R(RW) - 7.2) / 2) * (1 - R(gorge))
    bed = R(RY) - deep + isle * (deep + .55) + stones * .5; low = np.where(e < 0, bed, beach); t = fade((e - gb) / (5 + 13 * inner)); h = low * (1 - t) + np.maximum(h, low - 3) * t
    wet[..., 0] = np.maximum(1 - fade((e - gb) / 2.5), 0); wet[..., 1] = np.clip(R(RY) - h, 0, 4) / 4 * (e < 1.5); wet[..., 2] = R(FAST) * (e < 1.5)
    out = dict(homes=[], places={}, roads={}, paths=[], streams=[])
    for P in STREAMS:
        c = curve(P, 1.); c += np.column_stack([fbm(c[:, 0] / 17, c[:, 1] / 17, 2, 5), fbm(c[:, 0] / 17, c[:, 1] / 17, 2, 6)]) * 9 - 4.5; yy = np.minimum.accumulate(at(gaussian_filter(h, 3), c[:, 0], c[:, 1]) - .5); yy = np.maximum(yy, river(RY, P[-1][1]))
        D, J = nearest(c, N, 16.); w = fade((15 - D) / 12.5); h = h * (1 - w) + (yy[J] + stones * .8 - .45 * fade((1.9 - D) / 1.4) + np.clip(D - 2, 0, 9) * .28) * w
        wet[..., 0] = np.maximum(wet[..., 0], fade((3.4 - D) / 1.2)); out['streams'].append(np.round(np.column_stack([c[:, 0], yy - .12, c[:, 1]])[::2], 2).tolist())
    # terraced fields on the village side
    f = fade((fbm(x / 78, z / 78, 3, 31) + .16 - .62 * fade((np.minimum.reduce([np.hypot((x - u) / p, (z - v) / q) for u, v, p, q in FIELDS]) + wob * .22 - .62) / .6) - .40) * 9) * fade((a - 46) / 14)
    q = h / 1.7; t = (np.floor(q) + fade((q - np.floor(q) - .80) / .20)) * 1.7; fld = np.clip(f * 1.6, 0, 1); h = h * (1 - fld) + t * fld
    def near(cx, cz, r):
        return np.s_[max(0, int(cz + H - r)):int(cz + H + r) + 2, max(0, int(cx + H - r)):int(cx + H + r) + 2]
    def flat(cx, cz, r, soft, level=None):
        q = near(cx, cz, r + soft); w = fade((r + soft - np.hypot(x[q] - cx, z[q] - cz)) / soft); lv = float(at(h, cx, cz)) if level is None else level; h[q] = h[q] * (1 - w) + lv * w; fld[q] *= 1 - w; return lv
    # roads: smooth along their length, cut into the hill
    edge = (abs(x / 1000) ** 4 + abs(z / 1000) ** 4) ** .25; hy = float(at(h, *HOUSE)); dry = wet[..., 0] < .02
    for name in ('arrival', 'ring', 'valley'):
        P = ROADS[name]; c = curve(P); yy = at(h, c[:, 0], c[:, 1]); k = np.hanning(61); k /= k.sum(); yy = np.convolve(np.pad(yy, 30, 'edge'), k, 'valid')
        g = np.abs(np.arange(len(c))[:, None] - np.arange(len(c))) * np.linalg.norm(np.diff(c, axis=0), axis=1).mean() * .19          # never steeper than 0.19, and exact at the gate and the bridge
        meet = lambda other, q: float(out['roads'][other][np.argmin(np.hypot(*(np.array(out['roads'][other])[:, [0, 2]] - q).T))][1])          # roads meet at the same height
        pins = {'arrival': lambda: [(len(c) - 1, hy + .5)], 'ring': lambda: [(0, meet('arrival', P[0])), (len(c) - 1, meet('arrival', P[0]))], 'valley': lambda: [(0, hy + .5), (len(c) - 1, meet('ring', P[-1]))]}[name]()
        for bz, half, up, _ in BRIDGES.values():
            if up: pins += [(int(i), float(river(RY, bz)) + up) for i in np.flatnonzero((abs(c[:, 0] - river(RX, c[:, 1])) < half + 1) & (abs(c[:, 1] - bz) < 40))]
        for i, lv in pins: yy = np.clip(yy, lv - g[i], lv + g[i])
        yy = ((yy + g).min(1) + (yy - g).max(1)) / 2
        D, J = nearest(c[::5], N, 95.); cap = yy[::5][J] + 1 + .34 * np.maximum(D - 6, 0) + 400 * fade((D - 62) / 33) + 300 * fade((edge - .845) / .05)          # no trenches: the hill leans back from the road, so you can see out
        h = gaussian_filter(np.minimum(h, cap), 2.2) * (D < 90) + h * (D >= 90)
        line, high = fine(c, yy); D, J = nearest(line, N, 26.); w = fade((22 - D) / 18.6) * (1 - fade((14 - a) / 5)); h = h * (1 - w) + high[J] * w; g = fade((3.1 - D) / .9); kinds[..., 1] = np.maximum(kinds[..., 1], g); fld *= 1 - fade((7 - D) / 3)
        ruts = fade((.55 - abs(D - .95)) / .4) * g; h -= ruts * .07; out['roads'][name] = np.round(np.column_stack([c[:, 0], yy, c[:, 1]])[::2], 2).tolist()
    flat(*HOUSE, 21, 12, hy); flat(322, 134, 17, 9, hy - .15)               # house yard, then farm yard and pond to the south
    p = np.hypot((x - 316) / 7.2, (z - 141) / 5.0) + .12 * (fbm(x * .6, z * .6, 1, 6) - .5); h -= 1.25 * fade((1.15 - p) / .45); fld *= fade((np.hypot(x - 326, z - 122) - 34) / 8)
    lx, lz = PLACES['lake']; lake = flat(lx, lz, 50, 34) - .5; p = np.hypot((x - lx) / 44, (z - lz) / 30) + .3 * (fbm(x / 22, z / 22, 2, 8) - .5); h -= 3.2 * fade((1.12 - p) / .7); wet[..., 0] = np.maximum(wet[..., 0], fade((1.18 - p) / .1)); wet[..., 1] = np.maximum(wet[..., 1], np.clip(lake - h, 0, 4) / 4 * (p < 1.3)); out['lake'] = [lx, round(lake, 2), lz, 44, 30]
    for i, o, hx, hz, st, fl in HOMES:
        if hx is None: hx = float(river(RX, hz) - river(RW, hz)) - 15
        lv = flat(hx, hz, 7.5 if fl == 2 else 10, 5); gx = float(at(h, hx + 14, hz) - at(h, hx - 14, hz)); gz = float(at(h, hx, hz + 14) - at(h, hx, hz - 14))
        out['homes'].append(dict(id=i, owner=o, x=round(hx, 2), y=round(lv, 2), z=hz, style=st, floors=fl, yaw=round(float(np.arctan2(-gx, -gz)), 3)))   # yaw: +z side turned downhill
    for k, (px, pz) in PLACES.items():
        if px is None: px = float(river(RX, pz)) + (18 if k == 'hot_spring' else 0)
        if k not in ('tara_ghar', 'waterfall', 'hot_spring', 'terraces', 'bamboo', 'cliffs', 'pasture', 'lake', 'tea_garden', 'orange_orchard', 'rhododendrons', 'monkey_grove', 'fishing_beach', 'otter_beach', 'kite_hill', 'landslide', 'cave', 'haystacks'): flat(px, pz, 6 if 'chautari' in k else 16 if k == 'market' else 11, 7)
        out['places'][k] = [round(px, 2), round(float(at(h, px, pz)), 2), pz]
    C = [curve(P, 1.) for P in PATHS]; S = [np.convolve(np.pad(at(h, c[:, 0], c[:, 1]), 3, 'edge'), np.ones(7) / 7, 'valid') for c in C]
    for i in CYCLE: g = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C[i], axis=0), axis=1))]; g = abs(g[:, None] - g) * .22; S[i] = ((S[i] + g).min(1) + (S[i] - g).max(1)) / 2
    F = [fine(c, s) for c, s in zip(C, S)]; D, J = nearest(np.concatenate([f[0] for f in F]), N, 5.)
    w = fade((2.6 - D) / 1.7) * (1 - kinds[..., 1]) * dry; h = h * (1 - w) + np.concatenate([f[1] for f in F])[J] * w; kinds[..., 1] = np.maximum(kinds[..., 1], .5 * fade((1.15 - D) / .5) * dry); fld *= 1 - fade((2.4 - D) / 1.2)
    out['paths'] = [np.round(np.column_stack([c[:, 0], at(h, c[:, 0], c[:, 1]), c[:, 1]])[::2], 2).tolist() for c in C]
    gy, gx = np.gradient(h); steep = np.hypot(gx, gy)
    lots = np.ones((N, N))
    for o in out['homes']: q = near(o['x'], o['z'], 17); lots[q] *= fade((np.hypot(x[q] - o['x'], z[q] - o['z']) - 11) / 5)
    forest = fade((fbm(x / 95, z / 95, 4, 17) + np.where(d > 0, .15, .0) - .42) * 8) * (1 - fld) * lots * (1 - fade(wet[..., 0] * 3)) * fade((e - gb - 2) / 5) * (1 - fade((h - 330) / 50)) * fade((np.hypot(x - 326, z - 122) - 27) / 7) * (1 - fade((steep - 1.1) / .4))
    road = np.maximum.reduce([fade((6.5 - nearest(curve(P), N, 8.)[0]) / 2) for P in ROADS.values()]); forest *= 1 - road
    for k, (px, _, pz) in out['places'].items():
        if CLEAR.get(k, 13): q = near(px, pz, CLEAR.get(k, 13) + 7); forest[q] *= fade((np.hypot(x[q] - px, z[q] - pz) - CLEAR.get(k, 13)) / 6)
    kinds[..., 0] = fld; kinds[..., 2] = forest; kinds[..., 3] = fade((h + (fbm(x / 40, z / 40, 4, 23) - .5) * 60 - 370) / 40) * (1 - .75 * fade((steep - 1.1) / .7))
    out['house'] = [324.5, round(hy, 2), 116.5]; out['star_seat'] = [325.45, round(hy + 12.75, 2), 107.];          # the eye of whoever sits on the lookout: every lamp must be seen from here
    out['cat_stone'] = [234., round(float(at(h, 234., 113.5)), 2), 113.5]                                          # in a clearing beside the path: here Kitler shows himself on the first evening
    out['pond'] = [316, round(hy - .55, 2), 141, 8.2, 5.8]
    kinds[..., 0] *= 1 - wet[..., 0]
    out['river'] = np.round(np.column_stack([RX, RY, RZ, RW])[76:2125:3], 2).tolist()                     # x, water level, z, half width
    out['bridges'] = {}; out['rise'] = {name: b[3] for name, b in BRIDGES.items()}
    for name, (bz, half, up, _) in BRIDGES.items():
        ends = []
        for q in (1, -1):                                                    # east end, west end; on the line of its road
            ex = float(river(RX, bz)) + q * half; ez = bz; line = [c for c in map(np.array, out['roads'].values()) if abs(c[:, 2] - bz).min() < 40 and up]
            if line: c = np.concatenate(line); c = c[abs(c[:, 2] - bz) < 40]; ez = float(c[np.argmin(abs(c[:, 0] - ex)), 2])
            ends.append([round(ex, 1), round(float(at(h, ex, ez)), 2), round(ez, 2)])
        out['bridges'][name] = ends
        if not up: continue
        (ax, ay, az), (bx, by, bz_) = ends; L = float(np.hypot(bx - ax, bz_ - az)); u = (bx - ax) / L, (bz_ - az) / L; T = np.arange(-8., L + 8.5, .5)          # the bank may not come up through the planks, nor lie askew before them
        M = np.where((T < 0) | (T > L), at(h, ax + u[0] * T, az + u[1] * T), ay + (by - ay) * T / L - .15); J, I = np.mgrid[int(min(az, bz_)) - 14 + H:int(max(az, bz_)) + 14 + H, int(bx) - 10 + H:int(ax) + 11 + H]
        t = (I - H - ax) * u[0] + (J - H - az) * u[1]; o = abs((J - H - az) * u[0] - (I - H - ax) * u[1]); w = fade((5.2 - o) / 2.2) * fade((8 - np.maximum(-t, t - L)) / 3); h[J, I] -= np.maximum(h[J, I] - np.interp(t, T, M), 0) * w
    return h.astype(np.float32), kinds, wet, out, steep

def check(h, wet, out, steep):
    """you can walk to every place, and never to the edge of the map"""
    ok = (gaussian_filter(steep, .8) < 1.15) & (wet[..., 1] * 4 < 1.1)
    for (x0, _, z0), (x1, _, z1) in out['bridges'].values():
        for t in np.linspace(-.1, 1.1, 90): i, j = int(x0 + (x1 - x0) * t) + H, int(z0 + (z1 - z0) * t) + H; ok[j - 2:j + 3, i - 1:i + 2] = True
    lab, _ = label(ok); here = lab == lab[int(out['house'][2]) + H + 14, int(out['house'][0]) + H]; edge = min(np.argwhere(here).min(), N - 1 - np.argwhere(here).max()); far = distance_transform_edt(~here)
    lost = {k: round(float(far[int(v[2]) + H, int(v[0]) + H]), 1) for k, v in list(out['places'].items()) + [(o['id'], (o['x'], 0, o['z'])) for o in out['homes']]}; lost = {k: v for k, v in lost.items() if v > (32 if k == 'lake' else 14)}
    print('walkable', round(here.mean() * 100), '% of the map, closest to the edge', edge, 'm, places you cannot reach', lost); return edge, lost, here

def pack(h):
    i = np.round(h.astype(np.float64) * 1024).astype(np.int64); bend = np.diff(np.diff(i, axis=1, prepend=i[:, :1]), axis=1, prepend=0); assert abs(bend).max() < 32768
    low_high = np.frombuffer((bend + 32768).astype('<u2').tobytes(), np.uint8).reshape(-1, 2).T; open('art/ground/height_packed.bin', 'wb').write(zlib.compress(i[:, 0].astype('<i4').tobytes() + low_high.tobytes(), 9))

if __name__ == '__main__':
    h, k, wet, out, steep = build(); os.makedirs('art/ground', exist_ok=True); h.tofile('art/ground/height.bin'); pack(h)
    Image.fromarray((np.clip(k, 0, 1) * 255).astype(np.uint8), 'RGBA').save('art/ground/kinds.png'); Image.fromarray((np.clip(wet, 0, 1) * 255).astype(np.uint8)).save('art/ground/river.png'); json.dump(out, open('data/world.json', 'w'), separators=(',', ':'))
    print('height', h.min().round(1), h.max().round(1), '| house', out['house'], '| pond', out['pond'], '| bridges', out['bridges'])
    for n, r in out['roads'].items(): r = np.array(r); s = np.diff(r[:, 1]) / np.linalg.norm(np.diff(r[:, [0, 2]], axis=0), axis=1); print(n, 'road', int(np.linalg.norm(np.diff(r, axis=0), axis=1).sum()), 'm, start', r[0], 'end', r[-1], 'steepest', abs(s).max().round(2))
    edge, lost, here = check(h, wet, out, steep)
    if len(sys.argv) > 1:                                                    # preview picture
        gy, gx = np.gradient(h); L = np.clip(.66 + (-gx * .55 - gy * .5) * .6 / np.sqrt(1 + gx ** 2 + gy ** 2), .12, 1.2)[..., None]; c = np.array([.36, .45, .2]) * np.ones((N, N, 1)); mix = lambda w, col: c * (1 - w[..., None]) + np.array(col) * w[..., None]
        c = mix(k[..., 2], (.12, .25, .10)); c = mix(k[..., 0], (.62, .62, .25)); c = mix(fade((steep - 1) / .4), (.42, .39, .36)); c = mix(k[..., 3], (.95, .96, 1)); c = mix(wet[..., 0], (.66, .64, .60)); c = mix(np.clip(k[..., 1] * 2, 0, 1), (.78, .58, .38))
        c = mix(np.clip(wet[..., 1] * 12, 0, 1), (.36, .60, .62)); c = mix(np.clip(wet[..., 1] * 2, 0, 1) * .8, (.10, .32, .40)); c = mix(wet[..., 2] * (wet[..., 1] > 0) * .55, (.95, .98, 1))
        for o in out['homes']: i, j = int(o['x'] + H), int(o['z'] + H); c[j - 5:j + 5, i - 5:i + 5] = (.8, .15, .1)
        c[1126:1142, 1346:1362] = (1, .2, .8)
        for px, _, pz in out['places'].values(): c[int(pz) + H - 4:int(pz) + H + 4, int(px) + H - 4:int(px) + H + 4] = (1, .85, .2)
        c[~here] *= .8; im = Image.fromarray((np.clip(c * L, 0, 1) * 255).astype(np.uint8)); im.resize((1024, 1024), Image.LANCZOS).save(sys.argv[1]); im.crop((724, 900, 1324, 1500)).resize((1000, 1000), Image.LANCZOS).save(sys.argv[1].replace('.png', '-near.png'))
    assert edge > 12 and not lost, 'the valley must be closed and every place reachable'
