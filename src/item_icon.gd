extends RefCounted
## Small pictures of the things a player carries. There are no image files:
## each is a few flat shapes, coloured by what the thing is made of.

const Items := preload("res://src/items.gd")

## Stone and the four metals, by tier.
const METAL := [Color(0.6, 0.6, 0.58), Color(0.62, 0.62, 0.6), Color(0.86, 0.52, 0.3), Color(0.78, 0.81, 0.85), Color(0.36, 0.55, 0.93), Color(0.98, 0.9, 0.58)]
## The five woods, by tier.
const WOODS := [Color(0.6, 0.42, 0.25), Color(0.62, 0.44, 0.26), Color(0.47, 0.31, 0.19), Color(0.66, 0.31, 0.22), Color(0.42, 0.43, 0.46), Color(0.78, 0.73, 0.52)]
const HANDLE := Color(0.52, 0.37, 0.22)
const BONE := Color(0.9, 0.87, 0.78)
const HIDE := Color(0.56, 0.4, 0.27)
const LEATHER := Color(0.72, 0.53, 0.33)
const DARK := Color(0.1, 0.11, 0.11)


const SIGNATURE := {
	"Flintwake Sword": [Color("586079"), Color("ff994d")],
	"Tidecall Spear": [Color("46bbc1"), Color("d3fff5")],
	"Choir Sword": [Color("70bbdd"), Color("76efff")],
	"Cinder Spear": [Color("dc6537"), Color("ffbe52")],
	"Fang Spear": [Color("f9e4bf"), Color("70dafa")],
	"Aurorite Sword": [Color("41bf94"), Color("b8ffdf")],
}


