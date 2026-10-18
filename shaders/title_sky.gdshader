shader_type canvas_item;
// The dusk behind the title: five colours, stars above, and one star that belongs to a house.
uniform vec2 star_spot = vec2(0.74, 0.20);
uniform float glow = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec3 c = mix(vec3(0.10, 0.07, 0.20), vec3(0.46, 0.17, 0.37), smoothstep(0.0, 0.32, UV.y));
	c = mix(c, vec3(0.86, 0.36, 0.38), smoothstep(0.28, 0.48, UV.y));
	c = mix(c, vec3(0.99, 0.62, 0.40), smoothstep(0.46, 0.58, UV.y));
	c = mix(c, vec3(1.0, 0.84, 0.55), smoothstep(0.56, 0.66, UV.y));
	vec2 wide = vec2(UV.x * 1.78, UV.y);
	float sun = length(wide - vec2(0.50, 0.545));
	c = mix(c, vec3(1.0, 0.93, 0.74), smoothstep(0.079, 0.077, sun));
	c += vec3(0.42, 0.17, 0.05) * exp(-sun * 5.0);
	vec2 cell = floor(wide * 46.0);
	vec2 at = fract(wide * 46.0) - 0.2 - 0.6 * vec2(hash(cell), hash(cell + 7.0));
	float lit = step(0.80, hash(cell + 3.0)) * (0.65 + 0.35 * sin(TIME * (0.6 + 2.0 * hash(cell + 5.0)) + 40.0 * hash(cell)));
	c += vec3(1.0, 0.92, 0.85) * lit * smoothstep(0.075, 0.0, length(at)) * smoothstep(0.40, 0.05, UV.y);
	vec2 s = (wide - vec2(star_spot.x * 1.78, star_spot.y)) * (1.0 + 0.05 * sin(TIME * 1.3));
	float rays = exp(-abs(s.x) * 260.0) * exp(-abs(s.y) * 34.0) + exp(-abs(s.y) * 260.0) * exp(-abs(s.x) * 34.0);
	c += vec3(1.0, 0.86, 0.55) * glow * (rays * 0.9 + exp(-length(s) * 170.0) * 1.6 + exp(-length(s) * 16.0) * 0.22);
	COLOR = vec4(c + (hash(UV * 900.0) - 0.5) * 0.012, 1.0);
}
