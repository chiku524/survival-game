shader_type spatial;
// Things people build: boarded walls, dressed stone, thatch, and plain
// timber. The pattern is laid out in metres on each face, so a piece of any
// size gets boards and blocks of the same size.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
// 0 boards, 1 stone blocks, 2 thatch, 3 a single timber, 4 slates.
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(0.5);


#define TOON_RIM 0.15
#include "res://shaders/toon.gdshaderinc"

varying vec3 lpos;
varying vec3 lnormal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	// Measure in metres even when the mesh has been stretched.
	lpos = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lnormal = NORMAL;
}

void fragment() {
	vec3 facing = abs(normalize(lnormal));
	vec2 uv = lpos.xy;
	if (facing.y > facing.x && facing.y > facing.z) {
		uv = lpos.xz;
	} else if (facing.x > facing.z) {
		uv = lpos.zy;
	}
	vec3 col = tint;
	float height = 0.0;
	float rough = 0.85;
	if (kind == 0) {
		float row = floor(uv.y / 0.21);
		float shift = hash(vec2(row, 3.0)) * 1.7;
		float board = floor((uv.x + shift) / 1.7);
		float id = hash(vec2(row, board));
		float fy = fract(uv.y / 0.21);
		float fx = fract((uv.x + shift) / 1.7);
		float gap = 1.0 - smoothstep(0.0, 0.012, min(min(fy, 1.0 - fy) * 0.21, min(fx, 1.0 - fx) * 1.7));
		float grain = texture(noise_tex, vec2(uv.x * 0.3 + id * 7.0, uv.y * 4.5 + id * 3.0)).r;
		float fine = texture(noise_tex, vec2(uv.x * 1.3, uv.y * 31.0 + id)).r;
		col = tint * mix(0.72, 1.18, id) * mix(0.65, 1.25, grain) * mix(0.85, 1.1, fine);
		col *= mix(1.0, 0.25, gap);
		height = grain * 0.004 + fine * 0.002 - gap * 0.012;
	} else if (kind == 1) {
		float row = floor(uv.y / 0.3);
		float shift = mod(row, 2.0) * 0.28 + hash(vec2(row, 1.0)) * 0.12;
		float block = floor((uv.x + shift) / 0.56);
		float id = hash(vec2(row, block));
		float fy = fract(uv.y / 0.3);
		float fx = fract((uv.x + shift) / 0.56);
		float mortar = 1.0 - smoothstep(0.008, 0.024, min(min(fy, 1.0 - fy) * 0.3, min(fx, 1.0 - fx) * 0.56));
		float mottle = texture(noise_tex, uv * 1.3 + id * 5.0).r;
		float fine = texture(noise_tex, uv * 9.0).r;
		col = tint * mix(0.7, 1.2, id) * mix(0.75, 1.2, mottle) * mix(0.88, 1.1, fine);
		col = mix(col, vec3(0.2, 0.19, 0.17), mortar);
		height = (1.0 - mortar) * 0.014 + mottle * 0.007 + fine * 0.002;
		rough = 0.92;
	} else if (kind == 2) {
		uv = facing.z > 0.7 ? lpos.xy : lpos.zy;
		float layer = fract(uv.y / 0.42);
		float straw = texture(noise_tex, vec2(uv.x * 9.0, uv.y * 0.6)).r;
		float fine = texture(noise_tex, vec2(uv.x * 37.0, uv.y * 2.0)).r;
		col = tint * mix(0.55, 1.25, straw) * mix(0.75, 1.15, fine) * mix(0.6, 1.0, smoothstep(0.0, 0.3, layer));
		height = straw * 0.02 + fine * 0.008 + layer * 0.03;
		rough = 1.0;
	} else if (kind == 4) {
		// Slates in overlapping courses: each a little different in shade,
		// darker along its lower edge where it shades the one beneath.
		uv = facing.z > facing.x ? lpos.xy : lpos.zy;
		float row = floor(uv.y / 0.17);
		float shift = mod(row, 2.0) * 0.14;
		float slate = floor((uv.x + shift) / 0.28);
		float id = hash(vec2(row, slate));
		float fy = fract(uv.y / 0.17);
		float fx = fract((uv.x + shift) / 0.28);
		float gap = 1.0 - smoothstep(0.0, 0.03, min(fx, 1.0 - fx));
		float lip = 1.0 - smoothstep(0.0, 0.18, fy);
		float split = texture(noise_tex, uv * vec2(2.0, 9.0) + id * 3.0).r;
		col = tint * mix(0.72, 1.18, id) * mix(0.85, 1.1, split);
		col *= mix(1.0, 0.5, lip * 0.7) * mix(1.0, 0.45, gap);
		// Lichen in spots on the older slates.
		float lichen = smoothstep(0.7, 0.8, texture(noise_tex, uv * 1.7).r) * step(0.6, id);
		col = mix(col, vec3(0.5, 0.5, 0.36), lichen * 0.4);
		height = fy * 0.012 + split * 0.002 - gap * 0.004;
		rough = mix(0.55, 0.8, split);
	} else {
		float grain = texture(noise_tex, vec2(uv.x * 4.5, uv.y * 0.3)).r;
		float fine = texture(noise_tex, vec2(uv.x * 31.0, uv.y * 1.3)).r;
		col = tint * mix(0.65, 1.25, grain) * mix(0.85, 1.1, fine);
		height = grain * 0.004 + fine * 0.002;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.3;

	// Tilt the normal by the slope of the surface's relief.
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
