extends StaticBody3D
## Something a player has built: a house piece, a campfire, or a bed.
## House pieces snap to a 3 m grid so floors, walls, and roofs line up.

const Mat := preload("res://src/materials.gd")
const Sounds := preload("res://src/sounds.gd")
const Balance := preload("res://src/balance.gd")
const Realms := preload("res://src/realms.gd")

const GRID := 3.0
const WALL_HEIGHT := 2.8
## How far walls and posts reach below floor level, to cover sloping ground.
const SKIRT := 1.5
## The pieces that shut a place in. They are on a layer of their own as well,
## so that the server can ask whether a player stepped through one.
const ENCLOSING := ["flagstone", "plaster", "ridge", "floor", "wall", "doorway", "roof", "townhall", "outpost", "window", "stonewall", "stonedoorway", "door", "irondoor", "stairs", "rampart", "gate"]
## Everything that stands on the edge of a square, and so shares its place.
const WALLS := ["plaster", "wall", "doorway", "window", "stonewall", "stonedoorway"]
const DOORWAYS := ["doorway", "stonedoorway"]
## What hangs in a doorway.
const DOORS := ["door", "irondoor"]
## From one floor up to the next.
const STOREY := 3.0
## How many floors up a house may go above its first.
const MAX_STOREY := 1
## Pieces that weather slowly.
const LASTING := ["flagstone", "ridge", "stonewall", "stonedoorway", "irondoor"]
## What a wooden piece becomes when it is rebuilt where it stands.
const REBUILT := {"wall": "stonewall", "doorway": "stonedoorway", "door": "irondoor"}
## How far the foot of a flight of stairs runs on below its floor.
const FOOT := 1.6

## The works a civilization raises together, and the sites they begin as.
## A site is staked out by an officer and filled by members until it is done.
const WORKS := ["guildhall", "rampart", "gate", "forge"]
const SITES := ["rampartsite", "gatesite", "forgesite", "guildsite"]
## Works that stand in a line, so that a new one goes on the end of the last.
const LINED := ["rampart", "gate", "rampartsite", "gatesite"]
## What a civilization keeps up itself, and so does not weather.
const KEPT := ["guildhall", "townhall", "outpost", "rampart", "gate", "forge", "rampartsite", "gatesite", "forgesite", "guildsite"]
## How long, how high, and how thick each work is.
const WORK_SIZE := {"guildhall": Vector3(5.4, 4.0, 4.4), "rampart": Vector3(6.0, 4.2, 1.0), "gate": Vector3(6.0, 5.0, 1.2), "forge": Vector3(5.0, 3.6, 4.0)}
## How far a rampart reaches below its foot, to cover sloping ground.
const WORK_SKIRT := 2.0

## Siege engines stand on wheels, and are moved after they are built.
const ENGINES := ["ram", "catapult"]

const ORDER := ["floor", "wall", "window", "doorway", "door", "stairs", "roof", "stonewall", "stonedoorway", "irondoor", "campfire", "bed", "workbench", "furnace", "rack", "plot", "chest", "table", "sign", "townhall", "outpost", "rampartsite", "gatesite", "forgesite", "guildsite", "ram", "catapult", "skiff", "flagstone", "plaster", "ridge", "benchseat", "lantern", "kitchen", "workshop", "smithy", "cistern", "glasshouse", "warren", "lodge", "stall"]
const PIECES := {
	"guildsite": {"name":"Guild Hall Site","work":"guildhall","cost":{"Wood":6},"grid":false,"info":"Officers stake one on claimed land. Members contribute with E."},
	"guildhall": {"name":"Guild Hall","health":2600,"grid":false,"cost":{"Wood":80,"Stone":50,"Copper Bar":6},"info":"Shared civilization storage"},
	"flagstone": {"health": 620, "name": "Flagstone Foundation", "cost": {"Stone": 6}, "grid": true, "info": "Interlocks with timber floors on the same grid"},
	"plaster": {"health": 400, "name": "Reed Court Wall", "cost": {"Wood": 3, "Fiber": 3}, "grid": true, "info": "White plaster and red timber framing"},
	"ridge": {"health": 490, "name": "Moon Tile Roof", "cost": {"Stone": 4, "Wood": 2}, "grid": true, "info": "Indigo tiles and gilt ridge caps. R rotates"},
	"benchseat": {"name": "Cushioned Settle", "cost": {"Wood": 4, "Fiber": 3}, "grid": false, "info": "A padded seat for shared meals. Counts as a table"},
	"lantern": {"name": "Moon Lantern", "cost": {"Wood": 1, "Copper Bar": 1}, "grid": false, "info": "A standing lamp for halls and gardens"},
	"kitchen": {"name": "Hearth Kitchen", "cost": {"Stone": 8, "Wood": 6}, "grid": false, "info": "Meal station. E to batch cook meat and squash"},
	"workshop": {"name": "Joinery Workshop", "cost": {"Wood": 12, "Stone": 4}, "grid": false, "info": "Workbench and drying rack in one"},
	"smithy": {"name": "Village Smithy", "cost": {"Stone": 15, "Copper Bar": 2}, "grid": false, "info": "Furnace and workbench in one"},
	"cistern": {"name": "Irrigation Cistern", "cost": {"Stone": 8, "Wood": 3}, "grid": false, "info": "E to water all plots within 7 m with one filled waterskin"},
	"glasshouse": {"name": "Glasshouse", "cost": {"Wood": 10, "Stone": 4, "Copper Bar": 1}, "grid": false, "info": "Plots beneath the roof grow 50% faster"},
	"warren": {"name": "Hare Warren", "cost": {"Wood": 8, "Fiber": 5}, "grid": false, "info": "E to settle a breeding pair and raise litters"},
	"lodge": {"name": "Hearth Lodge", "cost": {"Wood": 16, "Stone": 8, "Fiber": 5}, "grid": false, "info": "E to invite a villager or open the settlement watch"},
	"stall": {"name": "Market Awning", "cost": {"Wood": 10, "Fiber": 6}, "grid": false, "info": "E to set prices, stock goods or buy from the owner"},
	"floor": {"health": 300, "name": "Floor", "cost": {"Wood": 4}, "grid": true, "info": "A level wooden floor on posts"},
	"wall": {"health": 400, "name": "Wall", "cost": {"Wood": 4}, "grid": true, "info": "Snaps to the nearest edge of a floor square"},
	"doorway": {"health": 350, "name": "Doorway", "cost": {"Wood": 3}, "grid": true, "info": "A wall with an opening to walk through"},
	"roof": {"health": 250, "name": "Roof", "cost": {"Wood": 3, "Fiber": 2}, "grid": true, "info": "Sits on top of the walls; R turns the ridge"},
	"window": {"level": 3, "health": 300, "name": "Window", "cost": {"Wood": 3}, "grid": true, "info": "A wall with an opening to see and shoot through"},
	"door": {"level": 3, "health": 300, "name": "Door", "cost": {"Wood": 4, "Fiber": 2}, "grid": true, "info": "Hangs in a doorway. E opens and shuts it; R locks it"},
	"stairs": {"level": 5, "health": 300, "name": "Stairs", "cost": {"Wood": 6}, "grid": true, "info": "Up to a second floor; R turns them. Aim high at a wall to lay the floor above"},
	"stonewall": {"level": 8, "health": 1200, "name": "Stone Wall", "cost": {"Stone": 8}, "grid": true, "info": "Three times as hard to break down as a wooden wall"},
	"stonedoorway": {"level": 8, "health": 1000, "name": "Stone Doorway", "cost": {"Stone": 6}, "grid": true, "info": "A stone wall with an opening for a door"},
	"irondoor": {"level": 12, "health": 1500, "name": "Iron Door", "cost": {"Iron Bar": 3, "Wood": 2}, "grid": true, "info": "Hangs in a doorway and locks like a wooden door; five times as hard to break"},
	"campfire": {"name": "Campfire", "cost": {"Wood": 5, "Stone": 3}, "grid": false, "info": "Cooks meat, lights the night, keeps predators away"},
	"bed": {"name": "Bed", "cost": {"Wood": 6, "Fiber": 4, "Hide": 2}, "grid": false, "info": "You wake up here instead of where you started"},
	"workbench": {"name": "Workbench", "cost": {"Wood": 8, "Stone": 2}, "grid": false, "info": "Stand close to craft metal tools"},
	"chest": {"health": 200, "name": "Chest", "cost": {"Wood": 10}, "grid": false, "info": "Keeps things safe when you die. On your civilization's land an officer can press R to keep one for officers"},
	"table": {"name": "Table", "cost": {"Wood": 8}, "grid": false, "info": "Food eaten beside it fills a quarter more, and a dish helps a quarter longer"},
	"sign": {"name": "Sign", "cost": {"Wood": 2}, "grid": false, "info": "A board on a post. Press E to write on it"},
	"rack": {"name": "Tanning Rack", "cost": {"Wood": 6, "Fiber": 4}, "grid": false, "info": "Stand close to tan hides into leather"},
	"plot": {"name": "Garden Plot", "cost": {"Wood": 4, "Fiber": 2}, "grid": false, "info": "Plant seeds from bushes; squash grows in two days if watered"},
	"furnace": {"name": "Furnace", "cost": {"Stone": 12, "Wood": 2}, "grid": false, "info": "Stand close to smelt ore into bars"},
	"townhall": {"health": 2500, "name": "Town Hall", "cost": {"Wood": 40, "Stone": 30}, "grid": false, "info": "Founds a civilization and claims the land around it"},
	"outpost": {"health": 800, "name": "Outpost", "cost": {"Wood": 20, "Stone": 10}, "grid": false, "info": "Claims more land beside your civilization's own"},
	"rampartsite": {"name": "Rampart", "work": "rampart", "cost": {"Wood": 4}, "grid": false, "info": "An officer stakes it out on your land; then its people bring 120 stone and 20 wood. Goes on the end of the last"},
	"gatesite": {"name": "Gate", "work": "gate", "cost": {"Wood": 4}, "grid": false, "info": "Staked out like a rampart, and needs 80 stone, 30 hardwood, and 8 iron bars. Opens for your people and allies"},
	"forgesite": {"name": "Great Forge", "work": "forge", "cost": {"Wood": 4}, "grid": false, "info": "Needs 150 stone, 20 hardwood, 20 copper and 20 iron bars. A furnace and workbench where your people smelt two bars without coal"},
	"rampart": {"health": 4000, "name": "Rampart", "cost": {"Stone": 120, "Wood": 20}, "grid": false, "info": "A wall of a civilization, too high to climb"},
	"gate": {"health": 3000, "name": "Gate", "cost": {"Stone": 80, "Hardwood": 30, "Iron Bar": 8}, "grid": false, "info": "Opens for its people and their allies"},
	"ram": {"level": 6, "health": 600, "name": "Battering Ram", "cost": {"Hardwood": 30, "Iron Bar": 6, "Fiber": 12}, "grid": false, "info": "On wheels. E takes its shafts and it rolls ahead of you; click to strike an enemy's building. 150 a blow. A civilization's"},
	"catapult": {"level": 6, "health": 450, "name": "Catapult", "cost": {"Hardwood": 40, "Iron Bar": 8, "Fiber": 20, "Hide": 4}, "grid": false, "info": "On wheels. Click to throw 6 stone 20 to 60 m, over walls: look higher to throw further. 120 to a building. A civilization's"},
	"skiff": {"level": 10, "health": 2000, "name": "Star Skiff", "cost": {"Ironwood": 30, "Cobalt Bar": 12, "Star Bar": 4, "Leather": 6, "Fiber": 20}, "grid": false, "info": "A ship that sails the dark between worlds. E boards it: it flies you, and your party beside it, to the moons, burning starfuel. The way home is free"},
	"forge": {"health": 2500, "name": "Great Forge", "cost": {"Stone": 150, "Hardwood": 20, "Copper Bar": 20, "Iron Bar": 20}, "grid": false, "info": "A furnace and a workbench in one"},
}

