shader_type spatial;
global uniform vec3 leaf_cycle;
global uniform vec4 field_walker;
global uniform vec4 field_friend;
render_mode cull_disabled;
// Grass blades: sway in the wind, darker at the root, lit like the ground,
// and shrinking into the turf with distance rather than popping out.

#include "res://shaders/myth.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

// How far the blades round the player are under snow.
uniform float frost = 0.0;


#define TOON_RIM 0.0
#define TOON_SPEC 0.23
#include "res://shaders/toon.gdshaderinc"

varying float tip;
varying float patch;
varying float blade;
// How brightly this blade's tip glows: light lies over the grass in slow
// drifts that wander with the wind.
varying float lit;

vec2 part_grass(vec3 at, vec4 walker) {
	vec3 d = at - walker.xyz;
	d.y *= 0.55;
	float pressure = 1.0 - smoothstep(0.04, 1.24, dot(d, d));
	return d.xz * pressure * (0.54 + walker.w * 0.34);
}

void vertex() {
	tip = 1.0 - UV.y;
	blade = UV.x;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Each flower bends as one, keeping its petals attached.
	if (blade < 0.0) {
		w = MODEL_MATRIX[3].xyz;
	}
	// Taller and shorter in drifts, as real grass grows.
	patch = textureLod(noise_tex, w.xz * 0.045, 0.0).r;
	float far = length(w - CAMERA_POSITION_WORLD);
	if (blade < 0.0) {
		VERTEX *= 1.0 - smoothstep(30.0, 46.0, far);
	}
	VERTEX.y *= mix(0.55, 1.35, patch) * (1.0 - smoothstep(60.0, 92.0, far));
	float gust = textureLod(noise_tex, w.xz * 0.02 + TIME * 0.04, 0.0).r - 0.5;
	float flutter = sin(TIME * 2.3 + w.x * 1.7 + w.z * 1.3) * 0.03;
	float bend = (gust * 0.6 + flutter) * tip * tip;
	float drift = textureLod(noise_tex, w.xz * 0.021 + vec2(TIME * 0.006, -TIME * 0.004), 0.0).r;
	float ripple = 0.75 + 0.25 * sin(TIME * 0.9 + w.x * 0.35 + w.z * 0.27);
	lit = smoothstep(0.5, 0.68, drift) * ripple * (1.0 - smoothstep(55.0, 90.0, far));
	if (far < 30.0) {
		vec2 push = part_grass(w, field_walker) + part_grass(w, field_friend);
		// Grass clumps are randomly rotated. Transform the force back to local axes.
		VERTEX += (vec3(push.x, -dot(push, push), push.y) * mat3(MODEL_MATRIX)) * tip * tip;
	}
	vec3 wind = field_wind(w.xz, TIME, mat3(MODEL_MATRIX));
	VERTEX += wind * (0.13 * tip * tip);
	VERTEX += vec3(bend, 0.0, 0.6 * bend) * mat3(MODEL_MATRIX);
}

void fragment() {
	// Use the ground's up direction so both sides of a blade are lit evenly.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	// Clamp first: on very thin blades, anti-aliasing can push the interpolated
	// values out of range, and a negative colour turns into a glowing pixel.
	float up = clamp(tip, 0.0, 1.0);
	vec3 base = clamp(COLOR.rgb, 0.0, 1.0);
	base *= vec3(1.0) + leaf_cycle.x * vec3(0.05,0.12,0.09);
	base = mix(base, vec3(0.56,0.31,0.095), leaf_cycle.y * patch * 0.59);
	base = mix(base, vec3(0.4,0.44,0.37), leaf_cycle.z * 0.35);
	// Each blade its own shade: darker and bluer, or yellower, and one in
	// eight dead and the colour of straw.
	vec3 col = base * mix(0.82, 1.08, fract(blade * 7.31));
	col = mix(col, col * vec3(1.12, 1.05, 0.72), smoothstep(0.55, 0.85, blade) * 0.6);
	col = mix(col, vec3(0.56, 0.5, 0.34) * mix(0.8, 1.05, patch), step(0.875, blade) * 0.85);
	col *= mix(0.79, 1.13, up) * mix(0.94, 1.12, patch);
	// Keep the colour of whole clumps distinct from blade-to-blade detail.
	float drift = smoothstep(0.29, 0.73, patch);
	col *= mix(vec3(0.80, 0.95, 1.12), vec3(1.08, 1.04, 0.87), drift);
	// Blue-green roots give way to sunlit tips in drifting ribbons.
	col *= mix(vec3(0.72, 1.04, 1.52), vec3(1.18, 1.09, 0.96), smoothstep(0.35, 0.78, up + lit * 0.24));
	col = mix(col, col * vec3(1.25, 1.12, 0.72), smoothstep(0.75, 1.0, up) * 0.45);
	if (blade < 0.0) {
		vec3 petal = mix(base, vec3(1.0, 0.96, 0.86), 0.55 * smoothstep(2.0, 2.4, -blade));
		petal *= mix(vec3(1.0, 0.61, 0.44), vec3(1.0), smoothstep(1.65, 2.0, -blade));
		col = blade < -2.5 ? vec3(1.0, 0.69, 0.16) : (blade < -1.5 ? petal : mix(vec3(0.09, 0.32, 0.23), vec3(0.54, 0.77, 0.27), up));
	}
	col = mix(col, vec3(0.88, 0.9, 0.93), frost * mix(0.55, 0.9, up));
	ALBEDO = pow(col, vec3(2.2)) * passing_shade(noise_tex, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz, TIME);
	float droplets = surface_rain * (1.0 - frost) * smoothstep(0.64, 1.0, up);
	ALBEDO *= 1.0 - 0.18 * surface_rain * (1.0 - frost);
	ROUGHNESS = 0.7 - 0.31 * droplets;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.3;
	AO = mix(0.54, 1.0, up);
	AO_LIGHT_AFFECT = 0.46;
	// One blade in three carries light in its tip, in its region's colour
	// (painted into the alpha of each tuft).
	float carries = step(0.66, fract(blade * 3.77));
	EMISSION = region_glow(COLOR.a * 10.0) * lit * carries * up * up * glow_level(0.06) * 1.1;
}
