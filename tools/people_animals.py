"""The animals of the valley. Run from the project root:   people_animals.py [dog cow buffalo goat sheep hen duck sparrow crow]"""
import sys
from people_kit import *

M = lambda q, p: (q * p[0], p[1], p[2])

def four(name, box, hips, spine, chest, neck, head, r, front, hind, tail, tail_r):
    """The bones of a four-legged animal. front: shoulder, elbow, ankle. hind: hip, knee, hock, toes. r: flesh round the back."""
    b = Body(name, box); b.legs = []
    b.bone('hips', None, hips, spine, r); b.bone('spine', 'hips', spine, chest, r); b.bone('chest', 'spine', chest, neck, r); b.bone('neck', 'chest', neck, head, r * .7); b.bone('head', 'neck', head, A(*head) + A(0, 0, -r * .6), r * .8)
    for s, q in (('l', -1), ('r', 1)):
        S, E, W = (M(q, p) for p in front); T, K, H, G = (M(q, p) for p in hind)
        b.bone('arm_' + s, 'chest', S, E, r * .45); b.bone('fore_' + s, 'arm_' + s, E, W, r * .3); b.bone('paw_' + s, 'fore_' + s, W, (W[0], .01, W[2] - .01), r * .25)
        b.bone('thigh_' + s, 'hips', T, K, r * .6); b.bone('shin_' + s, 'thigh_' + s, K, H, r * .32); b.bone('foot_' + s, 'shin_' + s, H, G, r * .25)
    for i in range(len(tail) - 1): b.bone(f'tail{i + 1}', f'tail{i}' if i else 'hips', tail[i], tail[i + 1], tail_r)
    return b
def horns(b, *at): b.bone('horns', 'head', at)          # horns or a comb: a young one hardly has any (beast.gd)
def face(b, at, r, iris, skin, line, ears, seg=12, big=.8):
    for s, q in (('l', -1), ('r', 1)):
        b.bone('eye_' + s, 'head', M(q, at)); b.bone('lid_' + s, 'head', M(q, at)); b.bone('ear_' + s, 'head', M(q, ears))
        b.eye('eye_' + s, r, iris, segs=seg, rings=6, big=big); b.lid('lid_' + s, r * 1.05, skin, line, FUR, low=-20, segs=seg, rings=6)
def blobs(p, size, seed=0):
    """Patches on a coat."""
    q = p / size + seed; return np.sin(q[:, 0] * 2.1 + 1.3 * np.sin(q[:, 2] * 1.7)) + np.sin(q[:, 1] * 1.9 + 2.) * .8 + np.sin(q[:, 2] * 2.3 + 1.1 * np.sin(q[:, 1] * 1.3))

