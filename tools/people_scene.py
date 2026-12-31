"""Writes scenes/people.tscn: everybody, and the places they use. Numbers come from world.json and from where the house and
village scenes put doors, seats and stalls. Move markers by hand in the editor afterwards if you like; run this again and
they go back. Run from the project root: python tools/people_scene.py"""
import json, math
import numpy as np
from village_homes import HOMES
W = json.load(open('data/world.json')); H = np.fromfile('art/ground/height.bin', np.float32).reshape(2048, 2048)
def ground(x, z):
    u, v = x + 1024, z + 1024; i, j = int(u), int(v); f, g = u - i, v - j
    return float((H[j, i] * (1 - f) + H[j, i + 1] * f) * (1 - g) + (H[j + 1, i] * (1 - f) + H[j + 1, i + 1] * f) * g)
def to(x, z, tx, tz): return math.degrees(math.atan2(x - tx, z - tz))          # the turn that looks from here to there
def home(id, out=4.6, side=0.):
    h = next(h for h in W['homes'] if h['id'] == id); s, c = math.sin(h['yaw']), math.cos(h['yaw']); return h['x'] + s * out + c * side, h['z'] + c * out - s * side, h
hx, hy, hz = W['house']; floor = hy + .5; door = [(hx - 1.1, hy + .42, hz - 6.5), (hx + 1.0, floor, hz - 6.5)]
S = {}                                                                          # name: (x, y or None, z, turn, doors)
def put(n, x, z, look, y=None, doors=()): S[n] = (x, ground(x, z) if y is None else y, z, to(x, z, *look) if isinstance(look, tuple) else look, doors)
def room(n, x, z, look): put(n, hx + x, hz + z, (hx + look[0], hz + look[1]), floor, door)
room('behind_front_door', 2.9, -6.8, (-1, -6.7)); room('beside_front_door', 1.4, -5.2, (-1, -6.2)); room('by_the_stove', 3.1, -7.6, (2.6, -4.7)); room('dust_chair', 2.9, -5.6, (3., -4.7)); room('kanchha_guests', 1.5, -5.1, (3.6, -6.6))
room('fire_maya', 2.5, -7.4, (4.2, -6.4)); room('fire_hajurba', 1.9, -6.2, (4.2, -6.4)); room('fire_bir', 1.7, -7.7, (4.2, -6.4)); room('fire_asha', 3.1, -8.2, (4.2, -6.4))
put('b_step', hx - 2.1, hz - 6.35, 90, 80.885); put('b_field', 313.2, 128.4, 60)      # beside you on the front step; between the beds
px, py, pz, pr, ps = W['pond']; put('pond_side', px - 3.2, pz - ps - .9, (px, pz)); put('yard', px + 3, pz - 14, (px, pz))
rx, _, rz = W['places']['roadside_chautari']; a = min(W['roads']['arrival'], key=lambda p: math.dist((p[0], p[2]), (rx, rz))); d = math.dist((a[0], a[2]), (rx, rz)); k = max(0, d - 3.4) / d
put('roadside_board', rx + (a[0] - rx) * k, rz + (a[2] - rz) * k, (a[0], a[2]))
t = (-123., 59.11, 18.); shop = lambda n, x, z, look, y=.3: put(n, t[0] + z, t[2] - x, look, t[1] + y)      # the shop looks east: its x is our -z
shop('tea_shop', -1.3, -2.2, -90); shop('maya', -1.9, -2.6, -90); shop('tea_counter', .3, -.6, -90); [shop(f'tea_bench_{i + 1}', x, 1.1, -90) for i, x in enumerate((3.25, 2.15, -2.35, -3.65))]      # you sit in the middle of each bench
shop('tea', 4.8, -2.4, 0, .17); shop('rain_1', 2.3, -2., -90); shop('rain_2', 1.6, -.4, -60); shop('rain_3', -.6, .7, -110); put('tea_front', -119.6, 16.4, 60); put('tea_stand_1', -119.9, 22.3, (-119.3, 23.5)); put('tea_stand_2', -119.3, 23.5, (-119.9, 22.3))
shop('tea_counter_1', -3.5, -.35, 75); put('tea_glass_1', -119.9, 20.3, (-119.3, 21.)); put('tea_glass_2', -119.2, 21.1, (-119.9, 20.3)); put('tea_squat_1', -121., 23.2, (-117., 22.)); put('tea_squat_2', -121.6, 24.1, (-117., 23.))      # left of the step: on the other side the wheels pass close to the porch
put('tea_kid_1', -113.4, 22.2, (-113.1, 23.2)); put('tea_kid_2', -113.1, 23.2, (-118., 21.))      # across the lane
def cloth(x, z): x, z = -119 - .2803 * x + .9599 * z, 32.5 - .9599 * x - .2803 * z; return x, ground(x, z), z      # from the tables outside, as in tools/village_scene.gd
put('tables_1', -119.77, 32.72, (-114.2, 31.1), doors=[cloth(4.4, -.6), cloth(3, -1.8), cloth(0, -1.9)]); put('tables_2', -120.05, 31.76, (-114.48, 30.14), doors=[cloth(4.4, -.6), cloth(3, -1.8), cloth(1, -1.9)]); put('tables_3', -117.83, 33.3, (-123.49, 34.96)); put('tables_4', -118.14, 32.25, (-123.8, 33.9))      # round the stools, and onto the bench from behind
put('tables_stool_1', -119.12, 29.41, (-120.28, 29.38)); put('tables_stool_2', -120.28, 29.38, (-119.12, 29.41), doors=[cloth(4.4, -.6)]); put('tables_stool_3', -117.87, 35.3, (-118.95, 32.49))
put('lane', -115.8, 24.1, 0); put('lane_1', -107.4, 53.2, (-124.1, -2.3)); put('lane_2', -124.1, -2.3, (-107.4, 53.2))      # between these somebody always walks
put('chautari_board', -117.75, 47., -90, 59.58); put('path_wall', -117., 48.7, (-112.6, 54.), 58.74); put('path_work', -112.9, 54.2, (-111.7, 55.3)); put('chautari_dust', -114.6, 44.2, (-117., 46.)); put('chautari_dust_2', -115.4, 43.1, (-114.6, 44.2))
for i, turn in enumerate((80, -80, 105, -105)): c, d = math.cos(math.radians(turn)), math.sin(math.radians(turn)); put(f'chautari_{i + 1}', -118.9 + 2.5 * c, 47 + 2.5 * d, (-118.9 + 9 * c, 47 + 9 * d), 58.74)      # on the lower ring, your own seats are at 42 degrees
put('chautari_nap', -117.3, 51.6, -27, 59.21)                                   # on the stone bench beside it
smithy = lambda x, z: (-109.5 + .2092 * x + .9779 * z, 67.3 - .9779 * x + .2092 * z)             # where the village put it; its stone floor is at 57.9
put('anvil', *smithy(.555, 1.354), smithy(.55, .55), 57.9); put('forge_rest', *smithy(-1.5, 2.1), smithy(-1.2, 5.), 57.9); put('forge_watch', *smithy(-.6, 3.6), smithy(.55, .55))
temple = lambda x, z: (-371.5 + .31532 * x + .94898 * z, 34 - .94898 * x + .31532 * z)            # the pagoda looks east: x along its front, z out of the door
up = [(*temple(0, z), 143.43 + y) for z, y in ((5.6, 0), (4.7, .48), (3.9, .96), (3.1, 1.44), (2.45, 1.44))]; up = [(x, y, z) for x, z, y in up]      # its steps
put('temple_sweep', *temple(1.1, 7.), temple(.2, 5.2)); put('temple_beads', *temple(1.18, 2.45), temple(1.18, 9.), 144.87, up)
bell = temple(-3.2, 9.); put('bell_side', *temple(-6.6, 7.), (-365.2, 40.4), doors=[(bell[0], ground(*bell), bell[1])])      # he looks at whoever stands before the great bell
put('river_bench', -31.2, 559.9, (-60., 559.9), ground(-31.2, 559.9) + .04)      # the stone bench under him is in tools/village_scene.gd
def in_yard(n, id, x, z, turn, y=None):          # a far place turned as tools/village_scene.gd turns it: metres to its right and to its front
    (x0, _, z0), (dx, dz, yaw) = W['places'][id], dict(old_bus=(0, 0, .6), pasture=(-20, 10, 0), telescope=(7, 0, 0)).get(id, (0, 0, 0)); c, s = math.cos(yaw), math.sin(yaw); put(n, x0 + dx + x * c + z * s, z0 + dz - x * s + z * c, turn if isinstance(turn, tuple) else math.degrees(yaw) + turn, y)
