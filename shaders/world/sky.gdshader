shader_type spatial;
// The sky you see: one sheet at the far plane, drawn after everything solid and before everything you can see through (render_priority -100: later, and it would paint over lamps, smoke and rain). A clean gradient, a large soft sun, flat clouds in three tones, crisp stars.
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never;
#include "sky.gdshaderinc"
global uniform float night;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 cloud_lit : source_color = vec3(1.0);
uniform vec3 cloud_dark : source_color = vec3(0.5);
uniform vec3 moon_dir = vec3(0.3, 0.6, 0.4);
varying vec3 way;

void vertex() {
	POSITION = vec4(VERTEX.xy, CLIP_SPACE_FAR, 1.0);
	vec4 v = INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 1.0, 1.0);
	way = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 0.0)).xyz;
}

float star(vec3 d) {                              // one star in some of the cells of a cube drawn round you
	vec3 a = abs(d); vec2 p = a.y > a.x && a.y > a.z ? d.xz / a.y : a.x > a.z ? d.yz / a.x + 7.0 : d.xy / a.z + 19.0;
	p *= 46.0; vec2 c = floor(p); vec2 h = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5);
	float size = fract(h.x * 91.7); float r = length(fract(p) - 0.2 - h * 0.6); float edge = 0.03 + 0.07 * size * size * size;
	return smoothstep(edge, edge * 0.45, r) * step(0.42, h.y) * (0.4 + 0.6 * size) * (0.85 + 0.15 * sin(TIME * (2.0 + 3.0 * h.x) + h.y * 40.0));
}

void fragment() {
	vec3 d = normalize(way);
	vec3 c = open_sky(d);
	float s = dot(d, sun_dir);
	float open = 1.0 - cloudy;
	c = mix(c, vec3(1.0, 0.93, 0.74), smoothstep(0.99865, 0.99885, s) * open * (1.0 - night));
	if (night > 0.02) {
		float band = texture(noise, vec2(dot(d, vec3(0.5, 0.2, 0.84)) * 0.8, dot(d, vec3(-0.8, 0.5, 0.2)) * 0.5)).r;
		float milky = exp(-pow(dot(d, normalize(vec3(0.75, 0.25, -0.60))) * 4.0, 2.0));
		c += milky * (smoothstep(0.42, 0.47, band) * 0.5 + smoothstep(0.58, 0.62, band) * 0.5) * vec3(0.018, 0.035, 0.045) * night * open;
		c += star(d) * vec3(0.80, 0.90, 0.95) * night * open * smoothstep(0.0, 0.12, d.y);
		float m = dot(d, moon_dir);
		c = mix(c, vec3(0.86, 0.91, 0.88), smoothstep(0.99935, 0.99945, m) * night * (1.0 - cloudy * 0.9));
		c += (pow(max(m, 0.0), 180.0) * 0.10 + pow(max(m, 0.0), 14.0) * 0.03) * vec3(0.6, 0.85, 1.0) * night * open;
	}
	if (d.y > 0.02) {
		// long flat clouds, cut out like paper: a lit rim, a body and a shaded belly
		vec2 p = d.xz / (d.y + 0.22); vec2 drift = vec2(TIME * 0.0012, TIME * 0.0005);
		float q = texture(noise, p * vec2(0.085, 0.12) + drift).r * 0.78 + texture(noise, p * vec2(0.30, 0.42) + drift * 1.8 + 0.4).g * 0.22;
		float low = texture(noise, (p - normalize(d.xz + 0.001) * 0.18) * vec2(0.085, 0.12) + drift).r * 0.78 + 0.11;
		float cover = mix(0.555, 0.30, cloudy); float soft = fwidth(q) * 1.2 + 0.004;
		float body = smoothstep(cover - soft, cover + soft, q) * smoothstep(0.03, 0.16, d.y);
		vec3 cc = mix(cloud_dark, cloud_lit, 0.45);
		cc = mix(cc, cloud_lit, smoothstep(cover + 0.055 + soft, cover + 0.055 - soft, q));
		cc = mix(cc, cloud_dark, smoothstep(cover + 0.10 - soft, cover + 0.10 + soft, low) * 0.8);
		cc = mix(cc, air_sun.rgb, pow(max(s, 0.0), 8.0) * 0.55 * open);
		c = mix(c, cc, body * mix(0.88, 1.0, cloudy));
	}
	ALBEDO = mix(c, air_far.rgb, smoothstep(0.8, 2.2, air_thick) * 0.9);       // thick air hides the sky as it hides the mountains
}
