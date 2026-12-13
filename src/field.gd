extends RefCounted
## Where every tree, rock, and berry bush on the island stands.
##
## The island is cut into pieces (see terrain.gd) and what grows on each is
## worked out from that piece's number alone, the first time anyone asks. So
## every game agrees on where everything is without being told, a game only
## ever works out the pieces near its own player, and the server can check a
## swing at a tree on the far side of the island without having built it.
##
## Each thing is a record: {id, kind, tier, pos}. The id says which piece it
## is in and which place it has there, and never changes.

const ResourceScript := preload("res://src/resource_node.gd")
const Realms := preload("res://src/realms.gd")

## Ids are a piece's number times this, plus the place within the piece.
const SLOTS := 64
## How many places in each piece are tried for a tree, a rock, and a bush.
## Fewer than that grow: the sea, the heights, towns, and open ground between
## the woods all leave gaps.
const TRIES := [30, 8, 8]
## The lowest and highest ground each kind grows on.
const LOW := [1.0, 0.6, 0.9]
const HIGH := [11.0, 18.0, 7.0]

var terrain
var world
## Records worked out so far: by piece number, and each by its id.
var by_piece := {}
var by_id := {}


## Everything that grows on one piece of the map.
func in_piece(piece: int) -> Array:
	if by_piece.has(piece):
		return by_piece[piece]
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = piece * 7919 + 17
	var corner: Vector2 = terrain.piece_origin(piece)
	var x0: float = corner.x
	var z0: float = corner.y
	var slot := 0
	for kind in TRIES.size():
		for n in TRIES[kind]:
			var id: int = piece * SLOTS + slot
			slot += 1
			# The same three numbers are drawn whatever comes of them, so that
			# one place being empty never moves the next.
			var x: float = x0 + rng.randf() * terrain.PIECE
			var z: float = z0 + rng.randf() * terrain.PIECE
			var roll: float = rng.randf()
			var h: float = terrain.height_at(x, z)
			if h < LOW[kind] or h > HIGH[kind]:
				continue
			if kind == ResourceScript.Kind.TREE and roll > terrain.wooded(x, z):
				continue
			var pos := Vector3(x, h, z)
			if world.town_at(pos, 2.0) != "":
				continue
			# Nor through the middle of a place to find.
			if world.place_at(pos, world.PlaceScript.BARE) != null:
				continue
			var tier: int = world.tier_at(pos, id, kind)
			var record := {"id": id, "kind": kind, "tier": tier, "pos": pos, "special": ResourceScript.special_for(kind, tier, terrain.region_at(x, z), id)}
			out.append(record)
			by_id[id] = record
	by_piece[piece] = out
	return out


## The record with this id, or {} if nothing has it.
func find(id: int) -> Dictionary:
	if id < 0 or id >= terrain.all_pieces() * SLOTS:
		return {}
	in_piece(id / SLOTS)
	return by_id.get(id, {})


## The nearest thing of a kind (and tier, if given) to a place, however far.
## Looks outwards a ring of pieces at a time.
func nearest(from: Vector3, kind: int, tier: int = 0) -> Dictionary:
	var middle: Vector2i = terrain.piece_at(from.x, from.z)
	var best := {}
	var best_d: float = INF
	# A moon is small: nothing on the island is looked for from one.
	for ring in (terrain.PIECES if terrain.realm_at(from.x, from.z) == 0 else Realms.PIECES):
		# Nothing in this ring or beyond can be nearer than what is in hand.
		if best_d < (ring - 1) * terrain.PIECE:
			break
		for dz in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var piece: int = terrain.piece_number(middle + Vector2i(dx, dz))
				if piece < 0:
					continue
				for record in in_piece(piece):
					if record["kind"] == kind and (tier == 0 or record["tier"] == tier):
						var d: float = record["pos"].distance_to(from)
						if d < best_d:
							best_d = d
							best = record
	return best


## Every record on the island. Slow: it works out every piece. For tests.
func everything() -> Array:
	var out: Array = []
	for piece in terrain.PIECES * terrain.PIECES:
		out.append_array(in_piece(piece))
	return out


## Every record on one moon. For tests.
func on_moon(realm: int) -> Array:
	var out: Array = []
	var first: int = terrain.MOON_FIRST_PIECE + (realm - 1) * terrain.PIECES_ON_MOON
	for piece in range(first, first + terrain.PIECES_ON_MOON):
		out.append_array(in_piece(piece))
	return out
