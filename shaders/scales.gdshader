shader_type spatial;
// A scaled hide, for the emberdrake: rows of small domed scales, each its
// own shade, with dark seams between them that glow a little like embers
// on the underside. Scales are glossier than fur and catch the light on
// their rounded tops.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
instance uniform vec3 ember = vec3(1.0, 0.35, 0.08);


#define TOON_RIM 0.45
#include "res://shaders/toon.gdshaderinc"

varying vec3 lpos;
varying vec3 wnormal;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void vertex() {
	lpos = VERTEX;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Laid out along the body and around it, so the rows run lengthwise.
	vec2 uv = vec2(lpos.z * 42.0, (lpos.y + abs(lpos.x) * 0.9) * 48.0);
	// Fade subpixel seams to a steady glow instead of flickering sparks.
	vec2 footprint = fwidth(uv);
	float detail = 1.0 - smoothstep(0.2, 0.85, max(footprint.x, footprint.y));
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	float near1 = 8.0;
	float near2 = 8.0;
	vec2 to_centre = vec2(0.0);
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = 0.5 + 0.35 * (hash2(cell + g) - 0.5);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < near1) {
				near2 = near1;
				near1 = d;
				to_centre = r;
				id = cell + g;
			} else if (d < near2) {
				near2 = d;
			}
		}
	}
	float seam = sqrt(near2) - sqrt(near1);
	float scale_top = mix(0.78, smoothstep(0.02, 0.22, seam), detail);

	vec3 col = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	float tint = mix(0.5, hash2(id).x, detail);
	float patch = texture(noise_tex, lpos.zy * 1.1 + lpos.x * 0.6).r;
	col *= mix(0.78, 1.18, tint) * mix(0.75, 1.2, patch);
	col *= mix(0.5, 1.0, scale_top);
	float below = smoothstep(-0.85, 0.35, wnormal.y);
	// Cool undersides and a narrow edge of reflected sky on the scales.
	col *= mix(vec3(0.48,0.54,0.8), vec3(1.12,1.04,0.94), below);
	float glint = smoothstep(0.68,0.8,1.0 - clamp(dot(NORMAL,VIEW),0.0,1.0));
	col += vec3(0.045,0.11,0.16) * glint * scale_top;
	ALBEDO = col;

	// Each scale is domed: its normal leans away from its centre.
	NORMAL_MAP = vec3(0.5 - to_centre.x * 0.55, 0.5 - to_centre.y * 0.55, 1.0);
	NORMAL_MAP_DEPTH = 0.45 * detail;
	ROUGHNESS = mix(0.75, 0.38, scale_top);
	SPECULAR = 0.5;
	RIM = 0.2;
	RIM_TINT = 0.4;
	AO = mix(0.55, 1.0, scale_top);
	// Heat shows in the seams of the belly and throat.
	// It runs like slow fire along the flanks and back too, in drifting
	// bands, and beats with the creature's breath.
	float band = smoothstep(0.5, 0.75, texture(noise_tex, vec2(lpos.z * 0.9 + TIME * 0.03, lpos.y * 1.4 + abs(lpos.x))).r);
	float warmth = (1.0 - scale_top) * mix(band * 0.9, 1.0, 1.0 - below) * (0.6 + 0.4 * patch);
	EMISSION = ember * warmth * (1.5 + 0.4 * sin(TIME * 1.6 + lpos.z * 3.0));
}
