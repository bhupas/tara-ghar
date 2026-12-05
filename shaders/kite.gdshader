shader_type spatial;
// Lokta paper on two bamboo sticks, and its string. The sun shines through the paper. Kites of the village dance by themselves (dance > 0).
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
instance uniform vec4 colour_a : source_color = vec4(0.80, 0.10, 0.08, 1.0);
instance uniform vec4 colour_b : source_color = vec4(0.10, 0.22, 0.52, 1.0);
instance uniform float dance = 0.0;          // metres it sways
instance uniform float phase = 0.0;
instance uniform float flutter = 1.0;
const vec3 FACE = vec3(0.0, -0.71, 0.70);    // where the kites of the village look: down along their string

void vertex() {
	float t = TIME + phase * 7.3;
	if (UV.x < 1.5) {
		float x = (UV.x - UV.y); VERTEX += NORMAL * sin(t * 13.0 + x * 7.0 + UV.y * 5.0) * 0.018 * abs(x) * flutter * length(MODEL_MATRIX[1].xyz);
		if (dance > 0.0) { float a = 0.55 * sin(t * 1.1 + 0.8 * sin(t * 0.37)); VERTEX = VERTEX * cos(a) + cross(FACE, VERTEX) * sin(a) + FACE * dot(FACE, VERTEX) * (1.0 - cos(a)); }
	}
	float far = UV2.x;                        // 1 at the kite, 0 in the hand
	VERTEX += vec3(sin(t * 0.55 + 0.7 * sin(t * 0.23)), 0.45 * sin(t * 0.41 + 1.0), 0.0) * dance * far * far;
}

void fragment() {
	vec3 c = vec3(0.78, 0.74, 0.66);
	if (UV.x < 1.5) {
		vec2 p = vec2(UV.x - UV.y, UV.x + UV.y - 1.0); float e = fwidth(p.x) + fwidth(p.y) + 0.004;      // -1 to 1, corners at the ends of the sticks
		vec3 paper = vec3(0.90, 0.80, 0.58);
		float top = smoothstep(-e, e, min(UV.x, UV.y) - 0.5); float low = smoothstep(-e, e, 0.5 - max(UV.x, UV.y));
		c = mix(paper, colour_a.rgb, top); c = mix(c, colour_b.rgb, low);
		float r = length(p * vec2(1.08, 1.0)); c = mix(c, vec3(0.95, 0.56, 0.08), smoothstep(e, -e, r - 0.27)); c = mix(c, paper, smoothstep(e, -e, abs(r - 0.34) - 0.018));
		c *= 0.94 + 0.06 * sin(UV.x * 91.0 + sin(UV.y * 37.0) * 3.0) * sin(UV.y * 83.0 + sin(UV.x * 29.0) * 3.0);          // fibres
		float sticks = min(abs(p.x), abs(p.y - 0.16 + p.x * p.x * 0.30)); float rim = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
		c *= mix(0.45, 1.0, smoothstep(0.008, 0.012 + e, sticks)) * mix(0.62, 1.0, smoothstep(0.010, 0.014 + e, rim));
	}
	ALBEDO = c;
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}

void light() {
	float l = dot(NORMAL, LIGHT); float on = UV.x < 1.5 ? max(smoothstep(0.0, 0.5, l), smoothstep(0.0, 0.5, -l) * 0.9) : 0.8;
	DIFFUSE_LIGHT += (0.25 + 0.75 * on) * ATTENUATION * LIGHT_COLOR * 0.318;
}
