extends MultiMeshInstance3D
## Local, transient contacts. One batch, split so a splash cannot evict
## the walking trail. No physics bodies, network messages or saved nodes.
const BOOTS := 40
const SPRAY := 72
const CAPACITY := BOOTS + SPRAY
const Settings := preload("res://src/settings.gd")
const Realms := preload("res://src/realms.gd")
var boots := 0
var spray := 0
var clock := 0.0
var expires := 0.0
var paint := ShaderMaterial.new()
var neighbour := 0
var last_feet := Vector3.ZERO
var next_side := 1.0

const MARKS := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float clock;
varying flat vec3 mark;
void vertex() {
	// Birth, lifetime, shape (0 sole, 1 ring, 2 droplet), side or angle.
	float age = clock - INSTANCE_CUSTOM.x;
	float t = age / max(0.001, INSTANCE_CUSTOM.y);
	float kind = INSTANCE_CUSTOM.z;
	float side = INSTANCE_CUSTOM.w;
	mark = vec3(t, kind, side);
	if (INSTANCE_CUSTOM.y <= 0.0 || t >= 1.0) {
		VERTEX = vec3(0.0);
	} else if (kind > 2.5) {
		// A short crown of flared sheets at the base of each splash.
		vec2 dir = vec2(cos(side), sin(side));
		float h = 1.0 - UV.y;
		float radius = 0.055 + t * 0.19 + h * h * 0.10;
		VERTEX.xz = radius * (dir + vec2(-dir.y, dir.x) * (UV.x - 0.5) * 0.86);
		VERTEX.y = h * 4.9 * age * (INSTANCE_CUSTOM.y - age);
	} else if (kind > 1.5) {
		// The flight time sets the initial vertical speed under gravity.
		vec2 dir = vec2(cos(side), sin(side));
		VERTEX.xz = dir * age * (0.7 + 0.45 * fract(side * 5.7));
		VERTEX.y = 4.9 * age * (INSTANCE_CUSTOM.y - age);
		vec2 size = vec2(0.039, 0.085) * (1.0 - 0.6 * t) * (0.72 + 0.48 * fract(side*2.8));
		vec2 offset = (UV - 0.5) * size;
		offset.x -= offset.y * dot(dir, INV_VIEW_MATRIX[0].xz) * (0.95 - 1.9 * t);
		VERTEX += mat3(INV_VIEW_MATRIX) * vec3(offset, 0.0);
	} else if (kind > 0.5) {
		VERTEX.xz *= 0.17 + INSTANCE_CUSTOM.y * (1.0 - (1.0-t)*(1.0-t)) * 1.3;
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float t = mark.x;
	float alpha;
	vec3 tint = COLOR.rgb;
	if (mark.y < 0.5) {
		// Separate heel and forefoot, mirrored arches and chevron tread.
		p.x *= mark.z;
		float ball = length(vec2(p.x + 0.09, (p.y + 0.42) * 1.69)) - 0.87;
		float heel = length(vec2(p.x - 0.08, (p.y - 0.61) * 2.2)) - 0.70;
		float edge = min(ball, heel);
		float grooves = smoothstep(0.70, 0.92, cos((p.y + abs(p.x)*0.18)*29.0));
		alpha = (1.0 - smoothstep(-0.09, 0.035, edge)) * (1.0 - 0.48 * grooves);
		alpha *= 1.0 - smoothstep(0.34, 1.0, t);
	} else if (mark.y < 1.5) {
		float r = length(p);
		float arc = abs(r - 0.88 + 0.024 * sin(p.x * 18.0 + p.y * 9.0));
		float crest = 1.0 - smoothstep(0.012, 0.083, arc);
		float lace = 0.65 + 0.35 * sin(18.0 * p.x + 21.0 * p.y);
		alpha = (crest * lace + 0.38 * (1.0 - smoothstep(0.01,0.055,abs(r-0.62)))) * (1.0-t);
		tint *= 2.3;
	} else if (mark.y < 2.5) {
		p.x *= 1.0 + p.y * 0.31;
		float r = length(p);
		alpha = (1.0 - smoothstep(0.78, 0.97, r)) * (1.0-t*t);
		float glint = 1.0 - smoothstep(0.1, 0.34, length(p + vec2(0.26,0.3)));
		tint *= vec3(0.57,0.89,1.28) + 1.45 * smoothstep(0.54,0.82,r) + 3.0 * glint;
	} else {
		float rim = UV.y - 0.46 * p.x * p.x - 0.11 * sin(6.0 * p.x + mark.z);
		alpha = smoothstep(0.0, 0.07, rim) * (1.0 - t*t) * (0.52 + 0.36 * UV.y);
		tint *= vec3(0.37, 0.92, 1.27) + 2.7 * (1.0 - smoothstep(0.025, 0.16, rim));
	}
	ALBEDO = tint;
	ALPHA = COLOR.a * alpha;
}
"""

func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1.5
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	paint.shader = Shader.new()
	paint.shader.code = MARKS
	plane.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = plane
	multimesh.instance_count = CAPACITY
	clear_marks()


func clear_marks() -> void:
	visible = false
	set_process(false)
	clock = 0.0
	expires = 0.0
	boots = 0
	spray = 0
	for i in CAPACITY:
		multimesh.set_instance_custom_data(i, Color(0,0,0,0))
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)


func _process(delta: float) -> void:
	clock += delta
	if clock >= expires or not Settings.effect("trails"):
		clear_marks()
	else:
		paint.set_shader_parameter("clock", clock)


func _stamp(at: Vector3, axes: Basis, tint: Color, duration: float, kind: int, side: float) -> void:
	if visible and global_position.distance_squared_to(at) > 96.0 * 96.0:
		clear_marks()
	if not visible:
		global_position = at
		paint.set_shader_parameter("clock", clock)
		visible = true
		set_process(true)
	var slot := boots % BOOTS if kind == 0 else BOOTS + spray % SPRAY
	if kind == 0:
		boots += 1
	else:
		spray += 1
	multimesh.set_instance_transform(slot, Transform3D(axes, at - global_position))
	multimesh.set_instance_color(slot, tint)
	multimesh.set_instance_custom_data(slot, Color(clock, duration, kind, side))
	expires = maxf(expires, clock + duration)


# Reuse the nearby player selected for bending grass. Ignore changes of
# neighbour and position snaps, and sample terrain only once per stride.
func follow_neighbour(world, peer: int, feet: Vector3, aboard: bool) -> void:
	if peer == 0 or aboard or not Settings.effect("trails"):
		neighbour = 0
		return
	var travel := feet - last_feet
	if peer != neighbour or travel.length_squared() > 4.0:
		neighbour = peer
		last_feet = feet
		return
	travel.y = 0.0
	if travel.length_squared() < 1.0:
		return
	last_feet = feet
	next_side = -next_side
	var normal := Vector3.UP
	var land = world.terrain
	if feet.y >= land.water_level - 0.025:
		var height: float = land.ground_at(feet.x, feet.z)
		if absf(feet.y - height) > 0.18:
			return
		normal = Vector3(height - land.ground_at(feet.x + 0.14, feet.z), 0.14, height - land.ground_at(feet.x, feet.z + 0.14)).normalized()
	contact(world, feet, travel.normalized(), normal, next_side, 0.4, true)


func contact(world, feet: Vector3, facing: Vector3, normal: Vector3, side: float, force: float, grounded: bool) -> void:
	if not Settings.effect("trails") or not world.atlas.local_area.is_empty():
		return
	var land = world.terrain
	var depth: float = land.water_level - feet.y
	var right := facing.cross(Vector3.UP).normalized()
	var at := feet + right * (0.105 * side)
	if depth > 0.025 and depth < 2.2:
		at.y = land.water_level + 0.028
		var fire: bool = Realms.SEA_FIRE[Realms.look(land.realm_at(at.x, at.z))] > 0.0
		var tint := Color(1.0, 0.31, 0.04, 0.94) if fire else Color(0.69, 0.94, 1.0, 0.92)
		if not fire:
			_stamp(at, Basis.IDENTITY, tint, 0.58 + force * 0.38, 1, side)
			if Settings.quality >= 2:
				for i in 8:
					var angle := TAU * i / 8.0 + clock
					var lift := 0.25 + force * 0.27 + sin(angle * 3.0) * 0.058
					_stamp(at, Basis.IDENTITY, tint, lift, 3, angle)
		if Settings.quality >= 1:
			var count := 4 + roundi(6.0 * force)
			for i in count:
				var angle := (i + clock) * 2.4
				var duration := (0.26 + force * 0.46) * (0.8 + 0.2 * sin(angle * 2.7))
				_stamp(at, Basis.IDENTITY, tint, duration, 2, angle)
		return
	if not grounded or normal.y < 0.68 or world.trodden(at.x, at.z):
		return
	# Interpolate the actual collision triangles, not the noise function.
	# Reject decks and other elevated surfaces.
	at.y = land.ground_at(at.x, at.z)
	if absf(at.y - feet.y) > 0.18 or at.y < land.water_level:
		return
	var beach: bool = at.y - land.water_level < 1.3
	var snow: bool = not beach and world.snows_at(at)
	var tint := Color(0.088, 0.052, 0.028, 0.57) if beach else Color(0.022, 0.043, 0.026, 0.45)
	if snow:
		tint = Color(0.13, 0.23, 0.41, 0.53)
	var life := 9.0 if snow else (6.0 if beach else 3.0)
	var back := -facing.slide(normal).normalized()
	var axes := Basis(normal.cross(back) * 0.155, normal, back * 0.32)
	_stamp(at + normal * 0.012, axes, tint, life * (1.0 - 0.65 * world.rain_amount), 0, side)
