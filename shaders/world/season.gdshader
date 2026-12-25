shader_type canvas_item;
// Paints the valley's map for one season, once, while the screen is dark (scripts/world/season.gd). Afterwards a season costs nothing.
// First the colours (alpha = openness; under .1 = water stands here), then the ways (blue = gravel over .35, snow under .25; alpha = height of the crop).
render_mode unshaded, blend_disabled;
uniform sampler2D colour_map : filter_nearest;
uniform sampler2D way_map : filter_nearest;
uniform sampler2D kinds_map : filter_nearest;
uniform sampler2D bump_map : filter_nearest;
uniform sampler2D crops_map : filter_nearest;
uniform sampler2D height_map : filter_nearest;
uniform sampler2D noise : filter_linear, repeat_enable;
uniform bool ways = false;
uniform vec4 grass;             // linear colour, how much of it
uniform float snow;             // metres
uniform float blown;            // 0 deep and soft, 1 most of it is gone with the wind
uniform vec4 fields[5];         // linear colour, height
uniform float water;
const vec2 STAR = vec2(509.16, 211.27);          // the hollow of the star at the pass ("Hollow" in tools/village_scene.gd), on this map

// how much of the ground round here is rice on level ground, 0 to 1: water gets a round shore instead of the steps of a map with one pixel a metre
float paddy(sampler2D crops, sampler2D bumps, vec2 uv) {
	float all = 0.0;
	for (int i = 0; i < 25; i++) {
		vec2 p = uv + (vec2(float(i % 5), float(i / 5)) - 2.0) / 2048.0; float crop = texture(crops, p).r * 255.0; vec2 b = texture(bumps, p).rg * 2.0 - 1.0;
		all += step(0.5, crop) * step(crop, 3.5) * step(dot(b, b), 0.14);
	}
	return all / 25.0;
}

vec3 paint(vec3 linear) { return pow(clamp(linear, 0.0, 1.0), vec3(1.0 / 2.2)); }

void fragment() {
	vec4 old = texture(colour_map, UV); vec4 way = texture(way_map, UV); vec4 kind = texture(kinds_map, UV);
	vec3 c = pow(old.rgb, vec3(2.2)); vec2 at = UV * 2048.0;
	vec2 b = texture(bump_map, UV).rg * 2.0 - 1.0; float flat_ = 1.0 - dot(b, b);
	int crop = int(texture(crops_map, UV).r * 255.0 + 0.5) - 1;

	// everything green or straw-coloured takes the colour of the season and keeps its own lights and darks; earth, stone and ways do not
	float green = smoothstep(0.50, 0.68, 1.0 - c.b / max(c.g, 0.001)) * smoothstep(1.75, 1.35, c.r / max(c.g, 0.001));
	c = mix(c, grass.rgb * dot(c, vec3(0.3, 0.6, 0.1)) * 3.4, grass.a * green);
	float tall = way.a; float open = max(old.a, 0.12);
	if (crop >= 0) {
		c = fields[crop].rgb * (0.94 + 0.12 * texture(noise, at * 0.013).b); tall = fields[crop].a;
	}
	if (water > 0.5) {
		float wet = paddy(crops_map, bump_map, UV);
		c = mix(c, vec3(0.20, 0.15, 0.09), smoothstep(0.26, 0.44, wet) * smoothstep(0.62, 0.48, wet) * 0.6); open *= smoothstep(0.54, 0.36, wet);
	}
	c = mix(c, vec3(0.36, 0.27, 0.12) * dot(c, vec3(0.3, 0.6, 0.1)) * 3.4, 0.75 * blown * green * smoothstep(280.0, 350.0, texture(height_map, UV).r));          // high up the grass is dry before the wind blows
	// snow: thin and in patches where it begins, only on the flatter faces of rock, less under trees. Below the line of this season none is left
	float drift = (texture(noise, at * 0.011).g - 0.5) * 120.0 + (texture(noise, at * 0.063).r - 0.5) * 70.0;
	drift = max(drift, mix(-35.0, -200.0, blown));          // deep snow leaves no holes high up
	float y = texture(height_map, UV).r;
	// the wind combs it: ridges a few metres apart, long in its own direction. What it takes first is the snow between them, and on steep ground
	float comb = texture(noise, vec2(dot(at, vec2(0.9, 0.44)) / 60.0, dot(at, vec2(-0.44, 0.9)) / 420.0)).r;
	float gone = 0.39 * blown;
	float stays = smoothstep(gone - 0.035, gone + 0.035, comb * 0.55 + texture(noise, at * 0.019).g * 0.45 + 0.35 * (flat_ - 0.88));
	vec3 bare = mix(vec3(0.24, 0.21, 0.12), vec3(0.29, 0.26, 0.25), smoothstep(0.35, 0.65, texture(noise, at * 0.05).b));
	c = mix(c, bare, smoothstep(0.50, 0.60, c.b) * max(smoothstep(60.0, 20.0, y - snow), smoothstep(0.3, 0.7, kind.a) * step(0.01, blown)));
	float above = y + drift - 12.0 * kind.b - snow; float hold = mix(0.52, 0.20, smoothstep(30.0, 240.0, above)) - 0.22 * (1.0 - blown) * smoothstep(20.0, 60.0, above);
	float lies = smoothstep(0.0, 7.0, above) * smoothstep(hold, hold + 0.10, flat_) * stays;
	// where the star fell all is deep snow, and on along the way you look from there: to the house
	vec2 far = at - STAR; far -= vec2(0.67, 0.74) * clamp(dot(far, vec2(0.67, 0.74)), 0.0, 5.0);
	float nest = smoothstep(7.0, 4.0, length(far)) * step(snow, 460.0); lies = max(lies, nest);
	vec3 white = vec3(0.57, 0.64, 0.80) * mix(0.86 + 0.26 * texture(noise, at * 0.012).r, 0.74 + 0.5 * comb, 0.3 + 0.7 * blown);
	c = mix(c, mix(white, vec3(0.47, 0.48, 0.55), smoothstep(1.3, 0.7, way.g * 6.0)), lies * (1.0 - 0.35 * smoothstep(1.3, 0.7, way.g * 6.0)));
	COLOR = ways ? vec4(way.rg, way.b > 0.35 ? way.b : max(0.10 * lies + 0.15 * lies * smoothstep(0.0, 45.0, above), 0.25 * nest), tall) : vec4(paint(c), open);
}
