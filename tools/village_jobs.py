"""What is broken and what is mended: small things for the repairs of data/jobs.json. Old wood is grey, new wood is light."""
from village_kit import *
from village_homes import W
from village_props import bushy
NEW = np.array((.40, .25, .115)); OLD = np.array((.135, .115, .10)); ROPE = (.60, .47, .25); RUST = (.24, .085, .035); EARTH = (.12, .070, .038)
def start(seed): import village_kit as kit; kit.G = globals()['G'] = np.random.default_rng(seed); import village_props as props; props.G = G
def halves(m, z=0.):
    """a board that broke in the middle; one half hangs from its last nail"""
    for s, roll in ((-1, .05), (1, -.42)):
        with m.pen(s * .74, 0, z, 0, 0, roll if s > 0 else roll):
            m.box('wood', (-.02 if s < 0 else -.52, -.1, -.016), (.54 if s < 0 else .02, .1, .016), OLD); [m.beam('wood', (-s * .5, y, 0), (-s * (.52 + l), y + .01, 0), .062, OLD * 1.25, h=.03, w2=.12) for y, l in ((-.066, .10), (0, .2), (.066, .06))]; m.beam('metal', (0, 0, .014), (0, 0, .026), .03, RUST, sides=5)
def boards():
    start(601); m = M('Board_to60_noshadow'); m.box('wood', (-.75, -.1, -.018), (.75, .1, .018), NEW, .5); [m.beam('metal', (x, y, .017), (x, y, .026), .026, IRON, sides=5) for x in (-.68, .68) for y in (-.05, .05)]; [m.box('wood', (x, y, .018), (x + l, y + .006, .0195), NEW * .72, skip='LRDUB') for x, y, l in ((-.5, -.03, .6), (-.1, .04, .7), (-.66, .065, .5))]; write('board', [m], ao=False)
    m = M('Broken_to60_noshadow'); halves(m); write('board_broken', [m], ao=False)
    m = M('Gap_to60_noshadow'); m.quads('paint', [[[-.73, -.1, 0], [.73, -.1, 0], [.73, .1, 0], [-.73, .1, 0]]], np.array(DARK) * .6); halves(m, .02); write('board_gap', [m], ao=False)
def bridge():
    start(611); m = M('Wedge_to50_noshadow'); t, b, w = .06, .008, .065; T, B = [[-w, .4, t], [w, .4, t], [w, .4, -t], [-w, .4, -t]], [[-w, 0, b], [w, 0, b], [w, 0, -b], [-w, 0, -b]]
    m.quads('wood', [[B[i], B[(i + 1) % 4], T[(i + 1) % 4], T[i]] for i in range(4)], NEW); m.quads('wood', [T], NEW * 1.5); write('wedge', [m], ao=False)
    m = M('Anchor_to110')                                                   # where a cable of the bridge goes into the ground, between two logs
    for s in (-1, 1): m.beam('wood', (s * .19, -.6, .12), (s * .21, 1.02, -.02), .24, W * 2.1, sides=7, w2=.92, smooth=True, caps='end')
    m.beam('wood', (-.46, .62, .03), (.46, .60, .03), .2, W * 1.7, sides=7, smooth=True); [m.rock('stone', (x, .06, z), r, STONE, .3, 7, 4) for x, z, r in ((-.5, .1, (.26, .2, .24)), (.52, .04, (.22, .24, .26)), (.05, .42, (.3, .14, .2)))]; m.foot((-.6, 0, .4), (.6, 0, .4), 3, tall=.3); write('anchor_post', [m, solid('Anchor', [((-.45, -.3, -.2), (.45, 1., .28))])], reach=.8, cell=.05)
    m = M('Rope_to50_noshadow'); p = np.array([(0, 0, 0), (.015, -.16, .01), (.05, -.32, .03), (.045, -.44, .05)]); [m.beam('cloth', a, b, .04, np.array(ROPE) * .62, sides=5, caps=False) for a, b in zip(p[:-1], p[1:])]; [m.beam('cloth', p[-1] + [0, .02, 0], p[-1] + [math.sin(a) * .07, -.13 - .03 * (i % 3), math.cos(a) * .07], .016, np.array(ROPE) * .75, sides=3, caps=False) for i, a in enumerate(np.arange(0, 6.2, .9))]; write('rope_end', [m], ao=False)
    m = M('Knot_to50_noshadow')                                             # new rope wound round a rope or a pole that runs along x
    for x in (-.11, -.055, 0, .055, .11):
        with m.pen(x, 0, 0, 0, 0, math.pi / 2): m.lathe('cloth', [(.045, -.028), (.074, -.016), (.074, .016), (.045, .028)], vary(ROPE, 1, .1)[0], 8)
    m.beam('cloth', (-.11, .06, .06), (.11, -.05, .07), .045, np.array(ROPE) * 1.15, sides=5); m.beam('cloth', (.10, -.06, .05), (.15, -.26, .07), .036, ROPE, sides=5); m.beam('cloth', (-.02, -.06, .06), (-.06, -.21, .09), .036, ROPE, sides=5); m.ball('cloth', (.15, -.27, .07), .034, ROPE, 6, 4); m.ball('cloth', (-.06, -.22, .09), .034, ROPE, 6, 4); write('rope_knot', [m], ao=False)
