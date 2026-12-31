shader_type canvas_item;
// The picture on a print, with soft edges however it lies. While it develops it is milky and green-grey at first, then come the dark shapes, then the colours, from the middle outwards.
uniform float done = 1.0;
varying vec2 at;

void vertex() { at = vec2(VERTEX_ID == 2 || VERTEX_ID == 3 ? 1.0 : 0.0, VERTEX_ID == 1 || VERTEX_ID == 2 ? 1.0 : 0.0); }

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb; float t = done * 1.35 - 0.49 * length(at - 0.5); float g = dot(c, vec3(0.3, 0.59, 0.11)); vec2 rim = min(at, 1.0 - at) / fwidth(at);
	vec3 shapes = mix(vec3(0.50, 0.55, 0.51), vec3(g) * vec3(0.86, 0.95, 0.88) * 0.8 + 0.12, smoothstep(0.05, 0.6, t));
	COLOR = vec4(mix(shapes, c, smoothstep(0.35, 1.0, t)), clamp(min(rim.x, rim.y), 0.0, 1.0));
}
