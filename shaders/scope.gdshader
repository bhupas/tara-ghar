shader_type canvas_item;
// The view through the old telescope: stars, and a hole in them exactly over a house you know. Nothing here is a picture file.
uniform float found = 0.0;       // 0: turned away, 1: on the empty place
uniform float wide = 1.7778;

vec2 hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(vec2(p.x * p.y, p.x + p.y) * 97.31); }

float stars(vec2 p, float many) {
	vec2 cell = floor(p * many); float light = 0.0;
	for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
		vec2 c = cell + vec2(float(x), float(y)); vec2 h = hash(c + many);
		float size = pow(h.x, 5.0); float far = length(p * many - c - 0.15 - 0.7 * h.yx);
		light += size * (exp(-far * far * 260.0) * 1.6 + exp(-far * 11.0) * 0.16) * (0.85 + 0.15 * sin(TIME * (1.0 + h.y * 3.0) + h.x * 40.0));
	}
	return light;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(wide, 1.0) * 2.15;
	float r = length(p);
	vec2 sky = p * (1.0 + 0.12 * r * r) + mix(vec2(2.7, -0.9), vec2(0.0), found) + 0.012 * vec2(sin(TIME * 0.31), cos(TIME * 0.23));
	float band = exp(-pow(sky.y * 0.8 + sky.x * 0.45 + 0.5, 2.0) * 2.4);
	float hole = smoothstep(0.24, 0.5, length((sky - vec2(0.0, -0.14)) * vec2(1.0, 1.15)));
	vec3 light = vec3(0.012, 0.014, 0.034) + vec3(0.05, 0.045, 0.085) * band;
	light += (stars(sky, 5.0) * vec3(1.0, 0.93, 0.8) + stars(sky, 11.0) * vec3(0.8, 0.88, 1.0) * 0.8 + stars(sky, 23.0) * vec3(1.0) * (0.25 + 0.6 * band));
	light *= mix(0.12, 1.0, hole);
	// the edge of the wood, and the roof of the house with its small lights
	float wood = 0.55 + 0.05 * sin(sky.x * 5.0) + 0.02 * sin(sky.x * 31.0) + 0.012 * sin(sky.x * 77.0);
	vec2 h = sky - vec2(0.0, 0.55);
	float house = max(step(abs(h.x), 0.085) * step(-0.055, h.y), step(-0.115 + abs(h.x) * 0.62, h.y) * step(abs(h.x), 0.105));
	light = mix(light, vec3(0.008, 0.008, 0.016), max(step(wood, sky.y), house));
	for (int i = 0; i < 3; i++) light += vec3(1.0, 0.62, 0.26) * smoothstep(0.012, 0.007, length(h - vec2(float(i) * 0.05 - 0.05, -0.022))) * 0.9;
	light *= smoothstep(1.0, 0.72, r);
	// the brass round the glass
	float ring = smoothstep(0.985, 1.0, r) * smoothstep(1.09, 1.07, r);
	light = mix(light, vec3(0.3, 0.2, 0.08) * (0.35 + 0.65 * pow(0.5 + 0.5 * dot(normalize(p), normalize(vec2(-0.6, -0.8))), 3.0)), ring);
	COLOR = vec4(light, 1.0);
}
