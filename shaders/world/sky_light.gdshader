shader_type sky;
// Not seen. Only the soft light from the sky: changes slowly, so it costs nothing on most frames.
#include "sky.gdshaderinc"
uniform vec3 ground_glow = vec3(0.12, 0.12, 0.08);
void sky() { COLOR = mix(ground_glow, open_sky(EYEDIR), smoothstep(-0.25, 0.1, EYEDIR.y)); }
