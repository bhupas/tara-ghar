shader_type spatial;
// Ivy, weeds and marigolds: both sides, a little light shining through, moving with the wind.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
global uniform float wind;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * sin(TIME * 1.7 + w.x * 2.1 + w.z * 1.7 + w.y * 3.0) * 0.02 * wind * COLOR.a;
}
void fragment() {
	ALBEDO = COLOR.rgb * mix(0.6, 1.0, COLOR.a);
	NORMAL = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	ROUGHNESS = 0.9;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.2;
	BACKLIGHT = COLOR.rgb * 0.5;
}
