shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/myth.gdshaderinc"
uniform bool sunfin = false;
#define TOON_RIM 0.35
#include "res://shaders/toon.gdshaderinc"

void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	float radius = INSTANCE_CUSTOM.y;
	float phase = TIME * (sunfin ? 2.9 : 9.8) + seed;
	float speed = sunfin ? 0.31 : 0.48;
	float angle = TIME * speed + seed;
	float span = abs(VERTEX.x);
	// Rotate around the wing root. Tips trail the root of the stroke.
	float flex = sunfin ? 0.39 * sin(phase - span * 1.6) : 0.45 + 0.61 * sin(phase - span);
	float flap = sign(VERTEX.x) * smoothstep(0.055, 0.23, span) * flex;
	mat2 roll = mat2(vec2(cos(flap),sin(flap)),vec2(-sin(flap),cos(flap)));
	VERTEX.xy = roll * VERTEX.xy;
	NORMAL.xy = roll * NORMAL.xy;
	if (sunfin) {
		VERTEX.x += sin(phase - VERTEX.z * 2.6) * smoothstep(0.4,1.35,VERTEX.z) * 0.18;
	}
	if (radius > 0.0) {
		float c = cos(angle);
		float s = sin(angle);
		mat2 heading = mat2(vec2(-c,-s),vec2(s,-c));
		VERTEX *= INSTANCE_CUSTOM.w;
		VERTEX.xz = heading * VERTEX.xz + radius * vec2(c,s);
		NORMAL.xz = heading * NORMAL.xz;
		VERTEX.y += INSTANCE_CUSTOM.z + 0.52 * sin(angle * 3.0) - 0.086 * sin(phase);
	}
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 pigment = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = pigment;
	ROUGHNESS = 0.5;
	SPECULAR = 0.22;
	BACKLIGHT = pigment * 0.68;
	EMISSION = pigment * COLOR.a * (0.56 + night * 1.4);
}
