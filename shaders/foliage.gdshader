shader_type spatial;
global uniform vec3 leaf_cycle;
render_mode cull_disabled;
// Tree and bush leaves: cards of cut-out leaves or needles, coloured per
// tree, swaying, lit as one rounded crown, with light glowing through.
//
// The leaves carry light of their own: drifts of them glow along their
// veins, brighter towards the edge of the crown and brightest at night,
// and among them hang small lamps of the same light (cards whose painted
// green is 1).

#include "res://shaders/myth.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D leaf_tex : repeat_disable, filter_linear_mipmap;
instance uniform vec3 tint : source_color = vec3(0.2, 0.5, 0.2);
// The colour this tree glows, and how strongly.
instance uniform vec3 glow : source_color = vec3(0.2, 1.0, 0.8);
instance uniform float glow_power = 1.0;


#define TOON_RIM 0.25
#define TOON_SPEC 0.0
#define TOON_STEP -0.1
#include "res://shaders/toon.gdshaderinc"

varying vec3 lpos;
varying vec3 round_normal;
varying float seed;

void vertex() {
	lpos = VERTEX;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seed = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.53;
	vec3 wind = field_wind(w.xz, TIME, mat3(MODEL_MATRIX));
	float flutter = sin(TIME * 3.1 + w.x * 2.3 + w.y * 1.9 + w.z * 2.7);
	VERTEX += wind * mix(0.038, 0.093, COLOR.r);
	VERTEX += vec3(0.012, 0.01, -0.01) * flutter * (1.0 + surface_rain * 0.4);
	round_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (COLOR.g > 0.5) {
		// A lamp: a round bead of light with a bright heart, breathing.
		float d = length(UV - 0.5) * 2.0;
		float beat = 0.75 + 0.25 * sin(TIME * (0.7 + COLOR.b) + COLOR.b * 40.0 + seed);
		ALBEDO = glow * 0.4;
		ALPHA = 1.0 - smoothstep(0.55, 0.62, d);
		ALPHA_SCISSOR_THRESHOLD = 0.5;
		NORMAL = round_normal;
		ROUGHNESS = 0.4;
		EMISSION = mix(glow, vec3(1.0), (1.0 - smoothstep(0.0, 0.5, d)) * 0.6) * glow_power * beat * glow_level(0.5) * 3.0;
	} else {
		vec4 leaf = texture(leaf_tex, UV);
		// Far away the cut-outs would thin to nothing; fill them in a little.
		float alpha = leaf.a * (1.0 + length(VERTEX) * 0.035);
		// A card seen edge-on is a stray line; let it drop out instead.
		vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		alpha *= smoothstep(0.06, 0.3, abs(dot(face, normalize(VERTEX))));
		float n = texture(noise_tex, lpos.xz * 0.35 + lpos.y * 0.21).r;
		// Shaded in the heart of the crown, bright at its edge.
		vec3 col = tint * leaf.rgb * COLOR.r * mix(0.78, 1.16, smoothstep(0.31, 0.63, n));
		// Young leaves at the edge are yellower.
		col = mix(col, col * vec3(1.25, 1.12, 0.6), smoothstep(0.75, 1.0, COLOR.r) * n * 0.6);
		// The outermost leaves take a wash of the tree's own light.
		float outer = smoothstep(0.6, 1.0, COLOR.r);
		col = mix(col, glow * leaf.rgb * 0.55, outer * 0.23 * glow_power);
		// Preserve the region's underlying palette as the canopy turns.
		col *= vec3(1.0) + leaf_cycle.x * vec3(0.13,0.19,0.04);
		vec3 amber = mix(vec3(0.46,0.058,0.022), vec3(0.89,0.42,0.048), n);
		col = mix(col, amber * leaf.rgb, leaf_cycle.y * (0.48 + outer * 0.38));
		col = mix(col, vec3(0.54,0.63,0.68) * leaf.rgb, leaf_cycle.z * outer * 0.72);
		ALBEDO = col * mix(vec3(0.68, 0.96, 1.54), vec3(1.28, 1.16, 0.85), outer);
		ALBEDO *= passing_shade(noise_tex, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz, TIME);
		ALPHA = alpha;
		ALPHA_SCISSOR_THRESHOLD = 0.45;
		// Let a small part of the leaf tilt break up the rounded crown.
		vec3 blade_normal = FRONT_FACING ? NORMAL : -NORMAL;
		NORMAL = normalize(mix(round_normal, blade_normal, 0.13 * outer));
		float dew = surface_rain * outer * smoothstep(0.28, 0.83, leaf.r);
		ALBEDO *= 1.0 - 0.14 * dew;
		ROUGHNESS = 0.65 - 0.28 * dew;
		SPECULAR = 0.3;
		BACKLIGHT = col * vec3(0.94, 0.82, 0.47) * (0.48 + 0.52 * outer);
		AO = mix(0.54, 1.0, COLOR.r);
		AO_LIGHT_AFFECT = 0.27;
		// Light moves through the crown in slow drifts, along the veins
		// and pale ribs of the leaves.
		float drift = texture(noise_tex, lpos.xz * 0.22 + lpos.y * 0.17 + vec2(TIME * 0.012, seed)).r;
		float lit = smoothstep(0.42, 0.7, drift) * mix(0.35, 1.0, outer);
		float rib = smoothstep(0.55, 1.0, leaf.r);
		EMISSION = glow * leaf.rgb * lit * mix(0.35, 1.6, rib) * glow_power * glow_level(0.14) * 1.1;
	}
}