## Which picture a thing gets, and its two colours.
static func look(item: String) -> Array:
	var info: Dictionary = Items.ITEMS.get(item, {})
	var tier: int = info.get("tier", 1)
	if info.has("essence"):
		var tone := Color(["fe91be", "71eaff", "ff683a", "43dbb4", "c0acff", "94cf60"][info.essence])
		return ["accessory" if info.has("slot") else "crystal", tone, Color("ffde96")]
	if item in ["Sun Ruby", "Tide Opal", "Star Filament"]:
		return ["crystal", Color("ff7751") if item == "Sun Ruby" else Color("4fb6df"), Color("fff0b4")]
	if info.has("slot") and info.slot != "armor":
		return [info.slot, METAL[tier], Color("ebba6e")]
	if item in Items.WOOD:
		return ["log", WOODS[tier], WOODS[tier]]
	if item == "Stone":
		return ["rock", METAL[1], METAL[1]]
	if item in Items.ORE:
		return ["rock", Color(0.45, 0.45, 0.44), METAL[tier]]
	if item in Items.BAR:
		return ["bar", METAL[tier], METAL[tier]]
	if info.has("tool"):
		if item in SIGNATURE:
			return [info["tool"], SIGNATURE[item][0], SIGNATURE[item][1]]
		return [info["tool"], METAL[tier], HANDLE]
	if info.has("armor"):
		if item == "Hide Armor":
			return ["armor", HIDE, HIDE.darkened(0.3)]
		if item == "Leather Armor":
			return ["armor", LEATHER, LEATHER.darkened(0.3)]
		return ["armor", METAL[tier], METAL[tier].darkened(0.35)]
	if info.has("block"):
		return ["shield", BONE.darkened(0.15), METAL[3]] if item == "Horn Shield" else ["shield", WOODS[1], METAL[3]]
	if info.has("insulation"):
		return ["coat", Color(0.72, 0.2, 0.16), Color(0.9, 0.84, 0.74)] if item == "Red Mantle" else ["coat", Color(0.5, 0.42, 0.34), Color(0.84, 0.8, 0.72)]
	if item == "Leather Pack":
		return ["pack", LEATHER, LEATHER.darkened(0.3)]
	if info.has("skinning"):
		return ["knife", BONE if item == "Tusk Knife" else METAL[1], HANDLE]
	if item.ends_with("Fish") or item.ends_with("Trout") or item.ends_with("Pike") or item.ends_with("Sturgeon") or item.ends_with("Deepfin"):
		var raw: Color = [Color.WHITE, Color(0.6, 0.7, 0.78), Color(0.55, 0.72, 0.6), Color(0.5, 0.62, 0.5), Color(0.6, 0.6, 0.7), Color(0.45, 0.6, 0.9)][tier]
		return ["fish", raw if info.has("cooks_to") else Color(0.8, 0.56, 0.28).lerp(raw, 0.2), DARK]
	if info.has("rod"):
		return ["rod", HANDLE, BONE if tier == 1 else METAL[tier]]
	match item:
		"Bow":
			return ["bow", HANDLE, BONE]
		"Arrow":
			return ["arrow", METAL[1], BONE]
		"Torch":
			return ["torch", Color(1.0, 0.55, 0.15), Color(1.0, 0.86, 0.4)]
		"Raft":
			return ["log", WOODS[1], WOODS[2]]
		"Old Compass":
			return ["coins", Color(0.72, 0.56, 0.22), Color(0.9, 0.2, 0.15)]
		"Quiet Charm":
			return ["seeds", Color(0.85, 0.82, 0.7), Color(0.4, 0.3, 0.2)]
		"Ember Stone":
			return ["rock", Color(0.8, 0.25, 0.05), Color(1.0, 0.7, 0.2)]
		"Lodestone":
			return ["rock", Color(0.16, 0.17, 0.24), Color(0.5, 0.55, 0.75)]
		"Star Shard":
			return ["crystal", Color(0.55, 0.8, 1.0), Color(1.0, 1.0, 1.0)]
		"Pearl":
			return ["seeds", Color(0.95, 0.93, 0.9), Color(1.0, 1.0, 1.0)]
		"Uncut Gem":
			return ["crystal", Color(0.2, 0.6, 0.35), Color(0.6, 0.95, 0.7)]
		"Battering Ram":
			return ["ram", WOODS[2], METAL[2]]
		"Berries":
			return ["berries", Color(0.8, 0.16, 0.3), Color(0.35, 0.62, 0.3)]
		"Mushrooms":
			return ["cap", Color(0.78, 0.6, 0.42), Color(0.9, 0.87, 0.8)]
		"Fireroot":
			return ["root", Color(0.95, 0.42, 0.08), Color(0.35, 0.5, 0.25)]
		"Moorflax":
			return ["flower", Color(0.5, 0.62, 0.95), Color(0.45, 0.6, 0.4)]
		"Frostbloom":
			return ["flower", Color(0.35, 0.75, 1.0), Color(0.55, 0.7, 0.75)]
		"Flint":
			return ["rock", Color(0.2, 0.2, 0.23), Color(0.4, 0.4, 0.45)]
		"Salt":
			return ["crystal", Color(0.93, 0.86, 0.84), Color(1.0, 0.97, 0.95)]
		"Coal":
			return ["rock", Color(0.09, 0.09, 0.1), Color(0.25, 0.25, 0.28)]
		"Emberglass":
			return ["crystal", Color(0.45, 0.07, 0.04), Color(1.0, 0.42, 0.12)]
		"Lumen Crystal":
			return ["crystal", Color(0.6, 0.42, 0.9), Color(1.0, 0.85, 1.0)]
		"Aurorite":
			return ["crystal", Color(0.2, 0.62, 0.45), Color(0.6, 1.0, 0.8)]
		"Starheart":
			return ["crystal", Color(0.95, 0.7, 0.3), Color(1.0, 0.96, 0.75)]
		"Starfuel":
			return ["jar", Color(1.0, 0.82, 0.4), Color(0.4, 0.42, 0.6)]
		"Cinderbloom":
			return ["flower", Color(1.0, 0.36, 0.08), Color(0.25, 0.12, 0.1)]
		"Glowcap":
			return ["cap", Color(0.9, 0.42, 1.0), Color(0.85, 0.82, 0.9)]
		"Rimeberry":
			return ["berries", Color(0.5, 0.88, 1.0), Color(0.6, 0.75, 0.78)]
		"Mushroom Soup":
			return ["bowl", WOODS[1], Color(0.78, 0.66, 0.5)]
		"Fireroot Stew":
			return ["bowl", WOODS[1], Color(0.92, 0.36, 0.1)]
		"Bloom Tea":
			return ["bowl", WOODS[1], Color(0.75, 0.95, 1.0)]
		"Salted Meat":
			return ["meat", Color(0.62, 0.3, 0.26), Color(0.95, 0.92, 0.9)]
		"Poultice":
			return ["jar", Color(0.5, 0.62, 0.95), WOODS[1]]
		"Raw Meat":
			return ["meat", Color(0.82, 0.3, 0.3), BONE]
		"Cooked Meat":
			return ["meat", Color(0.6, 0.36, 0.2), BONE]
		"Dried Fish":
			return ["fish", Color(0.5, 0.42, 0.34), BONE]
		"Dried Meat":
			return ["meat", Color(0.42, 0.22, 0.16), BONE]
		"Bramble Jam":
			return ["jar", Color("ef5287"), Color("ad7e50")]
		"Delver Chowder":
			return ["bowl", Color("507388"), Color("ffcf75")]
		"Moonlace Tea":
			return ["cup", Color("8068da"), Color("86f5ff")]
		"Stew":
			return ["bowl", WOODS[1], Color(0.84, 0.5, 0.22)]
		"Fish Broth":
			return ["bowl", WOODS[1], Color(0.62, 0.78, 0.82)]
		"Baked Squash":
			return ["squash", Color(0.74, 0.4, 0.14), Color(0.3, 0.22, 0.14)]
		"Hearty Roast":
			return ["roast", Color(0.56, 0.3, 0.16), Color(0.94, 0.56, 0.15)]
		"Bandage":
			return ["bandage", Color(0.92, 0.9, 0.84), Color(0.7, 0.68, 0.62)]
		"Salve":
			return ["jar", Color(0.5, 0.72, 0.5), WOODS[1]]
		"Waterskin":
			return ["skin", LEATHER, LEATHER]
		"Full Waterskin":
			return ["skin", LEATHER, Color(0.35, 0.65, 0.95)]
		"Seeds":
			return ["seeds", Color(0.86, 0.78, 0.55), Color(0.6, 0.5, 0.3)]
		"Squash":
			return ["squash", Color(0.93, 0.56, 0.16), Color(0.35, 0.55, 0.25)]
		"Fiber":
			return ["fiber", Color(0.5, 0.72, 0.36), Color(0.8, 0.74, 0.5)]
		"Hide":
			return ["hide", HIDE, HIDE]
		"Leather":
			return ["hide", LEATHER, LEATHER]
		"Red Pelt":
			return ["hide", Color(0.72, 0.24, 0.18), Color(0.72, 0.24, 0.18)]
		"Coins":
			return ["coins", Color(0.95, 0.78, 0.3), Color(0.7, 0.52, 0.16)]
		"Great Tusk":
			return ["tusk", BONE, BONE]
		"Great Horn":
			return ["tusk", Color(0.6, 0.58, 0.55), BONE]
		"Pale Fang":
			return ["tusk", Color(0.96, 0.96, 0.98), BONE]
	return ["dot", Color(0.6, 0.65, 0.63), DARK]


