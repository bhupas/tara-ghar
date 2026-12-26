shader_type spatial;
// Matt things inside the house. The same look as shaders/solid.gdshader without shine, bumps and coloured air: a third of its cost.
// house.py writes the materials that use it from art/materials/.
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 mean = vec3(0.5);
uniform float repeats = 0.5;
uniform float grain : hint_range(0, 1) = 0.8;
global uniform float night;
instance uniform float indoors = 1.0;        // room.gd: the moonlight below is only for rooms
instance uniform vec4 wall_colour = vec4(0.0);        // paint (linear) for the upper wall and for the band below it; alpha 0: as it was. house_shell.py marks them in UV.
instance uniform vec4 band_colour = vec4(0.0);
void vertex() {
	vec4 paint = UV.x > 1.5 ? band_colour : UV.x > 0.5 ? wall_colour : vec4(0.0);
	COLOR.rgb = mix(COLOR.rgb, paint.rgb * dot(COLOR.rgb, vec3(0.3, 0.6, 0.1)) * UV.y, paint.a);        // the old light and dark patches show through
	vec3 a = abs(NORMAL);
	UV = (a.y > a.x && a.y > a.z ? VERTEX.xz : a.x > a.z ? vec2(VERTEX.z, -VERTEX.y) : vec2(VERTEX.x, -VERTEX.y)) * repeats;
}
void fragment() {
	vec3 t = min(texture(albedo_tex, UV).rgb / mean, vec3(2.2));
	ALBEDO = COLOR.rgb * mix(vec3(1.0), t, grain * 0.3) * mix(vec3(0.50, 0.52, 0.72), vec3(1.0), COLOR.a);
	EMISSION = vec3(0.35, 0.68, 1.0) * sqrt(dot(ALBEDO, vec3(0.3, 0.6, 0.1))) * 0.06 * night * indoors;        // a little moonlight: in the dark the eye sees no colours, only light and dark
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.2;
}
