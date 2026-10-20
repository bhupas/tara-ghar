shader_type spatial;
// Soft shapes that always face you: spray under the falls, and strands of mist over the river and the fields.
// VERTEX = middle, UV = corner, UV2 = half width and height, COLOR = own phase, metres it rises / 20, lives per second
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
global uniform float night;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float strand = 0.0;          // 1: mist that only drifts
uniform float mist = 1.0;
varying vec3 w;
varying float show;

void vertex() {
	float age = strand > 0.5 ? 0.5 : fract(TIME * COLOR.b + COLOR.r);
	vec3 c = VERTEX + vec3(0.0, age * COLOR.g * 20.0, age * 3.0 * (1.0 - strand));
	c.xz += strand * 14.0 * vec2(sin(TIME * 0.03 + COLOR.r * 6.28), cos(TIME * 0.023 + COLOR.r * 6.28));
	float grow = mix(0.45, 1.0, sqrt(age));
	vec3 up = strand > 0.5 ? vec3(0.0, 1.0, 0.0) : INV_VIEW_MATRIX[1].xyz;
	w = c + (INV_VIEW_MATRIX[0].xyz * UV.x * UV2.x + up * UV.y * UV2.y) * grow;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	show = strand > 0.5 ? mist : sin(age * PI);
	if (show < 0.004) VERTEX = vec3(0.0);
}

void fragment() {
	float n = texture(noise, UV * vec2(0.28, 0.16) + COLOR.r * 7.0 + TIME * 0.006 * (1.0 + 4.0 * (1.0 - strand))).r - 0.5;
	float a = smoothstep(1.0, 0.45, length(UV) + n * 1.3);
	float ground = w.y - textureLod(height_map, map_uv(w.xz), 0.0).r;
	ALBEDO = mix(air_far.rgb, vec3(0.95), 0.45 * (1.0 - night));
	ALPHA = a * show * smoothstep(0.0, UV2.y * 0.55, ground) * mix(0.42, 0.55 * smoothstep(12.0, 70.0, -VERTEX.z), strand);
	FOG = air(VERTEX, INV_VIEW_MATRIX) * vec4(1.0, 1.0, 1.0, 0.8);
}
