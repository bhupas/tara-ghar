shader_type spatial;
// The halo of a lamp. It never gets smaller than a few pixels, so a lamp across the valley is still a small star.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform vec4 color : source_color = vec4(1.0, 0.62, 0.28, 1.0);
instance uniform float level = 1.0;
uniform float size = 0.55;
varying float far;
void vertex() {
	vec3 middle = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	far = length(middle);
	float s = max(size, far * 0.011);
	middle *= 1.0 - min(0.25, far * 0.2) / max(far, 0.01);
	POSITION = PROJECTION_MATRIX * vec4(middle + vec3(VERTEX.xy * s, 0.0), 1.0);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float halo = pow(max(0.0, 1.0 - r), 2.6) * mix(0.35, 1.0, smoothstep(10.0, 120.0, far)) + smoothstep(0.16, 0.0, r) * smoothstep(20.0, 160.0, far);
	ALBEDO = color.rgb * halo * level * 1.5;
}