put('race_start', -89.6, 119.4, (-92.6, 131.)); put('race_start_bike', -89.6 - .62 * math.cos(math.radians(S['race_start'][3])), 119.4 + .62 * math.sin(math.radians(S['race_start'][3])), S['race_start'][3])
in_yard('bus_bench', 'old_bus', .3, 2.15, 180); in_yard('bus_bench_bike', 'old_bus', -2.2, 2.3, -90)      # the bench under him is Bus_bench below
in_yard('anju_scope', 'telescope', 2.6, 6.8, (527.2, -462.)); in_yard('anju_hill', 'flying_hill', -.6, 1.4, 0)
put('anju_chautari', -118.9 + 2.5 * math.cos(math.radians(140)), 47 + 2.5 * math.sin(math.radians(140)), (-118.9 + 9 * math.cos(math.radians(140)), 47 + 9 * math.sin(math.radians(140))), 58.74)
in_yard('honey_hut', 'honey_hut', 4.7, 3., -90); in_yard('honey_seat', 'honey_hut', 2.2, 1.2, 150); in_yard('honey_dry', 'honey_hut', 3.05, -2.2, 151); in_yard('honey_door', 'honey_hut', 1.9, -2.4, (-297., -564.4)); put('cliffs', -322.6, -640.2, (-330., -640.), 296.7)      # the lower end of the ledge
in_yard('pasture', 'pasture', 5.2, 4.4, (-160., -770.)); in_yard('pasture_dry', 'pasture', .2, .3, 90)
in_yard('yak_hut', 'yak_hut', 1.2, -1.9, 160); in_yard('yak_door', 'yak_hut', -2.2, -2.6, 0)
for i in range(8): put(f'rice_{i + 1}', *((-239.3 + 1.12 * i, 344.6 - .12 * i) if i < 4 else (-232. + .94 * (i - 4), 340.8)), 0, (79.9 if i < 4 else 78.2) - .07)      # two rows in the flooded field where you plant, and in the one below; their feet are in the mud
put('bus_wait', -115.6, 14.2, (-113., 28.))      # beside the lane: here a bus would stop
mx, my, mz = W['places']['market']
STALLS = dict(sell=(-4.4, -4.3, 40), seeds=(-5.6, 3.5, 109), animals=(-1.4, 6.9, 166), greens=(-1.1, -5.9, 3), cloth=(5.7, -4.1, -43), pots=(7.3, 0, -89), fruit=(3.3, 6.7, -160), snacks=(7.4, 4.6, -117))     # as in tools/village_scene.gd
def by(stall, lx, lz): x, z, yaw = STALLS[stall]; s, c = math.sin(math.radians(yaw)), math.cos(math.radians(yaw)); return mx + x + lx * c + lz * s, mz + z - lx * s + lz * c      # buyers stand at +lz
for n, at in dict(sell=(.1, -.55), seeds=(-.3, -.95), animals=(.6, 1.5), greens=(.1, -.9), cloth=(0, -.35), pots=(0, -1.2), fruit=(0, -.65), snacks=(0, -.3)).items(): put('stall_' + n, *by(n, *at), STALLS[n][2] + 180)
for n, stall, *at in (('greens_front', 'greens', -.6, 1.9), ('greens_front_2', 'greens', .6, 1.9), ('cloth_front', 'cloth', -.5, 1.7), ('pots_front', 'pots', .3, 1.7), ('fruit_front', 'fruit', .5, 1.7), ('snacks_front', 'snacks', 1.1, 1.7), ('snacks_bench', 'snacks', -.3, 1.75)): put(n, *by(stall, *at), STALLS[stall][2])
for stall, x in (('sell', -2.1), ('seeds', 2.1), ('animals', 2.3)): put(stall + '_side', *by(stall, x, .9), by(stall, 0, -.5))      # a friend stands beside the stall, never between you and the scales
put('market_kid', *by('snacks', -1.3, .6), by('snacks', 0, .5)); put('market_kid_2', *by('snacks', -1.9, 1.6), by('snacks', 0, .5)); put('market_tree', mx + .6, mz + 2.2, (mx - 1.2, mz + 6.), my + .3); put('market_tree_2', mx + .5, mz + 4., (mx + 1.5, mz + 4.4)); put('market_tree_3', mx + 1.5, mz + 4.4, (mx + .5, mz + 4.)); put('market_pen', mx - 2.7, mz + 5.6, (mx - 1.5, mz + 7.5))
for n in (0, 1, 2, 3, 4, 6, 7): q = n * math.pi / 4 + .39; put(f'evening_fire_{n + 1}', mx - 1.5 + 2 * math.sin(q), mz + .2 + 2 * math.cos(q), math.degrees(q))      # the low seats round the fire, as in tools/village_scene.gd; the sixth is yours
def at_home(id, x, z): a, b, h = home(id, z, x); dx, dz = dict(school=(-3., 1.3), forge=(-2.5, 2.)).get(id, (0, 0)); a, b = a + dx, b + dz; return a, b, math.degrees(h['yaw']), h['y'] + (.4 if z < 3.9 else 0)      # x to the right, z out of the front door; the porch is .4 high
def yard(n, id, x, z, turn): a, b, yaw, y = at_home(id, x, z); put(n, a, b, yaw + turn, y)
yard('potters_wheel', 'hari', 2.4, 4.75, 180); yard('loom', 'dolma', -2.2, 4.75, 180)
yard('school_board', 'school', -2.5, 6.7, 150); yard('school_1', 'school', -4.8, 8.45, 0); yard('school_2', 'school', -3.2, 8.45, 0); yard('school_3', 'school', -4.8, 9.8, 0); yard('school_4', 'school', -3.2, 9.8, 0); yard('school_porch', 'school', 1.6, 3.2, 90); yard('school_porch_1', 'school', -.2, 3.1, -80); yard('school_porch_2', 'school', -.2, 3.7, -100)
for id in ('forge', 'hajurba', 'hari', 'dolma', 'sarita', 'gopal', 'n1', 'n9', 'mill', 'ram', 'rajan', 'anju', 'empty1', 'empty2', 'empty3'):      # every home with one of ours in it: two seats on the bench, the floor beside the door, and before the firewood room to lie down
    w, d = HOMES[id].get('w', 8.4), HOMES[id].get('d', 5.2) / 2; yard(id, id, 0, d + .4, 0)      # and their door
    for i, (side, out) in enumerate(((-w * .27 + .35, .57), (-w * .27 + 1.05, .57), (1.35, .7), (w * .28 + .55, 1.))): yard(f'porch_{id}_{i + 1}', id, side, d + out, 180)
