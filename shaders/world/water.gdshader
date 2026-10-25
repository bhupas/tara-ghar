shader_type spatial;
// Cold mountain water in clear shapes: milky turquoise shallows, deep teal pools, bands of sky lying on it, foam cut out of white paper.
// How deep it is comes from the shape of the bed. Currents, wakes and foam trails were solved round every boulder by tools/nature.py (flow.png).
// COLOR: r g = downstream direction, b = steepness / 4. UV = place in flow.png. UV2.x = 1 river, 0.5 stream, 0 still.
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, shadows_disabled;
#include "common.gdshaderinc"
#include "sky.gdshaderinc"
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D flow_map : filter_linear, repeat_disable;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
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
	float foam = river ? f.b : runs * clamp(steep * 1.5 - 0.10, 0.0, 0.75);
	foam = max(foam, smoothstep(0.5, 1.6, steep) * runs * 0.85);

	// the surface is carried along for two seconds, then fades to a fresh copy
	float t = fract(TIME * 0.5); float t2 = fract(t + 0.5); float swap = abs(1.0 - 2.0 * t);
	vec2 still = vec2(TIME * 0.02, TIME * 0.012) * (1.0 - runs);
	vec4 a = mix(texture(ripples, (w.xz - v * (t - 0.5) * 2.0) * 0.17 + still), texture(ripples, (w.xz - v * (t2 - 0.5) * 2.0) * 0.17 + 0.37 + still), swap);
	vec4 b = mix(texture(ripples, (w.xz - v * (t - 0.5) * 1.6) * 0.047 - still * 0.6), texture(ripples, (w.xz - v * (t2 - 0.5) * 1.6) * 0.047 + 0.61 - still * 0.6), swap);
	float calm = smoothstep(20.0, 170.0, dist);
	vec2 slope = (a.rg * 0.6 + b.rg * 1.4 - 1.0) * mix(0.10, 0.42, clamp(foam + speed * 0.12, 0.0, 1.0)) * (1.0 - 0.7 * calm);
	vec3 ring = vec3(0.0);
	if (rain > 0.01 && dist < 45.0) ring = (ripple(w.xz * 1.7, TIME * 1.1) + ripple(w.xz * 2.9 + 4.2, TIME * 1.35)) * rain * (1.0 - smoothstep(25.0, 45.0, dist));
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);

	// three tones of depth with soft steps between them
	float low = depth + (b.a - 0.5) * 0.5 * smoothstep(0.1, 0.6, depth);
	vec3 body = mix(vec3(0.36, 0.60, 0.53), vec3(0.10, 0.36, 0.37), smoothstep(0.10, 0.45, low));
	body = mix(body, vec3(0.022, 0.150, 0.190), smoothstep(0.65, 1.35, low));

	// the sky lies on the water in long bands: broken where it runs, wide where it rests
	vec3 r = reflect(-view, n);
	float mirror = 0.05 + 0.80 * pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	float lift = abs(r.y) + (b.a - 0.5) * 0.35 * (1.0 - calm);
	vec3 seen = mix(air_near.rgb * 0.62, open_sky(normalize(vec3(r.x, abs(r.y) + 0.12, r.z))), smoothstep(0.26, 0.34, lift));
	float streak = (river ? f.a : 0.42) * 0.62 + a.a * 0.22 + b.a * 0.30;
	float edge = 0.012 + fwidth(streak);
	float band = smoothstep(0.660 - edge, 0.660 + edge, streak + speed * 0.012) * (1.0 - calm * 0.8) * smoothstep(0.05, 0.25, depth);

	// foam in two flat tones
	float lace = a.b * 0.55 + b.b * 0.45 + (a.a - 0.5) * 0.4;
	float shore = smoothstep(0.16, 0.05, depth) * runs * smoothstep(0.25, 0.9, speed);
	float dens = clamp(foam * 1.05 + shore * 0.40 + (f.a - 0.5) * 0.4 * foam, 0.0, 1.0);
	float cut = 1.06 - dens * 1.05; float fe = 0.035 + fwidth(lace);
	float thin = smoothstep(cut - 0.20 - fe, cut - 0.20 + fe, lace) * step(0.03, dens);
	float white = smoothstep(cut - fe, cut + fe, lace) * step(0.03, dens);

	body = mix(body, vec3(0.42, 0.66, 0.64), max(thin * 0.75, band * 0.30));
	float alpha = clamp(0.42 + 0.56 * smoothstep(0.05, 0.85, low) + mirror * 0.4 + thin * 0.4, 0.0, 0.97);
	mirror = clamp(mirror + band * 0.22, 0.0, 0.9) * (1.0 - white);
	ALBEDO = mix(body, vec3(0.74, 0.79, 0.81), white) * (1.0 - mirror) + ring.z * 0.25;
	EMISSION = seen * mirror;
	ALPHA = mix(alpha, 0.98, white) * smoothstep(0.0, 0.05, depth) * smoothstep(1.9, 1.2, steep);        // the falls have their own sheets
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}

void light() {
	float s = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0);
	DIFFUSE_LIGHT += (painted(dot(NORMAL, LIGHT)) * 0.7 + 0.3) * s * LIGHT_COLOR * 0.31831;
	SPECULAR_LIGHT += smoothstep(0.9975, 0.9985, dot(NORMAL, normalize(LIGHT + VIEW))) * 0.8 * s * LIGHT_COLOR;        // the sun breaks into clear sparks
}
