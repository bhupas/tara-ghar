shader_type spatial;
// Trees and stones: solid shapes, painted corner by corner. COLOR = square root of the colour, UV.x = soft shadow.
// Every detail level slowly bends into the shape of the next one (CUSTOM0 and 1, toward() in tools/nature_models.py). Where they change over both look the same.
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "common.gdshaderinc"
#include "res://shaders/air.gdshaderinc"
global uniform float wet;
global uniform float wind;
uniform float from = -1.0;       // metres from the camera where this level starts, -1 for the nearest level
uniform float to = 1e6;          // and ends
uniform float melt = 1e6;        // from here on it bends into the next one, all of the way to the end
uniform float melted = 1e6;      // for the last level, which does not end: from here on it is all bent
uniform vec2 thins = vec2(1e6, 2e6);      // between these metres a far forest thins out to the first KEPT of its trees, and those grow wider (planted.gd)
uniform float small_ends = 0.0;  // 1: nothing comes after it. It shrinks away in the last 5 m, small ones sooner than big ones
uniform float sway = 1.0;
uniform vec4 leaves[9];          // per kind of tree: the colour of the season, how much of it (scripts/world/season.gd)
uniform vec4 blossom;            // colour of fruit trees in flower, share of the trees
uniform float petals = 1.0;      // 1 while the rhododendrons flower
uniform float snow = 9999.0;     // metres above the sea where it begins to lie
const float KEPT = 0.45;
varying vec3 tint;
varying float sun;

vec3 in_season(vec3 own, bool leaf, vec4 paint) {                  // a leaf keeps its own light and dark
	return leaf ? mix(own, paint.rgb * dot(own, vec3(0.3, 0.6, 0.1)) * 3.4, paint.a) : own;
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float d = distance(root, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	float end = to * mix(1.0, clamp(INSTANCE_CUSTOM.g, 0.25, 1.6), small_ends);
	int kind = int(INSTANCE_CUSTOM.a + 0.5);
	vec4 paint = kind < 3 && fract(INSTANCE_CUSTOM.r * 5.3) < blossom.a ? vec4(blossom.rgb, 0.9) : leaves[kind];
	vec3 own = in_season(COLOR.rgb * COLOR.rgb, COLOR.g > COLOR.r, paint);
	float bent = clamp((d - melt) / max(min(to, melted) - melt, 0.01), 0.0, 1.0);
	if (bent > 0.0) {
		vec3 next = next_colour(CUSTOM0.w);
		own = mix(own, in_season(next * next, next.g > next.r, paint), bent);
		VERTEX = mix(VERTEX, CUSTOM0.xyz, bent); NORMAL = mix(NORMAL, CUSTOM1.xyz, bent); UV.x = mix(UV.x, CUSTOM1.w, bent);
	}
	VERTEX *= step(from, d) * step(d, end) * mix(1.0, smoothstep(end, end - 5.0, d), small_ends);
	if (d > thins.x) {
		float rank = (fract(INSTANCE_CUSTOM.r * 13.7) - KEPT) / (1.0 - KEPT); float gone = mix(thins.y, mix(thins.x, thins.y, 0.2), clamp(rank, 0.0, 1.0));
		if (rank > 0.0) VERTEX *= 1.0 - smoothstep(mix(thins.x, gone, 0.4), gone, d);
		else VERTEX.xz *= mix(1.0, 1.4, smoothstep(thins.x, thins.y, d));
	}
	if (COLOR.r > COLOR.g * 2.5) VERTEX *= petals;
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
