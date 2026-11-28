extends RefCounted
## Which parts of the island a character has been near enough to see. The
## map shows the rest as unknown. One bit for each square of a grid laid
## over the whole island; the server keeps it with the character, and each
## game keeps its own copy and uncovers it by the same rule.

## Squares along each side.
const CELLS := 80
## How far a character sees for the map's purposes, in metres.
const SIGHT := 110.0
## How much is known around the spot a new character begins at.
const START := 220.0


static func blank() -> PackedByteArray:
	var bits := PackedByteArray()
	bits.resize(CELLS * CELLS / 8)
	return bits


static func sound(bits: Variant) -> bool:
	return typeof(bits) == TYPE_PACKED_BYTE_ARRAY and bits.size() == CELLS * CELLS / 8


static func seen(bits: PackedByteArray, cx: int, cy: int) -> bool:
	if cx < 0 or cy < 0 or cx >= CELLS or cy >= CELLS:
		return false
	var n: int = cy * CELLS + cx
	return bits[n >> 3] & (1 << (n & 7)) != 0


## The square a spot in the world is in.
static func cell(x: float, z: float, size: float) -> Vector2i:
	return Vector2i(int(floor((x / size + 0.5) * CELLS)), int(floor((z / size + 0.5) * CELLS)))


## Mark every square whose middle is within `reach` of a spot. Returns
## whether anything new was uncovered.
static func uncover(bits: PackedByteArray, at: Vector3, size: float, reach: float = SIGHT) -> bool:
	var wide: float = size / CELLS
	var middle: Vector2i = cell(at.x, at.z, size)
	var span: int = int(ceil(reach / wide))
	var changed := false
	for cy in range(maxi(middle.y - span, 0), mini(middle.y + span, CELLS - 1) + 1):
		for cx in range(maxi(middle.x - span, 0), mini(middle.x + span, CELLS - 1) + 1):
			var x: float = ((cx + 0.5) / CELLS - 0.5) * size
			var z: float = ((cy + 0.5) / CELLS - 0.5) * size
			if (x - at.x) * (x - at.x) + (z - at.z) * (z - at.z) > reach * reach:
				continue
			var n: int = cy * CELLS + cx
			if bits[n >> 3] & (1 << (n & 7)) == 0:
				bits[n >> 3] = bits[n >> 3] | (1 << (n & 7))
				changed = true
	return changed


## How many squares are uncovered.
static func count(bits: PackedByteArray) -> int:
	var total := 0
	for byte in bits:
		while byte != 0:
			total += byte & 1
			byte >>= 1
	return total