const HOMES := ["kitchen","workshop","smithy","cistern","glasshouse","warren","lodge","stall"]
var home := {}
var residents: Node3D
var ward: Label3D
var id := -1
var kind := ""
var owner_id := 0
## Server: the lasting key of the player who built this.
var owner_key := ""
## Server: what is in this chest, and the uses left on any worn tools in it.
var items := {}
var wear := {}
## How much more breaking this can take in a war.
var health := 150.0
## What is written on a sign, and the two faces it is written on.
var text := ""
var faces: Array = []
## The day this was built or last mended: weathering is reckoned from it.
var since := 0
## The stains shown on it when it is weathered.
var marks: Array = []
## Server: the civilization a town hall or outpost belongs to, or 0.
var civ := 0
## The flag of a town hall or outpost, in its civilization's colour.
var banner: StandardMaterial3D
var name_label: Label3D
## Set for the see-through placement preview, which is not solid.
var ghost: Material = null
var flame: Node3D
var light: OmniLight3D
## A campfire: whether it is burning. A storm puts out one in the open.
var lit := true
var smoke: CPUParticles3D
var sparks: CPUParticles3D
var crackle: AudioStreamPlayer3D
var flicker := 0.0
## A garden plot: whether something is planted, how far it has grown (0 to
## 1), and how many seconds of water are left in the soil. Clients know only
## whether it is wet: 1 or 0.
var planted := false
var growth := 0.0
var wet := 0.0
var soil: StandardMaterial3D
## A door: whether it stands open, and whether it is locked to strangers.
var open := false
var locked := false
var leaf: Node3D
var leaf_shape: CollisionShape3D
## A gate has two leaves.
var leaves: Array = []
## A site: what it still needs before it is done, and the stonework that
## rises as it is brought.
var needs := {}
var course: MeshInstance3D
var crop: Node3D
var crop_shown := -1
## A siege engine: who has its shafts (0 for nobody), where it is rolling
## to, and the part that swings when it is worked.
var holder := 0
var goal := Vector3.ZERO
var goal_yaw := 0.0
var arm: Node3D
## An outpost taken in a war: it does not count against how many its new
## owners may build.
var taken := false
## The iron band on a chest that is kept for officers.
var band: Node3D
## A star skiff: how many fittings it has (see realms.gd), what shows them,
## and, on the server, where it last stood on each world it has been to.
var fitted := 0
var keel: Node3D
var sail_mat: StandardMaterial3D
var side_sails: Node3D
var docks := {}


func max_health() -> float:
	return PIECES[kind].get("health", 150)


