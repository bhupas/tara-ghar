shader_type spatial;
// Free models with their own photo textures. Vertex alpha is baked soft shadow, as in shaders/solid.gdshader.
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D arm_tex : hint_default_white, filter_linear_mipmap;
void fragment() {
	vec3 arm = texture(arm_tex, UV).rgb;
	ALBEDO = texture(albedo_tex, UV).rgb * COLOR.rgb * mix(0.55, 1.0, COLOR.a);
	NORMAL_MAP = texture(normal_tex, UV).xyz;
	ROUGHNESS = arm.g;
	METALLIC = arm.b;
	AO = arm.r * COLOR.a;
	AO_LIGHT_AFFECT = 0.25;
}
