shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// A drifting cloud layer drawn on a large plane high above the island.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 cloud_color = vec3(1.0);
// 0 = scattered fair-weather cloud, 1 = overcast.
uniform float cover = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz * 0.00035 + TIME * 0.0015;
	float n = texture(noise_tex, uv).r * 0.65 + texture(noise_tex, uv * 2.7 + 0.3).r * 0.35;
	float a = smoothstep(0.5 - cover * 0.38, 0.72 - cover * 0.34, n);
	float dist = length(wpos.xz - CAMERA_POSITION_WORLD.xz);
	a *= 1.0 - smoothstep(1200.0, 2600.0, dist);
	ALBEDO = cloud_color * mix(0.82, 1.0, smoothstep(0.5, 0.9, n));
	ALPHA = a * 0.92;
}
