shader_type spatial;
// The valley floor and its mountains, painted by tools/nature.py in flat facets and few colours. Photographs only add a faint grain near you.
render_mode specular_disabled;
#include "common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
uniform vec3 sky_mid : source_color = vec3(0.5, 0.8, 0.8);
global uniform float wet;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bump_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D kinds_map : filter_linear, repeat_disable;
uniform sampler2D way_map : filter_linear, repeat_disable;
uniform sampler2DArray detail : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float rain = 0.0;
uniform float grain = 0.24;
uniform vec3 verge = vec3(0.42, 0.37, 0.11);     // the strip of grass between the ruts
uniform float reach = 64.0;     // a patch with cells of s metres is used up to reach * s
varying vec2 xz;
varying float sun;

void vertex() {
	float cell = MODEL_MATRIX[0].x;
	vec2 w = MODEL_MATRIX[3].xz + VERTEX.xz * cell;
	float d = distance(w, CAMERA_POSITION_WORLD.xz) / (reach * cell);
	w -= mod(VERTEX.xz, 2.0) * cell * clamp((d - 0.86) / 0.11, 0.0, 1.0) * step(cell, 9.0);          // odd corners slide onto even ones before the patch is swapped
	xz = w;
	VERTEX = vec3((w.x - MODEL_MATRIX[3].x) / cell, textureLod(height_map, map_uv(w), 0.0).r, (w.y - MODEL_MATRIX[3].z) / cell);
	sun = sun_over_hills(w);
}

void fragment() {
	vec2 uv = map_uv(xz);
	vec4 base = texture(colour_map, uv);
	vec2 b = texture(bump_map, uv).rg * 2.0 - 1.0;
	vec3 n = vec3(b.x, sqrt(max(1.0 - dot(b, b), 0.02)), b.y);
	vec3 col = base.rgb;
	float near = 1.0 - smoothstep(40.0, 90.0, -VERTEX.z);
	col *= mix(1.0, 0.72, wet);
	if (near > 0.0) {
		vec4 k = texture(kinds_map, uv);
		vec4 way = texture(way_map, uv); float snowy = way.b < 0.35 ? smoothstep(0.03, 0.12, way.b) : 0.0;
		float road = road_from(way_map, uv, way.r); float is_road = smoothstep(2.3, 1.7, road);
		// the painted map has one pixel a metre; ways are drawn again here with a clean edge
		float wobble = (texture(noise, xz * 0.11).r - 0.5) * 1.1; float edge = 0.05 + fwidth(road);
		vec3 dirt = mix(vec3(0.67, 0.34, 0.15), verge, smoothstep(edge, -edge, road - 0.30 - wobble * 0.5));
		col = mix(col, dirt, smoothstep(edge, -edge, road - 1.95 - wobble * 0.8) * near);
		float trod = smoothstep(edge, -edge, way.g * 6.0 - 0.95 - wobble * 0.6) * (1.0 - step(0.5, way.b));
		col = mix(col, vec3(0.60, 0.47, 0.30), trod * near * (1.0 - is_road) * (1.0 - 0.85 * snowy));
		float layer = way.b > 0.5 ? 4.0 : is_road > 0.5 ? 2.0 : snowy > 0.5 ? 6.0 : n.y < 0.66 ? 5.0 : k.r > 0.5 ? 3.0 : k.b > 0.4 ? 1.0 : 0.0;
		vec4 d = texture(detail, vec3(xz * 0.4, layer));
		col *= mix(vec3(1.0), min(d.rgb * 3.0, vec3(1.8)), grain * near * (layer == 4.0 ? 2.0 : layer == 6.0 ? 0.6 : 1.0));
		float rut = smoothstep(0.46, 0.22, abs(road - 0.95)) * is_road;
		col *= mix(1.0, 0.86, rut * near);
		if (wet > 0.3) {
			// puddles: clear shapes that hold the sky
			float low = texture(noise, xz * 0.045).r + rut * 0.10 + max(is_road, trod) * 0.10;
			float puddle = smoothstep(0.755, 0.775, low * smoothstep(0.3, 1.0, wet)) * smoothstep(0.95, 0.985, n.y) * near;
			vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
			vec3 ring = ripple(xz * 2.6, TIME * 1.3) + ripple(xz * 4.1 + 3.3, TIME * 1.1);
			vec3 mirror = mix(air_near.rgb * 0.6, air_far.rgb * 0.85, smoothstep(0.6, 0.1, view.y)) + ring.z * rain * 0.10;
			col = mix(col, vec3(0.0), puddle * 0.85); EMISSION = mirror * puddle * 0.62;
		}
	}
	if (base.a < 0.10) {                                            // rice terraces under water: they hold the sky
		float water = smoothstep(0.10, 0.05, base.a); vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		col = mix(col, vec3(0.05, 0.07, 0.05), water * 0.9); EMISSION = mix(sky_mid * 0.75, air_far.rgb, smoothstep(0.55, 0.05, view.y)) * water * 0.70;
	}
	ALBEDO = col;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = mix(0.35, 1.0, base.a < 0.1 ? 1.0 : base.a) * (0.72 + 0.28 * n.y);
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}

void light() { DIFFUSE_LIGHT += painted(dot(NORMAL, LIGHT)) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR * 0.31831; }
