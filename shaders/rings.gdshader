shader_type spatial;
// Rings on still or running water where something touched it: a flat square, age 0 to 1. scripts/village/fishing.gd
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, shadows_disabled;
instance uniform float age = 1.0;
void fragment() {
	float r = length(UV - 0.5) * 2.0; float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float t = clamp(age * 1.35 - float(i) * 0.17, 0.0, 1.0);
		a += smoothstep(0.055, 0.0, abs(r - t * 0.92)) * (1.0 - t) * (1.0 - t) * step(0.001, t);
	}
	ALBEDO = vec3(0.80, 0.88, 0.90);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = clamp(a, 0.0, 0.85);
}