def hewn(m, r, c):
    """a stone cut square long ago: no edge is straight any more"""
    q = np.array([[x, y, z] for y in (-1, 1) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]) * r + G.normal(0, .016, (8, 3)); t = q[4:] * [.86, 1, .80] + [0, .025, 0]; e = [0, 1, 2, 3]
    m.quads('stone', [[q[i], q[(i + 1) % 4], q[4 + (i + 1) % 4], q[4 + i]] for i in e], np.array(c) * .85); m.quads('stone', [[q[4 + i], q[4 + (i + 1) % 4], t[(i + 1) % 4], t[i]] for i in e], np.array(c) * 1.05); m.quads('stone', [t], np.array(c) * 1.2)
def stones():
    start(621); m = M('Block_to70'); hewn(m, (.39, .14, .225), (.33, .31, .27)); [m.ball('leaf', (x, .13, z), (.09, .03, .07), MOSS, 6, 3) for x, z in ((-.2, .12), (.24, -.1))]; write('hewn_stone', [m], reach=.6, cell=.04)
    m = M('Cobble_to60_noshadow'); m.rock('stone', (0, .1, 0), (.29, .2, .24), (.25, .26, .25), .0, 9, 6); write('cobble', [m], ao=False)
    m = M('Wall_to60'); f = M('Far_from60_noshadow'); L = 4.; hole = (.8, .74, 3.2, 1.3)                                                             # one panel of the terrace wall; the top of its middle has fallen out
    for a, b, h in ((-2, 2, .22), (-2, -1.2, .78), (1.2, 2, .78)): m.box('stone', (a, -1.2 if h < .5 else .2, -.24), (b, h, .24), np.array(STONE) * .6, skip='D'); f.box('paint', (a, -1.2 if h < .5 else .2, -.26), (b, h + .06, .26), np.array(STONE) * 1.05, skip='D')
    for q in (0, math.pi):
        with m.pen(-2 if q == 0 else 2, -.5, .24 if q == 0 else -.24, q): m.stones(L, 1.28, STONE, size=.62, holes=[hole])
    for x in (-1.6, 1.6): m.rock('stone', (x, .8, 0), (.48, .15, .29), STONE, .35, 5, 3)
    m.foot((-2, 0, .32), (2, 0, .32), 3); write('terrace_gap', [m, f, solid('Wall', [((-2, -1.2, -.25), (2, .9, .25))])], reach=2.)
