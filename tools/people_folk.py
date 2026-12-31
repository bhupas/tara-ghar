"""The people of the valley. One body, many lives: age, build, face and clothes are choices. Run from the project root:
   people_folk.py            everybody
   people_folk.py maya bir   only these"""
import sys
from people_kit import *
from people_kanchha import topi

P = lambda q, x, y, z: (q * x, y, z)

class Folk(Body):
    def __init__(s, name, skin='#b27c56', hair='#1a1412', build=1., belly=0., size=1., head=1.4, hand=1.45, fine=1., woman=False, thin=False, smile=1., brow=.0052, eye='#2a170d', jaw=1., nose=1., lips='#94533f'):
        super().__init__(name, ((-.85, -.02, -.95), (.85, 1.85, .62))); s.skin, s.hair, s.w, s.size, s.bighead, s.bighand, s.fine, s.woman, s.thin = skin, hair, build, size, head, hand, fine, woman, thin or woman
        w, sh = build, (.150 if woman else .165) * build
        s.bone('hips', None, (0, .9, 0), (0, .99, 0), .12 * w); s.bone('spine', 'hips', (0, 1., 0), (0, 1.11, 0), .115 * w); s.bone('chest', 'spine', (0, 1.15, 0), (0, 1.29, 0), .12 * w)
        s.bone('neck', 'chest', (0, 1.345, .012), (0, 1.4, .01), .048); s.bone('head', 'neck', (0, 1.425, .005), (0, 1.55, 0), .085); s.bone('mouth', 'head', (0, 1.4535, -.0865))
        for d, q in (('l', -1), ('r', 1)):
            for n in ('eye_', 'lid_'): s.bone(n + d, 'head', P(q, .0365, 1.5135, -.0545))
            s.bone('brow_' + d, 'head', P(q, .034, 1.5535, -.077))
            s.bone('arm_' + d, 'chest', P(q, sh, 1.283, .004), P(q, sh + .1, 1.09, .012), .045); s.bone('fore_' + d, 'arm_' + d, P(q, sh + .12, 1.062, .018), P(q, sh + .2, .9, -.003), .036); s.bone('paw_' + d, 'fore_' + d, P(q, sh + .22, .857, -.01), P(q, sh + .255, .775, -.02), .03)
            s.bone('thigh_' + d, 'hips', P(q, .086, .875, 0), P(q, .094, .53, -.008), .075 * w); s.bone('shin_' + d, 'thigh_' + d, P(q, .095, .48, -.01), P(q, .099, .13, .015), .05); s.bone('foot_' + d, 'shin_' + d, P(q, .1, .078, .018), P(q, .104, .035, -.08), .045)
        s.sh = sh; s.hairline = .073; s.parting = 0. if woman else .034; T = lambda n: max(40, int(n * fine))
        # ---- the face
        skull = blend(.03, ball((0, 1.553, .006), (.077, .086, .092)), ball((0, 1.488, -.022), (.067 * jaw, .068, .066)), ball((0, 1.433, -.05), (.027 * jaw, .018, .024)), *[ball(P(q, .043, 1.479, -.047), .0315) for q in (-1, 1)])      # round, with full cheeks
        skull = blend(.012, skull, cone((0, 1.516, -.08), (0, 1.492, -.091 - .008 * (nose - 1)), .006, .0085 * nose))
        skull = cut(skull, *[ball(P(q, .0365, 1.5135, -.064), (.0275, .0265, .021)) for q in (-1, 1)], k=.006)
        skull = blend(.005, skull, ball((0, 1.488, -.0965 - .008 * (nose - 1)), (.0118 * nose, .0098 * nose, .0102 * nose)))      # a button of a nose
        up = 9. * smile
        skull = blend(.006, skull, *[cone(P(q, 0, 1.4588, -.0835), P(q, .019, 1.456 + up * .0005, -.0735), .0062, .003) for q in (-1, 1)], *[cone(P(q, 0, 1.448, -.0815), P(q, .016, 1.4505 + up * .0005, -.0735), .0072, .003) for q in (-1, 1)])
        skull = blend(.004, skull, *[cut(ball(P(q, .079, 1.507, .012), (.0085, .027, .0175), (8, q * 18, q * 8)), ball(P(q, .091, 1.51, .004), (.008, .017, .010)), k=.004) for q in (-1, 1)])
        neck = cone((0, 1.31, .014), (0, 1.45, .008), .05 if not s.thin else .043, .045 if not s.thin else .038)
        s.face = blend(.02, skull, neck); line = lambda x: 1.4532 + up * x * x
        def lip(p):
            x, y = np.abs(p[:, 0]), p[:, 1]; return np.maximum(np.maximum(y - np.interp(x, [0, .006, .017, .0265], [1.4618, 1.4628, 1.4583 + up * .0002, 1.4535 + up * .00062]), np.interp(x, [0, .015, .0265], [1.4437, 1.4462 + up * .0001, 1.4530 + up * .00062]) - y), np.maximum(p[:, 2] + .055, x - .0265))
        rosy = lin(skin) * .55 + lin('#e8604f') * .45; blush = lambda p: lin(skin) + (rosy - lin(skin)) * np.exp(-((np.abs(p[:, 0]) - .05) ** 2 + (p[:, 1] - 1.481) ** 2) / .0135 ** 2)[:, None] * (p[:, 2:] < -.03)
        s.add(s.face, blush, T(1250), SKIN, only=('head', 'neck', 'chest'), soft=.02, cell=.0036, dark=.35)
        s.add(both(lip, grow(s.face, .0005), k=.0006), lips, T(170), SKIN, 'head', cell=.0012, shadow=False)
        s.add(both(lambda p: np.maximum(np.maximum(np.abs(p[:, 1] - line(p[:, 0])) - .0011, np.abs(p[:, 0]) - .0275), p[:, 2] + .055), grow(s.face, .0009), k=.0003), '#3a1713', T(150), SKIN, 'head', cell=.0011, shadow=False)
        s.add(both(ball((0, 1.4535, -.0865), (.0125, .0085, .012)), grow(s.face, .0014), k=.001), '#2a0d0c', T(90), SKIN, 'mouth', cell=.0016, shadow=False)
        for d, q in (('l', -1), ('r', 1)):
            n = 14 if fine > .7 else 10
            s.eye('eye_' + d, .0258, eye, segs=n, rings=8 if fine > .7 else 5, big=.84); s.lid('lid_' + d, .0271, np.array(lin(skin)) * .95, '#1a0f0c', low=-34, segs=n, rings=7 if fine > .7 else 5, dark=.4)
            arch = lambda p, q=q: np.maximum(np.maximum(np.abs(p[:, 1] - np.interp(p[:, 0] * q, [.014, .034, .056], [1.5525, 1.5595, 1.553])) - np.interp(p[:, 0] * q, [.014, .034, .056], [brow * .75, brow * .8, brow * .3]), np.abs(p[:, 0] * q - .035) - .019), p[:, 2] + .03)
            s.add(both(arch, grow(s.face, .0022), k=.0014), hair, T(110), HAIR, 'brow_' + d, cell=.0016, shadow=False)
            for a in (14, 32, 50) if woman or smile > 1.8 else ():                                  # lashes, at the outer corner of the lid
                e = s.at('lid_' + d); x, z = np.radians(a), np.radians(-30); L = A(q * np.cos(x), np.sin(z) * np.sin(x), -np.sin(x) * np.cos(z)); s.spike(e + L * .0268, e + L * .0285 + A(q * .0075, .001 - .006 * a / 50, -.0035), .0011, '#1a0f0c', 'lid_' + d)
            s.hand(d, q)

    def hand(s, d, q):
        W = s.at('paw_' + d); g = lambda x, y, z: W + A(q * x, y, z)
        f = blend(.012, cone(g(-.004, .008, .001), g(.004, -.014, 0), .0135, .019, (.85, 1, 1.05)), ball(g(.017, -.042, -.001), (.0135, .034, .029), (0, 0, q * 25)))
        f = blend(.005, f, *[cone(g(.027, -.062, -.021 + .0142 * i), g(.036 - .003 * abs(i - 1.3), -.112 + .007 * abs(i - 1.2), -.024 + .0148 * i), .0083, .0066) for i in range(4)], path([g(.004, -.03, -.02), g(.006, -.054, -.041), g(.011, -.08, -.048)], [.0105, .0095, .0072]))
        s.add(f, s.skin, max(110, int(330 * s.fine)), SKIN, 'paw_' + d, cell=.0042)

    # ---- clothes
    def trunk(s, r=0.):
        w = s.w; k = .92 if s.woman else 1.
        f = blend(.06, cone((-.075 * w, 1.235, .004), (.075 * w, 1.235, .004), .082 * k, None, (1, 1, .92)), cone((0, 1.2, 0), (0, 1.02, 0), .112 * w * k, .1 * w * k, (1.16, 1, .86)), cone((0, 1.02, 0), (0, .9, .004), .1 * w * k, .118 * w, (1.14, 1, .92)))
        f = blend(.05, f, *[cone((0, 1.296, .006), (q * s.sh, 1.256, .006), .046 * w) for q in (-1, 1)], cone((0, 1.28, .01), (0, 1.335, .012), .062, .052))
        if s.woman: f = blend(.045, f, *[ball(P(q, .05, 1.178, -.075), (.05, .05, .042)) for q in (-1, 1)])
        return grow(f, r)
    def on(s, x, y, out=0.):
        """The place on the front of the clothes here."""
        z = np.linspace(-.3, 0, 301); return x, y, float(z[np.argmax(s.body(np.column_stack([np.full(301, x), np.full(301, y), z]).astype(np.float32)) < 0)]) - out
    def sleeve(s, q, r=.05, end=.94, cuff=.036):
        S, E, W = A(q * (s.sh - .008), 1.262, .004), A(q * (s.sh + .12), 1.062, .018), A(q * (s.sh + .22), .857, -.01)
        t = np.clip((1.283 - end) / .426, 0, 1); far = S + (E - S) * min(t * 1.95, 1) if t < .513 else E + (W - E) * ((t - .513) / .487)
        return blend(.02, cone(S, E if t >= .513 else far, (r - .004) * s.w, (r - .007) * s.w), *([cone(E, far, (r - .007) * s.w, cuff)] if t > .513 else []))
    def shirt(s, color, tris=1100, kind=CLOTH, hem=.86, r=0., cuff=.036, end=.89, **o):
        """Trunk and sleeves in one."""
        s.body = blend(.035, s.trunk(r), s.sleeve(-1, .05 + r, end, cuff), s.sleeve(1, .05 + r, end, cuff)); neck = cone((0, 1.3, .0), (0, 1.5, .006), .049 if not s.thin else .055)
        s.add(cut(both(s.body, above(hem), k=.01), neck, k=.012), color, int(tris * s.fine), kind, cell=.0095, folds=lambda p: .0022 * np.sin(p[:, 1] * 70 + p[:, 0] * 40) * (np.abs(p[:, 0]) > s.sh * .9), **o)
    def forearm(s, y=1.02):
        for d, q in (('l', -1), ('r', 1)): s.add(cone(P(q, s.sh + .135, y, .012), P(q, s.sh + .226, .846, -.011), .036 * min(s.w, 1.1), .0152 * s.bighand), s.skin, int(110 * s.fine), SKIN, 'fore_' + d, cell=.008)
    def collar(s, color, high=.03, r=.054):
        s.add(both(cone((0, 1.325, .010), (0, 1.325 + high, .006), r + .008, r + .003), below(1.334 + high), k=.008), color, int(260 * s.fine), CLOTH, only=('neck', 'chest'), cell=.0045)
    def flare(s, color, top, hem, r0, r1, kind=CLOTH, tris=700, pleats=11, deep=.012, squash=.86, move=('hips', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r'), **o):
        """A skirt, or the long tail of a daura."""
        f = lathe((0, 0, .002), [(hem, r1), (hem + (top - hem) * .5, r0 + (r1 - r0) * .62), (hem + (top - hem) * .82, r0 + (r1 - r0) * .25), (top, r0)], squash)
        folds = lambda p: deep * np.clip((top - p[:, 1]) / (top - hem), 0, 1) * np.sin(np.arctan2(p[:, 0], p[:, 2]) * pleats + 1.3 * np.sin(p[:, 1] * 5))
        s.add(f, color, int(tris * s.fine), kind, cell=.011, soft=.045, only=move, folds=folds, **o)
    def trousers(s, color, wide=.082, cuff=.05, end=.1, tris=700, top=2., **o):
        legs = [blend(.03, cone(P(q, .084, .89, .0), P(q, .095, .49, -.006), .098 * s.w, wide * .9), cone(P(q, .095, .49, -.006), P(q, .1, end + .02, .014), wide * .86, cuff)) for q in (-1, 1)]
        s.add(both(blend(.03, cone((0, .93, .004), (0, .88, .004), .112 * s.w, .118 * s.w, (1.16, 1, .95)), *legs), lambda p: np.maximum(end - p[:, 1], p[:, 1] - top), k=.008), color, int(tris * s.fine), CLOTH, cell=.0105, soft=.03, folds=lambda p: .003 * np.sin(p[:, 1] * 55 + 20 * p[:, 0]) * (p[:, 1] < .8), **o)
    def legs(s, color, top=.42):
        for d, q in (('l', -1), ('r', 1)): s.add(blend(.02, cone(P(q, .0995, .15, .013), P(q, .0955, .44, -.004), .033, .044), cone(P(q, .0955, .44, -.004), P(q, .09, .62, 0), .043, .055)), s.skin, int(260 * s.fine), SKIN, cell=.009, only=('thigh_' + d, 'shin_' + d), edge=lambda p: top - p[:, 1], color2=color)
    def feet(s, color=None, sole='#d8cfc0', sock=None):
        """Bare feet in slippers, or shoes."""
        for d, q in (('l', -1), ('r', 1)):
            foot = blend(.022, cone(P(q, .1, .082, .018), P(q, .1, .05, .03), .036, .037), ball(P(q, .1, .036, .034), (.034, .036, .04)), cone(P(q, .102, .042, .0), P(q, .108, .028, -.092), .036, .026, (1.12, .9, 1)), ball(P(q, .108, .026, -.115), (.042, .022, .036)))
            foot = both(foot, above(.008), k=.006)
            if color: s.add(grow(foot, .006), color, int(300 * s.fine), CLOTH, 'foot_' + d, cell=.0065, edge=lambda p: .022 - p[:, 1], color2=sole)
            else:
                s.add(foot, s.skin, int(300 * s.fine), SKIN, 'foot_' + d, cell=.0065)
                s.add(both(grow(foot, .012), below(.018), k=.004), sole, int(110 * s.fine), LEATHER, 'foot_' + d, cell=.007)
                s.add(cone(P(q, .068, .02, -.062), P(q, .148, .02, -.062), .037, None, (1, 1, .42)), '#2c4a7a', int(90 * s.fine), LEATHER, 'foot_' + d, cell=.007)
            s.add(cone(P(q, .1, .075, .017), P(q, .099, .17, .014), .032, .031), sock or s.skin, int(100 * s.fine), CLOTH if sock else SKIN, 'shin_' + d, cell=.009)
    def patuka(s, color, y0=.965, y1=1.075, r=.022, kind=CLOTH, **o):
        s.add(both(both(s.trunk(r + .004), above(y0), k=.012), below(y1), k=.012), color, int(420 * s.fine), kind, only=('hips', 'spine', 'chest'), soft=.03, cell=.009, folds=lambda p: .0035 * np.sin(p[:, 1] * 170 + 2.2 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 2)), **o)
    def vest(s, color, hem=.93, open=.03, r=.02, tris=700, kind=CLOTH, deep=1.2, **o):
        """A waistcoat: open in front, holes for the arms."""
        v = lambda p: np.maximum(np.abs(p[:, 0]) - (open + .32 * np.maximum(p[:, 1] - deep, 0)), p[:, 2] + .01) if open >= 0 else np.maximum(np.abs(p[:, 0]) - .5 * np.maximum(p[:, 1] - deep, 0), p[:, 2] + .01)
        s.add(cut(both(both(s.trunk(r), above(hem), k=.006), below(1.345), k=.01), v, cone((0, 1.3, .0), (0, 1.5, .004), .066), *[cone(P(q, s.sh + .005, 1.262, .004), P(q, s.sh + .2, 1.21, .004), .07 * s.w, .09) for q in (-1, 1)], k=.007), color, int(tris * s.fine), kind, cell=.0088, only=('hips', 'spine', 'chest'), soft=.03, **o)
    def cap(s, *more, side=.0, **o):
        """Hair close to the head, off the face."""
        top = grow(ball((0, 1.553, .008), (.077, .086, .092)), .013); part = path([(s.parting, 1.553 + .101 * np.sin(a), .008 - .107 * np.cos(a)) for a in np.radians([20, 45, 70, 95, 120])], [.0055] * 5); face = lambda p: np.maximum(np.hypot(p[:, 0] * .98, (p[:, 1] - 1.498 - side) * .86) - s.hairline - (.013 * np.exp(-((p[:, 0] - s.parting) / .022) ** 2) if s.woman else 0), p[:, 2] + .014)
        s.add(blend(.012, cut(both(blend(.02, top, ball((0, 1.5, .045), (.069, .06, .058))), above(1.452), k=.01), face, part, k=.009), *more), s.hair, int(700 * s.fine), HAIR, 'head', cell=.0055, folds=lambda p: .0016 * np.sin(np.arctan2(p[:, 0], p[:, 1] - 1.52) * 26 + 40 * p[:, 2]), **o)
    def done(s):
        s.big('head', s.bighead * 1.1, (0, -.043, .0))      # a big head on a small body
        for d in 'lr': s.big('paw_' + d, s.bighand); s.big('foot_' + d, 1.12)
        if s.size != 1:
            for p in s.parts: p['v'] = p['v'] * np.float32(s.size)
            s.bones = [(n, q, a * s.size) for n, q, a in s.bones]
        s.save(.08)

def hajurba():
    b = Folk('hajurba', '#a9744f', '#d9d4c8', build=.95, brow=.0072, smile=.6, jaw=.96, nose=1.12)
    cream = '#dccfb2'
    b.shirt(cream); b.collar(cream, .034); b.flare(cream, .955, .6, .135, .2, pleats=9, deep=.009, tris=520); b.trousers(cream, .078, .038, .1); b.feet('#4a4038', '#c9bfae')
    b.vest('#3d3a3c', open=.034, edge=lambda p: np.where(p[:, 2] < 0, .004 - np.abs(np.abs(p[:, 0]) - .085) - 9 * np.maximum(np.abs(p[:, 1] - 1.03) - .003, 0) * 0 + np.where(np.abs(p[:, 1] - 1.03) < .004, .03, -.1), -1), color2='#232123')
    b.hairline = .082; b.cap(); b.add(topi((0, 1.566, .008), .0925, .11, lean=7), '#b09a80', 460, DHAKA, 'head', cell=.005)
    tash = blend(.004, *[path([P(q, .002, 1.4725, -.0975), P(q, .017, 1.4685, -.0915), P(q, .034, 1.4555, -.0735)], [.0062, .0068, .003]) for q in (-1, 1)])
    b.add(tash, '#e4dfd4', 260, HAIR, 'head', cell=.0028, shadow=False)
    b.bone('p_board', None, (0, 0, -.62))                                                       # bagh-chal: four tigers, twenty goats
    b.add(box((0, .012, -.62), (.13, .012, .13), .004), '#7a4a26', 60, CLOTH, 'p_board', cell=.008, shadow=False)
    for x in range(-2, 3):
        for a, c in (((x * .055, .0245, -.73), (x * .055, .0245, -.51)), ((-.11, .0245, -.62 + x * .055), (.11, .0245, -.62 + x * .055))): b.spike(a, c, .0018, '#e0c890', 'p_board')
    for i, (x, z) in enumerate(((-2, -2), (2, -2), (-2, 2), (1, 1), (0, 0), (-1, 0), (0, 1), (1, -1), (2, 0), (-1, -2))): b.add(cone((x * .055, .028, -.62 + z * .055), (x * .055, .05 if i < 4 else .036, -.62 + z * .055), .0095, .005), '#d9a441' if i < 4 else '#e8e0d0', 26, BRASS if i < 4 else SKIN, 'p_board', cell=.006, shadow=False)
    sack(b); b.done()

def maya():
    b = Folk('maya', '#b67e56', '#1d1512', build=.96, woman=True, smile=1.7, brow=.0046, jaw=.93, nose=.92, lips='#a04a40')
    b.shirt('#a3243b', hem=.93, end=.955, cuff=.047); b.forearm(); b.flare('#2a5a86', 1.03, .115, .125, .24, PRINT, 1000, pleats=12, deep=.016, color2='#e8b79a'); b.patuka('#c9992e', .975, 1.085); b.feet(None, '#4a2f22')
    b.cap(cone((0, 1.545, .085), (0, 1.535, .118), .034, .03), ball((0, 1.538, .125), (.043, .04, .034)), side=-.004)
    b.add(cut(ball((0, 1.538, .108), (.047, .045, .012)), ball((0, 1.538, .125), .036), k=.004), '#c22a35', 120, CLOTH, 'head', cell=.005, shadow=False)
    b.add(path([b.on(x, 1.335 - .125 * np.cos(x * 21), .004) for x in np.linspace(-.066, .066, 9)], [.0085] * 9), '#23894e', 220, SKIN, 'chest', cell=.005, shadow=False)          # pote, green glass beads
    b.add(cone(b.on(0, 1.222, .008), b.on(0, 1.188, .008), .0105), '#eab545', 60, BRASS, 'chest', cell=.005, shadow=False)
    for q in (-1, 1): b.add(ball(P(q, .0835, 1.482, .006), (.0055, .0085, .0055)), '#e8b545', 50, BRASS, 'head', cell=.003, shadow=False)
    b.add(ball((-.0165, 1.489, -.0985), .0028), '#e8b545', 24, BRASS, 'head', cell=.0014, shadow=False); broom(b); sack(b)
    tool(b, 'p_kettle', 'paw_r', lambda c: blend(.006, lathe(c + A(0, -.19, -.01), [(0, .06), (.02, .073), (.07, .07), (.1, .05), (.112, .02)]), path([c + A(0, -.14, -.07), c + A(0, -.11, -.115), c + A(0, -.07, -.14)], [.016, .012, .009]), path([c + A(0, -.1, .05), c + A(0, -.02, .05), c + A(0, .004, .0), c + A(0, -.02, -.05), c + A(0, -.1, -.065)], [.0075] * 5)), '#c2c6ca', 420, BRASS, .0055)
    tool(b, 'p_glass', 'paw_l', lambda c: cone(c + A(0, -.02, 0), c + A(0, .045, 0), .02, .027), '#c4702a', 90, LEATHER, .006)
    b.done()

def checked_cloth(b, color, color2, y0=1.322, r=.078):
    """A gamchha, the cotton cloth everybody has round the neck."""
    ring = blend(.02, *[cone((np.sin(t) * r, y0 + .022 * np.cos(t + np.pi), .012 - np.cos(t) * r * 1.1), (np.sin(t + .63) * r, y0 + .022 * np.cos(t + .63 + np.pi), .012 - np.cos(t + .63) * r * 1.1), .025) for t in np.arange(10) * .6283])
    end = both(both(b.trunk(.045), lambda p: np.maximum(np.abs(p[:, 0] - .06) - .03, p[:, 2] + .02), k=.008), lambda p: np.abs(p[:, 1] - 1.19) - .13, k=.008)
    b.add(blend(.015, ring, end), color, int(520 * b.fine), CHECK, 'chest', cell=.0085, color2=color2)

GRIP = (84, 0, -47)
def tool(b, name, hand, shape, color, tris, kind=CLOTH, cell=.007, grip=GRIP, **o):
    """Something held. shape(middle of the fist) is drawn as it looks in use, when the hand is turned by `grip` (see POSES in person.gd)."""
    q = -1 if hand == 'paw_l' else 1; c = b.at(hand) + A(q * .012, -.05, -.012)
    if name not in [n for n, _, _ in b.bones]: b.bone(name, hand, c)
    M = turn(grip[0], q * grip[1], q * grip[2]).astype(np.float32); f = shape(c)
    b.add(lambda p: f((p - c) @ M.T + c), color, tris, kind, name, cell=cell, shadow=False, **o)

def bir():
    b = Folk('bir', '#96613f', '#1b1614', build=1.24, size=1.07, head=1.3, hand=1.6, jaw=1.16, brow=.0068, smile=.3, nose=1.15, lips='#7c4433')
    b.shirt('#5f7f8c', hem=.86, end=1.09, cuff=.055); b.forearm(1.045); b.trousers('#39404f', .086, .06, .11); b.feet(None, '#3a2a20')
    b.cap(side=.012); b.add(blend(.005, *[path([P(q, .003, 1.4735, -.0985), P(q, .021, 1.4695, -.0905), P(q, .036, 1.449, -.0725)], [.0078, .0085, .0035]) for q in (-1, 1)]), '#1b1614', 260, HAIR, 'head', cell=.003, shadow=False)
    front = blend(.05, b.trunk(.02), lathe((0, 0, 0), [(.5, .19), (.75, .172), (.95, .16)], .86)); bib = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - np.interp(p[:, 1], [.95, 1.08, 1.24], [.165, .13, .085]), p[:, 2] + .045), np.maximum(.62 - p[:, 1], p[:, 1] - 1.24))
    b.add(both(front, bib, k=.008), '#7b4a2a', 520, LEATHER, only=('hips', 'spine', 'chest', 'thigh_l', 'thigh_r'), soft=.05, cell=.009, edge=lambda p: np.maximum(.0035 - np.abs(np.abs(p[:, 0]) - np.interp(p[:, 1], [.95, 1.08, 1.24], [.15, .115, .07])), -1), color2='#4f2d18')
    b.add(both(grow(blend(.02, b.trunk(.008), both(front, bib)), .008), lambda p: np.abs(p[:, 1] - .985) - .014, k=.004), '#4f2d18', 260, LEATHER, only=('hips', 'spine'), cell=.009)
    checked_cloth(b, '#b8402f', '#f0dcb8')
    tool(b, 'p_hammer', 'paw_r', lambda c: cone(c + A(0, .01, .1), c + A(0, .0, -.27), .0135, .0125), '#a5774a', 60); tool(b, 'p_hammer', 'paw_r', lambda c: box(c + A(0, 0, -.28), (.032, .068, .032), .01), '#5b6472', 80, BRASS)
    tool(b, 'p_tongs', 'paw_l', lambda c: blend(.008, cone(c + A(-.015, 0, .1), c + A(.09, .1, -.3), .008), cone(c + A(.015, 0, .1), c + A(.07, .1, -.3), .008)), '#5b6472', 110, BRASS); tool(b, 'p_tongs', 'paw_l', lambda c: box(c + A(.085, .115, -.36), (.018, .011, .07), .005), '#ff7a2a', 50, GLOW)
    sack(b); b.done()

