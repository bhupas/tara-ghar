shader_type spatial;
// The rope of the ropeway: a ribbon that always faces you. NORMAL is the way it runs, UV.x its two edges.
// Far away it stays one point of the picture wide and fades instead, or it would break up into dots that flicker.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/air.gdshaderinc"
global uniform float night;
const float THICK = 0.07;
varying float solid;
void vertex() {
	vec3 to = CAMERA_POSITION_WORLD - VERTEX;
	float point = length(to) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float wide = max(THICK, point * 1.3);
	solid = max(THICK / wide, 0.3);
	VERTEX += normalize(cross(NORMAL, to)) * UV.x * wide * 0.5;
}
void fragment() {
	ALBEDO = mix(vec3(0.10, 0.075, 0.06), vec3(0.012, 0.018, 0.028), night);
	ALPHA = solid;
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}
