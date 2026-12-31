shader_type canvas_item;
// Water, roads and roofs of the map: one mesh for all of them (scripts/map_sheet.gd). However near you look, a line keeps its smooth edge, and no road gets thinner than one can see.
// CUSTOM0: to which side a point moves, half the width in metres, and what it is: 0 water, 1 path, 2 road, 3 roof.
uniform bool rim = false;                                  // drawn twice: first the rims of all lines, then the lines themselves, so that crossings are open
const vec4 INK[4] = {vec4(0.478, 0.776, 0.816, 1.0), vec4(1.0, 1.0, 0.99, 1.0), vec4(1.0, 0.784, 0.38, 1.0), vec4(0.855, 0.545, 0.42, 1.0)};
const vec4 RIM[4] = {vec4(0.33, 0.63, 0.70, 1.0), vec4(0.76, 0.69, 0.62, 1.0), vec4(0.85, 0.53, 0.20, 1.0), vec4(0.62, 0.32, 0.25, 1.0)};
const float LEAST[4] = {1.2, 1.3, 2.6, 1.8};               // half a width in points
varying flat vec4 ink; varying float side; varying flat float wide; varying flat vec3 light;          // light: the tablet is darker at night

void vertex() {
	light = COLOR.rgb;
	float zoom = length(MODEL_MATRIX[0].xy); int what = int(CUSTOM0.w + 0.5);
	wide = max(CUSTOM0.z * zoom, LEAST[what] * clamp(0.7 + zoom * 0.35, 0.8, 1.6)) + (rim ? 1.5 : 0.0);
	ink = rim ? RIM[what] : INK[what]; side = UV.y * (wide + 1.0); VERTEX += CUSTOM0.xy * (wide + 1.0) / zoom;
}

void fragment() { COLOR = vec4(ink.rgb * light, clamp((wide - abs(side)) / max(fwidth(side), 0.001) + 0.5, 0.0, 1.0)); }
