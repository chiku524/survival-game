shader_type spatial;
// Ground: sand, turf, bare earth, and rock blended by height, slope, and
// noise, tinted by region (meadow, deep forest, red hills, moor, and snow),
// with a rough surface that catches the light.

#include "res://shaders/myth.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_a : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_b : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

// Snow lies in every region from this one upward: the season moves it.
uniform float snow_line = 5.0;


#define TOON_RIM 0.0
#define TOON_SPEC 0.3
#include "res://shaders/toon.gdshaderinc"

varying vec3 wpos;
varying vec3 wnormal;
varying float region;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	region = COLOR.r * 10.0;
}

void fragment() {
	float n1 = texture(noise_tex, wpos.xz * 0.011).r;
	float n2 = texture(noise_tex, wpos.xz * 0.07).r;
	float n3 = texture(noise_tex, wpos.xz * 0.6).r;
	float n4 = texture(noise_tex, wpos.xz * 0.23 + 0.4).r;
	float h = wpos.y + (n2 - 0.5) * 0.9;
	float slope = 1.0 - wnormal.y;

	float n5 = texture(noise_tex, wpos.xz * 2.3 + 0.17).r;
	// Sand: drifts of paler and darker grains, with shell grit and pebbles.
	vec3 sand = mix(vec3(0.94, 0.84, 0.66), vec3(0.72, 0.62, 0.44), n4) * mix(0.95, 1.03, n3) * mix(0.97, 1.02, n5);
	sand = mix(sand, vec3(0.42, 0.39, 0.34), smoothstep(0.66, 0.74, n5) * 0.45);
	vec3 grass = mix(vec3(0.44, 0.61, 0.29), vec3(0.18, 0.45, 0.34), n2);
	// Drier, yellower turf in broad drifts, and clover-dark patches.
	grass = mix(grass, vec3(0.71, 0.72, 0.36), smoothstep(0.5, 0.75, n1) * 0.6);
	grass = mix(grass, vec3(0.16, 0.24, 0.11), smoothstep(0.6, 0.72, n4) * 0.35);
	grass *= mix(0.97, 1.02, n5);
	// Region borders fall on whole numbers; blend a little either side.
	float edge = (n2 - 0.5) * 0.12;
	vec3 forest = mix(vec3(0.15, 0.43, 0.32), vec3(0.1, 0.25, 0.14), n2);
	// Fallen needles and leaf litter on the forest floor.
	forest = mix(forest, vec3(0.3, 0.22, 0.14), smoothstep(0.45, 0.7, n4) * 0.5);
	vec3 rust = mix(vec3(0.69, 0.40, 0.21), vec3(0.44, 0.28, 0.15), n2);
	vec3 moor = mix(vec3(0.42, 0.39, 0.51), vec3(0.24, 0.25, 0.21), n2);
	// Heather in purple-brown drifts.
	moor = mix(moor, vec3(0.61, 0.34, 0.52), smoothstep(0.55, 0.75, n1) * 0.45);
	vec3 snow = vec3(0.9, 0.92, 0.95) * mix(0.92, 1.0, n2);
	// The moons keep their own: the Rime Moon is always under snow, and the
	// others never are.
	float moon = step(5.5, region);
	float snowy = mix(smoothstep(snow_line - 0.1, snow_line + 0.2, region + edge), step(7.5, region), moon);
	grass = mix(grass, forest, smoothstep(1.92, 2.08, region + edge));
	grass = mix(grass, rust, smoothstep(2.92, 3.08, region + edge));
	grass = mix(grass, moor, smoothstep(3.92, 4.08, region + edge));
	// Broad painted sweeps crossing the smaller patches of turf.
	float sweep = smoothstep(0.48, 0.54, n1 * 0.68 + n2 * 0.25 + n3 * 0.07);
	grass *= mix(vec3(0.88, 0.97, 1.08), vec3(1.12, 1.04, 0.91), sweep);
	// Bare earth shows through in patches, most of all under the trees.
	vec3 earth = mix(vec3(0.42, 0.32, 0.2), vec3(0.36, 0.27, 0.17), n3) * mix(0.96, 1.03, n5);
	float bare = smoothstep(0.54, 0.72, n4 * 0.6 + n2 * 0.4) * 0.6;
	grass = mix(grass, earth, bare);
	grass = mix(grass, snow, snowy);
	// Rock in bands, as if laid down in layers.
	float strata = texture(noise_tex, vec2(wpos.y * 0.35 + n2 * 0.6, n1)).r;
	vec3 rock = mix(vec3(0.4, 0.38, 0.35), vec3(0.5, 0.46, 0.4), strata) * mix(0.85, 1.1, n2) * mix(0.96, 1.04, n3);

	vec3 col = mix(sand, grass, smoothstep(0.7, 1.6, h));
	float rocky = max(smoothstep(0.22, 0.4, slope), smoothstep(10.0, 13.0, h));
	col = mix(col, rock, rocky);
	// Snow lies on everything flat in the far north.
	col = mix(col, snow, snowy * (1.0 - smoothstep(0.3, 0.5, slope)) * smoothstep(0.7, 1.6, h));

	// The moons' ground. The Ember Moon is black ash over basalt; the Glimmer
	// Moon is dark violet moss over lilac sand; the Rime Moon is snow on
	// blue-grey rock, and ice where it is steep.
	vec3 ash = mix(vec3(0.15, 0.13, 0.13), vec3(0.22, 0.18, 0.16), n2) * mix(0.8, 1.1, n3) * mix(0.9, 1.06, n5);
	vec3 basalt = mix(vec3(0.08, 0.075, 0.08), vec3(0.16, 0.14, 0.13), strata) * mix(0.8, 1.1, n3);
	vec3 cinder = mix(vec3(0.24, 0.2, 0.18), vec3(0.3, 0.17, 0.12), n4);
	vec3 ember_col = mix(mix(cinder, ash, smoothstep(0.7, 1.6, h)), basalt, rocky);
	vec3 moss = mix(vec3(0.2, 0.16, 0.3), vec3(0.12, 0.11, 0.22), n2) * mix(0.85, 1.1, n3);
	moss = mix(moss, vec3(0.1, 0.22, 0.26), smoothstep(0.55, 0.75, n1) * 0.5);
	vec3 lilac = mix(vec3(0.56, 0.5, 0.6), vec3(0.45, 0.4, 0.52), n4) * mix(0.9, 1.06, n5);
	vec3 violet_rock = mix(vec3(0.27, 0.25, 0.33), vec3(0.36, 0.32, 0.42), strata) * mix(0.8, 1.1, n3);
	vec3 glimmer_col = mix(mix(lilac, moss, smoothstep(0.7, 1.6, h)), violet_rock, rocky);
	vec3 ice = mix(vec3(0.55, 0.68, 0.78), vec3(0.42, 0.52, 0.62), strata);
	vec3 rime_rock = mix(vec3(0.4, 0.44, 0.5), vec3(0.5, 0.55, 0.6), strata) * mix(0.8, 1.1, n3);
	vec3 rime_col = mix(snow, mix(rime_rock, ice, smoothstep(0.45, 0.7, n1)), rocky);
	vec3 moon_col = mix(ember_col, glimmer_col, step(6.5, region));
	moon_col = mix(moon_col, rime_col, step(7.5, region));
	col = mix(col, moon_col, moon);

	// Wet sand at the waterline, darker seabed below it.
	// Scalloped swash line and fine sand ripples left by receding water.
	float coast = (1.0 - moon) * (1.0 - rocky) * (1.0 - snowy);
	float tide = wpos.y + coast * (0.17 * (n4 - 0.5) + 0.045 * (n3 - 0.5));
	float wet = 1.0 - smoothstep(-0.05, 0.3, tide);
	float swash = 1.0 - smoothstep(0.008, 0.054, abs(tide - 0.26));
	float sandbar = smoothstep(-0.35, 0.02, tide) * (1.0 - smoothstep(0.4, 0.94, tide));
	float close_sand = 1.0 - smoothstep(10.0, 38.0, length(VERTEX));
	float ridges = sin(27.0 * tide + n2 * 6.0 + wpos.x * 1.8 + wpos.z * 1.4);
	col *= 1.0 + coast * (ridges * 0.045 * close_sand * sandbar - swash * 0.12);
	// Broken patches of reflected sky gather on level, exposed soil.
	float damp = surface_rain * (1.0 - snowy) * smoothstep(-0.04, 0.23, tide);
	float pool = damp * (1.0 - smoothstep(0.012, 0.09, slope))
		* smoothstep(0.54, 0.61, n2 * 0.66 + n4 * 0.34) * (0.37 + bare);
	col *= 1.0 - damp * 0.095 - pool * 0.14;
	col *= mix(1.0, 0.6, wet);
	// Broad pigment changes on grassland, cool pockets in the low ground.
	float meadow = (1.0 - moon) * (1.0 - snowy) * (1.0 - rocky) * smoothstep(0.6, 2.4, h);
	vec3 wash = mix(vec3(0.80, 0.93, 1.14), vec3(1.07, 1.04, 0.87), smoothstep(0.28, 0.75, n2));
	col *= mix(vec3(1.0), wash, meadow * 0.8);
	float fleck = smoothstep(0.64, 0.76, n5) * smoothstep(0.3, 0.75, n3);
	col += vec3(0.054, 0.04, 0.022) * fleck * (1.0 - snowy);

	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2)) * passing_shade(noise_tex, wpos.xz, TIME);
	ROUGHNESS = mix(0.93 - damp * 0.14, 0.31, max(wet, pool));
	SPECULAR = 0.3;

	// Small bumps: coarse on rock and earth, fine on sand, soft under snow.
	vec2 bump = (texture(normal_a, wpos.xz * 0.19).rg - 0.5) * 2.0 + (texture(normal_b, wpos.xz * 0.83).rg - 0.5) * 1.4;
	float rough = mix(mix(0.35, 0.55, bare), 1.1, rocky) * mix(1.0, 0.35, snowy);
	vec3 n = normalize(wnormal + vec3(bump.x, 0.0, bump.y) * rough * 0.16 * (1.0 - pool));
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), pool * 0.85));

	// Veins of light run through the ground like roots, in each region's
	// colour: broad wandering ones, a finer web between them, and specks
	// of glowing moss. They beat slowly, and show most at night.
	vec3 light = region_glow(region + edge);
	float wander = texture(noise_tex, wpos.xz * 0.021 + 0.31).r + (n2 - 0.5) * 0.05;
	float vein = 1.0 - smoothstep(0.0, 0.0045, abs(wander - 0.5));
	float halo = 1.0 - smoothstep(0.0, 0.016, abs(wander - 0.5));
	float web = 1.0 - smoothstep(0.0, 0.008, abs(n4 - 0.5 + (n3 - 0.5) * 0.08));
	float speck = smoothstep(0.76, 0.82, n5) * smoothstep(0.55, 0.7, n2);
	float beat = 0.7 + 0.3 * sin(TIME * 0.8 + wander * 60.0 + wpos.x * 0.05);
	float land = smoothstep(0.4, 1.2, h) * (1.0 - snowy * 0.5);
	// The Ember Moon is split by cracks of fire that glow even by day.
	float ember = moon * (1.0 - step(6.5, region));
	float crack = (1.0 - smoothstep(0.0, 0.012, abs(wander - 0.5))) + web * 0.6;
	// Wet sand at the water's edge sparkles with sea-light.
	float shore = wet * smoothstep(-1.2, -0.1, wpos.y) * smoothstep(0.62, 0.72, n5);
	EMISSION = light * light * (vein * 0.55 + halo * 0.04 + web * 0.16 * smoothstep(0.45, 0.6, n1) + speck * 0.22) * land * beat * glow_level(0.12)
		+ vec3(0.1, 0.9, 1.0) * shore * glow_level(0.0) * 1.2 * (1.0 - moon)
		+ vec3(1.0, 0.32, 0.06) * crack * beat * ember * glow_level(0.45) * 2.2;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
