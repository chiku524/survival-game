extends RefCounted
## Cache one painted mesh per set of ornaments. All coordinates are local
## to the moving joint, including the tips of antlers and hanging jewels.
const Mat := preload("res://src/materials.gd")
const PAINT := preload("res://shaders/regalia.gdshader")

var brush := SurfaceTool.new()
var key: String
var count := 0
var vertices := 0

func _init(label: String) -> void:
	key = "regalia_" + label
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)


func stroke(points: Array, sides := 6) -> void:
	# Each knot gives its position, radius, colour and optional thickness.
	var rings: Array = []
	for p in points:
		rings.append([p[0], p[1], p[3] if p.size() > 3 else p[1], Color(p[2])])
	var part := Mat.loft("%s_%d" % [key, count], rings, sides, false)
	brush.append_from(part, 0, Transform3D.IDENTITY)
	vertices += part.surface_get_array_len(0)
	count += 1


func plume(a: Vector3, b: Vector3, c: Vector3, width: float, root: String, mid: String, tip: String) -> void:
	stroke([[a, width * 0.42, root], [b, width, mid, width * 0.48],
		[b.lerp(c, 0.6), width * 0.52, mid, width * 0.28], [c, width * 0.025, tip]], 5)


func jewel(p: Vector3, radius: float, dye: String) -> void:
	stroke([[p + Vector3.DOWN * radius * 1.8, 0.001, dye],
		[p, radius, dye], [p + Vector3.UP * radius * 0.79, 0.002, "fff8ceff"]], 5)


func finish(parent: Node3D) -> MeshInstance3D:
	if not Mat._cache.has(key):
		Mat._cache[key] = brush.commit()
	if not Mat._cache.has("regalia_material"):
		var mat := ShaderMaterial.new()
		mat.shader = PAINT
		Mat._cache["regalia_material"] = mat
	return Mat.add_mesh(parent, Mat._cache[key], Mat._cache["regalia_material"], Vector3.ZERO)


