shader_type spatial;
// Animal coats: the colour painted on the skin, broken up by mottling and
// fine streaks of hair, with a soft sheen where the fur catches the light.
//
// Fur is not a smooth skin, so it is drawn with what makes it read as fur:
// the hairs lie in streaks that catch the light one by one, their tips are
// paler than their roots, the coat goes soft and bright at its edges where
// light passes through the hairs, and it is darker in the folds and on the
// underside, where little light reaches.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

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
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float patch = texture(noise_tex, lpos.zy * 1.3 + lpos.x * 0.7).r;
	float hair = hair_at(lpos);
	float fine = fine_at(lpos);
	vec3 col = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	col *= mix(0.74, 1.16, patch) * mix(0.78, 1.14, hair) * mix(0.86, 1.1, fine);

	// The coat is shadowed underneath and in the folds between body and leg.
	float below = smoothstep(-0.85, 0.35, wnormal.y);
	col *= mix(0.5, 1.0, below);

	// Tips paler than roots, seen most where the coat is seen edge-on.
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float tips = pow(edge, 2.2);
	col = mix(col, col * 1.4 + vec3(0.012), tips * 0.32);

	// Each streak of hair bends the light a little its own way.
	float step_size = 0.012;
	float hx = hair_at(lpos + vec3(step_size, 0.0, 0.0)) - hair;
	float hz = hair_at(lpos + vec3(0.0, 0.0, step_size)) - hair;
	float fx = fine_at(lpos + vec3(step_size * 0.4, 0.0, 0.0)) - fine;
	NORMAL_MAP = vec3(0.5 + hx * 0.6 + fx * 0.3, 0.5 + hz * 0.6, 1.0);
	NORMAL_MAP_DEPTH = 0.35;

	ALBEDO = col;
	ROUGHNESS = mix(0.72, 0.95, fine);
	SPECULAR = 0.3;
	// Light passing through the thin fur at the edges.
	RIM = 0.55;
	RIM_TINT = 0.6;
	BACKLIGHT = col * 0.25;
	AO = mix(0.6, 1.0, below);
	AO_LIGHT_AFFECT = 0.25;
}
