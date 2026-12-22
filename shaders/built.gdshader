shader_type spatial;
// Things people build: boarded walls, dressed stone, thatch, and plain
// timber. The pattern is laid out in metres on each face, so a piece of any
// size gets boards and blocks of the same size.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
// 0 boards, 1 stone blocks, 2 thatch, 3 timber, 4 slates, 5 ashlar, 6 brass, 7 crystal.
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(0.5);


#define TOON_RIM 0.15
#include "res://shaders/toon.gdshaderinc"

varying vec3 lpos;
varying vec3 lnormal;
varying vec3 masonry_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	// Measure in metres even when the mesh has been stretched.
	lpos = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lnormal = NORMAL;
	masonry_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
		// Pairs of dark pegs and a worn highlight at each plank end.
		vec2 peg = vec2((min(fx, 1.0-fx) - 0.038)*1.7, (abs(fy-0.5)-0.23)*0.21);
		float pin = (1.0-smoothstep(0.008,0.015,length(peg))) * (1.0-smoothstep(5.0,14.0,length(VERTEX)));
		col = mix(col,vec3(0.064,0.046,0.032),pin);
		height = grain * 0.004 + fine * 0.002 - gap * 0.012 + pin * 0.002;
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
		float bevel = (1.0 - smoothstep(0.04, 0.15, 1.0 - fy)) * (1.0 - mortar);
		col *= mix(vec3(1.0), vec3(1.29, 1.20, 1.11), bevel);
		col = mix(col, tint * vec3(0.38, 0.42, 0.52), mortar * 0.81);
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
	} else if (kind == 5) {
		// World coordinates keep courses aligned between adjoining panels.
		bool slab = facing.y > 0.65;
		vec2 p = slab ? masonry_pos.xz : (facing.x > facing.z ? masonry_pos.zy : masonry_pos.xy);
		vec2 scale = slab ? vec2(1.0) : vec2(1.24, 0.62);
		vec2 grid = p / scale;
		if (!slab) { grid.x += mod(floor(grid.y), 2.0) * 0.5; }
		vec2 cell = fract(grid);
		float tile = hash(floor(grid));
		vec2 nearest = min(cell, 1.0 - cell) * scale;
		float cloud = texture(noise_tex, p * 0.21).r;
		float grit = texture(noise_tex, p * 1.48 + cloud * 0.08).r;
		float edge = min(nearest.x, nearest.y) + (grit - 0.5) * 0.022;
		float aa = clamp(fwidth(p.x) + fwidth(p.y), 0.002, 0.06);
		float seam = 1.0 - smoothstep(0.004 - aa * 0.35, 0.014 + aa, edge);
		float bevel = (1.0 - smoothstep(0.013, 0.042 + aa, edge)) * (1.0 - seam);
		float lip = mix(0.56, 1.45, step(0.5, cell.y)) * step(nearest.y, nearest.x);
		col = tint * (0.54 + 0.30 * tile + 0.54 * cloud + 0.30 * grit);
		col *= 1.0 + bevel * (lip - 0.5) - seam * 0.78;
		col *= mix(vec3(0.72, 0.78, 0.94), vec3(1.08, 1.05, 1.0), cloud);
		height = 0.004 * grit + 0.012 * cloud - 0.012 * seam;
		rough = mix(0.6, 0.91, grit);
		float footing = slab ? 0.0 : 1.0 - smoothstep(2.0, 2.68, masonry_pos.y);
		col *= 1.0 - 0.35 * footing;
		AO = (1.0 - 0.55 * seam) * (1.0 - 0.33 * footing);
	} else if (kind == 6) {
		// Different rates of tarnish on raised filigree and recessed brass.
		float patina = texture(noise_tex, uv * 0.22).r;
		float brush = texture(noise_tex, uv * vec2(0.6, 8.0)).r;
		float glint = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		col = mix(tint * vec3(0.72, 0.59, 0.55), tint * vec3(1.22, 1.19, 1.11), smoothstep(0.19, 0.82, patina));
		col *= (0.93 + 0.14 * brush) * (1.0 + glint * glint * 0.56);
		EMISSION = tint * (0.18 + 0.1 * glint);
		height = 0.002 * brush;
		rough = mix(0.26, 0.52, patina);
		METALLIC = 0.28;
	} else if (kind == 7) {
		// Different values on the cut faces keep luminous gems dimensional.
		vec3 facet = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
		float cut = dot(facet, normalize(vec3(-0.6, 0.7, 0.38)));
		float edge = 1.0 - clamp(dot(facet, VIEW), 0.0, 1.0);
		float flash = smoothstep(0.66, 0.96, cut);
		float heart = smoothstep(-0.46, 0.32, lpos.y);
		col = tint * (0.22 + 0.14 * cut);
		EMISSION = tint * (0.23 + 0.55 * heart + 0.25 * cut + 0.31 * edge * edge)
			+ vec3(0.32, 0.42, 0.51) * flash;
		rough = 0.32;
	} else {
		float grain = texture(noise_tex, vec2(uv.x * 4.5, uv.y * 0.3)).r;
		float fine = texture(noise_tex, vec2(uv.x * 31.0, uv.y * 1.3)).r;
		col = tint * mix(0.65, 1.25, grain) * mix(0.85, 1.1, fine);
		height = grain * 0.004 + fine * 0.002;
	}
	if (kind == 1 || kind == 5 || kind == 4) {
		vec2 runoff = masonry_pos.xz + vec2(0.41,0.73) * masonry_pos.y;
		float damp = texture(noise_tex, runoff * 0.27).r;
		float fleck = texture(noise_tex, runoff * 3.6).r;
		float moss = smoothstep(0.66,0.84,damp + fleck * 0.22 - height * 6.0);
		col = mix(col, vec3(0.094,0.163,0.059) * (0.55 + fleck), moss * 0.73);
		height += moss * 0.004;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = kind == 6 ? 0.72 : 0.3;

	// Tilt the normal by the slope of the surface's relief.
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
