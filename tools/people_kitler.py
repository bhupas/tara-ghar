"""Kitler. Small, black and white, a little moustache, never funny on purpose. Run from the project root."""
from people_kit import *

BLACK, WHITE = '#1c1a1e', '#f0e9dc'

def kitler():
    b = Body('kitler', ((-.12, -.01, -.29), (.12, .41, .53)))
    b.bone('hips', None, (0, .195, .095), (0, .193, .05), .052); b.bone('spine', 'hips', (0, .2, .035), (0, .195, -.02), .048); b.bone('chest', 'spine', (0, .2, -.045), (0, .19, -.085), .05)
    b.bone('neck', 'chest', (0, .218, -.105), (0, .25, -.135), .036); b.bone('head', 'neck', (0, .268, -.152), (0, .29, -.18), .05)
    for s, q in (('l', -1), ('r', 1)):
        b.bone('eye_' + s, 'head', (q * .0225, .2945, -.206)); b.bone('lid_' + s, 'head', (q * .0225, .2945, -.206)); b.bone('low_' + s, 'head', (q * .0225, .2945, -.206))
        b.bone('ear_' + s, 'head', (q * .031, .322, -.165), (q * .043, .37, -.162), .014)
        b.bone('arm_' + s, 'chest', (q * .034, .172, -.078), (q * .036, .112, -.062), .024); b.bone('fore_' + s, 'arm_' + s, (q * .036, .105, -.06), (q * .035, .035, -.075), .014); b.bone('paw_' + s, 'fore_' + s, (q * .035, .028, -.077), (q * .035, .012, -.09), .015)
        b.bone('thigh_' + s, 'hips', (q * .034, .185, .1), (q * .04, .125, .072), .034); b.bone('shin_' + s, 'thigh_' + s, (q * .041, .112, .066), (q * .038, .068, .125), .016); b.bone('foot_' + s, 'shin_' + s, (q * .038, .06, .135), (q * .037, .014, .112), .013)
    tail = [A(0, .222 + .004 * i - .0016 * i * i, .148 + .047 * i) for i in range(8)]
    for i in range(7): b.bone(f'tail{i + 1}', f'tail{i}' if i else 'hips', tail[i], tail[i + 1], .016)

    legs = []
    for q in (-1, 1):
        legs += [cone((q * .031, .178, -.078), (q * .036, .108, -.061), .028, .0175, (.8, 1, 1.1)), cone((q * .036, .108, -.061), (q * .035, .03, -.077), .0165, .0125), ball((q * .035, .0125, -.088), (.0165, .0125, .021)),
                 ball((q * .034, .165, .096), (.026, .05, .045), (-18, 0, 0)), cone((q * .037, .15, .085), (q * .041, .112, .068), .031, .021), cone((q * .041, .112, .068), (q * .038, .06, .134), .019, .0115), cone((q * .038, .06, .134), (q * .037, .018, .12), .0115, .0115), ball((q * .037, .0125, .107), (.016, .0125, .022))]
    body = blend(.03, ball((0, .19, .1), (.048, .052, .062)), cone((0, .188, .06), (0, .188, -.05), .047, .047, (.95, 1.05, 1)), ball((0, .182, -.075), (.046, .056, .05)), cone((0, .205, -.085), (0, .262, -.142), .042, .035))
    body = blend(.018, body, *legs)
    tails = path(tail, [.0165, .0155, .0145, .014, .0135, .013, .0125, .0105])
    head = blend(.012, ball((0, .2935, -.172), (.052, .046, .048)), ball((-.026, .2785, -.19), (.024, .021, .023)), ball((.026, .2785, -.19), (.024, .021, .023)), cone((0, .306, -.2), (0, .285, -.224), .013, .0075),
                 ball((0, .2625, -.212), (.011, .008, .010)), cone((0, .28, -.16), (0, .255, -.135), .036, .036))
    head = blend(.004, head, ball((-.0098, .2715, -.2195), (.0135, .0105, .0125)), ball((.0098, .2715, -.2195), (.0135, .0105, .0125)))
    head = cut(head, *[ball((q * .0225, .2945, -.2095), .0135) for q in (-1, 1)], k=.004)

    def white(p):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        face = np.minimum(np.interp(y, [.25, .262, .275, .283, .292, .312], [.03, .031, .026, .013, .0062, -.001]) - x, -.186 - z)
        bib = np.minimum(np.interp(y, [.13, .15, .19, .235, .26], [-.004, .014, .03, .026, .03]) - x, np.interp(y, [.12, .19, .22, .25, .27], [-.088, -.1, -.112, -.138, -.17]) - z)
        paws = np.where(z < 0, .044, .036) - y + .004 * np.sin(x * 400)
        return np.maximum(np.maximum(np.where(z < -.16, face, -1), np.where((y > .1) & (y < .275), bib, -1)), paws)
    b.add(blend(.012, body, tails), BLACK, 2000, FUR, soft=.012, cell=.0045, edge=white, color2=WHITE)
    b.add(head, BLACK, 1300, FUR, only=('head', 'neck'), soft=.008, cell=.0022, edge=white, color2=WHITE)
    b.add(both(box((0, .2766, -.23), (.0088, .0042, .012), .0028), grow(head, .0012), .0012), '#0e0c0e', 200, FUR, 'head', cell=.0008, shadow=False)   # the moustache
    b.add(blend(.002, ball((0, .2845, -.2305), (.0052, .0034, .0034)), ball((0, .2822, -.2312), (.0026, .0032, .003))), '#c98a80', 120, LEATHER, 'head', cell=.0008, shadow=False)
    frown = lambda p: np.maximum(np.maximum(np.abs(p[:, 1] - .2668 + 11 * p[:, 0] ** 2) - .0007, np.abs(p[:, 0]) - .0125), p[:, 2] + .2)
    b.add(both(frown, grow(head, .0006), .0003), '#2a1c1e', 200, FUR, 'head', cell=.00055, shadow=False)   # a straight, displeased mouth
    for s, q in (('l', -1), ('r', 1)):
        ear = cone((q * .0285, .314, -.166), (q * .0445, .363, -.164), .0265, .0022, (1, 1, .45)); hollow = cone((q * .030, .318, -.1785), (q * .0435, .354, -.1685), .0185, .001, (1, 1, .45))
        b.add(cut(ear, hollow, k=.002), BLACK, 150, FUR, 'ear_' + s, cell=.0016, edge=lambda p: -hollow(p) + .001, color2='#a8736b')
        b.eye('eye_' + s, .0131, '#b9b04a', slit=1); b.lid('lid_' + s, .0137, BLACK, '#050405', FUR, low=-6); b.lid('low_' + s, .0135, BLACK, '#050405', FUR, low=-6, lower=True)
        for i, (dy, dz) in enumerate(((.004, .004), (.0, -.002), (-.005, .002))): b.spike((q * .016, .2725 + dy * .6, -.226), (q * (.066 - i * .004), .274 + dy * 3, -.215 + dz), .00042, WHITE, 'head')
    b.big('head', 1.12); b.save(.03)

kitler()