func setup(k: String, ghost_material: Material = null) -> void:
	kind = k
	health = max_health()
	ghost = ghost_material
	if ghost != null:
		collision_layer = 0
		collision_mask = 0
	elif kind in ENCLOSING:
		collision_layer = 5
	var wood: Material = _m(Mat.planks())
	var beam: Material = _m(Mat.timber(Color(0.36, 0.25, 0.17)))
	var wall_h: float = WALL_HEIGHT + SKIRT
	var wall_y: float = (WALL_HEIGHT - SKIRT) * 0.5

	# While a site is being placed it is shown as the work it will become,
	# so that a wall can be lined up before anything is staked.
	var built_as: String = PIECES[kind]["work"] if ghost != null and kind in SITES else kind
	if kind == "flagstone":
		wood = _m(Mat.masonry(Color("8c909f")))
	if kind == "plaster":
		wood = _m(Mat.make(Color("f4e1bc")))
		beam = _m(Mat.timber(Color("923e32")))
		for x in [-1.4,0.0,1.4]:
			_box(Vector3(0.14,wall_h,0.27),Vector3(x,wall_y,0),beam,false)
		_box(Vector3(GRID,0.14,0.28),Vector3(0,0.73,0),beam,false)
	match built_as:
		"flagstone", "floor":
			_box(Vector3(GRID, 0.25, GRID), Vector3(0.0, -0.125, 0.0), wood)
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					_box(Vector3(0.24, 3.0, 0.24), Vector3(x * 1.36, -1.6, z * 1.36), beam, false)
		"plaster", "wall":
			_box(Vector3(GRID, wall_h, 0.2), Vector3(0.0, wall_y, 0.0), wood)
			_box(Vector3(GRID + 0.1, 0.18, 0.3), Vector3(0.0, WALL_HEIGHT - 0.09, 0.0), beam, false)
		"doorway":
			for side in [-1.0, 1.0]:
				_box(Vector3(0.9, wall_h, 0.2), Vector3(side * 1.05, wall_y, 0.0), wood)
			_box(Vector3(1.2, 0.7, 0.2), Vector3(0.0, WALL_HEIGHT - 0.35, 0.0), wood)
			_box(Vector3(1.2, SKIRT, 0.2), Vector3(0.0, -SKIRT * 0.5, 0.0), wood)
			_box(Vector3(GRID + 0.1, 0.18, 0.3), Vector3(0.0, WALL_HEIGHT - 0.09, 0.0), beam, false)
		"window":
			# Solid below and above, with posts at the sides of the opening.
			_box(Vector3(GRID, 1.0 + SKIRT, 0.2), Vector3(0.0, (1.0 - SKIRT) * 0.5, 0.0), wood)
			_box(Vector3(GRID, WALL_HEIGHT - 2.1, 0.2), Vector3(0.0, (WALL_HEIGHT + 2.1) * 0.5, 0.0), wood)
			for side in [-1.0, 1.0]:
				_box(Vector3(0.9, 1.1, 0.2), Vector3(side * 1.05, 1.55, 0.0), wood)
			_box(Vector3(1.3, 0.08, 0.3), Vector3(0.0, 1.02, 0.0), beam, false)
			_box(Vector3(GRID + 0.1, 0.18, 0.3), Vector3(0.0, WALL_HEIGHT - 0.09, 0.0), beam, false)
		"stonewall":
			_box(Vector3(GRID, wall_h, 0.34), Vector3(0.0, wall_y, 0.0), _m(Mat.masonry()))
			_box(Vector3(GRID + 0.1, 0.2, 0.44), Vector3(0.0, WALL_HEIGHT - 0.1, 0.0), _m(Mat.masonry(Color(0.42, 0.41, 0.4))), false)
		"stonedoorway":
			var rock: Material = _m(Mat.masonry())
			for side in [-1.0, 1.0]:
				_box(Vector3(0.9, wall_h, 0.34), Vector3(side * 1.05, wall_y, 0.0), rock)
			_box(Vector3(1.2, 0.7, 0.34), Vector3(0.0, WALL_HEIGHT - 0.35, 0.0), rock)
			_box(Vector3(1.2, SKIRT, 0.34), Vector3(0.0, -SKIRT * 0.5, 0.0), rock)
			_box(Vector3(GRID + 0.1, 0.2, 0.44), Vector3(0.0, WALL_HEIGHT - 0.1, 0.0), _m(Mat.masonry(Color(0.42, 0.41, 0.4))), false)
		"door", "irondoor":
			# The leaf hangs from one side of the opening and swings about it.
			var iron: bool = kind == "irondoor"
			var skin: Material = _m(Mat.make(Color(0.4, 0.42, 0.46), 0.45) if iron else Mat.timber(Color(0.5, 0.34, 0.2)))
			leaf = Node3D.new()
			leaf.position = Vector3(-0.6, 0.0, 0.0)
			add_child(leaf)
			Mat.add_mesh(leaf, Mat.box(Vector3(1.16, 2.06, 0.1)), skin, Vector3(0.6, 1.05, 0.0))
			for y in [0.45, 1.65]:
				Mat.add_mesh(leaf, Mat.box(Vector3(1.18, 0.1, 0.13)), _m(Mat.make(Color(0.25, 0.25, 0.27), 0.5)) if iron else beam, Vector3(0.6, y, 0.0))
			Mat.add_mesh(leaf, Mat.box(Vector3(0.07, 0.07, 0.24)), _m(Mat.make(Color(0.75, 0.7, 0.5), 0.4)), Vector3(1.04, 1.05, 0.0))
			if ghost == null:
				leaf_shape = CollisionShape3D.new()
				var slab := BoxShape3D.new()
				slab.size = Vector3(1.16, 2.06, 0.14)
				leaf_shape.shape = slab
				add_child(leaf_shape)
				show_door()
		"stairs":
			# They rise towards -Z, from the floor to the floor above. The
			# steps are for looking at; what is walked on is a ramp, which
			# starts a little before the first step so that it is not too steep.
			for i in 10:
				_box(Vector3(2.6, (i + 1) * 0.3, 0.3), Vector3(0.0, (i + 1) * 0.15, 1.35 - i * 0.3), wood, false)
			# Steps below the floor, which show only where the ground falls away.
			for i in 4:
				_box(Vector3(2.6, 0.3, 0.3), Vector3(0.0, -0.15 - (i + 1) * 0.27, 1.65 + i * 0.3), wood, false)
			for side in [-1.0, 1.0]:
				_box(Vector3(0.12, 0.2, 4.3), Vector3(side * 1.36, 1.75, 0.0), beam, false).rotation.x = atan2(STOREY, 3.0)
			if ghost == null:
				var ramp := CollisionShape3D.new()
				var plank := BoxShape3D.new()
				# It runs on down past the floor, as walls do, to meet ground
				# that is lower than the house.
				var slope: float = atan2(STOREY, 3.4)
				plank.size = Vector3(2.6, 0.2, Vector2(3.4, STOREY).length() + FOOT)
				ramp.shape = plank
				ramp.rotation.x = slope
				ramp.position = Vector3(0.0, STOREY * 0.5 - 0.1, 0.2) + Vector3(0.0, -sin(slope), cos(slope)) * FOOT * 0.5
				add_child(ramp)
		"ridge", "roof":
			# The ridge runs along Z; the overhang is on the two sloping sides.
			var prism := PrismMesh.new()
			prism.size = Vector3(GRID + 0.5, 1.3, GRID)
			var at := Vector3(0.0, WALL_HEIGHT + 0.65, 0.0)
			Mat.add_mesh(self, prism, _m(Mat.slates(Color("405689"))) if kind == "ridge" else _m(Mat.thatch()), at)
			if kind == "ridge":
				_box(Vector3(0.17,0.14,GRID),at + Vector3.UP * 0.63,_m(Mat.make(Color("dc9d43"))),false)
				for side in [-1,1]:
					_box(Vector3(0.15,0.21,GRID),Vector3(side*1.69,WALL_HEIGHT,0),beam,false)
			if ghost == null:
				var shape := CollisionShape3D.new()
				shape.shape = prism.create_convex_shape()
				shape.position = at
				add_child(shape)
				# Keeps the rain out.
				var cover := GPUParticlesCollisionBox3D.new()
				cover.size = prism.size
				cover.position = at
				add_child(cover)
		"benchseat","lantern","kitchen","workshop","smithy","warren","glasshouse","cistern","lodge","stall":
			_furnish(wood, beam)
		"campfire":
			_build_campfire()
		"bed":
			_box(Vector3(1.0, 0.35, 2.0), Vector3(0.0, 0.175, 0.0), wood)
			_box(Vector3(0.9, 0.14, 1.9), Vector3(0.0, 0.42, 0.0), _m(Mat.make(Color(0.82, 0.76, 0.64), 0.95)), false)
			_box(Vector3(0.92, 0.06, 1.0), Vector3(0.0, 0.5, 0.4), _m(Mat.make(Color(0.5, 0.35, 0.24), 0.95)), false)
			Mat.add_mesh(self, Mat.sphere(), _m(Mat.make(Color(0.95, 0.93, 0.88), 0.9)), Vector3(0.0, 0.53, -0.7), Vector3(0.6, 0.16, 0.35))
		"chest":
			_box(Vector3(1.0, 0.55, 0.6), Vector3(0.0, 0.275, 0.0), wood)
			_box(Vector3(1.06, 0.16, 0.66), Vector3(0.0, 0.63, 0.0), beam)
			_box(Vector3(0.14, 0.2, 0.05), Vector3(0.0, 0.5, -0.32), _m(Mat.make(Color(0.6, 0.6, 0.62), 0.4)), false)
			if ghost == null:
				# Two iron bands and a padlock, seen only when it is kept for officers.
				band = Node3D.new()
				band.visible = false
				add_child(band)
				var iron: Material = Mat.make(Color(0.2, 0.2, 0.22), 0.45)
				for x in [-0.3, 0.3]:
					Mat.add_mesh(band, Mat.box(Vector3(0.12, 0.76, 0.72)), iron, Vector3(x, 0.37, 0.0))
				Mat.add_mesh(band, Mat.box(Vector3(0.24, 0.28, 0.1)), iron, Vector3(0.0, 0.46, -0.35))
		"table":
			_box(Vector3(1.8, 0.1, 1.0), Vector3(0.0, 0.8, 0.0), wood)
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					_box(Vector3(0.11, 0.75, 0.11), Vector3(x * 0.8, 0.375, z * 0.4), beam, false)
			# A bowl and a board left on it.
			_box(Vector3(0.26, 0.09, 0.26), Vector3(-0.4, 0.9, 0.1), _m(Mat.make(Color(0.5, 0.36, 0.22), 0.8)), false)
			_box(Vector3(0.45, 0.03, 0.3), Vector3(0.4, 0.865, -0.1), beam, false)
		"sign":
			_box(Vector3(0.1, 1.12, 0.1), Vector3(0.0, 0.56, 0.0), beam)
			_box(Vector3(1.1, 0.5, 0.06), Vector3(0.0, 1.35, 0.0), wood, false)
			if ghost == null:
				for side in [1.0, -1.0]:
					var face := Label3D.new()
					face.position = Vector3(0.0, 1.35, 0.045 * side)
					face.rotation.y = 0.0 if side > 0.0 else PI
					face.pixel_size = 0.004
					face.font_size = 30
					face.outline_size = 0
					face.modulate = Color(0.12, 0.09, 0.07)
					face.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					face.width = 250.0
					add_child(face)
					faces.append(face)
		"workbench":
			_box(Vector3(1.7, 0.12, 0.85), Vector3(0.0, 0.9, 0.0), wood)
			_box(Vector3(1.5, 0.08, 0.7), Vector3(0.0, 0.3, 0.0), wood)
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					_box(Vector3(0.12, 0.9, 0.12), Vector3(x * 0.76, 0.45, z * 0.34), beam)
			# A block to hammer on and a mallet left lying.
			_box(Vector3(0.4, 0.2, 0.3), Vector3(-0.45, 1.06, 0.0), _m(Mat.make(Color(0.36, 0.36, 0.39), 0.5)), false)
			_box(Vector3(0.5, 0.06, 0.06), Vector3(0.35, 0.99, 0.1), beam, false)
			_box(Vector3(0.14, 0.12, 0.2), Vector3(0.58, 1.0, 0.1), _m(Mat.make(Color(0.5, 0.5, 0.52), 0.8)), false)
		"rack":
			# A frame of poles with a hide laced into it, leaning back a little.
			for x in [-0.8, 0.8]:
				_box(Vector3(0.1, 1.9, 0.1), Vector3(x, 0.95, 0.0), beam)
			_box(Vector3(1.8, 0.09, 0.09), Vector3(0.0, 1.85, 0.0), beam, false)
			_box(Vector3(1.8, 0.09, 0.09), Vector3(0.0, 0.3, 0.0), beam, false)
			_box(Vector3(1.25, 1.2, 0.03), Vector3(0.0, 1.08, 0.0), _m(Mat.make(Color(0.62, 0.45, 0.3), 0.95)), false)
			for x in [-0.62, 0.62]:
				for y in [0.5, 1.66]:
					_box(Vector3(0.2, 0.025, 0.025), Vector3(x * 1.15, y, 0.0), _m(Mat.make(Color(0.75, 0.68, 0.52), 0.9)), false)
		"plot":
			# A bed of earth edged with logs. The earth reaches down, to sit
			# on sloping ground.
			if ghost == null:
				soil = StandardMaterial3D.new()
				soil.roughness = 1.0
			_box(Vector3(2.0, 0.7, 2.0), Vector3(0.0, -0.2, 0.0), _m(soil))
			for side in [-1.0, 1.0]:
				_box(Vector3(2.3, 0.24, 0.16), Vector3(0.0, 0.14, side * 1.07), beam, false)
				_box(Vector3(0.16, 0.24, 2.3), Vector3(side * 1.07, 0.14, 0.0), beam, false)
			if ghost == null:
				show_crop()
		"furnace":
			var stone: Material = _m(Mat.masonry(Color(0.44, 0.43, 0.42)))
			_box(Vector3(1.2, 1.3, 1.2), Vector3(0.0, 0.65, 0.0), stone)
			_box(Vector3(0.9, 0.25, 0.9), Vector3(0.0, 1.42, 0.0), stone)
			_box(Vector3(0.42, 0.7, 0.42), Vector3(0.0, 1.9, 0.0), stone)
			if ghost == null:
				_box(Vector3(0.5, 0.4, 0.06), Vector3(0.0, 0.5, -0.61), Mat.glowing(Color(1.0, 0.5, 0.12), 3.0), false)
				var glow := OmniLight3D.new()
				glow.position = Vector3(0.0, 0.5, -1.0)
				glow.light_color = Color(1.0, 0.55, 0.25)
				glow.light_energy = 1.2
				glow.omni_range = 5.0
				add_child(glow)
		"townhall":
			var stone: Material = _m(Mat.masonry())
			_box(Vector3(6.4, 0.5, 5.4), Vector3(0.0, 0.25, 0.0), stone)
			_box(Vector3(5.6, 3.2, 4.6), Vector3(0.0, 2.1, 0.0), wood)
			var gable := PrismMesh.new()
			gable.size = Vector3(6.4, 2.0, 5.2)
			Mat.add_mesh(self, gable, _m(Mat.thatch()), Vector3(0.0, 4.7, 0.0))
			_box(Vector3(1.3, 2.2, 0.1), Vector3(0.0, 1.6, -2.33), _m(Mat.make(Color(0.2, 0.14, 0.1), 0.8)), false)
			_box(Vector3(5.8, 0.2, 4.8), Vector3(0.0, 3.7, 0.0), beam, false)
			_flag(Vector3(3.7, 0.0, -2.3), 7.5)
			if ghost == null:
				name_label = Label3D.new()
				name_label.position.y = 8.6
				name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				name_label.pixel_size = 0.01
				name_label.font_size = 56
				name_label.outline_size = 14
				add_child(name_label)
		"rampartsite", "gatesite", "forgesite", "guildsite":
			_build_site(beam)
		"rampart":
			var size: Vector3 = WORK_SIZE[built_as]
			var rock: Material = _m(Mat.masonry())
			var dark: Material = _m(Mat.masonry(Color(0.42, 0.41, 0.4)))
			_box(Vector3(size.x, size.y + WORK_SKIRT, size.z), Vector3(0.0, (size.y - WORK_SKIRT) * 0.5, 0.0), rock)
			_box(Vector3(size.x + 0.06, 0.22, size.z + 0.16), Vector3(0.0, size.y - 0.11, 0.0), dark, false)
			# Teeth along the top, to stand behind.
			for x in [-2.4, 0.0, 2.4]:
				_box(Vector3(1.2, 0.75, size.z), Vector3(x, size.y + 0.37, 0.0), rock, false)
		"gate":
			var size: Vector3 = WORK_SIZE[built_as]
			var rock: Material = _m(Mat.masonry())
			var dark: Material = _m(Mat.masonry(Color(0.42, 0.41, 0.4)))
			# Two piers, a lintel over the way through, and a sill under it.
			for side in [-1.0, 1.0]:
				_box(Vector3(1.5, size.y + WORK_SKIRT, size.z), Vector3(side * 2.25, (size.y - WORK_SKIRT) * 0.5, 0.0), rock)
				_box(Vector3(1.66, 0.24, size.z + 0.16), Vector3(side * 2.25, size.y - 0.12, 0.0), dark, false)
				_box(Vector3(0.7, 0.7, size.z), Vector3(side * 2.25, size.y + 0.35, 0.0), rock, false)
			_box(Vector3(3.0, 1.2, 1.0), Vector3(0.0, 4.0, 0.0), rock)
			# Its people's banner, on the left pier.
			_flag(Vector3(-2.25, size.y + 0.7, 0.0), 1.7, Vector2(1.0, 0.64))
			_box(Vector3(3.0, WORK_SKIRT, 1.0), Vector3(0.0, -WORK_SKIRT * 0.5, 0.0), rock)
			var board: Material = _m(Mat.timber(Color(0.4, 0.28, 0.18)))
			var band: Material = _m(Mat.make(Color(0.25, 0.25, 0.27), 0.5))
			for side in [-1.0, 1.0]:
				var hung := Node3D.new()
				hung.position = Vector3(side * 1.5, 0.0, 0.0)
				add_child(hung)
				Mat.add_mesh(hung, Mat.box(Vector3(1.48, 3.36, 0.16)), board, Vector3(-side * 0.74, 1.7, 0.0))
				for y in [0.6, 1.7, 2.8]:
					Mat.add_mesh(hung, Mat.box(Vector3(1.5, 0.14, 0.2)), band, Vector3(-side * 0.74, y, 0.0))
				leaves.append(hung)
			if ghost == null:
				leaf_shape = CollisionShape3D.new()
				var slab := BoxShape3D.new()
				slab.size = Vector3(3.0, 3.4, 0.3)
				leaf_shape.shape = slab
				leaf_shape.position = Vector3(0.0, 1.7, 0.0)
				add_child(leaf_shape)
		"guildhall":
			var base := _m(Mat.masonry())
			var roof := _m(Mat.slates(Color("315377")))
			var trim := _m(Mat.make(Color("e0b756")))
			_box(Vector3(5.4,0.22+SKIRT,4.4),Vector3(0,0.11-SKIRT/2,0),base)
			_box(Vector3(4.96,2.75,0.21),Vector3(0,1.55,-2.0),wood)
			for side in [-1,1]:
				for z in [-1.96,1.85]:
					_box(Vector3(0.32,3.1,0.32),Vector3(side*2.42,1.62,z),beam)
					_box(Vector3(0.42,0.22,0.42),Vector3(side*2.42,2.81,z),trim,false)
				_box(Vector3(0.2,1.12,3.8),Vector3(side*2.43,0.66,0),base)
				_box(Vector3(3.17,0.22,4.95),Vector3(side*1.46,3.55,0),roof,false).rotation.z = -side*0.32
				_box(Vector3(1.27,0.73,0.84),Vector3(side*1.47,0.58,-1.21),beam)
				_box(Vector3(1.34,0.14,0.90),Vector3(side*1.47,0.94,-1.21),trim,false)
			_box(Vector3(0.24,0.22,5.1),Vector3(0,4.05,0),trim,false)
			_box(Vector3(2.55,0.93,0.88),Vector3(0,0.66,0.26),wood)
			_box(Vector3(2.72,0.1,0.98),Vector3(0,1.15,0.26),beam,false)
			_flag(Vector3(-2.44,3.16,1.9),2.2)
		"forge":
			var size: Vector3 = WORK_SIZE[built_as]
			var rock: Material = _m(Mat.masonry(Color(0.44, 0.43, 0.42)))
			var iron: Material = _m(Mat.make(Color(0.2, 0.2, 0.22), 0.45))
			_box(Vector3(size.x, 0.3 + SKIRT, size.z), Vector3(0.0, (0.3 - SKIRT) * 0.5, 0.0), rock)
			# Its people's banner, on a pole by the front corner.
			_flag(Vector3(-size.x * 0.5 - 0.25, 0.0, -size.z * 0.5 - 0.25), 4.8, Vector2(1.0, 0.64))
			# The hearth at the back, with its chimney going up through the roof.
			_box(Vector3(2.4, 1.5, 1.6), Vector3(0.0, 1.05, 1.1), rock)
			_box(Vector3(1.1, 4.2, 1.1), Vector3(0.0, 3.9, 1.3), rock)
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					_box(Vector3(0.26, size.y, 0.26), Vector3(x * 2.3, 0.3 + size.y * 0.5, z * 1.8), beam)
			var top := PrismMesh.new()
			top.size = Vector3(size.x + 0.8, 1.5, size.z + 0.6)
			Mat.add_mesh(self, top, _m(Mat.thatch()), Vector3(0.0, 0.3 + size.y + 0.75, 0.0))
			# An anvil on its block, a trough, and a bench of tools.
			_box(Vector3(0.5, 0.6, 0.5), Vector3(-1.2, 0.6, -0.6), beam)
			_box(Vector3(0.7, 0.2, 0.3), Vector3(-1.2, 1.0, -0.6), iron, false)
			_box(Vector3(0.9, 0.5, 0.5), Vector3(1.5, 0.55, 0.4), wood)
			_box(Vector3(1.5, 0.1, 0.7), Vector3(1.2, 1.2, -1.1), wood)
			for x in [0.55, 1.85]:
				_box(Vector3(0.1, 0.9, 0.6), Vector3(x, 0.75, -1.1), beam, false)
			if ghost == null:
				_box(Vector3(1.2, 0.7, 0.06), Vector3(0.0, 0.95, 0.28), Mat.glowing(Color(1.0, 0.5, 0.12), 3.0), false)
				var glow := OmniLight3D.new()
				glow.position = Vector3(0.0, 1.2, -0.5)
				glow.light_color = Color(1.0, 0.55, 0.25)
				glow.light_energy = 1.8
				glow.omni_range = 8.0
				add_child(glow)
		"skiff":
			_build_skiff(wood, beam)
		"ram":
			_build_cart(wood, beam, 0.75, 3.4)
			# A pennant at the back, so that it can be told whose it is from afar.
			_flag(Vector3(0.62, 0.7, 1.75), 2.5, Vector2(0.7, 0.45))
			var iron: Material = _m(Mat.make(Color(0.2, 0.2, 0.22), 0.45))
			var hide: Material = _m(Mat.make(Color(0.45, 0.33, 0.22), 0.95))
			# A frame at each end, a ridge between them, and hides over it.
			for z in [-1.4, 1.4]:
				for side in [-1.0, 1.0]:
					Mat.add_mesh(self, Mat.box(Vector3(0.14, 2.2, 0.14)), beam, Vector3(side * 0.42, 1.72, z), Vector3.ONE, Vector3(0.0, 0.0, side * 0.34))
			_box(Vector3(0.16, 0.16, 3.2), Vector3(0.0, 2.74, 0.0), beam, false)
			for side in [-1.0, 1.0]:
				Mat.add_mesh(self, Mat.box(Vector3(0.05, 1.3, 2.7)), hide, Vector3(side * 0.34, 2.2, 0.0), Vector3.ONE, Vector3(0.0, 0.0, side * 0.34))
			for z in [-0.9, 0.9]:
				_box(Vector3(0.04, 1.3, 0.04), Vector3(0.0, 2.05, z), hide, false)
			# The log hangs under the ridge, its iron head to the front.
			arm = Node3D.new()
			arm.position = Vector3(0.0, 1.38, 0.0)
			add_child(arm)
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.2
			trunk.bottom_radius = 0.23
			trunk.height = 4.4
			Mat.add_mesh(arm, trunk, _m(Mat.timber(Color(0.4, 0.29, 0.2))), Vector3(0.0, 0.0, -0.3), Vector3.ONE, Vector3(PI * 0.5, 0.0, 0.0))
			var head := CylinderMesh.new()
			head.top_radius = 0.28
			head.bottom_radius = 0.28
			head.height = 0.55
			Mat.add_mesh(arm, head, iron, Vector3(0.0, 0.0, -2.7), Vector3.ONE, Vector3(PI * 0.5, 0.0, 0.0))
		"catapult":
			_build_cart(wood, beam, 0.9, 3.6)
			_flag(Vector3(0.78, 0.7, 1.85), 2.5, Vector2(0.7, 0.45))
			var hide: Material = _m(Mat.make(Color(0.45, 0.33, 0.22), 0.95))
			# Two uprights braced from behind, and the bar the arm stops on.
			for side in [-1.0, 1.0]:
				_box(Vector3(0.18, 2.1, 0.18), Vector3(side * 0.75, 1.75, -0.7), beam, false)
				Mat.add_mesh(self, Mat.box(Vector3(0.12, 2.3, 0.12)), beam, Vector3(side * 0.75, 1.6, 0.1), Vector3.ONE, Vector3(-0.72, 0.0, 0.0))
			_box(Vector3(1.9, 0.22, 0.22), Vector3(0.0, 2.75, -0.7), beam, false)
			_box(Vector3(1.5, 0.3, 0.3), Vector3(0.0, 0.95, -0.5), hide, false)
			# The arm lies back with its cup at the end, and flies up to the bar.
			arm = Node3D.new()
			arm.position = Vector3(0.0, 0.95, -0.5)
			arm.rotation.x = -0.18
			add_child(arm)
			Mat.add_mesh(arm, Mat.box(Vector3(0.14, 0.14, 2.9)), beam, Vector3(0.0, 0.0, 1.45))
			Mat.add_mesh(arm, Mat.box(Vector3(0.55, 0.1, 0.55)), hide, Vector3(0.0, 0.1, 2.75))
			for x in [-0.27, 0.27]:
				Mat.add_mesh(arm, Mat.box(Vector3(0.05, 0.22, 0.55)), hide, Vector3(x, 0.2, 2.75))
		"outpost":
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					_box(Vector3(0.22, 3.2, 0.22), Vector3(x * 0.95, 1.6, z * 0.95), beam)
			_box(Vector3(2.4, 0.2, 2.4), Vector3(0.0, 3.2, 0.0), wood)
			for x in [-1.0, 1.0]:
				_box(Vector3(0.12, 0.8, 2.4), Vector3(x * 1.14, 3.7, 0.0), wood, false)
				_box(Vector3(2.4, 0.8, 0.12), Vector3(0.0, 3.7, x * 1.14), wood, false)
			_flag(Vector3(0.0, 3.3, 0.0), 3.4)


