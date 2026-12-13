// made by tools/house.py from art/models/house/leaf.gdshader
shader_type spatial;
// Ivy, weeds and marigolds: both sides, a little light shining through, moving with the wind.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
global uniform float wind;
instance uniform vec4 melt = vec4(0.0, 0.0, 0.0, 1e9);          // the middle of the house, and how far from it this model is gone: house.gd
instance uniform float behind = 0.0;          // metres further from the eye than it is, so that it shows only where the finer one has gone
varying float gone;
void vertex() {
	VERTEX += normalize((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD) * behind;
	gone = smoothstep(melt.w - 6.0, melt.w - 0.5, distance(CAMERA_POSITION_WORLD, melt.xyz));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * sin(TIME * 1.7 + w.x * 2.1 + w.z * 1.7 + w.y * 3.0) * 0.02 * wind * COLOR.a;
}
void fragment() {
	if (gone > 0.0 && gone >= fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) discard;
	ALBEDO = COLOR.rgb * mix(0.6, 1.0, COLOR.a);
	NORMAL = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	ROUGHNESS = 0.9;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.2;
	BACKLIGHT = COLOR.rgb * 0.5;
}
