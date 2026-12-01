shader_type spatial;
// The star machines: old stone and dark bronze (UV.y 1) with inlaid lines and stars (UV.x 1). Solved, soft light runs outwards along the lines.
// Teal light belongs to star technology only, see docs/style.md.
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/air.gdshaderinc"
global uniform float wet;
instance uniform float filled = 0.0;        // how far the light has come, 0 to 1
instance uniform float glow = 0.0;          // how bright it is
instance uniform float aimed = 0.0;         // you look at this ring
uniform vec3 light : source_color = vec3(0.16, 0.82, 0.72);
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float ao = COLOR.a;
	float here = UV.x * smoothstep(0.0, 0.06, filled * 0.48 - length(at.xz));
	vec3 cool = mix(vec3(0.50, 0.52, 0.72), vec3(1.0), ao);
	ALBEDO = COLOR.rgb * cool * (1.0 + 0.55 * aimed * (1.0 - UV.x)) * mix(1.0, 0.6, wet * ao * (1.0 - UV.y));
	ALBEDO = mix(ALBEDO, light * 0.12, here * clamp(glow * 2.0, 0.0, 1.0));          // or the pale inlay would drown the light by day
	EMISSION = light * here * glow * (0.88 + 0.12 * sin(TIME * 1.1));
	ROUGHNESS = mix(0.9, 0.48, UV.y);
	METALLIC = 0.45 * UV.y;
	SPECULAR = 0.35;
	AO = ao;
	AO_LIGHT_AFFECT = 0.2;
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}
