shader_type spatial;
// Years of dust, laid over everything in a sleeping room. It clears outwards from the heart of the room.
render_mode blend_mix, depth_draw_never, diffuse_lambert, specular_disabled;
uniform vec3 colour : source_color = vec3(0.60, 0.58, 0.66);
uniform vec3 heart;
uniform vec4 clean;
uniform float cleared = 0.0;
uniform sampler2D swept : hint_default_black, filter_linear, repeat_disable;        // where the broom has been, see floor.gd
uniform mat4 to_floor;
uniform float blown = 0.0;
global uniform float night;
varying vec3 w;
varying float up;
varying vec2 at;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = (to_floor * vec4(w, 1.0)).xz;
	up = normalize((MODEL_NORMAL_MATRIX * NORMAL)).y;
}
void fragment() {
	float soft = 0.5 + 0.5 * sin(w.x * 2.3 + sin(w.z * 1.7) * 1.4) * sin(w.z * 1.9 + sin(w.x * 1.3));
	float a = mix(0.10, 0.42 + 0.25 * soft, smoothstep(0.35, 0.95, up));
	a *= smoothstep(clean.w * 0.7, clean.w, distance(w, clean.xyz) + step(clean.w, 0.001));
	a *= 1.0 - max(texture(swept, at).r, blown);
	float edge = distance(w, heart) - cleared;
	a *= smoothstep(-0.6, 0.1, edge);
	ALBEDO = colour * mix(vec3(0.50, 0.52, 0.72), vec3(1.0), COLOR.a);
	EMISSION = vec3(1.0, 0.55, 0.18) * 0.8 * smoothstep(0.7, 0.0, abs(edge)) * step(0.01, cleared) + vec3(0.35, 0.68, 1.0) * 0.035 * night;        // moonlight, as in room.gdshader
	ALPHA = clamp(a + 0.5 * smoothstep(0.5, 0.0, abs(edge)) * step(0.01, cleared), 0.0, 1.0);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.2;
}
