shader_type spatial;
// Ground: sand, grass, and rock blended by height, slope, and noise.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float n1 = texture(noise_tex, wpos.xz * 0.011).r;
	float n2 = texture(noise_tex, wpos.xz * 0.07).r;
	float n3 = texture(noise_tex, wpos.xz * 0.6).r;
	float h = wpos.y + (n2 - 0.5) * 0.9;
	float slope = 1.0 - wnormal.y;

	vec3 sand = vec3(0.82, 0.74, 0.53) * mix(0.9, 1.08, n3);
	vec3 grass = mix(vec3(0.33, 0.55, 0.2), vec3(0.22, 0.42, 0.16), n2);
	grass = mix(grass, vec3(0.5, 0.53, 0.24), smoothstep(0.52, 0.75, n1) * 0.55);
	grass *= mix(0.85, 1.1, n3);
	vec3 rock = vec3(0.44, 0.42, 0.39) * mix(0.75, 1.15, n2) * mix(0.9, 1.1, n3);

	vec3 col = mix(sand, grass, smoothstep(0.7, 1.6, h));
	col = mix(col, rock, smoothstep(0.22, 0.4, slope));
	col = mix(col, rock, smoothstep(8.0, 10.0, h));

	// Wet sand at the waterline, darker seabed below it.
	float wet = 1.0 - smoothstep(-0.05, 0.3, wpos.y);
	col *= mix(1.0, 0.62, wet);

	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.95, 0.55, wet);
}
