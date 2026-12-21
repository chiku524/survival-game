shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// Ink lines, drawn over the whole view as in a 3D anime: round the outline
// of each thing against what lies behind it, and along sharp creases where
// one face turns away from the next.
//
// It is one quad held in front of the camera. It finds the edges from the
// depth and the facing of what has already been drawn, and darkens them by
// multiplying, so a line takes on the colour of what it lies on.

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
// The colour multiplied into the picture on a full-strength line.
uniform vec3 ink : source_color = vec3(0.37, 0.27, 0.50);
uniform float strength = 0.65;
// Lines thin out and are gone by this far away, where the haze takes over.
uniform float reach = 85.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec2 px = vec2(clamp(floor(VIEWPORT_SIZE.y / 1100.0 + 0.5), 1.0, 2.0)) / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float d0 = texture(depth_tex, uv).r;
	float line = 0.0;
	if (d0 > 0.0) {
		float dl = texture(depth_tex, uv - vec2(px.x, 0.0)).r;
		float dr = texture(depth_tex, uv + vec2(px.x, 0.0)).r;
		float du = texture(depth_tex, uv - vec2(0.0, px.y)).r;
		float dd = texture(depth_tex, uv + vec2(0.0, px.y)).r;
		// The depth buffer runs straight across any flat face, so where it
		// bends, an edge lies; only the nearer side of the edge is inked,
		// so the line hugs the thing in front.
		float bend_x = max(0.0, (2.0 * d0 - dl - dr) / d0);
		float bend_y = max(0.0, (2.0 * d0 - du - dd) / d0);
		// Something only a few pixels across, such as a blade of grass, is
		// a line already: inking it would turn it black. Where what lies a
		// little way off on both sides is further back, leave it be.
		float far_l = texture(depth_tex, uv - vec2(px.x * 2.5, 0.0)).r;
		float far_r = texture(depth_tex, uv + vec2(px.x * 2.5, 0.0)).r;
		float far_u = texture(depth_tex, uv - vec2(0.0, px.y * 2.5)).r;
		float far_d = texture(depth_tex, uv + vec2(0.0, px.y * 2.5)).r;
		float thin_x = step(far_l, d0 * 0.97) * step(far_r, d0 * 0.97);
		float thin_y = step(far_u, d0 * 0.97) * step(far_d, d0 * 0.97);
		float bend = bend_x * (1.0 - thin_x) + bend_y * (1.0 - thin_y);
		float outline = smoothstep(0.055, 0.18, bend);

		vec3 n0 = texture(normal_tex, uv).xyz * 2.0 - 1.0;
		vec3 nr = texture(normal_tex, uv + vec2(px.x, 0.0)).xyz * 2.0 - 1.0;
		vec3 nd = texture(normal_tex, uv + vec2(0.0, px.y)).xyz * 2.0 - 1.0;
		float turn = 1.0 - min(dot(n0, nr), dot(n0, nd));
		float crease = smoothstep(0.48, 0.95, turn) * 0.32 * (1.0 - max(thin_x, thin_y));

		vec4 view = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, d0, 1.0);
		float dist = -view.z / view.w;
		float fade = 1.0 - smoothstep(reach * 0.4, reach, dist);
		line = max(outline, crease) * fade * mix(1.0, 0.42, smoothstep(4.0, 32.0, dist));
	}
	ALBEDO = mix(vec3(1.0), ink, line * strength);
}