func crown(c) -> void:
	if not Mat._cache.has(key):
		for i in [-1, 1]:
			var s := float(i)
			match c.kind:
				c.Kind.TUSK:
					# Old Tusk's hooked outer sabres and broken basalt brow.
					stroke([[Vector3(0.09*s,-0.19,-0.4),0.049,"68433900"],
						[Vector3(0.18*s,-0.18,-0.53),0.055,"ebaa6500"],
						[Vector3(0.235*s,-0.09,-0.575),0.046,"fff1ce00"],
						[Vector3(0.25*s,0.03,-0.56),0.032,"ffe4a700"],
						[Vector3(0.21*s,0.13,-0.48),0.003,"ff7041ff"]], 8)
					for j in 3:
						var p := Vector3((0.065+0.048*j)*s,0.11-0.042*j,-0.27+0.037*j)
						plume(p, p+Vector3(0.06*s,0.083,0.016),p+Vector3(0.14*s,0.17,0.21),0.077,"291f3000","63394700","ffa540ff")
				c.Kind.MOTHER:
					# An open fan of flame around a charcoal mask.
					for j in 8:
						var angle := j * 0.365
						var ray := Vector3(sin(angle)*s,cos(angle),0)
						var p := Vector3(0,0.05,-0.08) + ray * 0.16
						var reach := 0.36 if j % 2 == 0 else 0.29
						plume(p,p+ray*0.15+Vector3.BACK*0.02,p+ray*reach+Vector3.BACK*0.26,0.105,"401b2900","b8312400","ffac47ff")
					plume(Vector3(0.01*s,0.18,-0.25),Vector3(0.115*s,0.204,-0.248),Vector3(0.27*s,0.26,-0.16),0.058,"411d2900","451b2600","ff6b31ff")
				c.Kind.HORN:
					# A second pair of tall weathered horns above the curls.
					stroke([[Vector3(0.07*s,0.1,-0.05),0.078,"42364700"],
						[Vector3(0.15*s,0.29,-0.04),0.072,"655c7300"],
						[Vector3(0.21*s,0.34,-0.015),0.069,"ffcf7400"],
						[Vector3(0.28*s,0.39,0.04),0.064,"47476100"],
						[Vector3(0.36*s,0.46,0.15),0.04,"7991ba00"],
						[Vector3(0.42*s,0.62,0.26),0.002,"9cdfffff"]], 7)
					plume(Vector3(0.04*s,-0.16,-0.205),Vector3(0.045*s,-0.24,-0.24),Vector3(0.028*s,-0.45,-0.12),0.061,"473e4500","92899900","e9e8ea00")
				c.Kind.PALE, c.Kind.SNOWCAT, c.Kind.CAT, c.Kind.WOLF:
					var wolf: bool = c.kind == c.Kind.WOLF
					var dark: bool = c.kind == c.Kind.CAT
					var pale: bool = c.kind == c.Kind.PALE
					var dye := "3c2d5700" if dark else ("8996aa00" if wolf else "c9e4f800")
					var ice := "bb66ffff" if dark else "f3fbff00"
					var root := Vector3(0.095*s,0.105,-0.153)
					for j in 3:
						var p := root + Vector3(0,0.067-j*0.055,0)
						plume(p,p+Vector3(0.058*s,-0.018,0.052),p+Vector3(0.106*s,0.023-j*0.042,0.147),0.049,"36354f00",dye,ice)
					if pale:
						for j in 4:
							var p := Vector3(0.088*s,0.19-0.032*j,-0.108)
							plume(p,p+Vector3(0.071*s,0.083,0.067),p+Vector3((0.13+0.05*j)*s,0.32-j*0.09,0.235),0.054,"31497300","6496d630","89faffff")
						stroke([[Vector3(0.054*s,0.03,-0.292),0.018,"9fcae400"],[Vector3(0.06*s,-0.046,-0.325),0.016,"e5f8ff00"],[Vector3(0.06*s,-0.156,-0.295),0.001,"8bffffff"]])
				c.Kind.LANTERN:
					# Branches carry little pendant lights, like hanging fruit.
					for j in 3:
						var p := Vector3((0.1+0.055*j)*s,0.51+j*0.177,-0.14+j*0.052)
						var hook := p+Vector3((0.17-0.02*j)*s,0.09,-0.032)
						var end := hook+Vector3.DOWN*(0.17-j*0.025)
						stroke([[p,0.019,"77554900"],[p.lerp(hook,0.6)+Vector3.UP*0.054,0.015,"ffd88600"],[hook,0.009,"ffdc8200"],[end,0.006,"ffda8500"]],5)
						jewel(end,0.043-j*0.006,"47ffe0dd")
				c.Kind.MOSSBACK:
					for j in 4:
						var p := Vector3(0.18*s,0.06,-0.2+j*0.081)
						plume(p,p+Vector3(0.094*s,0.154,0.034),p+Vector3(0.24*s,0.23-j*0.048,0.15),0.088,"35452200","62833500","bbd86700")
				c.Kind.DRAKE:
					for j in 3:
						var p := Vector3(0.07*s,0.084-j*0.039,-0.08)
						plume(p,p+Vector3(0.079*s,0.05,0.11),p+Vector3(0.24*s,0.18-j*0.087,0.32),0.053,"371a2900","983d3000","ff942cff")
				c.Kind.DEER, c.Kind.ELK:
					var elk: bool = c.kind == c.Kind.ELK
					var p := Vector3(0.056*s,0.227,-0.162)
					for j in 3:
						var scale := 1.55 if elk else 1.0
						plume(p,p+Vector3(0.055*s,-0.053+j*0.046,0.02),p+Vector3(0.074*s,-0.138+j*0.062,0.116)*scale,0.036,"75453000","bb835300" if not elk else "52312500","fff1b900")
				c.Kind.HARE:
					for j in 3:
						var p := Vector3(0.038*s,0.032,-0.116+j*0.009)
						stroke([[p,0.002,"ffdcbe00"],[p+Vector3(0.06*s,0.009-j*0.012,-0.01),0.0014,"ffe9bf00"],[p+Vector3(0.095*s,0.024-j*0.026,0),0.0003,"fff8e400"]],4)
				c.Kind.BOAR, c.Kind.BEAR, c.Kind.RAM:
					var ram: bool = c.kind == c.Kind.RAM
					var bear: bool = c.kind == c.Kind.BEAR
					var p := Vector3(0.107*s,0,-0.045) if ram else Vector3(0.18*s,0.025,-0.112)
					for j in 3:
						var a := p + Vector3(0,0.074-j*0.052,0)
						var tone := "71503c00" if bear else ("dfcaa400" if ram else "643e3400")
						plume(a,a+Vector3(0.059*s,-0.02,0.068),a+Vector3(0.12*s,-0.078-j*0.035,0.13),0.074,"412b2600",tone,"aa7b5100")
	finish(c.head)

