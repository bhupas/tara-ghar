shader_type spatial;
// The daylight that falls through a hole in the roof. UV.x = how much, UV.y = 1 for the patch on the floor. Made by tools/house_mends.py.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
global uniform float night;
void fragment() {
	float soft = mix(pow(abs(dot(NORMAL, VIEW)), 2.2), 1.0, UV.y);        // no edge where it turns away from you
	ALBEDO = mix(vec3(0.95, 0.88, 0.72), vec3(0.10, 0.16, 0.26), night) * UV.x * soft * mix(0.09, 0.18, UV.y);
}
