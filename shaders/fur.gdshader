shader_type spatial;
// Animal coats: the colour painted on the skin, broken up by mottling and
// fine streaks of hair, with a soft sheen where the fur catches the light.
//
// Fur is not a smooth skin, so it is drawn with what makes it read as fur:
// the hairs lie in streaks that catch the light one by one, their tips are
// paler than their roots, the coat goes soft and bright at its edges where
// light passes through the hairs, and it is darker in the folds and on the
// underside, where little light reaches.

//
// Every animal is also marked with light: stripes, dapples, or the rings
// of its rosettes glow in a colour of its own kind, and beat with its blood.

#include "res://shaders/myth.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// The colour of this animal's markings of light, and how strong they are.
instance uniform vec3 glow_color : source_color = vec3(0.3, 0.8, 1.0);
instance uniform float glow = 0.0;
// How close its stripes lie, along the body. Below zero it is dappled
// with spots of light instead, as a fawn is with white.
instance uniform float glow_bands = 14.0;
// How long and shaggy this animal's coat is: 0 for a sleek one, 1 for a
// bear's. A shaggy coat hangs in clumps that break up its outline.
instance uniform float shag = 0.0;
// How strongly the coat is marked with dark rosettes, as a snowcat's is.
instance uniform float spots = 0.0;
instance uniform vec4 coat_dye : source_color = vec4(0.0);


#define TOON_RIM 0.5
#include "res://shaders/toon.gdshaderinc"

varying vec3 lpos;
varying vec3 wnormal;

float hair_at(vec3 p) {
	// Hair lies along the body, so the streaks are stretched that way.
	return texture(noise_tex, vec2(p.x * 7.0 + p.y * 9.0, p.z * 1.6 + p.y * 2.0)).r;
}

float fine_at(vec3 p) {
	return texture(noise_tex, vec2(p.x * 23.0 - p.y * 17.0, p.z * 5.0)).r;
}

