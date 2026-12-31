shader_type spatial;
// A small flame with its light in the air: one card that always faces you. Its foot stands where the card stands, its uv say which corner is which.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float night;
instance uniform float level = 1.0;
const float CARD = 0.06;          // half of the card in the model
const float HALF = 0.26;          // half of the card on the screen, metres
varying float beat;
void vertex() {
	vec2 corner = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	vec3 foot = (MODEL_MATRIX * vec4(VERTEX - vec3(corner * CARD, 0.0), 1.0)).xyz;
	beat = TIME + foot.x * 7.0 + foot.z * 3.0;
	vec3 at = (VIEW_MATRIX * vec4(foot, 1.0)).xyz;
	at *= 1.0 - 0.02 / max(length(at), 0.1);
	vec2 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy;
	up = normalize(up + vec2(0.0, 0.01)) * max(length(up), 0.6);          // from above it gets shorter, but never flat
	vec2 side = normalize(vec2(up.y, -up.x));
	float big = HALF * length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * vec4(at + vec3(side * corner.x * big + up * (corner.y + 0.2) * big, 0.0), 1.0);
}
void fragment() {
	vec2 corner = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	vec2 p = corner * HALF + vec2(0.0, HALF * 0.2);
	float t = p.y / (0.115 * level * (1.0 + 0.07 * sin(beat * 11.0) * sin(beat * 4.3)));          // 0 at the foot, 1 at the tip
	p.x -= (0.008 * sin(beat * 3.1) + 0.003 * sin(beat * 9.0)) * t * t;
	float wide = 0.050 * sqrt(max(t, 0.0)) * max(1.0 - t, 0.0);
	float edge = wide - abs(p.x);
	float body = smoothstep(0.0, 0.002 + fwidth(p.x), edge);
	vec3 fire = mix(vec3(1.0, 0.30, 0.03), vec3(1.0, 0.80, 0.34), smoothstep(0.0, 0.7, edge / max(wide, 0.001))) * mix(0.5, 1.3, smoothstep(0.0, 0.3, t));
	float halo = pow(max(0.0, 1.0 - length(corner)), 2.4) * mix(0.15, 0.6, night) * level;
	ALBEDO = fire * body + vec3(1.0, 0.46, 0.14) * halo;
	ALPHA = body;
}
