// The coloured air of the valley. In fragment(): FOG = air(VERTEX, INV_VIEW_MATRIX);
// World sets these globals every frame from the hour and the weather. The sky must end in air_far at the horizon.
global uniform vec4 air_near : source_color;    // colour of the first ridges, about 150 m away
global uniform vec4 air_far : source_color;     // colour of the last ridge
global uniform vec4 air_sun : source_color;     // colour towards the sun
global uniform vec3 sun_dir;                    // from the ground to the sun
global uniform float air_thick;                 // 1 clear, 3 haze, 12 thick mist

vec4 air(vec3 view_spot, mat4 to_world) {
	float d = length(view_spot);
	vec3 dir = (to_world * vec4(view_spot / max(d, 0.001), 0.0)).xyz;
	float t = 1.0 - exp(-max(d - 12.0, 0.0) * air_thick / 760.0);
	vec3 c = mix(air_near.rgb, air_far.rgb, smoothstep(0.10, 0.80, t));
	c = mix(c, air_sun.rgb, pow(max(dot(dir, sun_dir), 0.0), 5.0) * 0.75 * smoothstep(0.05, 0.6, t));
	return vec4(c, t * 0.97);
}
