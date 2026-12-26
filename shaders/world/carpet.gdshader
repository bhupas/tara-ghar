shader_type spatial;
// Grass, crops, ferns, flowers: the same small tile of plants is laid round the camera again and again, and every plant decides here,
// from the painted maps under its foot, whether it grows, how tall and in what colour. Far plants have the
// colour and the light of the ground they stand on, so you do not see them come, and the simple shape bends into the fine one as you come near.
render_mode world_vertex_coords, cull_disabled, specular_disabled;
#include "common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
global uniform float wet;
global uniform float wind;
global uniform vec3 player_pos;
global uniform ivec4 dug;                         // the squares of the field beside the house that are dug, 30 in each number (scripts/village/field.gd)
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D colour_map : source_color, filter_linear, repeat_disable;
uniform sampler2D kinds_map : filter_linear, repeat_disable;
uniform sampler2D way_map : filter_linear, repeat_disable;
uniform sampler2D bump_map : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float reach = 40.0;
uniform vec4 likes = vec4(1.0, 0.4, 1.0, 0.3);     // how much it grows on: meadow, forest floor, field, beside roads and paths
uniform vec2 patches = vec2(0.0, 1.0);             // grows where the slow noise is between these
uniform float patch_size = 0.02;
uniform float top = 9999.0;                        // metres above the sea: higher up none grow
uniform float ground_colour = 1.0;                 // 1: painted like the ground it stands on
uniform float size = 1.0;
uniform float thinnest = 0.16;                     // the last of the plants ends at this share of the reach: high for what is big enough to be seen coming
uniform float spread = 0.022;                      // how much wider it gets with every metre
uniform vec4 bends = vec4(0.07, 0.17, 1.0, 2.0);   // shares of the reach between which the finest shape bends into the second, and the second into the third (carpet.gd swaps them just after)
uniform float room = 0.95;                         // metres its root keeps from a path; walls and floors count as .6 m nearer (tools/nature.py)
uniform vec3 petal_a : source_color = vec3(1.0, 0.85, 0.35);
uniform vec3 petal_b : source_color = vec3(1.0, 0.95, 0.88);
uniform vec4 leaf = vec4(0.0);                     // the colour of the season for what is not painted like the ground, how much of it
uniform float rows = 0.0;                          // 1: rice stands in the water in rows
varying vec3 tint;
varying float sun;
varying vec4 haze;                                 // worked out per corner: leaves are too small to show the difference