yard('rajan_bike', 'rajan', 2.6, 4.5, 90); yard('anju_yard', 'anju', 1.6, 5.2, 180); yard('school_stars', 'school', -5.7, 6.6, 200)
# the evening of the last lamp: round the small bed, with a way free from the door to it; the children sit in front
for who, x, z, *look in (('asha', 3.1, -6.3), ('pema', 2.5, -6.55), ('nima', 2.75, -3.3), ('maya', 2.25, -7.3), ('bir', 1.55, -7.5), ('hajurba', 3.0, -7.15), ('ram', 3.5, -7.75), ('kamala', 2.6, -8.1), ('rajan', 1.15, -8.3), ('lal', 3.2, -8.5), ('tashi', 1.9, -8.7),
    ('dolma', 4.5, -3.4), ('hari', 4.2, -2.75), ('sarita', 3.45, -2.55), ('anju', 2.75, -2.4), ('gopal', 2.0, -2.75), ('kanchha', 4.6, -4.2)): room('eve_' + who, x, z, (4.35, -4.95))
# the third night of Tihar: everybody at their own open door
for who, id, x, z in (('hajurba', 'hajurba', -.75, .55), ('asha', 'hajurba', .7, .75), ('bir', 'forge', .8, .6), ('hari', 'hari', .8, .6), ('dolma', 'dolma', -.8, .55), ('pema', 'dolma', .65, .8), ('sarita', 'sarita', .8, .6), ('gopal', 'gopal', -.8, .55), ('nima', 'gopal', .65, .8), ('ram', 'ram', .8, .6), ('kamala', 'mill', .8, .6), ('rajan', 'rajan', .8, .6), ('anju', 'anju', -.8, .6)): yard('open_' + who, id, x, HOMES[id].get('d', 5.2) / 2 + z, 180)
shop('open_maya', .9, .95, -90, 0.); in_yard('open_lal', 'honey_hut', 2.9, -1.6, 151); in_yard('open_tashi', 'yak_hut', -.9, -1.7, 180); put('open_kanchha', hx - .75, hz - 5.45, 90, floor)
# the sixth day: a half circle in the yard that looks at the front step, the children in front
front = ['asha', 'nima', 'pema']; middle = ['maya', 'bir', 'hajurba', 'ram', 'dolma', 'hari', 'sarita']; back = ['rajan', 'gopal', 'kamala', 'lal', 'anju', 'tashi']
for row, r, gap in ((front, 4.9, 27.), (middle, 6.6, 21.), (back, 8.1, 20.)):
    for i, who in enumerate(row): q = math.radians((i - (len(row) - 1) / 2) * gap); put('sixth_' + who, hx - 3. - r * math.cos(q), hz - 6.5 + r * math.sin(q), (hx - 2., hz - 6.5))