def dog():
    front = (.068, .37, -.15), (.078, .245, -.105), (.075, .045, -.135); hind = (.066, .4, .2), (.084, .265, .14), (.078, .135, .27), (.078, .015, .245)
    tail = [(0, .47 - .002 * i, .285 + .055 * i) for i in range(6)]
    b = four('dog', ((-.2, -.01, -.56), (.2, .8, .62)), (0, .43, .2), (0, .44, .06), (0, .42, -.1), (0, .47, -.2), (0, .6, -.3), .1, front, hind, tail, .03); b.bone('mouth', 'head', (0, .588, -.37))
    legs = []
    for q in (-1, 1):
        S, E, W = (M(q, p) for p in front); T, K, H, G = (M(q, p) for p in hind)
        legs += [cone(S, E, .055, .032, (.8, 1, 1.1)), cone(E, W, .029, .0205), ball((W[0], .02, W[2] - .018), (.029, .021, .037)), ball((T[0], .37, .19), (.052, .095, .085), (-16, 0, 0)), cone((T[0], .34, .17), K, .06, .042), cone(K, H, .038, .024), cone(H, G, .023, .022), ball((G[0], .02, G[2] - .022), (.029, .021, .037))]
    body = blend(.05, ball((0, .425, .19), (.085, .09, .11)), cone((0, .425, .13), (0, .405, -.1), .083, .1), ball((0, .39, -.13), (.092, .118, .1)), cone((0, .43, -.16), (0, .58, -.275), .082, .064))
    body = blend(.03, body, *legs); tails = path(tail, [.024, .031, .037, .037, .03, .014], k=.02)
    head = blend(.02, ball((0, .622, -.305), (.08, .072, .082)), cone((0, .603, -.35), (0, .592, -.44), .049, .036, (1, .92, 1)), *[ball((q * .04, .597, -.33), (.036, .034, .042)) for q in (-1, 1)], cone((0, .6, -.29), (0, .55, -.24), .062, .062))
    head = cut(blend(.008, head, *[ball((q * .037, .667, -.358), (.021, .01, .016), (-20, 0, q * -14)) for q in (-1, 1)]), *[ball((q * .038, .6395, -.373), .0238) for q in (-1, 1)], k=.006)
    def white(p):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        blaze = np.where((z < -.3) & (y > .55), np.interp(y, [.55, .6, .625, .66, .70], [.09, .05, .016, .009, -.004]) - x, -1); bib = np.where((z < -.02) & (y > .2) & (y < .57), np.minimum(np.interp(y, [.2, .3, .45, .56], [.05, .06, .05, .07]) - x, np.interp(y, [.2, .4, .5, .57], [-.05, -.12, -.17, -.24]) - z), -1)
        return np.maximum.reduce([blaze, bib, np.where(z < 0, .15, .1) - y + .012 * np.sin(x * 160 + z * 90), np.where(y > .4, z - .5, -1), np.where((y < .34) & (np.abs(z) < .16), .33 - y - x * .3, -1)])
    BROWN, WHITE = '#a8632f', '#f2e8d8'
    b.add(blend(.03, body, tails), BROWN, 1900, FUR, soft=.025, cell=.0085, edge=white, color2=WHITE); b.add(head, BROWN, 1100, FUR, only=('head', 'neck'), soft=.02, cell=.0042, edge=white, color2=WHITE, dark=.5)
    b.add(blend(.004, ball((0, .612, -.474), (.0185, .013, .012)), ball((0, .603, -.473), (.008, .012, .01))), '#1d1719', 110, LEATHER, 'head', cell=.003, shadow=False)
    smile = lambda p: np.maximum(np.maximum(np.abs(p[:, 1] - .583 - .16 * np.maximum(p[:, 2] + .44, 0) - .5 * np.maximum(p[:, 2] + .39, 0)) - .0017, p[:, 2] + .345), .012 - np.abs(p[:, 0]) - 9 * np.maximum(-.44 - p[:, 2], 0)); b.add(both(smile, grow(head, .001), .0005), '#2a1a18', 200, FUR, 'head', cell=.0016, shadow=False)
    b.add(cone((0, .573, -.365), (0, .567, -.436), .027, .019, (1, .7, 1)), WHITE, 120, FUR, 'mouth', cell=.004, shadow=False); b.add(path([(0, .582, -.39), (0, .582, -.45), (0, .57, -.487)], [.013, .0165, .013], (1, .4, 1)), '#d8707a', 110, LEATHER, 'mouth', cell=.0035, shadow=False)
    face(b, (.038, .6395, -.3705), .0235, '#4a2812', BROWN, '#120b09', (.052, .672, -.295))
    for s, q in (('l', -1), ('r', 1)): b.add(path([(q * .048, .672, -.295), (q * .078, .708, -.288), (q * .102, .69, -.325), (q * .104, .65, -.342)], [.032, .031, .026, .008], (1, 1, .5), k=.012), '#7a4322', 170, FUR, 'ear_' + s, cell=.005)
    b.add(blend(.01, *[cone((np.sin(t) * .08, .505 + .045 * np.cos(t), -.215 - np.cos(t) * .072), (np.sin(t + .63) * .08, .505 + .045 * np.cos(t + .63), -.215 - np.cos(t + .63) * .072), .014) for t in np.arange(10) * .6283]), '#d8362c', 180, CLOTH, 'neck', cell=.006, shadow=False)
    b.big('head', 1.38, (0, -.02, .02)); b.save(.07)

