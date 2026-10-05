shader_type spatial;
// Leaves, straw, prayer flags and laundry of the village: both sides show, light comes through, the wind moves them.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/air.gdshaderinc"
global uniform float wet;
global uniform float wind;
uniform float sway = 0.05;                  // metres at a light wind
uniform float pace = 1.6;
uniform float through : hint_range(0, 1) = 0.5;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * pace + w.x * 0.7 + w.z * 0.9;
	float k = sway * (0.35 + wind * 1.8) * clamp(VERTEX.y * 1.4, 0.0, 1.0);
	VERTEX += vec3(sin(t) + 0.5 * sin(t * 2.7 + w.y * 3.0), 0.35 * sin(t * 1.9 + w.x * 2.0), cos(t * 0.8 + w.y)) * k;
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = COLOR.rgb * mix(vec3(0.50, 0.54, 0.74), vec3(1.0), COLOR.a) * mix(1.0, 0.7, wet);
	BACKLIGHT = COLOR.rgb * through;
	ROUGHNESS = 0.95;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.2;
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}
