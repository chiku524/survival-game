shader_type spatial;
render_mode unshaded;
instance uniform vec4 iris;
instance uniform vec4 gaze;
varying vec3 axis;

void vertex() {
	axis = NORMAL;
}

void fragment() {
	vec3 n = normalize(axis);
	vec2 p = vec2(dot(n.xz, gaze.xy), n.y);
	vec3 ink = vec3(0.009, 0.006, 0.021);
	float radius = length(p);
	float edge = 1.0 - smoothstep(0.69, 0.93, radius);
	float pupil = smoothstep(0.86, 1.06, length(p * gaze.zw));
	float glint = 1.0 - smoothstep(0.13, 0.235, length(p - vec2(-0.24, 0.29)));
	float fleck = 1.0 - smoothstep(0.045, 0.115, length(p - vec2(0.32, -0.42)));
	float bright = mix(1.1, 0.33, smoothstep(-0.56, 0.48, p.y));
	vec3 lens = mix(ink, iris.rgb * bright * (1.0 + iris.a), edge * pupil);
	ALBEDO = lens + vec3(0.9, 0.96, 1.0) * (glint * 2.0 + fleck * 0.87);
}