## Draw the picture of `item` on `c`, inside `r`.
static func draw(c: CanvasItem, item: String, r: Rect2) -> void:
	var l: Array = look(item)
	var a: Color = l[1]
	var b: Color = l[2]
	match l[0]:
		"helmet":
			_poly(c,r,[0.13,0.76,0.18,0.35,0.34,0.16,0.64,0.16,0.82,0.35,0.87,0.76,0.68,0.84,0.64,0.53,0.36,0.53,0.31,0.84],a)
			_line(c,r,0.18,0.45,0.82,0.45,0.08,b)
		"gloves":
			for i in 4:
				_line(c,r,0.31+i*0.13,0.54,0.28+i*0.14,0.13+absf(i-1.5)*0.06,0.115,a)
			_poly(c,r,[0.23,0.42,0.77,0.42,0.68,0.83,0.34,0.83,0.12,0.53],a)
			_line(c,r,0.31,0.77,0.7,0.77,0.1,b)
		"boots":
			_poly(c,r,[0.2,0.16,0.58,0.16,0.56,0.57,0.87,0.7,0.85,0.84,0.2,0.84],a)
			_line(c,r,0.17,0.22,0.61,0.22,0.1,b)
		"accessory":
			_line(c,r,0.14,0.12,0.5,0.6,0.055,b)
			_line(c,r,0.86,0.12,0.5,0.6,0.055,b)
			_dot(c,r,0.5,0.65,0.23,b)
			_dot(c,r,0.5,0.65,0.17,a)
		"discipline":
			item = Items.discipline(item)
			var gleam := Color("78ffe8")
			match item:
				"Dual Daggers":
					for x in [0.0, 0.25]:
						_line(c,r,0.1+x,0.82,0.33+x,0.53,0.08,b)
						_poly(c,r,[0.23+x,0.52,0.68+x,0.12,0.58+x,0.39,0.37+x,0.64],a)
						_dot(c,r,0.31+x,0.56,0.055,gleam)
				"Longbow":
					c.draw_arc(_at(r,0.26,0.5),r.size.x*0.41,-1.45,1.45,20,a,0.075*r.size.x,true)
					_line(c,r,0.31,0.1,0.31,0.9,0.035,b)
					_line(c,r,0.1,0.5,0.92,0.5,0.04,gleam)
					_poly(c,r,[0.75,0.39,0.95,0.5,0.75,0.61],gleam)
				_:
					_line(c,r,0.15,0.86,0.7,0.28,0.078,b)
					if item == "Warhammer":
						_poly(c,r,[0.32,0.24,0.52,0.06,0.94,0.48,0.74,0.66],a)
						_line(c,r,0.5,0.42,0.7,0.22,0.045,gleam)
					elif item == "Arcane Staff":
						_dot(c,r,0.69,0.31,0.22,a)
						_dot(c,r,0.69,0.31,0.15,gleam)
					elif item == "Greatsword":
						_poly(c,r,[0.23,0.55,0.72,0.1,0.93,0.07,0.86,0.29,0.44,0.74],a)
						_line(c,r,0.16,0.51,0.5,0.85,0.085,gleam)
					else:
						_poly(c,r,[0.42,0.45,0.88,0.08,0.78,0.4,0.53,0.54],a)
						if item == "Chainblade":
							for i in 4:
								_dot(c,r,0.25+i*0.08,0.75-i*0.08,0.056,gleam)
		"crystal":
			for side in [-1, 1, 0]:
				var x := 0.5 + 0.29 * float(side)
				var y := 0.085 if side == 0 else 0.34
				_poly(c, r, [0.42,0.86, x-0.14,y+0.17, x,y, x+0.14,y+0.17, 0.58,0.86], a)
				_poly(c, r, [0.52,0.8, x,y+0.22, x+0.14,y+0.17], a.darkened(0.38))
				_poly(c, r, [x-0.14,y+0.17, x,y, x+0.14,y+0.17, x,y+0.22], b)
				_line(c, r, x-0.12,y+0.18, 0.43,0.78, 0.032,b)
		"cap":
			for i in 2:
				var x := 0.37 + i * 0.31
				var y := 0.37 + i * 0.2
				_line(c,r,x,y,x-0.055,0.79,0.14,b)
				_dot(c,r,x,y,0.26-i*0.065,a)
				_line(c,r,x-0.2+i*0.05,y+0.12,x+0.2-i*0.05,y+0.12,0.08,a.darkened(0.45))
				_dot(c,r,x-0.07,y-0.085,0.055,b)
				_dot(c,r,x+0.08,y,0.033,b)
		"flower":
			_line(c,r,0.3,0.88,0.56,0.35,0.06,b)
			_poly(c,r,[0.36,0.78,0.57,0.56,0.86,0.54,0.63,0.73],b)
			for i in 6:
				var d := Vector2.from_angle(i * TAU / 6.0)
				var tip := Vector2(0.52,0.36) + d * 0.32
				var mid := tip - d * 0.16
				var edge := d.orthogonal() * 0.09
				_poly(c,r,[0.52,0.36,mid.x+edge.x,mid.y+edge.y,tip.x,tip.y,mid.x-edge.x,mid.y-edge.y],a.lightened(0.12 * (i%2)))
			_dot(c,r,0.52,0.36,0.085,Color("ffe799"))
		"root":
			_poly(c,r,[0.12,0.89,0.34,0.49,0.37,0.29,0.67,0.35,0.7,0.56],a)
			_poly(c,r,[0.44,0.46,0.42,0.1,0.55,0.16,0.57,0.32,0.81,0.12,0.84,0.29,0.63,0.46],b)
			_line(c,r,0.32,0.59,0.46,0.65,0.045,a.lightened(0.5))
		"cup":
			_dot(c,r,0.78,0.53,0.15,b)
			_dot(c,r,0.78,0.53,0.09,DARK)
			_poly(c,r,[0.13,0.36,0.77,0.36,0.65,0.82,0.27,0.82],a)
			_line(c,r,0.16,0.36,0.75,0.36,0.08,b)
			_dot(c,r,0.45,0.59,0.12,b)
			_dot(c,r,0.5,0.54,0.095,a)
			_line(c,r,0.38,0.22,0.44,0.1,0.04,b)
		"log":
			_poly(c, r, [0.12, 0.62, 0.7, 0.28, 0.86, 0.5, 0.28, 0.84], a)
			_poly(c, r, [0.12, 0.62, 0.7, 0.28, 0.74, 0.34, 0.16, 0.68], a.lightened(0.18))
			_dot(c, r, 0.78, 0.39, 0.125, a.lightened(0.4))
			_dot(c, r, 0.78, 0.39, 0.05, a.darkened(0.15))
		"rock":
			_poly(c, r, [0.2, 0.74, 0.12, 0.5, 0.32, 0.26, 0.6, 0.2, 0.86, 0.44, 0.82, 0.72, 0.5, 0.82], a)
			_poly(c, r, [0.32, 0.26, 0.6, 0.2, 0.86, 0.44, 0.54, 0.46], a.lightened(0.2))
			if b != a:
				for at in [Vector2(0.36, 0.56), Vector2(0.64, 0.6), Vector2(0.5, 0.36), Vector2(0.72, 0.4)]:
					_dot(c, r, at.x, at.y, 0.055, b)
		"bar":
			_poly(c, r, [0.28, 0.38, 0.72, 0.38, 0.88, 0.54, 0.12, 0.54], a.lightened(0.28))
			_poly(c, r, [0.12, 0.54, 0.88, 0.54, 0.8, 0.74, 0.2, 0.74], a.darkened(0.12))
		"axe":
			_line(c, r, 0.26, 0.88, 0.64, 0.2, 0.085, b)
			_poly(c, r, [0.48, 0.22, 0.72, 0.1, 0.92, 0.32, 0.8, 0.52, 0.62, 0.4], a)
			_poly(c, r, [0.72, 0.1, 0.92, 0.32, 0.8, 0.52, 0.8, 0.3], a.lightened(0.25))
		"pick":
			_line(c, r, 0.26, 0.88, 0.62, 0.22, 0.085, b)
			_poly(c, r, [0.22, 0.34, 0.5, 0.14, 0.82, 0.18, 0.96, 0.4, 0.74, 0.3, 0.54, 0.3, 0.32, 0.44], a)
		"spear":
			_line(c, r, 0.14, 0.9, 0.7, 0.28, 0.06, b)
			_poly(c, r, [0.6, 0.26, 0.92, 0.08, 0.76, 0.4], a)
		"sword":
			_poly(c, r, [0.36, 0.56, 0.8, 0.12, 0.9, 0.1, 0.88, 0.2, 0.44, 0.64], a)
			_line(c, r, 0.26, 0.5, 0.5, 0.76, 0.075, a.darkened(0.45))
			_line(c, r, 0.38, 0.63, 0.2, 0.82, 0.085, b)
		"knife":
			_poly(c, r, [0.4, 0.54, 0.84, 0.16, 0.84, 0.36, 0.52, 0.66], a)
			_line(c, r, 0.46, 0.6, 0.2, 0.84, 0.11, b)
		"bow":
			c.draw_arc(_at(r, 0.3, 0.5), 0.42 * r.size.x, -1.1, 1.1, 16, a, maxf(0.07 * r.size.x, 1.5), true)
			_line(c, r, 0.49, 0.126, 0.49, 0.874, 0.022, b)
		"arrow":
			_line(c, r, 0.2, 0.8, 0.78, 0.22, 0.045, HANDLE)
			_poly(c, r, [0.68, 0.18, 0.92, 0.08, 0.82, 0.32], a)
			_line(c, r, 0.2, 0.8, 0.18, 0.62, 0.04, b)
			_line(c, r, 0.2, 0.8, 0.38, 0.82, 0.04, b)
		"torch":
			_line(c, r, 0.38, 0.92, 0.54, 0.46, 0.1, HANDLE)
			_poly(c, r, [0.4, 0.46, 0.5, 0.08, 0.72, 0.28, 0.7, 0.48, 0.56, 0.56], a)
			_dot(c, r, 0.56, 0.4, 0.08, b)
		"rod":
			_line(c, r, 0.14, 0.88, 0.8, 0.12, 0.045, a)
			_line(c, r, 0.8, 0.12, 0.8, 0.62, 0.02, b)
			_dot(c, r, 0.8, 0.65, 0.035, b)
		"ram":
			_poly(c, r, [0.08, 0.5, 0.7, 0.34, 0.76, 0.56, 0.14, 0.72], a)
			_dot(c, r, 0.78, 0.45, 0.15, b)
		"armor", "coat":
			_poly(c, r, [0.22, 0.2, 0.4, 0.14, 0.5, 0.24, 0.6, 0.14, 0.78, 0.2, 0.88, 0.42, 0.72, 0.46, 0.72, 0.86, 0.28, 0.86, 0.28, 0.46, 0.12, 0.42], a)
			if l[0] == "armor":
				_line(c, r, 0.28, 0.66, 0.72, 0.66, 0.06, b)
				_poly(c, r, [0.4, 0.3, 0.6, 0.3, 0.56, 0.5, 0.44, 0.5], a.lightened(0.22))
			else:
				_line(c, r, 0.5, 0.26, 0.5, 0.86, 0.035, a.darkened(0.4))
				_line(c, r, 0.36, 0.17, 0.5, 0.27, 0.08, b)
				_line(c, r, 0.64, 0.17, 0.5, 0.27, 0.08, b)
		"shield":
			_poly(c, r, [0.2, 0.16, 0.8, 0.16, 0.82, 0.52, 0.5, 0.9, 0.18, 0.52], a)
			_poly(c, r, [0.5, 0.16, 0.8, 0.16, 0.82, 0.52, 0.5, 0.9], a.darkened(0.14))
			_dot(c, r, 0.5, 0.46, 0.1, b)
		"pack":
			c.draw_arc(_at(r, 0.5, 0.3), 0.15 * r.size.x, PI, TAU, 10, b, maxf(0.06 * r.size.x, 1.5), true)
			_poly(c, r, [0.24, 0.3, 0.76, 0.3, 0.82, 0.84, 0.18, 0.84], a)
			_poly(c, r, [0.22, 0.28, 0.78, 0.28, 0.72, 0.54, 0.28, 0.54], b)
			_dot(c, r, 0.5, 0.54, 0.045, BONE)
		"berries":
			_line(c, r, 0.5, 0.42, 0.62, 0.16, 0.04, b)
			_poly(c, r, [0.62, 0.16, 0.86, 0.14, 0.74, 0.32], b)
			for at in [Vector2(0.36, 0.62), Vector2(0.62, 0.64), Vector2(0.5, 0.44)]:
				_dot(c, r, at.x, at.y, 0.14, a)
				_dot(c, r, at.x - 0.04, at.y - 0.05, 0.04, a.lightened(0.45))
		"meat":
			_line(c, r, 0.6, 0.42, 0.84, 0.18, 0.07, b)
			_dot(c, r, 0.85, 0.17, 0.065, b)
			_dot(c, r, 0.42, 0.58, 0.26, a)
			_dot(c, r, 0.56, 0.46, 0.2, a)
			_dot(c, r, 0.38, 0.54, 0.09, a.lightened(0.25))
		"roast":
			_poly(c, r, [0.1, 0.62, 0.9, 0.62, 0.78, 0.8, 0.22, 0.8], WOODS[1])
			_dot(c, r, 0.4, 0.5, 0.2, a)
			_dot(c, r, 0.55, 0.46, 0.17, a)
			_dot(c, r, 0.36, 0.45, 0.06, a.lightened(0.25))
			_dot(c, r, 0.74, 0.54, 0.1, b)
		"fish":
			_poly(c, r, [0.1, 0.5, 0.28, 0.34, 0.54, 0.32, 0.72, 0.47, 0.92, 0.32, 0.92, 0.68, 0.72, 0.53, 0.54, 0.68, 0.28, 0.66], a)
			_poly(c, r, [0.1, 0.5, 0.28, 0.34, 0.54, 0.32, 0.72, 0.47, 0.4, 0.46], a.lightened(0.2))
			_dot(c, r, 0.27, 0.46, 0.035, b)
		"bowl":
			_poly(c, r, [0.14, 0.46, 0.86, 0.46, 0.72, 0.78, 0.28, 0.78], a)
			_line(c, r, 0.2, 0.46, 0.8, 0.46, 0.09, b)
		"bandage":
			_poly(c, r, [0.42, 0.74, 0.86, 0.74, 0.86, 0.6, 0.6, 0.6], a)
			_dot(c, r, 0.42, 0.5, 0.24, a)
			_dot(c, r, 0.42, 0.5, 0.09, b)
		"jar":
			_poly(c, r, [0.28, 0.42, 0.72, 0.42, 0.76, 0.82, 0.24, 0.82], a)
			_poly(c, r, [0.26, 0.28, 0.74, 0.28, 0.74, 0.42, 0.26, 0.42], b)
		"skin":
			_poly(c, r, [0.43, 0.14, 0.57, 0.14, 0.62, 0.4, 0.38, 0.4], a.darkened(0.3))
			_dot(c, r, 0.5, 0.6, 0.27, a)
			if b != a:
				_dot(c, r, 0.5, 0.64, 0.1, b)
				_poly(c, r, [0.43, 0.6, 0.5, 0.44, 0.57, 0.6], b)
		"fiber":
			for x in [[0.3, 0.2], [0.44, 0.42], [0.56, 0.64], [0.7, 0.84]]:
				_line(c, r, x[0], 0.86, x[1], 0.16 + absf(x[1] - 0.5) * 0.3, 0.05, a)
			_line(c, r, 0.26, 0.66, 0.74, 0.66, 0.06, b)
		"hide":
			_poly(c, r, [0.3, 0.14, 0.7, 0.14, 0.66, 0.3, 0.88, 0.26, 0.76, 0.5, 0.86, 0.8, 0.64, 0.72, 0.5, 0.86, 0.36, 0.72, 0.14, 0.8, 0.24, 0.5, 0.12, 0.26, 0.34, 0.3], a)
			_poly(c, r, [0.42, 0.3, 0.58, 0.3, 0.6, 0.62, 0.4, 0.62], a.lightened(0.14))
		"coins":
			for at in [Vector2(0.38, 0.64), Vector2(0.62, 0.58), Vector2(0.5, 0.4)]:
				_dot(c, r, at.x, at.y, 0.16, b)
				_dot(c, r, at.x, at.y, 0.12, a)
		"seeds":
			for at in [Vector2(0.34, 0.4), Vector2(0.6, 0.34), Vector2(0.44, 0.64), Vector2(0.68, 0.6), Vector2(0.26, 0.66)]:
				_poly(c, r, [at.x - 0.09, at.y, at.x, at.y - 0.07, at.x + 0.09, at.y, at.x, at.y + 0.07], a)
				_dot(c, r, at.x + 0.03, at.y, 0.02, b)
		"squash":
			_line(c, r, 0.5, 0.34, 0.56, 0.16, 0.07, b)
			for x in [0.3, 0.7, 0.5]:
				_dot(c, r, x, 0.58, 0.22, a.darkened(0.12) if x != 0.5 else a)
			_dot(c, r, 0.44, 0.5, 0.06, a.lightened(0.35))
		"tusk":
			_poly(c, r, [0.18, 0.8, 0.36, 0.88, 0.62, 0.68, 0.8, 0.38, 0.86, 0.1, 0.66, 0.36, 0.42, 0.6], a)
			_poly(c, r, [0.18, 0.8, 0.36, 0.88, 0.42, 0.74, 0.3, 0.68], a.darkened(0.25))
		_:
			_dot(c, r, 0.5, 0.5, 0.2, a)
	if item == "Bramble Jam":
		_poly(c,r,[0.2,0.29,0.38,0.17,0.64,0.17,0.81,0.29,0.67,0.37,0.51,0.3,0.31,0.39],Color("ffdf9d"))
		_dot(c,r,0.5,0.61,0.15,Color("fff1c5"))
		_dot(c,r,0.5,0.63,0.085,Color("a52e52"))
		_line(c,r,0.5,0.56,0.58,0.51,0.04,Color("47836a"))
	elif item == "Delver Chowder":
		for x in [0.32,0.54,0.68]:
			_dot(c,r,x,0.41,0.055,Color("efa166"))
			_line(c,r,x,0.28,x+0.045,0.18,0.03,Color("b8def0"))
		_line(c,r,0.26,0.65,0.74,0.65,0.04,b)
	if item in SIGNATURE:
		if l[0] == "sword":
			_line(c,r,0.4,0.6,0.81,0.19,0.032,b)
			_poly(c,r,[0.21,0.55,0.22,0.39,0.4,0.6,0.61,0.78,0.45,0.79],a)
			_dot(c,r,0.39,0.61,0.064,b)
			_dot(c,r,0.19,0.83,0.057,a)
		else:
			_poly(c,r,[0.6,0.37,0.54,0.17,0.48,0.44,0.83,0.52,0.66,0.4],a)
			_line(c,r,0.6,0.39,0.84,0.15,0.037,b)
			_line(c,r,0.42,0.49,0.51,0.58,0.05,b)


static func _at(r: Rect2, x: float, y: float) -> Vector2:
	return r.position + Vector2(x, y) * r.size


## A filled shape from pairs of numbers, each 0 to 1 across the picture.
static func _poly(c: CanvasItem, r: Rect2, flat: Array, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		points.append(_at(r, flat[i], flat[i + 1]))
	c.draw_colored_polygon(points, color)


static func _line(c: CanvasItem, r: Rect2, x1: float, y1: float, x2: float, y2: float, width: float, color: Color) -> void:
	c.draw_line(_at(r, x1, y1), _at(r, x2, y2), color, maxf(width * r.size.x, 1.0), true)


static func _dot(c: CanvasItem, r: Rect2, x: float, y: float, radius: float, color: Color) -> void:
	c.draw_circle(_at(r, x, y), radius * r.size.x, color)
