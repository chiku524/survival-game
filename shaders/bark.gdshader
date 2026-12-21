shader_type spatial;
// The trunks and boughs of trees: furrowed bark, with veins of the tree's
// own light running up from the roots and beating slowly, like sap.

#include "res://shaders/myth.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, repeat_enable, filter_linear_mipmap;
instance uniform vec3 glow : source_color = vec3(0.2, 1.0, 0.8);
instance uniform float glow_power = 1.0;


#define TOON_RIM 0.25
#include "res://shaders/toon.gdshaderinc"

varying vec3 lpos;
varying vec3 lnormal;

void vertex() {
	lpos = VERTEX;
	lnormal = NORMAL;
}

void fragment() {
	// Wrapped round the trunk by the way the bark faces.
	float around = atan(lnormal.x, lnormal.z) / 6.2832;
	// Whole turns of the noise go round the trunk, so no seam shows.
	vec2 uv = vec2(around * 2.0, lpos.y * 0.3);
	float furrow = texture(noise_tex, vec2(around * 16.0, lpos.y * 0.36)).r;
	float mottle = texture(noise_tex, vec2(around * 3.0, lpos.y * 0.4 + 0.4)).r;
	vec3 col = vec3(0.54, 0.4, 0.29) * mix(0.68, 1.05, smoothstep(0.3, 0.7, furrow)) * mix(0.92, 1.05, mottle);
	// Soft moss pockets climb furrows at the foot of each tree.
	float base = 1.0 - smoothstep(0.03, 0.78, lpos.y);
	float moss = base * smoothstep(0.39, 0.64, mottle + (furrow - 0.5) * 0.28);
	col = mix(col, vec3(0.28, 0.39, 0.18) * (0.68 + 0.6 * furrow), moss);
	float seep = surface_rain * (0.36 + 0.64 * furrow);
	ALBEDO = pow(col, vec3(2.2)) * (1.0 - 0.32 * base - 0.25 * seep);
	AO = 1.0 - 0.45 * base;
	AO_LIGHT_AFFECT = 0.33;
	ROUGHNESS = 1.0 - 0.42 * seep;
	NORMAL_MAP = texture(normal_tex, uv * vec2(4.0, 0.6)).rgb;
	NORMAL_MAP_DEPTH = 0.5;
	// Veins: thin wandering lines that climb the trunk, strongest at the
	// roots and thinning out into the boughs.
	float wander = texture(noise_tex, vec2(around * 2.0 + lpos.y * 0.05, lpos.y * 0.11)).r;
	float vein = 1.0 - smoothstep(0.0, 0.035, abs(wander - 0.5));
	float fine = 1.0 - smoothstep(0.0, 0.02, abs(texture(noise_tex, vec2(around * 4.0, lpos.y * 0.3) + 0.3).r - 0.5));
	float low = 1.0 - smoothstep(0.3, 3.4, lpos.y);
	float beat = 0.65 + 0.35 * sin(lpos.y * 2.5 - TIME * 1.3);
	EMISSION = glow * (vein + fine * 0.35) * mix(0.25, 1.0, low) * beat * glow_power * glow_level(0.3) * 2.6;
}
