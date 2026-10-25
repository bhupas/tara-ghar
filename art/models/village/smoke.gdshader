shader_type spatial;
// Kitchen smoke: a handful of soft cards that rise, spread and fade. No particles, one draw.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
global uniform float wind;
global uniform float night;
uniform float strength = 0.0;
varying float a;
varying vec3 seen;
void vertex() {
	float t = fract(TIME * 0.055 + COLOR.r);
	vec3 up = vec3(0.6 + 2.6 * wind, 7.0, 0.5) * t + vec3(sin(t * 9.0 + COLOR.r * 6.0), 0.0, cos(t * 7.0)) * 0.35 * t;
	vec3 mid = (VIEW_MATRIX * MODEL_MATRIX * vec4(up, 1.0)).xyz;
	seen = mid;
	POSITION = PROJECTION_MATRIX * vec4(mid + vec3((UV * 2.0 - 1.0) * (0.25 + 1.5 * t), 0.0), 1.0);
	a = strength * smoothstep(0.0, 0.12, t) * pow(1.0 - t, 1.4);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.62, 0.65, 0.70) * (1.0 - 0.85 * night);
	ALPHA = a * 0.34 * smoothstep(1.0, 0.1, r);
	FOG = air(seen, INV_VIEW_MATRIX);
}