def cow(name='cow'):
    """The cow; and the water buffalo, on the same bones: rounder, her head low and far out, no hump, wide flat horns that sweep back."""
    wet = name == 'buffalo'; D = A(0, -.13, -.06) if wet else A(0, 0, 0); at = lambda f: lambda p: f(p - D); by = lambda *p: tuple(A(*p) + D)
    front = (.14, .84, -.42), (.155, .6, -.36), (.145, .1, -.4); hind = (.15, .9, .47), (.185, .63, .34), (.165, .39, .58), (.16, .03, .53)
    tail = [(0, 1.04, .7 + .13 * i) for i in range(6)]
    b = four(name, ((-.6, -.01, -1.36), (.6, 1.62, 1.5)) if wet else ((-.42, -.01, -1.3), (.42, 1.62, 1.5)), (0, .97, .46), (0, .99, .12), (0, .94, -.28), (0, 1.02, -.6), by(0, 1.17, -.82), .22, front, hind, tail, .04)
    if wet: horns(b, *by(0, 1.27, -.86))
    legs = []
    for q in (-1, 1):
        S, E, W = (M(q, p) for p in front); T, K, H, G = (M(q, p) for p in hind)
        legs += [cone(S, E, .12, .075, (.75, 1, 1.1)), cone(E, (W[0], .34, -.39), .07, .046), cone((W[0], .34, -.39), W, .047, .04), cone((W[0], .06, W[2]), (W[0], .035, W[2] - .02), .05, .054), ball((T[0], .84, .46), (.1, .23, .19), (-14, 0, 0)), cone((T[0], .76, .42), K, .12, .08), cone(K, H, .075, .048), cone(H, G, .048, .04), cone((G[0], .06, G[2]), (G[0], .035, G[2] - .02), .05, .054)]
    w = 1.3 if wet else 1; body = blend(.12, ball((0, .93, .47), (.2 * w, .22, .22)), ball((0, .84 - .02 * wet, .1), (.25 * w, .265 * (1 + .14 * wet), .42)), ball((0, .86, -.34), (.18 * w, .26, .22)), cone((0, .95, -.48), by(0, 1.14, -.77), .15, .105 * w, (.8, 1, 1)))
    body = blend(.07, body, ball((0, 1.13 - .06 * wet, -.32), (.06, .08, .13)), cone((0, .72, -.52), by(0, .97, -.74), .03, .035, (.6, 1, 1)), *legs); tails = path(tail, [.035, .024, .02, .02, .024, .03], k=.03)
    head = blend(.05, ball((0, 1.21, -.86), (.105, .1, .11)), cone((0, 1.18, -.9), (0, 1.045, -1.08), .092, .066), cone((0, 1.17, -.82), (0, 1.1, -.74), .09, .1)); muzzle = blend(.03, ball((0, 1.02, -1.105), (.082, .062, .062)), ball((0, .985, -1.07), (.06, .04, .06)))
    head = at(cut(blend(.03, head, muzzle), *[ball((q * .083, 1.2, -.955), .039) for q in (-1, 1)], k=.012)); nostril = at(blend(.004, *[ball((q * .036, 1.035, -1.163), (.014, .01, .014), (0, q * -20, q * 25)) for q in (-1, 1)]))
    BROWN, CREAM, NOSE, INNER, HORN, TIP = ('#594d46', '#96877a', '#1f1917', '#6b5a50', '#4a413b', '#1f1a18') if wet else ('#8a4a2a', '#efe2c8', '#5a3430', '#7a3f24', '#e8d8b4', '#4a3a32')
    def cream(p):
        if wet: return np.maximum(.33 - p[:, 1] + .02 * np.sin(p[:, 0] * 40 + p[:, 2] * 30), np.where(p[:, 2] < -.5, .022 - np.abs(p[:, 1] - .8 + .75 * (p[:, 2] + .66)) - .05 * np.maximum(p[:, 1] - .86, 0), -1))          # light socks, and the light stripe under the throat
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]; return np.maximum.reduce([np.where(y < .74, (blobs(p, .17, 3) - .9) * .06, -1), .64 - y - .25 * np.abs(z), np.where((z < -.8) & (y > 1.), np.minimum(np.interp(y, [1.08, 1.14, 1.2, 1.27], [.06, .024, .03, -.01]) - x, -.86 - z), -1), np.where((z < -.8), np.minimum(1.085 - y, -.98 - z), -1)])
    b.add(blend(.05, body, tails), BROWN, 1700, FUR, soft=.06, cell=.02, edge=cream, color2=CREAM, dark=.55); b.add(head, BROWN, 700, FUR, only=('head', 'neck'), soft=.05, cell=.0105, edge=cream, color2=CREAM, dark=.5)
    b.add(both(nostril, grow(head, .004), .002), NOSE, 90, LEATHER, 'head', cell=.006, shadow=False); mouth = at(lambda p: np.maximum(np.maximum(np.abs(p[:, 1] - .995 - .5 * np.maximum(p[:, 2] + 1.1, 0)) - .003, p[:, 2] + 1.03), np.abs(p[:, 0]) - .1)); b.add(both(mouth, grow(head, .003), .001), NOSE, 120, FUR, 'head', cell=.004, shadow=False)
    for i, q in enumerate((-1, 1)):
        for G in (front[2], hind[3]): z = G[2] - .012; b.add(both(cone((q * G[0], .075, z), (q * G[0], .035, z - .012), .054, .062), above(.0), k=.008), '#3a2f2c', 70, LEATHER, ('paw_' if G is front[2] else 'foot_') + 'lr'[i], cell=.013, shadow=False)
        horn = path([(q * x, y, z) for x, y, z in ((.05, 1.285, -.84), (.18, 1.315, -.81), (.31, 1.305, -.71), (.39, 1.3, -.56), (.39, 1.345, -.41), (.32, 1.43, -.31))], [.052, .056, .051, .041, .026, .005], (1, .66, 1), k=.03) if wet else path([(q * .06, 1.29, -.85), (q * .13, 1.35, -.86), (q * .145, 1.44, -.89)], [.026, .02, .005])
        b.add(at(horn), HORN, 190 if wet else 110, LEATHER, 'horns' if wet else 'head', cell=.011 if wet else .008, edge=(lambda p: p[:, 2] + .5) if wet else lambda p: p[:, 1] - 1.39, color2=TIP)
    face(b, by(.083, 1.2, -.95), .0385, '#2a1610', BROWN, '#1a0f0c', by(.1, 1.25 - .03 * wet, -.82), big=.72)
    for s, q in (('l', -1), ('r', 1)): b.add(at(cut(path([(q * .09, 1.25 - .03 * wet, -.82), (q * .17, 1.255 - .06 * wet, -.82), (q * .25, 1.225 - .09 * wet, -.83)], [.024, .042, .01], (1, 1, .45)), ball((q * .17, 1.25 - .06 * wet, -.85), (.05, .024, .014)), k=.004)), INNER, 130, FUR, 'ear_' + s, cell=.009)
    b.add(blend(.03, ball((0, .62, .3), (.085, .06, .11)), *[cone((q * .035, .58, z), (q * .037, .53, z), .014, .01) for q in (-1, 1) for z in (.26, .34)]), '#8f7469' if wet else '#d8a08c', 150, SKIN, 'hips', cell=.014)
    b.add(ball((0, 1.04, 1.38), (.045, .05, .1)), '#2f2320', 90, HAIR, 'tail5', cell=.016)
    f, g = (.165, .155) if wet else (.125, .1); ring = lambda t: (np.sin(t) * f, .985 - .035 * wet + g * np.cos(t), -.63 - np.cos(t) * .11)      # the rope, or the red band
    b.add(blend(.02, *[cone(ring(t), ring(t + .63), .014) for t in np.arange(10) * .6283]), '#c9a25a' if wet else '#c23a2a', 150, CLOTH, 'neck', cell=.011, shadow=False); bell = blend(.01, cone((0, .9, -.74), (0, .83, -.75), .03, .046), ball((0, .805, -.75), .016)); b.add((lambda p: bell(p + A(0, .13, 0))) if wet else bell, '#d8a040', 110, BRASS, 'neck', cell=.01, shadow=False)
    if wet: b.add(at(blend(.02, cone((0, 1.3, -.87), (0, 1.235, -.955), .035, .012), cone((-.02, 1.3, -.87), (-.035, 1.245, -.95), .02, .008), cone((.02, 1.3, -.87), (.03, 1.25, -.95), .02, .008))), '#2c2320', 90, HAIR, 'head', cell=.009)      # a fringe
    b.big('head', 1.3); b.save(.16)
