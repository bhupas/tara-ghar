shader_type spatial;
// The round panes and dials of the old star years: dark glass by day, a faint breath of teal at night. Never gold and never bright: it is no lamp.
render_mode specular_schlick_ggx;
#include "res://shaders/air.gdshaderinc"
global uniform float night;
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.2;
	SPECULAR = 0.6;
	EMISSION = vec3(0.10, 0.62, 0.54) * mix(0.03, 0.14, night);
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}
