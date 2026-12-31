// How everybody alive is painted. What the numbers in the mesh mean is written in tools/people_kit.py.
#include "res://shaders/air.gdshaderinc"
global uniform float wet;
global uniform float night;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
instance uniform float clear_air = 0.0;      // 1: the haze does not hide it (Kitler on a far roof)
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float dye = 0.0;          // turns the colours of the clothes round the wheel (radians): another person in the same body
instance uniform vec4 powder_1 : source_color = vec4(0.0);      // Holi: a handful of colour, and how much of it is on them
instance uniform vec4 powder_2 : source_color = vec4(0.0);
instance uniform float shine = 0.0;        // eyes in the dark, robot lamps
varying vec3 rest;
varying float kind;
varying vec4 edge;
varying float up;

void vertex() {
	rest = vec3(UV, UV2.x);
	kind = UV2.y;
	edge = CUSTOM0;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y * 0.5 + 0.5;
#ifdef YOURS
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = mix(POSITION.w, POSITION.z, 0.1);      // in front of everything, so your own hands never stick in a wall
#endif
}
float line(float v, float w) { float f = fwidth(v); return smoothstep(w + f, w - f, abs(v)) * smoothstep(1.2, 0.3, f); }
vec3 dyed(vec3 c) { vec3 g = vec3(0.57735); return max(c * cos(dye) + cross(g, c) * sin(dye) + g * dot(g, c) * (1.0 - cos(dye)), 0.0); }
float blots(vec3 p) { return sin(p.x * 15.0 + 2.0 * sin(p.y * 9.0)) * sin(p.y * 14.0 + p.z * 11.0 + 1.6 * sin(p.x * 10.0)); }
vec3 paint(vec3 a, vec3 b, float m) { return mix(a, b, clamp(m, 0.0, 1.0)); }

