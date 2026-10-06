shader_type canvas_item;
// The paused valley in the colours of dusk: the picture behind stays, tinted from plum to ember.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, 2.5).rgb;
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 dusk = mix(vec3(0.13, 0.05, 0.16), mix(vec3(0.62, 0.24, 0.38), vec3(1.0, 0.72, 0.46), smoothstep(0.35, 0.95, l)), smoothstep(0.0, 0.6, l));
	COLOR = vec4(mix(dusk, vec3(0.16, 0.06, 0.18), 0.22 + 0.58 * smoothstep(1.0, 0.1, UV.x)), 1.0);
}
