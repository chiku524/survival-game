shader_type spatial;
// People: skin, woven cloth, leather, and hair, told apart by the alpha
// painted on the mesh (0 hair, 1/3 skin, 2/3 leather, 1 cloth), so a whole
// body is one material.
//
// Cloth shows its weave and a soft fuzz at its edges, where light skims the
// fibres; leather is smoother and has a dull shine and creases; skin lets a
// little light through and is warmer where it is thin; hair lies in strands
// that run down the head.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

// Shared distant rigs keep the same alpha material codes as full rigs.
// Tint before interpolation, including the seam between skin and cloth.
instance uniform vec4 far_fabric = vec4(0.0);
instance uniform vec3 far_accent = vec3(0.0);
instance uniform vec2 hair_trail = vec2(0.0);
instance uniform vec3 far_hair = vec3(0.0);


#define TOON_RIM 0.33
// Skin and cloth go warm in the shade, not cold.
#define TOON_SHADE vec3(0.3, 0.2, 0.28)
// Faces are mostly in the light, as an anime draws them.
#define TOON_STEP -0.21
#include "res://shaders/toon.gdshaderinc"

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
	if (far_fabric.w > 0.5) {
		COLOR.rgb = COLOR.a > 0.83 ? far_fabric.rgb : (COLOR.a < 0.16 ? far_hair : far_accent);
	}
	// Keep the crown, brows and beard pinned. Lower locks lag behind.
	float lock_weight = (1.0 - smoothstep(1.57, 1.83, lpos.y))
		* smoothstep(1.18, 1.42, lpos.y) * (1.0 - step(0.12, COLOR.a))
		* smoothstep(-0.04, 0.09, lpos.z + abs(lpos.x) * 0.48);
	float sway = TIME * 2.3 + lpos.y * 6.0 + MODEL_MATRIX[3].x * 0.27;
	VERTEX.xz += (vec2(sin(sway), 0.55 * cos(1.6 * sway)) * 0.022 + hair_trail) * lock_weight;
}

// Close to 1 where the painted alpha is `code`, falling to 0 a third away.
float weight(float a, float code) {
	return clamp(1.0 - abs(a - code) * 3.0, 0.0, 1.0);
}

// The same noise seen from three sides, so it wraps a round limb.
float wrap(vec3 p, float scale) {
	return (texture(noise_tex, p.xz * scale).r + texture(noise_tex, p.xy * scale + 0.37).r + texture(noise_tex, p.zy * scale + 0.71).r) / 3.0;
}

