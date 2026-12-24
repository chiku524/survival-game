shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// A drifting cloud layer drawn on a large plane high above the island.

// At night, curtains of coloured light hang in the sky among the clouds.

#include "res://shaders/myth.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 cloud_color = vec3(1.0);
// 0 = scattered fair-weather cloud, 1 = overcast.
uniform float cover = 0.0;
global uniform vec3 sky_key;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz * 0.00035 + TIME * 0.0015;
	float n = texture(noise_tex, uv).r * 0.65 + texture(noise_tex, uv * 2.7 + 0.3).r * 0.35;
	// Smaller scallops break up the banks. High wind stretches the cirrus.
	vec2 wind = uv * vec2(2.1, 8.0) - TIME * vec2(0.004, 0.0);
	float wisp = texture(noise_tex, wind + n * 0.24).r;
	n += (texture(noise_tex, uv * 8.0 + n * 0.18).r - 0.5) * 0.13;
	// Clear, crisp edges, as clouds are painted in an anime sky; overcast
	// softens them.
	float a = smoothstep(0.54 - cover * 0.42, mix(0.575, 0.72, cover) - cover * 0.34, n);
	float dist = length(wpos.xz - CAMERA_POSITION_WORLD.xz);
	a *= 1.0 - smoothstep(1200.0, 2600.0, dist);
	// Two tones: bright where the cloud swells towards the light, and a
	// cool lavender shade in its folds and underneath.
	// The lit edge crosses the bank as the sun travels across the island.
	vec2 toward = uv + sky_key.xz * 0.016 + vec2(0.003, 0.002);
	float n_toward = texture(noise_tex, toward).r * 0.65 + texture(noise_tex, toward * 2.7 + 0.3).r * 0.35;
	float loft = n - n_toward;
	float lit = mix(smoothstep(-0.023, 0.023, loft + 0.01), smoothstep(-0.12, 0.14, loft), 0.42);
	lit = max(lit, 1.0 - smoothstep(0.58, 0.64, n));
	vec3 shade = cloud_color * mix(vec3(0.52, 0.62, 0.87), vec3(0.83, 0.84, 0.96), smoothstep(0.59, 0.78, n));
	vec3 cloud = mix(shade, cloud_color * 1.04, mix(lit, 0.6, cover));
	// The sky-lights: long folded ribbons that drift and waver, green
	// running to violet, fading under cloud and in bad weather.
	float lights = 0.0;
	vec3 hue = vec3(0.0);
	if (night > 0.0 && cover < 1.0) {
		vec2 auv = wpos.xz * 0.0003;
		float fold = texture(noise_tex, auv * 0.5 + TIME * 0.002).r;
		float band = sin((auv.x + fold * 1.1) * 4.0 + TIME * 0.03);
		float ribbon = pow(1.0 - abs(band), 3.0);
		float rays = 0.5 + 0.5 * texture(noise_tex, vec2(auv.x * 14.0 + fold * 2.0, auv.y * 0.5 + TIME * 0.01)).r;
		// Only here and there: most of the sky is left to the stars.
		float gaps = smoothstep(0.5, 0.72, texture(noise_tex, auv * 0.8 - TIME * 0.0025 + 0.5).r);
		lights = ribbon * rays * gaps * night * (1.0 - cover) * (1.0 - smoothstep(900.0, 2400.0, dist));
		hue = mix(vec3(0.1, 1.0, 0.55), vec3(0.6, 0.25, 1.0), smoothstep(0.4, 0.65, fold));
	}
	float silver = smoothstep(0.022, 0.09, loft) * (1.0 - smoothstep(0.57, 0.64, n));
	float sunset = (1.0 - smoothstep(0.04, 0.46, sky_key.y)) * (1.0 - night);
	vec3 rim = mix(vec3(0.61, 0.52, 0.39), vec3(1.0, 0.39, 0.16), sunset);
	// Only the edges facing the solar disc catch the bright backlight.
	float facing_sun = max(0.0, dot(normalize(wpos - CAMERA_POSITION_WORLD), sky_key));
	float halo = smoothstep(0.76, 1.0, facing_sun) * (1.0 - night) * (1.0 - cover);
	cloud += cloud_color * silver * rim * (1.0 - cover) * (1.0 + 1.8 * halo);
	cloud += mix(vec3(0.24, 0.22, 0.17), vec3(0.41, 0.15, 0.05), sunset) * halo * lit;
	cloud *= mix(vec3(1.0), vec3(0.79, 0.85, 1.0), (1.0 - lit) * (1.0 - cover));
	float cirrus = smoothstep(0.56, 0.86, wisp) * (1.0 - night) * (1.0 - cover);
	float veil = max(a * 0.96, cirrus * 0.32 * (1.0 - smoothstep(900.0, 2300.0, dist)));
	float shine = lights * 0.5 * (1.0 - veil * 0.85);
	ALBEDO = (cloud * veil + hue * 1.2 * shine) / max(veil + shine, 0.001);
	ALPHA = max(veil, shine) + min(veil, shine) * 0.5;
}
