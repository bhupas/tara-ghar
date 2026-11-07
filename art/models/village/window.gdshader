shader_type spatial;
// Window glass. Dark by day; lamplight behind it from dusk until its people go to bed, each window at its own time.
// A home sleeps in the dark until its own lamp burns (awake). Vertex colour: red = when, green = how bright, blue 1 = nobody lives here. village.gd keeps `hour` up to date.
render_mode specular_schlick_ggx;
#include "res://shaders/air.gdshaderinc"
global uniform float night;
uniform float hour = 12.0;
uniform vec3 lamplight : source_color = vec3(1.0, 0.55, 0.2);
instance uniform float awake = 1.0;
varying float on;
void vertex() {
	float bed = 20.0 + 3.0 * COLOR.r;
	float evening = smoothstep(0.05 + 0.5 * COLOR.r, 0.2 + 0.5 * COLOR.r, night) * step(12.0, hour) * (1.0 - smoothstep(bed, bed + 0.08, hour));
	float up = 4.8 + 0.8 * fract(COLOR.r * 7.0);
	float morning = step(0.4, fract(COLOR.r * 3.0)) * smoothstep(up, up + 0.05, hour) * step(hour, 12.0) * smoothstep(0.1, 0.3, night);
	on = max(evening, morning) * (1.0 - step(0.5, COLOR.b)) * COLOR.g * mix(0.05, 1.0, awake);
}
void fragment() {
	ALBEDO = vec3(0.030, 0.034, 0.052);
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
	EMISSION = lamplight * on * mix(1.1, 3.0, smoothstep(30.0, 250.0, length(VERTEX)));      // a far window is still a small light
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}
