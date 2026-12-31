"""Writes scenes/world.tscn. Everything it writes is a plain node that can be moved in the editor;
run it again only if you want to start over."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
res, sub, nodes = [], [], []
def ext(kind, path):
    for i, (k, p) in enumerate(res):
        if p == path: return f'ExtResource("{i + 1}")'
    res.append((kind, path)); return f'ExtResource("{len(res)}")'
def own(kind, name, **p): sub.append((kind, name, p)); return f'SubResource("{name}")'
def node(name, kind=None, parent='.', **p):
    inst = p.pop('instance', None); head = f'[node name="{name}"' + (f' type="{kind}"' if kind else '') + (f' parent="{parent}"' if parent else '') + (f' instance={inst}' if inst else '') + ']'
    nodes.append(head + ''.join(f'\n{k} = {v}' for k, v in p.items()))
tex = lambda f: ext('Texture2D', 'res://art/nature/' + f)
def material(name, shader, priority=0, **p):
    return own('ShaderMaterial', name, shader=ext('Shader', f'res://shaders/world/{shader}.gdshader'), render_priority=priority, **{'shader_parameter/' + k: v for k, v in p.items()})

ground = material('ground', 'ground', 10, colour_map=tex('colour.png'), bump_map=tex('bumps.png'), way_map=tex('way.png'), kinds_map=ext('Texture2D', 'res://art/ground/kinds.png'),
                  detail=ext('Texture2DArray', 'res://art/nature/ground_detail.webp'), noise=tex('noise.png'))
sky = material('sky', 'sky', -100, noise=tex('noise.png'))
water = material('water', 'water', 0, flow_map=tex('flow.png'), ripples=tex('ripples.png'))
falling = material('waterfall', 'fall', 1, noise=tex('noise.png')); spray = material('spray', 'puff', 2, noise=tex('noise.png')); mist = material('mist', 'puff', 3, noise=tex('noise.png'), strand=1.0)
rain = material('rain', 'rain', 4); butterfly = material('butterfly', 'butterfly'); peaks = material('far_peaks', 'far', 90)
def plant(name, **p): return material(name, 'plant', 0, **p)
trees = [plant(f'trees_{i}') for i in range(5)]; stones = [plant(f'stones_{i}', sway=0.0, small_ends=1.0 if i else 0.0) for i in range(2)]; ghost = plant('tree_shadow')
maps = dict(colour_map=tex('colour.png'), kinds_map=ext('Texture2D', 'res://art/ground/kinds.png'), way_map=tex('way.png'), bump_map=tex('bumps.png'), noise=tex('noise.png'))
# name: shape, plants on a square metre, reach, tile, then where it grows: meadow, forest, field, beside ways
CARPETS = {'Grass': ('grass', 7.5, 40., 8., dict(likes='Vector4(1, 0.34, 1, 0.8)')),
           'Ferns': ('fern', .55, 48., 12., dict(thinnest=.45, likes='Vector4(0.05, 0.75, 0, 0.35)', patches='Vector2(0.46, 1)', patch_size=.031, ground_colour=0.0, size=1.15, room=1.45, bends='Vector4(0.15, 0.33, 1, 2)')),
           'Flowers': ('flower', .95, 38., 12., dict(thinnest=.4, likes='Vector4(0.9, 0.12, 0, 1)', patches='Vector2(0.45, 1)', patch_size=.043, ground_colour=0.0, size=1.12, bends='Vector4(0.15, 0.33, 1, 2)', petal_a='Color(1, 0.72, 0.2, 1)', petal_b='Color(0.98, 0.93, 0.86, 1)')),
           'Violets': ('flower', .5, 30., 16., dict(thinnest=.4, likes='Vector4(0.45, 0.6, 0, 0.8)', patches='Vector2(0.49, 1)', patch_size=.057, ground_colour=0.0, bends='Vector4(0.15, 0.33, 1, 2)', size=.95, petal_a='Color(0.72, 0.5, 0.86, 1)', petal_b='Color(0.95, 0.55, 0.62, 1)')),
           'Bushes': ('bush', .045, 180., 32., dict(thinnest=.8, spread=.006, bends='Vector4(0.03, 0.075, 0.08, 0.24)', likes='Vector4(0.35, 0.8, 0, 0.45)', patches='Vector2(0.40, 1)', patch_size=.017, ground_colour=0.0, size=1.25, room=1.75)),
           'Mushrooms': ('mushroom', .22, 18., 16., dict(thinnest=.35, likes='Vector4(0, 0.7, 0, 0)', patches='Vector2(0.55, 1)', patch_size=.09, ground_colour=0.0)),
           'Clover': ('clover', 1.6, 16., 16., dict(thinnest=.35, likes='Vector4(0.25, 0.3, 0, 1)', patches='Vector2(0.48, 1)', patch_size=.07, ground_colour=0.0))}
carpets = {n: material(n.lower(), 'carpet', 0, **maps, **c[4]) for n, c in CARPETS.items()}
world = [ground, sky, water, falling, spray, mist, rain, peaks] + trees + stones + list(carpets.values())
env = own('Environment', 'environment', background_mode=1, background_color='Color(0.1, 0.15, 0.2, 1)', ambient_light_source=2, ambient_light_color='Color(0.5, 0.45, 0.72, 1)', reflected_light_source=1, tonemap_mode=0)
quad = own('QuadMesh', 'whole_view', size='Vector2(2, 2)', material=sky)

node('World', 'Node3D', None)
node('Sky', 'Node3D', script=ext('Script', 'res://scripts/world/sky.gd'), materials='@materials')
node('Sun', 'DirectionalLight3D', 'Sky', shadow_enabled='true', shadow_bias=0.06, shadow_normal_bias=1.4, shadow_blur=0.6, directional_shadow_mode=0, directional_shadow_max_distance=75.0, directional_shadow_fade_start=0.7)
node('Environment', 'WorldEnvironment', 'Sky', environment=env)
node('Dome', 'MeshInstance3D', 'Sky', mesh=quad, cast_shadow=0, custom_aabb='AABB(-5000, -5000, -5000, 10000, 10000, 10000)', gi_mode=0)
every = 'AABB(-5000, -5000, -5000, 10000, 10000, 10000)'
for name, script, paint in (('FarPeaks', 'far_peaks', peaks), ('Mist', 'mist', mist), ('Rain', 'rain', rain)): node(name, 'MeshInstance3D', 'Sky', script=ext('Script', f'res://scripts/world/{script}.gd'), material_override=paint, cast_shadow=0, custom_aabb=every)
node('Ground', 'Node3D', script=ext('Script', 'res://scripts/world/ground_mesh.gd'), material=ground)
node('Body', 'StaticBody3D', 'Ground', transform='Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -0.5, 0, -0.5)', collision_layer=1, collision_mask=0)
node('Shape', 'CollisionShape3D', 'Ground/Body')
node('Water', 'Node3D', script=ext('Script', 'res://scripts/world/water.gd'), material=water, falling=falling, spray=spray)
ints = lambda *a: f'PackedInt32Array({", ".join(map(str, a))})'; floats = lambda *a: f'PackedFloat32Array({", ".join(map(str, a))})'; words = lambda a: 'PackedStringArray(' + ', '.join(f'"{w}"' for w in a) + ')'; many = lambda a: f'Array[ShaderMaterial]([{", ".join(a)}])'
import nature
planted = ext('Script', 'res://scripts/world/planted.gd')
node('Trees', 'Node3D', script=planted, file='"trees"', kinds=words(nature.TREES), levels=many(trees), reach=floats(42, 70, 110, 200, 0), squares=ints(1, 1, 2, 4, 8), shadow=ghost, thickness=floats(.3, .32, .26, .62, .4, .34, .3, .9, .36))
node('Stones', 'Node3D', script=planted, file='"stones"', kinds=words(nature.STONES), levels=many(stones), reach=floats(32, 190), squares=ints(1, 4), thickness=floats(.5, .5, .5, .5, .5, .5, 0, 0, 0), tall=0.0, smallest=0.45)
node('Plants', 'Node3D')
node('Butterflies', 'MultiMeshInstance3D', script=ext('Script', 'res://scripts/world/butterflies.gd'), material_override=butterfly, cast_shadow=0)
node('Season', 'Node', script=ext('Script', 'res://scripts/world/season.gd'))
node('Kite', instance=ext('PackedScene', 'res://scenes/kite.tscn'), transform='Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -500, 173.157, 233)')
node('Swing', instance=ext('PackedScene', 'res://scenes/swing.tscn'), transform='Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -350.5, 132.83, 213)')
node('Paraglider', instance=ext('PackedScene', 'res://scenes/paraglider.tscn'), transform='Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -646, 227.129, 80)')
for n, (shape, per, far, tile, _) in CARPETS.items(): node(n, 'Node3D', 'Plants', script=ext('Script', 'res://scripts/world/carpet.gd'), plant=f'"{shape}"', material=carpets[n], per_metre=per, reach=far, tile=tile, **({'wide': 1.25} if n == 'Grass' else {'steps': floats(0.0, .08, .25), 'swaps': floats(.08, .25)} if n == 'Bushes' else {'swaps': floats(.35)} if n in ('Ferns', 'Flowers', 'Violets') else {}))

text = '[gd_scene format=3]\n\n' + ''.join(f'[ext_resource type="{k}" path="{p}" id="{i + 1}"]\n' for i, (k, p) in enumerate(res)) + '\n' + ''.join(f'[sub_resource type="{k}" id="{n}"]\n' + ''.join(f'{a} = {b}\n' for a, b in p.items()) + '\n' for k, n, p in sub) + '\n\n'.join(nodes) + '\n'
open('scenes/world.tscn', 'w', newline='\n').write(text.replace('@materials', f'Array[ShaderMaterial]([{", ".join(world)}])')); print('scenes/world.tscn', len(nodes), 'nodes')
