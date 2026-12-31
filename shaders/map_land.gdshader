shader_type canvas_item;
// The land of the map in a few flat colours, cut cleanly at every zoom, with the shadow of the hills and thin contour lines. Pictures from tools/map.py.
uniform sampler2D relief : filter_linear_mipmap;
uniform vec3 land : source_color = vec3(0.925, 0.918, 0.816);
uniform vec3 forest : source_color = vec3(0.682, 0.816, 0.612);
uniform vec3 field : source_color = vec3(0.973, 0.878, 0.635);
uniform vec3 rock : source_color = vec3(0.863, 0.808, 0.741);
uniform vec3 snow : source_color = vec3(0.98, 0.985, 0.985);

varying flat vec3 light;          // the tablet is darker at night
void vertex() { light = COLOR.rgb; }

float cut(float a) { return clamp((a - 0.5) / max(fwidth(a), 0.03) + 0.5, 0.0, 1.0); }

void fragment() {
	vec4 kind = texture(TEXTURE, UV); vec3 hill = texture(relief, UV).rgb;
	vec3 c = mix(mix(mix(mix(land, forest, cut(kind.r)), field, cut(kind.g)), rock, cut(kind.b)), snow, cut(kind.a));
	float shade = (hill.r - 0.5) * 2.0; c = mix(c, c * vec3(0.74, 0.72, 0.76), clamp(-shade, 0.0, 1.0) * 0.6); c = mix(c, vec3(1.0, 0.995, 0.96), clamp(shade, 0.0, 1.0) * 0.45);
	vec2 turn = hill.gb - 0.5; vec2 slope = vec2(length(vec2(dFdx(turn.x), dFdx(turn.y))), length(vec2(dFdy(turn.x), dFdy(turn.y))));          // where the angle is 0 runs a contour line; where they stand too close for the picture there are none
	float line = turn.x > 0.0 ? clamp(1.1 - abs(turn.y) / max(length(slope), 0.0005), 0.0, 1.0) : 0.0;
	c = mix(c, c * vec3(0.80, 0.74, 0.70), line * 0.5 * smoothstep(0.30, 0.48, length(turn)) * smoothstep(0.0036, 0.0016, length(fwidth(UV))));
	vec2 rim = min(UV, 1.0 - UV); COLOR = vec4(c * light, smoothstep(0.03, 0.15, min(rim.x, rim.y)));          // the mountains around it are only paper
}