def pupil(name, girl, skin, size, build=.94, shirt='#8fc3e0', dark='#22335c', **o):
    """School clothes: light blue shirt, navy jersey, tie."""
    b = Folk(name, skin, '#16110f', build=build, size=size, thin=True, smile=1.9, jaw=.95, nose=.8, brow=.0044, **o)
    b.shirt(shirt, hem=.965, end=.93, cuff=.042); b.forearm(1.); b.collar('#a9d3ea', .022, .056); b.vest(dark, hem=.965, open=-1, deep=1.19, r=.022, kind=CLOTH)
    b.add(blend(.004, box((0, 1.292, -.088), (.012, .012, .008), .004), box((0, 1.225, -.112), (.014, .062, .006), .004, (6, 0, 0))), '#b8303a', 100, CLOTH, 'chest', cell=.005, shadow=False)
    if girl: b.flare(dark, .99, .5, .13, .245, tris=620, pleats=12, deep=.013, move=('hips', 'thigh_l', 'thigh_r')); b.legs('#f2ede2', .3)
    else: b.trousers(dark, .082, .055, .1)
    b.feet('#2b2528', '#4a4246', sock='#f2ede2' if girl else None)
    return b

def asha():
    b = pupil('asha', True, '#b57d55', .77, head=1.62, eye='#2e180c')
    b.cap(side=-.002)
    for q in (-1, 1):                                                                  # two plaits, folded up and tied, as for school
        plait = blend(.006, *[ball(P(q, .083 + .02 * np.sin(t), 1.49 - .03 * i, .035 - .006 * i), (.0165 - .001 * i, .019, .0165 - .001 * i)) for i, t in enumerate((0, .5, .9, 1.1, 1.1))], *[ball(P(q, .104, 1.375 + .028 * i, .028 + .003 * i), (.013, .018, .013)) for i in range(4)])
        b.add(plait, b.hair, 330, HAIR, 'head', cell=.0045)
        bow = blend(.004, ball(P(q, .1, 1.487, .052), .011), *[ball(P(q, .1 + .004 * abs(e), 1.489 + .012 * (e > 0) - .006, .05 + e * .03), (.0085, .019, .026), (e * 25, 0, 0)) for e in (-1, 1)])
        b.add(bow, '#e0322f', 200, CLOTH, 'head', cell=.0038)
    tool(b, 'p_stick', 'paw_r', lambda c: cone(c + A(0, .12, .03), c + A(0, -.3, -.05), .01, .007), '#8a6238', 40, grip=(34, 50, -6))
    sack(b); b.done()

