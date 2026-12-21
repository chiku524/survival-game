shader_type spatial;
// Water: ripples that bend the view of the bed below, colour that deepens
// with depth, a mirror-like sheen at shallow angles, and foam at the shore.

#include "res://shaders/myth.gdshaderinc"

uniform sampler2D normal_a : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_b : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 shallow_color : source_color = vec3(0.13, 0.42, 0.42);
uniform vec3 deep_color : source_color = vec3(0.025, 0.1, 0.14);
// 1 for a sea of fire, as round the Ember Moon: it glows by day and night,
// and its foam is flame.
uniform float fire = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// How much water lies between the surface and whatever is seen at `uv`.
float water_behind(vec2 uv, float surface_z, mat4 inv_projection) {
	float depth = texture(depth_tex, uv).r;
	vec4 behind = inv_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return surface_z - behind.z / behind.w;
}

void fragment() {
	vec2 uv = wpos.xz;
	vec3 n1 = texture(normal_a, uv * 0.045 + TIME * vec2(0.012, 0.008)).rgb;
	vec3 n2 = texture(normal_b, uv * 0.13 - TIME * vec2(0.01, 0.015)).rgb;
	vec3 n3 = texture(normal_a, uv * 0.41 + TIME * vec2(-0.02, 0.017)).rgb;
	vec3 ripple = normalize(n1 + n2 + n3 * 0.6 - vec3(1.3, 1.3, 0.0));
	// Calmer far away, where ripples would only shimmer.
	float dist = length(VERTEX);
	float calm = 1.0 - smoothstep(60.0, 400.0, dist) * 0.7;
	NORMAL_MAP = vec3(ripple.xy * 0.5 * calm + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.9;

	float thickness = max(water_behind(SCREEN_UV, VERTEX.z, INV_PROJECTION_MATRIX), 0.0);
	// The bed seen through the ripples is shifted about, more in deep water.
	vec2 bent = SCREEN_UV + ripple.xy * 0.02 * calm * clamp(thickness, 0.0, 1.0) / (1.0 + dist * 0.05);
	float bent_thickness = water_behind(bent, VERTEX.z, INV_PROJECTION_MATRIX);
	if (bent_thickness < 0.0) {
		bent = SCREEN_UV;
		bent_thickness = thickness;
	}
	vec3 bed = texture(screen_tex, bent).rgb;

	// Water soaks up light with depth: red first, so the bed turns green-blue.
	float t = 1.0 - exp(-bent_thickness * 0.75);
	vec3 body = mix(shallow_color, deep_color, 1.0 - exp(-bent_thickness * 0.3));

	float churn = texture(noise_tex, uv * 0.25 + TIME * 0.03).r;
	float lap = sin(TIME * 1.3 + uv.x * 0.4 + uv.y * 0.3 + churn * 6.0) * 0.5 + 0.5;
	// Foam lies in a thin broken line where the water meets the shore,
	// laced rather than solid.
	float lace = texture(noise_tex, uv * 1.7 - TIME * 0.05).r;
	// Drawn as clean white bands, as foam is painted in an anime.
	float foam = (1.0 - smoothstep(0.14 + lap * 0.16, 0.18 + lap * 0.16, thickness)) * smoothstep(0.42, 0.48, churn + lap * 0.25) * smoothstep(0.38, 0.44, lace) * 0.9;

	// The water's own colour is lit like anything else; the bed seen through
	// it was lit already, so it is passed on as it is.
	float cover = clamp(t + foam, 0.0, 1.0) * smoothstep(0.0, 0.05, thickness);
	ALBEDO = mix(body, vec3(0.95, 0.97, 1.0), foam) * cover;
	// Seen through even a little water, the bed is dimmed and turned green-grey.
	EMISSION = bed * mix(vec3(1.0), vec3(0.5, 0.66, 0.62), clamp(bent_thickness * 1.4, 0.0, 1.0) * smoothstep(0.0, 0.05, thickness)) * (1.0 - cover);
	// Sea-light: the foam glows where it breaks, a band of light follows
	// the shallows, and sparks drift in the water further out.
	float shallows = (1.0 - smoothstep(0.2, 2.6, thickness)) * smoothstep(0.0, 0.1, thickness);
	float swirl = texture(noise_tex, uv * 0.6 + ripple.xy * 0.4 + TIME * 0.02).r;
	float sparks = smoothstep(0.74, 0.8, texture(noise_tex, uv * 2.9 + TIME * vec2(0.03, -0.02)).r) * smoothstep(0.45, 0.6, swirl);
	vec3 sea_light = mix(vec3(0.08, 0.85, 1.0), vec3(1.0, 0.55, 0.12), fire) * (foam * 2.2 + shallows * smoothstep(0.4, 0.7, swirl) * 0.5 + sparks * calm * 0.9 * (1.0 - smoothstep(40.0, 110.0, dist)));
	EMISSION += sea_light * glow_level(0.04);
	// Reuse the moving foam fields for refracted ribbons on the shallow bed.
	float caustic = 1.0 - smoothstep(0.012, 0.07, abs(swirl - lace + ripple.x * 0.24));
	float clear_water = (1.0 - fire) * (1.0 - night) * (1.0 - foam) * calm;
	EMISSION += vec3(0.13, 0.27, 0.22) * caustic * caustic * clear_water * shallows;
	float grazing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO += vec3(0.12, 0.18, 0.27) * grazing * grazing * cover * clear_water;
	// A second broken breaker follows the shore. Crossed ripples catch
	// small flecks of daylight on the crests, fading before they alias.
	float crest = abs(thickness - 0.48 - lap * 0.23 - churn * 0.18);
	float breaker = (1.0 - smoothstep(0.018, 0.065, crest)) * smoothstep(0.44, 0.61, lace);
	float flecks = smoothstep(0.67, 0.76, swirl) * smoothstep(0.58, 0.75, lace);
	float coast = smoothstep(0.0, 0.34, thickness) * (1.0 - smoothstep(24.0, 80.0, dist));
	EMISSION += (1.0 - night) * coast * (vec3(0.53, 0.94, 1.0) * (breaker + flecks * 2.2)
		+ vec3(0.01, 0.27, 0.29) * shallows * (0.6 + swirl));
	// A sea of fire: molten in slow churning swirls, brightest where it
	// is thin over rock, with a dark crust drifting on it.
	float crust = smoothstep(0.5, 0.66, texture(noise_tex, uv * 0.09 + TIME * vec2(0.004, 0.003)).r + swirl * 0.2);
	vec3 molten = mix(deep_color, shallow_color * 1.6, smoothstep(0.3, 0.8, swirl)) * (1.0 - crust * 0.85);
	EMISSION = mix(EMISSION, molten * (1.4 + 0.6 * lap) + shallow_color * shallows * 2.0, fire);
	ALBEDO = mix(ALBEDO, vec3(0.05, 0.03, 0.03) * crust, fire);
	ROUGHNESS = mix(0.04, 0.5, foam);
	SPECULAR = 0.5 * smoothstep(0.0, 0.05, thickness);
}
