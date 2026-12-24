shader_type spatial;
render_mode cull_disabled;
// The small glowing things that grow all over the island: lantern flowers,
// tall mushrooms, ember blooms, and crystals. Each part of the mesh says
// in its UV how far it glows (x: 0 for a stalk, 1 for a cap or a crystal's
// tip). Each plant is given its colour, and its alpha sets the beat it
// breathes to.

#include "res://shaders/myth.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// 1 for crystal, which is hard and glassy; 0 for anything that grows.
uniform float glassy = 0.0;


#define TOON_RIM 0.3
#include "res://shaders/toon.gdshaderinc"

varying vec3 lpos;
varying float beat;

void vertex() {
	lpos = VERTEX;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Soft things nod in the wind; crystal does not.
	float sway = sin(TIME * 1.4 + w.x * 0.6 + w.z * 0.5) * 0.06 * VERTEX.y * (1.0 - glassy);
	VERTEX.x += sway;
	VERTEX.z += sway * 0.6;
	beat = 0.72 + 0.28 * sin(TIME * (0.6 + COLOR.a) + COLOR.a * 50.0);
}

void fragment() {
	float lit = clamp(UV.x, 0.0, 1.0);
	vec3 hue = clamp(COLOR.rgb, 0.0, 1.0);
	float n = texture(noise_tex, lpos.xz * 3.0 + lpos.y * 2.0).r;
	vec3 stalk = mix(vec3(0.5, 0.48, 0.38), hue, 0.3) * 0.45;
	ALBEDO = mix(stalk, hue * 0.55, lit) * mix(0.65, 1.0, n);
	if (UV.y < -0.01) {
		float vein = smoothstep(0.54, 0.97, -UV.y);
		vec3 sepal = mix(vec3(0.038, 0.15, 0.047), vec3(0.22, 0.39, 0.08), vein);
		vec3 petal = mix(hue * vec3(0.86, 0.48, 0.16), vec3(1.0, 0.96, 0.68), smoothstep(0.49, 1.0, lit));
		ALBEDO = mix(sepal, petal * (0.69 + 0.26 * vein), smoothstep(0.12, 0.5, lit));
		BACKLIGHT = ALBEDO * 0.34;
	}
	ROUGHNESS = mix(0.6, 0.1, glassy);
	SPECULAR = mix(0.3, 0.9, glassy);
	// A face of crystal seen edge-on shows the light inside it.
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	// Thin, luminous cap margins and flecks of light along the gills.
	// Crystal retains the sharper unbroken glint of its cut faces.
	float speckle = smoothstep(0.65, 0.79, n);
	float margin = edge * edge * lit;
	float inner = mix(1.0 + night * (0.55 * margin + 0.64 * speckle), 0.55 + edge * 0.9, glassy);
	EMISSION = hue * hue * lit * lit * inner * beat * glow_level(0.35) * 1.25 * mix(0.75, 1.2, n);
}