def animals():
    start(631); m = M('Straw_to50_noshadow'); n = 150; a, r = G.random(n) * 6.28, np.sqrt(G.random(n)); m.ball('cloth', (0, 0, 0), (.62, .09, .46), np.array(STRAW) * 1.1, 10, 4); m.blades(np.stack([np.cos(a) * r * .66, .02 + .06 * (1 - r), np.sin(a) * r * .5], 1), .17, np.array(STRAW) * 1.25, .022, bend=1.5); write('straw_bed', [m], ao=False)
    m = M('Mud_to50_noshadow'); m.slab('paint', (0, .012, 0), .6, .46, .03, (.045, .034, .026), .3, 11, .22); m.blades(np.stack([G.normal(0, .3, 12), 0 * G.random(12) + .02, G.normal(0, .2, 12)], 1), .10, (.13, .10, .06), .018, bend=1.6); write('mud_patch', [m], ao=False)
    m = M('Hive_to90'); c = (.27, .17, .09); m.beam('wood', (0, .82, -.5), (0, .80, .5), .5, c, sides=9, smooth=True); m.beam('wood', (0, .80, .5), (0, .80, .53), .46, W * 3., sides=9, caps='end'); m.ball('paint', (0, .72, .535), (.05, .03, .02), DARK, 6, 4); m.tiles('slate', (-.46, 1.06, .68), (.46, 1.06, .68), (-.46, 1.19, -.62), (.46, 1.19, -.62), SLATE, moss=.1, sag=0.)
    for z in (-.34, .34): m.beam('wood', (-.34, .02, z), (.12, .62, z), .085, NEW * .8, sides=5); m.beam('wood', (.34, .02, z), (-.12, .62, z), .085, NEW * .8, sides=5)
    m.rock('stone', (.1, 1.2, .1), (.13, .08, .11), STONE, 0, 6, 4); write('hive', [m, solid('Hive', [((-.3, 0, -.5), (.3, 1.2, .5))])], cell=.05, reach=1.)
    m = M('Reeds_to90_noshadow'); n = 34; p = np.stack([G.normal(0, .3, n), 0 * G.random(n) - .15, G.normal(0, .22, n)], 1); m.blades(p, 1.55, (.27, .22, .085), .034, bend=.14); m.blades(p[:14] * [1.2, 1, 1.2], .8, (.12, .17, .05), .035, bend=.4); [m.beam('cloth', k + [0, 1.35, 0], k + [.02, 1.66, 0], .075, (.20, .10, .045), sides=5, caps='end') or m.beam('leaf', k, k + [0, 1.8, 0], .024, (.26, .22, .08), sides=3, caps=False) for k in p[::4]]; write('reed_clump', [m], ao=False)
    m = M('Bundle_to60_noshadow'); [m.beam('leaf', (-.8 + G.normal(0, .06), .1 + .07 * math.sin(a) * r, .1 * math.cos(a) * r), (.75 + G.normal(0, .09), .1 + .10 * math.sin(a) * r, .14 * math.cos(a) * r), .035, vary((.30, .25, .09), 1, .2)[0], sides=4) for a, r in zip(np.arange(16) * 2.4, np.linspace(.2, 1, 16))]
    for x in (-.35, .3):
        with m.pen(x, .1, 0, 0, 0, math.pi / 2): m.lathe('cloth', [(.12, -.025), (.145, 0), (.12, .025)], ROPE, 8)
    write('reed_bundle', [m], ao=False)
    m = M('Pin_to40_noshadow'); m.box('metal', (-.02, -.045, 0), (.4, .045, .018), (.22, .21, .21)); m.beam('metal', (-.03, -.13, .02), (-.03, .13, .02), .07, (.26, .25, .25), sides=7, smooth=True); [m.beam('metal', (x, 0, .017), (x, 0, .03), .035, (.32, .31, .31), sides=6) for x in (.1, .22, .34)]; m.ball('paint', (-.03, .135, .02), (.03, .012, .03), (.30, .20, .03), 6, 3); write('pin', [m], ao=False)
    m = M('Rust_to40_noshadow'); m.box('metal', (-.02, -.045, 0), (.4, .045, .018), RUST); m.beam('metal', (-.03, -.13, .02), (-.03, .11, .02), .07, np.array(RUST) * 1.3, sides=7); [m.beam('paint', (x, -.03, .012), (x + .01, -.03 - l, .012), .03, np.array(RUST) * 1.2, h=.008, w2=.3) for x, l in ((-.03, .28), (.1, .12), (.3, .17))]; write('pin_rusty', [m], ao=False)