## What a siege engine stands on: a bed on four wheels, with a pair of
## shafts at the back to take hold of. The front is towards -Z.
func _build_cart(wood: Material, beam: Material, half: float, length: float) -> void:
	_box(Vector3(half * 2.0, 0.18, length), Vector3(0.0, 0.62, 0.0), wood, false)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.16, 0.2, length + 0.3), Vector3(side * (half - 0.08), 0.8, 0.0), beam, false)
		_box(Vector3(0.1, 0.1, 1.5), Vector3(side * 0.45, 0.95, length * 0.5 + 0.7), beam, false)
	_box(Vector3(1.0, 0.1, 0.1), Vector3(0.0, 0.95, length * 0.5 + 1.4), beam, false)
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.52
	wheel.bottom_radius = 0.52
	wheel.height = 0.14
	wheel.radial_segments = 14
	var hub := CylinderMesh.new()
	hub.top_radius = 0.12
	hub.bottom_radius = 0.12
	hub.height = 0.24
	var rim: Material = _m(Mat.timber(Color(0.3, 0.22, 0.16)))
	for side in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var at := Vector3(side * (half + 0.12), 0.52, z * length * 0.32)
			Mat.add_mesh(self, wheel, rim, at, Vector3.ONE, Vector3(0.0, 0.0, PI * 0.5))
			Mat.add_mesh(self, hub, beam, at, Vector3.ONE, Vector3(0.0, 0.0, PI * 0.5))
	if ghost == null:
		var shape := CollisionShape3D.new()
		var body := BoxShape3D.new()
		body.size = Vector3(half * 2.0 + 0.4, 1.8, length)
		shape.shape = body
		shape.position = Vector3(0.0, 0.9, 0.0)
		add_child(shape)