put('sixth_kanchha', hx - 2.6, hz - 5., 80)
# Pema: three small lamps lead home from the chautari (Lamps_for_Pema in tools/village_scene.gd); she waits before the first, and then beside whichever burns, looking for the next
lights = [(W['paths'][2][12], W['paths'][2][13]), (W['paths'][3][9], W['paths'][3][10]), (W['paths'][3][27], W['paths'][3][28])]; put('pema_wait', -121.6, 44.9, tuple(lights[0][0][0::2]))
for i in (0, 1): (ax, _, az), (bx, _, bz) = lights[i]; d = math.dist((ax, az), (bx, bz)); put(f'pema_light_{i + 1}', ax + (bx - ax) / d * .8, az + (bz - az) / d * .8, tuple(lights[i + 1][0][0::2]))
# and up to the kitchen: in at the door, through the hall, two flights of stairs, to the low stool behind the round table
inside = lambda x, y, storey: (hx + x, hy + (.5, 3.4, 6.3)[storey], hz - y)
flight = lambda s: [inside(7.6, 8.2, s), inside(7.6, 4.1, s), inside(6.53, 4.1, s), inside(6.53, 4.5, s), inside(6.53, 7.85, s + 1), inside(6.6, 8.3, s + 1)]
put('kitchen_side', hx + 1.55, hz - 9.05, (hx + 2.3, hz - 9.4), hy + 6.3, door + [inside(4.6, 8.2, 0), inside(6.4, 8.2, 0)] + flight(0) + flight(1) + [inside(4.6, 8.2, 2), inside(3.4, 7.9, 2), inside(1.5, 8.2, 2)])
# Holi: small groups round the pole of the festival ground
for who, x, z, turn in (('asha', -1.9, -3.9, 'nima'), ('nima', -.3, -4.6, 'asha'), ('maya', 2.6, -4.2, 'dolma'), ('dolma', 3.9, -5.2, 'maya'), ('bir', -3.5, -3.4, 'hajurba'), ('hajurba', -4.5, -2.7, 'bir'), ('sarita', -3.9, -5.6, 'pema'), ('pema', -5.1, -6.2, 'sarita'), ('hari', 1.2, -2.5, 'kamala'), ('kamala', 2.6, -2.1, 'hari'), ('gopal', -8.6, -5.4, 'ram'), ('ram', -9.7, -4., 'gopal')): S['holi_' + who] = (mx + 3 + x, None, mz + 17 + z, turn, ())
for n in [n for n in S if n.startswith('holi_')]: x, _, z, turn, _ = S[n]; S[n] = (x, ground(x, z), z, S['holi_' + turn][0:3:2], ())
for n in [n for n in S if n.startswith('holi_')]: x, y, z, look, _ = S[n]; S[n] = (x, y, z, to(x, z, *look), ())
# the bus of the ones who come home: they get off on its far side, walk round it, and stand with whoever waited for them
for n, z, end in (('bus_door', 121., 118.9), ('bus_door_2', 126.4, 128.5)): put(n, -94.7, z, 0, doors=[(x, ground(x, end), end) for x in (-92., -94.5)])
for who, x, z, *look in (('nima', -89.9, 121.2, -91., 121.6), ('sandeep', -90.9, 121.9, -90., 121.), ('suman', -91.1, 121., -89.9, 121.2), ('sagar', -90.5, 120.3, -90., 121.2), ('hari', -88.9, 123.2, -90.2, 123.1), ('kiran', -90.2, 123.1, -88.9, 123.2), ('dolma', -88.6, 122.1, -89.6, 122.4), ('pasang', -89.6, 122.4, -88.6, 122.1),
    ('maya', -89.8, 130.2, -91., 130.4), ('nirmala', -90.9, 130., -89.8, 130.2), ('sunita', -90.6, 131.1, -90., 130.2), ('gopal', -91.2, 119.3, -90.6, 121.4)): put('bus_' + who, x, z, tuple(look))
