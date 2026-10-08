shader_type spatial;
// A cobweb: threads and rings from the corner of a sheet at UV 0,0.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float r = UV.x;
	float a = UV.y / max(UV.x, 0.001) * 7.0;
	float sag = r + 0.02 * sin(fract(a) * 3.14159) ;
	float t = smoothstep(0.10, 0.0, min(fract(a), 1.0 - fract(a)) ) * 0.8 + smoothstep(0.16, 0.0, abs(fract(sag * 9.0) - 0.5) - 0.02) * 0.45;
	ALBEDO = vec3(0.50, 0.50, 0.62) * mix(0.35, 1.0, COLOR.a);
	ALPHA = clamp(t, 0.0, 1.0) * 0.30 * smoothstep(1.0, 0.75, r) + 0.03;
}
