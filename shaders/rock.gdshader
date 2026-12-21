shader_type spatial;
// Boulders: mottled stone with dark veins, a rough surface, and moss and
// lichen where the top catches the rain.

#include "res://shaders/myth.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
instance uniform vec3 tint : source_color = vec3(0.5, 0.49, 0.46);
// The colour of the light in this stone's veins and in the lichen on it.
instance uniform vec3 glow : source_color = vec3(0.2, 1.0, 0.8);


#define TOON_RIM 0.25
#include "res://shaders/toon.gdshaderinc"

varying vec3 lpos;
varying vec3 wnormal;

void vertex() {
	lpos = VERTEX;
	wnormal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

// The same noise seen from three sides, so it wraps a round stone.
float wrap(vec3 p, float scale) {
	return (texture(noise_tex, p.xz * scale).r + texture(noise_tex, p.xy * scale + 0.37).r + texture(noise_tex, p.zy * scale + 0.71).r) / 3.0;
}

void fragment() {
	float big = wrap(lpos, 0.45);
	float mid = wrap(lpos, 1.9);
	float fine = wrap(lpos, 7.0);
	float vein = 1.0 - smoothstep(0.0, 0.035, abs(mid - 0.5));
	vec3 col = tint * mix(0.8, 1.15, big) * mix(0.92, 1.06, mid) * mix(0.97, 1.03, fine);
	col *= mix(1.0, 0.6, vein * 0.6);
	float top = smoothstep(0.35, 0.8, wnormal.y);
	float lichen = top * smoothstep(0.5, 0.62, mid);
	col = mix(col, vec3(0.3, 0.33, 0.2), lichen * 0.5);
	float moss = top * smoothstep(0.52, 0.66, big);
	col = mix(col, vec3(0.1, 0.16, 0.05) * mix(0.7, 1.3, fine), moss * 0.8);
	// Patinated upper planes and cool mineral deposits below ledges.
	vec3 strata = mix(vec3(0.72, 0.79, 0.99), vec3(1.14, 1.06, 0.91), smoothstep(-0.3, 0.86, wnormal.y));
	ALBEDO = col * mix(strata, vec3(1.0), moss);
	AO = mix(0.78, 1.0, smoothstep(-0.4, 0.42, wnormal.y));
	float damp = surface_rain * smoothstep(-0.22, 0.69, wnormal.y) * (1.0 - 0.72 * moss);
	ALBEDO *= mix(vec3(1.0), vec3(0.66, 0.72, 0.81), damp);
	ROUGHNESS = mix(mix(0.82, 1.0, moss), 0.34, damp);
	AO_LIGHT_AFFECT = 0.36;
	// The veins hold a thread of light, and the lichen glows after dark.
	float thread = 1.0 - smoothstep(0.0, 0.012, abs(mid - 0.5));
	EMISSION = glow * (thread * 1.8 + lichen * mix(0.3, 1.0, fine) * 0.7) * glow_level(0.2) * (0.8 + 0.2 * sin(TIME * 1.1 + big * 20.0));
	SPECULAR = 0.3;

	// Roughen the surface: tilt the normal by the slope of the stone's grain.
	float height = big * 0.034 + mid * 0.009 - vein * 0.003;
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