for who, x, z in (('nima', -91.1, 123.3), ('hari', -89.2, 123.2), ('dolma', -89.7, 122.3), ('maya', -90.2, 130.)): put('stop_' + who, x, z, (-92.5, 146.))      # before it comes they look up the road
yard('kiran_wheel', 'hari', 1.1, 5.9, -20); yard('kiran_porch', 'hari', -.75, 3.5, 180); yard('pasang_loom', 'dolma', -.8, 5.9, 20); yard('pasang_porch', 'dolma', 1.75, 3.5, 180)
for who, x, z, turn in (('sandeep', 1.6, 6.6, 70), ('suman', .3, 7.5, -10), ('sagar', -.8, 6.5, -80)): yard(who + '_yard', 'gopal', x, z, turn)
yard('mill_yard', 'mill', 2.2, 5.6, -110); yard('mill_grind', 'mill', -3.5, 7.3, 0); S['mill_dry'] = S.pop('porch_mill_3')      # Kamala's own place beside the door
for id in ('rajan', 'anju'): S[id + '_porch'] = S.pop(f'porch_{id}_1'); [S.pop(f'porch_{id}_{i}') for i in (2, 3, 4)]      # they live alone
yard('school_dry', 'school', 2.9, 3.3, 120)
for n, z in (('shared_bench', 118.8), ('shared_bench_2', 117.9)): put(n, -161.4, z, -90, 75.18)
put('garden_wall', 304.22, 139.35, 90, 81.66)
x, z = W['places']['water_spout'][0::2]; put('water_spout', x + 1.1, z, (x, z)); put('water_spout_2', x + 1.5, z + 1.3, (x + 1.1, z))
# where one may catch a glimpse of Kitler: ridges, a wall, the rail of a bridge and two stones, as high as they are built
for n, x, y, z in (('hajurba', -153.09, 75.86, 31.86), ('hari', -149.43, 76.78, 130.14), ('gopal', -111.87, 63.25, 184.21), ('sarita', -235.42, 94.66, 17.47), ('mill', -54.33, 46.39, 177.98), ('school', -255.08, 101.27, 67.2), ('forge', -110.56, 64.81, 75.34), ('tea', -125.7, 66.35, 18.2),
    ('rock', -179.1, 76.88, -39.1), ('market', -68.8, 49.02, 136.4), ('wood', W['cat_stone'][0], W['cat_stone'][1] + .84, W['cat_stone'][2])): S['glimpse_' + n] = (x, y, z, 0, ())
S['glimpse_bridge'] = (36., 37.6, 339.84, 0, [(x, ground(x, z), z) for x, z in ((14., 339.), (59., 336.4))])      # his two ways off it
x, y, z = W['cat_stone']; put('Cat_stone', x, z, (hx, hz), y + .84)                 # he sits on top of the stone (rock_2, placed by tools/village_scene.gd)