def buffalo(): cow('buffalo')

def goat():
    front = (.07, .47, -.2), (.076, .33, -.17), (.07, .05, -.19); hind = (.072, .5, .22), (.086, .345, .155), (.078, .205, .28), (.076, .015, .25)
    tail = [(0, .575, .33), (0, .585, .375), (0, .59, .42)]
    b = four('goat', ((-.22, -.01, -.66), (.22, 1.02, .5)), (0, .535, .22), (0, .545, .05), (0, .525, -.14), (0, .575, -.26), (0, .73, -.37), .1, front, hind, tail, .025); horns(b, 0, .8, -.38)
    legs = []
    for q in (-1, 1):
        S, E, W = (M(q, p) for p in front); T, K, H, G = (M(q, p) for p in hind)
        legs += [cone(S, E, .056, .034, (.75, 1, 1.1)), cone(E, W, .031, .0195), cone(W, (W[0], .02, W[2] - .01), .022, .026), ball((T[0], .47, .215), (.05, .11, .09), (-14, 0, 0)), cone((T[0], .42, .19), K, .056, .037), cone(K, H, .034, .022), cone(H, G, .021, .02), cone((G[0], .05, G[2] + .004), (G[0], .02, G[2] - .006), .021, .026)]
    body = blend(.05, ball((0, .515, .215), (.09, .1, .11)), ball((0, .48, .03), (.118, .128, .2)), ball((0, .485, -.16), (.086, .122, .1)), cone((0, .53, -.23), (0, .71, -.36), .07, .05)); body = blend(.03, body, *legs); tails = path(tail, [.026, .024, .008])
    head = blend(.022, ball((0, .765, -.385), (.055, .052, .058)), cone((0, .755, -.4), (0, .688, -.495), .046, .031), cone((0, .75, -.36), (0, .7, -.33), .05, .05)); head = cut(head, *[ball((q * .0405, .777, -.43), .0215) for q in (-1, 1)], k=.006)
    CREAM, BROWN = '#ede2cc', '#8a5230'; coat = lambda p: np.maximum((blobs(p, .115, 1) - .35) * .04, np.where(p[:, 2] < -.3, np.minimum(np.abs(p[:, 0]) - .016, p[:, 1] - .69 + .3 * (p[:, 2] + .4)), -1))
    b.add(blend(.02, body, tails), CREAM, 1300, FUR, soft=.028, cell=.0095, edge=coat, color2=BROWN); b.add(head, CREAM, 520, FUR, only=('head', 'neck'), soft=.02, cell=.005, edge=coat, color2=BROWN, dark=.5)
    b.add(both(blend(.003, *[ball((q * .012, .692, -.525), (.006, .004, .006), (0, 0, q * 30)) for q in (-1, 1)], ball((0, .682, -.527), (.003, .008, .004))), grow(head, .002), .001), '#5a3a34', 80, LEATHER, 'head', cell=.0026, shadow=False)
    mouth = lambda p: np.maximum(np.abs(p[:, 1] - .67 - .75 * np.maximum(p[:, 2] + .505, 0)) - .0014, p[:, 2] + .468); b.add(both(mouth, grow(head, .0012), .0005), '#4a2a24', 100, FUR, 'head', cell=.002, shadow=False)
    b.add(cone((0, .665, -.485), (0, .585, -.47), .019, .004, (.8, 1, 1)), BROWN, 60, HAIR, 'head', cell=.006); face(b, (.0405, .777, -.4275), .0212, '#5f3d1c', BROWN, '#1a100c', (.05, .79, -.37), seg=10)
    for i, q in enumerate((-1, 1)):
        for G in (front[2], hind[3]): z = G[2] - .006; b.add(both(cone((q * G[0], .04, z), (q * G[0], .018, z - .006), .0265, .031), above(.0), k=.004), '#40332e', 50, LEATHER, ('paw_' if G is front[2] else 'foot_') + 'lr'[i], cell=.0075, shadow=False)
        b.add(path([(q * .022, .805, -.375), (q * .034, .87, -.345), (q * .048, .915, -.28), (q * .056, .92, -.215)], [.0165, .0145, .011, .003]), '#8a7a66', 110, LEATHER, 'horns', cell=.006); b.add(path([(q * .045, .79, -.37), (q * .085, .775, -.372), (q * .125, .725, -.385)], [.014, .024, .006], (1, 1, .5)), '#6a3d24', 90, FUR, 'ear_' + 'lr'[i], cell=.006)
    b.big('head', 1.38); b.short(.36, .8); b.save(.08)