# ---- the quiet villagers: the same body, other clothes, half the triangles
def doko(b):
    """The carrying basket: it hangs from a band over the head."""
    b.bone('p_doko', 'chest', (0, 1.15, .2)); c = A(0, .83, .235)
    b.add(cut(lathe(c, [(0, .11), (.1, .135), (.3, .185), (.44, .215), (.455, .222)]), lathe(c + A(0, .03, 0), [(0, .1), (.27, .172), (.5, .215)]), k=.006), '#d0a45c', 420, WICKER, 'p_doko', cell=.013, shadow=False)
    b.add(blend(.05, *[ball(c + A(.085 * np.sin(i * 2.4), .43 + .02 * (i % 2), .085 * np.cos(i * 2.4)), (.085, .06, .085)) for i in range(5)]), '#5f9a3c', 220, CLOTH, 'p_doko', cell=.016, shadow=False)
    b.add(path([(-.2, 1.2, .15), (-.13, 1.42, .06), (-.09, 1.655, -.025), (0, 1.712, -.045), (.09, 1.655, -.025), (.13, 1.42, .06), (.2, 1.2, .15)], [.012, .012, .018, .02, .018, .012, .012], (1, .55, 1), k=.02), '#b98a4a', 170, WICKER, 'p_doko', cell=.009, shadow=False)
def pot(b):
    b.bone('p_pot', 'chest', (-.2, 1.04, -.02)); c = A(-.265, .93, -.03)
    b.add(blend(.008, lathe(c, [(0, .05), (.03, .1), (.09, .125), (.15, .11), (.19, .065), (.21, .05), (.235, .052), (.25, .068)])), '#dda63f', 320, BRASS, 'p_pot', cell=.01, edge=lambda p: .004 - np.abs(p[:, 1] - 1.025), color2='#7a4c1a', shadow=False)
