shader_type spatial;
// Paw prints: each one grows in when you come near, so a trail of 140 metres is one node and nothing pops.
render_mode shadows_disabled;
#include "res://shaders/air.gdshaderinc"
instance uniform float there = 1.0;         // 0: gone, scripts/village/trails.gd
void vertex() {
	VERTEX *= there * (1.0 - smoothstep(19.0, 26.0, distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD)));
	// drawn as if it lay 0.35 m nearer to the eye: a trail one can read also where grass stands over it
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 near = PROJECTION_MATRIX * vec4(seen.xyz * (1.0 - 0.35 / max(length(seen.xyz), 0.7)), 1.0);
	POSITION = PROJECTION_MATRIX * seen;
	POSITION.z = near.z / near.w * POSITION.w;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}