## Somebody takes a siege engine's shafts, or lets go. While it is held
## nobody bumps into it, and it can still be aimed at.
func set_held(peer: int) -> void:
	holder = peer
	collision_layer = 8 if peer != 0 else 1


## A siege engine rolls to a new place: at once, or eased there.
func roll_to(pos: Vector3, yaw: float, at_once: bool) -> void:
	goal = pos
	goal_yaw = yaw
	if at_once:
		position = pos
		rotation.y = yaw
	set_process(not at_once)


## A siege engine is worked: the ram swings, or the catapult's arm flies up.
func work() -> void:
	if arm == null:
		return
	var t := create_tween()
	if kind == "ram":
		t.tween_property(arm, "position:z", 0.7, 0.28)
		t.tween_property(arm, "position:z", -0.8, 0.1)
		t.tween_property(arm, "position:z", 0.0, 0.5)
	else:
		t.tween_property(arm, "rotation:x", -1.3, 0.14)
		t.tween_interval(0.6)
		t.tween_property(arm, "rotation:x", -0.18, 2.5)


## How far a point on the ground is from the edge of a piece: 0 inside it.
static func ground_distance(node, point: Vector3) -> float:
	var half := Vector2(0.8, 0.8)
	if WORK_SIZE.has(node.kind):
		half = Vector2(WORK_SIZE[node.kind].x, WORK_SIZE[node.kind].z) * 0.5
	elif node.kind in WALLS or node.kind in DOORS:
		half = Vector2(GRID * 0.5, 0.2)
	elif PIECES[node.kind]["grid"]:
		half = Vector2(GRID, GRID) * 0.5
	elif node.kind == "townhall":
		half = Vector2(3.0, 3.0)
	elif node.kind in ["outpost", "ram", "catapult"]:
		half = Vector2(1.2, 1.2)
	var local: Vector3 = (point - node.position).rotated(Vector3.UP, -node.rotation.y)
	return Vector2(maxf(absf(local.x) - half.x, 0.0), maxf(absf(local.z) - half.y, 0.0)).length()


## A work that is not done: its ground staked and roped, a footing laid,
## and stonework that rises as what it needs is brought.
func _build_site(beam: Material) -> void:
	var size: Vector3 = WORK_SIZE[PIECES[kind]["work"]]
	var rope: Material = _m(Mat.make(Color(0.78, 0.7, 0.5), 0.9))
	_box(Vector3(size.x, 0.3 + SKIRT, size.z), Vector3(0.0, (0.3 - SKIRT) * 0.5, 0.0), _m(Mat.masonry(Color(0.42, 0.41, 0.4))))
	var out := Vector3(size.x * 0.5 + 0.3, 0.0, size.z * 0.5 + 0.3)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_box(Vector3(0.12, 1.3 + SKIRT, 0.12), Vector3(x * out.x, (1.3 - SKIRT) * 0.5, z * out.z), beam, false)
		_box(Vector3(0.04, 0.04, out.z * 2.0), Vector3(x * out.x, 1.1, 0.0), rope, false)
		_box(Vector3(out.x * 2.0, 0.04, 0.04), Vector3(0.0, 1.1, x * out.z), rope, false)
	if ghost == null:
		course = Mat.add_mesh(self, Mat.box(Vector3(size.x * 0.97, 1.0, size.z * 0.9)), Mat.masonry(), Vector3.ZERO)
		show_work()


## How far along a site is, from 0 to 1.
func work_done() -> float:
	var whole := 0
	var left := 0
	var cost: Dictionary = PIECES[PIECES[kind]["work"]]["cost"]
	for item in cost:
		whole += int(cost[item])
		left += int(needs.get(item, 0))
	return 1.0 - left / float(maxi(whole, 1))


## Show a site's stonework as high as it has got.
func show_work() -> void:
	if course == null:
		return
	var high: float = work_done() * WORK_SIZE[PIECES[kind]["work"]].y * 0.9
	course.visible = high > 0.02
	course.scale.y = maxf(high, 0.02)
	course.position.y = 0.3 + high * 0.5


## What a site still needs, in words.
func needs_text() -> String:
	var parts := PackedStringArray()
	for item in needs:
		if int(needs[item]) > 0:
			parts.append("%d %s" % [needs[item], item.to_lower()])
	return ", ".join(parts)


## A pole with a flag in the civilization's colour.
func _flag(at: Vector3, height: float, size: Vector2 = Vector2(1.5, 0.95)) -> void:
	_box(Vector3(0.14, height, 0.14), at + Vector3(0.0, height * 0.5, 0.0), _m(Mat.timber(Color(0.36, 0.25, 0.17))), false)
	if ghost == null:
		banner = StandardMaterial3D.new()
		banner.albedo_color = Color(0.6, 0.6, 0.6)
		banner.roughness = 0.85
		banner.cull_mode = BaseMaterial3D.CULL_DISABLED
	# A sheet, so that a design on it reads the same from both sides.
	var cloth := QuadMesh.new()
	cloth.size = size
	Mat.add_mesh(self, cloth, banner if ghost == null else ghost, at + Vector3(size.x * 0.5 + 0.05, height - size.y * 0.5 - 0.12, 0.0))


## The flag's colour, or its design if it has one, and the name under it.
func set_banner(color: Color, title: String, design: Texture2D = null) -> void:
	if banner != null:
		banner.albedo_color = color if design == null else Color.WHITE
		banner.albedo_texture = design
	if name_label != null:
		name_label.text = title


