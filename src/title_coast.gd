extends Control
## A twilight view over the island. The sky and the water move continuously.
## The headlands, town and trees are drawn once per layout change.

const SKY := """
shader_type canvas_item;
uniform float aspect = 1.77778;
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031,0.1030,0.0973));
	p3 += dot(p3,p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void fragment() {
	vec2 p = vec2((UV.x-0.31)*aspect, UV.y);
	float horizon = 0.68;
	float y = min(p.y, 2.0*horizon-p.y);
	vec3 sky = mix(vec3(0.035,0.067,0.19),vec3(0.19,0.34,0.62),smoothstep(0.0,0.49,y));
	sky = mix(sky,vec3(0.88,0.56,0.59),smoothstep(0.34,0.62,y));
	sky = mix(sky,vec3(1.0,0.83,0.57),smoothstep(0.54,0.69,y));
	vec2 q = vec2(p.x, y-0.48);
	float r = length(q);
	sky += vec3(0.49,0.27,0.12)*exp(-r*5.8);
	vec2 stars = vec2(p.x,y)*58.0;
	float h = hash(floor(stars));
	vec2 s = fract(stars)-0.2-0.6*vec2(h,hash(floor(stars)+27.0));
	float star = 1.0-smoothstep(0.01,0.095,length(s));
	star += max(0.0,1.0-abs(s.x*s.y)*500.0)*(1.0-smoothstep(0.0,0.25,length(s)))*step(0.986,h);
	sky += star*step(0.82,h)*(0.53+0.29*sin(TIME*1.5+h*210.0))*(1.0-smoothstep(0.28,0.56,y));
	// A pale moon with an amber limb and two small companions.
	float disc = 1.0-smoothstep(0.117,0.119,r);
	vec3 moon = mix(vec3(1.0,0.98,0.8),vec3(1.0,0.72,0.45),smoothstep(-0.065,0.105,q.y));
	moon += (noise(q*26.0)+noise(q*68.0)-1.0)*0.065;
	sky = mix(sky,moon,disc);
	sky += vec3(1.0,0.85,0.5)*0.65*(1.0-smoothstep(0.0,0.0016,abs(r-0.127)));
	for (int i=0;i<2;i++){
		vec2 c = q - (i==0?vec2(-0.32,-0.13):vec2(0.29,-0.086));
		float radius = i==0?0.033:0.022;
		float crescent = (1.0-smoothstep(radius-0.001,radius,length(c))) * smoothstep(radius*0.85,radius*0.91,length(c-vec2(0.008,-0.008)));
		sky += crescent * vec3(0.81,0.75,0.48);
	}
	// Layered banks of cloud, with narrow painted highlights.
	vec2 wind = vec2(p.x*4.7+TIME*0.014,y*17.0);
	float cloud = noise(wind)*0.59+noise(wind*2.3)*0.28+noise(wind*6.1)*0.13;
	float mask = smoothstep(0.24,0.49,y)*smoothstep(0.07,0.34,r);
	vec3 tint = mix(vec3(1.0,0.76,0.66),vec3(0.43,0.39,0.63),smoothstep(0.56,0.66,cloud));
	sky = mix(sky,tint,mask*smoothstep(0.53,0.56,cloud)*0.75);
	if (p.y > horizon) {
		float d = p.y-horizon;
		vec2 uv = vec2(p.x*30.0, p.y*530.0)/(1.0+4.0*d);
		float line = noise(uv+vec2(TIME*0.54,TIME*0.43));
		float glint = smoothstep(0.5,0.77,line)*exp(-abs(p.x+0.055*(line-0.5))*13.0);
		sky = mix(vec3(0.42,0.6,0.79),vec3(0.046,0.14,0.31),smoothstep(0.0,0.29,d));
		sky += vec3(1.0,0.59,0.29)*glint*1.8 + vec3(0.18,0.31,0.36)*smoothstep(0.66,0.81,line);
	}
	COLOR = vec4(sky * (1.0-0.36*smoothstep(0.5,1.0,UV.x)),1.0);
}
"""

var sky := ColorRect.new()
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = SKY
	var paint := ShaderMaterial.new()
	paint.shader = shader
	sky.material = paint
	sky.mouse_filter = MOUSE_FILTER_IGNORE
	sky.show_behind_parent = true
	add_child(sky)
	sky.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func _fir(at: Vector2, h: float, color: Color) -> void:
	var tip := at - Vector2(0, h)
	draw_line(tip, at, color, maxf(1.0, h*0.042))
	for j in 9:
		var t := (j+1)/10.0
		var mid := tip + Vector2(0, t*h)
		var width := (0.04 + t*0.19)*h*rng.randf_range(0.76,1.12)
		for side in [-1, 1]:
			var dx: float = width*side
			_poly([mid-Vector2(0,h*0.15), mid+Vector2(dx,h*0.056), mid+Vector2(dx*0.52,h*0.03), mid+Vector2(dx*0.79,h*0.094), mid+Vector2(0,h*0.038)], color)


func _tower(x: float, base: float, h: float, width: float) -> void:
	var top := base-h
	var wall := Color("303464")
	var roof := Color("15284d")
	draw_rect(Rect2(x-width,top,width*2,h),wall)
	draw_rect(Rect2(x-width,top,width*0.33,h),Color("76547b"))
	for i in 3:
		draw_rect(Rect2(x-width*0.71+i*width*0.52,top+4,width*0.26,8),Color("ffc972"))
	_poly([Vector2(x-width*1.5,top),Vector2(x-width*0.52,top-h*0.27),Vector2(x,top-h*0.62),Vector2(x+width*0.52,top-h*0.27),Vector2(x+width*1.5,top)],roof)
	draw_line(Vector2(x,top-h*0.72),Vector2(x,top-h*0.45),roof,2)
	draw_circle(Vector2(x,top-h*0.68),2.3,Color("ffd58a"))


