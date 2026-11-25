shader_type spatial;
// Water: moving ripples, colour that deepens with depth, and foam at the shore.

uniform sampler2D normal_a : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D normal_b : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 shallow_color : source_color = vec3(0.16, 0.56, 0.58);
uniform vec3 deep_color : source_color = vec3(0.03, 0.2, 0.36);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz;
	vec3 n1 = texture(normal_a, uv * 0.05 + TIME * vec2(0.012, 0.008)).rgb;
	vec3 n2 = texture(normal_b, uv * 0.13 - TIME * vec2(0.01, 0.015)).rgb;
	NORMAL_MAP = mix(n1, n2, 0.5);
	NORMAL_MAP_DEPTH = 0.7;

	// Distance from the water surface to whatever is behind it.
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	behind.xyz /= behind.w;
	float thickness = max(VERTEX.z - behind.z, 0.0);

	float t = clamp(thickness / 5.0, 0.0, 1.0);
	vec3 col = mix(shallow_color, deep_color, t);

	float ripple = texture(noise_tex, uv * 0.25 + TIME * 0.03).r;
	float foam = (1.0 - smoothstep(0.0, 0.45, thickness)) * smoothstep(0.3, 0.6, ripple + 0.25 * sin(TIME * 1.5 + uv.x * 0.5));
	col = mix(col, vec3(1.0), foam * 0.7);

	ALBEDO = col;
	ALPHA = clamp(mix(0.5, 0.96, t) + foam * 0.3, 0.0, 1.0) * smoothstep(0.0, 0.06, thickness);
	ROUGHNESS = 0.07;
	SPECULAR = 0.6;
}
