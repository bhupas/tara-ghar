shader_type spatial;
// The halo of a lamp. From afar it is a small golden star with a soft ring: never smaller than a few pixels, bigger at night.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float night;
instance uniform vec4 color : source_color = vec4(1.0, 0.62, 0.28, 1.0);
instance uniform float level = 1.0;
instance uniform float lift = 0.0;          // metres it hangs higher when you are far away
uniform float size = 0.55;
varying float far;
void vertex() {
	vec3 spot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	spot.y += lift * smoothstep(60.0, 180.0, distance(spot, CAMERA_POSITION_WORLD));
	vec3 middle = (VIEW_MATRIX * vec4(spot, 1.0)).xyz;
	far = length(middle);
	float s = max(size, far * mix(0.011, 0.024, night * smoothstep(60.0, 180.0, far)));
	middle *= 1.0 - max(min(0.25, far * 0.2), far * 0.03 - 1.5) / max(far, 0.01);          // in front of its own lantern, post and ground
	POSITION = PROJECTION_MATRIX * vec4(middle + vec3(VERTEX.xy * s, 0.0), 1.0);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float away = smoothstep(20.0, 160.0, far);
	float halo = pow(max(0.0, 1.0 - r), 2.6) * mix(0.35, 1.0, smoothstep(10.0, 120.0, far)) + smoothstep(mix(0.16, 0.20, night), 0.0, r) * away * (1.0 + night);
	ALBEDO = (color.rgb + vec3(0.25, 0.2, 0.12) * away * smoothstep(0.2, 0.0, r)) * halo * level * 1.5;
}
