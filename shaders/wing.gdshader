shader_type spatial;
// Thin cloth with the sun behind it, sewn from cells: the wing of Flying hill. Also its lines, and the birds that circle in warm air.
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform float cloth = 1.0;                   // 1: light shines through and it ripples
uniform float circles = 0.0;                 // metres a bird stays away from the middle of its circle
instance uniform float phase = 0.0;
instance uniform float full = 1.0;           // 1: full of wind, 0: it lies in the grass

void vertex() {
	if (cloth > 0.5 && UV.x > 0.0) VERTEX += NORMAL * sin(TIME * mix(1.5, 9.0, full) + UV.x * 1.9 - UV.y * 6.0) * 0.022 * UV.y * UV.y;
	if (cloth > 0.5 && UV.x > 0.0) VERTEX.y += (1.0 - full) * (sin(UV.x * 1.7 + UV.y * 2.0) * sin(UV.y * 5.0 + UV.x * 0.6) + 0.5 * sin(UV.x * 4.1)) * 0.9;          // folds: lying down its height is a tenth
	if (circles > 0.0) {
		VERTEX *= mix(1.6, 4.5, smoothstep(35.0, 180.0, length(MODELVIEW_MATRIX[3].xyz)));          // they are the only sign of warm air: seen from the next hill, not huge beside you
		float a = TIME * 8.0 / circles + phase; float lean = 0.42 + 0.12 * sin(TIME * 0.7 + phase * 3.0);
		VERTEX.y += abs(VERTEX.x) * abs(VERTEX.x) * 0.10 * sin(TIME * 1.3 + phase * 5.0);
		mat3 roll = mat3(vec3(cos(lean), sin(lean), 0.0), vec3(-sin(lean), cos(lean), 0.0), vec3(0.0, 0.0, 1.0)); mat3 turn = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
		VERTEX = turn * (roll * VERTEX + vec3(circles, 0.0, 0.0)) + vec3(0.0, 4.0 * sin(TIME * 0.21 + phase), 0.0); NORMAL = turn * (roll * NORMAL);
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (UV.x > 0.0) { float e = fwidth(UV.x); float seam = abs(fract(UV.x + 0.5) - 0.5); c *= mix(0.62, 1.0, smoothstep(0.02, 0.05 + e, seam)) * mix(0.80, 1.0, smoothstep(0.0, 0.10, 1.0 - UV.y)); }
	ALBEDO = c;
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}

void light() {
	float l = dot(NORMAL, LIGHT); float on = max(smoothstep(-0.05, 0.45, l), cloth * 0.85 * smoothstep(0.0, 0.4, -l));
	DIFFUSE_LIGHT += (0.22 + 0.78 * on) * ATTENUATION * LIGHT_COLOR * 0.31831;
}
