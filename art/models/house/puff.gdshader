shader_type spatial;
// Smoke and steam: one soft round puff. Colour and fading come from the particle.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
global uniform vec4 air_near : source_color;
global uniform float night;
varying float turned_by;
void vertex() {
	turned_by = INSTANCE_CUSTOM.x;
	mat4 turned = INV_VIEW_MATRIX * mat4(vec4(cos(INSTANCE_CUSTOM.x), -sin(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(sin(INSTANCE_CUSTOM.x), cos(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	turned[3] = MODEL_MATRIX[3];
	float s = length(MODEL_MATRIX[0].xyz);
	turned[0] *= s; turned[1] *= s;
	MODELVIEW_MATRIX = VIEW_MATRIX * turned;
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = mix(COLOR.rgb, air_near.rgb, 0.35) * mix(1.0, 0.35, night);
	ALPHA = COLOR.a * smoothstep(1.0, 0.25, r + 0.12 * sin(UV.x * 9.0 + turned_by) * sin(UV.y * 8.0));
}