func _draw() -> void:
	if size.y < 1.0 or sky.material == null:
		return
	sky.material.set_shader_parameter("aspect",size.aspect())
	rng.seed = 3407
	# Work in a 900-unit frame centred below the moon.
	var scale_factor := size.y/900.0
	draw_set_transform(Vector2(size.x*0.31,0),0,Vector2.ONE*scale_factor)
	var bound := ceili(size.aspect()*900.0)+120
	for layer in 3:
		var ridge := PackedVector2Array()
		for x in range(-bound,bound+1,6):
			var peak := absf(sin(x*0.008+layer*4.8))*82.0 + 26.0*sin(x*0.024+layer) + rng.randf_range(-6,6)
			var y := 582.0 + layer*12.0 - peak*smoothstep(12.0,280.0,absf(x))
			ridge.append(Vector2(x,minf(y,609.0 + layer*9.0)))
		var bottom := 615.0 + layer*9.0
		ridge.append(Vector2(ridge[-1].x,bottom))
		ridge.append(Vector2(-bound,bottom))
		draw_colored_polygon(ridge,[Color("ab718c"),Color("765e8d"),Color("464b79")][layer])
	# Port on a headland. Warm windows follow the shoreline.
	_poly([Vector2(30,660),Vector2(119,603),Vector2(237,564),Vector2(355,596),Vector2(555,670)],Color("242f59"))
	for i in 39:
		var x := rng.randf_range(93,380)
		var y := 625.0-55.0*sin((x-93.0)/287.0*PI)
		_tower(x,y+19,rng.randf_range(12,39),rng.randf_range(5,13))
	for p in [Vector2(184,68),Vector2(215,106),Vector2(245,82),Vector2(277,53)]:
		_tower(p.x,581,p.y,14)
	for i in 65:
		var x := rng.randf_range(66,429)
		draw_circle(Vector2(x,647.0-0.16*(x-66)+rng.randf_range(-7,7)),rng.randf_range(0.9,2.3),Color("ffbf74"))
	var ink := Color("111c39")
	_poly([Vector2(-bound,554),Vector2(-366,611),Vector2(-230,694),Vector2(-113,715),Vector2(-41,748),Vector2(-88,793),Vector2(140,905),Vector2(-bound,905)],ink)
	for i in 36:
		var x := rng.randf_range(-740,-233)
		_fir(Vector2(x,697.0+(x+230)*0.29),rng.randf_range(45,225)*smoothstep(200,410,-x),ink)
	for i in 110:
		var x := rng.randf_range(-420,-74)
		var y := 723.0+(x+112)*0.38
		var tip := Vector2(x+7,y-rng.randf_range(10,53))
		draw_line(Vector2(x,y+21),tip,ink,2.4)
		if i%3 == 0:
			draw_circle(tip,rng.randf_range(1.2,3.4),Color("ffc973"))
	_traveller(ink)
	for i in 28:
		var x := rng.randf_range(30,750)
		_fir(Vector2(x,992.0-x*0.33),rng.randf_range(68,204),ink)
	_poly([Vector2(-15,912),Vector2(430,818),Vector2(740,725),Vector2(bound,710),Vector2(bound,920)],ink)


func _traveller(ink: Color) -> void:
	# One figure looking across the water, cloak blowing out to sea.
	var gold := Color("ffda8d")
	draw_circle(Vector2(-123,600),13,ink)
	draw_circle(Vector2(-132,590),7,ink)
	_poly([Vector2(-134,599),Vector2(-151,601),Vector2(-166,623),Vector2(-146,615),Vector2(-140,617)],ink)
	_poly([Vector2(-129,606),Vector2(-119,606),Vector2(-106,620),Vector2(-107,666),Vector2(-143,667),Vector2(-139,623)],ink)
	for x in [-134,-114]:
		var ankle := Vector2(x + (4 if x == -114 else -6),725)
		draw_line(Vector2(x,658),ankle,ink,11)
		draw_line(ankle,ankle+Vector2(11,1),ink,7)
	draw_line(Vector2(-113,622), Vector2(-94,649),ink,8)
	draw_line(Vector2(-94,649),Vector2(-83,640),ink,6)
	draw_line(Vector2(-88,724),Vector2(-80,587),ink,4)
	draw_arc(Vector2(-80,580),9,0.3,5.0,24,gold,3,true)
	draw_circle(Vector2(-78,579),3,gold)
	_poly([Vector2(-112,614),Vector2(-139,614),Vector2(-164,643),Vector2(-211,654),Vector2(-235,677),Vector2(-196,670),Vector2(-159,686),Vector2(-118,662)],Color("22294c"))
	_poly([Vector2(-113,614),Vector2(-138,614),Vector2(-164,643),Vector2(-211,654),Vector2(-165,650),Vector2(-137,638)],Color("464066"))
	draw_polyline(PackedVector2Array([Vector2(-224,672),Vector2(-195,666),Vector2(-159,682),Vector2(-122,661)]),gold,1.8,true)
	draw_arc(Vector2(-147,653),8,0.4,5.0,22,gold,2.8,true)
	draw_circle(Vector2(-145,653),1.8,gold)
	draw_line(Vector2(-138,614),Vector2(-111,613),gold,2,true)
