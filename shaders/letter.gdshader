shader_type canvas_item;
// Night behind a letter: the four stripes go round it like the rings of the sun on the first page, and a few stars.
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 size = 1.0 / vec2(abs(dFdx(UV.x)), abs(dFdy(UV.y))); float unit = min(size.y, size.x * 0.5625) / 1080.0; vec2 p = (UV - 0.5) * size / unit; float edge = 0.7 / unit;
	float r = length(p); vec3 c = mix(vec3(0.36, 0.10, 0.25), vec3(0.13, 0.05, 0.17), smoothstep(200.0, 1250.0, r));
	vec2 cell = floor(p / 34.0); vec2 at = fract(p / 34.0) - 0.2 - 0.6 * vec2(hash(cell), hash(cell + 7.0));
	c += vec3(1.0, 0.92, 0.85) * step(0.88, hash(cell + 3.0)) * (0.55 + 0.35 * sin(TIME * (0.6 + 2.0 * hash(cell + 5.0)) + 40.0 * hash(cell))) * smoothstep(0.075, 0.0, length(at));
	for (int i = 0; i < 3; i++) { c += vec3(0.055, 0.020, 0.028) * smoothstep(edge, -edge, r - 800.0 - 130.0 * float(i) - 5.0 * sin(TIME * 0.5) * float(i + 1)); }
	c = mix(c, vec3(0.145, 0.05, 0.125), smoothstep(edge, -edge, abs(r - 652.0) - 49.0)); float band = (r - 608.0) / 22.0;
	if (band > 0.0 && band < 4.0) c = band < 1.0 ? vec3(0.984, 0.749, 0.310) : band < 2.0 ? vec3(0.933, 0.478, 0.180) : band < 3.0 ? vec3(0.788, 0.231, 0.169) : vec3(0.165, 0.580, 0.565);
	COLOR = vec4(c, COLOR.a);
}