T = lambda x, y, z, a: 'Transform3D(%.5f, 0, %.5f, 0, 1, 0, %.5f, 0, %.5f, %.3f, %.3f, %.3f)' % (math.cos(math.radians(a)), math.sin(math.radians(a)), -math.sin(math.radians(a)), math.cos(math.radians(a)), x, y, z)
WHO = [('Kitler', 'kitler', None), ('Kanchha', 'kanchha', 'beside_front_door'), ('Hajurba', 'hajurba', 'roadside_board'), ('Maya', 'maya', 'tea_shop'), ('Bir', 'bir', 'anvil'), ('Asha', 'asha', 'chautari_dust')] + \
      [(n.capitalize(), n, None) for n in ('suntali', 'farmer', 'carrier', 'waterwoman', 'grandmother', 'buyer', 'nima', 'pema', 'sanu', 'hari', 'dolma', 'sarita', 'ram', 'gopal', 'rajan', 'kamala', 'anju', 'lal', 'tashi', 'bhupas')]
LIKE = dict(seedman=('farmer', 1.2), herder=('buyer', 1.6), clothier=('waterwoman', 2.6), potwoman=('grandmother', 2.), fruiterer=('carrier', 1.9), cook=('waterwoman', 3.6), shopper=('carrier', .6), trader=('farmer', 2.9), idler=('buyer', -2.4), porter=('carrier', -.5), homecomer=('farmer', 2.1), aunt=('grandmother', 3.6), basketwoman=('carrier', 3.2), boy=('nima', 0), terracer=('farmer', -.55), girl=('pema', 0),
    kiran=('traveller', 0), pasang=('traveller', 2.2), sandeep=('nima', 1.9), suman=('nima', -1.3), sagar=('nima', 3.1), nirmala=('carrier', 2.4), sunita=('waterwoman', 1.2))      # who: somebody else's body, how far the clothes are dyed
WHO += [(who.capitalize(), body, None) for who, (body, _) in LIKE.items()]
BEASTS = [('Cow', 'cow', -126.5, 40.5, 70), ('Goat1', 'goat', -147.2, -48.9, 40), ('Goat2', 'goat', -148.6, -50.6, 200), ('Goat3', 'goat', mx - 1.8, mz + 7.5, 200), ('Hen6', 'hen', mx - .9, mz + 7.8, 30), ('Hen1', 'hen', -117.2, 26.6, 0), ('Hen2', 'hen', -115.9, 28.2, 100), ('Hen3', 'hen', -118.2, 29.3, 200), ('Hen4', 'hen', -147.8, 30.3, 60), ('Hen5', 'hen', -146.4, 34.6, 160),
    ('Duck1', 'duck', px - 2, pz, 60), ('Duck2', 'duck', px + 1.6, pz + 1.2, 90), ('Crow1', 'crow', 333, 132, 30), ('Crow2', 'crow', -120.6, 51.2, 200)] + [(f'Sparrow{i + 1}', 'sparrow', x, z, i * 70) for i, (x, z) in enumerate(((318.6, 121), (319.4, 122.3), (320.2, 120.6), (318.2, 123.4), (-63.4, 126.2), (-64.8, 126.9), (-62.6, 127.4)))]
# Tashi's flock: five that are always there, and four that ran off and stand at these places until you call them
for i, (x, z, turn) in enumerate(((-247, -745, 200), (-262, -812, 120), (-255, -702, 20), (-335, -752, 250))): put(f'lost_sheep_{i + 1}', x, z, turn)
# at the small places beside the roads (data/roadside.json): kind of place, animal, metres to the right of its middle and towards the road, how far it walks
BESIDE = dict(goats=[('goat', -2.6, 3.0, 1.2), ('goat', 1.4, 3.2, 1.2)], buffalo=[('buffalo', -.4, 2.4, 1.)], farm=[('hen', -1.6, 4.9, .9), ('hen', .9, 5.2, .9)], harvest=[('sparrow', -.6, 2.4, .8), ('sparrow', .4, 2.9, .8), ('sparrow', 1.2, 2.6, .8)], hives=[], garden=[('sparrow', -3.4, 3., .6), ('sparrow', -2.6, 3.4, .6)], rest=[('sheep', -4.2, -2.4, 1.6), ('sheep', 3.8, -3.6, 1.6)]); ROAMS = {}
for o in json.load(open('data/roadside.json')):
    c, s = math.cos(math.radians(o['turn'])), math.sin(math.radians(o['turn']))
    for f, u, v, r in BESIDE.get(o['kind'], []): n = f'Road_{f}{len(ROAMS) + 1}'; ROAMS[n] = r; BEASTS.append((n, f, o['x'] + u * c + v * s, o['z'] - u * s + v * c, len(ROAMS) * 77 % 360))
