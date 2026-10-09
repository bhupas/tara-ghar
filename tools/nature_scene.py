"""Writes scenes/world.tscn. Everything it writes is a plain node that can be moved in the editor;
run it again only if you want to start over."""
import json, sys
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
                  detail=ext('Texture2DArray', 'res://art/nature/ground_detail.webp'), detail_bump=ext('Texture2DArray', 'res://art/nature/ground_bump.webp'), noise=tex('noise.png'))
sky = material('sky', 'sky', 100, noise=tex('noise.png')); soft = material('sky_light', 'sky_light')
water = material('water', 'water', 0, flow_map=tex('flow.png'), ripples=tex('ripples.png'))
world = [ground, sky, water]
env = own('Environment', 'environment', background_mode=1, background_color='Color(0.02, 0.03, 0.05, 1)', sky=own('Sky', 'soft_sky', sky_material=soft, radiance_size=1, process_mode=1), ambient_light_source=3, reflected_light_source=2,
          tonemap_mode=4, tonemap_exposure=1.25, fog_enabled='true', fog_density=0.0005, fog_sun_scatter=0.08, fog_aerial_perspective=0.0, fog_sky_affect=0.0)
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

text = '[gd_scene format=3]\n\n' + ''.join(f'[ext_resource type="{k}" path="{p}" id="{i + 1}"]\n' for i, (k, p) in enumerate(res)) + '\n' + ''.join(f'[sub_resource type="{k}" id="{n}"]\n' + ''.join(f'{a} = {b}\n' for a, b in p.items()) + '\n' for k, n, p in sub) + '\n\n'.join(nodes) + '\n'
open('scenes/world.tscn', 'w', newline='\n').write(text.replace('@materials', f'Array[ShaderMaterial]([{", ".join(world)}])')); print('scenes/world.tscn', len(nodes), 'nodes')
