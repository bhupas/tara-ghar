// made by tools/house.py from shaders/solid.gdshader
shader_type spatial;
// Every built thing: houses, tools, furniture. Vertex colour = the real colour, vertex alpha = baked soft shadow.
// The photo texture is only a faint grain, laid flat on each face in metres, so models need no UVs. See docs/style.md.
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/air.gdshaderinc"
global uniform float wet;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 mean = vec3(0.5);              // average linear colour of the texture
uniform float repeats = 0.5;                // times per metre
uniform float grain : hint_range(0, 1) = 0.8;
uniform float bump : hint_range(0, 2) = 0.8;
uniform float rough : hint_range(0, 1) = 0.9;
uniform float metal : hint_range(0, 1) = 0.0;
uniform float outdoors : hint_range(0, 1) = 1.0;
varying vec2 uv;
varying vec3 u_dir;
varying vec3 v_dir;
varying float up;
instance uniform vec4 melt = vec4(0.0, 0.0, 0.0, 1e9);          // the middle of the house, and how far from it this model is gone: house.gd
instance uniform float behind = 0.0;          // metres further from the eye than it is, so that it shows only where the finer one has gone
varying float gone;
void vertex() {
	VERTEX += normalize((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD) * behind;
	gone = smoothstep(melt.w - 6.0, melt.w - 0.5, distance(CAMERA_POSITION_WORLD, melt.xyz));
	vec3 a = abs(NORMAL);
	vec3 u = vec3(1.0, 0.0, 0.0);
	vec3 v = vec3(0.0, -1.0, 0.0);
	if (a.y > a.x && a.y > a.z) { v = vec3(0.0, 0.0, 1.0); }
	else if (a.x > a.z) { u = vec3(0.0, 0.0, 1.0); }
	uv = vec2(dot(VERTEX, u), dot(VERTEX, v)) * repeats;
	u_dir = MODELVIEW_NORMAL_MATRIX * u;
	v_dir = MODELVIEW_NORMAL_MATRIX * v;
	up = clamp((MODEL_NORMAL_MATRIX * NORMAL).y, 0.0, 1.0);
}
void fragment() {
	if (gone > 0.0 && gone >= fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) discard;
	vec3 t = min(texture(albedo_tex, uv).rgb / mean, vec3(2.2));
	vec2 n = texture(normal_tex, uv).xy * 2.0 - 1.0;
	float ao = COLOR.a;
	float w = wet * outdoors * smoothstep(0.35, 0.8, ao) * (0.45 + 0.55 * up);
	vec3 cool = mix(vec3(0.50, 0.52, 0.72), vec3(1.0), ao);          // corners go blue-violet, never black
	ALBEDO = COLOR.rgb * mix(vec3(1.0), t, grain * 0.3) * cool * mix(1.0, 0.55, w);
	NORMAL = normalize(NORMAL + (normalize(u_dir) * n.x - normalize(v_dir) * n.y) * bump * 0.45 * (1.0 - 0.6 * w));
	ROUGHNESS = mix(rough, 0.22, w);
	METALLIC = metal;
	SPECULAR = mix(0.3, 0.5, w);
	AO = ao;
	AO_LIGHT_AFFECT = 0.2;
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}