## How a plot looks: 0 bare, 1 to 3 growing, 4 ripe.
func crop_stage() -> int:
	if not planted:
		return 0
	return 4 if growth >= 1.0 else 1 + mini(int(growth * 3.0), 2)


## Show the plot as it is now: dark earth when wet, and the crop at its size.
func show_crop() -> void:
	if soil == null:
		return
	soil.albedo_color = Color(0.19, 0.13, 0.09) if wet > 0.0 else Color(0.38, 0.27, 0.17)
	var stage: int = crop_stage()
	if stage == crop_shown:
		return
	crop_shown = stage
	if crop != null:
		crop.queue_free()
		crop = null
	if stage == 0:
		return
	crop = Node3D.new()
	add_child(crop)
	var leaf: Material = Mat.make(Color(0.27, 0.52, 0.2), 0.9)
	var dark: Material = Mat.make(Color(0.2, 0.42, 0.17), 0.9)
	var across: float = [0.0, 0.14, 0.3, 0.44, 0.5][stage]
	for x in [-0.5, 0.5]:
		for z in [-0.5, 0.5]:
			# A low mound of leaves, with broad flat ones spreading as it grows.
			Mat.add_mesh(crop, Mat.sphere(), leaf, Vector3(x, 0.15 + across * 0.25, z), Vector3(across, across * 0.6, across))
			if stage >= 2:
				for turn in 3:
					var a: float = turn * TAU / 3.0 + x + z * 2.0
					Mat.add_mesh(crop, Mat.sphere(), dark if turn == 1 else leaf, Vector3(x + cos(a) * across * 0.7, 0.17 + turn * 0.03, z + sin(a) * across * 0.7), Vector3(across * 0.9, 0.05, across * 0.6), Vector3(0.0, -a, 0.0))
			if stage == 4:
				Mat.add_mesh(crop, Mat.sphere(), Mat.make(Color(0.94, 0.56, 0.15), 0.6), Vector3(x * 1.5, 0.3, z * 0.55), Vector3(0.36, 0.28, 0.36))


## Swing the leaf of a door to where it now stands, and what stops a walker
## with it.
func show_text() -> void:
	for face in faces:
		face.text = text


func show_door() -> void:
	if kind == "chest":
		if band != null:
			band.visible = locked
		return
	if kind == "gate":
		for i in leaves.size():
			leaves[i].rotation.y = (1.45 if open else 0.0) * (1.0 if i == 0 else -1.0)
		if leaf_shape != null:
			leaf_shape.set_deferred("disabled", open)
		return
	if leaf == null:
		return
	var swing: float = 1.45 if open else 0.0
	leaf.rotation.y = swing
	if leaf_shape != null:
		leaf_shape.position = Vector3(-0.6, 1.05, 0.0) + Vector3(0.6, 0.0, 0.0).rotated(Vector3.UP, swing)
		leaf_shape.rotation.y = swing


## How weathered this is on a given day, from 0 to `WEATHER_MOST`. It is
## reckoned from the day the piece was built or last mended, so nothing has
## to be sent or saved as the days pass. Halls and outposts are kept up by
## their civilization and do not weather.
func weathered(today: int) -> float:
	if not PIECES[kind].has("health") or kind in KEPT:
		return 0.0
	var days: float = Balance.WEATHER_STONE_DAYS if kind in LASTING else Balance.WEATHER_WOOD_DAYS
	return clampf((today - since) / days, 0.0, 1.0) * Balance.WEATHER_MOST


## What it can take in a war, weathered as it is.
func sound(today: int) -> float:
	return max_health() * (1.0 - weathered(today))


## What mending it would take: its cost, by how weathered it is.
func mend_cost(today: int) -> Dictionary:
	var out := {}
	for item in PIECES[kind]["cost"]:
		out[item] = ceili(int(PIECES[kind]["cost"][item]) * weathered(today))
	return out


## Stains on a weathered house piece: a few at a quarter of the way, more
## at the worst.
func show_wear(today: int) -> void:
	var w: float = weathered(today) / Balance.WEATHER_MOST
	var stage: int = 0 if w < 0.3 else (1 if w < 0.7 else 2)
	if stage == 0 and marks.is_empty():
		return
	if marks.is_empty():
		_make_marks()
	for i in marks.size():
		marks[i].visible = i < stage * 5


func _make_marks() -> void:
	var stain := Mat.make(Color(0.29, 0.36, 0.2), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 7919 + 13
	var thick: float = 0.38 if kind in ["stonewall", "stonedoorway"] else 0.24
	for i in 10:
		var size := Vector3(rng.randf_range(0.15, 0.5), rng.randf_range(0.12, 0.4), thick - 0.02)
		var at := Vector3.ZERO
		var onto: Node3D = self
		if kind in DOORS:
			onto = leaf
			size.z = 0.12
			at = Vector3(rng.randf_range(0.3, 0.85), rng.randf_range(0.3, 1.8), 0.0)
		elif kind in DOORWAYS:
			at = Vector3(rng.randf_range(0.85, 1.15) * (1.0 if i % 2 == 0 else -1.0), rng.randf_range(0.3, 2.4), 0.0)
			size.x = minf(size.x, 0.5)
		elif kind == "window":
			at = Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(0.2, 0.7), 0.0)
			size.y = minf(size.y, 0.4)
		elif kind in WALLS:
			at = Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(0.3, 2.4), 0.0)
		elif kind in ["floor","flagstone"]:
			size = Vector3(size.x, 0.03, size.y)
			at = Vector3(rng.randf_range(-1.1, 1.1), 0.0, rng.randf_range(-1.1, 1.1))
		else:
			return
		var mark: MeshInstance3D = Mat.add_mesh(onto, Mat.box(size), stain, at)
		mark.visible = false
		marks.append(mark)


## The Building level a kind of piece needs.
static func level_for(kind: String) -> int:
	return int(PIECES[kind].get("level", 1))


## The place a kind of piece takes on the grid: pieces of one group cannot
## share a spot.
static func slot_group(kind: String) -> String:
	if kind == "ridge":
		return "r"
	if kind in WALLS:
		return "w"
	if kind in DOORS:
		return "d"
	return "t" if kind == "stairs" else kind.substr(0, 1)


func _ready() -> void:
	# Unoccupied buildings need no per-frame update.
	set_process(flame != null or residents != null)


## A star skiff: a long hull on four legs, a mast with a sail of light,
## swept wings with glowing edges, and a star caught in a cage at the
## stern that carries it. It points along -Z, as everything built faces.
func _build_skiff(wood: Material, beam: Material) -> void:
	var dark: Material = _m(Mat.timber(Color(0.3, 0.22, 0.17)))
	var brass: Material = _m(Mat.make(Color(0.78, 0.62, 0.3), 0.35))
	var light: Color = Color(0.75, 0.88, 1.0)
	for x in [-1.0, 1.0]:
		for z in [-2.1, 2.1]:
			Mat.add_mesh(self, Mat.box(Vector3(0.14, 1.5, 0.14)), beam, Vector3(x * 0.9, 0.6, z), Vector3.ONE, Vector3(z * -0.06, 0.0, x * -0.22))
			_box(Vector3(0.5, 0.08, 0.5), Vector3(x * 1.05, 0.04, z), brass, false)
	# The hull: a body of dark planks, flared sides, a pointed prow and a
	# raised stern.
	_box(Vector3(1.8, 0.9, 5.8), Vector3(0.0, 1.75, 0.2), dark)
	# Narrower below, so that it tapers to the keel as a boat does.
	_box(Vector3(1.1, 0.4, 5.2), Vector3(0.0, 1.15, 0.1), dark, false)
	_box(Vector3(0.45, 0.3, 5.6), Vector3(0.0, 0.92, -0.1), wood, false)
	for x in [-1.0, 1.0]:
		Mat.add_mesh(self, Mat.box(Vector3(0.14, 1.1, 6.0)), wood, Vector3(x * 1.0, 1.95, 0.2), Vector3.ONE, Vector3(0.0, 0.0, x * 0.32))
		_box(Vector3(0.1, 0.1, 5.6), Vector3(x * 1.2, 2.5, 0.25), brass, false)
	var prow := PrismMesh.new()
	prow.size = Vector3(1.8, 1.9, 0.9)
	Mat.add_mesh(self, prow, dark, Vector3(0.0, 1.75, -3.55), Vector3.ONE, Vector3(-PI * 0.5, 0.0, 0.0))
	_box(Vector3(0.12, 0.12, 1.6), Vector3(0.0, 2.25, -3.9), brass, false).rotation.x = 0.35
	_box(Vector3(2.0, 0.12, 5.4), Vector3(0.0, 2.26, 0.3), wood)
	# A low cabin at the stern under a pitched roof, with a lit window.
	_box(Vector3(1.6, 0.8, 1.3), Vector3(0.0, 2.7, 2.3), dark)
	var cabin_roof := PrismMesh.new()
	cabin_roof.size = Vector3(1.9, 0.5, 1.5)
	Mat.add_mesh(self, cabin_roof, _m(Mat.thatch()), Vector3(0.0, 3.35, 2.3))
	_box(Vector3(0.5, 0.3, 0.04), Vector3(0.0, 2.8, 1.63), _m(Mat.glowing(Color(1.0, 0.8, 0.45), 1.6)), false)
	# Mast and sail.
	_box(Vector3(0.18, 4.6, 0.18), Vector3(0.0, 4.5, -0.6), beam, false)
	_box(Vector3(0.1, 0.1, 2.6), Vector3(0.0, 6.4, -0.2), beam, false)
	# A sail of light: thin and clear, with the stars seen through it.
	sail_mat = StandardMaterial3D.new()
	sail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sail_mat.albedo_color = Color(light.r * 0.5, light.g * 0.55, light.b * 0.7, 0.6)
	sail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_box(Vector3(0.04, 3.4, 2.3), Vector3(0.0, 4.6, -0.2), _m(sail_mat), false)
	for y in [2.95, 6.25]:
		_box(Vector3(0.06, 0.06, 2.4), Vector3(0.0, y, -0.2), _m(Mat.glowing(light, 1.8)), false)
	# Wings, swept back, with their edges alight.
	for x in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(x * 1.2, 2.0, 0.9)
		wing.rotation = Vector3(0.0, x * 0.35, x * 0.22)
		add_child(wing)
		Mat.add_mesh(wing, Mat.box(Vector3(2.6, 0.07, 1.6)), wood, Vector3(x * 1.3, 0.0, 0.0))
		Mat.add_mesh(wing, Mat.box(Vector3(2.7, 0.1, 0.08)), _m(Mat.glowing(light, 2.2)), Vector3(x * 1.3, 0.0, -0.82))
		Mat.add_mesh(wing, Mat.box(Vector3(0.08, 0.1, 1.6)), _m(Mat.glowing(light, 2.2)), Vector3(x * 2.62, 0.0, 0.0))
	# The caught star, in its cage of brass.
	Mat.add_mesh(self, Mat.sphere(), _m(Mat.glowing(Color(1.0, 0.92, 0.7), 4.0)), Vector3(0.0, 2.1, 3.45), Vector3.ONE * 0.75)
	for a in 4:
		Mat.add_mesh(self, Mat.box(Vector3(0.05, 1.0, 0.05)), brass, Vector3(cos(a * PI * 0.5) * 0.45, 2.1, 3.45 + sin(a * PI * 0.5) * 0.45))
	# Fittings, shown once they are on: a keel of emberglass below, and
	# two more sails of light.
	keel = Node3D.new()
	add_child(keel)
	Mat.add_mesh(keel, Mat.box(Vector3(0.28, 0.32, 5.6)), _m(Mat.glowing(Realms.GLOW[1], 2.6)), Vector3(0.0, 1.2, 0.0))
	side_sails = Node3D.new()
	add_child(side_sails)
	for x in [-1.0, 1.0]:
		Mat.add_mesh(side_sails, Mat.box(Vector3(0.04, 2.2, 1.6)), _m(Mat.glowing(Realms.GLOW[2], 1.6)), Vector3(x * 0.9, 4.0, 1.3), Vector3.ONE, Vector3(0.0, 0.0, x * 0.5))
	if ghost == null:
		var glow := OmniLight3D.new()
		glow.position = Vector3(0.0, 2.4, 3.9)
		glow.light_color = Color(1.0, 0.88, 0.65)
		glow.light_energy = 2.2
		glow.omni_range = 11.0
		add_child(glow)
	show_fitted()