func drake_wing(parent: Node3D) -> MeshInstance3D:
	if not Mat._cache.has(key):
		var elbow := Vector3(0.26,0.43,0.09)
		var wrist := Vector3(0.38,0.54,0.38)
		stroke([[Vector3.ZERO,0.068,"2c1d2900"],[elbow,0.045,"762c2000"],[wrist,0.03,"fc963000"],[wrist+Vector3(0.021,0.065,-0.03),0.001,"fff2b300"]])
		for j in 5:
			var tip := Vector3(0.56-0.091*j,0.32-j*0.086,1.26-0.15*j)
			var knuckle := wrist.lerp(tip,0.45) + Vector3(0,0.028,0)
			stroke([[wrist,0.03,"40213200"],[knuckle,0.019,"421e3000"],[tip,0.003,"ff9e32ff"]],5)
			if j == 4:
				continue
			var next := tip + Vector3(-0.091,-0.086,-0.15)
			var notch := (tip + next) * 0.5 - Vector3(0,0,0.134)
			for point in [wrist,tip,notch,wrist,notch,next]:
				brush.set_normal(Vector3(1,0.6,0).normalized())
				brush.set_color(Color("ffc045cf") if point == notch else (Color("641b2d00") if point == wrist else Color("d6321b42")))
				brush.add_vertex(point)
				brush.add_index(vertices)
				vertices += 1
		for point in [Vector3.ZERO,elbow,wrist,Vector3.ZERO,wrist,Vector3(0.196,-0.024,0.66)]:
			brush.set_normal(Vector3.RIGHT)
			brush.set_color(Color("972c2510"))
			brush.add_vertex(point)
			brush.add_index(vertices)
			vertices += 1
	return finish(parent)


func regent(parent: Node3D, forge: bool) -> void:
	if not Mat._cache.has(key):
		var fire := "ff7832ff" if forge else "55ebffff"
		for i in [-1,1]:
			var s := float(i)
			# An engraved face guard and lamellar skirt below the cuirass.
			plume(Vector3(0,1.6,0.54),Vector3(0.073*s,1.34,0.62),Vector3(0.024*s,1.026,0.55),0.083,"ffe6a000","aa6a3b00",fire)
			for j in 3:
				var p := Vector3((0.135+0.24*j)*s,-0.62,0.54-j*0.07)
				plume(p,p+Vector3(0.04*s,-0.4,0.082),p+Vector3(0.11*s,-0.99+0.107*j,0.16),0.19,"c0865100","4e264000" if forge else "1c436600",fire)
			for j in 4:
				var p := Vector3((0.70+0.19*j)*s,0.87-j*0.07,-0.28)
				if forge:
					# Split volcanic chimney stacks with glowing rims.
					var top := p+Vector3((0.25+0.23*j)*s,1.52-0.21*j,-0.18)
					stroke([[p,0.21,"260f2500"],[p.lerp(top,0.66),0.19,"4e213000"],[p.lerp(top,0.74),0.185,fire],[p.lerp(top,0.79),0.17,"351c2800"],[top,0.035,"ff973bff"]])
				else:
					# The Bell Keeper's organ pipes carry suspended chimes.
					var hook := p+Vector3((0.37+0.24*j)*s,1.6-0.38*j,0)
					stroke([[p,0.12,"18264700"],[hook,0.085,"ffc67400"],[hook+Vector3(0.22*s,0.04,0),0.043,"fff1b600"]])
					var cord := hook+Vector3(0.22*s,0,0)
					stroke([[cord,0.016,"ffdf8600"],[cord+Vector3.DOWN*0.27,0.015,"eabf6700"],[cord+Vector3.DOWN*0.3,0.077,"67452800"],[cord+Vector3.DOWN*0.48,0.115,"ffc76600"],[cord+Vector3.DOWN*0.51,0.155,"ffde8b00"]])
					jewel(cord+Vector3.DOWN*0.54,0.057,fire)
	finish(parent)
