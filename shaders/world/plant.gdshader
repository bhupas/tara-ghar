shader_type spatial;
// Trees and stones: solid shapes, painted corner by corner. COLOR = square root of the colour, UV.x = soft shadow.
// Each detail level grows inside the one before it and only then the old one shrinks away, so nothing pops.
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
global uniform float wet;
global uniform float wind;
uniform float from = -1.0;       // metres from the camera where this level starts, -1 for the nearest level
uniform float to = 1e6;          // and ends
uniform float band = 9.0;        // metres it takes to change over
uniform float small_ends = 0.0;  // 1: small ones vanish sooner than big ones
uniform float sway = 1.0;
uniform float ghost = 0.0;       // 1: only throws a shadow
uniform float stripes = 0.0;
varying vec3 tint;
varying float sun;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float d = distance(root, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float end = to * mix(1.0, clamp(INSTANCE_CUSTOM.g, 0.25, 1.6), small_ends);
	float grow = mix(0.72, 1.0, smoothstep(from - band, from - band * 0.45, d)) * step(from - band, d);
	float shrink = mix(1.0, small_ends > 0.5 ? 0.0 : 0.72, smoothstep(end - band * 0.55, end, d)) * step(d, end);
	VERTEX *= (from < 0.0 ? 1.0 : grow) * shrink;
	float bend = sway * wind * 0.012 * VERTEX.y * VERTEX.y / (VERTEX.y + 4.0);
	float t = TIME * 1.1 + root.x * 0.11 + root.z * 0.07;
	vec3 lean = vec3(sin(t) + 0.4 * sin(t * 2.7 + VERTEX.y), 0.0, 0.6 * cos(t * 0.8 + VERTEX.x)) * bend;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * lean / max(dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), 0.01);
	tint = COLOR.rgb * COLOR.rgb * mix(vec3(0.86, 0.90, 0.96), vec3(1.14, 1.08, 0.94), INSTANCE_CUSTOM.r);
	sun = sun_over_hills(root.xz);
}

void fragment() {
	ALBEDO = tint * (FRONT_FACING ? 1.0 : 0.93) * mix(1.0, 0.75, wet);
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	AO = UV.x;
	AO_LIGHT_AFFECT = 0.45;
	FOG = air(VERTEX, INV_VIEW_MATRIX);
}

void light() { DIFFUSE_LIGHT += painted(dot(NORMAL, LIGHT) * 0.85 + 0.12) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun : 1.0) * LIGHT_COLOR * 0.31831; }