def trees():
    start(641); m = M('Hole_to60_noshadow'); a = np.arange(12) * 6.2832 / 12; P = np.stack([np.cos(a) * .3, 0 * a + .035, np.sin(a) * .27], 1); m.tris('paint', np.stack([np.broadcast_to([0, .02, 0], P.shape), np.roll(P, -1, 0), P], 1), np.array(DARK) * .8); [m.rock('soil', (math.cos(k) * .42, 0, math.sin(k) * .38), (.16, .10, .14), EARTH, 0, 6, 4) for k in np.arange(0, 6.2, .62)]; m.rock('soil', (.72, .02, .1), (.34, .26, .3), EARTH, 0, 9, 5); m.beam('wood', (.02, 0, .02), (.05, 1.25, -.02), .045, NEW * .9, sides=5); write('planting_hole', [m], ao=False)
    for name, h, leaf, n, c, r, ring in (('sapling_orange', 1.15, .085, 60, (.06, .15, .035), .30, False), ('sapling_bar', 1.25, .13, 46, (.055, .14, .045), .36, True), ('sapling_pipal', 1.45, .12, 44, (.12, .24, .05), .33, True)):
        start(sum(map(ord, name))); m = M('Sapling_to120'); m.beam('wood', (0, 0, 0), (.03, h * .8, .02), .05 if ring else .035, (.20, .15, .10), sides=6, w2=.6); m.beam('wood', (.14, -.1, -.05), (.13, 1.25, -.03), .04, NEW * .9, sides=5); m.beam('cloth', (.03, .72, .02), (.14, .74, -.04), .03, ROPE, sides=4)
        [m.beam('wood', (.03, h * k, .02), (.03 + math.cos(q) * r * .7, h * (k + .16), math.sin(q) * r * .7), .02, (.20, .16, .10), sides=4, caps=False) for k, q in ((.5, .4), (.58, 2.4), (.66, 4.3), (.74, 5.6))]; bushy(m, (.03, h * .84, .02), r, n, leaf, c, 1.15); m.rock('soil', (0, -.02, 0), (.42, .10, .38), EARTH, 0, 9, 4)
        if ring: [m.rock('stone', (math.cos(k) * .52, .03, math.sin(k) * .5), G.uniform(.10, .15, 3), (.34, .32, .29), .2, 6, 4) for k in np.arange(0, 6.2, .57)]
        else: m.ball('paint', (.2, h * .78, .12), .045, (.75, .30, .03), 7, 5)
        write(name, [m], reach=1., cell=.06)
def mill():
    start(651); R, B = 1.5, .75; y = lambda r: r - (R - .28)                 # in the middle of the wheel, pointing along x like its other buckets
    m = M('Paddle_to90_noshadow'); m.quads('wood', [[[R - .28, 0, -B / 2], [R - .28, 0, B / 2], [math.cos(.16) * (R + .1), math.sin(.16) * (R + .1), B / 2], [math.cos(.16) * (R + .1), math.sin(.16) * (R + .1), -B / 2]]], NEW * 1.05, both=True); [m.beam('wood', (R - .30, .035, z), (R + .08, .275, z), .05, NEW * .7) for z in (-.22, .22)]; write('paddle', [m], ao=False)
    m = M('Stump_to90_noshadow'); [m.beam('wood', (R - .28, 0, z), (R - .28 + l, l * .55, z + .02), .1, OLD * 1.2, h=.03, w2=.15) for z, l in ((-.32, .12), (-.21, .2), (-.10, .07), (.24, .16), (.33, .09))]; write('paddle_broken', [m], ao=False)
    m = M('Runner_to60'); m.lathe('stone', [(0, 0), (.58, 0), (.58, .22), (.1, .24), (0, .18)], (.38, .36, .33), 14, False); m.beam('wood', (.42, .22, 0), (.42, .48, 0), .06, W * 2.2, sides=6); [m.beam('paint', (.12 * math.cos(a), .235, .12 * math.sin(a)), (.52 * math.cos(a + .2), .226, .52 * math.sin(a + .2)), .02, (.24, .23, .21), h=.008) for a in np.arange(0, 6.2, .785)]; write('mill_runner', [m], reach=.8, cell=.05)
    m = M('Lever_to60'); m.beam('wood', (-.95, .04, 0), (.95, .04, 0), .085, NEW * .85, sides=7, smooth=True, w2=.8); write('lever', [m], ao=False)