def head_shawl(b, color, color2=None, kind=CLOTH):
    """A light shawl over hair and shoulders."""
    hood = both(grow(blend(.03, ball((0, 1.553, .006), (.077, .086, .092)), ball((0, 1.5, .05), (.07, .07, .06))), .02), lambda p: 1.42 - p[:, 1]); face = lambda p: np.maximum(np.hypot(p[:, 0] * .94, (p[:, 1] - 1.49) * .82) - .083, p[:, 2] + .02)
    b.add(cut(hood, face, k=.008), color, int(700 * b.fine), kind, 'head', cell=.0085, color2=color2 or color)
    cape = both(grow(blend(.05, b.trunk(.018), b.sleeve(-1, .06, 1.13, .066), b.sleeve(1, .06, 1.13, .066)), .004), lambda p: 1.1 - .22 * np.clip(-p[:, 2], 0, .2) + .25 * np.abs(p[:, 0]) - p[:, 1], k=.012)
    b.add(cut(cape, cone((0, 1.33, -.02), (0, 1.6, -.02), .05), k=.01), color, int(900 * b.fine), kind, cell=.012, soft=.04, folds=lambda p: .004 * np.sin(p[:, 0] * 45 + p[:, 1] * 25), color2=color2 or color)
def beads(b):
    tool(b, 'p_beads', 'paw_r', lambda c: path([c + A(.045 * np.sin(t), -.085 - .085 * np.cos(t), -.01) for t in np.linspace(0, 2 * np.pi, 13)], [.0075] * 13), '#7a3b22', 150, LEATHER, .0055)
    b.bone('p_mudha', None, (0, 0, .06)); b.add(lathe((0, 0, .06), [(0, .2), (.05, .2), (.2, .145), (.36, .2), (.42, .2), (.43, .1)]), '#d8b070', 160, WICKER, 'p_mudha', cell=.014, shadow=False)          # a mudha, the bamboo stool
def broom(b): tool(b, 'p_broom', 'paw_r', lambda c: cone(c + A(0, .1, .02), c + A(0, -.1, -.03), .013, .016), '#b8402f', 50, grip=(34, 20, -20)); tool(b, 'p_broom', 'paw_r', lambda c: cone(c + A(0, -.09, -.03), c + A(0, -.46, -.13), .016, .075, (1, 1, .4)), '#d0ae62', 150, HAIR, .013, grip=(34, 20, -20))
def hoe(b): tool(b, 'p_hoe', 'paw_r', lambda c: cone(c + A(.05, .1, .34), c + A(-.12, -.2, -.6), .0135, .0125), '#a5774a', 60, cell=.009); tool(b, 'p_hoe', 'paw_r', lambda c: box(c + A(-.12, -.29, -.57), (.065, .115, .009), .006, (-24, 0, 0)), '#5b6472', 60, BRASS, .009)
def sack(b):
    """A sack folded into a hood: the hill raincoat."""
    b.bone('p_sack', 'head', (0, 1.56, .02)); f = grow(blend(.05, ball((0, 1.565, .015), (.1, .105, .11)), cone((0, 1.5, .1), (0, 1.3, .15), .1, .13, (1.25, 1, .5))), .02); inside = grow(blend(.05, ball((0, 1.54, -.03), (.1, .1, .11)), cone((0, 1.45, .05), (0, 1.2, .09), .1, .15, (1.25, 1, .5))), .008)
    b.add(both(cut(f, inside, k=.008), above(1.24), k=.01), '#b59a6a', int(420 * max(b.fine, .7)), WICKER, 'p_sack', cell=.012, shadow=False)

def woman(name, skin, hair, cholo, gunyu, patuka, flower, bun=True, **o):
    b = Folk(name, skin, hair, woman=True, smile=1.4, brow=.0046, jaw=.95, nose=.92, **({'fine': .5, 'build': .98} | o))
    b.shirt(cholo, hem=.93, end=.92, cuff=.044); b.flare(gunyu, 1.03, .115, .127, .235, PRINT, 900, pleats=11, deep=.015, color2=flower); b.forearm(.99); b.patuka(patuka, .965, 1.085); b.feet(None, '#4a2f22')
    b.cap(*([ball((0, 1.54, .115), (.042, .04, .036))] if bun else [])); return b
def man(name, skin, hair, shirt, pants, vest, cap=True, **o):
    b = Folk(name, skin, hair, **({'fine': .5, 'smile': .9, 'brow': .0058, 'nose': 1.08} | o))
    b.shirt(shirt, hem=.965, end=.9); b.forearm(.97); b.collar(shirt, .022); b.trousers(pants, .08, .05, .1); b.feet('#4a4038', '#c9bfae')
    if vest: b.vest(vest, open=.032)
    if cap: b.hairline = .082
    b.cap()
    if cap: b.add(topi((0, 1.566, .008), .0925, .108, lean=7), cap, 300, DHAKA, 'head', cell=.006)
    return b
def suntali(): b = woman('suntali', '#ad7650', '#4a4442', '#2f7a5c', '#8a2f4a', '#e0a838', '#f0cfa0', build=1.1, head=1.42); checked_cloth(b, '#e8dcc0', '#b8402f'); broom(b); sack(b); b.done()
def farmer(): b = man('farmer', '#935f3e', '#241c18', '#d8a24a', '#5a5f4a', None, '#a07a62', size=1.02); hoe(b); sack(b); b.done()
def carrier(): b = woman('carrier', '#b07a54', '#1a1412', '#c65a2e', '#3c6b4a', '#7a2f5c', '#f2dc9a', size=.98); doko(b); broom(b); b.done()
def waterwoman(): b = woman('waterwoman', '#b88560', '#17110f', '#4a5fa8', '#c04a52', '#e8d9b0', '#f6d8a8', size=.99); pot(b); sack(b); b.done()
def grandmother(): b = woman('grandmother', '#a06c4a', '#cfc9bd', '#6a2f3f', '#4a3f5c', '#a88a5c', '#c9a8b8', bun=False, size=.93, build=1.04); head_shawl(b, '#e6b8a8', '#b8503f', CHECK); beads(b); b.done()
def buyer(): b = man('buyer', '#a87450', '#8a8580', '#b9c6c0', '#4a4a5c', '#7a4a3a', '#8a6a7a', belly=1, build=1.12); b.add(blend(.004, *[path([P(q, .003, 1.4735, -.0975), P(q, .019, 1.4685, -.0905), P(q, .032, 1.458, -.0755)], [.006, .006, .003]) for q in (-1, 1)]), '#8a8580', 120, HAIR, 'head', cell=.0034, shadow=False); sack(b); b.done()
def traveller(): b = man('traveller', '#a56f4b', '#17110f', '#e9e2d2', '#3f5f8c', '#b8432f', None, smile=1.35, nose=1., brow=.0052, build=.96); b.done()      # a young man back from the city
def nima(): b = pupil('nima', False, '#a56f4b', .8, head=1.55, fine=.5); b.cap(side=.006); b.done()
def pema():
    b = pupil('pema', True, '#b98660', .72, head=1.62, fine=.5); b.cap(ball((0, 1.55, .11), (.03, .034, .03)), cone((0, 1.545, .125), (0, 1.43, .14), .024, .012), side=-.002)
    b.add(ball((0, 1.553, .118), (.026, .017, .017)), '#e0322f', 60, CLOTH, 'head', cell=.006); b.done()

def sanu():
    """The smallest one, too young for school."""
    b = Folk('sanu', '#b98660', '#16110f', build=.98, size=.62, head=1.72, hand=1.5, thin=True, smile=1.9, jaw=.95, nose=.78, brow=.0042, fine=.5)
    b.shirt('#e8a23a', hem=.955, end=1.07, cuff=.05); b.forearm(1.04); b.flare('#d9483b', 1.0, .47, .125, .24, PRINT, 620, pleats=10, deep=.014, color2='#f6e0a0', move=('hips', 'thigh_l', 'thigh_r')); b.legs('#b98660', .3); b.feet(None, '#4a2f22')
    b.cap(side=-.002)
    for q in (-1, 1): b.add(cone(P(q, .08, 1.575, .05), P(q, .125, 1.545, .07), .02, .012), b.hair, 90, HAIR, 'head', cell=.006); b.add(ball(P(q, .088, 1.572, .053), (.012, .018, .018)), '#3f9a6a', 50, CLOTH, 'head', cell=.006)
    tool(b, 'p_stick', 'paw_r', lambda c: cone(c + A(0, .12, .03), c + A(0, -.3, -.05), .01, .007), '#8a6238', 40, grip=(34, 50, -6)); b.done()

def beard(b):
    """Short and white, with a moustache."""
    jaw = lambda p: np.maximum(np.maximum(p[:, 1] - np.interp(np.abs(p[:, 0]), [0, .02, .034, .055, .075], [1.4415, 1.445, 1.468, 1.492, 1.512]), p[:, 2] - .008), 1.405 - p[:, 1])
    b.add(both(blend(.012, grow(b.face, .006), ball((0, 1.424, -.062), (.03, .026, .022))), jaw, k=.006), b.hair, 420, HAIR, 'head', cell=.0042, shadow=False)
    b.add(blend(.004, *[path([P(q, .002, 1.4735, -.0985), P(q, .019, 1.469, -.0905), P(q, .035, 1.4555, -.0735)], [.0066, .0072, .0036]) for q in (-1, 1)]), b.hair, 200, HAIR, 'head', cell=.003, shadow=False)

