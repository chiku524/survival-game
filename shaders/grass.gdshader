shader_type spatial;
render_mode cull_disabled;
// Grass blades: sway in the wind, darker at the root, lit like the ground,
// and shrinking into the turf with distance rather than popping out.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

// How far the blades round the player are under snow.
uniform float frost = 0.0;

varying float tip;
varying float patch;

void vertex() {
	tip = 1.0 - UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Taller and shorter in drifts, as real grass grows.
	patch = textureLod(noise_tex, w.xz * 0.045, 0.0).r;
	float far = length(w - CAMERA_POSITION_WORLD);
	VERTEX.y *= mix(0.55, 1.35, patch) * (1.0 - smoothstep(60.0, 92.0, far));
	float gust = textureLod(noise_tex, w.xz * 0.02 + TIME * 0.04, 0.0).r - 0.5;
	float flutter = sin(TIME * 2.3 + w.x * 1.7 + w.z * 1.3) * 0.03;
	float bend = (gust * 0.6 + flutter) * tip * tip;
	VERTEX.x += bend;
	VERTEX.z += bend * 0.6;
}

void fragment() {
	// Use the ground's up direction so both sides of a blade are lit evenly.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	// Clamp first: on very thin blades, anti-aliasing can push the interpolated
	// values out of range, and a negative colour turns into a glowing pixel.
	float up = clamp(tip, 0.0, 1.0);
	vec3 col = clamp(COLOR.rgb, 0.0, 1.0) * mix(0.42, 1.1, up) * mix(0.85, 1.1, patch);
	// Tips dry out to straw.
	col = mix(col, col * vec3(1.3, 1.15, 0.7), smoothstep(0.7, 1.0, up) * 0.5);
	col = mix(col, vec3(0.88, 0.9, 0.93), frost * mix(0.55, 0.9, up));
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = 0.6;
	SPECULAR = 0.25;
	BACKLIGHT = ALBEDO * 0.5;
	AO = mix(0.5, 1.0, up);
}
