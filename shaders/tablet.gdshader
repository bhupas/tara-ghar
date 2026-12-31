shader_type canvas_item;
// The shell of the tablet, as people around 1970 thought of the year 2000: cream enamel in a brass rim, the same width all round, four stripes round the corner of a curved screen, a small teal eye. The screen itself is a hole.
uniform vec2 size = vec2(1880.0, 1040.0);
uniform vec4 hole = vec4(46.0, 46.0, 1780.0, 948.0);       // left, top, wide, high
uniform float light = 1.0;                                 // less at night: it must not blind you
uniform float glass = 1.0;                                 // 0 while you look through it with the camera

float box(vec2 p, vec2 half_, float r) { vec2 q = abs(p) - half_ + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float edge(float d) { return smoothstep(1.0, -1.0, d); }
float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.5) - 0.5; }

void fragment() {
	vec2 p = UV * size; float out_ = box(p - size * 0.5, size * 0.5 - 2.0, 88.0); vec2 mid = hole.xy + hole.zw * 0.5; float d = box(p - mid, hole.zw * 0.5, 46.0);
	vec3 c = mix(vec3(0.965, 0.895, 0.765), vec3(0.845, 0.735, 0.575), smoothstep(0.0, size.y, p.y)); c += grain(p) * 0.018;
	c = mix(c, vec3(1.0, 0.98, 0.92), smoothstep(30.0, 8.0, -out_) * smoothstep(300.0, 0.0, p.y) * 0.7); c *= 1.0 - 0.22 * smoothstep(34.0, 6.0, -out_) * smoothstep(size.y - 260.0, size.y, p.y);
	// the stripes hug the screen, run along below it and climb up at the right
	float s = d - 14.0; float where = smoothstep(-60.0, 30.0, p.x - mid.x) * step(mid.y, p.y) + step(p.y, mid.y) * step(mid.x, p.x) * smoothstep(-20.0, 60.0, p.y - mid.y * 0.62); where = clamp(where, 0.0, 1.0);
	const vec3 BAND[4] = {vec3(0.79, 0.23, 0.17), vec3(0.93, 0.47, 0.17), vec3(0.98, 0.74, 0.30), vec3(0.15, 0.55, 0.54)};
	for (int i = 0; i < 4; i++) { float b = s - 2.5 - float(i) * 5.6; c = mix(c, BAND[i], edge(abs(b) - 2.2) * where); }
	// a small eye that glows, in the middle above the screen
	float e = length(p - vec2(size.x * 0.5, hole.y * 0.5 - 1.0)); c = mix(c, vec3(0.55, 0.38, 0.20), edge(e - 9.5)); c = mix(c, vec3(0.42, 0.95, 0.88) * (1.15 - e * 0.05), edge(e - 6.0));
	// brass round the outside
	float rim = edge(-out_ - 7.0); c = mix(c, mix(vec3(0.97, 0.82, 0.52), vec3(0.58, 0.39, 0.18), smoothstep(0.0, 1.0, p.y / size.y + (out_ + 3.0) * 0.06)), rim);
	c *= light; c += vec3(0.42, 0.95, 0.88) * 0.35 * exp(-max(e - 6.0, 0.0) * 0.09) * (1.15 - light);
	// the dark rim of the glass, then the hole with a little curve in its light
	c = mix(c, vec3(0.115, 0.062, 0.095) + vec3(0.17, 0.11, 0.12) * smoothstep(4.0, 0.0, abs(d - 8.0)), edge(d - 10.0));
	float inside = edge(d);
	float far = smoothstep(-26.0, 0.0, d); float a = far * far * 0.55 * glass + (1.0 - glass) * far * 0.35; c = mix(c, vec3(0.06, 0.02, 0.05), inside);
	float lines = (0.5 + 0.5 * sin(p.y * 1.5708)) * 0.028 * glass; a = max(a, lines);
	COLOR = vec4(c, mix(1.0, a, inside) * edge(out_));
}
