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
sky = material('sky', 'sky', 100, noise=tex('noise.png'))
water = material('water', 'water', 0, flow_map=tex('flow.png'), ripples=tex('ripples.png'))
def plant(name, **p): return material(name, 'plant', 0, **p)
trees = [plant(f'trees_{i}') for i in range(4)]; stones = [plant(f'stones_{i}', sway=0.0, small_ends=1.0 if i else 0.0) for i in range(2)]; ghost = plant('tree_shadow')
world = [ground, sky, water] + trees + stones
env = own('Environment', 'environment', background_mode=1, background_color='Color(0.1, 0.15, 0.2, 1)', ambient_light_source=2, ambient_light_color='Color(0.5, 0.45, 0.72, 1)', reflected_light_source=1, tonemap_mode=0)
quad = own('QuadMesh', 'whole_view', size='Vector2(2, 2)', material=sky)

node('World', 'Node3D', None)
node('Sky', 'Node3D', script=ext('Script', 'res://scripts/world/sky.gd'), materials='@materials')
node('Sun', 'DirectionalLight3D', 'Sky', shadow_enabled='true', shadow_bias=0.06, shadow_normal_bias=1.4, shadow_blur=1.2, directional_shadow_mode=1, directional_shadow_split_1=0.22, directional_shadow_max_distance=95.0, directional_shadow_blend_splits='true', directional_shadow_fade_start=0.75)
node('Environment', 'WorldEnvironment', 'Sky', environment=env)
node('Dome', 'MeshInstance3D', 'Sky', mesh=quad, cast_shadow=0, custom_aabb='AABB(-5000, -5000, -5000, 10000, 10000, 10000)', gi_mode=0)
node('Ground', 'Node3D', script=ext('Script', 'res://scripts/world/ground_mesh.gd'), material=ground)
node('Body', 'StaticBody3D', 'Ground', transform='Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -0.5, 0, -0.5)', collision_layer=1, collision_mask=0)
node('Shape', 'CollisionShape3D', 'Ground/Body')
node('Water', 'Node3D', script=ext('Script', 'res://scripts/world/water.gd'), material=water)
ints = lambda *a: f'PackedInt32Array({", ".join(map(str, a))})'; floats = lambda *a: f'PackedFloat32Array({", ".join(map(str, a))})'; words = lambda a: 'PackedStringArray(' + ', '.join(f'"{w}"' for w in a) + ')'; many = lambda a: f'Array[ShaderMaterial]([{", ".join(a)}])'
import nature
planted = ext('Script', 'res://scripts/world/planted.gd')
node('Trees', 'Node3D', script=planted, file='"trees"', kinds=words(nature.TREES), levels=many(trees), reach=floats(38, 105, 300, 0), squares=ints(1, 1, 4, 8), shadow=ghost, thickness=floats(.3, .32, .26, .62, .4, .34, .3, .9, .36))
node('Stones', 'Node3D', script=planted, file='"stones"', kinds=words(nature.STONES), levels=many(stones), reach=floats(45, 230), squares=ints(1, 4), thickness=floats(.5, .5, .5, .5, .5, .5, 0, 0, 0), tall=0.0, smallest=0.45)

text = '[gd_scene format=3]\n\n' + ''.join(f'[ext_resource type="{k}" path="{p}" id="{i + 1}"]\n' for i, (k, p) in enumerate(res)) + '\n' + ''.join(f'[sub_resource type="{k}" id="{n}"]\n' + ''.join(f'{a} = {b}\n' for a, b in p.items()) + '\n' for k, n, p in sub) + '\n\n'.join(nodes) + '\n'
open('scenes/world.tscn', 'w', newline='\n').write(text.replace('@materials', f'Array[ShaderMaterial]([{", ".join(world)}])')); print('scenes/world.tscn', len(nodes), 'nodes')
