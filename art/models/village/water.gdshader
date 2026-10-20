shader_type spatial;
// Water in channels, basins and spouts: falls down along steep faces, runs along the local z axis on flat ones.
#include "res://shaders/air.gdshaderinc"
varying vec3 at;
varying vec3 up;
void vertex() { at = VERTEX; up = NORMAL; }
void fragment() {
	float steep = smoothstep(0.8, 0.4, abs(normalize(up).y));
	vec2 p = mix(vec2(at.x * 9.0, at.z * 1.6 - TIME * 1.1), vec2((at.x + at.z) * 22.0, at.y * 1.8 + TIME * 3.4), steep);
	float line = sin(p.x + sin(p.y * 2.3) * 1.4) * 0.5 + 0.5;
	float gaps = sin(p.y * 6.0 + sin(p.x * 0.7) * 2.0) * 0.5 + 0.5;
	float foam = smoothstep(mix(0.86, 0.55, steep), 1.0, line * 0.6 + gaps * 0.4);
	ALBEDO = mix(COLOR.rgb, vec3(0.62, 0.74, 0.76), foam * mix(0.35, 0.8, steep));
	ROUGHNESS = mix(0.12, 0.5, foam);
	SPECULAR = 0.6;
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}