## Show what is fitted to a star skiff.
func show_fitted() -> void:
	if keel == null:
		return
	keel.visible = fitted >= 1 and ghost == null
	side_sails.visible = fitted >= 2 and ghost == null
	if sail_mat != null and ghost == null:
		var hue: Color = Color(0.37, 0.48, 0.7) if fitted < 2 else Realms.GLOW[2] * 0.6
		sail_mat.albedo_color = Color(hue.r, hue.g, hue.b, 0.6)


func structure_kind() -> String:
	return kind


## " of Northwatch" for something that belongs to a civilization this game
## has been told of, or "".
func whose() -> String:
	var world = get_parent()
	if civ == 0 or world == null or not world.has_method("civ_entry"):
		return ""
	var title: String = world.civ_entry(civ).get("name", "")
	return " of %s" % title if title != "" else ""


func prompt_text() -> String:
	if ward != null:
		return "[E] Repel the shade with 1 Wood"
	if kind in HOMES:
		return "[E] " + PIECES[kind].name + "\n" + PIECES[kind].info
	match kind:
		"campfire":
			return "[E] Cook meat" if lit else "[E] Relight the fire (1 wood)"
		"bed":
			return "[E] Wake up here from now on"
		"chest":
			return "[E] Open chest (kept for officers)   [R] Open it to all members" if locked else "[E] Open chest"
		"table":
			return "Table: food eaten here fills a quarter more"
		"sign":
			return "[E] Write on the sign"
		"workbench":
			return "Workbench: stand here and press Tab to craft metal tools"
		"furnace":
			return "Furnace: stand here and press Tab to smelt ore"
		"rack":
			return "Tanning rack: stand here and press Tab to tan hides"
		"townhall":
			return "[E] Civilization"
		"rampartsite", "gatesite", "forgesite", "guildsite":
			return "%s%s, %d%% raised: it needs %s\n[E] Add what you carry of that" % [PIECES[kind]["name"], whose(), floori(work_done() * 100.0), needs_text()]
		"gate":
			return "Gate%s\n%s" % [whose(), "[E] Shut the gate" if open else "[E] Open the gate"]
		"rampart":
			return "Rampart%s" % whose()
		"guildhall":
			return "[E] Shared guild stores" + whose()
		"forge":
			return "Great forge%s: stand here and press Tab to smelt ore and to craft metal tools" % whose()
		"ram", "catapult":
			return "%s%s\n%s" % [PIECES[kind]["name"], whose(), "Somebody has its shafts" if holder != 0 else "[E] Take its shafts and wheel it"]
		"skiff":
			var parts: Array = []
			for i in fitted:
				parts.append(Realms.FITTINGS[i]["name"].to_lower())
			return "Star skiff%s\n[E] Board it and choose where to fly" % (" with %s" % " and ".join(parts) if not parts.is_empty() else "")
		"door", "irondoor":
			return "%s   [R] %s" % ["[E] Shut the door" if open else ("[E] Open the door (locked)" if locked else "[E] Open the door"), "Unlock" if locked else "Lock"]
		"plot":
			if not planted:
				return "[E] Plant seeds"
			if growth >= 1.0:
				return "[E] Harvest the squash"
			return "Growing, watered" if wet > 0.0 else "[E] Water it  (growing slowly: the soil is dry)"
	return ""


## A campfire burns, or is put out.
func set_lit(on: bool) -> void:
	lit = on
	if flame == null:
		return
	flame.visible = on
	light.visible = on
	smoke.emitting = on
	sparks.emitting = on
	crackle.stream_paused = not on
	set_process(on)


func _process(delta: float) -> void:
	if residents != null:
		var camera := get_viewport().get_camera_3d()
		if camera == null or camera.global_position.distance_squared_to(global_position) > 18*18:
			return
		flicker += delta
		if kind == "lodge":
			var host = residents.get_child(0)
			if host.compact_id != 0:
				host.detail()
			host.walk(0.0,delta)
			var to := to_local(camera.global_position)
			var turn := clampf(atan2(to.x,to.z),-0.65,0.65) if to.z > 0 else 0.0
			host.rotation.y = lerp_angle(host.rotation.y, PI + turn, 1.0-exp(-delta*4))
		elif kind == "warren":
			for bunny in residents.get_children():
				var phase := flicker * 2.4 + bunny.get_index() * 1.7
				bunny.position.y = 0.33 + 0.055 * pow(maxf(0,sin(phase)),8)
				bunny.rotation.y = 0.54 * sin(phase*0.36)
		return
	if kind in ENGINES:
		position = position.lerp(goal, minf(12.0 * delta, 1.0))
		rotation.y = lerp_angle(rotation.y, goal_yaw, minf(12.0 * delta, 1.0))
		if position.distance_to(goal) < 0.01 and absf(angle_difference(rotation.y, goal_yaw)) < 0.01:
			set_process(false)
		return
	flicker += delta
	var f: float = 0.5 + 0.5 * sin(flicker * 13.0) * sin(flicker * 7.3)
	flame.scale = Vector3(1.0, 0.85 + f * 0.3, 1.0)
	light.light_energy = 2.2 + f * 0.9


func _m(material: Material) -> Material:
	return ghost if ghost != null else material


func _box(size: Vector3, pos: Vector3, material: Material, solid: bool = true) -> MeshInstance3D:
	var made: MeshInstance3D = Mat.add_mesh(self, Mat.box(size), material, pos)
	if solid and ghost == null:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position = pos
		add_child(shape)
	return made


func _build_campfire() -> void:
	var stone: Material = _m(Mat.shader("res://shaders/rock.gdshader"))
	var log_mat: Material = _m(Mat.bark())
	for i in 7:
		var a: float = i * TAU / 7.0
		Mat.add_mesh(self, Mat.rock(i), stone, Vector3(cos(a) * 0.55, 0.08, sin(a) * 0.55), Vector3.ONE * 0.22)
	for i in 3:
		Mat.add_mesh(self, Mat.limb(), log_mat, Vector3(0.0, 0.2, 0.0), Vector3(0.13, 0.85, 0.13), Vector3(1.2, i * TAU / 3.0, 0.0))
	if ghost != null:
		return

	flame = Node3D.new()
	flame.position.y = 0.2
	add_child(flame)
	Mat.add_mesh(flame, Mat.sphere(), Mat.glowing(Color(1.0, 0.45, 0.1), 2.5), Vector3(0.0, 0.22, 0.0), Vector3(0.34, 0.55, 0.34))
	Mat.add_mesh(flame, Mat.sphere(), Mat.glowing(Color(1.0, 0.85, 0.35), 3.5), Vector3(0.0, 0.18, 0.0), Vector3(0.18, 0.36, 0.18))

	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	quad.material = Mat.shader("res://shaders/smoke.gdshader")
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(0.3, 0.3, 0.3, 0.0), Color(0.42, 0.42, 0.42, 0.3), Color(0.6, 0.6, 0.6, 0.0)])
	smoke = CPUParticles3D.new()
	smoke.mesh = quad
	smoke.amount = 14
	smoke.lifetime = 3.6
	smoke.position.y = 0.8
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.initial_velocity_min = 0.7
	smoke.initial_velocity_max = 1.1
	smoke.gravity = Vector3(0.25, 0.1, 0.0)
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.5
	smoke.color_ramp = fade
	add_child(smoke)
	sparks = CPUParticles3D.new()
	sparks.mesh = Mat.sphere()
	sparks.material_override = Mat.glowing(Color("ff9539"), 2.6)
	sparks.amount = 9
	sparks.lifetime = 1.75
	sparks.direction = Vector3.UP
	sparks.spread = 23.0
	sparks.initial_velocity_min = 0.55
	sparks.initial_velocity_max = 1.2
	sparks.gravity = Vector3(0.19,0.12,0)
	sparks.scale_amount_min = 0.012
	sparks.scale_amount_max = 0.031
	sparks.visibility_range_end = 30.0
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.add_child(sparks)

	crackle = Sounds.loop_at(self, "fire", -5.0, 28.0)
	crackle.position.y = 0.4

	light = OmniLight3D.new()
	light.position.y = 0.9
	light.light_color = Color(1.0, 0.62, 0.3)
	light.omni_range = 12.0
	add_child(light)

	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = 0.4
	shape.shape = cyl
	shape.position.y = 0.2
	add_child(shape)


