extends StaticBody3D
## The waystone of a moon: a ring of standing stones round a pillar with a
## crystal at its top, where star skiffs set down. Pressing E at the pillar
## carries a player home, to their bed or their town, and their skiff with
## them, so that nobody is ever left on a moon with no way back. Each mini
## planet has one too, lit in the colour of the planet's rarity.

const Mat := preload("res://src/materials.gd")
const Realms := preload("res://src/realms.gd")

var realm := 1


func setup(r: int) -> void:
	realm = r
	var glow: Color = Realms.RARITY_COLOR[Realms.planet_rarity(Realms.planet_of(r))] if Realms.is_planet(r) else Realms.GLOW[r]
	var stone: Material = Mat.masonry(Color(0.36, 0.35, 0.37) if Realms.look(r) != 3 else Color(0.62, 0.66, 0.7))
	# The round floor, with a ring of light set in it.
	var dais := CylinderMesh.new()
	dais.top_radius = 4.2
	dais.bottom_radius = 4.6
	dais.height = 1.4
	Mat.add_mesh(self, dais, stone, Vector3(0.0, -0.45, 0.0))
	var ring := TorusMesh.new()
	ring.inner_radius = 3.3
	ring.outer_radius = 3.55
	Mat.add_mesh(self, ring, Mat.glowing(glow, 2.6), Vector3(0.0, 0.25, 0.0), Vector3(1.0, 0.3, 1.0))
	# The pillar, and the crystal over it.
	Mat.add_mesh(self, Mat.box(Vector3(0.8, 2.8, 0.8)), stone, Vector3(0.0, 1.4, 0.0))
	Mat.add_mesh(self, Mat.box(Vector3(1.1, 0.3, 1.1)), stone, Vector3(0.0, 2.85, 0.0))
	var crystal := PrismMesh.new()
	crystal.size = Vector3(0.6, 1.3, 0.6)
	Mat.add_mesh(self, crystal, Mat.glowing(glow.lerp(Color.WHITE, 0.25), 3.5), Vector3(0.0, 3.65, 0.0))
	Mat.add_mesh(self, crystal, Mat.glowing(glow.lerp(Color.WHITE, 0.25), 3.5), Vector3(0.0, 3.0, 0.0), Vector3(1.0, 0.6, 1.0), Vector3(PI, 0.0, 0.0))
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 4.4, 1.1)
	shape.shape = box
	shape.position = Vector3(0.0, 2.2, 0.0)
	add_child(shape)
	# Seven standing stones, leaning a little, each with a mark of light.
	for n in 7:
		var a: float = n * TAU / 7.0 + 0.3
		var tall: float = 2.4 + 0.5 * sin(n * 2.3)
		var at := Vector3(cos(a) * 6.5, tall * 0.5 - 0.3, sin(a) * 6.5)
		Mat.add_mesh(self, Mat.box(Vector3(0.9, tall, 0.5)), stone, at, Vector3.ONE, Vector3(0.0, -a, 0.06 * sin(n * 1.7)))
		Mat.add_mesh(self, Mat.box(Vector3(0.12, 0.7, 0.04)), Mat.glowing(glow, 2.0), at + Vector3(cos(a), 0.0, sin(a)) * -0.27 + Vector3(0.0, 0.3, 0.0), Vector3.ONE, Vector3(0.0, -a, 0.0))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 3.8, 0.0)
	lamp.light_color = glow
	lamp.light_energy = 2.5
	lamp.omni_range = 16.0
	add_child(lamp)
	var label := Label3D.new()
	label.text = "Waystone of %s" % Realms.name_of(r)
	label.position = Vector3(0.0, 5.0, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.006
	label.font_size = 48
	label.outline_size = 12
	label.modulate = glow.lerp(Color.WHITE, 0.5)
	label.visibility_range_end = 40.0
	add_child(label)


func waystone_realm() -> int:
	return realm


func prompt_text() -> String:
	return "Waystone of %s\n[E] Go home: to your bed, or your town, with your skiff" % Realms.name_of(realm)
