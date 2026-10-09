// The colour of the open sky, used by the sky itself and by everything that mirrors it. It ends in air_far at the horizon.
#include "res://shaders/air.gdshaderinc"
uniform vec3 sky_top : source_color = vec3(0.35, 0.23, 0.42);
uniform vec3 sky_mid : source_color = vec3(0.85, 0.41, 0.37);
uniform float cloudy = 0.0;

vec3 open_sky(vec3 d) {
	float up = max(d.y, 0.0);
	vec3 c = mix(air_far.rgb, sky_mid, smoothstep(0.06, 0.40, up));
	c = mix(c, sky_top, smoothstep(0.30, 0.95, up));
	float s = max(dot(d, sun_dir), 0.0);
	return mix(c, air_sun.rgb, (pow(s, 6.0) * 0.35 + pow(s, 40.0) * 0.45) * (1.0 - cloudy));
}
