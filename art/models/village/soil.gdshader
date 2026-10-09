shader_type spatial;
// Garden soil: darker and a little shiny when the bed is watered or it rains.
#include "res://shaders/air.gdshaderinc"
global uniform float wet;
uniform sampler2D dirt : source_color, filter_linear_mipmap, repeat_enable;
instance uniform float soaked = 0.0;
varying vec2 uv;
void vertex() { uv = VERTEX.xz * 0.6; }
void fragment() {
	float w = max(soaked, wet);
	ALBEDO = COLOR.rgb * mix(vec3(1.0), min(texture(dirt, uv).rgb / vec3(0.209, 0.088, 0.036), vec3(2.0)), 0.6) * mix(1.0, 0.42, w) * mix(0.6, 1.0, COLOR.a);
	ROUGHNESS = mix(0.95, 0.55, w);
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}