BEASTS += [(f'Sheep{i + 1}', 'sheep', x, z, i * 77) for i, (x, z) in enumerate(((-203, -781), (-207, -775), (-199, -773), (-208, -787), (-202, -767)))] + [(f'Lost_sheep{i + 1}', 'sheep', x, z, i * 50) for i, (x, z) in enumerate(((-205, -770), (-210, -780), (-197, -778), (-211, -769)))]
# what can be yours, round the coop, the pond, the goat pen and the cow shed: kind, x, z, turn, how far it walks. No circle touches a wall (tests/people_test.gd)
YOURS = [('hen', 334.2, 121.4, 0, 1.8), ('hen', 335.4, 120.2, 120, 1.5), ('hen', 341.4, 123.4, 240, 1.6), ('hen', 342.4, 122.6, 60, 1.3), ('duck', 320.2, 140.6, 90, 1.5), ('duck', 318.9, 143.2, 60, 1.5), ('duck', 314.5, 137.6, 20, 1.2), ('goat', 345.6, 102.9, 80, 2.2), ('goat', 340.2, 102.4, 190, 2.), ('goat', 342.8, 99.6, 20, 2.),
    ('sheep', 343.6, 95.4, 60, 2.3), ('sheep', 340.8, 92.6, 150, 2.2), ('sheep', 345.6, 91.6, 280, 2.2), ('buffalo', 339., 112., 60, 1.4), ('buffalo', 339.6, 107.4, 200, 1.2)]
SMALL = dict(hen=.6, duck=.6, goat=.55, sheep=.55, buffalo=.55); OWN = {}
for i, (f, x, z, turn, r) in enumerate(YOURS): n = sum(k == f for k, *_ in YOURS[:i + 1]); OWN[f'Bought_{f}{n}'] = [f'owned = "{f}"', f'nth = {n}', f'roams = {r}'] + (['called = "the new duck"'] if f + str(n) == 'duck3' else []); BEASTS.append((f'Bought_{f}{n}', f, x, z, turn))
young = {k: a['young'] for k, a in json.load(open('data/farm.json', encoding='utf8'))['animals'].items()}
for f, small in SMALL.items(): _, x, z, turn, r = next(y for y in YOURS if y[0] == f); OWN['Young_' + f] = [f'owned = "{f}"', 'young = true', f'size = {small}', f'roams = {r}', f'called = "the {young[f]}"']; BEASTS.append(('Young_' + f, f, x, z, turn))
OWN['Cow'] = ['owned = "cow"', 'lamp = 16', 'called = "Dolma\'s cow"']; put('cow_shed', 344.3, 116.5, (340, 116.5))      # in the open half: you reach her from outside
TALL = dict(Boy=.9, Girl=.9, Sandeep=1.12, Sagar=.88)
TINT = {n: ('Color(0.62, 0.5, 0.42, 1)', 'Color(1, 1, 1, 1)', 'Color(0.8, 0.72, 0.66, 1)')[i % 3] for i, n in enumerate(ROAMS) if 'sparrow' not in n and 'buffalo' not in n}
TINT |= dict(Goat2='Color(0.62, 0.5, 0.42, 1)', Goat3='Color(0.8, 0.72, 0.66, 1)', Hen2='Color(1, 1, 1, 1)', Hen3='Color(0.42, 0.34, 0.34, 1)', Hen5='Color(1, 1, 1, 1)', Bought_hen2='Color(1, 1, 1, 1)', Bought_hen3='Color(0.42, 0.34, 0.34, 1)', Bought_goat2='Color(0.62, 0.5, 0.42, 1)', Bought_goat3='Color(0.8, 0.72, 0.66, 1)', Bought_hen4='Color(1, 1, 1, 1)', Bought_duck1='Color(0.74, 0.62, 0.48, 1)', Bought_duck2='Color(0.9, 0.8, 0.66, 1)', Bought_duck3='Color(0.62, 0.56, 0.5, 1)', Bought_sheep2='Color(0.72, 0.6, 0.5, 1)', Bought_sheep3='Color(0.86, 0.82, 0.78, 1)', Bought_buffalo2='Color(1.2, 1.1, 1.05, 1)', Young_hen='Color(1.0, 0.86, 0.42, 1)', Young_duck='Color(1.0, 0.86, 0.42, 1)', Young_buffalo='Color(1.35, 1.2, 1.1, 1)', Sheep2='Color(0.72, 0.6, 0.5, 1)', Sheep4='Color(0.86, 0.82, 0.78, 1)', Lost_sheep3='Color(0.8, 0.72, 0.64, 1)')
bx, by, bz, ba, _ = S['roadside_board']; c, s = math.cos(math.radians(ba)), math.sin(math.radians(ba)); put('dog_first', bx - 1.5 * c - .3 * s, bz + 1.5 * s - .3 * c, (a[0], a[2])); put('dog_village', -114.4, 49.4, (-117., 47.))
WHO += [('Dog', 'dog', 'dog_first')] + [(n, f, (x, py if f == 'duck' else ground(x, z), z, turn)) for n, f, x, z, turn in BEASTS]
files = sorted({f for _, f, _ in WHO} | {'wheel', 'loom', 'rajan_bike'}); out = ['[gd_scene format=3]', '[ext_resource type="Script" path="res://scripts/people/people.gd" id="s"]']
out += [f'[ext_resource type="PackedScene" path="res://scenes/people/{f}.tscn" id="{f}"]' for f in files]
out += ['[ext_resource type="PackedScene" path="res://art/models/village/stone_bench.glb" id="bench"]', '[ext_resource type="Script" path="res://scripts/interactable.gd" id="use"]', '[sub_resource type="CapsuleShape3D" id="use"]', 'radius = 0.3', 'height = 1.65', '[sub_resource type="SphereShape3D" id="wool"]', 'radius = 0.45']
m = open('scenes/moments.tscn', encoding='utf8').read(); out += [m[m.index('[sub_resource type="Gradient" id="fades"]'):m.index('[sub_resource type="LabelSettings" id="big"]')].strip()]      # the powder you throw
out += ['[node name="People" type="Node3D"]', 'script = ExtResource("s")', '[node name="Places" type="Node3D" parent="."]']
for n, (x, y, z, a, doors) in S.items():
    out += [f'[node name="{n}" type="Marker3D" parent="Places"]', 'transform = ' + T(x, y, z, a)]
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    for i, (dx, dy, dz) in enumerate(doors): u, v = dx - x, dz - z; out += [f'[node name="Door{i + 1}" type="Marker3D" parent="Places/{n}"]', 'position = Vector3(%.3f, %.3f, %.3f)' % (u * c - v * s, dy - y, u * s + v * c)]
for i, (name, f, at) in enumerate(WHO):
    x, y, z, a = (S[at][:4] if isinstance(at, str) else at) if at else (W['places']['market'][0] + i * 1.5, ground(W['places']['market'][0] + i * 1.5, W['places']['market'][2] + 6), W['places']['market'][2] + 6, 0)
    out += [f'[node name="{name}" parent="."' + (' node_paths=PackedStringArray("bike")' if name == 'Rajan' else '') + f' instance=ExtResource("{f}")]', 'transform = ' + T(x, y, z, a)] + (['bike = NodePath("../Rajans_bike")'] if name == 'Rajan' else []) + ([f'tint = {TINT[name]}'] if name in TINT else []) + ([f'who = "{name.lower()}"', f'dye = {LIKE[name.lower()][1]}'] if name.lower() in LIKE else []) + ([f'tall = {TALL[name]}'] if name in TALL else []) + (['roams = 0.7'] if name in ('Goat3', 'Hen6') else [f'roams = {ROAMS[name]}'] if name in ROAMS else []) + OWN.get(name, []) + ([f'number = {name[-1]}'] if name.startswith('Lost') else []) + (['size = 0.72'] if name == 'Sheep5' else [])
