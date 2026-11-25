shader_type spatial;
render_mode cull_disabled;
// Tree and bush leaves: cards of cut-out leaves or needles, coloured per
// tree, swaying, lit as one rounded crown, with light glowing through.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D leaf_tex : repeat_disable, filter_linear_mipmap;
instance uniform vec3 tint : source_color = vec3(0.2, 0.5, 0.2);

varying vec3 lpos;
varying vec3 round_normal;

void vertex() {
	lpos = VERTEX;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.2 + w.x * 0.5 + w.z * 0.4);
	float flutter = sin(TIME * 3.1 + w.x * 2.3 + w.y * 1.9 + w.z * 2.7);
	VERTEX.x += sway * 0.04 + flutter * 0.012;
	VERTEX.z += sway * 0.025 - flutter * 0.01;
	VERTEX.y += flutter * 0.01;
	round_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 leaf = texture(leaf_tex, UV);
	// Far away the cut-outs would thin to nothing; fill them in a little.
	float alpha = leaf.a * (1.0 + length(VERTEX) * 0.035);
	// A card seen edge-on is a stray line; let it drop out instead.
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	alpha *= smoothstep(0.06, 0.3, abs(dot(face, normalize(VERTEX))));
	float n = texture(noise_tex, lpos.xz * 0.35 + lpos.y * 0.21).r;
	// Shaded in the heart of the crown, bright at its edge.
	vec3 col = tint * leaf.rgb * COLOR.r * mix(0.7, 1.3, n);
	// Young leaves at the edge are yellower.
	col = mix(col, col * vec3(1.25, 1.12, 0.6), smoothstep(0.75, 1.0, COLOR.r) * n * 0.6);
	ALBEDO = col;
	ALPHA = alpha;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	NORMAL = round_normal;
	ROUGHNESS = 0.65;
	SPECULAR = 0.3;
	BACKLIGHT = col * 0.75;
	AO = mix(0.7, 1.0, COLOR.r);
}
