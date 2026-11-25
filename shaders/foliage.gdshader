shader_type spatial;
// Tree and bush leaves: mottled colour, gentle sway, light glowing through.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
instance uniform vec3 tint : source_color = vec3(0.2, 0.5, 0.2);

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.2 + w.x * 0.5 + w.z * 0.4);
	VERTEX.x += sway * 0.035;
	VERTEX.z += sway * 0.02;
}

void fragment() {
	float n = texture(noise_tex, lpos.xy * 0.9 + lpos.z * 0.6).r;
	float n2 = texture(noise_tex, lpos.zy * 3.1).r;
	vec3 col = tint * mix(0.6, 1.25, n) * mix(0.85, 1.1, n2);
	ALBEDO = col;
	ROUGHNESS = 0.8;
	BACKLIGHT = col * 0.45;
}
