// The game's light: drawn as in a 3D anime rather than as in life.
//
// A surface is either in the light or in the shade, with a narrow soft step
// between them, not the long slow falloff of real light. The lit side is a
// flat bright tone, with a little brighter where the light strikes square on;
// the shade side keeps a cool violet wash of the light instead of going
// grey, so shadows read as colour. Edges turned towards the light catch a
// thin bright rim, and shiny things get a crisp spot of highlight instead of
// a soft gloss. Thin things that light passes through (leaves, skin, fur)
// glow on the side away from the light.
//
// Include it after the shader's own uniforms. Before including, a shader may
// set:
//   TOON_RIM    how bright the rim of light is (0 for none, as on the ground)
//   TOON_SHADE  the colour light leaves in the shade, as a share of the light
//   TOON_STEP   where the step from light to shade falls, from -1 to 1
//   TOON_SPEC   how strong the spot of highlight is

#ifndef TOON_RIM
#define TOON_RIM 0.35
#endif
#ifndef TOON_SHADE
#define TOON_SHADE vec3(0.19, 0.24, 0.40)
#endif
#ifndef TOON_STEP
#define TOON_STEP 0.0
#endif
#ifndef TOON_SPEC
#define TOON_SPEC 0.6
#endif

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// The sun's shadow is stepped too, so it falls as a clean shape; a
	// lamp's light still fades smoothly with distance, or it would ring.
	float shadow = LIGHT_IS_DIRECTIONAL ? smoothstep(0.3, 0.7, ATTENUATION) : 1.0;
	float reach = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float lit = smoothstep(TOON_STEP - 0.04, TOON_STEP + 0.04, ndl) * shadow;
	float square = smoothstep(0.62, 0.68, ndl) * shadow;
	// A narrow peach half-tone rounds the transition into cool shadow.
	float penumbra = smoothstep(TOON_STEP - 0.19, TOON_STEP, ndl) * shadow;
	vec3 half_tone = mix(TOON_SHADE, vec3(0.59, 0.44, 0.49), penumbra);
	vec3 tone = mix(half_tone, vec3(0.84, 0.85, 0.88), lit);
	tone += vec3(0.18, 0.15, 0.11) * square;
	vec3 light_in = LIGHT_COLOR * reach / PI;
	DIFFUSE_LIGHT += light_in * tone;

	// Light through thin stuff, seen from the far side.
	DIFFUSE_LIGHT += BACKLIGHT * light_in * smoothstep(0.0, 0.35, -ndl) * mix(0.4, 1.0, shadow);

	// A rim of light on edges turned towards the light.
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.62, 0.68, edge) * smoothstep(-0.15, 0.2, ndl) * shadow;
	DIFFUSE_LIGHT += light_in * rim * TOON_RIM;
	// Keep a sliver of sky light even on dark fabric and fur.
	if (LIGHT_IS_DIRECTIONAL) {
		SPECULAR_LIGHT += light_in * vec3(0.46, 0.68, 1.0) * TOON_RIM
			* smoothstep(0.72, 0.91, edge) * (0.23 + 0.36 * lit);
	}

	// A crisp spot of highlight, bigger on rougher things and fainter.
	vec3 half_dir = normalize(LIGHT + VIEW);
	float gloss = mix(180.0, 12.0, ROUGHNESS);
	float spot = smoothstep(0.45, 0.5, pow(clamp(dot(NORMAL, half_dir), 0.0, 1.0), gloss));
	float shine = (1.0 - ROUGHNESS) * (1.0 - ROUGHNESS);
	SPECULAR_LIGHT += LIGHT_COLOR * reach * spot * shine * lit * SPECULAR_AMOUNT * TOON_SPEC;
}
