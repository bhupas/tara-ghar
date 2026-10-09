shader_type spatial;
// Cold mountain water: river, streams, pond and lake. How deep it is comes from the shape of the bed, so edges are always soft.
// The river's currents, wakes and foam trails were solved round every boulder by tools/nature.py (flow.png).
// COLOR: r g = downstream direction, b = steepness / 4. UV = place in flow.png. UV2.x = 1 river, 0.5 stream, 0 still.
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx, shadows_disabled;
#include "common.gdshaderinc"
#include "sky.gdshaderinc"
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D flow_map : filter_linear, repeat_disable;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform vec3 haze = vec3(0.5);
uniform float rain = 0.0;
varying vec3 w;
varying float sun;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sun = sun_over_hills(w.xz);
}

void fragment() {
	float depth = w.y - textureLod(height_map, map_uv(w.xz), 0.0).r;
	float dist = -VERTEX.z;
	float steep = COLOR.b * 4.0;
	vec2 down = normalize(COLOR.rg * 2.0 - 1.0 + vec2(0.0001));
	vec4 f = textureLod(flow_map, UV, 0.0);
	bool river = UV2.x > 0.75; float runs = step(0.25, UV2.x);
	vec2 v = river ? vec2(down.x * f.g * 4.0 + (f.r - 0.502) * 6.0, down.y * f.g * 4.0) : down * runs * (0.9 + steep * 1.4);
	float speed = length(v);
	float fall = smoothstep(0.5, 1.6, steep) * runs;
	float foam = river ? f.b : runs * clamp(steep * 1.5 - 0.10, 0.0, 0.75);
	foam = max(foam, fall * 0.92);
	float rough = clamp(foam * 1.1 + speed * 0.09, 0.03 + 0.03 * runs, 1.0);

	// the surface is carried along for two seconds, then fades to a fresh copy
	float t = fract(TIME * 0.5); float t2 = fract(t + 0.5); float swap = abs(1.0 - 2.0 * t);
	vec2 still = vec2(TIME * 0.05, TIME * 0.03) * (1.0 - runs);
	vec2 p = fall > 0.0 ? mix(w.xz, vec2(dot(w.xz, vec2(-down.y, down.x)), w.y * 0.35), step(0.5, fall)) : w.xz;
	vec2 vp = fall > 0.5 ? vec2(0.0, -2.2) : v;
	vec4 a = mix(texture(ripples, (p - vp * (t - 0.5) * 2.0) * 0.23 + still), texture(ripples, (p - vp * (t2 - 0.5) * 2.0) * 0.23 + 0.37 + still), swap);
	vec4 b = mix(texture(ripples, (p - vp * (t - 0.5) * 1.6) * 0.071 - still * 0.6), texture(ripples, (p - vp * (t2 - 0.5) * 1.6) * 0.071 + 0.61 - still * 0.6), swap);
	vec2 slope = (a.rg + b.rg - 1.0) * mix(0.10, 0.85, rough);
	slope += (f.a - 0.5) * 0.12 * vec2(-down.y, down.x) * (river ? 1.0 : 0.0);
	slope *= mix(1.0, 0.35, smoothstep(15.0, 160.0, dist));
	if (rain > 0.01 && dist < 45.0) { vec3 r1 = ripple(w.xz * 2.3, TIME * 1.2); vec3 r2 = ripple(w.xz * 3.7 + 4.2, TIME * 1.45); slope += (r1.xy + r2.xy) * 0.35 * rain * (1.0 - smoothstep(25.0, 45.0, dist)); }
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y) + vec3(down.x, 0.0, down.y) * fall * 1.5);

	// foam breaks into lace where it is thin, and hugs the stones and the shore
	float lace = a.b * 0.62 + b.b * 0.38 + (a.a - 0.5) * 0.5;
	float shore = smoothstep(0.13, 0.02, depth) * runs * smoothstep(0.15, 0.8, speed);
	float dens = clamp(foam * 1.05 + shore * 0.35 + (f.a - 0.5) * 0.35 * foam, 0.0, 1.0);
	float white = smoothstep(1.02 - dens, 1.32 - dens * 0.92, lace + 0.16) * step(0.02, dens);
	white = max(white, smoothstep(0.72, 1.0, dens) * 0.55);

	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float facing = clamp(dot(n, view), 0.02, 1.0);
	float mirror = 0.02 + 0.98 * pow(1.0 - facing, 5.0);
	mirror *= mix(1.0, 0.55, rough);
	vec3 r = reflect(-view, n);
	float day = dot(sky_low, vec3(0.333));
	vec3 hills = mix(vec3(0.10, 0.125, 0.065) * day * 1.6, haze, 0.28) * (0.75 + 0.5 * b.a);
	vec3 seen = mix(hills, open_sky(normalize(vec3(r.x, abs(r.y), r.z))), smoothstep(0.30, 0.52, abs(r.y) + (b.a - 0.5) * 0.12));

	float body = 1.0 - exp(-max(depth, 0.0) * mix(1.15, 0.9, runs));
	vec3 deep = mix(vec3(0.105, 0.205, 0.165), vec3(0.018, 0.092, 0.082), smoothstep(0.15, 1.7, depth));    // glacier milk in the shallows, bottle green in the pools
	deep = mix(deep, vec3(0.20, 0.33, 0.30), foam * 0.55);                                                   // air bubbles under broken water
	body = clamp(body + foam * 0.35, 0.0, 0.95);
	float alpha = 1.0 - (1.0 - body) * (1.0 - mirror);
	ALBEDO = mix(deep * body * (1.0 - mirror) / max(alpha, 0.01), vec3(0.80, 0.86, 0.87) * mix(0.72, 1.0, lace), white);
	EMISSION = seen * mirror / max(alpha, 0.01) * (1.0 - white);
	ALPHA = mix(alpha, 0.94, white) * smoothstep(0.0, mix(0.07, 0.16, runs * rough), depth);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(0.10, 0.8, white);
	SPECULAR = 0.0;
}

void light() {
	float s = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0);
	DIFFUSE_LIGHT += (clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * 0.75 + 0.25) * s * LIGHT_COLOR * 0.31831;
	float g = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 420.0);
	SPECULAR_LIGHT += g * 7.0 * s * LIGHT_COLOR * (1.0 - smoothstep(0.1, 0.6, ROUGHNESS));
}
