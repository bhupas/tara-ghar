shader_type spatial;
// The valley floor. Far away it is one painted map; near the camera eight real materials add grain, stones, ruts and puddles.
render_mode specular_schlick_ggx;
#include "common.gdshaderinc"
global uniform float wet;
global uniform float snow;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bump_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D kinds_map : filter_linear, repeat_disable;
uniform sampler2D way_map : filter_linear, repeat_disable;
uniform sampler2DArray detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray detail_bump : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float rain = 0.0;
uniform float reach = 64.0;     // a patch with cells of s metres is used up to reach * s
varying vec2 xz;
varying float sun;

void vertex() {
	float cell = MODEL_MATRIX[0].x;
	vec2 w = MODEL_MATRIX[3].xz + VERTEX.xz * cell;
	float d = distance(w, CAMERA_POSITION_WORLD.xz) / (reach * cell);
	w -= mod(VERTEX.xz, 2.0) * cell * clamp((d - 0.86) / 0.11, 0.0, 1.0);          // odd corners slide onto even ones before the patch is swapped
	xz = w;
	float y = textureLod(height_map, map_uv(w), 0.0).r;
	VERTEX = vec3((w.x - MODEL_MATRIX[3].x) / cell, y, (w.y - MODEL_MATRIX[3].z) / cell);
	sun = sun_over_hills(w);
}

void fragment() {
	vec2 uv = map_uv(xz);
	vec4 base = texture(colour_map, uv);
	vec2 b = texture(bump_map, uv).rg * 2.0 - 1.0;
	vec3 n = vec3(b.x, sqrt(max(1.0 - dot(b, b), 0.02)), b.y);
	vec3 col = base.rgb;
	float dist = -VERTEX.z;
	float near = 1.0 - smoothstep(45.0, 85.0, dist);
	float w = wet; float rough = 0.95; float shine = 0.0;
	if (near > 0.0) {
		vec4 k = texture(kinds_map, uv);
		vec4 way = texture(way_map, uv);
		vec4 q = texture(noise, xz * 0.021);
		float fine = texture(noise, xz * 0.19).a - 0.5;
		float road = abs(way.r - 0.5) * 12.0;
		float path = way.g * 6.0;
		// the two strongest materials here
		float wa = 0.55; float wb = 0.0; float la = 0.0; float lb = 0.0;
		float ws[7] = {k.b * 1.1, smoothstep(3.3, 2.4, road + fine * 1.6), k.r * 0.9, way.b * 1.2, smoothstep(0.72, 0.60, n.y + fine * 0.12), k.a, smoothstep(1.25, 0.8, path + fine * 0.5) * (1.0 - way.b)};
		for (int i = 0; i < 7; i++) {
			float v = ws[i];
			if (v > wa) { wb = wa; lb = la; wa = v; la = float(i + 1); }
			else if (v > wb) { wb = v; lb = float(i + 1); }
		}
		vec2 p = xz; vec3 a = abs(n);
		if (a.y < 0.72) { p = a.x > a.z ? vec2(xz.y, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y) : vec2(xz.x, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y); }
		vec2 ua = p * (la == 5.0 ? 0.22 : 0.42); vec2 ub = p * (lb == 5.0 ? 0.22 : 0.42);
		vec4 da = texture(detail, vec3(ua, la)); vec4 db = texture(detail, vec3(ub, lb));
		vec3 na = texture(detail_bump, vec3(ua, la)).rgb; vec3 nb = texture(detail_bump, vec3(ub, lb)).rgb;
		float mixed = smoothstep(-0.16, 0.16, (db.a + wb * 1.6) - (da.a + wa * 1.6)) * step(0.02, wb);
		vec4 d = mix(da, db, mixed); vec2 dn = mix(na.rg, nb.rg, mixed) * 2.0 - 1.0;
		// wheel tracks are worn smooth and hold water; grass grows between them
		float rut = smoothstep(0.42, 0.12, abs(road - 0.95 + fine * 0.35)); float is_road = smoothstep(3.0, 2.2, road);
		col *= mix(vec3(1.0), d.rgb * 3.0, near) * mix(1.0, 0.80, rut * is_road * near);
		n = normalize(n + vec3(dn.x, 0.0, -dn.y) * near * mix(0.75, 0.35, rut * is_road));
		float low = smoothstep(0.52, 0.30, d.a + (q.g - 0.5) * 0.9 - rut * is_road * 0.35);
		float puddle = smoothstep(0.55, 0.95, w) * low * smoothstep(0.93, 0.985, a.y) * max(is_road, 0.55 * (1.0 - k.b) * smoothstep(0.52, 0.62, q.r)) * near;
		rough = mix(0.95, 0.55, w * 0.8);
		vec3 ring = ripple(xz * 3.1, TIME * 1.3) + ripple(xz * 4.7 + 3.3, TIME * 1.1);
		n = normalize(mix(n, vec3(0.0, 1.0, 0.0) + vec3(ring.x, 0.0, ring.y) * rain * 0.25, puddle));
		col *= mix(1.0, 0.42, puddle); rough = mix(rough, 0.05, puddle); shine = puddle;
		col = mix(col, vec3(0.80, 0.84, 0.90) * mix(0.8, 1.0, d.a), snow * smoothstep(0.6, 0.85, n.y) * near);
	}
	ALBEDO = col * mix(1.0, 0.58, w);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = mix(0.12 + 0.3 * w, 0.6, shine);
	AO = mix(1.0, base.a, 0.8);
}

void light() {
	float l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0);
	DIFFUSE_LIGHT += l * LIGHT_COLOR * 0.31831;
	vec3 h = normalize(LIGHT + VIEW);
	float g = 2.0 / max(ROUGHNESS * ROUGHNESS * ROUGHNESS * ROUGHNESS, 0.0002);
	SPECULAR_LIGHT += pow(clamp(dot(NORMAL, h), 0.0, 1.0), g) * (g + 2.0) * 0.005 * SPECULAR_AMOUNT * l * LIGHT_COLOR * (1.0 - ROUGHNESS);
}