func _furnish(wood: Material, beam: Material) -> void:
	var tile := _m(Mat.slates(Color("38567b")))
	var stone := _m(Mat.masonry())
	var silk := _m(Mat.make(Color("b64246")))
	var gold := _m(Mat.make(Color("e7b956")))
	var light_mat := _m(Mat.glowing(Color("ffbd62"),1.6))
	match kind:
		"benchseat":
			_box(Vector3(1.75,0.38,0.65),Vector3(0,0.19,0),beam)
			_box(Vector3(1.76,0.15,0.66),Vector3(0,0.45,0),silk)
			_box(Vector3(1.75,0.7,0.12),Vector3(0,0.7,-0.31),wood)
			for x in [-0.8,0.8]:
				_box(Vector3(0.13,0.26,0.66), Vector3(x,0.6,0),gold,false)
		"lantern":
			_box(Vector3(0.36,0.22,0.36),Vector3(0,0.11,0),stone)
			_box(Vector3(0.1,1.5,0.1),Vector3(0,0.85,0),beam)
			_box(Vector3(0.35,0.51,0.35),Vector3(0,1.78,0),light_mat)
			for y in [1.51,2.05]:
				_box(Vector3(0.49,0.09,0.49),Vector3(0,y,0),tile,false)
			if ghost == null:
				var glow := OmniLight3D.new()
				glow.position.y = 1.78
				glow.omni_range = 4.0
				glow.light_color = Color("ffc277")
				glow.distance_fade_enabled = true
				add_child(glow)
		"glasshouse":
			var glass := _m(Mat.make(Color("82cbd1")))
			if ghost == null:
				glass = glass.duplicate()
				glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				glass.albedo_color.a = 0.27
			for s in [-1,1]:
				for z in [-2.3,0,2.3]:
					_box(Vector3(0.14,2.5,0.14),Vector3(s*2.3,1.25,z),beam)
					_box(Vector3(2.5,0.13,0.12),Vector3(1.15*s,2.92,z),beam,false).rotation.z = -s*0.36
				_box(Vector3(2.49,0.07,4.72),Vector3(s*1.15,2.92,0),glass,false).rotation.z = -s*0.36
				_box(Vector3(0.09,2.45,4.6),Vector3(s*2.3,1.23,0),glass,false)
				_box(Vector3(0.18,0.34,4.72),Vector3(s*2.3,0.17,0),stone)
			_box(Vector3(0.16,0.15,4.8),Vector3(0,3.35,0),gold,false)
		"warren","cistern":
			var pond := kind == "cistern"
			_box(Vector3(1.8,0.32,1.55),Vector3(0,0.16,0),stone if pond else wood)
			for s in [-1,1]:
				_box(Vector3(0.12,0.64,1.66),Vector3(s*0.86,0.39,0),stone if pond else beam)
				_box(Vector3(1.72,0.45,0.12),Vector3(0,0.31,s*0.77),stone if pond else beam)
			if pond:
				_box(Vector3(1.6,0.13,1.42),Vector3(0,0.41,0),_m(Mat.make(Color("419db0"))),false)
				_box(Vector3(0.13,0.92,0.16),Vector3(0,0.77,-0.66),gold,false)
				_box(Vector3(0.14,0.12,0.57),Vector3(0,1.2,-0.46),gold,false)
			else:
				for s in [-1,1]:
					_box(Vector3(0.095,0.62,0.11),Vector3(s*0.85,0.79,-0.64),beam,false)
				_box(Vector3(1.89,0.12,0.54),Vector3(0,1.09,-0.65),_m(Mat.thatch()),false)
		_:
			var masonry := kind in ["kitchen","smithy"]
			var roof_height := 2.77 if kind == "lodge" else 2.34
			_box(Vector3(2.1,0.84,0.97),Vector3(0,0.42,0),stone if masonry else wood)
			_box(Vector3(2.22,0.13,1.08),Vector3(0,0.87,0),beam)
			for s in [-1,1]:
				_box(Vector3(0.13,roof_height,0.14),Vector3(s,roof_height/2,-0.4),beam)
				_box(Vector3(0.15,0.29,0.16),Vector3(s,1.93,-0.38),light_mat,false)
			for stripe in 7:
				var cover := tile
				if kind == "stall":
					cover = silk if stripe%2 else gold
				var x := (stripe-3)*0.36
				if kind == "lodge":
					cover = _m(Mat.thatch())
				_box(Vector3(0.36,0.14,1.6),Vector3(x,roof_height,0),cover,false).rotation.x = 0.15
				if kind == "stall":
					_box(Vector3(0.35,0.22 if stripe%2 else 0.3,0.075),Vector3(x,2.13,0.75),cover,false)
			if kind == "lodge":
				_box(Vector3(2.58,0.14,0.14),Vector3(0,2.61,0.78),beam,false)
				var crest := _m(Mat.make(Color("297b75")))
				for s in [-1,1]:
					_box(Vector3(0.33,0.72,0.055),Vector3(s*1.0,2.23,0.76),crest,false)
					_box(Vector3(0.16,0.16,0.05),Vector3(s*1.0,2.18,0.8),gold,false).rotation.z = PI/4
					_box(Vector3(0.28,0.3,0.28),Vector3(s*0.79,1.08,0.21),wood,false)
					for a in [-1,1]:
						Mat.add_mesh(self,Mat.sphere(),crest,Vector3(s*0.79+a*0.063,1.31,0.21),Vector3(0.14,0.38,0.12),Vector3(0,0,-0.7*a))
				_box(Vector3(0.51,0.042,0.29),Vector3(0,0.96,0.32),gold,false)
			if kind == "workshop":
				_box(Vector3(1.84,0.7,0.12),Vector3(0,1.68,-0.47),wood,false)
				for i in 4:
					_box(Vector3(0.063,0.46,0.09),Vector3(0.36*i-0.54,1.67,-0.34),gold,false)
					_box(Vector3(0.23,0.13,0.12),Vector3(0.36*i-0.54,1.83,-0.34),tile,false)
			if masonry:
				_box(Vector3(0.48,1.88,0.55),Vector3(-0.62,1.83,-0.19),stone)
				_box(Vector3(0.36,0.33,0.12),Vector3(-0.62,1.11,0.09),light_mat,false)
			if kind == "smithy":
				_box(Vector3(0.36,0.36,0.3),Vector3(0.36,1.09,0),tile,false)
				_box(Vector3(0.74,0.14,0.33),Vector3(0.36,1.33,0),tile,false)
			elif kind == "kitchen":
				Mat.add_mesh(self,Mat.sphere(),tile,Vector3(0.4,1.03,0),Vector3(0.47,0.36,0.47))
			elif kind == "workshop":
				for i in 3:
					_box(Vector3(1.3,0.09,0.24),Vector3(0.12,0.99+i*0.1,0),wood,false)
			elif kind == "stall":
				for side in [-1,1]:
					_box(Vector3(0.76,0.18,0.58),Vector3(0.47*side,1.01,0),beam,false)
					for i in 5:
						var fruit := Vector3(0.47*side+0.21*(i%3-1),1.14+0.12*floorf(i/3.0),0.12 if i<3 else -0.06)
						Mat.add_mesh(self,Mat.sphere(),silk if side<0 else gold,fruit,Vector3.ONE*0.217)


# Only public appearance crosses the network, never the owner's key or inventory.
func inhabitants(count: int, job: int) -> void:
	if residents != null:
		residents.queue_free()
		residents = null
	set_process(count > 0)
	if count <= 0:
		return
	residents = Node3D.new()
	add_child(residents)
	if kind == "lodge":
		var keeper = preload("res://src/remote_player.gd").new()
		residents.add_child(keeper)
		keeper.setup([2011,2003,2026][job], "", true, false, true)
		keeper.position = Vector3(0,0,-0.27)
		keeper.rotation.y = PI
	elif kind == "warren":
		for i in mini(count,6):
			var rabbit := Node3D.new()
			residents.add_child(rabbit)
			rabbit.position = Vector3((i%3-1)*0.49,0.32,-0.05 if i<3 else 0.41)
			rabbit.scale = Vector3.ONE * (1.0 if i<2 else 0.74)
			var fur := Mat.make(Color("d9bc9d") if i%2 else Color("fff2e5"))
			Mat.add_mesh(rabbit,Mat.sphere(),fur,Vector3(0,0.17,0),Vector3(0.32,0.34,0.43))
			Mat.add_mesh(rabbit,Mat.sphere(),fur,Vector3(0,0.33,0.14),Vector3.ONE*0.28)
			for s in [-1,1]:
				Mat.add_mesh(rabbit,Mat.sphere(),fur,Vector3(s*0.063,0.51,0.11),Vector3(0.079,0.25,0.071))
				Mat.add_mesh(rabbit,Mat.sphere(),Mat.make(Color("302036")),Vector3(s*0.074,0.35,0.25),Vector3.ONE*0.034)
