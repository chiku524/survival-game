shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/myth.gdshaderinc"
#define TOON_RIM 0.24
#include "res://shaders/toon.gdshaderinc"

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 dye = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float lit = COLOR.a;
	ALBEDO = dye;
	ROUGHNESS = mix(0.64, 0.28, lit);
	SPECULAR = 0.38;
	EMISSION = dye * lit * (0.87 + 0.13 * sin(TIME * 2.2)) * glow_level(0.62) * 1.7;
}
