"""Kanchha, the old brass house robot. His body is a gagri, the round water pot of every Nepali kitchen. Run from the project root."""
from people_kit import *

BRASS_C, SHADE, DARK, COPPER, TEAL = '#dda63f', '#b98230', '#33230f', '#b8653a', '#38e6d0'

def topi(c, r, h, lean=8, squash=1.12):
    """A Nepali cap: straight sides, soft folded crown, a little higher on one side."""
    M = turn(lean, 0, -5).astype(np.float32); c = A(*c)
    side = lathe((0, 0, 0), [(0, r), (h * .4, r * .99), (h * .72, r * .93), (h * .84, r * .86), (h * .93, r * .7), (h * .96, r * .4)], squash)
    f = both(blend(h * .1, side, box((0, h * .5, 0), (r * .8, h * .46, r * .8), r * .5)), lambda p: (p[:, 1] - h * .9 + .22 * p[:, 0] - .1 * p[:, 2] + h * .1 * np.exp(-((p[:, 0] - r * .15) / (r * .28)) ** 2)) * .9, k=h * .12)
    return lambda p: f((p - c) @ M)

def kanchha():
    b = Body('kanchha', ((-.45, -.01, -.3), (.45, 1.2, .3)))
    b.bone('hips', None, (0, .42, 0)); b.bone('spine', 'hips', (0, .47, 0)); b.bone('chest', 'spine', (0, .56, 0), (0, .74, 0), .16); b.bone('neck', 'chest', (0, .785, 0), (0, .82, 0), .06); b.bone('head', 'neck', (0, .83, 0), (0, .95, 0), .1)
    b.bone('mouth', 'head', (0, .868, -.108))
    for s, q in (('l', -1), ('r', 1)):
        for part in ('eye_', 'lid_', 'low_'): b.bone(part + s, 'head', (q * .054, .945, -.092))
        b.bone('arm_' + s, 'chest', (q * .2, .695, 0)); b.bone('fore_' + s, 'arm_' + s, (q * .262, .55, .01)); b.bone('paw_' + s, 'fore_' + s, (q * .29, .4, -.01))
        b.bone('thigh_' + s, 'hips', (q * .085, .39, 0)); b.bone('shin_' + s, 'thigh_' + s, (q * .09, .235, -.008)); b.bone('foot_' + s, 'shin_' + s, (q * .09, .085, .005))
    b.bone('tail1', 'chest', (-.075, .775, -.125), (-.085, .68, -.17), .03); b.bone('tail2', 'tail1', (-.088, .67, -.178), (-.095, .56, -.2), .03)
    b.bone('p_broom', 'paw_r', (.3, .33, -.02))

    ring = lambda y, w: (lambda p: w - np.abs(p[:, 1] - y))
    pot = lathe((0, 0, 0), [(.375, .105), (.40, .15), (.45, .19), (.52, .213), (.60, .215), (.67, .196), (.715, .155), (.745, .108), (.765, .092), (.785, .096), (.80, .108), (.808, .100)])
    dents = [ball((.17, .52, -.2), .075), ball((-.235, .60, -.09), .062), ball((.05, .43, -.235), .06), ball((.12, .62, .235), .07), ball((-.1, .5, .24), .06)]
    b.add(cut(pot, *dents, k=.05), lambda p: np.where((np.abs(p[:, 1] - .715) < .006)[:, None], lin(DARK), lin(BRASS_C)), 900, BRASS, 'chest', cell=.007, edge=ring(.475, .003), color2=DARK)
    b.add(both(grow(pot, .004), box((.085, .625, -.2), (.047, .036, .12), .01), k=.003), COPPER, 150, BRASS, 'chest', cell=.005, shadow=False)
    hatch = both(grow(pot, .008), lambda p: np.maximum(np.hypot(p[:, 0], (p[:, 1] - .545)) - .072, p[:, 2]), k=.006)
    b.add(hatch, SHADE, 260, BRASS, 'chest', cell=.004, edge=lambda p: .004 - np.abs(np.hypot(p[:, 0], p[:, 1] - .545) - .056), color2=DARK)
    def stud(x, y, bone='chest', f=pot, r=.0065):
        z = np.linspace(-.3, 0, 200); q = np.column_stack([np.full(200, x), np.full(200, y), z]).astype(np.float32); z = z[np.argmax(f(q) < 0)]
        b.add(ball((x, y, z), r), '#f0c566', 28, BRASS, bone, cell=r / 2.2, shadow=False)
    for x, y in ((.045, .597), (.125, .597), (.045, .653), (.125, .653), (-.05, .592), (-.064, .50), (.05, .592), (.064, .50)): stud(x, y, f=grow(pot, .006))
    b.add(lathe((0, 0, 0), [(.325, .07), (.34, .11), (.375, .125), (.40, .115)]), SHADE, 160, BRASS, 'hips', cell=.008)

    head = lathe((0, 0, 0), [(.815, .055), (.828, .085), (.86, .118), (.91, .135), (.965, .132), (1.01, .108), (1.04, .06), (1.047, .02)], .93)
    head = cut(blend(.02, head, *[ball((q * .054, .945, -.092), (.045, .045, .036)) for q in (-1, 1)]), *[ball((q * .054, .945, -.107), .0405) for q in (-1, 1)], ball((.13, 1.0, -.09), .04), k=.008)
    b.add(head, BRASS_C, 900, BRASS, 'head', cell=.005, edge=lambda p: np.maximum(ring(.985, .0025)(p), (ring(.835, .004)(p))), color2=DARK)
    grille = both(grow(head, .003), box((0, .868, -.12), (.034, .014, .05), .006), k=.003)
    b.add(grille, DARK, 140, LEATHER, 'head', cell=.0035, shadow=False)
    b.add(both(grow(head, .0055), path([(-.025, .8745, -.12), (-.014, .867, -.12), (0, .8635, -.12), (.014, .867, -.12), (.025, .8745, -.12)], [.0045] * 5, (1, 1, 12), k=.003), k=.002), TEAL, 130, GLOW, 'mouth', cell=.0026, shadow=False)      # he would deny it, but he smiles
    b.add(both(grow(head, .0022), blend(.001, *[ball((q * .083, .893, -.1), (.0175, .013, .05)) for q in (-1, 1)]), k=.002), '#d9745c', 170, SKIN, 'head', cell=.0032, shadow=False)      # copper cheeks
    for s, q in (('l', -1), ('r', 1)):
        c = b.at('eye_' + s)
        b.eye('eye_' + s, .037, TEAL, slit=2); b.lid('lid_' + s, .0405, SHADE, DARK, BRASS, low=0); b.lid('low_' + s, .0398, SHADE, DARK, BRASS, low=0, lower=True)
        ear = blend(.004, cone((q * .125, .93, .01), (q * .146, .93, .01), .03, .024), ball((q * .152, .93, .01), .013))
        b.add(ear, SHADE, 150, BRASS, 'head', cell=.006)
        S, E, W = b.at('arm_' + s), b.at('fore_' + s), b.at('paw_' + s)
        b.add(blend(.008, ball(S, .034), cone(S, S + (E - S) * .85, .017, .015)), BRASS_C, 160, BRASS, 'arm_' + s, cell=.006)
        b.add(blend(.008, ball(E, .027), cone(E, W, .017, .027), ), SHADE, 190, BRASS, 'fore_' + s, cell=.0055, edge=lambda p, W=W: .008 - np.linalg.norm(p - (E * .25 + W * .75), axis=1) * .0 - np.abs(p[:, 1] - (W[1] + .035)), color2=DARK)
        palm = blend(.01, ball(W, .021), ball(W + A(q * .008, -.035, -.004), (.02, .026, .026)), *[cone(W + A(q * (.012 - .004 * i * i), -.05, -.02 + .02 * i), W + A(q * .012, -.098, -.024 + .022 * i), .0105, .0085) for i in range(3)], cone(W + A(-q * .004, -.035, -.022), W + A(-q * .014, -.07, -.036), .0105, .0085))
        b.add(palm, BRASS_C, 330, BRASS, 'paw_' + s, cell=.0042)
        H, K, F = b.at('thigh_' + s), b.at('shin_' + s), b.at('foot_' + s)
        b.add(blend(.008, ball(H, .034), cone(H, K, .021, .018)), SHADE, 130, BRASS, 'thigh_' + s, cell=.006)
        b.add(blend(.01, ball(K, .029), cone(K, F, .02, .032)), BRASS_C, 160, BRASS, 'shin_' + s, cell=.006, edge=ring(.13, .004), color2=DARK)
        b.add(both(blend(.02, ball((q * .092, .035, -.03), (.058, .052, .09)), ball((q * .09, .08, .0), .036)), above(0), k=.008), BRASS_C, 230, BRASS, 'foot_' + s, cell=.0065, edge=ring(.018, .0025), color2=DARK)

    b.add(topi((0, 1.008, .0), .119, .125, lean=5), '#a89272', 420, DHAKA, 'head', cell=.005)
    scarf = blend(.02, *[cone((np.sin(t) * .108, .792 + .012 * np.sin(t * 2 + 1), -np.cos(t) * .105), (np.sin(t + .53) * .108, .792 + .012 * np.sin(t * 2 + 2.06), -np.cos(t + .53) * .105), .036) for t in np.arange(12) * .5236])
    b.add(cut(scarf, cone((0, .7, 0), (0, .9, 0), .078), k=.02), '#a83a22', 560, KNIT, 'chest', cell=.0075, edge=lambda p: np.arctan2(p[:, 0], -p[:, 2]) * 7 / 6.2832 + .25, color2='#e6c98a', folds=lambda p: .003 * np.sin(p[:, 1] * 90 + p[:, 0] * 60))
    end = blend(.015, ball((-.075, .775, -.14), (.04, .034, .028)), cone((-.082, .755, -.152), (-.09, .68, -.19), .036, .033, (1, 1, .45)), cone((-.09, .68, -.19), (-.097, .555, -.213), .033, .036, (1, 1, .45)))
    b.add(both(end, above(.548)), '#a83a22', 340, KNIT, only=('tail1', 'tail2'), soft=.02, cell=.006, edge=lambda p: p[:, 1] * 15, color2='#e6c98a')
    for i in range(5): b.spike((-.122 + i * .0125, .555, -.212), (-.124 + i * .0135, .515, -.216), .005, '#e6c98a', 'tail2', KNIT)
    P = b.at('p_broom'); M = turn(34, 0, -10).astype(np.float32); held = lambda f: lambda p: f((p - P) @ M.T + P)                                          # a kucho, the small grass hand broom
    b.add(held(cone(P + A(0, .07, .02), P + A(.0, -.06, -.02), .011, .014)), '#a8432a', 60, CLOTH, 'p_broom', cell=.006, shadow=False)
    b.add(held(cone(P + A(0, -.05, -.02), P + A(0, -.27, -.07), .014, .062, (1, 1, .4))), '#c9a65a', 200, HAIR, 'p_broom', cell=.009, folds=lambda p: .004 * np.sin(p[:, 0] * 420), shadow=False)
    b.save(.08)

if __name__ == '__main__': kanchha()
