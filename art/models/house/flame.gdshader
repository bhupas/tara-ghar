shader_type spatial;
// A small painted flame on an upright card that turns to you.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float level = 1.0;
void vertex() {
	vec3 to = normalize((INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz) * vec3(1.0, 0.0, 1.0));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), to);
	vec3 p = MODEL_MATRIX[3].xyz + (side * VERTEX.x + vec3(0.0, 1.0, 0.0) * VERTEX.y) * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float s = MODEL_MATRIX[3].x * 3.0 + MODEL_MATRIX[3].z * 5.0;
	p.x += (sin(p.y * 6.0 - TIME * 7.0 + s) * 0.22 + sin(p.y * 13.0 - TIME * 11.0 + s) * 0.10) * p.y;
	float tongues = 0.70 + 0.30 * sin(p.x * 7.0 + TIME * 3.0 + s);
	float body = smoothstep(1.0, 0.2, abs(p.x) / max(0.02, 0.78 * (1.0 - p.y / tongues)) ) * smoothstep(tongues, tongues * 0.5, p.y) * smoothstep(0.0, 0.08, p.y);
	ALBEDO = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.72, 0.28), smoothstep(0.35, 0.95, body)) * body * 1.8 * level;
}