void fragment() {
	float a = COLOR.a;
	float hair = weight(a, 0.0);
	float skin = weight(a, 1.0 / 3.0);
	float leather = weight(a, 2.0 / 3.0);
	float cloth = weight(a, 1.0);
	vec3 col = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));

	float mottle = wrap(lpos, 2.6);
	// Cloth: threads crossing, a few darker slubs, and wear.
	float warp = texture(noise_tex, vec2(lpos.x * 9.0 + lpos.z * 9.0, lpos.y * 260.0)).r;
	float weft = texture(noise_tex, vec2(lpos.y * 9.0, (lpos.x + lpos.z) * 260.0)).r;
	float weave = (warp + weft) * 0.5;
	// Leather: broad patches and fine creases.
	float crease = 1.0 - smoothstep(0.0, 0.07, abs(wrap(lpos, 3.2) - 0.5));
	// Hair: strands running down from the crown.
	float longitude = atan(lpos.x, lpos.z + 0.0001);
	float strand = texture(noise_tex, vec2(longitude * 4.5, lpos.y * 3.2)).r;
	float fine_strand = texture(noise_tex, vec2(longitude * 10.0 + lpos.y * 3.0, lpos.y * 11.0)).r;
	// Skin: faint blotches and warmth.
	float blotch = wrap(lpos, 5.0);

	vec3 shade = vec3(1.0);
	shade = mix(shade, vec3(mix(0.95, 1.03, mottle) * mix(0.95, 1.03, weave)), cloth);
	shade = mix(shade, vec3(mix(0.94, 1.04, mottle) * mix(1.0, 0.96, crease)), leather);
	shade = mix(shade, vec3(mix(0.82, 1.14, strand) * mix(0.93, 1.06, fine_strand)), hair);
	shade = mix(shade, mix(vec3(0.97), vec3(1.04, 0.98, 0.96), blotch), skin);
	col *= shade;
	// Gold lozenges follow the rolled collar and echo the diamond clasp.
	// Use existing polar coordinates and fade the thread before it aliases.
	float facing_fold = abs(fract(longitude * (24.0 / 6.2831853) + 0.5) - 0.5);
	float lozenge = facing_fold * 2.35 + abs(lpos.y - 1.556) * 108.0;
	float thread = 1.0 - smoothstep(0.08, 0.27, abs(lozenge - 0.83));
	thread = max(thread, 1.0 - smoothstep(0.13, 0.30, lozenge));
	thread *= cloth * (1.0 - smoothstep(1.6, 4.2, length(VERTEX)));
	col = mix(col, vec3(1.0, 0.66, 0.25), thread * 0.82);
	// Soft pigment under the eyes in head space.
	vec2 cheek = (vec2(abs(lpos.x), lpos.y) - vec2(0.049, 1.717)) / vec2(0.037, 0.021);
	float blush = (1.0 - smoothstep(0.0, 1.0, dot(cheek, cheek))) * skin * step(lpos.z, -0.054);
	col = mix(col, col * vec3(1.18, 0.62, 0.68), blush * 0.43);
	// Painted contact shadows under the fringe, lids, nose and chin.
	float face = skin * smoothstep(1.59, 1.63, lpos.y) * (1.0 - smoothstep(-0.088, -0.025, lpos.z));
	vec2 socket = (vec2(abs(lpos.x), lpos.y) - vec2(0.037, 1.75)) / vec2(0.036, 0.028);
	float lid = 1.0 - smoothstep(0.17, 1.32, dot(socket, socket));
	float brow = smoothstep(1.758, 1.816, lpos.y + abs(lpos.x) * 0.22);
	float jaw = 1.0 - smoothstep(1.61, 1.69, lpos.y);
	float side = smoothstep(0.045, 0.092, abs(lpos.x));
	vec2 bridge = (lpos.xy - vec2(0.0, 1.699)) / vec2(0.011, 0.007);
	float nose = 1.0 - smoothstep(0.14, 1.0, dot(bridge, bridge));
	col *= mix(vec3(1.0), vec3(0.74, 0.51, 0.55), face * clamp(0.62 * lid + brow + 0.43 * side + 0.35 * jaw + 0.55 * nose, 0.0, 1.0));
	col += face * smoothstep(0.107, 0.115, -lpos.z) * vec3(0.105, 0.068, 0.049);
	col *= 1.0 - 0.32 * skin * smoothstep(1.54, 1.60, lpos.y) * (1.0 - smoothstep(1.61, 1.64, lpos.y));
	// Sculpt the muzzle and chin with translucent colour, anchored to the
	// face so expressions move freely above it. Keep the corners soft.
	vec2 mouth_uv = (lpos.xy - vec2(0.0, 1.669)) / vec2(0.023, 0.009);
	float rose = 1.0 - smoothstep(0.02, 1.0, dot(mouth_uv, mouth_uv));
	col *= mix(vec3(1.0), vec3(1.04, 0.62, 0.70), rose * face);
	vec2 chin_uv = (lpos.xy - vec2(0.0, 1.654)) / vec2(0.018, 0.006);
	col *= 1.0 - 0.105 * face * (1.0 - smoothstep(0.0, 1.0, dot(chin_uv, chin_uv)));
	vec2 shine_uv = (lpos.xy - vec2(0.0, 1.664)) / vec2(0.008, 0.002);
	col += vec3(0.105, 0.055, 0.037) * face * (1.0 - smoothstep(0.0, 1.0, dot(shine_uv, shine_uv)));
	vec2 cheekbone = (vec2(abs(lpos.x), lpos.y) - vec2(0.056, 1.715)) / vec2(0.023, 0.011);
	float sheen = 1.0 - smoothstep(0.0, 1.0, dot(cheekbone, cheekbone));
	col += vec3(0.057, 0.029, 0.019) * sheen * face;
	float turn = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	col *= mix(vec3(1.0), vec3(1.09, 0.83, 0.84), skin * turn * turn);
	// The bright ring of sheen that lies round a head of hair in an anime.
	float height_on_lock = lpos.y - 1.838 + (strand - 0.5) * 0.011 + lpos.x * lpos.x * 1.4
		+ 0.004 * sin(longitude * 6.0) + 0.009 * dot(NORMAL, VIEW);
	float ring = (1.0 - smoothstep(0.001, 0.017, abs(height_on_lock))) * mix(0.32, 1.0, smoothstep(0.22, 0.68, fine_strand));
	float root = smoothstep(1.848, 1.93, lpos.y);
	col *= 1.0 - hair * root * 0.32;
	col *= mix(vec3(1.0), vec3(0.84, 0.88, 1.18), hair * (1.0 - smoothstep(1.68, 1.87, lpos.y)));
	col = mix(col, col * 1.49 + vec3(0.061, 0.058, 0.089), ring * hair * 0.78);
	// Broken, cooler secondary reflection below the principal hair band.
	float glint = 1.0 - smoothstep(0.001, 0.008, abs(height_on_lock + 0.028 + strand * 0.008));
	col += hair * glint * smoothstep(0.38, 0.69, fine_strand) * (col * 0.26 + vec3(0.021, 0.025, 0.043));
	ALBEDO = col;

	ROUGHNESS = cloth * 0.95 + leather * mix(0.55, 0.8, crease) + hair * 0.78 + skin * 0.69 - thread * 0.46;
	SPECULAR = cloth * 0.2 + leather * 0.4 + hair * 0.25 + skin * 0.35;
	// Light passes into skin and comes out redder; thin edges glow.
	SSS_STRENGTH = skin * 0.35;
	BACKLIGHT = col * (skin * 0.35 + cloth * 0.12) * vec3(1.0, 0.55, 0.45);
	// Fibres stood up from the cloth catch light at its edge.
	float edge = turn * turn * turn;
	ALBEDO += col * edge * (cloth * 0.19 + hair * 0.12);

	// Relief: weave and creases on clothes, strands in hair.
	float height = 0.3 * (cloth * (weave * 0.0012 + mottle * 0.002) + leather * (mottle * 0.003 - crease * 0.0015) + hair * (strand * 0.002 + fine_strand * 0.00065) + skin * blotch * 0.0004);
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