# ---- three neighbours who stand between the main people and the quiet ones
def hari():
    """The potter: thin, a white beard, trousers rolled up, an apron the colour of clay."""
    b = Folk('hari', '#96623f', '#ddd7ca', build=.98, fine=.75, brow=.007, smile=.8, jaw=.98, nose=1.16, lips='#84503c')
    b.shirt('#ddcba4', hem=.9, end=1.06, cuff=.056); b.forearm(1.03); b.collar('#ddcba4', .024); b.trousers('#5f6b62', .1, .066, .3); b.legs('#96623f', 0.); b.feet(None, '#4a3a2c'); b.vest('#2f7a72', open=.036)
    front = blend(.05, b.trunk(.02), lathe((0, 0, 0), [(.5, .19), (.75, .172), (.98, .15)], .86))
    b.add(both(front, lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - .15, p[:, 2] + .045), np.maximum(.64 - p[:, 1], p[:, 1] - .985)), k=.008), '#b9653c', 420, CLOTH, only=('hips', 'spine', 'thigh_l', 'thigh_r'), soft=.03, cell=.009, edge=lambda p: .69 + .02 * np.sin(p[:, 0] * 40) - p[:, 1], color2='#d8b48c')
    b.patuka('#b9653c', .965, .995, r=.026)
    b.hairline = .082; b.cap(); b.add(topi((0, 1.566, .008), .0925, .108, lean=6), '#a8553e', 420, DHAKA, 'head', cell=.005)
    beard(b)
    b.bone('p_clay', None, (0, 0, -.58)); b.add(lathe((0, .2, -.58), [(0, .07), (.05, .115), (.12, .135), (.19, .105), (.235, .07), (.26, .078), (.275, .088)]), '#a9714f', 420, LEATHER, 'p_clay', cell=.008, shadow=False, edge=lambda p: np.where(p[:, 1] > .465, .068 - np.hypot(p[:, 0], p[:, 2] + .58), -1), color2='#3a2015')
    sack(b); b.done()

