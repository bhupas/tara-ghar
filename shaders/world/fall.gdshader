shader_type spatial;
// Falling water, cut out of two tones of paper. UV.x = -1..1 across, UV.y = metres fallen, UV2 = width of the sheet, its own number.
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, shadows_disabled;
#include "common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying float sun;

void vertex() { sun = sun_over_hills((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz); }

void fragment() {
	float x = UV.x * UV2.x;
	float run = sqrt(UV.y + 1.0) * 0.42 - TIME * 0.62;                           // water falls faster and faster
	float rope = texture(noise, vec2(x * 0.085 + UV2.y * 0.37, run * 0.16)).r;
	float drop = texture(noise, vec2(x * 0.24 + UV2.y * 0.61, run * 0.45)).a;
	float q = rope * 0.6 + drop * 0.4; float e = 0.012 + fwidth(q);
	float tall = UV2.x * 5.0;
	float edge = 1.0 - smoothstep(0.55, 1.0, abs(UV.x) + (rope - 0.5) * 1.4);
	float hold = edge - 0.30 * smoothstep(0.1, 1.0, UV.y / tall) + (q - 0.5) * 1.6;
	ALBEDO = mix(vec3(0.26, 0.46, 0.51), vec3(0.72, 0.78, 0.81), smoothstep(0.47 - e, 0.47 + e, q));
	ALPHA = smoothstep(0.38, 0.46, hold) * 0.96 * smoothstep(0.0, 0.8, UV.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.55, 0.85, 0.0)).xyz);
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}

void light() { DIFFUSE_LIGHT += (painted(dot(NORMAL, LIGHT)) * 0.7 + 0.3) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR * 0.31831; }
