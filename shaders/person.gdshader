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


#define TOON_RIM 0.45
// Skin and cloth go warm in the shade, not cold.
#define TOON_SHADE vec3(0.3, 0.2, 0.28)
// Faces are mostly in the light, as an anime draws them.
#define TOON_STEP -0.3
#include "res://shaders/toon.gdshaderinc"

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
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
	float strand = texture(noise_tex, vec2(atan(lpos.x, lpos.z + 0.0001) * 7.0, lpos.y * 4.0)).r;
	float fine_strand = texture(noise_tex, vec2(atan(lpos.x, lpos.z + 0.0001) * 13.0 + lpos.y * 3.0, lpos.y * 11.0)).r;
	// Skin: faint blotches and warmth.
	float blotch = wrap(lpos, 5.0);

	vec3 shade = vec3(1.0);
	shade = mix(shade, vec3(mix(0.95, 1.03, mottle) * mix(0.95, 1.03, weave)), cloth);
	shade = mix(shade, vec3(mix(0.94, 1.04, mottle) * mix(1.0, 0.96, crease)), leather);
	shade = mix(shade, vec3(mix(0.82, 1.14, strand) * mix(0.93, 1.06, fine_strand)), hair);
	shade = mix(shade, mix(vec3(0.97), vec3(1.04, 0.98, 0.96), blotch), skin);
	col *= shade;
	// Soft pigment under the eyes in head space.
	vec2 cheek = (vec2(abs(lpos.x), lpos.y) - vec2(0.049, 1.717)) / vec2(0.033, 0.017);
	float blush = (1.0 - smoothstep(0.0, 1.0, dot(cheek, cheek))) * skin * step(lpos.z, -0.054);
	col = mix(col, col * vec3(1.18, 0.62, 0.68), blush * 0.62);
	// The bright ring of sheen that lies round a head of hair in an anime.
	float height_on_lock = lpos.y - 1.838 + (strand - 0.5) * 0.021 + lpos.x * lpos.x * 1.4;
	float ring = (1.0 - smoothstep(0.004, 0.015, abs(height_on_lock))) * smoothstep(0.26, 0.57, fine_strand);
	col *= mix(vec3(1.0), vec3(0.84, 0.88, 1.18), hair * (1.0 - smoothstep(1.68, 1.87, lpos.y)));
	col = mix(col, col * 1.65 + vec3(0.085, 0.075, 0.11), ring * hair * 0.75);
	ALBEDO = col;

	ROUGHNESS = cloth * 0.95 + leather * mix(0.55, 0.8, crease) + hair * 0.9 + skin * 0.58;
	SPECULAR = cloth * 0.2 + leather * 0.4 + hair * 0.25 + skin * 0.35;
	// Light passes into skin and comes out redder; thin edges glow.
	SSS_STRENGTH = skin * 0.35;
	BACKLIGHT = col * (skin * 0.35 + cloth * 0.12) * vec3(1.0, 0.55, 0.45);
	// Fibres stood up from the cloth catch light at its edge.
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO += col * edge * (cloth * 0.35 + hair * 0.2);

	// Relief: weave and creases on clothes, strands in hair.
	float height = 0.3 * (cloth * (weave * 0.0012 + mottle * 0.002) + leather * (mottle * 0.003 - crease * 0.0015) + hair * (strand * 0.004 + fine_strand * 0.0015) + skin * blotch * 0.0004);
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
