extends RefCounted
## Harmless visitors to island landmarks. Each flock uses a single draw
## and its own fixed flight path, independent of the simulation and saves.
const Art := preload("res://src/beast_art.gd")
const Mat := preload("res://src/materials.gd")
const FLIGHT := preload("res://shaders/flight.gdshader")


static func mesh(ray: bool) -> ArrayMesh:
	var art := Art.new("sunfin" if ray else "veilwing")
	if Mat._cache.has(art.key):
		return Mat._cache[art.key]
	if ray:
		art.stroke([[Vector3(0,0,-0.53),0.04,"ffe0a000"],[Vector3(0,0,-0.37),0.23,"e2832800",0.135],
			[Vector3(0,0,0),0.27,"b9433000",0.148],[Vector3(0,0,0.39),0.096,"511e4b00"],
			[Vector3(0,0,0.77),0.028,"33203f00"],[Vector3(0,0.08,1.31),0.017,"ff8031ee"]],10)
		art.jewel(Vector3(0,0.08,1.31),0.055,"fff47eff")
	else:
		art.stroke([[Vector3(0,0,-0.24),0.023,"f8cc6b00"],[Vector3(0,0,-0.12),0.085,"27405800"],
			[Vector3.ZERO,0.073,"42638800"],[Vector3(0,0.03,0.29),0.018,"7efeffcc"]])
	for i in [-1,1]:
		var s := float(i)
		if ray:
			for j in 8:
				var t := j / 7.0
				var span := 1.1 - t * t * 0.68
				var root := Vector3(0.09*s,0,-0.37+t*0.56)
				var mid := Vector3(span*0.53*s,0.05,-0.25+0.55*t)
				var tip := Vector3(span*s,0.17-0.18*t,-0.18+0.79*t)
				art.stroke([[root,0.115,"93263c00",0.058],[mid,0.093,"ff8c3100",0.039],
					[mid.lerp(tip,0.65),0.053,"6d243c00",0.022],[tip,0.004,"ffe269ff"]],6)
			art.plume(Vector3(0.13*s,0,-0.35),Vector3(0.21*s,0.06,-0.53),Vector3(0.28*s,0.08,-0.67),0.055,"7e193300","ff923600","fff484ff")
			art.jewel(Vector3(0.37*s,0.104,-0.14),0.044,"ffdc63ff")
			art.jewel(Vector3(0.145*s,0.067,-0.426),0.029,"65fbffab")
			art.plume(Vector3(0,0,0.69),Vector3(0.123*s,0,0.94),Vector3(0.17*s,0.07,1.15),0.078,"701b4100","f75e1e00","ffd65aee")
		else:
			# Layered moth wings with a crescent eye and two streamer tails.
			for j in 7:
				var t := j / 6.0
				var root := Vector3(0.012*s,0,-0.14+0.26*t)
				var span := 0.69 - 0.41*t
				var tip := Vector3(span*s,0.17,-0.53+t*1.07)
				var mid := root.lerp(tip,0.58) + Vector3.UP*0.074
				art.stroke([[root,0.052,"2f204800",0.016],[mid,0.106,"4ddcd045",0.028],
					[mid.lerp(tip,0.39),0.088,"303b7800",0.022],
					[mid.lerp(tip,0.77),0.049,"9a61c653",0.014],[tip,0.003,"c6ffffe8"]],5)
			art.jewel(Vector3(0.39*s,0.204,-0.179),0.062,"ffd478ea")
			art.jewel(Vector3(0.391*s,0.242,-0.183),0.033,"281d5200")
			art.stroke([[Vector3(0.18*s,0.14,0.28),0.045,"784fbc00"],[Vector3(0.27*s,0.14,0.51),0.046,"57e1db00"],
				[Vector3(0.32*s,0.22,0.82),0.009,"a9fff4dd"]])
			art.stroke([[Vector3(0,0,-0.18),0.012,"44245000"],[Vector3(0.09*s,0.14,-0.27),0.01,"281c5000"],[Vector3(0.14*s,0.17,-0.36),0.005,"c9fffbbb"]])
			art.jewel(Vector3(0.14*s,0.17,-0.36),0.02,"8ffbffff")
			art.jewel(Vector3(0.047*s,0.037,-0.163),0.024,"f7cb52ff")
	Mat._cache[art.key] = art.brush.commit()
	return Mat._cache[art.key]


static func material(ray: bool) -> ShaderMaterial:
	var key := "flight_%s" % ray
	if not Mat._cache.has(key):
		var paint := ShaderMaterial.new()
		paint.shader = FLIGHT
		paint.set_shader_parameter("sunfin", ray)
		Mat._cache[key] = paint
	return Mat._cache[key]


static func flock(site) -> void:
	var ray: bool = site.kind == "wreck"
	var radius := 8.0 if ray else 5.4
	var high := maxf(0.0, site.terrain.water_level - site.position.y)
	for i in 24:
		var angle := i * TAU / 24.0
		high = maxf(high, site._ground(cos(angle)*radius, sin(angle)*radius))
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_custom_data = true
	group.mesh = mesh(ray)
	group.instance_count = 2 if ray else 4
	for i in group.instance_count:
		group.set_instance_transform(i, Transform3D.IDENTITY)
		var phase: float = site.index * 1.618 + i * TAU / group.instance_count
		group.set_instance_custom_data(i, Color(phase, radius, i*0.42, 0.93 - i*0.09))
	var visitors := MultiMeshInstance3D.new()
	visitors.name = "Sunfins" if ray else "Veilwings"
	visitors.multimesh = group
	visitors.position.y = high + (4.2 if ray else 2.15)
	visitors.custom_aabb = AABB(Vector3(-11,-2,-11), Vector3(22,6,22))
	visitors.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visitors.material_override = material(ray)
	visitors.visibility_range_end = 110.0 if ray else 72.0
	site.add_child(visitors)
