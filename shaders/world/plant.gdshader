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
uniform vec4 leaves[9];          // per kind of tree: the colour of the season, how much of it (scripts/world/season.gd)
uniform vec4 blossom;            // colour of fruit trees in flower, share of the trees
uniform float petals = 1.0;      // 1 while the rhododendrons flower
uniform float snow = 9999.0;     // metres above the sea where it begins to lie
varying vec3 tint;
varying float sun;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float d = distance(root, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float end = to * mix(1.0, clamp(INSTANCE_CUSTOM.g, 0.25, 1.6), small_ends);
	float grow = mix(0.72, 1.0, smoothstep(from - band, from - band * 0.45, d)) * step(from - band, d);
	float shrink = mix(1.0, small_ends > 0.5 ? 0.0 : 0.72, smoothstep(end - band * 0.55, end, d)) * step(d, end);
	VERTEX *= (from < 0.0 ? 1.0 : grow) * shrink;
	vec3 own = COLOR.rgb * COLOR.rgb;
	if (COLOR.g > COLOR.r) {                                       // a leaf: it keeps its own light and dark
		int kind = int(INSTANCE_CUSTOM.a + 0.5);
		vec4 paint = kind < 3 && fract(INSTANCE_CUSTOM.r * 5.3) < blossom.a ? vec4(blossom.rgb, 0.9) : leaves[kind];
		own = mix(own, paint.rgb * dot(own, vec3(0.3, 0.6, 0.1)) * 3.4, paint.a);
	} else if (COLOR.r > COLOR.g * 2.5) VERTEX *= petals;
	own = mix(own, vec3(0.66, 0.72, 0.84), smoothstep(0.0, 25.0, root.y + 50.0 * (INSTANCE_CUSTOM.r - 0.5) - snow) * smoothstep(0.10, 0.55, NORMAL.y));
	float bend = sway * wind * 0.012 * VERTEX.y * VERTEX.y / (VERTEX.y + 4.0);
	float t = TIME * 1.1 + root.x * 0.11 + root.z * 0.07;
	vec3 lean = vec3(sin(t) + 0.4 * sin(t * 2.7 + VERTEX.y), 0.0, 0.6 * cos(t * 0.8 + VERTEX.x)) * bend;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * lean / max(dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), 0.01);
	tint = own * mix(vec3(0.86, 0.90, 0.96), vec3(1.14, 1.08, 0.94), INSTANCE_CUSTOM.r);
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