def school():
    start(661); m = M('Cloth_to50_noshadow'); m.box('cloth', (-.26, 0, -.17), (.26, .035, .17), (.02, .05, .30)); m.box('cloth', (-.24, .035, -.15), (.24, .075, .15), (.52, .02, .06)); m.box('cloth', (-.24, .075, -.15), (.02, .10, .15), (.55, .025, .07)); write('flag_folded', [m], ao=False)
    m = M('Rope_to60_noshadow'); m.beam('cloth', (0, 0, 0), (.02, -.62, .02), .034, ROPE, sides=5, caps=False); m.ball('cloth', (.02, -.64, .02), .05, (.55, .06, .04), 7, 5); [m.beam('cloth', (.02, -.66, .02), (.02 + math.cos(a) * .035, -.84, .02 + math.sin(a) * .035), .016, (.60, .08, .05), sides=3, caps=False) for a in np.arange(0, 6.2, .9)]; write('bell_rope', [m], ao=False)
    m = M('Litter_to50_noshadow'); n = 95; m.litter(np.stack([G.uniform(-1.2, 1.2, n), 0 * G.random(n) + .02, G.normal(0, .5, n)], 1), .085, (.30, .17, .06)); m.litter(np.stack([G.uniform(-1.1, 1.1, 30), 0 * G.random(30) + .025, G.normal(0, .5, 30)], 1), .08, (.45, .30, .07)); write('leaf_litter', [m], ao=False)
    m = M('Swept_to60_noshadow'); m.ball('leaf', (0, 0, 0), (.3, .13, .26), (.22, .13, .05), 8, 4); n = 60; a, r = G.random(n) * 6.28, np.sqrt(G.random(n)); m.litter(np.stack([np.cos(a) * r * .36, .16 * (1 - r) + .02, np.sin(a) * r * .32], 1), .08, (.32, .18, .06)); m.beam('wood', (.35, .08, .2), (1.35, .05, -.15), .032, BAMBOO, sides=5); k = np.stack([np.full(18, .36), np.full(18, .07), np.full(18, .2)], 1); q = k + np.stack([G.uniform(-.34, -.24, 18), G.uniform(-.06, .02, 18), G.normal(.1, .07, 18)], 1); [m.beam('cloth', u, v, .014, STRAW, sides=3, caps=False) for u, v in zip(k, q)]; write('swept_pile', [m], ao=False)
    m = M('Plug_to60_noshadow'); m.ball('leaf', (0, 0, 0), (.17, .14, .15), (.06, .055, .025), 7, 4); m.leaves(G.normal(0, .10, (34, 3)) * [1, .8, .9], .11, (.17, .11, .04)); m.leaves(G.normal(0, .11, (12, 3)) + [0, -.09, .03], .10, (.08, .13, .035)); write('leaf_plug', [m], ao=False)
    m = M('Fall_to90_noshadow'); z = np.linspace(0, 1, 7); P = np.stack([0 * z, -.05 - .80 * z ** 1.8, .54 + .22 * z], 1)
    for a in (0, 1.57): o = np.outer(.055 + .05 * z, [math.cos(a), 0, math.sin(a)]); m.quads('water', np.stack([P[:-1] - o[:-1], P[:-1] + o[:-1], P[1:] + o[1:], P[1:] - o[1:]], 1), np.array((.09, .34, .34)) * 2.2, both=True)
    m.ball('paint', (0, -.85, .77), (.17, .03, .17), (.70, .78, .80), 9, 3); write('spout_fall', [m], ao=False)
