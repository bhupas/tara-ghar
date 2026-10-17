shader_type canvas_item;
// Nothing in the front layer is quite still: the wind takes the flags and the tips of the pines.
void vertex() { VERTEX.x += sin(TIME * 0.7) * 1.5; }
void fragment() {
	float w = smoothstep(0.30, 0.0, UV.y) * smoothstep(0.55, 0.65, UV.x);
	COLOR = texture(TEXTURE, UV + vec2(sin(UV.y * 60.0 + TIME * 2.2 + UV.x * 40.0) * 0.0009, sin(UV.x * 34.0 - TIME * 1.7) * 0.0030) * w);
}
