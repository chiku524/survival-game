shader_type spatial;
render_mode cull_disabled;
// Grass blades: sway in the wind, darker at the root, lit like the ground.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying float tip;

void vertex() {
	tip = 1.0 - UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = textureLod(noise_tex, w.xz * 0.02 + TIME * 0.04, 0.0).r - 0.5;
	float flutter = sin(TIME * 2.3 + w.x * 1.7 + w.z * 1.3) * 0.04;
	float bend = (gust * 0.7 + flutter) * tip * tip;
	VERTEX.x += bend;
	VERTEX.z += bend * 0.6;
}

void fragment() {
	// Use the ground's up direction so both sides of a blade are lit evenly.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	// Clamp first: on very thin blades, anti-aliasing can push the interpolated
	// values out of range, and a negative colour turns into a glowing pixel.
	vec3 col = clamp(COLOR.rgb, 0.0, 1.0) * mix(0.5, 1.15, clamp(tip, 0.0, 1.0));
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = 0.9;
	BACKLIGHT = ALBEDO * 0.3;
}
