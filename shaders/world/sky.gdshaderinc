// The colour of the open sky. Used by the sky itself, by the light it sends down, and by everything that mirrors it.
uniform vec3 sky_top = vec3(0.10, 0.22, 0.45);
uniform vec3 sky_low = vec3(0.55, 0.62, 0.68);
uniform vec3 sky_glow = vec3(0.9, 0.5, 0.2);     // around the sun
uniform vec3 sun_dir = vec3(-0.8, 0.4, 0.2);
uniform float cloudy = 0.0;

vec3 open_sky(vec3 d) {
	float up = max(d.y, 0.0);
	vec3 c = mix(sky_low, sky_top, 1.0 - pow(1.0 - up, 2.6));
	float s = max(dot(d, sun_dir), 0.0);
	c += sky_glow * (pow(s, 5.0) * 0.32 + pow(s, 48.0) * 0.55) * (1.0 - cloudy * 0.85);
	return c;
}
