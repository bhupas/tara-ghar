// Shared by everything in the valley. scripts/world/sky.gd fills these in on every world material.
uniform sampler2D horizon_map : filter_linear, repeat_disable, hint_default_black;  // how high the mountains stand to four sides
uniform vec4 horizon_mix = vec4(0.0, 1.0, 0.0, 0.0);                                // which of the four the sun is nearest to
uniform vec2 sun_line = vec2(0.6, 1.0);                                             // sine of the sun's height; brightness to undo what the sun lost where you stand

vec2 map_uv(vec2 xz) { return (xz + 1024.5) / 2048.0; }

// 1 in the sun, 0 when a mountain stands in front of it. Softer than a shadow map, and it covers the whole valley.
float sun_over_hills(vec2 xz) {
	vec2 e = max(abs(xz) - 1000.0, vec2(0.0));
	float open = dot(textureLod(horizon_map, map_uv(xz), 0.0), horizon_mix);
	return smoothstep(-0.015, 0.035, sun_line.x - open) * sun_line.y;
}

vec3 ripple(vec2 p, float t) {                                                      // rings from rain drops: slope x z, height
	vec2 c = floor(p); vec2 f = fract(p) - 0.5; vec2 h = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5);
	float age = fract(t + h.x); vec2 q = f - (h - 0.5) * 0.5; float r = length(q); float w = sin((r - age * 0.45) * 60.0) * smoothstep(0.07, 0.0, abs(r - age * 0.45)) * (1.0 - age);
	return vec3(q / max(r, 0.01) * w, w);
}

// Metres from the middle of a road, 6 at most. way.png holds left as minus and right as plus; far from any road the sign flips
// between two pixels, and filtering would draw a thin road there.
float road_from(sampler2D way_map, vec2 uv, float r) {
	vec4 g = textureGather(way_map, uv, 0);
	return max(max(g.x, g.y), max(g.z, g.w)) - min(min(g.x, g.y), min(g.z, g.w)) > 0.5 ? 6.0 : abs(r - 0.5) * 12.0;
}

// The colour a corner has in the next, simpler level of its shape: CUSTOM0.w, packed by toward() in tools/nature_models.py.
vec3 next_colour(float packed) { uint c = uint(packed + 0.5); return vec3(float(c & 255u), float((c >> 8u) & 255u), float(c >> 16u)) / 255.0; }

// Light in soft steps: a shade side, a turn and a lit side, like a poster.
float painted(float l) { return 0.55 * smoothstep(0.0, 0.30, l) + 0.45 * smoothstep(0.30, 0.95, l); }
