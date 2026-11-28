shader_type spatial;
// Ground: sand, turf, bare earth, and rock blended by height, slope, and
// noise, tinted by region (meadow, deep forest, red hills, moor, and snow),
// with a rough surface that catches the light.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_a : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_b : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

// Snow lies in every region from this one upward: the season moves it.
uniform float snow_line = 5.0;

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
	float n4 = texture(noise_tex, wpos.xz * 0.23 + 0.4).r;
	float h = wpos.y + (n2 - 0.5) * 0.9;
	float slope = 1.0 - wnormal.y;

	vec3 sand = mix(vec3(0.76, 0.68, 0.5), vec3(0.66, 0.58, 0.42), n4) * mix(0.88, 1.08, n3);
	vec3 grass = mix(vec3(0.3, 0.43, 0.16), vec3(0.19, 0.32, 0.12), n2);
	grass = mix(grass, vec3(0.46, 0.46, 0.22), smoothstep(0.52, 0.75, n1) * 0.55);
	// Region borders fall on whole numbers; blend a little either side.
	float edge = (n2 - 0.5) * 0.12;
	vec3 forest = mix(vec3(0.17, 0.31, 0.13), vec3(0.11, 0.23, 0.1), n2);
	vec3 rust = mix(vec3(0.5, 0.39, 0.2), vec3(0.44, 0.28, 0.15), n2);
	vec3 moor = mix(vec3(0.29, 0.34, 0.27), vec3(0.23, 0.27, 0.24), n2);
	vec3 snow = vec3(0.9, 0.92, 0.95) * mix(0.92, 1.0, n2);
	float snowy = smoothstep(snow_line - 0.1, snow_line + 0.2, region + edge);
	grass = mix(grass, forest, smoothstep(1.92, 2.08, region + edge));
	grass = mix(grass, rust, smoothstep(2.92, 3.08, region + edge));
	grass = mix(grass, moor, smoothstep(3.92, 4.08, region + edge));
	grass *= mix(0.8, 1.12, n3);
	// Bare earth shows through in patches, most of all under the trees.
	vec3 earth = mix(vec3(0.31, 0.26, 0.18), vec3(0.23, 0.19, 0.14), n3);
	float bare = smoothstep(0.56, 0.72, n4 * 0.6 + n2 * 0.4) * 0.5;
	grass = mix(grass, earth, bare);
	grass = mix(grass, snow, snowy);
	// Rock in bands, as if laid down in layers.
	float strata = texture(noise_tex, vec2(wpos.y * 0.35 + n2 * 0.6, n1)).r;
	vec3 rock = mix(vec3(0.4, 0.38, 0.35), vec3(0.5, 0.46, 0.4), strata) * mix(0.7, 1.15, n2) * mix(0.85, 1.1, n3);

	vec3 col = mix(sand, grass, smoothstep(0.7, 1.6, h));
	float rocky = max(smoothstep(0.22, 0.4, slope), smoothstep(10.0, 13.0, h));
	col = mix(col, rock, rocky);
	// Snow lies on everything flat in the far north.
	col = mix(col, snow, snowy * (1.0 - smoothstep(0.3, 0.5, slope)) * smoothstep(0.7, 1.6, h));

	// Wet sand at the waterline, darker seabed below it.
	float wet = 1.0 - smoothstep(-0.05, 0.3, wpos.y);
	col *= mix(1.0, 0.6, wet);

	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.95, 0.5, wet);
	SPECULAR = 0.3;

	// Small bumps: coarse on rock and earth, fine on sand, soft under snow.
	vec2 bump = (texture(normal_a, wpos.xz * 0.19).rg - 0.5) * 2.0 + (texture(normal_b, wpos.xz * 0.83).rg - 0.5) * 1.4;
	float rough = mix(mix(0.35, 0.55, bare), 1.1, rocky) * mix(1.0, 0.35, snowy);
	vec3 n = normalize(wnormal + vec3(bump.x, 0.0, bump.y) * rough * 0.5);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
