shader_type spatial;
// The curtain of the bedroom: hangs from its rod (y 0), moves a little in the wind, and by day the light comes through it.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
global uniform float wind;
global uniform float night;
instance uniform float indoors = 1.0;
void vertex() {
	float low = clamp(-VERTEX.y, 0.0, 1.2);
	VERTEX.x += (sin(TIME * 0.9 + VERTEX.z * 2.6) + 0.4 * sin(TIME * 2.3 + VERTEX.z * 7.0)) * 0.05 * low * (0.35 + wind);
	VERTEX.z += sin(TIME * 1.3 + VERTEX.y * 2.0) * 0.008 * low;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	NORMAL = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	ROUGHNESS = 1.0;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.2;
	EMISSION = mix(COLOR.rgb * vec3(0.55, 0.38, 0.32), vec3(0.35, 0.68, 1.0) * 0.02 * indoors, night);
}
