shader_type spatial;
// Ground: sand, grass, and rock blended by height, slope, and noise, and
// tinted by region: meadow, deep forest, red hills, moor, and snow.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 wpos;
varying vec3 wnormal;
varying float region;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	region = COLOR.r * 6.0;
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
	// Region borders fall on whole numbers; blend a little either side.
	float edge = (n2 - 0.5) * 0.12;
	vec3 forest = mix(vec3(0.17, 0.4, 0.15), vec3(0.11, 0.3, 0.12), n2);
	vec3 rust = mix(vec3(0.56, 0.42, 0.2), vec3(0.5, 0.3, 0.15), n2);
	vec3 moor = mix(vec3(0.3, 0.38, 0.33), vec3(0.24, 0.3, 0.3), n2);
	vec3 snow = vec3(0.9, 0.92, 0.95) * mix(0.92, 1.0, n2);
	grass = mix(grass, forest, smoothstep(1.92, 2.08, region + edge));
	grass = mix(grass, rust, smoothstep(2.92, 3.08, region + edge));
	grass = mix(grass, moor, smoothstep(3.92, 4.08, region + edge));
	grass = mix(grass, snow, smoothstep(4.9, 5.2, region + edge));
	grass *= mix(0.85, 1.1, n3);
	vec3 rock = vec3(0.44, 0.42, 0.39) * mix(0.75, 1.15, n2) * mix(0.9, 1.1, n3);

	vec3 col = mix(sand, grass, smoothstep(0.7, 1.6, h));
	col = mix(col, rock, smoothstep(0.22, 0.4, slope));
	col = mix(col, rock, smoothstep(10.0, 13.0, h));
	// Snow lies on everything flat in the far north.
	col = mix(col, snow, smoothstep(4.9, 5.2, region + edge) * (1.0 - smoothstep(0.3, 0.5, slope)) * smoothstep(0.7, 1.6, h));

	// Wet sand at the waterline, darker seabed below it.
	float wet = 1.0 - smoothstep(-0.05, 0.3, wpos.y);
	col *= mix(1.0, 0.62, wet);

	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.95, 0.55, wet);
}
