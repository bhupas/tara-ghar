"""The people of the valley. One body, many lives: age, build, face and clothes are choices. Run from the project root:
   people_folk.py            everybody
   people_folk.py maya bir   only these"""
import sys
from people_kit import *
from people_kanchha import topi

P = lambda q, x, y, z: (q * x, y, z)

class Folk(Body):
    def __init__(s, name, skin='#a8714c', hair='#1a1412', build=1., belly=0., size=1., head=1.14, fine=1., woman=False, smile=1., brow=.0052, eye='#2a170d', jaw=1., nose=1., lips='#8a4a3c'):
        super().__init__(name, ((-.5, -.02, -.95), (.5, 1.85, .62))); s.skin, s.hair, s.w, s.size, s.bighead, s.fine, s.woman = skin, hair, build, size, head, fine, woman
        w, sh = build, (.150 if woman else .165) * build
        s.bone('hips', None, (0, .9, 0), (0, .99, 0), .12 * w); s.bone('spine', 'hips', (0, 1., 0), (0, 1.11, 0), .115 * w); s.bone('chest', 'spine', (0, 1.15, 0), (0, 1.29, 0), .12 * w)
        s.bone('neck', 'chest', (0, 1.345, .012), (0, 1.4, .01), .048); s.bone('head', 'neck', (0, 1.425, .005), (0, 1.55, 0), .085); s.bone('mouth', 'head', (0, 1.4535, -.0865))
        for d, q in (('l', -1), ('r', 1)):
            for n in ('eye_', 'lid_'): s.bone(n + d, 'head', P(q, .0315, 1.5165, -.0605))
            s.bone('brow_' + d, 'head', P(q, .032, 1.548, -.078))
            s.bone('arm_' + d, 'chest', P(q, sh, 1.283, .004), P(q, sh + .1, 1.09, .012), .045); s.bone('fore_' + d, 'arm_' + d, P(q, sh + .12, 1.062, .018), P(q, sh + .2, .9, -.003), .036); s.bone('paw_' + d, 'fore_' + d, P(q, sh + .22, .857, -.01), P(q, sh + .255, .775, -.02), .03)
            s.bone('thigh_' + d, 'hips', P(q, .086, .875, 0), P(q, .094, .53, -.008), .075 * w); s.bone('shin_' + d, 'thigh_' + d, P(q, .095, .48, -.01), P(q, .099, .13, .015), .05); s.bone('foot_' + d, 'shin_' + d, P(q, .1, .078, .018), P(q, .104, .035, -.08), .045)
        s.sh = sh; T = lambda n: max(40, int(n * fine))
        # ---- the face
        skull = blend(.03, ball((0, 1.553, .006), (.077, .086, .092)), ball((0, 1.487, -.022), (.063 * jaw, .073, .066)), ball((0, 1.428, -.052), (.029 * jaw, .02, .026)), *[ball(P(q, .037, 1.487, -.053), .029) for q in (-1, 1)])
        skull = blend(.012, skull, cone((-.043, 1.549, -.066), (0, 1.541, -.080), .0115), cone((.043, 1.549, -.066), (0, 1.541, -.080), .0115), cone((0, 1.532, -.081), (0, 1.493, -.099 - .004 * (nose - 1)), .0085, .0115 * nose))
        skull = cut(skull, *[ball(P(q, .0315, 1.5165, -.0665), (.0225, .0175, .019)) for q in (-1, 1)], k=.008)
        skull = blend(.005, skull, ball((0, 1.4895, -.102 - .004 * (nose - 1)), .0128 * nose), *[ball(P(q, .0118 * nose, 1.4865, -.0935), .0082 * nose) for q in (-1, 1)])
        up = 5. * smile
        skull = blend(.006, skull, *[cone(P(q, 0, 1.4588, -.0835), P(q, .019, 1.456 + up * .0005, -.0735), .0062, .003) for q in (-1, 1)], *[cone(P(q, 0, 1.448, -.0815), P(q, .016, 1.4505 + up * .0005, -.0735), .0072, .003) for q in (-1, 1)])
        skull = blend(.004, skull, *[cut(ball(P(q, .079, 1.507, .012), (.0085, .027, .0175), (8, q * 18, q * 8)), ball(P(q, .091, 1.51, .004), (.008, .017, .010)), k=.004) for q in (-1, 1)])
        neck = cone((0, 1.31, .014), (0, 1.45, .008), .05 if not woman else .043, .045 if not woman else .039)
        s.face = blend(.02, skull, neck); line = lambda x: 1.4532 + up * x * x
        def mouth(p):
            x, y = np.abs(p[:, 0]), p[:, 1]; lip = np.minimum(np.interp(x, [0, .006, .02], [1.4662, 1.4668, 1.4545 + up * .0004]) - y, y - np.interp(x, [0, .016, .021], [1.4395, 1.4445, 1.4535 + up * .0004])); return np.where(p[:, 2] < -.06, lip, -1)
        s.add(s.face, skin, T(1500), SKIN, only=('head', 'neck', 'chest'), soft=.02, cell=.0036, edge=mouth, color2=lips)
        s.add(both(lambda p: np.maximum(np.maximum(np.abs(p[:, 1] - line(p[:, 0])) - .0011, np.abs(p[:, 0]) - .0205), p[:, 2] + .06), grow(s.face, .0007), k=.0003), '#3a1713', T(150), SKIN, 'head', cell=.0011, shadow=False)
        s.add(both(ball((0, 1.4535, -.0865), (.0125, .0085, .012)), grow(s.face, .0014), k=.001), '#2a0d0c', T(90), SKIN, 'mouth', cell=.0016, shadow=False)
        for d, q in (('l', -1), ('r', 1)):
            n = 14 if fine > .7 else 10
            s.eye('eye_' + d, .0182, eye, segs=n, rings=8 if fine > .7 else 5); s.lid('lid_' + d, .0193, np.array(lin(skin)) * .92, '#1a0f0c', low=-34, segs=n, rings=7 if fine > .7 else 5)
            arch = blend(.003, cone(P(q, .013, 1.5455, -.0855), P(q, .031, 1.5515, -.0785), brow * .8, brow), cone(P(q, .031, 1.5515, -.0785), P(q, .049, 1.545, -.0615), brow, brow * .45))
            s.add(both(arch, grow(s.face, .0022), k=.001), hair, T(90), HAIR, 'brow_' + d, cell=.0022, shadow=False)
            s.hand(d, q)

    def hand(s, d, q):
        W = s.at('paw_' + d); g = lambda x, y, z: W + A(q * x, y, z)
        f = blend(.012, cone(g(-.012, .035, .004), g(.004, -.012, 0), .021, .02, (.85, 1, 1.05)), ball(g(.017, -.042, -.001), (.0135, .034, .029), (0, 0, q * 25)))
        f = blend(.005, f, *[cone(g(.027, -.062, -.021 + .0142 * i), g(.036 - .003 * abs(i - 1.3), -.112 + .007 * abs(i - 1.2), -.024 + .0148 * i), .0083, .0066) for i in range(4)], path([g(.004, -.03, -.02), g(.006, -.054, -.041), g(.011, -.08, -.048)], [.0105, .0095, .0072]))
        s.add(f, s.skin, max(110, int(330 * s.fine)), SKIN, 'paw_' + d, cell=.0042)

    # ---- clothes
    def trunk(s, r=0.):
        w = s.w; k = .92 if s.woman else 1.
        f = blend(.06, cone((-.075 * w, 1.235, .004), (.075 * w, 1.235, .004), .082 * k, None, (1, 1, .92)), cone((0, 1.2, 0), (0, 1.02, 0), .112 * w * k, .1 * w * k, (1.16, 1, .86)), cone((0, 1.02, 0), (0, .9, .004), .1 * w * k, .118 * w, (1.14, 1, .92)))
        f = blend(.05, f, cone((-s.sh, 1.278, .006), (s.sh, 1.278, .006), .046), cone((0, 1.28, .01), (0, 1.335, .012), .062, .052))
        if s.woman: f = blend(.045, f, *[ball(P(q, .05, 1.178, -.075), (.05, .05, .042)) for q in (-1, 1)])
        return grow(f, r)
    def sleeve(s, q, r=.05, end=.94, cuff=.036):
        S, E, W = A(q * s.sh, 1.283, .004), A(q * (s.sh + .12), 1.062, .018), A(q * (s.sh + .22), .857, -.01)
        t = np.clip((1.283 - end) / .426, 0, 1); far = S + (E - S) * min(t * 1.95, 1) if t < .513 else E + (W - E) * ((t - .513) / .487)
        return blend(.02, cone(S, E if t >= .513 else far, r * s.w, (r - .007) * s.w), *([cone(E, far, (r - .007) * s.w, cuff)] if t > .513 else []))
    def shirt(s, color, tris=1100, kind=CLOTH, hem=.86, r=0., cuff=.036, end=.89, **o):
        """Trunk and sleeves in one."""
        s.body = blend(.035, s.trunk(r), s.sleeve(-1, .05 + r, end, cuff), s.sleeve(1, .05 + r, end, cuff)); neck = cone((0, 1.3, .0), (0, 1.5, .006), .049 if not s.woman else .058)
        s.add(cut(both(s.body, above(hem), k=.01), neck, k=.012), color, int(tris * s.fine), kind, cell=.0095, folds=lambda p: .0022 * np.sin(p[:, 1] * 70 + p[:, 0] * 40) * (np.abs(p[:, 0]) > s.sh * .9), **o)
    def collar(s, color, high=.03, r=.054):
        s.add(cut(cone((0, 1.325, .010), (0, 1.325 + high, .006), r + .006, r), cone((0, 1.2, .010), (0, 1.5, .003), r - .005), k=.003), color, int(170 * s.fine), CLOTH, only=('neck', 'chest'), cell=.006)
    def flare(s, color, top, hem, r0, r1, kind=CLOTH, tris=700, pleats=11, deep=.012, squash=.86, move=('hips', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r'), **o):
        """A skirt, or the long tail of a daura."""
        f = lathe((0, 0, .002), [(hem, r1), (hem + (top - hem) * .5, r0 + (r1 - r0) * .62), (hem + (top - hem) * .82, r0 + (r1 - r0) * .25), (top, r0)], squash)
        folds = lambda p: deep * np.clip((top - p[:, 1]) / (top - hem), 0, 1) * np.sin(np.arctan2(p[:, 0], p[:, 2]) * pleats + 1.3 * np.sin(p[:, 1] * 5))
        s.add(f, color, int(tris * s.fine), kind, cell=.011, soft=.045, only=move, folds=folds, **o)
    def trousers(s, color, wide=.082, cuff=.05, end=.1, tris=700, **o):
        legs = [blend(.03, cone(P(q, .084, .89, .0), P(q, .095, .49, -.006), .098 * s.w, wide * .9), cone(P(q, .095, .49, -.006), P(q, .1, end + .02, .014), wide * .86, cuff)) for q in (-1, 1)]
        s.add(both(blend(.03, cone((0, .93, .004), (0, .88, .004), .112 * s.w, .118 * s.w, (1.16, 1, .95)), *legs), above(end), k=.008), color, int(tris * s.fine), CLOTH, cell=.0105, soft=.03, folds=lambda p: .003 * np.sin(p[:, 1] * 55 + 20 * p[:, 0]) * (p[:, 1] < .8), **o)
    def feet(s, color=None, sole='#d8cfc0', sock=None):
        """Bare feet in slippers, or shoes."""
        for d, q in (('l', -1), ('r', 1)):
            foot = blend(.022, cone(P(q, .1, .082, .018), P(q, .1, .05, .03), .036, .037), ball(P(q, .1, .036, .034), (.034, .036, .04)), cone(P(q, .102, .042, .0), P(q, .108, .028, -.092), .036, .026, (1.12, .9, 1)), ball(P(q, .108, .026, -.115), (.042, .022, .036)))
            foot = both(foot, above(.008), k=.006)
            if color: s.add(grow(foot, .006), color, int(300 * s.fine), CLOTH, 'foot_' + d, cell=.0065, edge=lambda p: .022 - p[:, 1], color2=sole)
            else:
                s.add(foot, s.skin, int(300 * s.fine), SKIN, 'foot_' + d, cell=.0065)
                s.add(both(grow(foot, .012), below(.018), k=.004), sole, int(110 * s.fine), LEATHER, 'foot_' + d, cell=.007)
                s.add(cone(P(q, .064, .024, -.06), P(q, .15, .024, -.06), .046, None, (1, 1, .42)), '#2c4a7a', int(90 * s.fine), LEATHER, 'foot_' + d, cell=.007)
            s.add(cone(P(q, .099, .075, .017), P(q, .098, .2, .012), .037, .043), sock or s.skin, int(100 * s.fine), CLOTH if sock else SKIN, 'shin_' + d, cell=.009)
    def patuka(s, color, y0=.965, y1=1.075, r=.012, kind=CLOTH, **o):
        s.add(both(both(s.trunk(r + .004), above(y0), k=.012), below(y1), k=.012), color, int(420 * s.fine), kind, only=('hips', 'spine', 'chest'), soft=.03, cell=.009, folds=lambda p: .0035 * np.sin(p[:, 1] * 260 + 2.2 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 2)), **o)
    def vest(s, color, hem=.93, open=.03, r=.012, tris=700, kind=CLOTH, deep=1.2, **o):
        """A waistcoat: open in front, holes for the arms."""
        v = lambda p: np.maximum(np.abs(p[:, 0]) - (open + .32 * np.maximum(p[:, 1] - deep, 0)), p[:, 2] + .01) if open >= 0 else np.maximum(np.abs(p[:, 0]) - .5 * np.maximum(p[:, 1] - deep, 0), p[:, 2] + .01)
        s.add(cut(both(both(s.trunk(r), above(hem), k=.006), below(1.345), k=.01), v, cone((0, 1.3, .0), (0, 1.5, .004), .066), *[cone(P(q, s.sh + .005, 1.262, .004), P(q, s.sh + .2, 1.21, .004), .07 * s.w, .09) for q in (-1, 1)], k=.007), color, int(tris * s.fine), kind, cell=.0088, only=('hips', 'spine', 'chest'), soft=.03, **o)
    def cap(s, *more, line=.022, side=.0, **o):
        """Hair close to the head, off the face."""
        top = grow(ball((0, 1.553, .006), (.077, .086, .092)), .0085); face = lambda p: np.minimum(.075 - np.hypot(p[:, 0] * .95, (p[:, 1] - 1.503 - side) * .86) + line * 0, -p[:, 2] - .012) 
        s.add(blend(.012, cut(both(blend(.02, top, ball((0, 1.5, .045), (.066, .06, .055))), above(1.452), k=.01), face, k=.006), *more), s.hair, int(620 * s.fine), HAIR, 'head', cell=.0055, **o)
    def done(s):
        s.big('head', s.bighead)
        if s.size != 1:
            for p in s.parts: p['v'] = p['v'] * np.float32(s.size)
            s.bones = [(n, q, a * s.size) for n, q, a in s.bones]
        s.save(.08)

def hajurba():
    b = Folk('hajurba', '#a06a45', '#d9d4c8', build=.95, brow=.0072, smile=.6, jaw=.96, nose=1.12)
    cream = '#dccfb2'
    over = lambda p: np.where((p[:, 2] < -.03) & (p[:, 1] > .7), .0035 - np.abs(p[:, 0] + .05 - .42 * np.clip(1.31 - p[:, 1], 0, .28)), -1)        # the daura closes across the chest
    b.shirt(cream, edge=over, color2='#a8987a'); b.collar(cream, .034); b.flare(cream, .955, .6, .135, .2, pleats=9, deep=.009, tris=520); b.trousers(cream, .078, .038, .1); b.feet('#4a4038', '#c9bfae')
    b.vest('#3d3a3c', open=.034, edge=lambda p: np.where(p[:, 2] < 0, .004 - np.abs(np.abs(p[:, 0]) - .085) - 9 * np.maximum(np.abs(p[:, 1] - 1.03) - .003, 0) * 0 + np.where(np.abs(p[:, 1] - 1.03) < .004, .03, -.1), -1), color2='#232123')
    b.cap(); b.add(topi((0, 1.575, .008), .0905, .108, lean=7), '#b09a80', 460, DHAKA, 'head', cell=.005)
    tash = blend(.004, *[path([P(q, .002, 1.4725, -.0975), P(q, .017, 1.4685, -.0915), P(q, .034, 1.4555, -.0735)], [.0062, .0068, .003]) for q in (-1, 1)])
    b.add(tash, '#e4dfd4', 260, HAIR, 'head', cell=.0028, shadow=False)
    b.bones.append(('p_board', None, A(0, 0, -.5)))                                                       # bagh-chal: four tigers, twenty goats
    b.add(box((0, .012, -.5), (.13, .012, .13), .004), '#7a4a26', 60, CLOTH, 'p_board', cell=.008, shadow=False)
    for x in range(-2, 3):
        for a, c in (((x * .055, .0245, -.61), (x * .055, .0245, -.39)), ((-.11, .0245, -.5 + x * .055), (.11, .0245, -.5 + x * .055))): b.spike(a, c, .0018, '#e0c890', 'p_board')
    for i, (x, z) in enumerate(((-2, -2), (2, -2), (-2, 2), (1, 1), (0, 0), (-1, 0), (0, 1), (1, -1), (2, 0), (-1, -2))): b.add(cone((x * .055, .028, -.5 + z * .055), (x * .055, .05 if i < 4 else .036, -.5 + z * .055), .0095, .005), '#d9a441' if i < 4 else '#e8e0d0', 26, BRASS if i < 4 else SKIN, 'p_board', cell=.006, shadow=False)
    b.done()

def maya():
    b = Folk('maya', '#a8714a', '#17110f', build=.96, woman=True, smile=1.7, brow=.0042, jaw=.93, nose=.92, lips='#93433a')
    b.shirt('#7a1f2e', hem=.93, end=.99, cuff=.043); b.flare('#23486b', 1.03, .09, .125, .215, PRINT, 1000, pleats=13, deep=.013, color2='#d9a58a'); b.patuka('#c9992e', .975, 1.085); b.feet(None, '#4a2f22')
    b.cap(cone((0, 1.545, .085), (0, 1.535, .118), .034, .03), ball((0, 1.538, .125), (.043, .04, .034)), side=-.004)
    b.add(cut(ball((0, 1.538, .108), (.047, .045, .012)), ball((0, 1.538, .125), .036), k=.004), '#c22a35', 120, CLOTH, 'head', cell=.005, shadow=False)
    pote = lambda r, y: path([(np.sin(t) * r, y - .03 * np.cos(t) - .035 * np.cos(t) * (np.cos(t) > 0) - .012, .004 - np.cos(t) * (r + .028 * (np.cos(t) > 0))) for t in np.linspace(-np.pi, np.pi, 17)], [.0058] * 17)
    b.add(pote(.062, 1.318), '#1f7a45', 330, SKIN, 'chest', cell=.0045, shadow=False); b.add(ball((0, 1.243, -.100), (.007, .016, .007)), '#e0a93a', 50, BRASS, 'chest', cell=.004, shadow=False)
    for q in (-1, 1): b.add(ball(P(q, .0835, 1.482, .006), (.0055, .0085, .0055)), '#e8b545', 50, BRASS, 'head', cell=.003, shadow=False)
    b.add(ball((-.0165, 1.489, -.0985), .0028), '#e8b545', 24, BRASS, 'head', cell=.0014, shadow=False)
    # a shawl over the shoulders, ends hanging in front
    wrap = both(both(grow(blend(.05, b.trunk(.014), b.sleeve(-1, .055, 1.12, .06), b.sleeve(1, .055, 1.12, .06)), .004), lambda p: 1.165 - .5 * np.clip(-p[:, 2] - .02, 0, .1) - p[:, 1] - .05 * np.abs(p[:, 0]) * 2, k=.01), below(1.345), k=.01)
    b.add(cut(wrap, lambda p: np.maximum(np.abs(p[:, 0]) - .028 - .12 * np.clip(1.34 - p[:, 1], 0, 1), p[:, 2] + .0), cone((0, 1.28, .01), (0, 1.5, .004), .067), k=.008), '#3f6b52', 760, CHECK, cell=.009, color2='#e0c9a0', soft=.03, folds=lambda p: .004 * np.sin(p[:, 0] * 60 + p[:, 1] * 30))
    W = b.at('paw_r'); b.bone('p_kettle', 'paw_r', W + A(.03, -.07, -.03)); K = b.at('p_kettle')                  # held by its handle: the pot hangs below
    pot = blend(.012, lathe(K + A(0, -.17, -.02), [(0, .055), (.02, .066), (.06, .064), (.09, .045), (.1, .02)]), path([K + A(0, -.13, -.075), K + A(0, -.1, -.115), K + A(0, -.065, -.135)], [.015, .011, .008]), path([K + A(0, -.085, .035), K + A(0, -.03, .035), K + A(0, .0, .01), K + A(0, .0, -.03), K + A(0, -.075, -.06)], [.007] * 5), k=.01) if False else None
    kettle = blend(.006, lathe(K + A(0, -.17, -.02), [(0, .055), (.02, .066), (.06, .064), (.09, .045), (.1, .02)]), path([K + A(0, -.13, -.075), K + A(0, -.1, -.115), K + A(0, -.065, -.135)], [.015, .011, .008]), path([K + A(0, -.09, .04), K + A(0, -.02, .035), K + A(0, .0, .0), K + A(0, -.02, -.055), K + A(0, -.09, -.07)], [.0065] * 5))
    b.add(kettle, '#b9bcc0', 420, BRASS, 'p_kettle', cell=.0052, shadow=False)
    L = b.at('paw_l'); b.bone('p_glass', 'paw_l', L + A(-.035, -.07, -.045)); G = b.at('p_glass'); b.add(cone(G + A(0, -.028, 0), G + A(0, .028, 0), .017, .023, (1, 1, 1)), '#b5651f', 90, EYE if False else LEATHER, 'p_glass', cell=.006, shadow=False)
    b.done()

ALL = [hajurba, maya]
if __name__ == '__main__':
    for f in ALL:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]: f()