def sheep():
    """A mountain sheep: a ball of wool on four thin dark legs, a dark face, horns rolled up beside the ears."""
    front = (.07, .45, -.19), (.076, .31, -.165), (.07, .05, -.18); hind = (.072, .47, .2), (.082, .32, .145), (.076, .19, .25), (.075, .015, .225)
    tail = [(0, .55, .3), (0, .5, .34), (0, .42, .35)]
    b = four('sheep', ((-.27, -.01, -.62), (.27, .95, .46)), (0, .51, .2), (0, .52, .04), (0, .5, -.13), (0, .55, -.25), (0, .67, -.37), .14, front, hind, tail, .035); horns(b, 0, .74, -.38)
    WOOL, DARK = '#eee4d0', '#4a3830'; curls = lambda p: .009 * np.sin(p[:, 0] * 62 + 2 * np.sin(p[:, 1] * 21)) * np.sin(p[:, 1] * 58) * np.sin(p[:, 2] * 60 + 2 * np.sin(p[:, 0] * 19))
    wool = blend(.05, ball((0, .525, .17), (.155, .155, .165)), ball((0, .515, -.02), (.172, .165, .2)), ball((0, .53, -.18), (.145, .15, .13)), cone((0, .55, -.23), (0, .66, -.335), .11, .078), *[ball((q * .08, .41, z), (.062, .1, .085)) for q in (-1, 1) for z in (-.19, .2)])
    b.add(blend(.03, wool, path(tail, [.046, .046, .026])), WOOL, 820, FUR, soft=.035, cell=.0135, folds=curls)
    face(b, (.0415, .724, -.4325), .0212, '#6b4620', DARK, '#1a100c', (.05, .735, -.37), seg=10)
    for i, q in enumerate((-1, 1)):
        S, E, W = (M(q, p) for p in front); T, K, H, G = (M(q, p) for p in hind); d = 'lr'[i]
        b.add(blend(.01, cone(E, W, .031, .02), cone(W, (W[0], .012, W[2] - .012), .0215, .028)), DARK, 60, FUR, cell=.0085, only=('fore_' + d, 'paw_' + d)); b.add(blend(.012, cone(K, H, .036, .022), cone(H, G, .021, .0205), cone((G[0], .045, G[2]), (G[0], .012, G[2] - .012), .021, .028)), DARK, 80, FUR, cell=.0085, only=('shin_' + d, 'foot_' + d))
        b.add(path([(q * (.044 + .017 * t), .752 + (.056 - .006 * t) * np.sin(1.9 - t * 1.25), -.352 - (.056 - .006 * t) * np.cos(1.9 - t * 1.25)) for t in np.linspace(0, 4.6, 12)], list(np.linspace(.0225, .006, 12)), k=.006), '#b9a380', 120, LEATHER, 'horns', cell=.0065)
        b.add(path([(q * .045, .735, -.37), (q * .09, .715, -.375), (q * .128, .672, -.385)], [.014, .024, .006], (1, 1, .5)), DARK, 56, FUR, 'ear_' + d, cell=.006)
    head = blend(.022, ball((0, .71, -.395), (.055, .053, .06)), cone((0, .7, -.405), (0, .632, -.495), .047, .035)); head = cut(head, *[ball((q * .0415, .724, -.435), .0215) for q in (-1, 1)], k=.006)
    b.add(head, DARK, 320, FUR, only=('head', 'neck'), soft=.02, cell=.0055, dark=.5); b.add(blend(.02, ball((0, .77, -.375), (.05, .03, .05)), ball((0, .755, -.42), (.03, .022, .022))), WOOL, 90, FUR, 'head', cell=.008, folds=curls)
    b.add(both(blend(.003, *[ball((q * .012, .637, -.528), (.006, .004, .006), (0, 0, q * 30)) for q in (-1, 1)], ball((0, .627, -.53), (.003, .008, .004))), grow(head, .002), .001), '#1e1512', 70, LEATHER, 'head', cell=.0028, shadow=False)
    mouth = lambda p: np.maximum(np.abs(p[:, 1] - .614 - .75 * np.maximum(p[:, 2] + .505, 0)) - .0014, p[:, 2] + .468); b.add(both(mouth, grow(head, .0012), .0005), '#1e1512', 90, FUR, 'head', cell=.002, shadow=False)
    b.big('head', 1.36); b.short(.34, .78); b.save(.08)

