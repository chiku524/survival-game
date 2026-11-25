shader_type spatial;
// Animal coats: the colour painted on the skin, broken up by mottling and
// fine streaks of hair, with a soft sheen where the fur catches the light.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float patch = texture(noise_tex, lpos.zy * 1.3 + lpos.x * 0.7).r;
	// Hair lies along the body, so the streaks are stretched that way.
	float hair = texture(noise_tex, vec2(lpos.x * 7.0 + lpos.y * 9.0, lpos.z * 1.6 + lpos.y * 2.0)).r;
	float fine = texture(noise_tex, vec2(lpos.x * 23.0 - lpos.y * 17.0, lpos.z * 5.0)).r;
	vec3 col = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	col *= mix(0.72, 1.18, patch) * mix(0.8, 1.12, hair) * mix(0.88, 1.08, fine);
	ALBEDO = col;
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
	RIM = 0.35;
	RIM_TINT = 0.7;
}
