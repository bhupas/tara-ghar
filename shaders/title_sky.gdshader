shader_type canvas_item;
// The dusk behind the title, a poster from yesterday's future: the sun with the colours of the four stripes round it, stars, and one star that belongs to a house.
// It counts in the points of the painted layers (tools/title.py: 2560 x 1440, laid over the glass so that it is covered), so the sun stands between the same two peaks on every screen.
uniform vec2 sun = vec2(1300.0, 668.0);
uniform vec2 star = vec2(2052.0, 330.0);
varying flat vec4 tint;          // dims with everything else while the settings are open
void vertex() { tint = COLOR; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 size = 1.0 / vec2(abs(dFdx(UV.x)), abs(dFdy(UV.y))); size *= 1080.0 / min(size.y, size.x * 0.5625);          // the glass in the units of the interface
	float zoom = max((size.x + 100.0) / 2560.0, (size.y + 56.0) / 1440.0); vec2 p = ((UV - 0.5) * size - vec2(0.0, 4.0)) / zoom + vec2(1280.0, 720.0); float y = p.y / 1440.0; float edge = 1.0 / zoom;
	vec3 c = mix(vec3(0.13, 0.05, 0.17), vec3(0.32, 0.09, 0.27), smoothstep(0.02, 0.20, y));
	c = mix(c, vec3(0.66, 0.19, 0.27), smoothstep(0.18, 0.36, y)); c = mix(c, vec3(0.93, 0.42, 0.26), smoothstep(0.34, 0.48, y)); c = mix(c, vec3(1.0, 0.74, 0.40), smoothstep(0.46, 0.58, y));
	vec2 cell = floor(p / 32.0); vec2 at = fract(p / 32.0) - 0.2 - 0.6 * vec2(hash(cell), hash(cell + 7.0));
	float lit = step(0.86, hash(cell + 3.0)) * (0.65 + 0.35 * sin(TIME * (0.6 + 2.0 * hash(cell + 5.0)) + 40.0 * hash(cell)));
	c += vec3(1.0, 0.92, 0.85) * lit * smoothstep(0.075, 0.0, length(at)) * smoothstep(0.40, 0.10, y);
	float r = length(p - sun); float breath = 5.0 * sin(TIME * 0.5);
	for (int i = 0; i < 4; i++) { float k = float(i); c += vec3(0.085, 0.038, 0.014) * (1.0 - 0.2 * k) * smoothstep(edge, -edge, r - 330.0 - 110.0 * k - 10.0 * k * k - breath * (k + 1.0)); }
	c = mix(c, vec3(0.788, 0.231, 0.169), smoothstep(edge, -edge, r - 262.0)); c = mix(c, vec3(0.933, 0.478, 0.180), smoothstep(edge, -edge, r - 210.0));
	c = mix(c, vec3(0.984, 0.749, 0.310), smoothstep(edge, -edge, r - 158.0)); c = mix(c, vec3(1.0, 0.95, 0.80), smoothstep(edge, -edge, r - 106.0));
	vec2 s = (p - star) / 1440.0 * (1.0 + 0.05 * sin(TIME * 1.3));
	float rays = exp(-abs(s.x) * 260.0) * exp(-abs(s.y) * 34.0) + exp(-abs(s.y) * 260.0) * exp(-abs(s.x) * 34.0);
	c += vec3(1.0, 0.86, 0.55) * (rays * 0.9 + exp(-length(s) * 170.0) * 1.6 + exp(-length(s) * 16.0) * 0.22);
	COLOR = vec4(c + (hash(UV * 900.0) - 0.5) * 0.008, 1.0) * tint;
}