for name in ('Homecomer', 'Aunt', 'Basketwoman', 'Boy', 'Terracer', 'Girl'):     # the three families talk to you; the others who share a body do not
    out += [f'[node name="Use" type="Area3D" parent="{name}"]', 'script = ExtResource("use")', f'id = "talk_{name.lower()}"', f'[node name="Shape" type="CollisionShape3D" parent="{name}/Use"]', 'position = Vector3(0, 0.825, 0)', 'shape = SubResource("use")']
for i in range(1, 5): out += [f'[node name="Use" type="Area3D" parent="Lost_sheep{i}"]', 'script = ExtResource("use")', f'id = "sheep_{i}"', f'[node name="Shape" type="CollisionShape3D" parent="Lost_sheep{i}/Use"]', 'position = Vector3(0, 0.5, 0)', 'shape = SubResource("wool")']
for n, f, at in (('Wheel', 'wheel', 'potters_wheel'), ('Loom', 'loom', 'loom'), ('Rajans_bike', 'rajan_bike', 'rajan_bike'), ('Bus_bench', 'bench', 'bus_bench')): out += [f'[node name="{n}" parent="." instance=ExtResource("{f}")]', 'transform = ' + T(*S[at][:4])]
for i in (1, 2): out += [f'[node name="Powder{i}" type="CPUParticles3D" parent="."]', 'emitting = false', 'amount = 26', 'lifetime = 1.7', 'one_shot = true', 'explosiveness = 0.92', 'visibility_range_end = 45.0', 'mesh = SubResource("speck")', 'emission_shape = 1', 'emission_sphere_radius = 0.07', 'direction = Vector3(0, 1.1, -1)', 'spread = 24.0', 'gravity = Vector3(0, -1.1, 0)', 'initial_velocity_min = 1.0', 'initial_velocity_max = 2.6', 'damping_min = 1.6', 'damping_max = 2.4', 'scale_amount_min = 0.5', 'scale_amount_max = 1.3', 'scale_amount_curve = SubResource("grows")', 'color_ramp = SubResource("fades")', 'cast_shadow = 0']      # what the others throw at Holi
open('scenes/people.tscn', 'w', encoding='utf8', newline='\n').write('\n'.join(out) + '\n'); print(len(S), 'places,', len(WHO), 'living things')