def fowl(name, hips, neck, head, leg, body, colour, tris, skin, foot, eye, extra, web=False):
    b = Body(name, ((-.16, -.005, -.3), (.16, .45, .3))); b.bone('hips', None, hips, (hips[0], hips[1], hips[2] + .05), .06); b.bone('neck', 'hips', neck, head, .03); b.bone('head', 'neck', head, (head[0], head[1], head[2] - .02), .028)
    for s, q in (('l', -1), ('r', 1)):
        T, K, F = (M(q, p) for p in leg); b.bone('thigh_' + s, 'hips', T); b.bone('shin_' + s, 'thigh_' + s, K); b.bone('foot_' + s, 'shin_' + s, F)
        b.add(cone(T, K, .03, .011), colour, 50, FUR, 'thigh_' + s, cell=.007); b.add(cone(K, F, .0075, .0065), foot, 24, LEATHER, 'shin_' + s, cell=.004, shadow=False); b.add(cone(F, (F[0], .008, F[2]), .0065), foot, 24, LEATHER, 'foot_' + s, cell=.004, shadow=False)
        toes = [cone((F[0], .008, F[2]), (F[0] + d, .006, F[2] - z), .0055, .004) for d, z in ((-.022, .036), (0, .044), (.022, .036), (0, -.02))]; b.add(blend(.012, *toes, *([ball((F[0], .006, F[2] - .022), (.022, .004, .022))] if web else [])), foot, 80, LEATHER, 'foot_' + s, cell=.0045, shadow=False)
    b.add(body, colour, tris, FUR, soft=.018, cell=.0075, only=('hips', 'neck', 'head'), **extra)
    for s, q in (('l', -1), ('r', 1)): b.bone('eye_' + s, 'head', M(q, eye)); b.eye('eye_' + s, .0092, '#24160f', segs=9, rings=5, big=.6)
    return b
