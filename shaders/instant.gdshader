shader_type canvas_item;
// The back of an instant camera, held up to the eye: a cream shell, a window to look through, a band of dhaka cloth, a red button and the slot the print comes out of.
uniform vec2 size = vec2(2400.0, 1080.0);
uniform vec4 window = vec4(520.0, 90.0, 1360.0, 800.0);   // left, top, wide, high
uniform vec3 knob = vec3(2200.0, 440.0, 95.0);            // middle and radius of the button
uniform float slot = 950.0;
uniform float light = 1.0;      // less at night: it must not blind you
uniform float clear = 0.0;      // 1 in the one frame that becomes the picture: nothing is drawn in the window then
uniform float shut = 0.0;       // the shutter
uniform float pressed = 0.0;
uniform sampler2D picture : source_color, filter_linear, hint_default_black;
uniform float shows = 0.0;      // 1: this picture is in the window, and not what is before you

float box(vec2 p, vec2 half_, float r) { vec2 q = abs(p) - half_ + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float edge(float d) { return smoothstep(1.0, -1.0, d); }
float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.5) - 0.5; }

// Rows of nested diamonds, as on a topi.
vec3 dhaka(vec2 p) {
	vec2 q = vec2(p.x / 100.0, fract(p.y / 100.0)) - 0.5; float d = abs(q.x) + abs(q.y); float e = abs(q.x) + abs(abs(q.y) - 0.5);
	vec3 c = vec3(0.66, 0.11, 0.09);
	c = mix(c, vec3(0.95, 0.88, 0.74), step(d, 0.47)); c = mix(c, vec3(0.90, 0.46, 0.10), step(d, 0.39)); c = mix(c, vec3(0.13, 0.08, 0.13), step(d, 0.27)); c = mix(c, vec3(0.95, 0.88, 0.74), step(d, 0.13));
	c = mix(c, vec3(0.13, 0.08, 0.13), step(e, 0.22)); c = mix(c, vec3(0.95, 0.66, 0.20), step(e, 0.11));
	return c * (0.94 + 0.12 * step(0.5, fract((p.x + p.y) / 5.0)));
}

void fragment() {
	vec2 p = UV * size; vec2 half_ = window.zw * 0.5; vec2 mid = window.xy + half_; float d = box(p - mid, half_, 46.0);
	// the shell: cream above, dark leather below
	float low = window.y + window.w + 34.0; vec3 c = mix(vec3(0.93, 0.85, 0.71), vec3(0.80, 0.69, 0.54), p.y / low);
	float leather = edge(low - p.y); c = mix(c, vec3(0.20, 0.115, 0.095) * (1.0 + 0.35 * grain(p / 5.0)), leather); c += vec3(0.16, 0.10, 0.06) * (smoothstep(5.0, 0.0, abs(p.y - low)));
	// the band of cloth
	float at = max(window.x - 200.0, 78.0); float band = box(p - vec2(at + 50.0, 500.0), vec2(50.0, 900.0), 0.0);
	c = mix(c, vec3(0.42, 0.30, 0.20), smoothstep(12.0, 0.0, band) * 0.6 * (1.0 - leather)); c = mix(c, dhaka(p - vec2(at, 0.0)), edge(band) * (1.0 - leather));
	// the flash, where there is room for it
	if (window.x > 420.0) {
		vec2 f = p - vec2(window.x - 350.0, 190.0); float g = box(f, vec2(84.0, 66.0), 16.0); c = mix(c, vec3(0.25, 0.17, 0.13), edge(g - 12.0));
		c = mix(c, mix(vec3(0.72, 0.78, 0.80), vec3(1.0, 0.97, 0.88), 0.5 + 0.5 * sin(f.x * 0.22)) * (0.80 - f.y * 0.002), edge(g));
	}
	// the button. Not while the window shows a picture: red always takes one
	if (shows < 0.5) {
		float b = length(p - knob.xy); float r = knob.z * (1.0 - 0.07 * pressed); vec2 n = (p - knob.xy) / knob.z;
		c = mix(c, c * 0.62, smoothstep(knob.z + 46.0, knob.z + 6.0, length(p - knob.xy - vec2(0.0, 9.0))) * 0.7); c = mix(c, vec3(0.16, 0.10, 0.09), edge(b - knob.z - 13.0));
		c = mix(c, vec3(0.80, 0.13, 0.09) * (1.06 - 0.35 * n.y - 0.25 * pressed) + vec3(0.32) * smoothstep(0.55, 0.0, length(n - vec2(-0.25, -0.42))) * (1.0 - 0.6 * pressed), edge(b - r));
		c += vec3(0.30, 0.10, 0.06) * smoothstep(3.0, 0.0, abs(b - r * 0.78)) * 0.5;
	}
	// the slot
	float s = box(p - vec2(size.x * 0.5, slot), vec2(372.0, 9.0), 9.0); c = mix(c, vec3(0.42, 0.29, 0.22), edge(s - 5.0)); c = mix(c, vec3(0.02, 0.01, 0.01), edge(s));
	c += grain(p) * 0.02; c *= light;
	// the window: a rubber rim, then what you see
	c = mix(c, c * 0.55, smoothstep(58.0, 24.0, d)); vec3 rim = vec3(0.10, 0.075, 0.08) + vec3(0.13, 0.10, 0.09) * smoothstep(5.0, 0.0, abs(d - 15.0)); c = mix(c, rim * mix(0.6, 1.0, light), edge(d - 27.0));
	float inside = edge(d); float a = 1.0;
	if (inside > 0.0) {
		vec2 q = abs(p - mid); vec2 to = half_ - 70.0; float line = min(max(abs(q.x - to.x) - 2.5, to.y - 74.0 - q.y), max(abs(q.y - to.y) - 2.5, to.x - 74.0 - q.x)); line = max(line, max(q.x - to.x, q.y - to.y) - 2.5);
		line = min(line, abs(length(p - mid) - 34.0) - 2.0); float mark = edge(line) * 0.75; float dark = smoothstep(-150.0, 0.0, d); dark = dark * dark * 0.6;
		float blade = edge(half_.y * (1.0 - shut) - q.y); vec3 w = mix(mix(vec3(0.05, 0.03, 0.05), vec3(1.0, 0.95, 0.85), mark), vec3(0.03, 0.02, 0.03), blade);
		if (shows > 0.5) {
			vec2 own = vec2(textureSize(picture, 0)); float wide = own.x / own.y * half_.y / half_.x; vec2 t = (p - mid) / half_ * vec2(max(1.0 / wide, 1.0), max(wide, 1.0));
			w = texture(picture, t * 0.5 + 0.5).rgb * step(max(abs(t.x), abs(t.y)), 1.0) * mix(1.0, 0.75, smoothstep(-40.0, 0.0, d)); blade = 1.0;
		}
		c = mix(c, w, inside); a = mix(1.0, max(max(dark, mark) * (1.0 - clear), blade), inside);
	}
	COLOR = vec4(c, a);
}
