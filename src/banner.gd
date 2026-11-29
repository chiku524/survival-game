extends RefCounted
## A civilization's banner: a field in its own colour, a pattern over it in
## a second colour, and an emblem in the middle. A design is three numbers:
## [pattern, second colour, emblem].

const Civs := preload("res://src/civs.gd")

const PATTERNS := ["Plain", "Split down", "Split across", "Band across", "Band down", "Cross", "Saltire", "Border", "Quarters", "Chevron"]
const EMBLEMS := ["None", "Disc", "Diamond", "Ring", "Tower", "Star"]
const WIDE := 60
const HIGH := 38

static var _made := {}


## A design made safe to use, whatever was sent or saved: or [] if it is
## not a design at all.
static func clean(design: Variant) -> Array:
	if typeof(design) != TYPE_ARRAY or design.size() != 3:
		return []
	for part in design:
		if typeof(part) != TYPE_INT and typeof(part) != TYPE_FLOAT:
			return []
	var out: Array = [int(design[0]), int(design[1]), int(design[2])]
	if out[0] < 0 or out[0] >= PATTERNS.size() or out[1] < 0 or out[1] >= Civs.COLORS.size() or out[2] < 0 or out[2] >= EMBLEMS.size():
		return []
	return out


## Whether the pattern's second colour covers this spot. `x` runs across in
## units of the banner's height, `y` down, both from the middle; `u` and `v`
## run from 0 to 1.
static func _second(pattern: int, x: float, y: float, u: float, v: float, half: float) -> bool:
	match pattern:
		1:
			return u > 0.5
		2:
			return v > 0.5
		3:
			return absf(y) < 0.15
		4:
			return absf(x) < 0.15
		5:
			return absf(y) < 0.1 or absf(x) < 0.1
		6:
			return absf((v - 0.5) - (u - 0.5)) < 0.085 or absf((v - 0.5) + (u - 0.5)) < 0.085
		7:
			return absf(x) > half - 0.1 or absf(y) > 0.4
		8:
			return (u > 0.5) != (v > 0.5)
		9:
			return absf(y + 0.12 - absf(x) * 0.55) < 0.09
	return false


static func _emblem(emblem: int, x: float, y: float) -> bool:
	var r: float = Vector2(x, y).length()
	match emblem:
		1:
			return r < 0.2
		2:
			return absf(x) + absf(y) < 0.25
		3:
			return r > 0.13 and r < 0.22
		4:
			if y > -0.1 and y < 0.22:
				return absf(x) < 0.12
			return y > -0.2 and y <= -0.1 and (absf(x) < 0.035 or (absf(x) > 0.075 and absf(x) < 0.15))
		5:
			return r < 0.09 + 0.16 * pow(absf(cos(2.5 * atan2(x, -y))), 3.0)
	return false


## The colour of an emblem laid over a colour: pale on dark, dark on pale.
static func emblem_color(under: Color) -> Color:
	return Color(0.12, 0.12, 0.14) if under.get_luminance() > 0.6 else Color(0.96, 0.94, 0.86)


## The picture of a banner, for a flag or for the panel.
static func texture(color: int, design: Array) -> ImageTexture:
	var key := "%d:%s" % [color, design]
	if _made.has(key):
		return _made[key]
	var field: Color = Civs.COLORS[color % Civs.COLORS.size()]
	var other: Color = Civs.COLORS[int(design[1]) % Civs.COLORS.size()]
	var half: float = float(WIDE) / HIGH * 0.5
	var image := Image.create(WIDE, HIGH, false, Image.FORMAT_RGB8)
	for py in HIGH:
		for px in WIDE:
			var u: float = (px + 0.5) / WIDE
			var v: float = (py + 0.5) / HIGH
			var x: float = (u - 0.5) * half * 2.0
			var y: float = v - 0.5
			var shade: Color = other if _second(int(design[0]), x, y, u, v, half) else field
			if _emblem(int(design[2]), x, y):
				shade = emblem_color(shade)
			image.set_pixel(px, py, shade)
	_made[key] = ImageTexture.create_from_image(image)
	return _made[key]


## A design in words.
static func words(design: Array) -> String:
	return "%s, %s" % [PATTERNS[design[0]], EMBLEMS[design[2]].to_lower() if design[2] > 0 else "no emblem"]
