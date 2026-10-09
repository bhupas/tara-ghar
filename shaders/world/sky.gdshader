shader_type spatial;
// The sky you see: one sheet at the far plane, drawn last. Sun, moon, stars and two layers of cloud.
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never;
#include "sky.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 cloud_lit = vec3(1.0);
uniform vec3 cloud_dark = vec3(0.5);
uniform vec3 moon_dir = vec3(0.3, 0.6, 0.4);
uniform float night = 0.0;
uniform vec3 sun_colour = vec3(1.0, 0.8, 0.5);
varying vec3 way;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
	vec4 v = INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 1.0, 1.0);
	way = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 0.0)).xyz;
}

float star(vec3 d) {                              // one star in some of the cells of a cube drawn round you
	vec3 a = abs(d); vec2 p = a.y > a.x && a.y > a.z ? d.xz / a.y : a.x > a.z ? d.yz / a.x + 7.0 : d.xy / a.z + 19.0;
	p *= 62.0; vec2 c = floor(p); vec2 h = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5);
	float size = fract(h.x * 91.7); float r = length(fract(p) - 0.2 - h * 0.6);
	return smoothstep(0.03 + 0.10 * size * size * size, 0.0, r) * step(0.45, h.y) * (0.35 + 1.4 * size * size) * (0.8 + 0.2 * sin(TIME * (2.0 + 3.0 * h.x) + h.y * 40.0));
}

void fragment() {
	vec3 d = normalize(way);
	vec3 c = open_sky(d);
	float s = dot(d, sun_dir);
	c += sun_colour * smoothstep(0.99955, 0.99975, s) * 9.0 * (1.0 - cloudy);
	if (night > 0.02) {
		float band = texture(noise, vec2(dot(d, vec3(0.5, 0.2, 0.84)) * 0.8, dot(d, vec3(-0.8, 0.5, 0.2)) * 0.5)).r;
		float milky = exp(-pow(dot(d, normalize(vec3(0.75, 0.25, -0.60))) * 4.0, 2.0)) * smoothstep(0.35, 0.8, band);
		c += (star(d) * vec3(0.85, 0.92, 1.0) + milky * vec3(0.045, 0.05, 0.075)) * night * (1.0 - cloudy) * smoothstep(0.0, 0.12, d.y);
		float m = dot(d, moon_dir);
		vec2 q = vec2(dot(d, normalize(cross(moon_dir, vec3(0.0, 1.0, 0.0)))), d.y - moon_dir.y) * 26.0;
		c += (smoothstep(0.99972, 0.99980, m) * (1.0 - 0.35 * smoothstep(0.45, 0.65, texture(noise, q * 0.25).r)) * 1.6 + pow(max(m, 0.0), 300.0) * 0.14 + pow(max(m, 0.0), 24.0) * 0.03) * vec3(0.90, 0.94, 1.0) * night * (1.0 - cloudy * 0.9);
	}
	if (d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.16);
		float far = smoothstep(0.02, 0.22, d.y);
		vec2 drift = vec2(TIME * 0.0016, TIME * 0.0007);
		float big = texture(noise, p * 0.11 + drift).r;
		float small = texture(noise, p * 0.43 + drift * 2.2 + 0.4).g;
		float body = big * 0.72 + small * 0.28;
		float cover = mix(0.60, 0.30, cloudy);
		float a = smoothstep(cover, cover + mix(0.20, 0.30, cloudy), body) * far;
		float toward = texture(noise, (p + sun_dir.xz * 0.16) * 0.11 + drift).r;          // thinner toward the sun: that side is lit
		float lit = clamp(0.55 + (big - toward) * 3.0, 0.0, 1.0) * mix(1.0, 0.55, a * a);
		vec3 cc = mix(cloud_dark, cloud_lit, lit) + sun_colour * pow(max(s, 0.0), 10.0) * 0.5 * (1.0 - a) * (1.0 - cloudy);
		float high = smoothstep(0.50, 0.85, texture(noise, p * vec2(0.05, 0.16) + drift * 0.5 + 0.7).b) * 0.30 * far * (1.0 - cloudy);
		c = mix(c, cloud_lit, high);
		c = mix(c, cc, a * mix(0.82, 1.0, cloudy));
	}
	ALBEDO = c;
}