def dolma():
    """The weaver: a wrapped dress, the striped apron she wove herself, coral and turquoise."""
    b = Folk('dolma', '#b5805a', '#8f8a82', build=1.08, woman=True, size=.98, fine=.75, smile=1., brow=.005, jaw=1.06, nose=.95, lips='#9a4b42')
    b.shirt('#2f9d96', hem=.95, end=.92, cuff=.044); b.forearm(.99); b.vest('#5c2a55', open=-1, deep=1.15, hem=.93, r=.021); b.flare('#5c2a55', 1.03, .1, .13, .225, CLOTH, 900, pleats=7, deep=.012); b.patuka('#d9a03a', .975, 1.075, r=.026)
    skirt = lathe((0, 0, .002), [(.1, .225 + .024), (.565, .13 + .095 * .62 + .026), (.863, .13 + .095 * .25 + .026), (1.03, .152)], .86)
    for i, (c, c2) in enumerate((('#c23b4a', '#f0c26a'), ('#2f7fb0', '#f4e6c8'), ('#c23b4a', '#4aa06a'))):               # three strips of cloth sewn together, each with its own stripes
        b.add(both(skirt, lambda p, i=i: np.maximum(np.maximum(np.abs(p[:, 0] - (i - 1) * .078) - .0375, p[:, 2] + .03), np.maximum(.33 - p[:, 1], p[:, 1] - .985)), k=.004), c, 260, KNIT, cell=.0085, soft=.045, only=('hips', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r'), edge=lambda p, i=i: p[:, 1] * 17 + i * .4, color2=c2, shadow=False)
    b.feet('#7a3b2a', '#d8c8a8'); b.cap(side=-.004)
    ring = [(np.sin(t) * .085, 1.594 - .03 * np.cos(t), .008 + np.cos(t) * .093) for t in np.linspace(0, 2 * np.pi, 41)]           # the plait lies round the head, with a red ribbon in it
    b.add(path(ring, [.0125 - .004 * (i % 2) for i in range(41)], k=.002), b.hair, 700, HAIR, 'head', cell=.0042, edge=lambda p: np.sin(np.arctan2(p[:, 0], p[:, 2] - .01) * 20 + p[:, 1] * 160) - .72, color2='#d8344a')
    b.add(path([b.on(x, 1.335 - .115 * np.cos(x * 21), .004) for x in np.linspace(-.066, .066, 9)], [.0095] * 9), '#d8432f', 220, SKIN, 'chest', cell=.005, shadow=False)
    b.add(blend(.002, *[ball(b.on(x, y, .008), .0125) for x, y in ((-.034, 1.252), (0, 1.222), (.034, 1.252))]), '#2fb0a8', 150, BRASS, 'chest', cell=.004, shadow=False)
    for q in (-1, 1): b.add(ball(P(q, .0835, 1.48, .006), (.006, .012, .006)), '#2fb0a8', 50, BRASS, 'head', cell=.003, shadow=False)
    sack(b); b.done()

def sarita():
    """The teacher: glasses, a mustard cardigan, always a book."""
    b = Folk('sarita', '#a9714c', '#17110f', woman=True, build=.94, size=1.01, fine=.75, smile=1.4, brow=.0046, jaw=.92, nose=.95, eye='#2e180c')
    b.shirt('#d99a2b', hem=.88, end=.89, cuff=.04, r=.004, kind=KNIT, edge=lambda p: np.where((np.abs(p[:, 0]) < .034 - .2 * np.minimum(1.2 - p[:, 1], 0)) & (p[:, 2] < 0), .5, 0.), color2='#1f7f86'); b.forearm(.97); b.flare('#1f7f86', .99, .46, .128, .19, PRINT, 620, pleats=5, deep=.006, color2='#f0d9a8', move=('hips', 'thigh_l', 'thigh_r'))
    b.legs('#efe6d2', 1.); b.feet('#34415f', '#e8e2d4', sock='#efe6d2'); checked_cloth(b, '#d8503f', '#f0b87a')
    b.cap(ball((0, 1.53, .09), (.04, .038, .03)), side=-.004); b.add(blend(.006, *[ball((0, 1.49 - .036 * i, .112 + .008 * np.sin(i * .7)), (.021 - .0012 * i, .023, .019 - .001 * i)) for i in range(7)]), b.hair, 300, HAIR, 'head', cell=.006); b.add(ball((0, 1.24, .108), (.014, .016, .014)), '#d8344a', 50, CLOTH, 'head', cell=.005)
    glass = lambda q: path([P(q, .0375 + .031 * np.sin(t), 1.513 + .0285 * np.cos(t), -.0915 + .012 * abs(np.sin(t)) * (np.sin(t) > 0)) for t in np.linspace(0, 2 * np.pi, 15)], [.0024] * 15, k=.001)
    b.add(blend(.001, glass(-1), glass(1), path([(-.007, 1.518, -.0925), (0, 1.5205, -.0955), (.007, 1.518, -.0925)], [.0022] * 3), *[path([P(q, .068, 1.518, -.079), P(q, .081, 1.52, -.03), P(q, .0815, 1.517, .008)], [.0022] * 3) for q in (-1, 1)]), '#5a3a24', 620, LEATHER, 'head', cell=.0022, shadow=False)
    for i, (c, y) in enumerate((('#8a2f3a', 0), ('#f2ead8', .011))): tool(b, 'p_book', 'paw_l', lambda c_, y=y, i=i: blend(.001, *[box(c_ + A(q * .056, .034 + y, -.035), (.056 - .004 * i, .006, .078 - .005 * i), .002, (-32, 0, q * 9)) for q in (-1, 1)]), c, 110, CLOTH, .006, grip=(0, -79, -110))
    sack(b); b.done()

def ram():
    """The old priest of the temple: thin, all in white cotton, a plain shawl, a small red tika."""
    b = Folk('ram', '#a06a45', '#ece7dc', build=.86, fine=.75, thin=True, brow=.0066, smile=1.2, jaw=.92, nose=1.14, lips='#8c5641'); white = '#f1ece0'
    b.shirt(white, hem=.9, end=.89, cuff=.042); b.forearm(.97); b.collar(white, .024); b.flare(white, 1., .2, .122, .175, pleats=8, deep=.012, tris=700); b.feet(None, '#5a4432')
    b.hairline = .087; b.cap(side=.012); beard(b)
    fold = lambda p: np.abs(p[:, 0] * .8 + p[:, 1] - 1.2 + .035 * np.sign(p[:, 2])) - .052                                   # the shawl: round the shoulders, one end thrown across
    cape = both(grow(blend(.05, b.trunk(.018), b.sleeve(-1, .06, 1.13, .066), b.sleeve(1, .06, 1.13, .066)), .004), lambda p: 1.15 - .1 * np.clip(-p[:, 2], 0, .2) + .2 * np.abs(p[:, 0]) - p[:, 1], k=.012)
    b.add(blend(.012, cut(cape, cone((0, 1.33, -.02), (0, 1.6, -.02), .058), k=.01), both(both(b.trunk(.03), fold, k=.01), lambda p: .95 - p[:, 1], k=.01)), '#c99a5b', 760, CLOTH, cell=.0105, soft=.04, only=('chest', 'spine', 'hips', 'arm_l', 'arm_r'), folds=lambda p: .004 * np.sin(p[:, 0] * 45 + p[:, 1] * 30))
    b.add(both(ball((0, 1.566, -.085), (.0048, .0095, .012)), grow(b.face, .0016), k=.001), '#c8281e', 60, SKIN, 'head', cell=.0014, shadow=False)
    beads(b); broom(b); sack(b); b.done()

def gopal():
    """The bus driver: broad, a moustache going grey, a peaked cap, a quilted vest. On his free mornings he fishes."""
    b = Folk('gopal', '#9a6643', '#5b5450', build=1.17, size=1.02, fine=.75, jaw=1.12, nose=1.16, brow=.0068, smile=.7, lips='#7f4a38')
    b.shirt('#c9b48a', hem=.93, end=.9); b.forearm(.97); b.collar('#c9b48a', .026); b.trousers('#4b4f55', .086, .054, .1); b.feet('#3a302a', '#8a7c68')
    b.vest('#2f6b5e', open=.03, r=.032, hem=.915, tris=1500, folds=lambda p: .008 * np.abs(np.sin(p[:, 1] * np.pi / .052)) * np.clip((1.25 - p[:, 1]) / .05, 0, 1) * (np.abs(p[:, 0]) > .045))
    b.hairline = .083; b.cap(); cap = '#39435a'
    b.add(lathe((0, 0, .01), [(1.572, .0925), (1.603, .0945), (1.63, .112), (1.645, .108), (1.655, .06), (1.657, .01)], 1.1), cap, 420, CLOTH, 'head', cell=.0055, edge=lambda p: 1.597 - p[:, 1], color2='#20262f')
    b.add(both(ball((0, 1.571, -.1), (.076, .011, .062), (-14, 0, 0)), lambda p: p[:, 2] + .062, k=.004), '#17191d', 130, LEATHER, 'head', cell=.0045); b.add(ball((0, 1.592, -.0965), (.011, .011, .006)), '#e0b04a', 40, BRASS, 'head', cell=.003, shadow=False)
    b.add(blend(.005, *[path([P(q, .003, 1.4735, -.0985), P(q, .021, 1.469, -.0905), P(q, .037, 1.453, -.0735)], [.0078, .0086, .004]) for q in (-1, 1)]), '#4a4340', 260, HAIR, 'head', cell=.003, shadow=False)
    rod(b); sack(b); b.done()

def rod(b):
    """A bamboo rod, 2.4 m. It lies in both fists in the pose "fish" in person.gd: along `way`, seen from the chest."""
    c = b.at('paw_r') + A(.012, -.05, -.012); b.bone('p_rod', 'paw_r', c); M = turn(*GRIP); way = A(-.05, .402, -.914) / b.bighand; at = lambda metres: c + (way * metres) @ M
    b.spike(at(-.3), at(2.1), .0065 / b.bighand, '#c9a25a', 'p_rod', sides=5)
    for i in range(1, 7): t = -.3 + .3 * i; r = .0078 / b.bighand * (1.8 - t) / 2.1 + .0008; b.spike(at(t), at(t + .035), r, '#8a6a34', 'p_rod', sides=5)      # its knots

# ---- five who live by themselves
def cape(b, color, low=1.13, **o):
    """A shawl round the shoulders, open at the neck."""
    f = both(grow(blend(.05, b.trunk(.018), b.sleeve(-1, .06, 1.13, .066), b.sleeve(1, .06, 1.13, .066)), .004), lambda p: low - .12 * np.clip(-p[:, 2], 0, .2) + .22 * np.abs(p[:, 0]) - p[:, 1], k=.012)
    b.add(cut(f, cone((0, 1.33, -.02), (0, 1.6, -.02), .056), k=.01), color, int(900 * b.fine), cell=.0105, soft=.04, only=('chest', 'spine', 'hips', 'arm_l', 'arm_r'), folds=lambda p: .004 * np.sin(p[:, 0] * 45 + p[:, 1] * 28), **o)
def moustache(b, color, thick=1.):
    b.add(blend(.004, *[path([P(q, .003, 1.4735, -.0985), P(q, .02, 1.4692, -.0905), P(q, .036, 1.4545, -.0735)], [.0066 * thick, .0074 * thick, .0034 * thick]) for q in (-1, 1)]), color, 240, HAIR, 'head', cell=.003, shadow=False)

def rajan():
    """The cyclist: lean, the jersey of a race long ago, a racing cap with the peak turned up."""
    b = Folk('rajan', '#a06a45', '#1a1412', build=.94, size=1.03, fine=.75, jaw=.94, nose=1.12, brow=.0062, smile=.35, lips='#8a5040')
    b.shirt('#c2574c', hem=.885, end=1.11, cuff=.05, kind=CLOTH, edge=lambda p: np.abs(p[:, 0]) - b.sh - .07, color2='#ece2cf')
    b.add(both(grow(blend(.05, b.trunk(.018), b.sleeve(-1, .06, 1.11, .05), b.sleeve(1, .06, 1.11, .05)), .003), lambda p: np.maximum(np.abs(p[:, 1] - 1.165) - .034, np.abs(p[:, 0]) - b.sh - .03), k=.004), '#ece2cf', 260, CLOTH, cell=.009, soft=.04, only=('chest', 'spine', 'arm_l', 'arm_r'), shadow=False)      # the white band round the chest
    b.forearm(1.06); b.collar('#ece2cf', .024); b.trousers('#2d3138', .074, .058, .46); b.legs('#a06a45', 0.); b.feet('#e9e2d2', '#b8463f', sock='#ece2cf')
    b.hairline = .085; b.cap(side=.006); moustache(b, '#1a1412', .62)
    crown = lathe((0, 0, .008), [(1.566, .0935), (1.6, .095), (1.63, .086), (1.652, .058), (1.661, .012)], 1.12)
    b.add(crown, '#ece2cf', 420, CLOTH, 'head', cell=.0055, edge=lambda p: .016 - np.abs(p[:, 0]), color2='#c2574c'); b.add(both(ball((0, 1.592, -.107), (.062, .01, .04), (58, 0, 0)), lambda p: p[:, 2] + .075, k=.004), '#c2574c', 130, CLOTH, 'head', cell=.0045, shadow=False)
    b.add(blend(.008, box((0, 1.0, .125), (.075, .055, .02), .015), box((0, 1.0, .1), (.085, .05, .02), .015)), '#b04c42', 120, CLOTH, 'hips', cell=.009, shadow=False)      # the pocket at the back, with bread in it
    sack(b); b.done()

def kamala():
    """The miller: broad, sleeves up, flour to the elbows and on the scarf."""
    b = Folk('kamala', '#a56f4b', '#6f6762', build=1.2, woman=True, size=1.02, fine=.75, smile=.9, brow=.0056, jaw=1.1, nose=1.04, lips='#8f4a3e'); flour = '#f3ecdc'
    b.shirt('#b0532f', hem=.93, end=1.09, cuff=.058); b.flare('#46583c', 1.03, .13, .135, .235, PRINT, 900, pleats=11, deep=.015, color2='#c9b070'); b.patuka(flour, .965, 1.075, r=.026); b.feet(None, '#4a2f22')
    for d, q in (('l', -1), ('r', 1)): b.add(cone(P(q, b.sh + .125, 1.05, .016), P(q, b.sh + .226, .846, -.011), .042, .0152 * b.bighand), b.skin, 150, SKIN, 'fore_' + d, cell=.008, edge=lambda p: .97 - p[:, 1], color2='#dcc3a6')
    apron = lathe((0, 0, .002), [(.13, .235 + .022), (.565, .135 + .1 * .62 + .024), (.863, .135 + .1 * .25 + .024), (1.03, .158)], .86)
    b.add(both(apron, lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - .15, p[:, 2] + .035), np.maximum(.4 - p[:, 1], p[:, 1] - .985)), k=.006), '#c9b58c', 420, CLOTH, cell=.0095, soft=.045, only=('hips', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r'), edge=lambda p: .43 - p[:, 1], color2='#a8552f', shadow=False)
    hand = lambda x, y, q: blend(.006, ball((x, y, -.2), (.03, .034, .2)), *[cone((x + .012 * i, y + .02, -.2), (x + .02 * i, y + .072 - .006 * abs(i), -.2), .0075, .0065, (1, 1, 25)) for i in (-1.5, -.5, .5, 1.5)], cone((x + q * .02, y - .005, -.2), (x + q * .052, y + .026, -.2), .009, .0075, (1, 1, 25)))
    b.add(both(both(grow(apron, .0022), blend(.001, hand(-.07, .78, 1), hand(.075, .7, -1)), k=.001), lambda p: p[:, 2] + .06, k=.001), flour, 420, CLOTH, cell=.006, soft=.045, only=('hips', 'thigh_l', 'thigh_r', 'shin_l', 'shin_r'), shadow=False)      # where she wipes her hands
    b.cap(ball((0, 1.5, .11), (.045, .042, .036)), side=-.004)
    hood = both(grow(blend(.03, ball((0, 1.553, .008), (.077, .086, .092)), ball((0, 1.505, .05), (.069, .062, .058))), .0195), lambda p: 1.512 - .55 * np.clip(p[:, 2], -.02, .2) - p[:, 1]); front = lambda p: np.maximum(np.hypot(p[:, 0] * .94, (p[:, 1] - 1.49) * .84) - .09, p[:, 2] + .012)
    b.add(blend(.01, cut(hood, front, k=.008), ball((0, 1.452, .11), (.022, .016, .016)), *[cone((0, 1.452, .118), P(q, .045, 1.40, .135), .015, .022, (1, 1, .5)) for q in (-1, 1)]), '#4f7f94', 620, PRINT, 'head', cell=.007, color2=flour)
    for q in (-1, 1): b.add(ball(P(q, .0835, 1.48, .006), (.006, .009, .006)), '#e8b545', 50, BRASS, 'head', cell=.003, shadow=False)
    broom(b); sack(b); b.done()

def anju():
    """The teacher of the stars: very big round glasses, a shawl against the night, a pencil in her hair."""
    b = Folk('anju', '#b27a54', '#17110f', woman=True, build=.9, size=.97, head=1.46, fine=.75, smile=1.3, brow=.005, jaw=.9, nose=.88, eye='#2e180c')
    b.shirt('#33447c', hem=.93, end=.89, cuff=.042); b.forearm(.97); b.flare('#33447c', 1.02, .5, .122, .192, PRINT, 640, pleats=6, deep=.008, color2='#f2dc96', move=('hips', 'thigh_l', 'thigh_r')); b.trousers('#d8d2c4', .066, .036, .1, top=.68); b.feet('#7a4a3a', '#d8c8a8')
    b.cap(ball((.0, 1.603, .078), (.043, .037, .04)), side=-.006); b.add(blend(.004, *[path([(q * .074, 1.545, -.02), (q * .083, 1.5, -.012), (q * .08, 1.455, -.022)], [.0085, .007, .003]) for q in (-1, 1)]), b.hair, 160, HAIR, 'head', cell=.0045, shadow=False)
    b.spike((-.075, 1.632, .088), (.078, 1.585, .072), .0052, '#e0b04a', 'head', sides=5)      # the pencil she looks for every morning
    cape(b, '#8d5a86', edge=lambda p: 1.15 - .12 * np.clip(-p[:, 2], 0, .2) + .22 * np.abs(p[:, 0]) - p[:, 1], color2='#e8c9a0')
    glass = lambda q: path([P(q, .039 + .035 * np.sin(t), 1.513 + .0335 * np.cos(t), -.0945 + .017 * abs(np.sin(t)) * (np.sin(t) > 0)) for t in np.linspace(0, 2 * np.pi, 17)], [.0029] * 17, k=.001)
    b.add(blend(.001, glass(-1), glass(1), path([(-.005, 1.519, -.0955), (0, 1.5215, -.0985), (.005, 1.519, -.0955)], [.0026] * 3), *[path([P(q, .073, 1.519, -.076), P(q, .084, 1.52, -.03), P(q, .083, 1.517, .008)], [.0024] * 3) for q in (-1, 1)]), '#b8412f', 700, LEATHER, 'head', cell=.0024, shadow=False)
    for i, (c, y) in enumerate((('#2f3f6e', 0), ('#f2ead8', .008))): tool(b, 'p_book', 'paw_l', lambda c_, y=y, i=i: box(c_ + A(.0, .03 + y, -.04), (.062 - .004 * i, .006, .085 - .004 * i), .002), c, 90, CLOTH, .006, grip=(0, -79, -110))
    tool(b, 'p_pen', 'paw_r', lambda c: cone(c + A(-.01, -.125, -.03), c + A(.02, .0, .035), .0042, .005), '#e0b04a', 40, cell=.004, grip=(34, 50, -6))
    sack(b); b.done()

def lal():
    """The honey hunter: small, all sinew, a cloth round his head, the old rope over one shoulder."""
    b = Folk('lal', '#8a5a3c', '#e2ddd2', build=.84, size=.91, fine=.75, thin=True, brow=.007, smile=.9, jaw=.95, nose=1.18, lips='#7a4636')
    b.shirt('#cbb68e', hem=.86, end=1.05, cuff=.052); b.forearm(1.03); b.trousers('#6b5a48', .088, .068, .43); b.legs('#8a5a3c', 0.); b.feet(None, '#4a3a2c')
    b.vest('#6e4530', open=.034, hem=.9, r=.022, kind=FUR, tris=620, deep=1.22); b.patuka('#d9a441', .955, 1.0, r=.03)
    b.hairline = .083; b.cap(); beard(b)
    band = blend(.012, *[cone((np.sin(t) * .087, 1.586 + .012 * np.cos(t), .008 - np.cos(t) * .098), (np.sin(t + .55) * .087, 1.586 + .012 * np.cos(t + .55), .008 - np.cos(t + .55) * .098), .0165) for t in np.arange(12) * .5236], *[cone((.03, 1.578, .108), (.03 + q * .03, 1.5, .135), .012, .02, (1, 1, .5)) for q in (-.4, 1)])
    b.add(band, '#b8432f', 420, CLOTH, 'head', cell=.006)
    slant = lambda p, k: np.abs(p[:, 0] * .86 - (p[:, 1] - 1.125) * .51 + .021 * (k - 1)) - .0085
    for k in range(3): b.add(both(both(grow(b.trunk(.045), .004), lambda p, k=k: slant(p, k), k=.006), lambda p: .93 - p[:, 1], k=.006), ('#c9a86a', '#bb9858', '#d2b47a')[k], 280, WICKER, only=('chest', 'spine', 'hips'), cell=.0075, soft=.03, shadow=k == 1)
    tool(b, 'p_rope', 'paw_l', lambda c: blend(.003, *[path([c + A(.075 * np.sin(t), -.1 - .1 * np.cos(t), .016 * k) for t in np.linspace(0, 2 * np.pi, 13)], [.0085] * 13, k=.002) for k in (-1, 0, 1)]), '#d2b47a', 220, WICKER, .0055, grip=(84, 0, -47)); sack(b); b.done()

def tashi():
    """The shepherd of the high pasture: a coat to the knees, one arm out of it, felt boots, a fur cap."""
    b = Folk('tashi', '#a3623f', '#1b1512', build=1.16, size=1.04, fine=.75, jaw=1.1, nose=1.04, brow=.0062, smile=1.1, lips='#87493a')
    b.shirt('#e3d6bb', hem=.97, end=.9, cuff=.045); b.forearm(.97); b.collar('#e3d6bb', .022); b.trousers('#3d4048', .09, .07, .1, top=.68)
    coat = '#6d2f33'; fur = '#e9dcc2'
    b.flare(coat, 1.02, .5, .142, .225, CLOTH, 520, pleats=6, deep=.01, edge=lambda p: .548 - p[:, 1], color2=fur, move=('hips', 'thigh_l', 'thigh_r'))
    body = blend(.03, b.trunk(.034), b.sleeve(-1, .072, .9, .056)); neck = cone((0, 1.27, -.03), (0, 1.56, -.01), .062)
    b.add(cut(both(both(body, above(.94), k=.01), below(1.35), k=.01), neck, cone((.12, 1.31, 0), (.42, 1.12, 0), .1, .13), k=.012), coat, 880, CLOTH, cell=.0095, soft=.03, only=('hips', 'spine', 'chest', 'arm_l', 'fore_l'), edge=lambda p: np.maximum(.022 - np.abs(np.abs(p[:, 0] + .1 * (p[:, 1] - 1.12) + .02) - .0) - .1 * (p[:, 2] > 0), -(p[:, 0] + b.sh + .165)), color2=fur)
    b.patuka('#d99a35', .955, 1.035, r=.044); b.flare(coat, 1.0, .74, .155, .19, CLOTH, 300, pleats=5, deep=.012, move=('hips',))      # the empty sleeve side hangs over the sash
    for d, q in (('l', -1), ('r', 1)):
        boot = both(blend(.02, cone(P(q, .1, .07, .02), P(q, .099, .34, .004), .05, .064), cone(P(q, .102, .05, .01), P(q, .108, .042, -.1), .048, .038, (1.1, .95, 1))), above(.006), k=.006)
        b.add(boot, '#8a5a3a', 330, CLOTH, cell=.0085, only=('shin_' + d, 'foot_' + d), edge=lambda p: np.where(p[:, 1] > .3, .01, -.1) + 0 * p[:, 0], color2=fur)
    b.hairline = .083; b.cap(); moustache(b, '#1b1512', .75); ruff = lambda p: .0045 * np.sin(p[:, 0] * 120) * np.sin(p[:, 1] * 130) * np.sin(p[:, 2] * 125)
    b.add(lathe((0, 0, .008), [(1.585, .09), (1.63, .092), (1.665, .072), (1.68, .02)], 1.1), '#a8402f', 260, CLOTH, 'head', cell=.006, edge=lambda p: 1.0 * (np.abs(p[:, 0]) < .008) - .5, color2='#e0b04a')
    b.add(blend(.02, *[cone((np.sin(t) * .088, 1.592 + .012 * np.cos(t), .01 - np.cos(t) * .1), (np.sin(t + .55) * .088, 1.592 + .012 * np.cos(t + .55), .01 - np.cos(t + .55) * .1), .027) for t in np.arange(12) * .5236], *[cone(P(q, .092, 1.585, .02), P(q, .09, 1.5, .022), .024, .02) for q in (-1, 1)]), '#7d5a3c', 480, FUR, 'head', cell=.0065, folds=ruff)
    b.add(blend(.002, *[ball(b.on(x, y, .006), .0105) for x, y in ((-.035, 1.29), (-.018, 1.265), (.004, 1.255), (.026, 1.268))]), '#2fb0a8', 120, BRASS, 'chest', cell=.004, shadow=False)
    tool(b, 'p_staff', 'paw_r', lambda c: cone(c + A(0, -.77, 0), c + A(0, .33, 0), .0105, .0125), '#8a6238', 60, cell=.009); sack(b); b.done()

# ---- what they work with. It stays where it is when they go home
def planks(b, color, *boxes, kind=CLOTH, edge=None, color2='#000000'):
    """Straight boxes, each from one corner to the other."""
    for lo, hi in boxes:
        lo, hi = A(*lo), A(*hi); v, n, t = [], [], []
        for axis in range(3):
            for side in (0, 1):
                e = np.eye(3, dtype=np.float32); u, w = e[(axis + 1) % 3], e[(axis + 2) % 3]; o = lo * (1 - u - w) + (hi * e[axis] if side else lo * e[axis]) - lo * e[axis] + (lo * u + lo * w); size = hi - lo
                q = [o, o + u * size, o + u * size + w * size, o + w * size]; k = len(v); v += q; n += [e[axis] * (1 if side else -1)] * 4; t += [(k, k + 1, k + 2), (k, k + 2, k + 3)] if side else [(k, k + 2, k + 1), (k, k + 3, k + 2)]
        b.raw(np.array(v), np.array(n), np.array(t), color, kind, 'root', edge=edge, color2=color2); m = (lo + hi) / 2; b.fields.append(box(m, tuple((hi - lo) / 2), .001))
def wheel():
    """The potter's wheel: a heavy stone disc close to the ground, a bowl of water, and this morning's pots."""
    b = Body('wheel', ((-1., -.02, -1.2), (1., .6, .4))); b.bone('root', None, (0, 0, 0)); c = (0, 0, -.58)
    b.add(lathe(c, [(0, .19), (.05, .17), (.12, .12), (.13, .37), (.145, .385), (.185, .385), (.2, .37)]), '#8b8a86', 460, LEATHER, 'root', cell=.014)
    b.add(cut(lathe((.52, 0, -.3), [(0, .09), (.06, .13), (.1, .14)]), lathe((.52, .03, -.3), [(0, .08), (.1, .125)]), k=.004), '#a5532f', 220, LEATHER, 'root', cell=.012); b.add(lathe((.52, .03, -.3), [(0, .09), (.035, .115)]), '#8fa6a8', 60, BRASS, 'root', cell=.012, shadow=False)
    for i, (x, z, k) in enumerate(((-.58, -.12, 1.), (-.72, -.46, .82), (-.5, -.78, .9), (-.86, -.8, .7), (.66, -.72, .85))): b.add(cut(lathe((x, 0, z), [(y * k, r * k) for y, r in ((0, .07), (.05, .115), (.12, .135), (.19, .105), (.235, .07), (.26, .078), (.275, .09))]), ball((x, .3 * k, z), (.062 * k, .1 * k, .062 * k)), k=.004), ('#b5785a', '#a9714f', '#c08a68')[i % 3], 240, LEATHER, 'root', cell=.012)
    b.save(.2)
def loom():
    """A frame loom as in the hills: a bench, two rollers, threads between them, and the cloth growing towards you."""
    b = Body('loom', ((-1., -.02, -1.6), (1., 1.7, .5))); b.bone('root', None, (0, 0, 0)); wood, dark = '#9a683c', '#7a4e2c'
    planks(b, wood, ((-.56, .385, -.08), (.56, .425, .24))); planks(b, dark, *[((x - .03, 0, z - .03), (x + .03, .385, z + .03)) for x in (-.48, .48) for z in (0, .16)])
    planks(b, wood, *[((x - .035, 0, z - .035), (x + .035, 1.5, z + .035)) for x in (-.62, .62) for z in (-.38, -1.3)]); planks(b, dark, *[((x - .028, y, -1.3), (x + .028, y + .06, -.38)) for x in (-.62, .62) for y in (.2, 1.4)], ((-.66, 1.42, -.87), (.66, 1.48, -.81)), ((-.62, .2, -1.33), (.62, .26, -1.27)))
    for z, r, c, k in ((-.4, .048, '#c23b4a', PRINT), (-1.28, .06, '#efe2c4', CLOTH)): b.add(cone((-.42, .8, z), (.42, .8, z), r), c, 90, k, 'root', cell=.016, color2='#f0c26a'); b.add(cone((-.6, .8, z), (.6, .8, z), .022), dark, 60, CLOTH, 'root', cell=.014)
    planks(b, '#c23b4a', ((-.34, .842, -.7), (.34, .848, -.4)), kind=KNIT, edge=lambda p: p[:, 2] * 24, color2='#f0c26a'); planks(b, '#efe2c4', ((-.34, .843, -1.28), (.34, .847, -.7)), kind=KNIT, edge=lambda p: p[:, 0] * 30, color2='#b9a27a')
    for z, c in ((-.86, '#e8d9b8'), (-.95, '#d8c49a')): planks(b, c, ((-.38, .66, z - .004), (.38, 1.05, z + .004)), kind=KNIT, edge=lambda p: p[:, 0] * 34, color2='#8a7450'); planks(b, dark, *[((-.42, y, z - .012), (.42, y + .028, z + .012)) for y in (.64, 1.05)], *[((x - .006, 1.07, z - .006), (x + .006, 1.44, z + .006)) for x in (-.3, .3)])
    planks(b, wood, ((-.42, .76, -.74), (.42, .8, -.71)), ((-.42, .95, -.745), (.42, 1., -.705)), *[((x - .014, .76, -.74), (x + .014, 1.44, -.71)) for x in (-.42, .42)]); planks(b, dark, *[((x - .045, .06, -.95), (x + .045, .085, -.3)) for x in (-.12, .12)])
    for i, (c, x) in enumerate((('#c23b4a', -.44), ('#2f7fb0', -.34), ('#f0c26a', -.24), ('#4aa06a', .42))): b.add(ball((x, .475, .1), .052), c, 60, KNIT, 'root', cell=.014, edge=lambda p: p[:, 1] * 60, color2=c)
    b.save(.2)

def bhupas():
    """Who built the machines. From far away and dressed for it: a winter jacket, a long knitted scarf, jeans, white shoes, and a topi. Always a manga in the pocket."""
    b = Folk('bhupas', '#b07a54', '#14100e', build=1., size=1.03, fine=.85, smile=1.15, brow=.0062, nose=1.02, lips='#94533f')
    b.shirt('#2c4058', hem=.845, r=.014, cuff=.046, edge=lambda p: .0035 - np.abs((p[:, 1] - .9) % .085 - .0425), color2='#1f2f43'); b.collar('#2c4058', .05, .058); b.trousers('#46597a', .08, .055, .1); b.feet('#f0ece2', '#ffffff', sock='#f0ece2')
    scarf = blend(.02, *[cone((np.sin(t) * .08, 1.33 + .02 * np.cos(t + np.pi), .012 - np.cos(t) * .088), (np.sin(t + .63) * .08, 1.33 + .02 * np.cos(t + .63 + np.pi), .012 - np.cos(t + .63) * .088), .03) for t in np.arange(10) * .6283])
    end = both(both(b.trunk(.048), lambda p: np.maximum(np.abs(p[:, 0] - .065) - .036, p[:, 2] + .02), k=.008), lambda p: np.abs(p[:, 1] - 1.12) - .2, k=.008)
    b.add(blend(.012, scarf, end), '#b3262e', 620, KNIT, only=('chest', 'spine', 'neck', 'hips'), soft=.03, cell=.008, edge=lambda p: np.where(p[:, 1] < 1.0, .008 - np.abs((p[:, 1] - .93) % .036 - .018), -1), color2='#f4efe4')
    b.hairline = .08; b.cap(); b.add(topi((0, 1.566, .008), .0925, .11, lean=7), '#a8553e', 460, DHAKA, 'head', cell=.005)
    for i, (c, y) in enumerate((('#d8b23c', 0), ('#f2ead8', .007))): tool(b, 'p_book', 'paw_l', lambda c_, y=y, i=i: box(c_ + A(.0, .03 + y, -.04), (.055 - .003 * i, .006, .08 - .003 * i), .002), c, 90, CLOTH, .006, grip=(0, -79, -110))
    sack(b); hoe(b); b.done()

def topi_small():
    """A topi, made for a person, on the head of a cat: down to the ears, a little to one side."""
    b = Body('topi_small', ((-.1, -.05, -.1), (.1, .12, .1))); b.bone('root', None, (0, 0, 0))
    b.add(topi((0, 0, 0), .05, .062, lean=9), '#a8553e', 420, DHAKA, 'root', cell=.003); b.save(.05)

def plate():
    """Dal bhat on a steel plate: rice, lentils, greens, something red. The middle of the plate is where the hand holds it."""
    b = Body('plate', ((-.2, -.05, -.2), (.2, .12, .2))); b.bone('root', None, (0, 0, 0)); food = dict(kind=LEATHER, shadow=False)
    def lump(x, z, r, h, c, n): b.add(ball((x, .012, z), (r, h, r)), c, n, food['kind'], 'root', cell=.008, shadow=False)
    b.add(cut(lathe((0, 0, 0), [(0, .105), (.008, .125), (.026, .14)]), lathe((0, .009, 0), [(0, .112), (.03, .134)]), k=.003), '#c3cace', 260, BRASS, 'root', cell=.008)
    lump(.03, .02, .062, .042, '#f6f0df', 90); lump(-.055, .045, .036, .02, '#e2a63c', 50); lump(-.05, -.04, .034, .022, '#4f8f3d', 50); lump(.035, -.07, .02, .016, '#c23b2a', 30)
    b.save(.2)
def glass():
    """Tea, milky and hot, in a small glass."""
    b = Body('glass', ((-.08, -.08, -.08), (.08, .1, .08))); b.bone('root', None, (0, 0, 0))
    b.add(lathe((0, 0, 0), [(-.055, .03), (.045, .038)]), '#b9733a', 90, LEATHER, 'root', cell=.006); b.add(lathe((0, 0, 0), [(.043, .039), (.062, .041)]), '#efe9da', 60, LEATHER, 'root', cell=.004, shadow=False)
    b.save(.2)

def seedlings():
    """A bundle of young rice, tied with straw. The fist holds it at the origin."""
    b = Body('seedlings', ((-.2, -.2, -.2), (.2, .4, .2))); b.bone('root', None, (0, 0, 0)); G = np.random.default_rng(5)
    for i in range(26): a, r = i * 2.4, .012 + .0016 * i; x, z = r * np.cos(a), r * np.sin(a); b.spike((x * .7, -.09, z * .7), (x * 3.4 + G.normal(0, .012), G.uniform(.2, .29), z * 3.4 + G.normal(0, .012)), .0048, ('#6fae3a', '#86c04a', '#5c9a34')[i % 3], 'root')
    b.add(cone((0, -.12, 0), (0, -.07, 0), .024, .02), '#d8c89a', 40, HAIR, 'root', cell=.007); b.add(cone((0, .0, 0), (0, .014, 0), .026), '#c9a45a', 40, HAIR, 'root', cell=.007, shadow=False)
    b.save(.2)

def colours():
    """The plate of Holi: four heaps of powder."""
    b = Body('colours', ((-.2, -.05, -.2), (.2, .12, .2))); b.bone('root', None, (0, 0, 0))
    b.add(cut(lathe((0, 0, 0), [(0, .105), (.008, .125), (.026, .14)]), lathe((0, .009, 0), [(0, .112), (.03, .134)]), k=.003), '#c9a13f', 200, BRASS, 'root', cell=.008)
    for i, c in enumerate(('#f0325f', '#ffb81c', '#3fae4c', '#7d46c0')): b.add(cone((.055 * np.cos(i * 1.571), .008, .055 * np.sin(i * 1.571)), (.055 * np.cos(i * 1.571), .036, .055 * np.sin(i * 1.571)), .05, .012), c, 40, HAIR, 'root', cell=.008, shadow=False)
    b.save(.2)

def bag():
    """What one brings home from the city: a big travel bag, full to the zip. The fist holds its handles at the origin."""
    b = Body('bag', ((-.3, -.55, -.45), (.3, .12, .45))); b.bone('root', None, (0, 0, 0))
    b.add(blend(.05, *[ball((0, -.31 + .02 * (i == 1), .15 * (i - 1)), (.115, .13, .15)) for i in range(3)]), '#2f5fa8', 150, CLOTH, 'root', cell=.022)
    for z in (-.12, .12): b.add(path([(-.118, -.42, z), (-.128, -.3, z), (-.09, -.18, z), (-.02, -.04, z * .5), (0, 0, 0), (.02, -.04, z * .5), (.09, -.18, z), (.128, -.3, z), (.118, -.42, z)], [.011] * 9), '#1f2a3c', 70, LEATHER, 'root', cell=.009, shadow=False)
    b.save(.2)

def momo():
    """One momo, folded along its edge. It lies in the palm at the origin."""
    b = Body('momo', ((-.06, -.03, -.05), (.06, .06, .05))); b.bone('root', None, (0, 0, 0))
    b.add(blend(.012, ball((0, .012, 0), (.036, .017, .024)), *[ball((.034 * np.cos(a), .02 + .012 * np.sin(a), -.008 + .004 * (i % 2)), (.008, .008, .007)) for i, a in enumerate(np.linspace(.1, 3.04, 9))]), '#f3e8d2', 160, CLOTH, 'root', cell=.0045)
    b.save(.2)

def garland():
    """Marigolds on a string, as they hang round a neck: that neck is at the origin."""
    b = Body('garland', ((-.25, -.45, -.3), (.25, .1, .25))); b.bone('root', None, (0, 0, 0)); way = []
    for a in np.linspace(0, 2 * np.pi, 400, endpoint=False): h = (1 - np.cos(a)) / 2; way.append((.128 * np.sign(np.sin(a)) * abs(np.sin(a)) ** .85, .012 - .35 * h ** 2, .122 - .278 * h ** .8))
    way = np.array(way); far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.vstack([way, way[:1]]), axis=0), axis=1))]); n = 26
    for i in range(n): p = way[min(np.searchsorted(far, far[-1] * i / n), 399)]; b.add(ball(tuple(p), (.0245, .0245, .0245)), ('#f39a1c', '#f7b825', '#e5701a')[i % 3], 28, HAIR, 'root', cell=.011, shadow=i == 0)
    b.save(.05)

ALL = [hajurba, maya, bir, asha, suntali, farmer, carrier, waterwoman, grandmother, buyer, traveller, nima, pema, sanu, hari, dolma, sarita, ram, gopal, rajan, kamala, anju, lal, tashi, bhupas, topi_small, wheel, loom, plate, glass, seedlings, colours, garland, bag, momo]
if __name__ == '__main__':
    for f in ALL:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]: f()