def hen():
    body = blend(.045, ball((0, .195, .025), (.068, .07, .09)), cone((0, .215, -.03), (0, .315, -.065), .05, .025), cone((0, .225, .08), (0, .3, .15), .045, .014, (.45, 1, 1))); body = blend(.01, body, ball((0, .33, -.072), (.026, .026, .029)))
    b = fowl('hen', (0, .19, .02), (0, .24, -.045), (0, .315, -.068), ((.03, .17, .01), (.033, .115, -.014), (.033, .05, .012)), body, '#efe3cc', 520, None, '#e0a03a', (.0152, .337, -.0838), dict(edge=lambda p: np.maximum(p[:, 2] + 1.6 * (p[:, 1] - .3) - .11, np.where(p[:, 1] > .24, .012 * np.sin(p[:, 1] * 300 + p[:, 0] * 200) - .006, -1)), color2='#3a2620'))
    for s, q in (('l', -1), ('r', 1)): b.bone('wing_' + s, 'hips', (q * .055, .22, -.02)); b.add(ball((q * .064, .197, .035), (.016, .042, .066), (12, q * 6, 0)), '#dccbb0', 110, FUR, 'wing_' + s, cell=.006, edge=lambda p: p[:, 2] - .07, color2='#3a2620')
    horns(b, 0, .335, -.08); b.add(blend(.006, *[ball((0, .357 + .006 * (i == 1), -.09 + .018 * i), (.0045, .013, .0105)) for i in range(3)]), '#d8281f', 90, SKIN, 'horns', cell=.0035); b.add(blend(.004, *[ball((q * .008, .312, -.098), (.005, .012, .007)) for q in (-1, 1)]), '#d8281f', 60, SKIN, 'horns', cell=.003); b.add(cone((0, .328, -.096), (0, .32, -.124), .0085, .001), '#e8b04a', 40, LEATHER, 'head', cell=.003)
    b.big('head', 1.34); b.save(.04)
