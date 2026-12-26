shader_type spatial;
// Damp, soot and rust: darkens what is behind it. UV.x = how much, the vertex colour = what is left of the light. Made by tools/house_mends.py.
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 at;
void vertex() {
	vec3 a = abs(NORMAL);
	at = (a.y > a.x && a.y > a.z ? VERTEX.xz : a.x > a.z ? VERTEX.zy : VERTEX.xy) * 0.7;
}
void fragment() {
	float rough = texture(grain, at).r + 0.5 * texture(grain, at * 3.1).r;
	float k = smoothstep(0.30, 0.62, UV.x + (rough - 0.72) * 0.9) * smoothstep(0.0, 0.25, UV.x);
	ALBEDO = mix(vec3(1.0), COLOR.rgb, k);
}