def feast():
    start(671); o, y = (.80, .30, .02), (.85, .56, .04)
    def garland(m, p, q, sag, n, r=.045): t = np.linspace(0, 1, n); P = np.array(p, float) * (1 - t)[:, None] + np.array(q, float) * t[:, None] - np.outer(4 * sag * t * (1 - t), [0, 1, 0]); [m.ball('leaf', c, r * G.uniform(.9, 1.15), (o, y)[i % 5 == 0], 5, 3) for i, c in enumerate(P)]
    m = M('Garland_to110_noshadow'); garland(m, (0, 0, 0), (0, -1.0, 3.6), .22, 46); garland(m, (0, 0, 0), (0, -.62, .03), .0, 9, .04); [m.leaves(np.array([[0, -.03 - k - .88 * k * (1 - k), 3.6 * k + .02]] * 5) + G.normal(0, .05, (5, 3)), .09, (.10, .22, .04)) for k in (0, .33, .66)]; write('garland_line', [m], ao=False)
    m = M('Heap_to50_noshadow'); from village_props import basket; basket(m, (0, 0, 0), .27, .14)
    for i in range(3): a = np.linspace(0, 6.28, 18); [m.ball('leaf', (math.cos(k + i) * (.17 - .05 * i), .15 + .05 * i, math.sin(k + i) * (.17 - .05 * i)), .05, (o, y)[j % 5 == 0], 5, 3) for j, k in enumerate(a)]
    write('garland_heap', [m], ao=False)
    m = M('Post_to110'); m.beam('wood', (0, -.5, 0), (.02, 2.62, 0), .10, BAMBOO, sides=6, w2=.8); m.rock('stone', (0, .04, 0), (.26, .18, .24), STONE, .2, 7, 4); m.beam('cloth', (0, 2.46, 0), (.02, 2.56, 0), .12, (.62, .06, .05), sides=6); write('feast_post', [m, solid('Post', [((-.08, 0, -.08), (.08, 2.5, .08))])], reach=.6, cell=.05)
def rice():
    start(681); c = (.17, .42, .05); m = M('Rice_to60_noshadow')
    for x, z in ((-.13, .05), (.12, -.08), (.03, .16)): m.blades(np.array([[x, -.04, z]] * 9) + G.normal(0, .018, (9, 3)) * [1, 0, 1], .40, c, .017, bend=.24)
    write('rice_tuft', [m], ao=False); m = M('Bundle_to60_noshadow')
    for x, z in ((0, 0), (.3, .12), (-.28, .1), (.05, -.28)):
        m.blades(np.array([[x, .0, z]] * 34) + G.normal(0, .035, (34, 3)) * [1, 0, 1], .42, c, .017, bend=.2); m.lathe('cloth', [(.05, .09), (.075, .12), (.05, .15)], ROPE, 7) if x == 0 and z == 0 else m.beam('cloth', (x - .07, .12, z), (x + .07, .12, z), .1, ROPE, h=.03, sides=6)
    write('rice_bundle', [m], ao=False)
    m = M('Line_to60_noshadow'); [m.beam('wood', (x, -.3, 0), (x, .55, 0), .035, BAMBOO, sides=5) for x in (0, 5.6)]; m.rope('cloth', (0, .42, 0), (5.6, .42, 0), .05, .014, (.75, .70, .58), 6); write('rice_line', [m], ao=False)
JOBS = {'job_' + f.__name__: f for f in (boards, bridge, stones, animals, trees, mill, school, feast, rice)}