float dice(vec2 p) { return fract(sin(dot(floor(p * 16.0), vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	vec2 uv = map_uv(root);
	vec4 kind = textureLod(kinds_map, uv, 0.0);
	vec4 way = textureLod(way_map, uv, 0.0);
	if (rows > 0.5 && kind.r > 0.5) root.x = floor(root.x * 2.5 + 0.5) * 0.4;
	float r1 = dice(root); float r2 = dice(root + 31.7);
	float road = road_from(way_map, uv, way.r); float path = way.g * 6.0;
	float beside = max(smoothstep(6.0, 3.6, road), smoothstep(3.6, 1.4, path));
	float slow = textureLod(noise, root * patch_size, 0.0).g;
	float grows = mix(mix(likes.x, likes.y, kind.b), likes.z * step(0.1, way.a), kind.r);
	grows = max(grows, likes.w * beside * (1.0 - kind.r)) * smoothstep(patches.x - 0.03, patches.x + 0.03, slow) * smoothstep(patches.y + 0.03, patches.y - 0.03, slow);
	grows *= step(2.7 + 0.5 * r2, road) * step(room + 0.35 * r2, path) * step(way.b, 0.35);
	ivec2 q = ivec2(floor(root - vec2(311.0, 92.0)));
	if (q.x >= 0 && q.y >= 0 && q.x < 12 && q.y < 10) {
		int n = q.y * 12 + q.x; ivec4 part = dug * ivec4(equal(ivec4(n / 30), ivec4(0, 1, 2, 3)));          // some drivers cannot look up dug[n / 30]
		grows *= 1.0 - float(((part.x + part.y + part.z + part.w) >> (n % 30)) & 1);
	}
	vec2 b = textureLod(bump_map, uv, 0.0).rg * 2.0 - 1.0;
	grows *= step(dot(b, b), 0.42);                                                    // nothing holds on to a rock wall
	float tall = mix(mix(0.75, 1.35, slow), way.a * 2.6, kind.r * step(0.5, ground_colour)) * mix(0.75, 1.25, r2);
	tall *= mix(1.0, 0.65, beside);
	float snow = way.b < 0.35 ? way.b * 4.0 : 0.0;                                       // under snow little looks out (scripts/world/season.gd)
	grows *= 1.0 - max(kind.a, min(snow * 2.5, 1.0)) * (1.0 - ground_colour);            // only grass looks out of snow, and only grass grows up at the pass
	grows *= 1.0 - snow; tall *= 1.0 - 0.3 * snow;
	float ground = textureLod(height_map, uv, 0.0).r; grows *= smoothstep(top, top - 25.0, ground);
	float d = distance(vec3(root.x, ground, root.y), MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float end = reach * mix(1.0, thinnest, pow(INSTANCE_CUSTOM.r, 0.35));                    // the tile thins out evenly
	float show = smoothstep(end, end * 0.35, d) * step(r1 + 0.004, grows);                           // never where nothing grows, even if r1 is 0
	if (show <= 0.0) VERTEX = MODEL_MATRIX[3].xyz;                                       // most places grow nothing: nothing more to work out
	else {
	vec2 span = INSTANCE_CUSTOM.g < 0.5 ? bends.xy : bends.zw; float bent = smoothstep(span.x, span.y, d / reach);
	float own = smoothstep(end * 0.95, end * 0.4, d);                                    // 0: looks like the ground, 1: like itself
	mat3 turned = mat3(MODEL_MATRIX);
	vec3 v = mix(VERTEX - MODEL_MATRIX[3].xyz, turned * CUSTOM0.xyz, bent) * vec3(1.0 + d * spread, 1.0, 1.0 + d * spread) * size * mix(1.0, tall, 0.85) * show;
	vec3 world = vec3(root.x + v.x, 0.0, root.y + v.z);
	world.y = textureLod(height_map, map_uv(world.xz), 0.0).r + v.y;
	float t = TIME * 1.7 + root.x * 0.35 + root.y * 0.22;
	float gust = textureLod(noise, root * 0.012 - vec2(TIME * 0.035, TIME * 0.02), 0.0).r;
	world.xz += vec2(sin(t) + 0.7, 0.6 * cos(t * 0.8)) * wind * (0.10 + 0.55 * smoothstep(0.4, 0.7, gust)) * v.y;
	vec2 step_ = world.xz - player_pos.xz;                                           // it bends away from your feet
	world.xz += normalize(step_ + 0.001) * smoothstep(0.7, 0.1, length(step_)) * v.y * 0.5 * smoothstep(3.0, 1.0, abs(player_pos.y - world.y));
	VERTEX = world;
	haze = air((VIEW_MATRIX * vec4(world, 1.0)).xyz, INV_VIEW_MATRIX);
	vec3 mine = mix(COLOR.rgb, next_colour(CUSTOM0.w), bent); mine *= mine;
	mine = mix(mine, leaf.rgb * dot(mine, vec3(0.3, 0.6, 0.1)) * 3.4, leaf.a * (1.0 - ground_colour) * step(COLOR.r, COLOR.g));
	vec4 base = textureLod(colour_map, uv, 0.0); vec3 under = base.rgb;
	tint = mix(mine, mine * 1.25 * under, ground_colour) * mix(0.88, 1.12, r2);
	tint = mix(tint, mix(petal_a, petal_b, step(0.5, dice(floor(root * 0.35) + 0.5))), UV.y);
	NORMAL = normalize(mix(normalize(vec3(b.x, 1.0, b.y)), mix(NORMAL, turned * CUSTOM1.xyz, bent), 1.0 - ground_colour * 0.9));
	vec3 flat_ = vec3(b.x, sqrt(max(1.0 - dot(b, b), 0.02)), b.y);                       // from here on as in ground.gdshader
	tint = mix(under, tint, own); NORMAL = mix(flat_, NORMAL, own);
	UV.x = mix(mix(0.35, 1.0, base.a) * (0.72 + 0.28 * flat_.y), mix(UV.x, CUSTOM1.w, bent), own);
	sun = sun_over_hills(root);
	}
}

void fragment() {
	ALBEDO = tint * mix(1.0, 0.72, wet);
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);          // leaves are lit like the ground they grow from, on both sides
	AO = UV.x;
	FOG = haze;
}

void light() { DIFFUSE_LIGHT += painted(dot(NORMAL, LIGHT)) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR * 0.31831; }