void vertex() {
	lpos = VERTEX;
	if (shag > 0.0) {
		float clump = textureLod(noise_tex, VERTEX.zy * 2.1 + VERTEX.x * 1.3, 0.0).r;
		float lock = textureLod(noise_tex, VERTEX.zy * 6.3 - VERTEX.x * 4.1, 0.0).r;
		VERTEX += NORMAL * ((clump - 0.45) * 0.07 + (lock - 0.5) * 0.03) * shag;
	}
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float patch = texture(noise_tex, lpos.zy * 1.3 + lpos.x * 0.7).r;
	float hair = hair_at(lpos);
	float marks = 0.0;
	float fine = fine_at(lpos);
	vec3 col = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	col = mix(col, coat_dye.rgb * (0.14 + 1.9 * dot(col, vec3(0.3, 0.6, 0.1))), coat_dye.a);
	col *= mix(0.88, 1.08, patch) * mix(0.9 - 0.08 * shag, 1.07 + 0.04 * shag, hair) * mix(0.96, 1.03, fine);
	if (shag > 0.0) {
		// Long hair parts into locks, dark in the partings between them.
		float lock = texture(noise_tex, vec2(lpos.x * 5.3 + lpos.z * 4.7, lpos.y * 2.9 - lpos.z * 2.1)).r;
		col *= mix(1.0, mix(0.74, 1.12, smoothstep(0.34, 0.6, lock)), shag);
	}
	if (spots > 0.0) {
		// Rosettes: dark broken rings with a duller middle, on the back
		// and flanks and fading out towards the belly.
		vec3 q = lpos / 0.105;
		vec3 cell = floor(q);
		float near = 9.0;
		float pick = 0.0;
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				for (int k = -1; k <= 1; k++) {
					vec3 c = cell + vec3(float(i), float(j), float(k));
					vec3 h = fract(sin(vec3(dot(c, vec3(127.1, 311.7, 74.7)), dot(c, vec3(269.5, 183.3, 246.1)), dot(c, vec3(113.5, 271.9, 124.6)))) * 43758.5453);
					float d = length(q - c - 0.25 - h * 0.5);
					if (d < near) {
						near = d;
						pick = h.x;
					}
				}
			}
		}
		// Each ring is open on one side, and no two are quite alike.
		near += (hair - 0.5) * 0.22;
		float size = mix(0.3, 0.42, pick);
		float gap = smoothstep(0.38, 0.5, texture(noise_tex, lpos.zy * 6.0 + lpos.x * 5.0 + pick).r);
		float ring = smoothstep(size - 0.16, size - 0.1, near) * (1.0 - smoothstep(size, size + 0.06, near)) * gap;
		float middle = 1.0 - smoothstep(size - 0.16, size - 0.1, near);
		float where = smoothstep(-0.55, 0.1, wnormal.y);
		col = mix(col, col * 0.1, ring * spots * where);
		col = mix(col, col * 0.8, middle * spots * where);
		marks = ring * spots * where;
	}

	// The coat is shadowed underneath and in the folds between body and leg.
	float below = smoothstep(-0.85, 0.35, wnormal.y);
	col *= mix(vec3(0.56, 0.60, 0.84), vec3(1.17, 1.065, 0.91), below);

	// Tips paler than roots, seen most where the coat is seen edge-on.
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float tips = pow(edge, 2.2);
	col = mix(col, col * 1.4 + vec3(0.024), tips * 0.42);

	// Each streak of hair bends the light a little its own way.
	float step_size = 0.012;
	float hx = hair_at(lpos + vec3(step_size, 0.0, 0.0)) - hair;
	float hz = hair_at(lpos + vec3(0.0, 0.0, step_size)) - hair;
	float fx = fine_at(lpos + vec3(step_size * 0.4, 0.0, 0.0)) - fine;
	NORMAL_MAP = vec3(0.5 + hx * 0.6 + fx * 0.3, 0.5 + hz * 0.6, 1.0);
	NORMAL_MAP_DEPTH = 0.08 + 0.14 * shag;

	if (glow > 0.0 && spots <= 0.0) {
		float upper = smoothstep(-0.45, 0.3, wnormal.y);
		if (glow_bands > 0.0) {
			// Thin stripes that slant down over the back and flanks,
			// each wavering a little, narrowing and breaking up
			// towards the belly, with a bright heart.
			float wob = texture(noise_tex, lpos.zy * 0.6 + 0.2).r - 0.5;
			float s = sin((lpos.z + lpos.y * 0.35 + wob * 0.2) * glow_bands);
			float broken = smoothstep(0.32, 0.5, texture(noise_tex, lpos.zy * 1.7 + lpos.x + 0.3).r);
			float width = 0.11 * upper * broken;
			marks = smoothstep(1.0 - max(width, 0.001), 1.0 - width * 0.35, s) * step(0.001, width);
		} else {
			float dapple = texture(noise_tex, (lpos.zy * 0.9 + lpos.x * 0.6) * -glow_bands).r;
			marks = smoothstep(0.7, 0.75, dapple) * smoothstep(0.0, 0.5, wnormal.y);
		}
	}
	// The hair over a marking is bleached pale by it.
	col = mix(col, col * 0.5 + glow_color * 0.2, marks * min(glow, 1.0) * 0.8);

	// A cool undercoat and sun-bleached guard hairs surround each mark.
	float guard_hair = smoothstep(0.43, 0.72, fine * 0.65 + hair * 0.35);
	col *= mix(vec3(0.74, 0.84, 1.11), vec3(1.12, 1.04, 0.95), guard_hair);
	col *= mix(vec3(0.83, 0.87, 1.04), vec3(1.07, 1.03, 1.02), below);
	col *= 1.0 - 0.18 * surface_rain * below;
	ALBEDO = col * passing_shade(noise_tex, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz, TIME);
	float pulse = 0.78 + 0.22 * sin(TIME * 1.7 + lpos.z * 2.5);
	EMISSION = glow_color * marks * glow * pulse * mix(0.7, 1.15, hair) * glow_level(0.31) * 2.05;
	float fuzz = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO += col * fuzz * fuzz * (0.12 + 0.27 * hair);
	ROUGHNESS = mix(0.66, 0.91, fine) - surface_rain * 0.19 * below;
	SPECULAR = 0.3;
	// Light passing through the thin fur at the edges.
	BACKLIGHT = col * vec3(0.43, 0.30, 0.21);
	AO = mix(0.6, 1.0, below);
	AO_LIGHT_AFFECT = 0.25;
}
