// What every glowing thing in the world shares: how far into the night it
// is, and the colour each region glows.

// 0 by day, 1 in the dead of night. The world sets it from the clock.
global uniform float night;
global uniform float surface_rain;

// The glow of each region: gold in the Meadowlands, sea-green in the
// Deepwood, ember in the Red Hills, violet on the Ironmoor, and ice-blue
// on the Starfall Peaks; then the moons beyond: ember-red on the Ember
// Moon, rose-violet on the Glimmer Moon, and aurora green on the Rime Moon.
// `region` runs from 1 to just under 9.
vec3 region_glow(float region) {
	vec3 col = vec3(1.0, 0.78, 0.3);
	col = mix(col, vec3(0.15, 1.0, 0.8), smoothstep(1.9, 2.1, region));
	col = mix(col, vec3(1.0, 0.36, 0.08), smoothstep(2.9, 3.1, region));
	col = mix(col, vec3(0.62, 0.36, 1.0), smoothstep(3.9, 4.1, region));
	col = mix(col, vec3(0.5, 0.82, 1.0), smoothstep(4.9, 5.1, region));
	col = mix(col, vec3(1.0, 0.3, 0.1), step(5.5, region));
	col = mix(col, vec3(1.0, 0.36, 0.85), step(6.5, region));
	col = mix(col, vec3(0.4, 1.0, 0.6), step(7.5, region));
	return col;
}

// Broad wind fronts pass through flowers and treetops together.
// Convert the world force back into the rotated instance's local axes.
vec3 field_wind(vec2 ground, float clock, mat3 basis) {
	float front = sin(dot(ground, vec2(0.35, 0.21)) - clock * 1.9);
	float push = 0.28 + front * 0.47 + surface_rain * (0.45 + 0.16 * front);
	return vec3(1.0, 0.0, 0.6) * basis * push;
}

// Project one moving pattern across leaves, grass and the ground.
// World coordinates keep the boundaries continuous across chunks.
vec3 passing_shade(sampler2D field, vec2 ground, float clock) {
	vec2 wind = vec2(-0.003, 0.0016) * clock;
	float bank = texture(field, ground * 0.007 + wind).r;
	float light = smoothstep(0.38, 0.53, bank);
	return mix(mix(vec3(0.57, 0.74, 0.98), vec3(1.04, 1.03, 1.0), light), vec3(1.0), night);
}

// How brightly living light shows: faint by day, full by night.
float glow_level(float by_day) {
	return mix(by_day, 1.0, night);
}
