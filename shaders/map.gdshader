shader_type canvas_item;
// The paper map. Places you have not been near are still blank paper. Also used, small and round, as the minimap.
uniform sampler2D seen : filter_linear;
uniform vec2 middle = vec2(0.5);
uniform float zoom = 1.0;
uniform float turn = 0.0;
uniform float round_edge = 0.0;
void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p * zoom + middle;
	vec4 map = texture(TEXTURE, p);
	float known = smoothstep(0.15, 0.75, texture(seen, p).r + (fract(sin(dot(floor(p * 700.0), vec2(12.9, 78.2))) * 43758.5) - 0.5) * 0.12);
	vec3 blank = vec3(0.90, 0.82, 0.65);
	COLOR = vec4(mix(mix(blank, map.rgb, 0.12), map.rgb, known), 1.0);
	COLOR.rgb *= mix(1.0, 1.0 - 0.35 * smoothstep(0.8, 1.0, r), round_edge);
	COLOR.a = mix(1.0, smoothstep(1.0, 0.97, r) * 0.92, round_edge);
}
