shader_type spatial;
// Rain in a box that travels with you: every quad is one drop, or one speck of a splash. Drops are placed in the world, so walking feels right.
// UV = corner (-1..1), UV2.x = its rank: drops with a higher rank than `rain` stay away, COLOR = where it starts; COLOR.a = 1 for specks
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
global uniform float wind;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float rain = 0.0;
uniform float flakes = 0.0;          // the same quads as slow snow, while it does not rain
uniform vec4 rooms[48];              // sixteen boxes nobody gets wet in: three rows each that turn a place into -1..1
const vec3 BOX = vec3(24.0, 13.0, 24.0);
varying float show;

void vertex() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz; vec3 p; vec3 along; float wide;
	if (COLOR.a < 0.5) {
		vec3 fall = flakes > 0.0 ? vec3(wind * 0.9, -(0.55 + 0.5 * UV2.y), wind * 0.4) : vec3(wind * 1.6, -(8.0 + 2.5 * UV2.x), wind * 0.7);
		p = eye + mod(COLOR.rgb * BOX + fall * TIME - eye, BOX) - BOX * vec3(0.5, 0.4, 0.5);
		along = normalize(fall) * (0.16 + 0.20 * UV2.y); wide = 0.0035;
		if (flakes > 0.0) { p.xz += 0.35 * vec2(sin(TIME * 0.9 + COLOR.r * 40.0), cos(TIME * 0.7 + COLOR.g * 40.0)); wide = 0.012 + 0.012 * COLOR.b; along = INV_VIEW_MATRIX[1].xyz * wide; }
	} else {
		float t = TIME * 2.6 + COLOR.b; float k = floor(t); float age = fract(t) * 0.38;
		vec2 h = fract(sin(vec2(COLOR.r * 91.7 + k * 0.731, COLOR.g * 53.3 + k * 1.137)) * 43758.5);
		p.xz = eye.xz + mod(h * BOX.xz * 0.7 - eye.xz, BOX.xz * 0.7) - BOX.xz * 0.35;
		p.y = textureLod(height_map, map_uv(p.xz), 0.0).r + 0.03 + 1.3 * age - 4.6 * age * age;
		float a = UV2.y * 6.28; p.xz += vec2(cos(a), sin(a)) * age * 0.5;
		along = vec3(0.0, 0.009, 0.0); wide = 0.008;
	}
	show = step(UV2.x, max(rain, flakes * step(COLOR.a, 0.5))) * step(textureLod(height_map, map_uv(p.xz), 0.0).r, p.y);
	for (int i = 0; i < 48; i += 3) {
		vec3 q = vec3(dot(rooms[i], vec4(p, 1.0)), dot(rooms[i + 1], vec4(p, 1.0)), dot(rooms[i + 2], vec4(p, 1.0)));
		if (rooms[i].w != 0.0 && all(lessThan(abs(q), vec3(1.0)))) show = 0.0;
	}
	float d = distance(p, eye);
	show *= smoothstep(0.4, 1.2, d) * smoothstep(12.0, 9.0, d);
	vec3 side = normalize(cross(along, p - eye)) * (wide + d * 0.0009);
	vec3 w = p + side * UV.x + along * UV.y;
	VERTEX = show > 0.0 ? (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz : vec3(0.0);
}

void fragment() {
	ALBEDO = mix(air_far.rgb, vec3(1.0), 0.25) * 1.15;
	ALPHA = flakes > 0.0 ? show * smoothstep(1.0, 0.6, length(UV)) * 0.9 : show * (COLOR.a > 0.5 ? 0.55 : 0.34 * (1.0 - UV.y * UV.y));
}