def duck():
    body = blend(.045, ball((0, .125, .03), (.078, .062, .125)), cone((0, .14, -.06), (0, .235, -.105), .045, .026), cone((0, .145, .12), (0, .185, .175), .03, .008, (1.2, .6, 1))); body = blend(.012, body, ball((0, .25, -.115), (.03, .029, .035)))
    b = fowl('duck', (0, .12, .03), (0, .16, -.075), (0, .238, -.108), ((.032, .1, .035), (.035, .07, .02), (.035, .035, .035)), body, '#f4ecdc', 520, None, '#e8862a', (.0178, .258, -.1272), dict(edge=lambda p: np.where((p[:, 1] < .15) & (p[:, 2] > .05), p[:, 2] - .135, -1), color2='#cdbfa4'), web=True)
    for s, q in (('l', -1), ('r', 1)): b.bone('wing_' + s, 'hips', (q * .06, .155, -.03)); b.add(ball((q * .068, .14, .045), (.02, .04, .092), (10, q * 5, 0)), '#e6dac4', 110, FUR, 'wing_' + s, cell=.007)
    b.add(blend(.008, ball((0, .244, -.15), (.014, .009, .02)), ball((0, .239, -.172), (.016, .005, .015))), '#f09a2e', 80, LEATHER, 'head', cell=.004); b.big('head', 1.36); b.save(.05)
def bird(name, k, back, belly, bib, beak):
    """Sparrow or crow: the same small shape. The folded wing opens in flight."""
    b = Body(name, ((-.1 * k, -.005, -.16 * k), (.1 * k, .2 * k, .2 * k))); u = lambda *p: tuple(c * k for c in p)
    b.bone('hips', None, u(0, .06, 0)); b.bone('head', 'hips', u(0, .088, -.03))
    b.add(blend(.02 * k, ball(u(0, .06, 0), u(.03, .03, .044), (-18, 0, 0)), cone(u(0, .05, .035), u(0, .042, .095), .016 * k, .008 * k, (1.3, .5, 1))), back, 150, FUR, 'hips', cell=.005 * k, edge=lambda p: np.where(p[:, 2] < .04 * k, .052 * k - p[:, 1] - .35 * p[:, 2], -1), color2=belly)
    b.add(blend(.006 * k, ball(u(0, .098, -.036), u(.023, .022, .025)), cone(u(0, .08, -.02), u(0, .09, -.03), .024 * k)), back, 110, FUR, 'head', cell=.004 * k, edge=lambda p: np.maximum(.1 * k - p[:, 1] - 1.2 * np.abs(p[:, 0]) - .3 * (p[:, 2] + .04 * k), -1), color2=bib); b.add(cone(u(0, .097, -.056), u(0, .093, -.078), .0075 * k, .001), beak, 24, LEATHER, 'head', cell=.003 * k)
    for s, q in (('l', -1), ('r', 1)):
        b.add(ball(u(q * .0134, .103, -.0486), .0064 * k), '#120d0c', 40, BRASS, 'head', cell=.0025 * k, shadow=False); b.bone('wing_' + s, 'hips', u(q * .024, .072, -.018)); b.add(ball(u(q * .029, .063, .022), u(.006, .019, .046), (14, q * 5, 0)), back, 60, FUR, 'wing_' + s, cell=.0045 * k, edge=lambda p: p[:, 2] - .03 * k, color2='#2a201c'); b.spike(u(q * .012, .036, 0), u(q * .014, .0, -.012), .0018 * k, '#6a5040', 'hips')
    b.big('head', 1.22); b.save(.02 * k)
def sparrow(): bird('sparrow', 1.15, '#8a5a34', '#d8c8b0', '#3a2a22', '#4a3c34')
def crow(): bird('crow', 2.7, '#1d1c22', '#4a4850', '#5a5862', '#17161a')

if __name__ == '__main__':
    for f in [dog, cow, buffalo, goat, sheep, hen, duck, sparrow, crow]:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]: f()
