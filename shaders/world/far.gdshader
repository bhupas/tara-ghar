shader_type spatial;
// Ridges and white peaks beyond the edge of the map, nearly swallowed by the air. COLOR.r = how much air lies before them, COLOR.g = height / 2000
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
#include "sky.gdshaderinc"
varying vec3 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float lit = painted(dot(n, sun_dir) * 1.2 + 0.1) * (1.0 - cloudy);
	vec3 stone = mix(air_near.rgb * 0.62, air_sun.rgb * 0.62, lit);
	vec3 white = mix(mix(air_near.rgb, air_far.rgb, 0.4) * 1.05, mix(air_sun.rgb, vec3(1.0), 0.25), lit);
	float line = 620.0 + 90.0 * abs(fract((w.x + w.z) * 0.0061) * 2.0 - 1.0) + 60.0 * abs(fract((w.x - w.z) * 0.0137) * 2.0 - 1.0);
	vec3 c = mix(stone, white, step(line, w.y));
	vec3 d = normalize(w - INV_VIEW_MATRIX[3].xyz);
	ALBEDO = mix(c, open_sky(normalize(vec3(d.x, max(d.y, 0.0) * 0.4, d.z))), clamp(COLOR.r + (1.0 - COLOR.r) * smoothstep(1.0, 4.0, air_thick), 0.0, 1.0) * mix(1.0, 0.86, smoothstep(0.1, 0.8, COLOR.g)));
}
