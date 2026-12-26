shader_type spatial;
// Damp, soot and rust, and lime that has come off: darkens what is behind it. UV.x = how much, UV.y = 1: with a sharp edge that stands off a little.
// The vertex colour = what is left of the light. Made by tools/house_mends.py.
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 at;
void vertex() {
	vec3 a = abs(NORMAL);
	at = (a.y > a.x && a.y > a.z ? VERTEX.xz : a.x > a.z ? VERTEX.zy : VERTEX.xy) * 0.55;
}
void fragment() {
	float much = UV.x + (texture(grain, at).r + 0.5 * texture(grain, at * 3.1).r - 0.72) * 0.75;
	float damp = smoothstep(0.22, 0.75, much) * 0.75 + 0.3 * smoothstep(0.26, 0.34, much) * (1.0 - smoothstep(0.34, 0.5, much));       // it dries last at its rim
	float off = smoothstep(0.49, 0.52, much); float lip = smoothstep(0.44, 0.49, much) * (1.0 - smoothstep(0.52, 0.56, much));
	ALBEDO = mix(mix(vec3(1.0), COLOR.rgb, damp * smoothstep(0.0, 0.2, UV.x)), mix(vec3(1.0), COLOR.rgb, off) * (1.0 - 0.45 * lip), UV.y);
#if CURRENT_RENDERER == RENDERER_MOBILE
	ALBEDO *= 2.0;                // this renderer halves whatever it writes, to have room for bright light. Multiplied, that would be darkness
#endif
}