void fragment() {
	int k = int(kind + 0.5);
	vec3 c = COLOR.rgb;
	float ao = COLOR.a;
	float rough = 0.9;
	float rim = 0.12;
	float metal = 0.0;
	vec3 glow = vec3(0.0);
	float g = texture(grain, rest.xy * 2.7 + rest.zx * 1.9).g;
	if (k == 6) {                                                 // an eye
		vec2 e = rest.xy;
		float r = length(e);
		float f = fwidth(r) + 0.02;
		if (edge.x > 1.5) {                                       // the robot's: a teal light behind old glass
			glow = COLOR.rgb * (0.9 + shine) * smoothstep(0.66 + f, 0.60 - f, r) * mix(0.35, 1.0, smoothstep(0.14, 0.24, r));
			c = vec3(0.02, 0.03, 0.03);
		} else if (edge.x > 0.5) {                                // a cat's
			float slit = length(e * vec2(3.6, 1.15));
			c = mix(c * 1.25, c * 0.55, smoothstep(0.3, 0.95, r));
			c *= smoothstep(1.0 - f, 1.0 - f * 3.0, slit) * -1.0 + 1.0;
			glow = COLOR.rgb * shine * (1.0 - smoothstep(0.8, 1.0, r));
		} else {
			vec3 iris = mix(c * 1.7, c * 0.5, smoothstep(0.25, 0.62, r));
			iris *= smoothstep(0.30 - f, 0.30 + f, r);
			c = mix(iris, vec3(0.80, 0.74, 0.68), smoothstep(0.64 - f, 0.64 + f, r));
		}
		c += vec3(0.95) * smoothstep(0.945, 0.965, dot(normalize(NORMAL), normalize(vec3(-0.33, 0.42, 0.85)))) + vec3(0.28) * smoothstep(0.975, 0.985, dot(normalize(NORMAL), normalize(vec3(0.33, -0.36, 0.87))));      // two sparks, one big, one small
		rough = 0.25; ao = mix(ao, 1.0, 0.4); rim = 0.0;
	} else {
		if (k == 3) { float s = abs(fract(edge.x) - 0.5); c = mix(c, edge.yzw, smoothstep(0.26 + fwidth(edge.x), 0.26, s)); }      // stripes: edge counts them
		else { c = mix(c, edge.yzw, smoothstep(-0.5, 0.5, edge.x / max(fwidth(edge.x), 1e-6))); }
		if (k == 0) { rough = 0.62; rim = 0.2; c *= mix(0.94, 1.05, g); }
		else if (k == 5) { rough = 0.72; rim = 0.3; c *= mix(0.75, 1.3, texture(grain, vec2(rest.x * 9.0 + rest.y * 4.0, rest.z * 2.5 + rest.y * 3.0)).g); }
		else if (k == 12) { rough = 0.5; rim = 0.15; c *= mix(0.6, 1.45, texture(grain, vec2(atan(rest.x, rest.z + 0.02) * 1.3, rest.y * 1.2)).g); }
		else if (k == 7) { rough = mix(0.3, 0.5, g); metal = 0.5; c *= mix(0.72, 1.15, g); rim = 0.0; }
		else if (k == 8) { glow = c * (0.6 + shine); }
		else if (k == 10) { rough = 0.55; c *= mix(0.8, 1.15, g); }
		else {
			c *= mix(0.86, 1.1, g);
			float around = atan(rest.x, -rest.z);
			if (k == 2) {                                         // Dhaka cloth: small stepped diamonds in rows
				vec2 q = vec2(around * 7.0, rest.y * 74.0);
				float row = mod(floor(q.y), 3.0);
				vec2 u = fract(q + vec2(row * 0.5, 0.0)) - 0.5;
				float d = floor((abs(u.x) + abs(u.y)) * 5.0) / 5.0;
				vec3 thread = row < 0.5 ? vec3(0.62, 0.10, 0.05) : (row < 1.5 ? vec3(0.72, 0.42, 0.06) : vec3(0.04, 0.16, 0.13));
				float side = smoothstep(0.85, 0.65, abs(normalize(cross(dFdx(rest), dFdy(rest))).y));      // the flat top is plain
				float far = smoothstep(0.8, 0.3, fwidth(q.x) + fwidth(q.y)) * side;
				c = mix(mix(c, thread, 0.42 * side), d < 0.35 ? thread : (d < 0.5 ? vec3(0.75, 0.68, 0.55) : c), far);
			} else if (k == 3) {                                  // knitted
				vec2 q = vec2(around * 13.0, rest.y * 105.0);
				float s = abs(fract(q.x + abs(fract(q.y) - 0.5) * 0.7) - 0.5) * 2.0;
				c *= mix(1.0, 0.6 + 0.6 * s, smoothstep(0.8, 0.3, fwidth(q.x) + fwidth(q.y)));
				rim = 0.35;
			} else if (k == 4) {                                  // printed cotton: little flowers
				vec2 q = vec2(around * 4.5, rest.y * 17.0);
				q.x += 0.5 * mod(floor(q.y), 2.0);
				vec2 u = fract(q) - 0.5;
				float petals = length(u) - 0.17 - 0.07 * cos(atan(u.y, u.x) * 5.0);
				float f = fwidth(petals) + 0.01;
				c = mix(c, edge.yzw, smoothstep(f, -f, petals) * 0.85);
				c = mix(c, vec3(0.75, 0.45, 0.08), smoothstep(f, -f, length(u) - 0.07));
			} else if (k == 9) {                                  // split bamboo
				vec2 q = vec2(around * 7.0, rest.y * 32.0);
				float over = mod(floor(q.x) + floor(q.y), 2.0);
				vec2 u = abs(fract(q) - 0.5) * 2.0;
				c *= mix(0.8, mix(0.45, 1.15, 1.0 - pow(over > 0.5 ? u.x : u.y, 3.0)), smoothstep(0.9, 0.3, fwidth(q.x) + fwidth(q.y)));
				rough = 0.7;
			} else if (k == 11) {                                 // checked shawl
				c = paint(c, edge.yzw, 0.55 * line(fract(around * 3.0) - 0.5, 0.16) + 0.55 * line(fract(rest.y * 9.0) - 0.5, 0.16));
			}
		}
	}
	if (k >= 1 && k <= 4 || k == 11) c = dyed(c);
	if (powder_1.a + powder_2.a > 0.0 && k != 6) {
		float dust = (g - 0.353) * 18.0 + 0.22 * smoothstep(0.3, 1.2, rest.y) - 0.32;      // thin at the edges, and less of it on the legs
		c = mix(c, powder_1.rgb, powder_1.a * smoothstep(0.0, 0.45, blots(rest) + dust) * 0.92);
		c = mix(c, powder_2.rgb, powder_2.a * smoothstep(0.0, 0.45, blots(rest.zyx * 1.2 + 3.1) + dust) * 0.92);
	}
	float w = k == 6 || k == 8 ? 0.0 : wet * 0.6 * smoothstep(0.4, 0.9, ao);
	vec3 paintlight = k == 6 ? vec3(1.0) : mix(vec3(0.80, 0.80, 1.0), vec3(1.08, 1.05, 0.98), up) * mix(vec3(0.52, 0.50, 0.74), vec3(1.0), ao);   // warm on top, blue-violet below and in corners
	ALBEDO = c * tint.rgb * paintlight * mix(1.0, 0.62, w);
	ROUGHNESS = mix(rough, 0.35, w);
	METALLIC = metal;
	SPECULAR = 0.35;
	RIM = rim;
	RIM_TINT = 0.6;
	EMISSION = glow;
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
	FOG = air(VERTEX, INV_VIEW_MATRIX);
	FOG.a *= 1.0 - clear_air;
}
