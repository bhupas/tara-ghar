shader_type spatial;
// A butterfly: two wings that beat, glide and beat again, on a wandering way round the flower it lives at (scripts/world/butterflies.gd).
render_mode world_vertex_coords, cull_disabled, specular_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float awake = 1.0;

vec3 way(vec4 dice, vec2 home, float t) {
	vec2 at = home + vec2(sin(t * 0.61) * 1.9 + sin(t * 1.7 + dice.x * 9.0) * 0.6, cos(t * 0.47) * 1.9 + cos(t * 1.9 + dice.y * 9.0) * 0.6);
	return vec3(at.x, textureLod(height_map, map_uv(at), 0.0).r + 0.75 + 0.35 * sin(t * 0.8 + dice.y * 6.0) + 0.12 * sin(t * 5.3), at.y);
}

void vertex() {
	vec4 dice = INSTANCE_CUSTOM; vec2 home = MODEL_MATRIX[3].xz;
	float t = TIME * mix(0.7, 1.1, dice.z) + dice.x * 200.0;
	vec3 at = way(dice, home, t); vec3 ahead = way(dice, home, t + 0.12) - at;
	float show = smoothstep(17.0, 10.0, distance(at, MAIN_CAM_INV_VIEW_MATRIX[3].xyz)) * awake * dice.w;          // it shrinks away long before its square is left behind
	float beat = mix(0.25, sin(TIME * mix(17.0, 23.0, dice.z) + dice.x * 6.3), smoothstep(-0.5, 0.0, sin(t * 1.3 + dice.y * 6.0)));
	float lift = 0.35 + 0.95 * beat; vec3 v = vec3(UV.x * cos(lift), abs(UV.x) * sin(lift), UV2.x);
	float turn = atan(-ahead.x, -ahead.z); float c = cos(turn); float s = sin(turn);
	v = vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z);
	VERTEX = at + v * 0.062 * mix(0.8, 1.15, dice.y) * show;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = COLOR.rgb * COLOR.rgb * mix(1.0, 0.16, smoothstep(0.78, 0.84, UV.y));          // dark tips
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	EMISSION = ALBEDO * 0.18;
}

void light() { DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR * 0.31831; }
